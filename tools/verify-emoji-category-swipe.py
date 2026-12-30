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
        < PANELS.index("Button(action: onDelete)")
        < PANELS.index("Button(action: onSend)")
        and "Button(action: onDelete)" in PANELS
        and "Button(action: onSend)" in PANELS
        and "Capsule(style: .continuous)" in PANELS
        and "AppSemanticColor.accent" in PANELS,
    "the emoji panel hierarchy must follow WeChat: emoji grid first, "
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
    and "private let panelTabHeight: CGFloat = 42" in PANELS
    and "private var tabSelectionAnimation: Animation" in PANELS
    and "? Color.primary.opacity(" in PANELS
    and "RoundedRectangle(cornerRadius: 16, style: .continuous)" in PANELS
    and "scheme == .dark ? 0.045 : 0.035" in PANELS
    and "Color.primary.opacity(scheme == .dark ? 0.075 : 0.055)"
    in PANELS,
    "the emoji drawer must keep native glass while adding balanced grid "
    "spacing, tactile tile compression and a compact selected-tab rail",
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
require("max(52, (L.width - 48) / 5)" in PANELS
        and "min(64, max(52, (L.width - 48) / 5))" not in PANELS,
        "five sticker columns must fill the panel width without a bottom/right gap")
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
    and "UISelectionFeedbackGenerator().selectionChanged()" in PANELS
    and ".animation(\n            .spring(response: 0.30" not in PANELS
    and "ChatEmojiPanelMaterial(shape: AnyShape(shape))" in CHAT,
    "the emoji panel must support native low, standard and high drag "
    "detents without replacing the existing glass material",
)

print("emoji-category-swipe: passed")
