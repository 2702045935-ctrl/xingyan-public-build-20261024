#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
REALTIME = (ROOT / "Sources" / "Realtime.swift").read_text(encoding="utf-8")
LOAD = (ROOT / "server" / "tools" / "chat-capacity-load.js").read_text(
    encoding="utf-8"
)
VIEW = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment red peak verification failed: " + message)


require(
    "function queueMomentRedDot(" in SERVER
    and "action: 'newBatch'" in SERVER
    and "momentUnreadDelta: item.delta" in SERVER
    and "}, 40);" in SERVER,
    "moment red dots must be coalesced into short incremental batches",
)
require(
    "var momentUnreadDelta: Int?" in REALTIME
    and 'obj["momentUnreadDelta"]' in REALTIME
    and "momentsUnread = max(0, momentsUnread + n)" in APP,
    "clients must apply incremental moment unread updates",
)
require(
    "MOMENT_MAX_PER_MINUTE" in SERVER
    and "MOMENT_MAX_PER_DAY" in SERVER
    and "scheduleMomentReplicationSave()" in SERVER
    and "}, 120);" in SERVER,
    "moment persistence must batch replication bookkeeping and keep limits configurable",
)
require(
    "momentAuthors" in LOAD
    and "moment-concurrency" in LOAD
    and "eventCountMismatch" in LOAD
    and "storedMissing" in LOAD,
    "moment peak tests must verify event counts, unread and persisted IDs",
)
eyes = VIEW[
    VIEW.index("private struct MomentNoticeEyes: View"):
    VIEW.index("private struct MomentNoticePeekCard: View")
]
require(
    "private var momentsNoticeAccent: Color" in VIEW
    and "Color.dyn(0x7050C7, 0xB99CFF)" in VIEW
    and "private struct MomentNoticeEyes: View" in VIEW
    and "MomentNoticeBell" not in VIEW
    and "private var momentNoticeAlertActive: Bool" in VIEW
    and "private var momentNoticeState: MomentNoticePresentationState" in VIEW
    and "MomentNoticeEyes(\n                        state: momentNoticeState"
    in VIEW
    and "TimelineView(" in eyes
    and "paused: !animates" in eyes
    and "private var active: Bool { state.isUnread }" not in eyes
    and "if active {" not in eyes
    and "private var eyeOpacity: Double" in eyes
    and "y: max(0.16, 1 - blink * 0.90)" in eyes
    and "x: max(0.82, 1 - blink * 0.18)" in eyes
    and "RadialGradient(" in eyes
    and "lookY" in eyes
    and "reactionScale" in eyes
    and "Capsule(style: .continuous)\n"
        "                .fill(tint.opacity(0.78))" not in eyes
    and "let time = date.timeIntervalSinceReferenceDate" in eyes
    and "let count = state.unreadCount" in eyes
    and "Capsule().fill(tint)" in eyes
    and "blinkLoop" not in VIEW
    and "glanceLoop" not in VIEW,
    "likes, comments and replies must share one NOMI-style luminous eye "
    "notification: the eyes stay open, saccade, blink and bounce with shared "
    "absolute timing, unread raises intensity and shows the real badge",
)

print("moment-red-peak: passed")
