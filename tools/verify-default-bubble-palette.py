#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
THEMES = (ROOT / "Sources" / "ChatThemes.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE_BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("default bubble palette verification failed: " + message)


require(
    "var mine: Color { Color.dyn(0x007AFF, 0x0A84FF) }" in THEMES
    and "var other: Color { Color.dyn(0xFFFFFF, 0x222222) }" in THEMES
    and "var otherInk: Color { Color.dyn(0x17191C, 0xEDF1EE) }" in THEMES
    and "var otherSecondaryInk: Color { Color.dyn(0x666A71, 0xB0B3B8) }" in THEMES
    and "var bubbleBorder: Color { Color.dyn(0x8E9198, 0xA0A3A8) }" in THEMES,
    "the default sent bubble must use high-bright Apple blue in both "
    "appearances while the reply bubble stays clean neutral white",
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
    "? ChatTheme.bubbleMine\n"
        "                            : ChatTheme.bubbleOther" in CHAT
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
    and "Color.black.opacity(dark ? 0.22 : 0.065)" in CHAT,
    "SwiftUI bubbles must consume high-bright iMessage colors, continuous "
    "whole-bubble corners without tails, restrained top light and native shadow",
)
require(
    "python3 tools/verify-default-bubble-palette.py" in WORKFLOW,
    "the default bubble palette regression must run in the iOS gate",
)

print("default-bubble-palette: passed")
