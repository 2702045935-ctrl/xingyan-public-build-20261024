#!/usr/bin/env python3
"""Deploy user-controlled unpin state to both live dual-cell nodes."""

from __future__ import annotations

import io
import os
import re
import time
from pathlib import Path

import paramiko


JUMP_HOST = "192.140.179.176"
CELL_A_HOST = "43.242.194.89"
CELL_B_DIRECT = "192.140.179.176"
CLOUD_KEY = Path.home() / ".ssh" / "chris_cloud"
SERVER = "/opt/xingyan-dual-cell/release-r1/server.js"
TEMP = SERVER + ".unpin-all.tmp.js"
CELLS = {
    "a": {
        "target": CELL_A_HOST,
        "node": "/opt/node24/bin/node",
        "services": [f"xingyan-dual-cell-a@{i}.service" for i in range(7)],
        "ports": [17080 + i * 100 for i in range(7)],
    },
    "b": {
        "target": None,
        "node": "/opt/xingyan-prod-replica/runtime/bin/node",
        "services": [f"xingyan-dual-cell-b@{i}.service" for i in range(7)],
        "ports": [19080 + i * 100 for i in range(7)],
    },
}


def connect(target: str | None) -> tuple[paramiko.SSHClient, paramiko.SSHClient]:
    jump = paramiko.SSHClient()
    jump.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    jump.connect(
        JUMP_HOST,
        username="root",
        key_filename=str(CLOUD_KEY),
        timeout=10,
        banner_timeout=10,
        auth_timeout=10,
    )
    if not target:
        return jump, jump
    with jump.open_sftp().open("/root/.ssh/xingyan-cluster") as handle:
        cluster_key = paramiko.Ed25519Key.from_private_key(
            io.StringIO(handle.read().decode("utf-8"))
        )
    channel = jump.get_transport().open_channel(
        "direct-tcpip", (target, 22), ("127.0.0.1", 0)
    )
    transport = paramiko.Transport(channel)
    transport.start_client(timeout=10)
    try:
        transport.auth_publickey("root", cluster_key)
    except paramiko.AuthenticationException:
        password = os.environ.get("XINGYAN_ROOT_PASSWORD", "")
        if not password:
            raise
        transport.close()
        channel = jump.get_transport().open_channel(
            "direct-tcpip", (target, 22), ("127.0.0.1", 0)
        )
        transport = paramiko.Transport(channel)
        transport.start_client(timeout=10)
        transport.auth_password("root", password)
    client = paramiko.SSHClient()
    client._transport = transport
    return jump, client


def run(client: paramiko.SSHClient, command: str, timeout: int = 300) -> str:
    _, stdout, stderr = client.exec_command(command, timeout=timeout)
    output = stdout.read().decode("utf-8", errors="replace")
    error = stderr.read().decode("utf-8", errors="replace")
    status = stdout.channel.recv_exit_status()
    if status:
        raise RuntimeError((error or output or command).strip())
    return output


def patched(source: str) -> str:
    result = source
    startup = (
        "      if (!set.has(u.id)) { set.add(u.id); chat.pinnedFor = "
        "Array.from(set); chatChanged = true; }"
    )
    if startup in result:
        result = result.replace(
            startup, "      /* 用户取消置顶后，重启不得强制加回。 */", 1
        )
    main_pattern = re.compile(
        r"    const hasBot = chat\.memberIds\.map\(findUser\)"
        r"\.some\(\(u\) => u && u\.bot\);\n"
        r"    if \(hasBot\) \{\n"
        r"      set\.add\(user\.id\);[^\n]*\n"
        r"    \} else if \(body\.pinned === false\) \{"
    )
    result, main_count = main_pattern.subn(
        "    if (body.pinned === false) {", result, count=1
    )
    if main_count != 1:
        raise RuntimeError("server patch mismatch: main pin route")
    shard_pattern = re.compile(
        r"      const hasBot = chat\.memberIds\.map\(findUser\)"
        r"\.some\(\(u\) => u && u\.bot\);\n"
        r"      if \(hasBot \|\| body\.pinned === true\) \{"
    )
    result, shard_count = shard_pattern.subn(
        "      if (body.pinned === true) {", result, count=1
    )
    if "parsed.pathname === '/__shard/chat-pin'" in result and shard_count != 1:
        raise RuntimeError("server patch mismatch: shard pin route")
    result, forced_count = re.subn(
        r"forced: hasBot", "forced: false", result
    )
    if forced_count < 1:
        raise RuntimeError("server patch mismatch: forced pin response")
    return result


def wait_health(client: paramiko.SSHClient, port: int) -> None:
    run(
        client,
        "for i in $(seq 1 240); do "
        f"curl -fsS --max-time 2 http://127.0.0.1:{port}/api/health "
        ">/dev/null 2>&1 && exit 0; sleep 1; done; exit 1",
    )


def deploy_cell(name: str, config: dict) -> None:
    jump, client = connect(config["target"])
    backup = SERVER + ".bak-unpin-all-" + time.strftime("%Y%m%d-%H%M%S")
    started = 0
    try:
        with client.open_sftp().open(SERVER, "rb") as handle:
            source = handle.read().decode("utf-8")
        target_source = patched(source)
        run(client, f"cp -a {SERVER} {backup}")
        with client.open_sftp().open(TEMP, "wb") as handle:
            handle.write(target_source.encode("utf-8"))
        run(client, f"{config['node']} --check {TEMP}")
        run(client, f"mv {TEMP} {SERVER}")
        for service, port in zip(config["services"], config["ports"]):
            started += 1
            run(client, f"systemctl restart {service}")
            wait_health(client, port)
        print(f"cell-{name}: deployed and verified ({len(config['services'])} shards)")
    except Exception:
        if started:
            try:
                run(client, f"cp -a {backup} {SERVER}")
                for service, port in zip(
                    config["services"][:started], config["ports"][:started]
                ):
                    run(client, f"systemctl restart {service}")
                    wait_health(client, port)
            except Exception as rollback_error:
                print(f"cell-{name}: rollback failed: {rollback_error}")
        raise
    finally:
        client.close()
        jump.close()


def main() -> None:
    for name in ("a", "b"):
        deploy_cell(name, CELLS[name])
    print("unpin-all deployment complete")


if __name__ == "__main__":
    main()
