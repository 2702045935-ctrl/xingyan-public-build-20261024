#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SHEET = (ROOT / "Sources" / "VoiceSendSheet.swift").read_text(encoding="utf-8")
DICTATION = (ROOT / "Sources" / "Dictation.swift").read_text(encoding="utf-8")
SPEECH = (ROOT / "Sources" / "Speech.swift").read_text(encoding="utf-8")
PRESS = (ROOT / "Sources" / "TapOrHoldButton.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("voice send verification failed: " + message)


require(
    "struct VoiceSendSheet: View" in SHEET
    and "dictation.start(" in SHEET
    and "contextualStrings:" in SHEET
    and "silenceDelay: 1.65" in SHEET
    and "mode: .measurement" in SHEET
    and "command.start(" in SHEET
    and "silenceDelay: 1.35" in SHEET
    and "handleCommand(command.text)" in SHEET
    and "sendCommands" in SHEET
    and "cancelCommands" in SHEET
    and "retryCommands" in SHEET
    and "editCommands" in SHEET
    and "sendCurrentTranscript()" in SHEET
    and "editCurrentTranscript()" in SHEET
    and "onSend(clean)" in SHEET
    and "onEdit(clean)" in SHEET
    and "VoiceSendSpeaker" in SHEET
    and "speaker.speak(readbackText(clean))" in SHEET
    and "readingBack" in SHEET
    and "正在读回消息…" in SHEET
    and "插话" in SHEET
    and "UIApplication.shared.isIdleTimerDisabled = true" in SHEET
    and "landscapeLayout" in SHEET
    and "VoiceOrb(" in SHEET
    and "NativeMediaGlassSurface(" in SHEET,
    "voice send must provide live dictation, silence finalization, voice "
    "commands, spoken readback, interruption, confirmation, editing, "
    "landscape layout and cleanup",
)
require(
    "NativeSpeech.localeIdentifier" in SPEECH
    and "static var currentVoices" in SPEECH
    and "SpeechVoiceCatalog.resolve(\"\")" in SHEET,
    "spoken readback must follow the app language",
)
require(
    "contextualStrings: [String] = []" in DICTATION
    and "silenceDelay: TimeInterval = 2.4" in DICTATION
    and "mode: AVAudioSession.Mode = .default" in DICTATION
    and "AVAudioSession.interruptionNotification" in DICTATION
    and "req.contextualStrings = contextualStrings" in DICTATION
    and "withTimeInterval: silenceDelay" in DICTATION,
    "dictation must support contextual names and a tunable silence window",
)
require(
    "@State private var showVoiceSend = false" in CHAT
    and "VoiceSendSheet(" in CHAT
    and "private func sendVoiceTranscript(_ raw: String)" in CHAT
    and "private func editVoiceTranscript(_ raw: String)" in CHAT
    and 'showVoiceSend = true' in CHAT
    and "holdDuration < 0.22" in CHAT
    and "轻点说话 · 长按语音" in CHAT
    and "TapOrHoldButton(" in CHAT
    and "minimumHold: 0.34" in CHAT
    and "轻点说话发送，按住切换到语音消息" in CHAT
    and 'kind: "text"' in CHAT[CHAT.index("private func sendVoiceTranscript"):]
    and 'ClassicEmojiSet.expand(text)' in CHAT[
        CHAT.index("private func sendVoiceTranscript"):
    ],
    "chat composer must open voice send, preserve the normal send pipeline and "
    "keep hold-to-send voice messages available",
)
require(
    "struct TapOrHoldButton<Label: View>" in PRESS
    and "DragGesture(minimumDistance: 0)" in PRESS
    and "Date().timeIntervalSince(startedAt) >= minimumHold" in PRESS
    and "onTap()" in PRESS
    and "onHold()" in PRESS
    and "SystemHaptics.light()" in PRESS
    and "SystemHaptics.medium()" in PRESS,
    "the composer voice entry must distinguish a quick tap from an intentional hold",
)
require(
    "python3 tools/verify-voice-send.py" in WORKFLOW,
    "voice send regression must stay in the iOS build gate",
)

print("voice-send: passed")
