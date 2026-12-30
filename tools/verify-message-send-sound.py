#!/usr/bin/env python3
from pathlib import Path
import wave


ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "Sources" / "MessageSendSound.swift").read_text(
    encoding="utf-8"
)
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
NOTIFY = (ROOT / "Sources" / "LocalNotify.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)
SOUND = ROOT / "Sources" / "xingyan_message_sent.wav"


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("message-send-sound: " + message)


require(SOUND.exists(), "sent-message sound asset is missing")
with wave.open(str(SOUND), "rb") as audio:
    channels = audio.getnchannels()
    width = audio.getsampwidth()
    sample_rate = audio.getframerate()
    duration = audio.getnframes() / sample_rate

require(channels == 1, "sent-message sound must be mono")
require(width == 2, "sent-message sound must be 16-bit PCM")
require(sample_rate == 44_100, "sent-message sound must use 44.1 kHz")
require(
    0.14 <= duration <= 0.22,
    f"sent-message sound duration is outside the intended range: {duration:.3f}s",
)
require(
    "static func play(isMuted: Bool)" in SOURCE
    and "guard !isMuted else { return }" in SOURCE
    and "AudioServicesCreateSystemSoundID" in SOURCE
    and "AudioServicesPlaySystemSound(soundID)" in SOURCE
    and "AVAudioPlayer(contentsOf: url)" in SOURCE
    and "player?.volume = 0.82" in SOURCE
    and "if player.play() { return }" in SOURCE
    and "CallCenter.shared.phase.isBusy" in SOURCE
    and "AVAudioSession.sharedInstance()" in SOURCE
    and "session.outputVolume > 0.001" in SOURCE
    and "session.category == .ambient" in SOURCE
    and "session.category == .soloAmbient" in SOURCE
    and "setCategory(" not in SOURCE
    and "setActive" not in SOURCE,
    "sent-message sound must play immediately through the bundled audio "
    "player with the system-sound path as fallback, while reading the existing "
    "audio session so playback/recording routes cannot bypass the hardware mute "
    "switch",
)
require(
    CHAT.count("MessageSendSound.play(isMuted: liveChat.muted == true)") == 1
    and "SystemHaptics.soft()\n"
        "        MessageSendSound.play(isMuted: liveChat.muted == true)" in CHAT,
    "a successful optimistic send must pair one subtle sound with one haptic, "
    "and a muted conversation must suppress its outgoing bubble sound",
)
require(
    "static func vibrateForMutedChat()" in NOTIFY
    and "guard settings.on, settings.vibrate, !mutedNow() else { return }" in NOTIFY
    and "if c.muted == true {\n"
        "                LocalNotify.vibrateForMutedChat()\n"
        "                return\n"
        "            }" in APP,
    "a muted conversation must suppress its incoming sound while preserving "
    "one deduplicated haptic vibration when vibration is enabled",
)
require(
    'cp Sources/xingyan_message_sent.wav "$APP/"' in WORKFLOW
    and 'cp Sources/xingyan_message.wav "$APP/"' in WORKFLOW
    and "python3 tools/verify-message-send-sound.py" in WORKFLOW,
    "both message sounds must be bundled and protected by the iOS gate",
)

print(
    f"message-send-sound: passed ({duration * 1000:.0f} ms, "
    f"{sample_rate} Hz, {channels} channel)"
)
