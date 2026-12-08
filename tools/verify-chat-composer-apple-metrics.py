#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("Apple composer metrics verification failed: " + message)


require(
    "private enum ChatComposerMetrics" in CHAT
    and "static let textFieldMinHeight: CGFloat = 36" in CHAT
    and "static let controlSide: CGFloat = 34" in CHAT
    and "static let rowSpacing: CGFloat = 6" in CHAT
    and "static let outerHorizontalPadding: CGFloat = 8" in CHAT
    and "static let outerVerticalPadding: CGFloat = 6" in CHAT,
    "the Messages-style composer must share one precise size and spacing system",
)
require(
    "private struct FiveBarVoiceGlyph: View" in CHAT
    and "[8.0, 15.0, 22.0, 13.0, 7.0]" in CHAT
    and "FiveBarVoiceGlyph(ink: composerUtilityInk)" in CHAT
    and 'Image(systemName: "mic.fill")' not in CHAT,
    "the voice entry must use five native-height bars instead of a microphone symbol",
)
require(
    "minHeight: ChatComposerMetrics.textFieldMinHeight" in CHAT
    and "width: ChatComposerMetrics.controlSide" in CHAT
    and "height: ChatComposerMetrics.controlSide" in CHAT
    and ".padding(.horizontal, ChatComposerMetrics.innerHorizontalPadding)" in CHAT
    and ".padding(.vertical, ChatComposerMetrics.innerVerticalPadding)" in CHAT,
    "text field, controls, and inset geometry must match the Messages composer",
)
require(
    "python3 tools/verify-chat-composer-apple-metrics.py" in WORKFLOW,
    "composer size regression must run in the iOS gate",
)

print("chat-composer-apple-metrics: passed")
