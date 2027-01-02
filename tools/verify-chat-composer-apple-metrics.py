#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
FIELD = (ROOT / "Sources" / "ChatComposerField.swift").read_text(
    encoding="utf-8"
)
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
GLYPH = (ROOT / "Sources" / "ComposerQSmileGlyph.swift").read_text(
    encoding="utf-8"
)
DESIGN = (ROOT / "Sources" / "XDesign.swift").read_text(encoding="utf-8")
TAP_HOLD = (ROOT / "Sources" / "TapOrHoldButton.swift").read_text(
    encoding="utf-8"
)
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
    and "static let headerAvatar: CGFloat = 58" in CHAT
    and "static let messagesHeaderMinHeight: CGFloat = 44" in CHAT
    and "static let floatingControl: CGFloat = 44" in CHAT
    and "static let floatingSegmentHeight: CGFloat = 44" in CHAT
    and "static let composerVisual: CGFloat = 42" in CHAT
    and "private enum ChatComposerMetrics" in CHAT
    and "static let textFieldMinHeight: CGFloat = ChatChromeMetrics.composerVisual" in CHAT
    and "static let controlSide: CGFloat = 34" in CHAT
    and "static let plusControlSide: CGFloat = 34" in CHAT
    and "static let rowSpacing: CGFloat = 8" in CHAT
    and "static let controlSpacing: CGFloat = 6" in CHAT
    and "static let innerHorizontalPadding: CGFloat = 4" in CHAT
    and "static let innerVerticalPadding: CGFloat = 0" in CHAT
    and "static let outerHorizontalPadding: CGFloat = 16" in CHAT
    and "static let outerVerticalPadding: CGFloat = 8" in CHAT,
    "chat controls must use the iMessage scale: 44pt hit targets, a 58pt "
    "centered header portrait above its glass name capsule, "
    "42pt input capsule, 34pt circular controls, 8pt "
    "separation and 16pt page margins",
)
require(
    "struct ComposerFiveBarMicGlyph: View" in GLYPH
    and "private let heights: [CGFloat] = [7.5, 12.5, 18.5, 13, 8]" in GLYPH
    and "private let opacities: [Double] = [0.72, 0.88, 1.0, 0.90, 0.76]" in GLYPH
    and "ForEach(Array(heights.enumerated()), id: \\.offset)" in GLYPH
    and "ComposerFiveBarMicGlyph(color: adaptiveMicInk)" in CHAT
    and "ComposerQSmileGlyph(color: ink)" in CHAT
    and 'face.smiling' not in CHAT
    and 'Image(systemName: "keyboard")' in CHAT,
    "voice must use the five-bar native waveform glyph, emoji must restore "
    "the original Xingyan ghost grimace, and the open panel returns to keyboard",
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
    and "bounds.contains(location)" in FIELD
    and "centerBounceWidth" not in FIELD
    and "shouldTriggerCenterBounce" not in FIELD
    and "pulseGeneration &+= 1" in FIELD
    and "self.pulseGeneration == generation" in FIELD
    and "transaction.disablesAnimations = true" in FIELD
    and "self.scale = 0.92" in FIELD
    and "UITapGestureRecognizer(" not in FIELD
    and "onTapBounce?()" in FIELD,
    "the entire native text field must retrigger one bounded glass compression "
    "and spring per press, with stale pulses cancelled instead of stacking, "
    "without blocking cursor or selection",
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
icon_control_style = CHAT[
    CHAT.index("private struct ComposerIconButtonStyle"):
    CHAT.index("private struct ComposerStandaloneGlassButtonStyle")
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
    and "imessage: true" in composer_body
    and "Color(uiColor: .systemBlue)" in FIELD
    and 'Image(systemName: armed ? "checkmark" : "arrow.up")' in FIELD
    and "struct XingyanSendButtonSurface: View" in FIELD
    and "composerTrailingControls" in composer_body
    and "private var composerEmojiControl: some View" in composer_body
    and "private var composerVoiceControl: some View" in composer_body
    and "private var composerKeyboardControl: some View" in composer_body
    and "private var composerSendControl: some View" in composer_body
    and "HStack(spacing: ChatComposerMetrics.controlSpacing)" in composer_body
    and "composerDockShape.stroke(" not in composer_body,
    "the text capsule and Apple-blue send control must keep the shared iOS 27 "
    "glass language while emoji and voice controls stand in their own glass frames",
)
require(
    "private var composerFloatingShadow: Color" in CHAT
    and "composerUsesLightInk\n"
        "            ? Color.black.opacity(0.32)\n"
        "            : Color.black.opacity(0.14)" in CHAT
    and "shadow(\n"
        "                    color: composerFloatingShadow,\n"
        "                    radius: 14,\n"
        "                    x: 0,\n"
        "                    y: 6\n"
        "                )" in composer_body
    and "shadow(\n"
        "                    color: composerFloatingShadow,\n"
        "                    radius: 12,\n"
        "                    x: 0,\n"
        "                    y: 5\n"
        "                )" in CHAT,
    "the standalone plus and input capsule must visibly float above the "
    "conversation with restrained adaptive elevation under their real glass",
)
require(
    ".interactiveSpring(" in icon_control_style
    and ".easeOut(duration: 0.14)" not in icon_control_style
    and "value: composerIsEmpty" in composer_body
    and "value: composerIsEmpty" in CHAT
    and "response: 0.32" in composer_body,
    "emoji/voice active-state morphs and send-control appearance retraction "
    "must use native interruptible springs instead of linear easing",
)
require(
    '"private var lightGlassSheen: LinearGradient"' not in PANELS
    and "adaptiveLight: true" in PANELS
    and "interactive: interactive" in PANELS
    and "NativeUltraThinFrostedSurface(" in PANELS
    and "lightGlassSheen" not in PANELS
    and "shape.fill(lightGlassSheen)" not in PANELS
    and "struct ChatEmojiPanelMaterial: View" in PANELS,
    "the light composer must use Apple's real adaptive regular UIGlassEffect "
    "instead of clear glass or a simulated gradient, white fill or fake rim",
)
require(
    "private var composerPlusDrawerInset: CGFloat" in CHAT
    and ".padding(.trailing, composerPlusDrawerInset)" in composer_body
    and "value: showPlusDrawer" in composer_body
    and ".id(panel == .emoji)" in composer_body
    and "value: composerIsEmpty" in composer_body
    and "response: 0.40" in composer_body
    and "dampingFraction: 0.82" in composer_body,
    "opening the plus drawer must collapse the input capsule with one "
    "interruptible spring, while emoji/send/voice controls use the same "
    "native transition language without rebuilding conversation rows",
)
emoji_control = CHAT[
    CHAT.index("private var composerEmojiControl: some View"):
    CHAT.index("private var composerVoiceControl: some View")
]
voice_control = CHAT[
    CHAT.index("private var composerVoiceControl: some View"):
    CHAT.index("private var composerKeyboardControl: some View")
]
require(
    "ChatEmojiPanelMaterial(" in emoji_control
    and "ChatEmojiPanelMaterial(" in voice_control
    and emoji_control.count("shape: AnyShape(Circle())") >= 1
    and voice_control.count("shape: AnyShape(Circle())") >= 1
    and "clipShape(Circle())" in emoji_control
    and "clipShape(Circle())" in voice_control
    and "ComposerStandaloneGlassButtonStyle(" in emoji_control
    and "TapOrHoldButton(" in voice_control
    and "struct TapOrHoldButton<Label: View>" in TAP_HOLD
    and "0.94 : 1" in TAP_HOLD
    and "dampingFraction: 0.58" in TAP_HOLD
    and "ComposerIconButtonStyle(" not in emoji_control
    and "ComposerIconButtonStyle(" not in voice_control,
    "the smiley and tap/hold microphone controls must each own a separate "
    "34pt native glass circle with independent edge and spring feedback",
)
trailing_controls = CHAT[
    CHAT.index("private var composerTrailingControls"):
    CHAT.index("private var composerPanelSurface")
]
require(
    "HStack(spacing: 4)" in trailing_controls
    and trailing_controls.index("composerEmojiControl")
    < trailing_controls.index("composerVoiceControl")
    and "if !composerCanExpand" not in trailing_controls
    and "if !composerIsEmpty" in trailing_controls,
    "the smiley and microphone must stay together as one adjacent pair in "
    "every text state while Send remains a separate trailing control",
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
    "the Messages-style plus control must stand alone as a 34pt native "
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
    and "ChatEmojiPanelMaterial(" in plus_button
    and "ComposerPlusGlassFinish" not in plus_button
    and "RadialGradient(" not in plus_button
    and "LinearGradient(" not in plus_button,
    "the standalone plus glyph must use the native SF Symbol plus with a "
    "native pull gesture surface over the real interactive glass material "
    "with no custom radial gloss, gradient rim or fake highlight",
)
require(
    "private struct ComposerPlusGlassFinish" not in CHAT
    and "private var plusDrawerCommitThreshold: CGFloat" in CHAT
    and "plusPullThresholdReached" in CHAT
    and "UIImpactFeedbackGenerator(style: .light)" in CHAT
    and "impactOccurred(intensity: 0.72)" in CHAT,
    "the standalone plus must use only the real system glass interaction "
    "and native drawer spring, with one threshold haptic during pull and "
    "no simulated highlight layer",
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
