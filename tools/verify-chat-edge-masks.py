#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
TIMELINE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat edge mask verification failed: " + message)


require(
    "NativeChatFrostedEdgeMaterial" not in CHAT
    and "ChatFrostedEdgeMask" not in CHAT
    and "NativeTopGlassMask" not in CHAT
    and "NativeScrollEdgeElementBridge" not in CHAT
    and "NativeBottomGlassMask" not in CHAT
    and "NativePlusPanel(items:" in CHAT
    and "ChatEmojiPanelMaterial(shape: AnyShape(shape))" in CHAT
    and "ChatPanelNativeGlassMaterial()" in CHAT,
    "chat must not apply a full page or material edge mask",
)
require(
    "ChatRollingEdgeBlur(" not in CHAT
    and "struct ChatRollingEdgeBlur: UIViewRepresentable" not in (
        ROOT / "Sources" / "NavGlass.swift"
    ).read_text(encoding="utf-8"),
    "chat text must fade at the viewport edge without an overlay blur mask",
)
require(
    "private let edgeFeather = CAGradientLayer()" in TIMELINE
    and "collection.layer.mask = edgeFeather" in TIMELINE
    and "edgeFeather.locations = [0, 0.014, 0.07, 0.88, 0.986, 1]" in TIMELINE
    and "cell.contentView.alpha = 1" in TIMELINE
    and "applyEdgeFade(" not in TIMELINE,
    "chat text must feather continuously at the viewport edges without "
    "dimming whole message cells",
)
require(
    "private var chatTopMaskBase: Color" not in CHAT
    and "private var chatBottomMaskBase: Color" not in CHAT
    and "NativeTopScrollRegistry.shared.chat" not in CHAT
    and "composerUsesLightInk ? Color.black : Color.white" not in CHAT,
    "chat header and composer must stay directly on the conversation canvas",
)
require(
    "NativeMediaGlassSurface(" in CHAT
    and "interactive: true" in CHAT
    and "clear: true" in CHAT
    and "tint: composerGlassTint" in CHAT
    and ".clipShape(composerDockShape)" in CHAT
    and "composerDockShape.stroke(" not in CHAT,
    "the composer must keep one self-contained native glass surface without "
    "a page-edge mask",
)
require(
    "NativeTopGlassMask" not in CHAT
    and "NativeScrollEdgeElementBridge" not in CHAT
    and "ChatFrostedEdgeMask(edge: .bottom" not in CHAT
    and ".safeAreaInset(edge: .top, spacing: 0)" not in CHAT
    and ".safeAreaInset(edge: .bottom, spacing: 0)" not in CHAT
    and ".overlay(alignment: .top)" in CHAT
    and ".overlay(alignment: .bottom)" in CHAT
    and "reservedTopInset: chatHeaderOverlayHeight" in CHAT
    and "chatComposerOverlayHeight" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and ".ignoresSafeArea(edges: .bottom)" in CHAT,
    "chat chrome must float over the timeline instead of reserving masked page edges",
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
    and "NativeFrostedHeaderMaterial()" in NAV
    and "NativeComposerFrostedMaterial()" in NAV
    and ".opacity(materialOpacity)" in NAV
    and "weak var chat: UIScrollView?" not in NAV
    and "struct NativeBottomGlassMask" not in NAV,
    "shared masks may remain for other pages but must not bind or render inside chat",
)

print("chat-edge-masks: passed")
