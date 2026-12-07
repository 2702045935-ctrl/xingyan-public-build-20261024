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
    "NativeChatFrostedEdgeMaterial" not in CHAT
    and "ChatFrostedEdgeMask" not in CHAT
    and "NativeTopGlassMask(active: true" in CHAT
    and "NativePlusPanel(items:" in CHAT
    and "ChatEmojiPanelMaterial(shape: AnyShape(shape))" in CHAT
    and "ChatPanelNativeGlassMaterial()" in CHAT,
    "chat controls must use the shared page-native top mask",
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
    "base: chatTopMaskBase" in CHAT
    and "struct NativeTopGlassMask" in (
        ROOT / "Sources" / "NavGlass.swift"
    ).read_text(encoding="utf-8"),
    "the chat header must reuse the same native frosted fade as the main pages",
)
require(
    "color: base.opacity(scheme == .dark" in (
        ROOT / "Sources" / "NavGlass.swift"
    ).read_text(encoding="utf-8")
    and "NativeMediaGlassSurface(" in CHAT
    and "clear: true" in CHAT
    and "chatBottomMaskBase.opacity(" in CHAT
    and ".opacity(reduceTransparency ? 1 : 0.86)" in (
        ROOT / "Sources" / "NavGlass.swift"
    ).read_text(encoding="utf-8")
    and "color: .clear, location: 0" in CHAT
    and "shape: AnyShape(composerDockShape)" in CHAT
    and "composerBarShape.stroke(" in CHAT
    and "tint: composerGlassTint" in CHAT,
    "chat chrome must keep a translucent top mask and a clear floating composer dock",
)
require(
    CHAT.count("NativeTopGlassMask(active: true") == 1
    and "ChatFrostedEdgeMask(edge: .bottom" not in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and ".ignoresSafeArea(edges: .bottom)" in CHAT,
    "the original header mask must return without a full-width composer mask",
)
require(
    "python3 tools/verify-chat-edge-masks.py" in WORKFLOW,
    "chat edge mask regression must run in the iOS gate",
)

print("chat-edge-masks: passed")
