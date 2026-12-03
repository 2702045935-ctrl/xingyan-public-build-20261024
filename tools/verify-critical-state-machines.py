#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
CALL = (ROOT / "Sources" / "CallCenter.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
SECURITY = (ROOT / "Sources" / "AccountSecurityView.swift").read_text(encoding="utf-8")
PHONE = (ROOT / "Sources" / "PhoneChangeSheet.swift").read_text(encoding="utf-8")
MORE = (ROOT / "Sources" / "MorePages.swift").read_text(encoding="utf-8")
RED_PACKET = (ROOT / "Sources" / "RedPacket.swift").read_text(encoding="utf-8")
WALLET = (ROOT / "Sources" / "WalletMoney.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("critical state machine verification failed: " + message)


require(
    "enum Phase: Equatable" in CALL
    and "case idle, outgoing, incoming, connecting, active" in CALL
    and "guard self.phase == .outgoing" in CALL
    and "if self.phase == .incoming, self.callId == call.callId" in CALL,
    "calls need one callId-bound monotonic phase machine",
)
require(
    "enum Phase: Equatable" in CHAT
    and "case preparing" in CHAT
    and "case uploading" in CHAT
    and "case processing" in CHAT
    and "case sent" in CHAT
    and "case failed(String)" in CHAT,
    "file and media transfers need one terminal-state lifecycle",
)
require(
    "enum TransferLifecycle: Equatable" in (
        ROOT / "Sources" / "BillView.swift"
    ).read_text(encoding="utf-8")
    and "shouldKeepTransferState(old, incoming)" in CHAT
    and "enum RedPacketLifecycle: Equatable" in RED_PACKET
    and "shouldKeepRedPacketState(old, incoming)" in CHAT,
    "money cards need monotonic, replay-safe lifecycles",
)
require(
    "requestId: String = UUID().uuidString" in API
    and "pendingRequestId" in WALLET
    and "requestId: pendingRequestId" in WALLET
    and "requestId: groupCreateRequestId" in PROFILE
    and "let requestId = publishRequestId" in DISCOVER
    and "requestId: requestId" in DISCOVER
    and "alreadyCreated: true" in SERVER
    and "alreadyRequested: true" in SERVER
    and "alreadyAccepted: true" in SERVER,
    "money, social, group and Moments mutations need stable idempotency keys",
)
require(
    "@Published var syncing = false" in APP
    and "syncInFlight" in APP
    and "LocalPersistence.syncValue(cursorKey)" in APP
    and "LocalPersistence.syncValue(key)" in APP
    and "primeBackgroundCache(path: localPath, image: image)" in (
        ROOT / "Sources" / "ChatBackgroundSheet.swift"
    ).read_text(encoding="utf-8")
    and "applyChatBackground(localPath)" in (
        ROOT / "Sources" / "ChatBackgroundSheet.swift"
    ).read_text(encoding="utf-8"),
    "sync, wallpaper and profile media changes need resumable local-first commits",
)
require(
    "private enum CodePhase: Equatable" in PHONE
    and "private enum CodePhase: Equatable" in MORE
    and "phase = .sending" in PHONE
    and "phase = .verifying" in PHONE
    and "codePhase = .sending" in MORE
    and "codePhase = .verifying" in MORE
    and "passwordChangeStatus(requestId:" in API
    and "changeRequestId" in PHONE
    and "showPhoneChange = true" in SECURITY
    and "PhoneChangeSheet()" in SECURITY
    and "completedPhone" in PHONE
    and ".listStyle(.insetGrouped)" in PHONE
    and ".textContentType(.oneTimeCode)" in PHONE
    and "lastPasswordChangeRequestId" in SERVER
    and "lastPasswordResetRequestId" in SERVER
    and "lastPhoneChangeRequestId" in SERVER,
    "SMS and account-security operations need explicit, resumable state machines",
)
require(
    "python3 tools/verify-critical-state-machines.py" in WORKFLOW,
    "critical state machine regression must run in the iOS gate",
)

print("critical-state-machines: passed")
