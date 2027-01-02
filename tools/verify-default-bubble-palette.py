#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
THEMES = (ROOT / "Sources" / "ChatThemes.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE_BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
SCENE = (ROOT / "Sources" / "ChatWallpaperEffect.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("default bubble palette verification failed: " + message)


def relative_luminance(rgb: int) -> float:
    channels = [(rgb >> 16) & 0xFF, (rgb >> 8) & 0xFF, rgb & 0xFF]
    linear = []
    for value in channels:
        component = value / 255
        linear.append(
            component / 12.92
            if component <= 0.04045
            else ((component + 0.055) / 1.055) ** 2.4
        )
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


def contrast(first: int, second: int) -> float:
    high = max(relative_luminance(first), relative_luminance(second))
    low = min(relative_luminance(first), relative_luminance(second))
    return (high + 0.05) / (low + 0.05)


require(
    "var canvas: Color { Color.dyn(0xE5E5EA, 0x000000) }" in THEMES
    and "Color(hex: 0xE5E5EA)" in SCENE
    and contrast(0xFFFFFF, 0xE5E5EA) >= 1.24,
    "the basic light chat canvas must stay one step darker than pure white "
    "so borderless white reply bubbles remain clearly visible",
)
require(
    "var mine: Color { Color.dyn(0x007AFF, 0x0A84FF) }" in THEMES
    and "var other: Color { Color.dyn(0xFFFFFF, 0x26262A) }" in THEMES
    and "var otherTop:" not in THEMES
    and "var otherBottom:" not in THEMES
    and "var otherInk: Color { Color.dyn(0x000000, 0xF5F5F7) }" in THEMES
    and "var otherSecondaryInk: Color { Color.dyn(0x8E8E93, 0xB3B3B8) }" in THEMES
    and "var bubbleBorder: Color { Color.dyn(0x8E9198, 0xA0A3A8) }" in THEMES,
    "the default sent bubble must use high-bright Apple blue in both "
    "appearances while the light reply bubble is pure white and the dark "
    "reply bubble keeps its clean neutral tone",
)
require(
    "struct BubbleRimShape: Shape" not in CHAT
    and "ChatTheme.bubbleOtherTop" not in CHAT
    and "ChatTheme.bubbleOtherBottom" not in CHAT
    and "bubbleGradientLayer" not in NATIVE_BUBBLE
    and "bubbleRimLayer" not in NATIVE_BUBBLE
    and "otherMaterialBubble" not in NATIVE_BUBBLE
    and "Color.white.opacity(dark ? 0.085 : 0.68)" not in CHAT
    and "withAlphaComponent(dark ? 0.085 : 0.68)" not in NATIVE_BUBBLE
    and "shape.fill(ChatTheme.bubbleOther)" in CHAT
    and "? (model.mine ? (dark ? 0.20 : 0.10) : 0)"
    in NATIVE_BUBBLE,
    "received bubbles must be one clean flat pure-white fill in light mode "
    "without gradients, borders, white rims, duplicate strokes or visible "
    "shadow",
)
require(
    'UIConfig.color("bubbleMineColor", 0x007AFF, 0x0A84FF)' in CORE
    and "C.bubbleOther" not in CHAT
    and "C.bubbleOther" not in NATIVE_BUBBLE,
    "live bubbles must consume the selected theme preset instead of an "
    "unused legacy reply fallback",
)
require(
    "var mineInk: Color" in THEMES
    and "var mineInk: Color { Color.dyn(0xFFFFFF, 0xFFFFFF) }" in THEMES
    and "var mineSecondaryInk: Color { Color.dyn(0xEAF4FF, 0xEAF4FF) }" in THEMES
    and "static var mineInk: Color { preset.mineInk }" in CHAT
    and "mine ? ChatTheme.mineInk : ChatTheme.ink" in CHAT
    and "? UIColor(ChatTheme.mineInk)" in NATIVE_BUBBLE
    and "bubbleSheenLayer" not in NATIVE_BUBBLE
    and "bubbleView.layer.shadowOpacity = materialBubble" in NATIVE_BUBBLE
    and "bubbleView.layer.shadowPath = path.cgPath" in NATIVE_BUBBLE
    and "subtleBubbleBorder" in NATIVE_BUBBLE
    and "bubbleLayer.lineWidth" in NATIVE_BUBBLE
    and "cgPath: RoundedRectangle(" in NATIVE_BUBBLE
    and "style: .continuous" in NATIVE_BUBBLE,
    "high-bright sent bubbles must use continuous iMessage corners, clean "
    "inner edge and a path-backed subtle shadow in native and SwiftUI rows",
)
require(
    "shape.fill(ChatTheme.bubbleMine)" in CHAT
    and "BubbleFill(mine: mine, tail: showTail, glass: false)" in CHAT
    and "let shape = BubbleShape(\n"
        "                    mine: mine,\n"
        "                    tail: false" in CHAT
    and "RoundedRectangle(\n"
        "            cornerRadius: r,\n"
        "            style: .continuous\n"
        "        ).path(in: rect)" in CHAT
    and "Color.white.opacity(dark ? 0.12 : 0.10)" in CHAT
    and ".blendMode(.softLight)" in CHAT
    and "Color(uiColor: .systemBlue)\n"
        "                            .opacity(dark ? 0.22 : 0.14)" in CHAT,
    "SwiftUI bubbles must consume high-bright iMessage colors, continuous "
    "whole-bubble corners without tails, restrained top light and native shadow",
)
require(
    "python3 tools/verify-default-bubble-palette.py" in WORKFLOW,
    "the default bubble palette regression must run in the iOS gate",
)

print("default-bubble-palette: passed")
