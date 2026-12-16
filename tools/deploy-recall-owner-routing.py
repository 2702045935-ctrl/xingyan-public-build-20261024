#!/usr/bin/env python3
"""Deploy all-message recall and owner-shard routing to the live dual cell."""

from __future__ import annotations

import io
import time
from pathlib import Path

import paramiko


HOST = "192.140.179.176"
CELL_A = "43.242.194.89"
KEY = Path.home() / ".ssh" / "chris_cloud"
SERVER = "/opt/xingyan-dual-cell/release-r1/server.js"
MARKER = "/* RECALL_ALL_OWNER_ROUTING_V1 */"

CELLS = {
    "a": {
        "target": CELL_A,
        "node_bin": "/opt/node24/bin/node",
        "shards": [f"xingyan-dual-cell-a@{i}.service" for i in range(7)],
        "ports": [17080 + i * 100 for i in range(7)],
    },
    "b": {
        "target": None,
        "node_bin": "/opt/xingyan-prod-replica/runtime/bin/node",
        "shards": [f"xingyan-dual-cell-b@{i}.service" for i in range(7)],
        "ports": [19080 + i * 100 for i in range(7)],
    },
}

OLD_POLICY = """  if (msg.senderId !== user.id) return { error: '只能撤回自己的消息' };
  const configuredMinutes = readIm().recallMinutes;
  if (configuredMinutes === 0) return { error: '管理员关闭了消息撤回' };
  const windowMs = Math.min(RECALL_WINDOW_MS,
    configuredMinutes > 0 ? configuredMinutes * 60 * 1000 : RECALL_WINDOW_MS);
  if (Date.now() - new Date(msg.createdAt).getTime() > windowMs) {
    return { error: '超过 2 分钟，不能撤回' };
  }
"""

NEW_POLICY = """  /* RECALL_ALL_OWNER_ROUTING_V1：当前会话成员可撤回任意未撤回消息。 */
"""

OLD_ROUTE = """  if (parts[0] === 'messages' && parts[2] === 'recall' && method === 'POST') {
    const body = await readBody(req);
    const result = await recallMessage(user, body.chatId, parts[1]);
    if (result.error) return fail(res, 422, result.error);
    ok(res, { message: result.message });
    return;
  }
"""

NEW_ROUTE = """  /* RECALL_ALL_OWNER_ROUTING_V1 */
  if (parts[0] === 'messages' && parts[2] === 'recall' && method === 'POST') {
    const body = await readBody(req);
    const ownerPort = chatOwnerPort(body.chatId);
    if (!ownerPort) return fail(res, 503, '会话分片暂时不可用');
    if (ownerPort !== PORT) {
      const relayed = await relayRecallToOwner(ownerPort, {
        chatId: body.chatId,
        messageId: parts[1],
        userId: user.id
      });
      if (relayed.error) {
        return fail(res, relayed.status || 502, relayed.error);
      }
      return ok(res, { message: relayed.message || null });
    }
    const result = await recallMessage(user, body.chatId, parts[1]);
    if (result.error) return fail(res, 422, result.error);
    ok(res, { message: result.message });
    return;
  }
"""

HELPER_ANCHOR = "function syncFriendMetaToChatOwner(chatId, ownerId, friendId, row) {"
HELPER = """/* RECALL_ALL_OWNER_ROUTING_V1 */
function relayRecallToOwner(ownerPort, payload) {
  const text = JSON.stringify(payload || {});
  return new Promise((resolve) => {
    const request = http.request({
      host: '127.0.0.1',
      port: ownerPort,
      path: '/__shard/message-recall',
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(text),
        'X-Shard-Relay': db.secret || ''
      }
    }, (response) => {
      const chunks = [];
      response.on('data', (chunk) => chunks.push(chunk));
      response.on('end', () => {
        try {
          const envelope = JSON.parse(
            Buffer.concat(chunks).toString('utf8') || '{}'
          );
          if (!envelope.ok) {
            resolve({
              status: response.statusCode || 502,
              error: envelope.error || '撤回链路暂时不可用'
            });
            return;
          }
          const data = envelope.data || {};
          if (data.error) resolve({ status: 422, error: data.error });
          else resolve({ message: data.message || null });
        } catch (_) {
          resolve({ status: 502, error: '撤回链路响应异常' });
        }
      });
    });
    request.setTimeout(5000, () => request.destroy());
    request.on('error', () => {
      resolve({ status: 503, error: '撤回分片暂时不可用' });
    });
    request.end(text);
  });
}

"""

SHARD_ANCHOR = "    if (parsed.pathname === '/__shard/chat-action') {"
SHARD_ROUTE = """    /* RECALL_ALL_OWNER_ROUTING_V1 */
    if (parsed.pathname === '/__shard/message-recall') {
      if (req.method !== 'POST') return fail(res, 405, 'Method Not Allowed');
      const supplied = String(req.headers['x-shard-relay'] || '');
      const expected = String(db.secret || '');
      const suppliedBuffer = Buffer.from(supplied);
      const expectedBuffer = Buffer.from(expected);
      if (!expected || suppliedBuffer.length !== expectedBuffer.length
          || !crypto.timingSafeEqual(suppliedBuffer, expectedBuffer)) {
        return fail(res, 403, '禁止访问');
      }
      const body = await readBody(req);
      const chatId = str(body.chatId, 80);
      const messageId = str(body.messageId, 100);
      const userId = str(body.userId, 80);
      if (!chatId || !messageId || !userId
          || chatOwnerPort(chatId) !== PORT) {
        return fail(res, 422, '撤回消息不属于当前分片');
      }
      const actor = findUser(userId) || { id: userId };
      const result = await recallMessage(actor, chatId, messageId);
      if (result.error) return fail(res, 422, result.error);
      return ok(res, { message: result.message });
    }

"""


def connect(target: str | None):
    jump = paramiko.SSHClient()
    jump.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    jump.connect(
        HOST,
        username="root",
        key_filename=str(KEY),
        timeout=10,
        banner_timeout=10,
        auth_timeout=10,
    )
    if not target:
        return jump
    sftp = jump.open_sftp()
    with sftp.open("/root/.ssh/xingyan-cluster") as handle:
        cluster_key = paramiko.Ed25519Key.from_private_key(
            io.StringIO(handle.read().decode("utf-8"))
        )
    channel = jump.get_transport().open_channel(
        "direct-tcpip", (target, 22), ("127.0.0.1", 0)
    )
    transport = paramiko.Transport(channel)
    transport.start_client(timeout=10)
    transport.auth_publickey("root", cluster_key)
    client = paramiko.SSHClient()
    client._transport = transport
    return client


def run(client: paramiko.SSHClient, command: str) -> str:
    _, stdout, stderr = client.exec_command(command, timeout=300)
    output = stdout.read().decode("utf-8", errors="replace")
    error = stderr.read().decode("utf-8", errors="replace")
    status = stdout.channel.recv_exit_status()
    if status:
        raise RuntimeError((error or output or command).strip())
    return output


def patch_source(source: str) -> str:
    if MARKER in source:
        return source
    if OLD_POLICY not in source:
        raise RuntimeError("live recall policy anchor not found")
    if OLD_ROUTE not in source:
        raise RuntimeError("live recall route anchor not found")
    if HELPER_ANCHOR not in source:
        raise RuntimeError("live chat owner helper anchor not found")
    if SHARD_ANCHOR not in source:
        raise RuntimeError("live shard action anchor not found")
    source = source.replace(OLD_POLICY, NEW_POLICY, 1)
    source = source.replace(OLD_ROUTE, NEW_ROUTE, 1)
    source = source.replace(
        HELPER_ANCHOR, HELPER + HELPER_ANCHOR, 1
    )
    source = source.replace(SHARD_ANCHOR, SHARD_ROUTE + SHARD_ANCHOR, 1)
    return source


def wait_for_health(client: paramiko.SSHClient, port: int) -> None:
    run(
        client,
        f"for i in $(seq 1 240); do "
        f"curl -fsS --max-time 2 http://127.0.0.1:{port}/api/health "
        f">/dev/null 2>&1 && exit 0; sleep 1; done; exit 1",
    )


def deploy_cell(name: str, config: dict) -> None:
    client = connect(config["target"])
    backup = SERVER + ".bak-recall-" + time.strftime("%Y%m%d-%H%M%S")
    temp = SERVER + ".recall-new.js"
    replaced = False
    try:
        sftp = client.open_sftp()
        with sftp.open(SERVER, "rb") as handle:
            source = handle.read().decode("utf-8")
        patched = patch_source(source)
        if patched == source:
            print(f"cell {name}: already deployed")
            return
        with sftp.open(temp, "wb") as handle:
            handle.write(patched.encode("utf-8"))
        sftp.close()
        run(client, f"{config['node_bin']} --check {temp}")
        run(client, f"cp -p {SERVER} {backup} && mv {temp} {SERVER}")
        replaced = True
        for shard, port in zip(config["shards"], config["ports"]):
            run(client, f"systemctl restart {shard}")
            wait_for_health(client, port)
        print(f"cell {name}: deployed, backup={backup}")
    except Exception:
        if replaced:
            run(
                client,
                f"cp -p {backup} {SERVER} && "
                + " && ".join(
                    f"systemctl restart {shard}"
                    for shard in config["shards"]
                ),
            )
        raise
    finally:
        client.close()


def main() -> None:
    for name in ("a", "b"):
        deploy_cell(name, CELLS[name])


if __name__ == "__main__":
    main()
