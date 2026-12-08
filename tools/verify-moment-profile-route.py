#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment profile route verification failed: " + message)


require(
    ".fullScreenCover(item: $nextMoments) { target in" in CORE
    and "MomentsView(target: target)" in CORE
    and "get: { nextMoments != nil }" not in CORE,
    "profile moment routes must own their lifecycle instead of a transient navigation row",
)
require(
    "pendingMoments = u" in CORE
    and "cardUser = nil" in CORE
    and "nextMoments = moments" in CORE,
    "the contact card must hand off to moments exactly once",
)
require(
    "python3 tools/verify-moment-profile-route.py" in WORKFLOW,
    "profile moment route regression must run in the iOS gate",
)

print("moment-profile-route: passed")
