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
require(
    "private var momentsNoticeAccent: Color" in VIEW
    and "Color.dyn(0x7050C7, 0xB99CFF)" in VIEW
    and "private struct MomentNoticeEyes: View" in VIEW
    and "private var momentNoticeAlertActive: Bool" in VIEW
    and VIEW.count("app.momentNoticeUnread > 0") == 1
    and "MomentNoticeEyes(\n                                active: momentNoticeAlertActive"
    in VIEW
    and "tint: momentNoticeAlertActive\n                                    ? momentsNoticeAccent"
    in VIEW
    and "Color(hex: 0xE0D4FF)" in VIEW
    and "private func blinkLoop() async" in VIEW
    and "private func glanceLoop() async" in VIEW
    and ".frame(width: 9.2, height: 12.2)" in VIEW
    and "lookX * 1.35" in VIEW
    and "Ellipse()\n                .fill(Color.black.opacity" in VIEW
    and ".shadow(color: momentsNoticeAccent.opacity(0.34)" in VIEW,
    "likes, comments and replies must share one blinking Q-eye notice "
    "that switches to high-visibility purple when unread",
)

print("moment-red-peak: passed")
