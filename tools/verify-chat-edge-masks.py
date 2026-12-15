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
    "collection.topEdgeEffect.style = .soft" in TIMELINE
    and "collection.bottomEdgeEffect.style = .soft" in TIMELINE
    and "collection.topEdgeEffect.isHidden = true" in TIMELINE
    and "collection.bottomEdgeEffect.isHidden = true" in TIMELINE
    and "configureChatEdgeEffects(collection)" in TIMELINE
    and "if #available(iOS 26.0, *) {\n                collection.layer.mask = nil"
    in TIMELINE,
    "iOS 26 must keep the native edge effect configured but hidden so chat "
    "has no opaque full-width edge layer",
)
require(
    "private final class NativeChatEdgeBlurView: UIView" in TIMELINE
    and "effect: UIBlurEffect(style: .systemUltraThinMaterial)" in TIMELINE
    and "addSubview(blurView)" in TIMELINE
    and "layer.mask = gradientMask" in TIMELINE
    and "blurView.frame = bounds" in TIMELINE
    and "UIColor.white.withAlphaComponent(0).cgColor" in TIMELINE
    and "UIColor.white.withAlphaComponent(0.14).cgColor" in TIMELINE
    and "UIColor.white.withAlphaComponent(0.42).cgColor" in TIMELINE
    and "gradientMask.colors = [strong, soft, clear, clear]" in TIMELINE
    and "gradientMask.colors = [clear, clear, soft, strong]" in TIMELINE
    and "let topTarget = min(1, topOverlap / 18)" in TIMELINE
    and "let bottomTarget = min(1, bottomOverlap / 18)" in TIMELINE
    and "CADisplayLink" not in TIMELINE,
    "chat must mask a separate native ultra-thin blur container so the edge "
    "never paints a solid band, with no continuously-driven animation",
)
require(
    "private var lightEdgeBlurShown = false" in TIMELINE
    and "let lightScrollOnly = parent.dark != true" in TIMELINE
    and "let moving = active ?? (" in TIMELINE
    and "let shouldShow = moving && (topTarget > 0 || bottomTarget > 0)"
    in TIMELINE
    and "self.topEdgeBlur.alpha = 0" in TIMELINE
    and "self.bottomEdgeBlur.alpha = 0" in TIMELINE
    and "self.topEdgeBlur.alpha = topTarget" in TIMELINE
    and "self.bottomEdgeBlur.alpha = bottomTarget" in TIMELINE
    and "updateEdgeBlurVisibility(scroll, active: active)" in TIMELINE
    and "private func updateEdgeFade(_ scroll: UIScrollView, active: Bool)"
    in TIMELINE,
    "light chat must show the same translucent edge material on both sides only "
    "while the conversation is moving, then reveal the original canvas at rest",
)
require(
    "private let edgeFeather = CAGradientLayer()" in TIMELINE
    and "collection.layer.mask = edgeFeather" in TIMELINE
    and "edgeFeather.locations = [0, 0.014, 0.07, 0.88, 0.986, 1]" in TIMELINE
    and "cell.contentView.alpha = 1" in TIMELINE
    and "applyEdgeFade(" not in TIMELINE,
    "older systems must keep the alpha feather without dimming whole cells",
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
