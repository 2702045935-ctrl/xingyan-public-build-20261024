#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
FIELD = (ROOT / "Sources" / "ChatComposerField.swift").read_text(
    encoding="utf-8"
)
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
    and "static let plusControlSide: CGFloat = 36" in CHAT
    and "static let rowSpacing: CGFloat = 8" in CHAT
    and "static let innerHorizontalPadding: CGFloat = 4" in CHAT
    and "static let innerVerticalPadding: CGFloat = 0" in CHAT
    and "static let outerHorizontalPadding: CGFloat = 8" in CHAT
    and "static let outerVerticalPadding: CGFloat = 6" in CHAT,
    "the Messages-style composer must use a 36pt input capsule, 36pt "
    "standalone plus control, 8pt spacing and 6pt outer vertical inset",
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
    "minHeight: ChatComposerMetrics.textFieldMinHeight" in CHAT
    and "width: ChatComposerMetrics.controlSide" in CHAT
    and "height: ChatComposerMetrics.controlSide" in CHAT
    and ".padding(.horizontal, ChatComposerMetrics.innerHorizontalPadding)" in CHAT
    and ".padding(.vertical, ChatComposerMetrics.innerVerticalPadding)" in CHAT,
    "text field, controls, and inset geometry must match the Messages composer",
)
require(
    "@State private var composerFocusScale: CGFloat = 1" in CHAT
    and "@State private var composerSendScale: CGFloat = 1" in CHAT
    and "private func animateComposerFocus(_ focused: Bool)" in CHAT
    and "composerFocusScale = focused ? 0.920 : 0.966" in CHAT
    and "response: focused ? 0.46 : 0.36" in CHAT
    and "dampingFraction: focused ? 0.28 : 0.42" in CHAT
    and "voiceHoldScale = pressed ? 0.920 : 1" in CHAT
    and "dampingFraction: 0.28" in CHAT
    and "response: 0.46" in CHAT
    and "private func animateComposerSend()" in CHAT
    and "composerSendScale = 0.915" in CHAT
    and "dampingFraction: 0.26" in CHAT
    and "response: 0.50" in CHAT
    and "composerTapScale * composerFocusScale * composerSendScale * voiceHoldScale"
    in CHAT,
    "the whole glass composer must use a short compression and native spring "
    "rebound on focus, blur, voice hold and send",
)
require(
    "@State private var composerTapScale: CGFloat = 1" in CHAT
    and "private func animateComposerTapBounce()" in CHAT
    and "composerTapScale = 0.935" in CHAT
    and "response: 0.42" in CHAT
    and "dampingFraction: 0.28" in CHAT
    and "onTapBounce: {" in CHAT
    and "animateComposerTapBounce()" in CHAT
    and "UITapGestureRecognizer(" in FIELD
    and "tap.cancelsTouchesInView = false" in FIELD
    and "shouldRecognizeSimultaneouslyWith" in FIELD
    and "onTapBounce?()" in FIELD,
    "every tap inside the native text field must retrigger a bounded glass "
    "composer compression and spring without blocking cursor or selection",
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
    and "composerPlusControl" in composer_body
    and "NativeMediaGlassSurface(" not in composer_body
    and ".scaleEffect(focused ?" not in composer_body
    and "composerTapScale * composerFocusScale * composerSendScale * voiceHoldScale"
    in composer_body
    and "NativeComposerFrostedMaterial()" not in composer_body
    and 'Image(systemName: "arrow.up")' in composer_body
    and "composerDockShape.stroke(" not in composer_body,
    "the composer must share the emoji panel's native glass without a second "
    "frosted material or custom edge stack",
)
plus_button = CHAT[
    CHAT.index("private var composerPlusButton"):
    CHAT.index("private var activeComposer")
]
plus_icon = CHAT[
    CHAT.index("private var plusIcon"):
    CHAT.index("private func quickChip")
]
require(
    "private struct ComposerStandaloneGlassButtonStyle: ButtonStyle" in CHAT
    and "configuration.isPressed && !reduceMotion ? 0.94 : 1" in CHAT
    and "dampingFraction: 0.58" in CHAT
    and "ComposerStandaloneGlassButtonStyle(reduceMotion: reduceMotion)"
    in plus_button
    and "private var composerPlusButton: some View" in CHAT
    and "shape: AnyShape(Circle())" in CHAT
    and "width: ChatComposerMetrics.plusControlSide" in CHAT
    and "height: ChatComposerMetrics.plusControlSide" in CHAT
    and "ChatEmojiPanelMaterial(" in plus_button
    and plus_button.index("ChatEmojiPanelMaterial(")
    < plus_button.index("ComposerStandaloneGlassButtonStyle")
    and "ComposerIconButtonStyle" not in plus_button
    and "composerPlusControl\n\n                HStack(alignment: .top"
    in composer_body,
    "the Messages-style plus control must stand alone as a 36pt native "
    "glass circle whose whole surface compresses and springs back with a "
    "44pt hit target instead of living inside the input dock",
)
require(
    'Image(systemName: "plus")' in plus_icon
    and ".symbolRenderingMode(.monochrome)" in plus_icon
    and "RemoteImage" not in plus_icon
    and "app.plusButton" not in plus_icon
    and "private struct NativeSystemGlassPlusButton: UIViewRepresentable" in CHAT
    and "UIButton.Configuration.glass()" in CHAT
    and "configuration.cornerStyle = .capsule" in CHAT
    and "NativeSystemGlassPlusButton(\n                active: showPlusDrawer"
    in CHAT
    and "if #available(iOS 26.0, *)" in CHAT,
    "the standalone plus glyph must use the native SF Symbol plus instead "
    "of a configurable remote image, and iOS 26 must render the control "
    "through the native UIButton glass configuration",
)
require(
    "return .systemFont(ofSize: scaled, weight: .regular)" in FIELD
    and "paragraph.lineSpacing = 1.5" in FIELD
    and "view.typingAttributes = composerTypingAttributes(" in FIELD
    and ".font(Font(chatComposerUIFont()))" in CHAT,
    "composer text and placeholder must share native SF typography and spacing",
)
require(
    "python3 tools/verify-chat-composer-apple-metrics.py" in WORKFLOW,
    "composer size regression must run in the iOS gate",
)

print("chat-composer-apple-metrics: passed")
