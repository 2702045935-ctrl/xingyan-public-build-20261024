#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
AUDIO = (ROOT / "Sources" / "CallAudio.swift").read_text(encoding="utf-8")
CALL = (ROOT / "Sources" / "CallCenter.swift").read_text(encoding="utf-8")
RINGTONE = (ROOT / "Sources" / "Ringtone.swift").read_text(encoding="utf-8")
RINGTONE_PICKER = (
    ROOT / "Sources" / "RingtonePicker.swift"
).read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("call voice quality verification failed: " + message)


require(
    "private let sampleRate: Double = 16000" in AUDIO
    and "private let frameSamples = 640" in AUDIO
    and "if data.count == frameSamples * 2 + 2" in AUDIO,
    "the proven 16 kHz / 40 ms PCM frame contract must remain unchanged",
)
require(
    "func suspendForWebRTC()" in AUDIO
    and "func resumeAfterWebRTC()" in AUDIO
    and "playerNode.stop()" in AUDIO
    and "startCaptureBlocking()" in AUDIO,
    "PCM must remain hot standby while the preferred voice channel owns the microphone",
)
require(
    all(token in CALL for token in (
        '"googEchoCancellation": "true"',
        '"googAutoGainControl": "true"',
        '"googNoiseSuppression": "true"',
        '"googHighpassFilter": "true"',
        '"googTypingNoiseDetection": "true"',
    )),
    "the native WebRTC voice channel must request AEC, AGC, noise suppression and high-pass filtering",
)
require(
    "private func beginVoicePeer()" in CALL
    and 'trackId: "audio-quality"' in CALL
    and "private func activateWebRTCAudio()" in CALL
    and "private func deactivateWebRTCAudio(_ reason: String)" in CALL
    and "guard !webRTCAudioActive else { return }" in CALL
    and "CallAudioPipe.shared.suspendForWebRTC()" in CALL
    and "CallAudioPipe.shared.resumeAfterWebRTC()" in CALL,
    "audio calls must prefer WebRTC Opus and fall back to PCM without dropping the call",
)
require(
    "private func sendInitialVoiceSignalFallback()" in CALL
    and "Opus 暂时不可用，使用已验证的 PCM 通道" in CALL
    and "if voiceInitialSignalSent {" in CALL
    and 'sendMediaReady("audio")' in CALL,
    "media readiness must only be reported after the server has created the call",
)
require(
    "function markCallMediaReady(call, userId, kind)" in SERVER
    and "callTransition(call, 'active', 'media-ready')" in SERVER,
    "the bidirectional media-ready call state machine must remain authoritative",
)
require(
    "try? s.setCategory(.ambient, mode: .default, options: [])" in RINGTONE
    and ".defaultToSpeaker" not in RINGTONE
    and "UISelectionFeedbackGenerator().selectionChanged()" in RINGTONE
    and "手机会遵循静音键，静音时只震动不播放铃声" in RINGTONE_PICKER,
    "call ringtones must follow the hardware Ring/Silent switch instead of "
    "forcing speaker playback",
)

print("call-voice-quality: passed")
