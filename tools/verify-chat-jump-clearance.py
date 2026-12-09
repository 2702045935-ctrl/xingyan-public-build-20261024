#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat jump clearance verification failed: " + message)


require(
    "private var chatFloatingComposerClearance: CGFloat" in CHAT
    and "max(72, chatComposerOverlayHeight + 8)" in CHAT
    and ".padding(.bottom, chatFloatingComposerClearance + 12)" in CHAT
    and "bottomGap: chatFloatingComposerClearance" in CHAT,
    "the jump control and native bottom spacer must share measured composer clearance",
)
require(
    "python3 tools/verify-chat-jump-clearance.py" in WORKFLOW,
    "chat floating-control clearance regression must run in the iOS gate",
)

print("chat-jump-clearance: passed")
