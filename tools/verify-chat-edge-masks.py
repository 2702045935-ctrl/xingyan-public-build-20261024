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
    and "materialStrength: 0.34" in CHAT
    and "washStrength: 0.10" in CHAT
    and "NativeScrollEdgeElementBridge(" in CHAT
    and "NativeTopScrollRegistry.shared.chat = scrollView" in CHAT
    and "NativeBottomGlassMask" not in CHAT
    and "struct NativeTopGlassMask" in (
        ROOT / "Sources" / "NavGlass.swift"
    ).read_text(encoding="utf-8"),
    "the chat header must use the system scroll edge effect with a thin legacy fallback",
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
    "var materialStrength: Double = 1" in NAV
    and "var washStrength: Double = 1" in NAV
    and "private var materialOpacity: Double" in NAV
    and "private var washOpacity: Double" in NAV
    and "NativeFrostedHeaderMaterial()\n                                        .opacity(materialOpacity)" in NAV
    and "weak var chat: UIScrollView?" in NAV
    and "} else if #available(iOS 26.0, *) {\n                        NativeScrollEdgeElementBridge(" in CHAT
    and "struct NativeBottomGlassMask" not in NAV,
    "iOS 26 must use Apple's native scroll-edge glass with a thin legacy fallback",
)

print("chat-edge-masks: passed")
