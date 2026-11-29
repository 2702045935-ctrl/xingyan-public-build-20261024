#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat edge mask verification failed: " + message)


require(
    "private struct NativeChatFrostedEdgeMaterial" in CHAT
    and ".systemThinMaterialDark" in CHAT
    and ".systemThinMaterialLight" in CHAT
    and "private struct ChatFrostedEdgeMask" in CHAT
    and "let edge: ChatWallpaperEdge" in CHAT
    and "let base: Color" in CHAT
    and "if reduceTransparency {\n                    base" in CHAT,
    "chat must use native top chrome and a system thin-material bottom edge",
)
require(
    "private var chatTopMaskBase: Color" in CHAT
    and "private var chatBottomMaskBase: Color" in CHAT
    and CHAT.count("return C.pageBg") >= 2
    and "topBarUsesLightInk ? Color.black : Color.white" not in CHAT
    and "composerUsesLightInk ? Color.black : Color.white" not in CHAT,
    "chat masks must stay on the system canvas and ignore wallpaper extension colors",
)
require(
    CHAT.count("ChatFrostedEdgeMask(edge: .top, base: chatTopMaskBase)") == 0
    and CHAT.count("ChatFrostedEdgeMask(edge: .bottom, base: chatBottomMaskBase)") == 1
    and ".toolbarBackground(.automatic, for: .navigationBar)" in CHAT
    and "edge == .top\n                    ? [" in CHAT
    and ".init(color: base.opacity(0.90), location: 0)" in CHAT
    and ".init(color: base.opacity(0.94), location: 1)" in CHAT,
    "the native header and native-material composer mask must not use a custom top mask",
)
require(
    "python3 tools/verify-chat-edge-masks.py" in WORKFLOW,
    "chat edge mask regression must run in the iOS gate",
)

print("chat-edge-masks: passed")
