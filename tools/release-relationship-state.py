#!/usr/bin/env python3
import io
import time
from pathlib import Path

import paramiko


ROOT = Path(__file__).resolve().parents[1]
SERVER_DIR = ROOT / "server"
JUMP_HOST = "192.140.179.176"
TARGET_HOST = "43.242.194.89"
APP_DIR = "/opt/xingyan-dual-cell/release-r1"
CLOUD_KEY = Path.home() / ".ssh" / "chris_cloud"


def exec_checked(client, command, timeout=120):
    _, stdout, stderr = client.exec_command(command, timeout=timeout)
    output = stdout.read().decode("utf-8", errors="replace")
    error = stderr.read().decode("utf-8", errors="replace")
    status = stdout.channel.recv_exit_status()
    if status != 0:
        raise RuntimeError(
            f"remote command failed ({status}): {command}\n{output}\n{error}"
        )
    return output


def cluster_key(host_client):
    sftp = host_client.open_sftp()
    with sftp.open("/root/.ssh/xingyan-cluster") as handle:
        return paramiko.Ed25519Key.from_private_key(
            io.StringIO(handle.read().decode("utf-8"))
        )


def connect_via_jump(jump, target_host, key):
    channel = jump.get_transport().open_channel(
        "direct-tcpip",
        (target_host, 22),
        ("127.0.0.1", 0),
    )
    transport = paramiko.Transport(channel)
    transport.start_client(timeout=10)
    transport.auth_publickey("root", key)
    client = paramiko.SSHClient()
    client._transport = transport
    return client


def local_release_files():
    files = [path for path in SERVER_DIR.glob("*.js") if path.is_file()]
    files.extend(
        path for path in (SERVER_DIR / "lib").glob("*.js")
        if path.is_file()
    )
    return files


def upload_release(client, stamp):
    staging = f"{APP_DIR}/.relationship-release-{stamp}"
    backup = f"{APP_DIR}/backups/relationship-release-{stamp}"
    exec_checked(client, f"rm -rf '{staging}' '{backup}'")
    exec_checked(client, f"mkdir -p '{staging}/lib' '{backup}/lib'")
    sftp = client.open_sftp()
    try:
        for path in local_release_files():
            relative = path.relative_to(SERVER_DIR).as_posix()
            remote = f"{staging}/{relative}"
            sftp.put(str(path), remote)
            sftp.chmod(remote, 0o644)
    finally:
        sftp.close()
    exec_checked(client, f"node --check '{staging}/server.js'")
    return staging, backup


def install_staging(client, staging, backup):
    exec_checked(
        client,
        f"cd '{APP_DIR}' && "
        f"for f in $(cd '{staging}' && find . -type f | sed 's#^./##'); do "
        "if [ -f \"$f\" ]; then mkdir -p \""
        f"{backup}/$(dirname \"$f\")\"; cp -a \"$f\" \"{backup}/$f\"; fi; "
        "done",
        timeout=240,
    )
    exec_checked(client, f"cp -a '{staging}/.' '{APP_DIR}/'", timeout=240)


def restart_and_verify(client, service_prefix, health_ports):
    for shard in range(7):
        exec_checked(
            client,
            f"systemctl restart '{service_prefix}@{shard}.service'",
        )
    time.sleep(3)
    active = exec_checked(
        client,
        " ".join(
            f"systemctl is-active '{service_prefix}@{shard}.service'"
            for shard in range(7)
        ),
    ).split()
    if len(active) != 7 or any(value != "active" for value in active):
        raise RuntimeError(f"{service_prefix} failed to stay active: {active}")
    health = exec_checked(
        client,
        "for p in " + " ".join(str(port) for port in health_ports) + "; "
        "do curl -fsS \"http://127.0.0.1:$p/api/health\" >/dev/null "
        "|| exit 1; done",
        timeout=120,
    )
    return health


def rollback(client, backup, service_prefix):
    exec_checked(client, f"cp -a '{backup}/.' '{APP_DIR}/'", timeout=240)
    for shard in range(7):
        exec_checked(
            client,
            f"systemctl restart '{service_prefix}@{shard}.service'",
        )


def release_host(client, service_prefix, health_ports, stamp):
    staging, backup = upload_release(client, stamp)
    try:
        install_staging(client, staging, backup)
        restart_and_verify(client, service_prefix, health_ports)
        print(f"{service_prefix}: relationship state release active")
    except Exception:
        rollback(client, backup, service_prefix)
        raise


def main():
    stamp = time.strftime("%Y%m%d-%H%M%S")
    jump = paramiko.SSHClient()
    jump.load_system_host_keys()
    jump.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    jump.connect(
        JUMP_HOST,
        username="root",
        key_filename=str(CLOUD_KEY),
        timeout=10,
        banner_timeout=10,
        auth_timeout=10,
    )
    try:
        key = cluster_key(jump)
        cell_a = connect_via_jump(jump, TARGET_HOST, key)
        try:
            release_host(
                cell_a,
                "xingyan-dual-cell-a",
                [17080, 17180, 17280, 17380, 18699, 18799, 18899],
                stamp,
            )
        finally:
            cell_a.close()
        release_host(
            jump,
            "xingyan-dual-cell-b",
            [15299, 15399, 15499, 15599, 19480, 19580, 19680],
            stamp,
        )
    finally:
        jump.close()


if __name__ == "__main__":
    main()
