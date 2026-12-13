#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
THEMES = (ROOT / "Sources" / "ChatThemes.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("default bubble palette verification failed: " + message)


require(
    "case .whatsapp: return Color.dyn(0xFFD60A, 0xFFD60A)" in THEMES
    and "case .whatsapp: return Color.dyn(0xF6F7F4, 0x242628)" in THEMES,
    "the default sent bubble must use highlighter yellow with the graphite reply bubble",
)
require(
    'UIConfig.color("bubbleMineColor", 0xFFD60A, 0xFFD60A)' in CORE
    and 'UIConfig.fixedDark("bubbleOtherColor", 0xF6F7F4, 0x242628)' in CORE,
    "legacy bubble fallbacks must match the selected default preset",
)
require(
    "var mineInk: Color" in THEMES
    and "case .whatsapp: return Color.dyn(0x151515, 0x151515)" in THEMES
    and "static var mineInk: Color { preset.mineInk }" in CHAT
    and "mine ? ChatTheme.mineInk : ChatTheme.ink" in CHAT
    and "? UIColor(ChatTheme.mineInk)" in NATIVE,
    "highlighter yellow sent bubbles must use readable black text in native and SwiftUI rows",
)
require(
    ".fill(ChatTheme.bubbleMine)" in CHAT
    and ".fill(receivedSurface)" in CHAT
    and "let base = UIColor(ChatTheme.bubbleOther).resolvedColor(with: traits)"
    in CHAT
    and "let top = base.chatMixed(with: .white" in CHAT
    and "let bottom = base.chatMixed(with: .black" in CHAT
    and "BubbleFill(mine: mine, tail: showTail, glass: false)" in CHAT,
    "SwiftUI reply bubbles must derive only from the shared default color without "
    "translucent drift",
)
require(
    "private let receivedBubbleGradient = CAGradientLayer()" in NATIVE
    and "bubbleView.layer.addSublayer(receivedBubbleGradient)\n"
    "        bubbleView.layer.addSublayer(bubbleLayer)" in NATIVE
    and "receivedBubbleGradient.masksToBounds = true" in NATIVE
    and "receivedBubbleMask" not in NATIVE
    and "bubbleView.layer.shadowPath = receivedShadow ? path.cgPath : nil" in NATIVE
    and "&& !model.sticker" in NATIVE
    and "&& model.galleryPaths.count <= 1" in NATIVE,
    "native reply bubbles need a clipped system gradient, a hairline above the "
    "fill, and an explicit shadow path for stable scrolling",
)
require(
    "python3 tools/verify-default-bubble-palette.py" in WORKFLOW,
    "the default bubble palette regression must run in the iOS gate",
)

print("default-bubble-palette: passed")
