#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
THEMES = (ROOT / "Sources" / "ChatThemes.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("default bubble palette verification failed: " + message)


require(
    "case .whatsapp: return Color.dyn(0x245D55, 0x205D55)" in THEMES
    and "case .whatsapp: return Color.dyn(0xF6F7F4, 0x242628)" in THEMES,
    "the default theme must use the smoked jade and paper graphite palette",
)
require(
    'UIConfig.color("bubbleMineColor", 0x245D55, 0x205D55)' in CORE
    and 'UIConfig.fixedDark("bubbleOtherColor", 0xF6F7F4, 0x242628)' in CORE,
    "legacy bubble fallbacks must match the selected default preset",
)
require(
    ".fill(ChatTheme.bubbleMine)" in CHAT
    and ".fill(ChatTheme.bubbleOther)" in CHAT
    and "BubbleFill(mine: mine, tail: showTail, glass: false)" in CHAT,
    "SwiftUI bubbles must consume the shared default colors without translucent drift",
)
require(
    "python3 tools/verify-default-bubble-palette.py" in WORKFLOW,
    "the default bubble palette regression must run in the iOS gate",
)

print("default-bubble-palette: passed")
