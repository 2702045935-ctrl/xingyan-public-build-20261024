#!/usr/bin/env python3
"""Aggregate the platform baseline release gates from diagnostic reports."""

from __future__ import annotations

import argparse
import json
import time
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]


def load(root: Path, name: str):
    path = root / "diagnostics" / name
    data = json.loads(path.read_text(encoding="utf-8"))
    return path, data


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--out",
        default="diagnostics/platform-baseline-release-gate-20261204.json",
    )
    args = parser.parse_args()
    required = {
        "fourCellWebSocket": "platform-round3-four-cell-websocket-20261204.json",
        "websocketKeepalive": "platform-round4-long-connection-soak-20261204.json",
        "tenMinuteSoak": "platform-round5-ten-minute-soak-20261204.json",
        "hundredKConnections": "platform-round6-100k-connections-20261204.json",
        "gracefulDrain": "platform-round7-graceful-drain-20261204.json",
        "physicalNetworkFault": "physical-network-round8-fault-drill-20261204.json",
        "hundredKTenMinuteSoak": "platform-round9-100k-ten-minute-soak-20261204.json"
    }
    gates = {}
    failures = []
    for code, name in required.items():
        try:
            path, data = load(ROOT, name)
            passed = data.get("pass") is True
            gates[code] = {
                "report": str(path.relative_to(ROOT)),
                "pass": passed
            }
            if not passed:
                failures.append(code)
        except Exception as error:
            gates[code] = {
                "report": "diagnostics/" + name,
                "pass": False,
                "error": f"{type(error).__name__}: {error}"
            }
            failures.append(code)

    result = {
        "version": 1,
        "generatedAt": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "scope": "isolated platform baseline gates; not a production traffic canary",
        "gates": gates,
        "failedGates": failures,
        "platformBaselineReady": len(failures) == 0,
        "readyForControlledProductionCanary": len(failures) == 0,
        "productionTrafficFailoverExecuted": False,
        "wechatProductParity": False,
        "notes": [
            "Physical fault injection used a temporary non-production port.",
            "The 100k soak used isolated local processes.",
            "A controlled production canary and real-device/operator review are still required."
        ]
    }
    text = json.dumps(result, indent=2, ensure_ascii=False)
    print(text)
    target = Path(args.out)
    if not target.is_absolute():
        target = ROOT / target
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(text + "\n", encoding="utf-8")
    raise SystemExit(0 if result["platformBaselineReady"] else 2)


if __name__ == "__main__":
    main()
