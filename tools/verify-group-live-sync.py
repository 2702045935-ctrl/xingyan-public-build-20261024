#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
GROUP = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group live sync verification failed: " + message)


require(
    ".onChange(of: liveChat) { live in" in GROUP
    and "private struct GroupInfoSyncState: Equatable" in GROUP
    and "private enum GroupInfoSyncPhase: Equatable" in GROUP
    and "private enum GroupInfoSyncEvent" in GROUP
    and "mutating func reduce(_ event: GroupInfoSyncEvent) -> Bool" in GROUP
    and "private func syncLiveGroupState(_ live: Chat)" in GROUP
    and "let countChanged = syncState.reduce(.remote(live))" in GROUP
    and "var pendingOperations: [String: Int] = [:]" in GROUP
    and "mutating func beginOperation(_ name: String) -> Int" in GROUP
    and "mutating func finishOperation(_ name: String, token: Int)" in GROUP
    and "app.applyMuteAllLocally(chatId: chat.id, on: v)" in GROUP
    and "private func setMemberMute(_ target: User, muted: Bool)" in GROUP
    and 'Tr("已解除禁言")' in GROUP
    and "syncState.reduce(.begin)" in GROUP
    and "syncState.reduce(.succeed(generation))" in GROUP
    and "syncState.reduce(.fail(generation" in GROUP
    and "nameDraft = live.name" in GROUP
    and "if countChanged, !loading, !removing {" in GROUP,
    "group info must reduce live name, settings and member updates through one state machine",
)
require(
    "python3 tools/verify-group-live-sync.py" in WORKFLOW,
    "group live synchronization must stay in the iOS gate",
)

LIVE_CHANGE = GROUP.split(
    ".onChange(of: liveChat) { live in", 1
)[1].split(".navigationDestination", 1)[0]
require(
    "func isPending(_ name: String, token: Int? = nil) -> Bool" in GROUP
    and 'if !syncState.isPending("announce")' in GROUP
    and 'let token = syncState.beginOperation("announce")' in GROUP
    and 'syncState.finishOperation("announce", token: token)' in GROUP
    and "announce = chatAnnounceFromList()" not in LIVE_CHANGE,
    "announcement editing must use the same pending-operation token as "
    "pin, mute and mute-all instead of overwriting live state",
)

print("group-live-sync: passed")
