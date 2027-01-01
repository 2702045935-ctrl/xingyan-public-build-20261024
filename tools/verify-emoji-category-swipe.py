#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("emoji category swipe verification failed: " + message)


require("@ViewBuilder\n    private var activePanelPage: some View" in PANELS
        and "activePanelPage\n                .frame(maxWidth: .infinity, maxHeight: .infinity)"
            in PANELS,
        "emoji categories must keep the active-page-only panel renderer")
require(
    PANELS.index("activePanelPage\n                .frame")
        < PANELS.index("ScrollViewReader { tabProxy in")
        < PANELS.index("onDelete()")
        < PANELS.index("onSend()")
        and "onDelete()" in PANELS
        and "onSend()" in PANELS
        and 'Image(systemName: "delete.left")' in PANELS
        and "Capsule(style: .continuous)" in PANELS
        and "AppSemanticColor.accent" in PANELS,
    "the emoji panel hierarchy must follow iMessage: emoji grid first, "
    "category rail below it, then a fixed delete-left/send-right action dock",
)
require("ScrollViewReader { tabProxy in" in PANELS
        and "tabProxy.scrollTo(value, anchor: .center)" in PANELS
        and ".id(singleTabIndex)" in PANELS,
        "the category strip must follow the selected page and scroll horizontally")
require(
    "private struct EmojiPanelTilePressStyle: ButtonStyle" in PANELS
    and "configuration.isPressed ? 0.075 : 0" in PANELS
    and "configuration.isPressed && !reduceMotion ? 0.90 : 1" in PANELS
    and "GridItem(.flexible(), spacing: 2)" in PANELS
    and "count: 8" in PANELS
    and "private let panelTabHeight: CGFloat = 42" in PANELS
    and "private var tabSelectionAnimation: Animation" in PANELS
    and "? Color.primary.opacity(" in PANELS
    and "RoundedRectangle(cornerRadius: 13, style: .continuous)" in PANELS
    and "scheme == .dark ? 0.11 : 0.065" in PANELS
    and "scheme == .dark ? 0.045 : 0.035" not in PANELS
    and "Color.primary.opacity(scheme == .dark ? 0.075 : 0.055)"
    in PANELS
    and 'tabButton(1, Tr("笑脸"), "face.smiling")' in PANELS
    and 'tabButton(2, Tr("赞"), "hand.thumbsup")' in PANELS
    and 'tabButton(3, Tr("表情包"), "square.grid.2x2")' in PANELS
    and "SystemHaptics.selection()" in PANELS,
    "the emoji drawer must keep native glass while adding balanced grid "
    "spacing, Apple SF Symbols, tactile tile compression and one clear "
    "selected-tab rail without an extra inner card",
)
require("StickerThumb(url: pack.icon, fillsFrame: true)" in PANELS
        and "StickerThumb(url: sticker, fillsFrame: true)" in PANELS
        and "contentMode: fillsFrame ? .scaleAspectFill : .scaleAspectFit" in PANELS,
        "category thumbnails and GIFs must fill one identical square slot")
require("final class VisibilityAwareAnimatedImageView: UIImageView" in PANELS
        and "scroll.observe(\\.contentOffset" in PANELS
        and "scroll.observe(\\.isDragging" in PANELS
        and "scroll.observe(\\.isDecelerating" in PANELS
        and "observedScrollView?.isDragging == true" in PANELS
        and "stopAnimating()" in PANELS
        and "startAnimating()" in PANELS,
        "GIFs must pause offscreen and throughout dragging or deceleration")
require("private final class StickerAnimationBudget" in PANELS
        and "private let limit = 4" in PANELS
        and "guard active.count < limit else { return false }" in PANELS,
        "the visible GIF panel must cap concurrent animated decoders")
require("min(86, max(64, (L.width - 56) / 4))" in PANELS
        and "LazyVGrid(columns: stickerCols, spacing: 10)" in PANELS,
        "four larger iMessage sticker columns must fill the panel width")
require(
    "struct ChatEmojiPanelMaterial" in PANELS
    and "NativeUltraThinFrostedSurface(" in PANELS
    and "private var composerPanelSurface" in CHAT
    and "if panel == .emoji" in CHAT
    and "ChatEmojiPanelMaterial(shape: AnyShape(shape))" in CHAT
    and ".clipShape(shape)" in CHAT
    and ".padding(.horizontal, XDesign.Space.sm)" in CHAT,
    "the emoji panel must float on one native iOS 27 glass sheet",
)
require(
    "private var minimumHeight: CGFloat" in PANELS
    and "private var maximumHeight: CGFloat" in PANELS
    and "private var resolvedHeight: CGFloat" in PANELS
    and "struct NativePanelResizeHandle: UIViewRepresentable" in PANELS
    and "UIPanGestureRecognizer" in PANELS
    and "dragStartHeight - translation" in PANELS
    and "[minimumHeight, standardHeight, maximumHeight]" in PANELS
    and ".frame(height: resolvedHeight)" in PANELS
    and "accessibilityTitle: Tr(\"调整表情面板高度\")\n            )\n            .frame(height: 18)" in PANELS
    and "accessibilityTraits = .adjustable" in PANELS
    and "override func accessibilityIncrement()" in PANELS
    and ".interactiveSpring(" in PANELS
    and "SystemHaptics.selection()" in PANELS
    and ".animation(\n            .spring(response: 0.30" not in PANELS
    and "ChatEmojiPanelMaterial(shape: AnyShape(shape))" in CHAT,
    "the emoji panel must support native low, standard and high drag "
    "detents without replacing the existing glass material",
)
require(
    "var pitch: CGFloat = 0" in PANELS
    and PANELS.count("rotation3DEffect(") >= 2
    and "axis: (x: 1, y: 0, z: 0)" in PANELS
    and "axis: (x: 0, y: 1, z: 0)" in PANELS
    and "private struct EmojiPanelMotionTrail: View" in PANELS
    and "private struct EmojiPanelMotionTrace: Shape" in PANELS
    and "traceTrigger &+= 1" in PANELS
    and "private static func plan(\n"
        "        for motion: StickerEmojiEffect.Motion" in PANELS
    and "func fourBeat(" in PANELS
    and PANELS.count("return fourBeat(") >= 15
    and "settleDelay: UInt64 = 96_000_000" in PANELS
    and "EmojiPanelGlyphPose(flip: 360)" in PANELS
    and "EmojiPanelGlyphPose(rotation: .pi * 2)" in PANELS
    and "case .lightning:" in PANELS
    and "path.addLine(to: CGPoint(x: w * 0.46, y: h * 0.98))" in PANELS
    and "CGPoint(x: w * 0.92, y: h * 0.18)" in PANELS
    and "CGRect(x: w * 0.10, y: h * 0.28, width: w * 0.80, height: h * 0.44)"
        in PANELS
    and "for index in 0..<10" in PANELS
    and "path.addLine(to: CGPoint(x: w * 0.52, y: h * 0.92))" in PANELS
    and "for index in 0..<6" in PANELS,
    "every emoji tile must own a multi-beat 3D pitch/yaw/roll choreography "
    "and a semantic gesture trace; flip completes a true Y-axis turn, spin "
    "completes a full turn, while blades, lightning, lunar, solar, heartbreak "
    "and cold keep distinct traces rather than one shared explosion",
)

print("emoji-category-swipe: passed")
