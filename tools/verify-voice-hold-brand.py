#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
RECORDER = (ROOT / "Sources" / "VoiceRecorder.swift").read_text(encoding="utf-8")
FILE_SPEECH = (ROOT / "Sources" / "FileSpeech.swift").read_text(encoding="utf-8")
FIELD = (ROOT / "Sources" / "ChatComposerField.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("voice hold/brand verification failed: " + message)


require(
    "voiceHoldToken != holdToken || !voiceHoldActive" in CHAT
    and "pendingVoiceURL = stagePendingVoice(got.url)" in CHAT
    and "pendingVoiceSeconds = got.seconds" in CHAT
    and "pendingVoiceWaveform = got.waveform" in CHAT,
    "release must terminate late-starting audio and expose a local preview",
)
require(
    "private func pendingAudioBubble" in CHAT
    and "pendingAudioBubble(p, tail: isRunStart)" in CHAT
    and 'let stagedPath = "local-voice-\\(UUID().uuidString).\\(ext)"' in CHAT
    and "LocalStore.keepOriginal(stagedPath, from: file)" in CHAT
    and 'send(kind: "audio", content: body)' in CHAT
    and "prepareAudioContentForSend(pending.content)" in CHAT
    and 'mime: "audio/mp4"' in CHAT
    and "skipTranscode: true" in CHAT
    and "uploadBinaryFile(" in CHAT
    and "LocalStore.keepOriginal(remote, from: local)" in CHAT,
    "voice must insert a playable local row before a direct binary upload completes",
)
require(
    "recorder.willCancel ? C.red : OrbitTheme.jadeDeep" in CHAT
    and "XingyanSendButtonSurface(\n"
        "                                            side: 32,\n"
        "                                            clearGlass:\n"
        "                                                ChatTheme.usesClearGlass,\n"
        "                                            imessage: true\n"
        "                                        )" in CHAT
    and "struct XingyanSendButtonSurface: View" in FIELD
    and "if imessage {" in FIELD
    and "Color(uiColor: .systemBlue)" in FIELD
    and "if clearGlass {" in FIELD
    and "Color(hex: 0x5BE1A4)" in FIELD,
    "chat voice controls must use the native iMessage blue send surface "
    "while the brand jewel remains isolated to non-chat surfaces",
)
require(
    "private var sentVoiceBubble: some View" in CHAT
    and "private func starVoiceWidth(seconds: Int)" in CHAT
    and "private func voicePlayGlyph(mine: Bool, playing: Bool)" in CHAT
    and "voicePlayGlyph(mine: true, playing: playing)" in CHAT
    and "voicePlayGlyph(mine: false, playing: playing)" in CHAT
    and CHAT.count(".frame(width: width, height: 58, alignment: .leading)") >= 2
    and "voiceProgressTrack(" in CHAT
    and "private var receivedVoiceBubble: some View" in CHAT
    and "voiceProgressTrack(levels: levels" in CHAT,
    "sent and received voice bubbles must share the Xingyan StarRail voice card",
)
require(
    "let inset: CGFloat = 1" in CHAT
    and "let trackWidth = max(18, width - inset * 2)" in CHAT
    and "var rail = Path()" in CHAT
    and "rail.addCurve(" in CHAT
    and "let shimmer = 0.92 + 0.08 * sin(Double(i) * 0.72)" in CHAT
    and "fill((mine ? ChatTheme.mineInk : C.green).opacity(0.12))"
    in CHAT
    and ".frame(width: 5, height: 5)" in CHAT,
    "voice progress must use the original curved StarRail waveform and playhead",
)
require(
    "enum VoiceAssetResolver" in RECORDER
    and 'for key in ["url", "path", "audio", "voice", "file", "src"]' in RECORDER
    and "func toggle(id: String, urls: [URL])" in RECORDER
    and "VoiceAssetResolver.playbackURLs(for: message.body)" in CHAT
    and "VoicePlayer.shared.toggle(id: message.id, urls: sources)" in CHAT
    and "voicePlayer.toggle(id: message.id, urls: urls)" in CHAT,
    "played voice must resolve legacy serialized paths, prefer local media, "
    "fall back to authenticated remote media, and drive the speaker state",
)
require(
    "python3 tools/verify-voice-hold-brand.py" in WORKFLOW,
    "voice hold and brand regression must run in the iOS gate",
)
require(
    "import Speech" in FILE_SPEECH
    and "SFSpeechRecognizer.requestAuthorization" in FILE_SPEECH
    and "SFSpeechURLRecognitionRequest(url: url)" in FILE_SPEECH
    and "preferOnDevice: false" in FILE_SPEECH
    and "timeout: TimeInterval = 30" in FILE_SPEECH,
    "voice-to-text must use system speech recognition with an online fallback",
)
require(
    "let local = LocalStore.localURL(path)" in CHAT
    and "let localExists = local.map" in CHAT
    and "guard localExists || remote != nil else" in CHAT
    and "if localExists, let local" in CHAT
    and "audioData = try? Data(contentsOf: local)" in CHAT
    and "audioData = try? await API.shared.assetData(remote)" in CHAT
    and "text = await FileSpeech.recognize(url: tmp)" in CHAT,
    "voice-to-text must prefer the local recording before downloading the remote asset",
)

print("voice-hold-brand: passed")
