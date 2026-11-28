#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
STATIC = (ROOT / "Sources" / "NativeStaticList.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("duplicate message id safety verification failed: " + message)


require(
    CHAT.count("uniquingKeysWith: { _, latest in latest }") >= 3
    and "Dictionary(uniqueKeysWithValues: messages.map { ($0.id, $0) })" not in CHAT,
    "chat history merges must keep the newest row when duplicate message IDs arrive",
)
require(
    STATIC.count("uniquingKeysWith: { _, latest in latest }") >= 2
    and "uniqueKeysWithValues: nextOrder.enumerated()" not in STATIC
    and "Dictionary(uniqueKeysWithValues: next.map" not in STATIC,
    "native static list must tolerate duplicate data IDs without trapping",
)
require(
    "python3 tools/verify-duplicate-message-id-safety.py" in WORKFLOW,
    "duplicate message ID crash regression must run in the iOS gate",
)

print("duplicate-message-id-safety: passed")
