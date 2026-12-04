#!/usr/bin/env python3
"""Scoped cross-host network fault drill.

The drill starts a temporary TCP listener on host A, verifies it through host B,
installs a dedicated OUTPUT firewall chain matching only that temporary port,
verifies connection failure, removes the chain, and verifies recovery.

The default mode is a dry-run. Pass --execute to apply the scoped firewall rule.
"""

from __future__ import annotations

import argparse
import json
import os
import random
import shlex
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


def nested_ssh(relay: paramiko.SSHClient, host: str, key_name: str,
               username: str, timeout: float, remote_command: str):
    command = (
        f"ssh -i /root/.ssh/{key_name} -o BatchMode=yes "
        f"-o StrictHostKeyChecking=accept-new -o ConnectTimeout={int(timeout)} "
        f"{username}@{host} {shlex.quote(remote_command)}"
    )
    return run(relay, command, timeout + 12)


def attempt_connections(relay: paramiko.SSHClient, target: str, port: int,
                        attempts: int = 8):
    command = (
        f"ok=0; fail=0; "
        f"for i in $(seq 1 {attempts}); do "
        f"if timeout 1 bash -c '</dev/tcp/{target}/{port}' "
        f">/dev/null 2>&1; then ok=$((ok+1)); "
        f"else fail=$((fail+1)); fi; sleep 0.1; done; "
        f'echo "ok=$ok fail=$fail"'
    )
    result = run(relay, command, timeout=12)
    values = {}
    for token in result["stdout"].split():
        if "=" in token:
            name, value = token.split("=", 1)
            if value.isdigit():
                values[name] = int(value)
    return {
        "ok": values.get("ok", 0),
        "fail": values.get("fail", 0),
        "attempts": attempts,
        "commandResult": result,
    }


def cleanup_firewall(relay: paramiko.SSHClient, target: str, port: int,
                     chain: str, tag: str):
    match = (
        f"-d {target}/32 -p tcp --dport {port} "
        f"-m comment --comment {tag} -j {chain}"
    )
    commands = [
        f"iptables -w 5 -D OUTPUT {match} 2>/dev/null || true",
        f"iptables -w 5 -F {chain} 2>/dev/null || true",
        f"iptables -w 5 -X {chain} 2>/dev/null || true",
    ]
    return [run(relay, command, timeout=12) for command in commands]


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
    parser.add_argument("--port", type=int, default=0)
    parser.add_argument("--execute", action="store_true")
    parser.add_argument(
        "--report",
        default="diagnostics/physical-network-fault-drill-20261204.json",
    )
    args = parser.parse_args()
    key = Path(args.key).expanduser()
    if not key.exists():
        raise SystemExit(f"SSH key not found: {key}")
    port = args.port or random.randint(45000, 55000)
    if port < 40000 or port > 60000:
        raise SystemExit("test port must be between 40000 and 60000")
    if port in {7080, 7180, 7280, 7380, 7480, 7580, 7680}:
        raise SystemExit("refusing to use a production shard port")

    nonce = os.urandom(4).hex()
    chain = ("XYR8" + nonce).upper()
    tag = "xingyan-r8-" + nonce
    relay = None
    server_pid = ""
    firewall_installed = False
    ingress_installed = False
    cleanup = []
    report = {
        "version": 1,
        "generatedAt": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "scope": "temporary high test port only; production ports untouched",
        "execute": args.execute,
        "hostA": args.host_a,
        "hostB": args.host_b,
        "testPort": port,
        "firewallChain": chain,
    }
    try:
        relay = connect(args.host_b, key, args.username, args.timeout)
        key_check = run(
            relay,
            "test -r /root/.ssh/xingyan-cluster && echo xingyan-cluster "
            "|| (test -r /root/.ssh/chris_cloud && echo chris_cloud || true)",
        )
        key_name = key_check["stdout"].splitlines()[0] if key_check["stdout"] else ""
        if not key_name:
            raise RuntimeError("relay has no configured cluster SSH key")
        port_check = nested_ssh(
            relay, args.host_a, key_name, args.username, args.timeout,
            f"if ss -ltn | awk '{{print $4}}' | grep -q ':{port}$'; "
            f"then echo busy; else echo free; fi",
        )
        report["relayKeyName"] = key_name
        report["preflight"] = {
            "identityB": run(relay, "hostname; uname -sr"),
            "identityA": nested_ssh(
                relay, args.host_a, key_name, args.username, args.timeout,
                "hostname; uname -sr",
            ),
            "portCheck": port_check,
            "iptablesAvailable": run(
                relay, "command -v iptables >/dev/null && echo yes || echo no"
            ),
        }
        if port_check["stdout"].strip() != "free":
            raise RuntimeError(f"temporary test port is busy: {port}")
        if args.execute:
            ingress_match = (
                f"-s {args.host_b}/32 -p tcp --dport {port} "
                f"-m comment --comment {tag} -j ACCEPT"
            )
            ingress = nested_ssh(
                relay, args.host_a, key_name, args.username, args.timeout,
                f"iptables -w 5 -I INPUT 1 {ingress_match}",
            )
            report["temporaryIngressRule"] = ingress
            ingress_installed = ingress["exitCode"] == 0
            if not ingress_installed:
                raise RuntimeError("temporary ingress rule installation failed")
            log_file = f"/tmp/{tag}.log"
            remote = (
                f"nohup python3 -m http.server {port} --bind 0.0.0.0 "
                f">{log_file} 2>&1 & echo $!"
            )
            start_server = nested_ssh(
                relay, args.host_a, key_name, args.username, args.timeout,
                remote,
            )
            server_pid = start_server["stdout"].splitlines()[-1].strip()
            report["temporaryServer"] = start_server
            time.sleep(0.5)
            baseline = attempt_connections(relay, args.host_a, port)
            report["baseline"] = baseline
            if baseline["ok"] < 1:
                raise RuntimeError("temporary test port was not reachable baseline")

            match = (
                f"-d {args.host_a}/32 -p tcp --dport {port} "
                f"-m comment --comment {tag} -j {chain}"
            )
            install = [
                run(relay, f"iptables -w 5 -N {chain}"),
                run(relay, f"iptables -w 5 -A {chain} -j DROP"),
                run(relay, f"iptables -w 5 -I OUTPUT 1 {match}"),
            ]
            report["firewallInstall"] = install
            firewall_installed = all(row["exitCode"] == 0 for row in install)
            if not firewall_installed:
                raise RuntimeError("firewall chain installation failed")
            blocked = attempt_connections(relay, args.host_a, port)
            report["blocked"] = blocked
            if blocked["ok"] != 0:
                raise RuntimeError("test port remained reachable while blocked")

            cleanup = cleanup_firewall(
                relay, args.host_a, port, chain, tag
            )
            firewall_installed = False
            report["firewallCleanup"] = cleanup
            time.sleep(0.3)
            recovered = attempt_connections(relay, args.host_a, port)
            report["recovered"] = recovered
            if recovered["ok"] < 1:
                raise RuntimeError("test port did not recover after firewall cleanup")
        report["pass"] = bool(
            not args.execute
            or (
                report.get("baseline", {}).get("ok", 0) > 0
                and report.get("blocked", {}).get("ok", 0) == 0
                and report.get("recovered", {}).get("ok", 0) > 0
            )
        )
    except Exception as error:
        report["error"] = f"{type(error).__name__}: {error}"
        report["pass"] = False
    finally:
        if relay and firewall_installed:
            try:
                cleanup = cleanup_firewall(
                    relay, args.host_a, port, chain, tag
                )
                report["finallyCleanup"] = cleanup
            except Exception as error:
                report["finallyCleanupError"] = str(error)
        if relay and ingress_installed:
            try:
                ingress_match = (
                    f"-s {args.host_b}/32 -p tcp --dport {port} "
                    f"-m comment --comment {tag} -j ACCEPT"
                )
                report["ingressCleanup"] = nested_ssh(
                    relay, args.host_a, report.get("relayKeyName", ""),
                    args.username, args.timeout,
                    f"iptables -w 5 -D INPUT {ingress_match}",
                )
            except Exception as error:
                report["ingressCleanupError"] = str(error)
        if relay and server_pid:
            try:
                report["serverCleanup"] = nested_ssh(
                    relay, args.host_a, report.get("relayKeyName", ""),
                    args.username, args.timeout,
                    f"kill {int(server_pid)} 2>/dev/null || true",
                )
            except Exception as error:
                report["serverCleanupError"] = str(error)
        if relay:
            relay.close()
        text = json.dumps(report, indent=2, ensure_ascii=False)
        print(text)
        target = Path(args.report)
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text + "\n", encoding="utf-8")
    raise SystemExit(0 if report.get("pass") else 2)


if __name__ == "__main__":
    main()
