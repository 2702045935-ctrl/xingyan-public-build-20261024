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
    and "NativeFrostedHeaderMaterial(chrome: prominent)" in CHAT
    and "newsMaskColor" not in CHAT
    and "NewsFeedView(compact: true, transparentChrome: true)" in CHAT
    and "var transparentChrome: Bool = false" in NEWS
    and "background(transparentChrome ? Color.clear : newsPageBg)" in NEWS,
    "chat top must have no full-width mask or feathered blur layer; only "
    "floating control capsules may carry material, and embedded news chrome "
    "must remain transparent",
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
    and "effect: UIBlurEffect(style: .systemUltraThinMaterial)" in TIMELINE
    and "addSubview(blurView)" in TIMELINE
    and "layer.mask = gradientMask" in TIMELINE
    and "blurView.frame = bounds" in TIMELINE
    and "final class NativeChatTimelineHostController: UIViewController" in TIMELINE
    and "addChild(collectionController)" in TIMELINE
    and "host: host.view" in TIMELINE
    and "UIColor.white.withAlphaComponent(0).cgColor" in TIMELINE
    and "UIColor.white.withAlphaComponent(0.24).cgColor" in TIMELINE
    and "UIColor.white.withAlphaComponent(0.72).cgColor" in TIMELINE
    and "UIColor.white.withAlphaComponent(0.94).cgColor" in TIMELINE
    and "? [strong, midStrong, soft, clear]" in TIMELINE
    and ": [clear, soft, midStrong, strong]" in TIMELINE
    and "gradientMask.locations = [0, 0.34, 0.74, 1]" in TIMELINE
    and "feather: 24" in TIMELINE
    and "min(136, max(48, reservedInset + feather))" in TIMELINE
    and "let topOverlap = max(" in TIMELINE
    and "let bottomOverlap = max(" in TIMELINE
    and "NativeChatFrostedEdgeMaterial" not in TIMELINE
    and "CADisplayLink" not in TIMELINE,
    "the chat must use one transparent native blur layer per viewport edge "
    "with a WeChat-style strong top mask and soft feather into complete "
    "clarity, no opaque tint and no "
    "continuously-driven animation",
)
require(
    "private var topEdgeBlurShown = false" in TIMELINE
    and "private var bottomEdgeBlurShown = false" in TIMELINE
    and "let moving = active ?? (" in TIMELINE
    and "let topTarget = min(1, topOverlap / 14)" in TIMELINE
    and "let bottomTarget = moving && edgeScrollDirection > 0" in TIMELINE
    and "&& edgeScrollDirection > 0" in TIMELINE
    and "view.alpha = target" in TIMELINE
    and "view.alpha = 0" in TIMELINE
    and "private func applyEdgeBlur(" in TIMELINE
    and "updateEdgeBlurVisibility(scrollView, active: active)" in TIMELINE
    and "updateEdgeFade" not in TIMELINE,
    "the WeChat-style top mask must persist while history sits behind the "
    "navigation chrome, while the bottom edge remains movement-reactive",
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
