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
    "private enum ChatChromeMetrics" in CHAT
    and "static let hitTarget: CGFloat = 44" in CHAT
    and "static let headerControl: CGFloat = 44" in CHAT
    and "static let headerAvatar: CGFloat = 50" in CHAT
    and "static let messagesHeaderMinHeight: CGFloat = 84" in CHAT
    and "static let floatingControl: CGFloat = 40" in CHAT
    and "static let floatingSegmentHeight: CGFloat = 42" in CHAT
    and "static let composerVisual: CGFloat = 40" in CHAT
    and "private enum ChatComposerMetrics" in CHAT
    and "static let textFieldMinHeight: CGFloat = ChatChromeMetrics.composerVisual" in CHAT
    and "static let controlSide: CGFloat = 36" in CHAT
    and "static let plusControlSide: CGFloat = 36" in CHAT
    and "static let rowSpacing: CGFloat = 8" in CHAT
    and "static let controlSpacing: CGFloat = 2" in CHAT
    and "static let innerHorizontalPadding: CGFloat = 4" in CHAT
    and "static let innerVerticalPadding: CGFloat = 0" in CHAT
    and "static let outerHorizontalPadding: CGFloat = 10" in CHAT
    and "static let outerVerticalPadding: CGFloat = 8" in CHAT,
    "chat controls must use one Messages scale: 44pt hit targets, a 50pt "
    "centered header avatar, a 40pt single input capsule with 36pt circular "
    "controls, 8pt composer separation and 10pt page margins",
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
    and ".padding(.leading, 12)" in CHAT
    and ".padding(.trailing, ChatComposerMetrics.innerHorizontalPadding)" in CHAT
    and ".padding(.vertical, ChatComposerMetrics.innerVerticalPadding)" in CHAT,
    "text field, tail controls and one-pill inset geometry must match the "
    "Messages composer",
)
require(
    "@Published private(set) var focusScale: CGFloat = 1" in FIELD
    and "@Published private(set) var sendScale: CGFloat = 1" in FIELD
    and "@Published private(set) var voiceScale: CGFloat = 1" in FIELD
    and "var renderedScale: CGFloat" in FIELD
    and "private func animateComposerFocus(_ focused: Bool)" in CHAT
    and "composerTapBounce.pulseFocus(" in CHAT
    and "func pulseFocus(_ focused: Bool, reduceMotion: Bool)" in FIELD
    and "self.focusScale = focused ? 0.920 : 0.966" in FIELD
    and "response: focused ? 0.46 : 0.36" in FIELD
    and "dampingFraction: focused ? 0.28 : 0.42" in FIELD
    and "func setVoiceHold(_ pressed: Bool, reduceMotion: Bool)" in FIELD
    and "composerTapBounce.setVoiceHold(" in CHAT
    and "voiceScale = pressed ? 0.920 : 1" in FIELD
    and "dampingFraction: 0.28" in FIELD
    and "response: 0.46" in FIELD
    and "private func animateComposerSend()" in CHAT
    and "composerTapBounce.pulseSend(reduceMotion: reduceMotion)" in CHAT
    and "func pulseSend(reduceMotion: Bool)" in FIELD
    and "self.sendScale = 0.915" in FIELD
    and "dampingFraction: 0.26" in FIELD
    and "response: 0.50" in FIELD
    and "ComposerTapBounceModifier(" in CHAT
    and "baseScale: 1" in CHAT
    and "controller.renderedScale" in FIELD
    and "@State private var composerFocusScale" not in CHAT
    and "@State private var composerSendScale" not in CHAT
    and "@State private var voiceHoldScale" not in CHAT,
    "composer rebound state must live in the isolated controller so animation "
    "frames never invalidate or rebuild the whole chat",
)
require(
    "@State private var composerTapBounce = ComposerTapBounceController()" in CHAT
    and "private func animateComposerTapBounce()" in CHAT
    and "composerTapBounce.pulse(reduceMotion: reduceMotion)" in CHAT
    and "response: 0.42" in FIELD
    and "dampingFraction: 0.28" in FIELD
    and "onTapBounce: {" in CHAT
    and "animateComposerTapBounce()" in CHAT
    and "final class ComposerTapBounceController: ObservableObject" in FIELD
    and "struct ComposerTapBounceModifier: ViewModifier" in FIELD
    and "override func touchesBegan(" in FIELD
    and "super.touchesBegan(touches, with: event)" in FIELD
    and "centerBounceWidth: CGFloat = 112" in FIELD
    and "shouldTriggerCenterBounce(at: location)" in FIELD
    and "abs(location.x - bounds.midX) <= width / 2" in FIELD
    and "pulseGeneration &+= 1" in FIELD
    and "self.pulseGeneration == generation" in FIELD
    and "transaction.disablesAnimations = true" in FIELD
    and "self.scale = 0.92" in FIELD
    and "UITapGestureRecognizer(" not in FIELD
    and "onTapBounce?()" in FIELD,
    "the centered native text island must retrigger one bounded glass "
    "compression and spring per press, with stale pulses cancelled instead of "
    "stacking, without blocking cursor or selection",
)
require(
    "func xHitExpansion(" in DESIGN
    and CHAT.count(".xHitExpansion()") >= 6,
    "36pt visual composer controls must retain a 44pt system hit target",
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
    and "ComposerTapBounceModifier(" in composer_body
    and "controller: composerTapBounce" in composer_body
    and "NativeComposerFrostedMaterial()" not in composer_body
    and "XingyanSendButtonSurface(" in composer_body
    and "Xingyan's own send control" in FIELD
    and "struct XingyanSendButtonSurface: View" in FIELD
    and "Apple Messages circular proportion" in FIELD
    and "composerTrailingControls" in composer_body
    and "private var composerEmojiControl: some View" in composer_body
    and "private var composerVoiceControl: some View" in composer_body
    and "private var composerKeyboardControl: some View" in composer_body
    and "private var composerSendControl: some View" in composer_body
    and "HStack(spacing: ChatComposerMetrics.controlSpacing)" in composer_body
    and "composerDockShape.stroke(" not in composer_body,
    "the single Messages input capsule must own its text, emoji, voice/send "
    "and keyboard tail controls on the shared native glass without a second "
    "dock layer or custom edge stroke",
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
    and "composerPlusControl\n\n                HStack(alignment: .bottom, spacing: 0)"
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
    and "NativePlusPullGestureSurface(" in plus_button
    and "allowsHitTesting(false)" in plus_button
    and "ChatEmojiPanelMaterial(" in plus_button,
    "the standalone plus glyph must use the native SF Symbol plus with a "
    "native pull gesture surface over the shared glass material",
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
