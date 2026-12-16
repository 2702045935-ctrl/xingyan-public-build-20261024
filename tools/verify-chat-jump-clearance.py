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
    and "L.height - max(64, L.safeTop) - 72" in CHAT
    and "min(180, max(72, chatComposerOverlayHeight + 8))" not in CHAT
    and "private var chatFloatingControlBottomInset: CGFloat" in CHAT
    and "chatComposerOverlayHeight + 12" in CHAT
    and ".padding(.bottom, chatFloatingControlBottomInset)" in CHAT
    and "bottomGap: chatFloatingComposerClearance" in CHAT,
    "the jump control must sit 12pt above the measured composer while the list keeps its own clearance",
)
require(
    "python3 tools/verify-chat-jump-clearance.py" in WORKFLOW,
    "chat floating-control clearance regression must run in the iOS gate",
)

print("chat-jump-clearance: passed")
