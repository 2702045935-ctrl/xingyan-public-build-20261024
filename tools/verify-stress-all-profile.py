#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONFIG = (ROOT / "Sources" / "StressTestConfiguration.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("all-pressure profile verification failed: " + message)


require(
    'profile == "all-pressure"' in CONFIG
    and "allPressure ? 100_000 : 0" in CONFIG
    and "allPressure ? 3_000_000 : nil" in CONFIG
    and "allPressure ? 10_000 : nil" in CONFIG
    and "allPressure ? 300_000 : nil" in CONFIG
    and "allPressure ? 20_000 : 1" in CONFIG
    and "allPressure ? 10_000 : 8" in CONFIG
    and "allPressure ? 10_000 : 0" in CONFIG
    and "static let groupPickerCount: Int" in CONFIG
    and "return allPressure\n            ||" in CONFIG
    and "if allPressure { return true }" in CONFIG,
    "the all-pressure profile must activate conversations, messages, groups, moments, contacts, nearby, games and music",
)
require(
    "XINGYAN_STRESS_PROFILE" in CONFIG
    and "stressProfile:" in WORKFLOW
    and "STRESS_PROFILE_INPUT" in WORKFLOW
    and "Set :XINGYAN_STRESS_PROFILE" in WORKFLOW,
    "the stress profile must be injectable into the signed test IPA",
)
require(
    "private static let hardCap = 7_000_000" in CONFIG
    and "stressMomentCount:" in WORKFLOW
    and "STRESS_MOMENT_COUNT_INPUT" in WORKFLOW
    and "Set :XINGYAN_MOMENT_STRESS" in WORKFLOW,
    "the stress build must accept a seven-million-row Moments fixture",
)
require(
    "python3 tools/verify-stress-all-profile.py" in WORKFLOW,
    "all-pressure profile regression must run in the iOS gate",
)

print("stress-all-profile: passed")
