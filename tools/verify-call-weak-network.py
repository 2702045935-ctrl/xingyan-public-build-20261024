#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CALL = (ROOT / "Sources" / "CallCenter.swift").read_text(encoding="utf-8")
REALTIME = (ROOT / "Sources" / "Realtime.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("call-weak-network verification failed: " + message)


require(
    "cfg.continualGatheringPolicy = .gatherContinually" in CALL
    and "cfg.tcpCandidatePolicy = .enabled" in CALL
    and "cfg.iceCandidatePoolSize = 2" in CALL
    and "cfg.iceConnectionReceivingTimeout = 4_000" in CALL
    and "cfg.iceBackupCandidatePairPingInterval = 1_000" in CALL,
    "ICE must keep gathering and allow quick TCP/backup-pair recovery",
)
require(
    "private func requestIceRestart(" in CALL
    and "pc.restartIce()" in CALL
    and '"action": "sdp"' in CALL
    and "网络切换" in CALL
    and "Only the caller initiates immediately" in CALL,
    "network changes must trigger caller-led ICE restart and SDP renegotiation",
)
require(
    'case "sdp":' in CALL
    and "let isOffer =" in CALL
    and "RTCSessionDescription(type: isOffer ? .offer : .answer" in CALL
    and "pc.answer(" in CALL
    and 'self.note("弱网重协商完成，发送 answer")' in CALL,
    "active calls must accept renegotiation offers and return answers",
)
require(
    "var callSDPType: String? = nil" in REALTIME
    and 'ev.callSDPType = (sdp["type"] as? String) ?? ""' in REALTIME,
    "SDP type must survive realtime event decoding",
)
require(
    "CallAudioPipe.shared.resumeAfterWebRTC()" in CALL
    and "self.deactivateWebRTCAudio(\"连接抖动\")" in CALL
    and "self.voicePipeRepair()" in CALL,
    "PCM audio fallback must remain active during failed WebRTC recovery",
)
require(
    "python3 tools/verify-call-weak-network.py" in WORKFLOW,
    "weak-network call regression must run in the iOS gate",
)

print("call-weak-network: passed")
