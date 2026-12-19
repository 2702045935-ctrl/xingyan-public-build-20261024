#!/usr/bin/env python3
"""Tighten the live owner-shard recall policy without touching routing."""

from __future__ import annotations

import argparse
import io
import time
from pathlib import Path

import paramiko


JUMP_HOST = "192.140.179.176"
CELL_A_HOST = "43.242.194.89"
SERVER = "/opt/xingyan-dual-cell/release-r1/server.js"
MARKER = "/* RECALL_OWNER_TIME_POLICY_V2 */"
CLOUD_KEY = Path.home() / ".ssh" / "chris_cloud"

CELLS = {
    "a": {
        "host": CELL_A_HOST,
        "node_bin": "/opt/node24/bin/node",
        "shards": [f"xingyan-dual-cell-a@{i}.service" for i in range(7)],
        "ports": [17080 + i * 100 for i in range(7)],
    },
    "b": {
        "host": None,
        "node_bin": "/opt/xingyan-prod-replica/runtime/bin/node",
        "shards": [f"xingyan-dual-cell-b@{i}.service" for i in range(7)],
        "ports": [19080 + i * 100 for i in range(7)],
    },
}

START = "async function recallMessage(user, chatId, messageId) {"
END = "/* ------------------------------------------------------------------ HTTP */"

FIXED_FUNCTION = r"""/* RECALL_OWNER_TIME_POLICY_V2 */
async function recallMessage(user, chatId, messageId, options) {
  const adminForce = !!(options && options.adminForce);
  const chat = chatById(chatId);
  if (!chat || (!adminForce && !chat.memberIds.includes(user.id))) {
    return { error: '会话不存在' };
  }
  const messages = loadMessages(chat.id);
  const msg = messages.find((m) => m.id === messageId);
  if (!msg) return { error: '消息不存在' };
  if (!adminForce && String(msg.senderId || '') !== String(user.id || '')) {
    return { error: '只能撤回自己的消息' };
  }
  if (msg.recalled === true) return { message: msg, alreadyRecalled: true };
  if (!adminForce) {
    const recallMinutes = Number(readIm().recallMinutes);
    if (recallMinutes === 0) return { error: '管理员关闭了消息撤回' };
    const createdMs = Date.parse(String(msg.createdAt || ''));
    if (!Number.isFinite(recallMinutes) || recallMinutes < 0
        || !Number.isFinite(createdMs)
        || Date.now() - createdMs > recallMinutes * 60 * 1000) {
      const minutes = Number.isFinite(recallMinutes) && recallMinutes > 0
        ? Math.round(recallMinutes) : 2;
      return { error: '超过 ' + minutes + ' 分钟，不能撤回' };
    }
  }
  msg.recalled = true;
  saveMessagesFile(chat.id, messages);
  if (chat.lastMessageSnapshot
      && String(chat.lastMessageSnapshot.id || '') === String(msg.id || '')) {
    chat.lastMessageSnapshot.recalled = true;
    chat.lastMessageSnapshot.preview = '[消息已撤回]';
    saveChats();
    await fanoutChatRow(chat, false);
  }
  sendToChat(chat, { type: 'recall', chatId: chat.id, messageId: msg.id });
  return { message: msg };
}

"""


def connect_jump() -> paramiko.SSHClient:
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


def connect_cell(jump: paramiko.SSHClient, target: str | None):
    if target is None:
        return jump
    sftp = jump.open_sftp()
    with sftp.open("/root/.ssh/xingyan-cluster") as handle:
        key = paramiko.Ed25519Key.from_private_key(
            io.StringIO(handle.read().decode("utf-8"))
        )
    channel = jump.get_transport().open_channel(
        "direct-tcpip", (target, 22), ("127.0.0.1", 0)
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
        raise RuntimeError((error or output or command).strip())
    return output


def patch_source(source: str) -> str:
    if MARKER in source:
        return source
    start = source.find(START)
    end = source.find(END, max(0, start))
    if start < 0 or end < 0 or end <= start:
        raise RuntimeError("live recall function anchors were not found")
    if source.count(START) != 1:
        raise RuntimeError("live recall function anchor is ambiguous")
    return source[:start] + FIXED_FUNCTION + source[end:]


def wait_for_health(client: paramiko.SSHClient, port: int) -> None:
    run(
        client,
        f"for i in $(seq 1 240); do "
        f"curl -fsS --max-time 2 http://127.0.0.1:{port}/api/health "
        f">/dev/null 2>&1 && exit 0; sleep 1; done; exit 1",
    )


def deploy_cell(name: str, config: dict) -> None:
    jump = connect_jump()
    client = connect_cell(jump, config["host"])
    backup = SERVER + ".bak-recall-v2-" + time.strftime("%Y%m%d-%H%M%S")
    temp = SERVER + ".recall-v2-new.js"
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
                    f"systemctl restart {shard}" for shard in config["shards"]
                ),
            )
        raise
    finally:
        if client is not jump:
            client.close()
        jump.close()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--cells", default="a,b")
    args = parser.parse_args()
    names = [item.strip().lower() for item in args.cells.split(",") if item.strip()]
    unknown = [name for name in names if name not in CELLS]
    if unknown:
        raise SystemExit("unknown cells: " + ", ".join(unknown))
    for name in names:
        deploy_cell(name, CELLS[name])


if __name__ == "__main__":
    main()
