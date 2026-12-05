#!/usr/bin/env python3
"""Read-only cross-host network matrix probe.

This does not apply firewall rules. It records the physical route, RTT/loss and
reachable production shard ports before any disruptive maintenance-window test.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import time
from pathlib import Path

import paramiko


def run(client: paramiko.SSHClient, command: str, timeout: float = 20.0):
    started = time.monotonic()
    _, stdout, stderr = client.exec_command(command, timeout=timeout)
    out = stdout.read().decode("utf-8", "replace")
    err = stderr.read().decode("utf-8", "replace")
    code = stdout.channel.recv_exit_status()
    return {
        "command": command,
        "exitCode": code,
        "stdout": out.strip(),
        "stderr": err.strip(),
        "elapsedMs": round((time.monotonic() - started) * 1000, 2),
    }


def connect(host: str, key: Path, username: str, timeout: float):
    client = paramiko.SSHClient()
    client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    client.connect(
        hostname=host,
        username=username,
        key_filename=str(key),
        timeout=timeout,
        auth_timeout=timeout,
        banner_timeout=timeout,
        look_for_keys=False,
        allow_agent=False,
    )
    return client


def execute_probe(host: str, peer: str, key: Path, username: str, timeout: float):
    started = time.monotonic()
    result = {"host": host, "peer": peer, "connected": False}
    client = None
    try:
        client = connect(host, key, username, timeout)
        result["connected"] = True
        identity = run(client, "hostname; uname -sr; uptime -p")
        route = run(client, f"ip -4 route get {peer}")
        ping = run(
            client,
            f"ping -n -c 20 -i 0.1 -W 1 {peer}",
            timeout=12,
        )
        ports = {}
        for port in (7080, 7180, 7280, 7380, 7480, 7580, 7680):
            check = run(
                client,
                f"timeout 2 bash -c '</dev/tcp/{peer}/{port}' >/dev/null 2>&1",
                timeout=4,
            )
            ports[str(port)] = check["exitCode"] == 0
        packet_match = re.search(
            r"(\d+(?:\.\d+)?)%\s*packet loss",
            ping["stdout"],
            re.IGNORECASE,
        )
        rtt_match = re.search(
            r"rtt min/avg/max/[^\s=]+ = "
            r"([\d.]+)/([\d.]+)/([\d.]+)/([\d.]+)",
            ping["stdout"],
            re.IGNORECASE,
        )
        result.update(
            {
                "identity": identity,
                "route": route,
                "ping": ping,
                "packetLossPercent": float(packet_match.group(1))
                if packet_match
                else None,
                "rttMs": {
                    "min": float(rtt_match.group(1)),
                    "avg": float(rtt_match.group(2)),
                    "max": float(rtt_match.group(3)),
                    "mdev": float(rtt_match.group(4)),
                }
                if rtt_match
                else None,
                "shardPorts": ports,
            }
        )
    except Exception as error:
        result["error"] = f"{type(error).__name__}: {error}"
    finally:
        if client:
            client.close()
        result["elapsedMs"] = round((time.monotonic() - started) * 1000, 2)
    return result


def execute_hop_probe(relay: str, target: str, key: Path, username: str, timeout: float):
    client = None
    result = {"relay": relay, "target": target, "connected": False}
    try:
        client = connect(relay, key, username, timeout)
        key_check = run(
            client,
            "test -r /root/.ssh/xingyan-cluster && echo xingyan-cluster "
            "|| (test -r /root/.ssh/chris_cloud && echo chris_cloud || true)",
        )
        key_name = key_check["stdout"].splitlines()[0] if key_check["stdout"] else ""
        if not key_name:
            result["error"] = "relay has no configured cluster SSH key"
            return result
        identity = run(
            client,
            f"ssh -i /root/.ssh/{key_name} -o BatchMode=yes "
            f"-o StrictHostKeyChecking=accept-new -o ConnectTimeout={int(timeout)} "
            f"{username}@{target} 'hostname; uname -sr; uptime -p'",
            timeout=timeout + 8,
        )
        route = run(
            client,
            f"ssh -i /root/.ssh/{key_name} -o BatchMode=yes "
            f"-o StrictHostKeyChecking=accept-new -o ConnectTimeout={int(timeout)} "
            f"{username}@{target} 'ip -4 route get {relay}'",
            timeout=timeout + 8,
        )
        result.update(
            {
                "connected": identity["exitCode"] == 0,
                "keyName": key_name,
                "identity": identity,
                "route": route,
            }
        )
    except Exception as error:
        result["error"] = f"{type(error).__name__}: {error}"
    finally:
        if client:
            client.close()
    return result


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--host-a", default="43.242.194.89")
    parser.add_argument("--host-b", default="192.140.179.176")
    parser.add_argument(
        "--key",
        default=str(Path(os.environ["USERPROFILE"]) / ".ssh" / "chris_cloud"),
    )
    parser.add_argument("--username", default="root")
    parser.add_argument("--timeout", type=float, default=8)
    parser.add_argument("--report", default="")
    args = parser.parse_args()
    key = Path(args.key).expanduser()
    if not key.exists():
        raise SystemExit(f"SSH key not found: {key}")

    probes = [
        execute_probe(args.host_a, args.host_b, key, args.username, args.timeout),
        execute_probe(args.host_b, args.host_a, key, args.username, args.timeout),
    ]
    hop_probe = None
    if not probes[0]["connected"] and probes[1]["connected"]:
        hop_probe = execute_hop_probe(
            args.host_b,
            args.host_a,
            key,
            args.username,
            args.timeout,
        )
    report = {
        "version": 1,
        "generatedAt": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "scope": "read-only physical route, packet-loss and shard-port probe",
        "disruptiveNetworkChanges": False,
        "hosts": [args.host_a, args.host_b],
        "probes": probes,
        "peerHopProbe": hop_probe,
        "checks": {
            "bothHostsReachable": (
                (probes[0].get("connected") and probes[1].get("connected"))
                or bool(
                    hop_probe
                    and hop_probe.get("connected")
                    and probes[1].get("connected")
                )
            ),
            "hostAReachableDirectly": bool(probes[0].get("connected")),
            "hostAReachableThroughPeer": bool(
                probes[0].get("connected")
                or (hop_probe and hop_probe.get("connected"))
            ),
            "packetLossMeasured": all(
                row.get("packetLossPercent") is not None
                for row in probes
                if row.get("connected")
            ),
            "lossBelowOnePercent": all(
                (row.get("packetLossPercent") or 0) < 1
                for row in probes
                if row.get("connected")
            ),
            "routesPresent": bool(
                probes[1].get("route", {}).get("exitCode") == 0
                and (not hop_probe or hop_probe.get("route", {}).get("exitCode") == 0)
            ),
            "activeShardPortsObserved": any(
                any(row.get("shardPorts", {}).values())
                for row in probes
                if row.get("connected")
            ),
        },
    }
    report["ok"] = all(report["checks"].values())
    text = json.dumps(report, indent=2, ensure_ascii=False)
    print(text)
    if args.report:
        target = Path(args.report)
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text + "\n", encoding="utf-8")
    raise SystemExit(0 if report["ok"] else 2)


if __name__ == "__main__":
    main()
