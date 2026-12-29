#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
TIMELINE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)
NEWS = (ROOT / "Sources" / "NewsView.swift").read_text(encoding="utf-8")
NATIVE_PLUS = (ROOT / "Sources" / "NativePlusPanel.swift").read_text(
    encoding="utf-8"
)
NATIVE_HOST = (ROOT / "Sources" / "NativePlusDrawerHost.swift").read_text(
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
    and "PlusDrawerOverlay(" in CHAT
    and "struct PlusDrawerOverlay: View" in NATIVE_HOST
    and "ChatPlusPanelMaterial()" in NATIVE_HOST
    and "ChatEmojiPanelMaterial(shape: AnyShape(shape))" in CHAT
    and "ChatPanelNativeGlassMaterial()" in CHAT,
    "chat must not apply a full page or material edge mask",
)
require(
    "ChatTopFeatherBlur" not in CHAT
    and "ChatTopFeatherBlurUIView" not in CHAT
    and "chatTopNavigation" in CHAT
    and "private var messagesChatHeader: some View" in CHAT
    and "ChatHeaderGlassGroup" not in CHAT
    and "NativeFrostedHeaderMaterial(chrome: prominent)" not in CHAT
    and ".background {\n"
        "                NativeUltraThinFrostedSurface(showsEdge: false)\n"
        "                    .ignoresSafeArea(edges: .top)\n"
        "            }" in CHAT
    and "newsMaskColor" not in CHAT
    and "NewsFeedView(compact: true, transparentChrome: true)" in CHAT
    and "var transparentChrome: Bool = false" in NEWS
    and "background(transparentChrome ? Color.clear : newsPageBg)" in NEWS,
    "chat top may use only one ultra-thin frosted header layer that reaches "
    "into the status-bar time region; thick masks remain forbidden",
)
require(
    "collection.topEdgeEffect.style = .soft" in TIMELINE
    and "collection.bottomEdgeEffect.style = .soft" in TIMELINE
    and "collection.topEdgeEffect.isHidden = true" in TIMELINE
    and "collection.bottomEdgeEffect.isHidden = true" in TIMELINE
    and "configureChatEdgeEffects(collection)" in TIMELINE
    and "private func updateEdgeBlurVisibility" in TIMELINE,
    "iOS 26 must keep the native edge effect configured but hidden so chat "
    "has no opaque full-width edge layer",
)
require(
    "private final class NativeChatEdgeBlurView: UIView" in TIMELINE
    and "private enum NativeChatEdgeBlurSide" in TIMELINE
    and "private let topEdgeBlur = NativeChatEdgeBlurView(side: .top)" in TIMELINE
    and "private let bottomEdgeBlur = NativeChatEdgeBlurView(side: .bottom)" in TIMELINE
    and "final class NativeChatTimelineHostController: UIViewController" in TIMELINE
    and "addChild(collectionController)" in TIMELINE
    and "topEdgeBlur.isHidden = true" in TIMELINE
    and "bottomEdgeBlur.isHidden = true" in TIMELINE
    and "topEdgeBlur.alpha = 0" in TIMELINE
    and "bottomEdgeBlur.alpha = 0" in TIMELINE
    and "host.addSubview(topEdgeBlur)" not in TIMELINE
    and "host.addSubview(bottomEdgeBlur)" not in TIMELINE
    and "let topOverlap = max(" not in TIMELINE
    and "let bottomOverlap = max(" not in TIMELINE
    and "NativeChatFrostedEdgeMaterial" not in TIMELINE
    and "CADisplayLink" not in TIMELINE,
    "chat timeline edges must stay fully transparent with no mask view, "
    "blur layer or continuously-driven animation",
)
require(
    "func attachEdgeBlur(" in TIMELINE
    and "topEdgeBlur.isHidden = true" in TIMELINE
    and "bottomEdgeBlur.isHidden = true" in TIMELINE
    and "topEdgeBlur.alpha = 0" in TIMELINE
    and "bottomEdgeBlur.alpha = 0" in TIMELINE
    and "host.addSubview(topEdgeBlur)" not in TIMELINE
    and "host.addSubview(bottomEdgeBlur)" not in TIMELINE
    and "host.bringSubviewToFront(topEdgeBlur)" not in TIMELINE
    and "host.bringSubviewToFront(bottomEdgeBlur)" not in TIMELINE
    and "let topTarget" not in TIMELINE
    and "let bottomTarget" not in TIMELINE
    and "updateEdgeBlurVisibility(scrollView, active: active)" in TIMELINE
    and "updateEdgeFade" not in TIMELINE,
    "chat top and bottom must remain fully transparent with no mask layer",
)
require(
    "private let edgeFeather = CAGradientLayer()" not in TIMELINE
    and "private func updateViewportFeather(" not in TIMELINE
    and "collection.layer.mask = edgeFeather" not in TIMELINE
    and "let topFades = active && direction < 0" not in TIMELINE
    and "let bottomFades = active && direction > 0" not in TIMELINE
    and "cell.contentView.alpha = 1" in TIMELINE
    and "applyEdgeFade(" not in TIMELINE,
    "chat scrolling must not fade text opacity through a viewport mask or "
    "per-cell dimming at either edge",
)
require(
    "private var chatTopMaskBase: Color" not in CHAT
    and "private var chatBottomMaskBase: Color" not in CHAT
    and "NativeTopScrollRegistry.shared.chat" not in CHAT
    and "composerUsesLightInk ? Color.black : Color.white" not in CHAT,
    "chat header and composer must stay directly on the conversation canvas",
)
require(
    "ChatEmojiPanelMaterial(" in CHAT
    and "shape: AnyShape(composerDockShape)" in CHAT
    and ".clipShape(composerDockShape)" in CHAT
    and "composerDockShape.stroke(" not in CHAT,
    "the composer must keep the shared emoji panel material without "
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
