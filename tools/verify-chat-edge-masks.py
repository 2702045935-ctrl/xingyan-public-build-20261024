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
    and "strength: 0.16" in CHAT
    and "NativeBottomGlassMask(" in CHAT
    and "strength: 0.10" in CHAT
    and "struct NativeTopGlassMask" in (
        ROOT / "Sources" / "NavGlass.swift"
    ).read_text(encoding="utf-8"),
    "the chat header and composer edge must reuse barely visible native feathering",
)
require(
    "color: base.opacity(scheme == .dark" in (
        ROOT / "Sources" / "NavGlass.swift"
    ).read_text(encoding="utf-8")
    and "NativeMediaGlassSurface(" in CHAT
    and "clear: true" in CHAT
    and "(baseFrosted ? 0.96 : 0.78)" in (
        ROOT / "Sources" / "NavGlass.swift"
    ).read_text(encoding="utf-8")
    and "shape: AnyShape(composerDockShape)" in CHAT
    and "composerBarShape.stroke(" in CHAT
    and "tint: composerGlassTint" in CHAT
    and ".clipShape(composerDockShape)" in CHAT,
    "chat chrome must keep a translucent top mask and a self-contained rounded composer dock",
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

NAV = (ROOT / "Sources" / "NavGlass.swift").read_text(encoding="utf-8")
require(
    "var strength: Double = 1" in NAV
    and "private var featherOpacity: Double" in NAV
    and ".opacity(reduceTransparency ? 1 : featherOpacity)" in NAV
    and "struct NativeBottomGlassMask: View" in NAV
    and "max(0.03, min(1, strength))" in NAV,
    "chat edge feathering must stay nearly invisible while preserving Reduce Transparency",
)

print("chat-edge-masks: passed")
