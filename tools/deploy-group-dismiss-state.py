#!/usr/bin/env python3
"""Deploy the group-dismiss terminal state to the live dual-cell release."""

import io
import time
from pathlib import Path

import paramiko


HOST = "192.140.179.176"
TARGET = "43.242.194.89"
KEY = Path.home() / ".ssh" / "chris_cloud"
SERVER = "/opt/xingyan-dual-cell/release-r1/server.js"
TEMP = SERVER + ".group-dismiss.js"
BACKUP = SERVER + ".bak-group-dismiss-" + time.strftime("%Y%m%d-%H%M%S")
SHARDS = [f"xingyan-dual-cell-a@{index}.service" for index in range(7)]


def connect():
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
    jump_sftp = jump.open_sftp()
    with jump_sftp.open("/root/.ssh/xingyan-cluster") as handle:
        cluster_key = paramiko.Ed25519Key.from_private_key(
            io.StringIO(handle.read().decode("utf-8"))
        )
    channel = jump.get_transport().open_channel(
        "direct-tcpip",
        (TARGET, 22),
        ("127.0.0.1", 0),
    )
    transport = paramiko.Transport(channel)
    transport.start_client(timeout=10)
    transport.auth_publickey("root", cluster_key)
    client = paramiko.SSHClient()
    client._transport = transport
    return jump, client


def run(client: paramiko.SSHClient, command: str) -> str:
    _, stdout, stderr = client.exec_command(command, timeout=60)
    output = stdout.read().decode("utf-8", errors="replace")
    error = stderr.read().decode("utf-8", errors="replace")
    status = stdout.channel.recv_exit_status()
    if status:
        raise RuntimeError((error or output or command).strip())
    return output


def main() -> None:
    jump, client = connect()
    try:
        sftp = client.open_sftp()
        with sftp.open(SERVER, "rb") as handle:
            source = handle.read().decode("utf-8")

        membership = """  const chat = chatById(chatId);
  if (!chat) return { error: '会话不存在' };
  if (!chat.memberIds.includes(user.id)) return { error: '你不在这个会话里' };
"""
        terminal = """  const chat = chatById(chatId);
  if (!chat) return { error: '会话不存在' };
  if (chat.dismissed === true
      || (chat.type === 'group' && !chat.memberIds.length)) {
    return { error: '群聊已解散' };
  }
  if (!chat.memberIds.includes(user.id)) return { error: '你不在这个会话里' };
"""
        summary = """  return {
    id: chat.id,
    type: chat.type,
    title,
"""
        summary_terminal = """  return {
    id: chat.id,
    type: chat.type,
    dismissed: !!chat.dismissed,
    title,
"""

        if terminal not in source:
            if source.count(membership) != 1:
                raise RuntimeError("deliverMessage membership guard is not unique")
            source = source.replace(membership, terminal, 1)
        if summary_terminal not in source:
            if source.count(summary) != 1:
                raise RuntimeError("chatSummary return block is not unique")
            source = source.replace(summary, summary_terminal, 1)

        with sftp.open(TEMP, "wb") as handle:
            handle.write(source.encode("utf-8"))
        sftp.chmod(TEMP, 0o644)
        run(client, f"node --check {TEMP}")
        run(client, f"cp -p {SERVER} {BACKUP}")
        run(client, f"mv {TEMP} {SERVER}")

        try:
            run(client, "systemctl restart " + " ".join(SHARDS))
            time.sleep(5)
            states = run(
                client,
                "systemctl is-active " + " ".join(SHARDS),
            ).splitlines()
            if any(state.strip() != "active" for state in states):
                raise RuntimeError("one or more dual-cell shards are not active")
            run(client, "curl -fsS --max-time 10 http://127.0.0.1:7080/api/health")
        except Exception:
            run(client, f"cp -p {BACKUP} {SERVER}")
            run(client, "systemctl restart " + " ".join(SHARDS))
            raise

        print(f"backup={BACKUP}")
        print("group-dismiss-state: deployed")
    finally:
        client.close()
        jump.close()


if __name__ == "__main__":
    main()
