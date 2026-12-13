#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
DESIGN = (ROOT / "Sources" / "XDesign.swift").read_text(encoding="utf-8")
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
    and "index == 2 ? 1 : 0.82" not in CHAT
    and ".frame(width: 2.2, height: height)" in CHAT
    and "ink.opacity(0.76)" in CHAT
    and ".compositingGroup()" in CHAT
    and 'Image(systemName: "mic.fill")' not in CHAT,
    "the voice entry must use five native-height bars instead of a microphone symbol",
)
require(
    "private struct QChatEmojiGlyph: View" in CHAT
    and "private struct QChatSmileShape: Shape" in CHAT
    and CHAT.count("QChatEmojiGlyph(") == 2
    and "active ? 1.055 : 1" in CHAT
    and "active ? -2.2 : 0" in CHAT
    and 'Image(systemName: "face.smiling")' not in CHAT,
    "the composer smile control must use the custom Q face and retain "
    "native press feedback and active-state motion",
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
    "focused && !reduceMotion ? 1 : 0.994" in CHAT
    and ".interactiveSpring(" in CHAT
    and "dampingFraction: 0.76" in CHAT,
    "the input capsule must use a restrained native focus spring",
)
require(
    "func xHitExpansion(" in DESIGN
    and CHAT.count(".xHitExpansion()") >= 6,
    "34pt visual composer controls must retain a 44pt system hit target",
)
composer_body = CHAT[
    CHAT.index("private var activeComposer"):
    CHAT.index("private var composerPanelSurface")
]
require(
    "ChatEmojiPanelMaterial(" in composer_body
    and "shape: AnyShape(composerDockShape)" in composer_body
    and "NativeMediaGlassSurface(" not in composer_body
    and ".scaleEffect(focused ?" not in composer_body
    and "NativeComposerFrostedMaterial()" not in composer_body
    and 'Image(systemName: "arrow.up")' in composer_body
    and "composerDockShape.stroke(" not in composer_body,
    "the composer must share the emoji panel's native glass without a second "
    "frosted material or custom edge stack",
)
require(
    "return .systemFont(ofSize: scaled, weight: .regular)" in (
        ROOT / "Sources" / "ChatComposerField.swift"
    ).read_text(encoding="utf-8")
    and "paragraph.lineSpacing = 1.5" in (
        ROOT / "Sources" / "ChatComposerField.swift"
    ).read_text(encoding="utf-8")
    and "view.typingAttributes = composerTypingAttributes(" in (
        ROOT / "Sources" / "ChatComposerField.swift"
    ).read_text(encoding="utf-8")
    and ".font(Font(chatComposerUIFont()))" in CHAT,
    "composer text and placeholder must share native SF typography and spacing",
)
require(
    "python3 tools/verify-chat-composer-apple-metrics.py" in WORKFLOW,
    "composer size regression must run in the iOS gate",
)

print("chat-composer-apple-metrics: passed")
