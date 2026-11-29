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
    and "NativePlusPanel(items:" in CHAT
    and "ChatEmojiPanelMaterial()" in CHAT
    and "ChatPanelNativeGlassMaterial()" in CHAT,
    "chat controls must keep native glass while the composer floats",
)
require(
    "private var chatTopMaskBase: Color" in CHAT
    and "private var chatBottomMaskBase: Color" in CHAT
    and CHAT.count("return C.pageBg") >= 1
    and "topBarUsesLightInk ? Color.black : Color.white" in CHAT
    and "composerUsesLightInk ? Color.black : Color.white" not in CHAT,
    "restored header tint must adapt while the floating composer stays on the canvas",
)
require(
    ".init(color: base.opacity(0.62), location: 0)" in CHAT
    and ".init(color: base.opacity(0.56), location: 0)" in CHAT
    and ".init(color: base.opacity(0.24), location: 0.79)" in CHAT
    and ".init(color: base.opacity(0.22), location: 0.79)" in CHAT
    and ".init(color: base.opacity(0.06), location: 0.93)" in CHAT,
    "the chat header must use a native frosted fade that transmits scrolled text",
)
require(
    CHAT.count("ChatFrostedEdgeMask(edge: .top, base: chatTopMaskBase)") == 1
    and CHAT.count("ChatFrostedEdgeMask(edge: .bottom, base: chatBottomMaskBase)") == 0
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and ".ignoresSafeArea(edges: .bottom)" in CHAT,
    "the original header mask must return without a full-width composer mask",
)
require(
    "python3 tools/verify-chat-edge-masks.py" in WORKFLOW,
    "chat edge mask regression must run in the iOS gate",
)

print("chat-edge-masks: passed")
