#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONFIG = (ROOT / "Sources" / "StressTestConfiguration.swift").read_text(
    encoding="utf-8"
)
FIXTURE = (ROOT / "Sources" / "MessageStressFixture.swift").read_text(
    encoding="utf-8"
)
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("eager stress verification failed: " + message)


require(
    'environment["XINGYAN_STRESS_EAGER"]' in CONFIG
    and "eagerMessageMaterialization" in CONFIG,
    "stress harness must expose an explicit eager materialisation switch",
)
require(
    "StressTestConfiguration.eagerMessageMaterialization && all" not in FIXTURE
    and "let cap = max(1, min(500, limit))" in FIXTURE,
    "stress mode must never materialise the complete chat in one request",
)
require(
    "private var activeInitialMessageWindow: Int" in CHAT
    and "private let chatHistoryPageSize = 100" in CHAT
    and "private let initialMessageWindow = 100" in CHAT
    and "MessageStressFixture.count" not in CHAT[
        CHAT.index("private var activeInitialMessageWindow: Int"):
        CHAT.index("private var oldestHistorySeq: Int")
    ],
    "stress chat must start from one page and consume history incrementally",
)
require(
    "python3 tools/verify-stress-eager-100k.py" in WORKFLOW,
    "eager 100k stress regression must run in the iOS gate",
)

print("stress-eager-100k: passed")
