#!/usr/bin/env python3
"""Deploy the native Apple identity endpoint to the live dual-cell release.

The production dual-cell tree is maintained independently from this repository.
This tool therefore adds only the Apple identity verifier and login/register
route to the live server files, validates them before replacement, keeps
timestamped backups, restarts the two entry shards sequentially, and rolls back
both hosts if either health check fails.
"""

from __future__ import annotations

import argparse
import io
import json
import os
import subprocess
import time
from pathlib import Path

import paramiko


JUMP_HOST = "192.140.179.176"
CELL_A_HOST = "43.242.194.89"
CLOUD_KEY = Path.home() / ".ssh" / "chris_cloud"
APP_DIR = "/opt/xingyan-dual-cell/release-r1"
SERVER_PATH = APP_DIR + "/server.js"

HELPER_ANCHOR = """function verifyToken(token) {
  const data = verifyTokenData(token);
  return data ? data.sub : null;
}
"""

ROUTE_ANCHOR = (
    "  if (parts[0] === 'login' && parts[1] === 'phone-code' "
    "&& method === 'POST') {\n"
)

PUBLIC_API_ANCHOR = "const PUBLIC_API = ["

APPLE_HELPERS = r"""
/* APPLE_SIGN_IN_V1 */
const APPLE_ISSUER = 'https://appleid.apple.com';
const APPLE_BUNDLE_ID = process.env.APPLE_BUNDLE_ID || 'com.chris.chatnative';
let appleJwksCache = { keys: [], at: 0 };
const appleUsedTokens = new Map();

async function applePublicKeys(force) {
  if (!force && Date.now() - appleJwksCache.at < 60 * 60 * 1000
      && appleJwksCache.keys.length) {
    return appleJwksCache.keys;
  }
  const options = { headers: { Accept: 'application/json' } };
  if (typeof AbortSignal !== 'undefined'
      && typeof AbortSignal.timeout === 'function') {
    options.signal = AbortSignal.timeout(6000);
  }
  const response = await fetch(APPLE_ISSUER + '/auth/keys', options);
  if (!response.ok) throw new Error('Apple 公钥暂时不可用');
  const payload = await response.json();
  const keys = Array.isArray(payload.keys) ? payload.keys : [];
  if (!keys.length) throw new Error('Apple 公钥为空');
  appleJwksCache = { keys, at: Date.now() };
  return keys;
}

function decodeAppleJwtPart(part) {
  return JSON.parse(Buffer.from(String(part || ''), 'base64url').toString('utf8'));
}

async function verifyAppleIdentityToken(identityToken, rawNonce) {
  const token = String(identityToken || '').trim();
  const nonce = String(rawNonce || '').trim();
  if (!token || !nonce) throw new Error('缺少 Apple 身份令牌或 nonce');
  const parts = token.split('.');
  if (parts.length !== 3) throw new Error('Apple 身份令牌格式不正确');
  let header;
  let payload;
  try {
    header = decodeAppleJwtPart(parts[0]);
    payload = decodeAppleJwtPart(parts[1]);
  } catch (_) {
    throw new Error('Apple 身份令牌格式不正确');
  }
  if (!header || header.alg !== 'RS256' || !header.kid) {
    throw new Error('Apple 身份令牌签名算法不正确');
  }
  let keys = await applePublicKeys(false);
  let jwk = keys.find((key) => key && key.kid === header.kid);
  if (!jwk) {
    keys = await applePublicKeys(true);
    jwk = keys.find((key) => key && key.kid === header.kid);
  }
  if (!jwk) throw new Error('没有找到匹配的 Apple 公钥');
  const publicKey = crypto.createPublicKey({ key: jwk, format: 'jwk' });
  const valid = crypto.verify(
    'RSA-SHA256',
    Buffer.from(parts[0] + '.' + parts[1]),
    publicKey,
    Buffer.from(parts[2], 'base64url')
  );
  if (!valid) throw new Error('Apple 身份令牌签名无效');

  const nowSeconds = Math.floor(Date.now() / 1000);
  if (!payload || payload.iss !== APPLE_ISSUER) {
    throw new Error('Apple issuer 不匹配');
  }
  const audiences = Array.isArray(payload.aud) ? payload.aud : [payload.aud];
  if (!audiences.includes(APPLE_BUNDLE_ID)) {
    throw new Error('Apple audience 不匹配');
  }
  if (!Number.isFinite(Number(payload.exp))
      || Number(payload.exp) <= nowSeconds) {
    throw new Error('Apple 身份令牌已过期');
  }
  if (!Number.isFinite(Number(payload.iat))
      || Number(payload.iat) > nowSeconds + 120) {
    throw new Error('Apple 签发时间无效');
  }
  if (!payload.sub) throw new Error('Apple 身份缺少永久用户标识');
  const nonceHex = crypto.createHash('sha256').update(nonce).digest('hex');
  const nonceB64 = Buffer.from(nonceHex).toString('base64url');
  if (payload.nonce !== nonceHex && payload.nonce !== nonceB64) {
    throw new Error('Apple nonce 校验失败');
  }

  const replayKey = crypto.createHash('sha256').update(token).digest('hex');
  if (appleUsedTokens.has(replayKey)) {
    throw new Error('Apple 身份令牌已使用');
  }
  appleUsedTokens.set(replayKey, Number(payload.exp) * 1000);
  if (appleUsedTokens.size > 2000) {
    const current = Date.now();
    for (const [key, expiresAt] of appleUsedTokens) {
      if (expiresAt < current) appleUsedTokens.delete(key);
    }
  }
  return payload;
}

function makeAppleUsername() {
  let username = 'xyap' + crypto.randomBytes(4).toString('hex');
  while (findUserByName(username)) {
    username = 'xyap' + crypto.randomBytes(4).toString('hex');
  }
  return username;
}
"""

APPLE_ROUTE = r"""
  /* APPLE_SIGN_IN_ROUTE_V1 */
  if (parts[0] === 'auth' && parts[1] === 'apple' && method === 'POST') {
    const body = await readBody(req);
    let apple;
    try {
      apple = await verifyAppleIdentityToken(
        body.identityToken,
        body.rawNonce
      );
    } catch (error) {
      return fail(
        res,
        401,
        String(error && error.message || 'Apple 登录校验失败')
      );
    }
    let user = db.users.find(
      (row) => row && row.appleSub === apple.sub
    ) || null;
    let created = false;
    if (!user) {
      const suppliedName = str(body.fullName, 60)
        .replace(/\s+/g, ' ')
        .trim();
      const nickname = (suppliedName || '星言用户').slice(0, 24);
      const username = makeAppleUsername();
      const salt = crypto.randomBytes(16).toString('hex');
      const password = crypto.randomBytes(32).toString('base64url');
      user = {
        id: uid('u'),
        username,
        nickname,
        avatar: '',
        bio: '',
        phone: '',
        gender: '',
        balance: 0,
        transferLimit: 20000,
        salt,
        passwordHash: hashPassword(password, salt),
        favorites: [],
        tokenVersion: 0,
        phoneSession: 0,
        appleSub: apple.sub,
        appleEmail: String(apple.email || '').slice(0, 254),
        authProvider: 'apple',
        onboardingRequired: false,
        onboardingComplete: true,
        createdAt: now()
      };
      db.users.push(user);
      noteUserAdded(user, true);
      created = true;
    }
    if (!user) return fail(res, 503, 'Apple 账号创建失败');
    if (isUserBanned(user)) {
      return fail(res, 403, banMsg(user), banDetails(user));
    }
    if (user.frozen) return fail(res, 403, frozenMsg(user));
    let changed = created;
    if (user.appleSub !== apple.sub) {
      user.appleSub = apple.sub;
      changed = true;
    }
    if (apple.email && user.appleEmail !== apple.email) {
      user.appleEmail = String(apple.email).slice(0, 254);
      changed = true;
    }
    if (user.authProvider !== 'apple') {
      user.authProvider = 'apple';
      changed = true;
    }
    if (changed) {
      saveUsers();
      await fanoutUserRow(user);
    }
    if (created) {
      try {
        queueSignupFollowup(user, req);
        noteSignupRisk(user, req);
      } catch (_) { /* A welcome task must not block account creation. */ }
    }
    rememberDevice(user, req);
    kickOtherPhones(user, req);
    saveUsers();
    await fanoutUserRow(user);
    noteLoginRisk(user, req);
    recordSecurity(
      user.id,
      req,
      created ? 'register-apple' : 'login-apple'
    );
    ok(res, { user: publicUser(user), created },
      { 'Set-Cookie': sessionCookie(
        signToken(user.id, req),
        Math.floor(userSessionTtlMs() / 1000)
      ) });
    return;
  }
"""

REQUIRED_FUNCTIONS = (
    "readBody",
    "findUserByName",
    "noteUserAdded",
    "saveUsers",
    "fanoutUserRow",
    "queueSignupFollowup",
    "rememberDevice",
    "kickOtherPhones",
    "noteLoginRisk",
    "noteSignupRisk",
    "recordSecurity",
    "publicUser",
    "isUserBanned",
    "banMsg",
    "banDetails",
    "frozenMsg",
    "hashPassword",
    "uid",
    "signToken",
    "sessionCookie",
)


def connect_direct():
    client = paramiko.SSHClient()
    client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    client.connect(
        JUMP_HOST,
        username="root",
        key_filename=str(CLOUD_KEY),
        timeout=12,
        banner_timeout=12,
        auth_timeout=12,
    )
    return client


def connect_cell_a(jump: paramiko.SSHClient) -> paramiko.SSHClient:
    sftp = jump.open_sftp()
    with sftp.open("/root/.ssh/xingyan-cluster") as handle:
        key = paramiko.Ed25519Key.from_private_key(
            io.StringIO(handle.read().decode("utf-8"))
        )
    channel = jump.get_transport().open_channel(
        "direct-tcpip",
        (CELL_A_HOST, 22),
        ("127.0.0.1", 0),
    )
    transport = paramiko.Transport(channel)
    transport.start_client(timeout=12)
    transport.auth_publickey("root", key)
    client = paramiko.SSHClient()
    client._transport = transport
    return client


def run(client: paramiko.SSHClient, command: str, timeout: int = 90) -> str:
    _, stdout, stderr = client.exec_command(command, timeout=timeout)
    output = stdout.read().decode("utf-8", errors="replace")
    error = stderr.read().decode("utf-8", errors="replace")
    status = stdout.channel.recv_exit_status()
    if status:
        raise RuntimeError(
            f"remote command failed ({status}): {command}\n{output}\n{error}"
        )
    return output


def read_source(client: paramiko.SSHClient) -> str:
    sftp = client.open_sftp()
    try:
        with sftp.open(SERVER_PATH, "rb") as handle:
            return handle.read().decode("utf-8")
    finally:
        sftp.close()


def patch_source(source: str) -> tuple[str, bool]:
    changed = False
    if "APPLE_SIGN_IN_V1" in source and "APPLE_SIGN_IN_ROUTE_V1" in source:
        if "Apple 身份令牌签名算法不正确" not in source:
            raise RuntimeError("live Apple marker exists without verifier")
    else:
        if "verifyAppleIdentityToken" in source or "/api/auth/apple" in source:
            raise RuntimeError(
                "live server already has a partial/different Apple implementation"
            )
        missing = [name for name in REQUIRED_FUNCTIONS
                   if f"function {name}(" not in source
                   and f"const {name} =" not in source]
        if missing:
            raise RuntimeError(
                "live server is missing required helpers: " + ", ".join(missing)
            )
        if source.count(HELPER_ANCHOR) != 1:
            raise RuntimeError(
                f"verifyToken anchor count is {source.count(HELPER_ANCHOR)}, expected 1"
            )
        if source.count(ROUTE_ANCHOR) != 1:
            raise RuntimeError(
                f"phone-code route anchor count is {source.count(ROUTE_ANCHOR)}, expected 1"
            )
        source = source.replace(
            HELPER_ANCHOR,
            HELPER_ANCHOR + APPLE_HELPERS,
            1,
        )
        source = source.replace(
            ROUTE_ANCHOR,
            APPLE_ROUTE + "\n" + ROUTE_ANCHOR,
            1,
        )
        changed = True

    public_line = next(
        (line for line in source.splitlines()
         if "const PUBLIC_API = [" in line),
        "",
    )
    if "'auth'" not in public_line:
        if source.count(PUBLIC_API_ANCHOR) != 1:
            raise RuntimeError(
                "PUBLIC_API whitelist anchor is missing or not unique"
            )
        source = source.replace(
            PUBLIC_API_ANCHOR,
            "const PUBLIC_API = ['auth', ",
            1,
        )
        changed = True
    return source, changed


def stage_and_check(
    client: paramiko.SSHClient,
    node_bin: str,
    source: str,
    stamp: str,
) -> str:
    staged = f"{APP_DIR}/.server-apple-auth-{stamp}.js"
    sftp = client.open_sftp()
    try:
        with sftp.open(staged, "wb") as handle:
            handle.write(source.encode("utf-8"))
        sftp.chmod(staged, 0o644)
    finally:
        sftp.close()
    run(client, f"{node_bin} --check '{staged}'")
    return staged


def install_with_backup(
    client: paramiko.SSHClient,
    staged: str,
    backup: str,
) -> None:
    run(client, f"cp -p '{SERVER_PATH}' '{backup}'")
    run(client, f"chmod 644 '{staged}' && mv '{staged}' '{SERVER_PATH}'")


def restore_backup(client: paramiko.SSHClient, backup: str) -> None:
    run(client, f"cp -p '{backup}' '{SERVER_PATH}'")


def restart_and_wait(
    client: paramiko.SSHClient,
    service: str,
    health_port: int,
    max_wait: int = 240,
) -> None:
    run(client, f"systemctl restart '{service}'")
    command = (
        f"for i in $(seq 1 {max_wait}); do "
        f"curl -fsS --max-time 2 http://127.0.0.1:{health_port}/api/health "
        f">/dev/null 2>&1 && exit 0; sleep 1; done; exit 1"
    )
    run(client, command, timeout=max_wait + 45)
    state = run(client, f"systemctl is-active '{service}'").strip()
    if state != "active":
        raise RuntimeError(f"{service} is {state}")


def public_apple_probe() -> tuple[int, str]:
    body = json.dumps({
        "identityToken": "e30.e30.eA",
        "rawNonce": "production-probe",
    })
    checked = subprocess.run(
        [
            "curl",
            "-sS",
            "--max-time",
            "20",
            "-w",
            "\n%{http_code}",
            "-X",
            "POST",
            "https://mail.xingyanmail.site/xy/api/auth/apple",
            "-H",
            "Content-Type: application/json",
            "--data-binary",
            body,
        ],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    output = checked.stdout.decode("utf-8", "replace")
    error = checked.stderr.decode("utf-8", "replace")
    if checked.returncode:
        raise RuntimeError("public Apple probe curl failed: " + error)
    payload, _, status_text = output.rpartition("\n")
    try:
        status = int(status_text.strip())
    except ValueError as exc:
        raise RuntimeError(
            f"public Apple probe returned malformed response: {output}"
        ) from exc
    return status, payload


def local_apple_probe(client: paramiko.SSHClient, port: int) -> str:
    return run(
        client,
        "curl -sS --max-time 10 -X POST "
        f"http://127.0.0.1:{port}/api/auth/apple "
        "-H 'Content-Type: application/json' "
        "--data-binary "
        "'{\"identityToken\":\"e30.e30.eA\",\"rawNonce\":\"production-probe\"}'",
        timeout=20,
    ).strip()


def proxy_apple_probe(client: paramiko.SSHClient) -> str:
    return run(
        client,
        "curl -ksS --max-time 10 -X POST "
        "https://127.0.0.1:18992/api/auth/apple "
        "-H 'Content-Type: application/json' "
        "--data-binary "
        "'{\"identityToken\":\"e30.e30.eA\",\"rawNonce\":\"production-probe\"}'",
        timeout=20,
    ).strip()


def wait_for_public_apple_probe(timeout: int = 180) -> tuple[int, str]:
    deadline = time.monotonic() + timeout
    last_status = 0
    last_payload = ""
    while True:
        try:
            status, payload = public_apple_probe()
        except Exception as error:
            status = 0
            payload = str(error)
        if status == 401 and "Apple 身份令牌签名算法不正确" in payload:
            return status, payload
        last_status = status
        last_payload = payload
        if time.monotonic() >= deadline:
            raise RuntimeError(
                "public Apple probe did not reach the new route: "
                f"status={last_status}, body={last_payload}"
            )
        time.sleep(3)


def self_test() -> None:
    verifier_harness = r"""
const assert = require('assert');
const crypto = require('crypto');
const { publicKey, privateKey } = crypto.generateKeyPairSync('rsa', {
  modulusLength: 2048
});
const jwk = Object.assign(
  publicKey.export({ format: 'jwk' }),
  { kid: 'prod-test-key', alg: 'RS256', use: 'sig' }
);
global.fetch = async (url) => {
  assert.strictEqual(url, 'https://appleid.apple.com/auth/keys');
  return { ok: true, json: async () => ({ keys: [jwk] }) };
};
function findUserByName() { return null; }
""" + APPLE_HELPERS + r"""
(async () => {
  const rawNonce = 'production-verifier-selftest';
  const nonce = crypto.createHash('sha256').update(rawNonce).digest('hex');
  const nowSeconds = Math.floor(Date.now() / 1000);
  const header = { alg: 'RS256', kid: 'prod-test-key', typ: 'JWT' };
  const payload = {
    iss: 'https://appleid.apple.com',
    aud: 'com.chris.chatnative',
    exp: nowSeconds + 600,
    iat: nowSeconds,
    sub: 'apple-sub-selftest',
    email: 'relay@privaterelay.appleid.com',
    nonce
  };
  const encode = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');
  const signing = encode(header) + '.' + encode(payload);
  const signature = crypto.sign(
    'RSA-SHA256',
    Buffer.from(signing),
    privateKey
  ).toString('base64url');
  const token = signing + '.' + signature;
  const verified = await verifyAppleIdentityToken(token, rawNonce);
  assert.strictEqual(verified.sub, 'apple-sub-selftest');
  await assert.rejects(
    verifyAppleIdentityToken(token, 'wrong-nonce'),
    /Apple nonce/
  );
  await assert.rejects(
    verifyAppleIdentityToken('e30.e30.eA', rawNonce),
    /Apple 身份令牌签名算法不正确/
  );
})().catch((error) => {
  console.error(error && error.stack || error);
  process.exit(1);
});
"""
    route_harness = r"""
const assert = require('assert');
const crypto = require('crypto');
const responses = [];
const db = { users: [] };
let fanoutCount = 0;
function readBody() { return Promise.resolve({ fullName: 'Test User' }); }
function verifyAppleIdentityToken() {
  return Promise.resolve({
    sub: 'apple-sub-route-selftest',
    email: 'relay@privaterelay.appleid.com'
  });
}
function str(value, max) { return String(value || '').slice(0, max); }
function uid(prefix) { return prefix + '-selftest'; }
function now() { return '2026-12-16T00:00:00.000Z'; }
function hashPassword() { return 'hashed'; }
function findUserByName() { return null; }
function makeAppleUsername() { return 'xyap-selftest'; }
function noteUserAdded() {}
function saveUsers() {}
async function fanoutUserRow() { fanoutCount += 1; }
function queueSignupFollowup() {}
function rememberDevice() {}
function kickOtherPhones() {}
function noteLoginRisk() {}
function noteSignupRisk() {}
function recordSecurity() {}
function publicUser(user) { return Object.assign({}, user); }
function isUserBanned() { return false; }
function banMsg() { return 'banned'; }
function banDetails() { return {}; }
function frozenMsg() { return 'frozen'; }
function signToken(id) { return 'token:' + id; }
function sessionCookie(token, age) { return token + ':' + age; }
function userSessionTtlMs() { return 86400000; }
function ok(res, data, headers) { responses.push({ status: 200, data, headers }); }
function fail(res, status, error, details) {
  responses.push({ status, error, details });
}
async function route() {
  const parts = ['auth', 'apple'];
  const method = 'POST';
  const req = {};
  const res = {};
"""+ APPLE_ROUTE + r"""
}
(async () => {
  await route();
  assert.strictEqual(db.users.length, 1);
  assert.strictEqual(db.users[0].appleSub, 'apple-sub-route-selftest');
  assert.strictEqual(db.users[0].authProvider, 'apple');
  assert.strictEqual(db.users[0].appleEmail, 'relay@privaterelay.appleid.com');
  assert.strictEqual(responses[0].status, 200);
  assert.strictEqual(responses[0].data.created, true);
  assert.strictEqual(fanoutCount, 2);
  await route();
  assert.strictEqual(db.users.length, 1);
  assert.strictEqual(responses[1].status, 200);
  assert.strictEqual(responses[1].data.created, false);
  assert.ok(fanoutCount >= 3);
})().catch((error) => {
  console.error(error && error.stack || error);
  process.exit(1);
});
"""
    for label, harness in (
        ("apple verifier", verifier_harness),
        ("apple route", route_harness),
    ):
        checked = subprocess.run(
            ["node", "-"],
            input=harness.encode("utf-8"),
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            env={**os.environ, "APPLE_BUNDLE_ID": "com.chris.chatnative"},
        )
        if checked.returncode:
            raise RuntimeError(
                f"{label} self-test failed:\n"
                + checked.stderr.decode("utf-8", "replace")
            )


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--apply",
        action="store_true",
        help="install and restart; without it, only validate and stage",
    )
    args = parser.parse_args()
    stamp = time.strftime("%Y%m%d-%H%M%S")
    self_test()
    jump = connect_direct()
    cell_a = connect_cell_a(jump)
    try:
        source_b = read_source(jump)
        source_a = read_source(cell_a)
        patched_b, changed_b = patch_source(source_b)
        patched_a, changed_a = patch_source(source_a)
        if not args.apply:
            for label, source in (("cell_a", patched_a), ("cell_b", patched_b)):
                checked = subprocess.run(
                    ["node", "--check", "-"],
                    input=source.encode("utf-8"),
                    stdout=subprocess.PIPE,
                    stderr=subprocess.PIPE,
                )
                if checked.returncode:
                    raise RuntimeError(
                        f"{label} patched source failed node --check: "
                        + checked.stderr.decode("utf-8", "replace")
                    )
            print(json.dumps({
                "dryRun": True,
                "validated": True,
                "changed": {"cell_a": changed_a, "cell_b": changed_b},
            }, ensure_ascii=False))
            return
        staged_b = stage_and_check(
            jump,
            "/opt/xingyan-prod-replica/runtime/bin/node",
            patched_b,
            stamp,
        )
        staged_a = stage_and_check(
            cell_a,
            "/opt/node24/bin/node",
            patched_a,
            stamp,
        )
        print(json.dumps({
            "staged": True,
            "changed": {"cell_a": changed_a, "cell_b": changed_b},
            "staged_a": staged_a,
            "staged_b": staged_b,
        }, ensure_ascii=False), flush=True)

        backup_b = f"{SERVER_PATH}.bak-apple-auth-{stamp}"
        backup_a = f"{SERVER_PATH}.bak-apple-auth-{stamp}"
        installed_a = False
        installed_b = False
        try:
            install_with_backup(jump, staged_b, backup_b)
            installed_b = True
            install_with_backup(cell_a, staged_a, backup_a)
            installed_a = True
            restart_and_wait(jump, "xingyan-dual-cell-b@0", 19080)
            print("cell B replica is healthy; switching cell A entry", flush=True)
            restart_and_wait(cell_a, "xingyan-dual-cell-a@0", 17080)
            print("cell A entry is healthy; waiting for public tunnel", flush=True)
            direct_a = local_apple_probe(cell_a, 17080)
            print("cell A direct probe: " + direct_a, flush=True)
            if "Apple 身份令牌签名算法不正确" not in direct_a:
                raise RuntimeError(
                    "cell A direct Apple probe did not use the new route: "
                    + direct_a
                )
            proxy_b = proxy_apple_probe(jump)
            print("cell B proxy probe: " + proxy_b, flush=True)
            if "Apple 身份令牌签名算法不正确" not in proxy_b:
                raise RuntimeError(
                    "cell B public proxy did not reach the new cell A route: "
                    + proxy_b
                )
            status, payload = wait_for_public_apple_probe()
            print(json.dumps({
                "applied": True,
                "probeStatus": status,
                "probeBody": payload,
                "backups": {"cell_a": backup_a, "cell_b": backup_b},
            }, ensure_ascii=False), flush=True)
        except Exception:
            if installed_a:
                try:
                    restore_backup(cell_a, backup_a)
                    restart_and_wait(cell_a, "xingyan-dual-cell-a@0", 17080)
                except Exception as rollback_error:
                    print("cell A rollback failed:", rollback_error)
            if installed_b:
                try:
                    restore_backup(jump, backup_b)
                    restart_and_wait(jump, "xingyan-dual-cell-b@0", 19080)
                except Exception as rollback_error:
                    print("cell B rollback failed:", rollback_error)
            raise
    finally:
        cell_a.close()
        jump.close()


if __name__ == "__main__":
    main()
