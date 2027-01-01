#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
NOTICES = (ROOT / "Sources" / "MomentNoticesView.swift").read_text(
    encoding="utf-8"
)
REALTIME = (ROOT / "Sources" / "Realtime.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
API_SWIFT = API
FEED = (ROOT / "Sources" / "NativeMomentFeed.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
SERVER_TEST = (ROOT / "server" / "test" / "moment-shard-replication.test.js").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment notice peek verification failed: " + message)


card = DISCOVER.split(
    "private struct MomentNoticePeekCard: View", 1
)[1].split("struct MomentsView: View", 1)[0]
loader = DISCOVER.split(
    "private func loadMomentNoticePeek()", 1
)[1].split("private func openMomentNoticeFromPeek", 1)[0]
all_action = DISCOVER.split(
    "private func showAllMomentNotices()", 1
)[1].split("private var momentsNoticeAccent", 1)[0]

require(
    "MomentNotice.recentPeekItems(" in DISCOVER
    and "await app.refreshMomentNotices()" in loader
    and "API.shared.momentNotices()" not in loader
    and "markMomentNoticesSeen" not in loader,
    "opening the peek may preview notices but must not consume unread state",
)
require(
    "@Published private(set) var momentNotices: [MomentNotice]" in APP
    and "func receiveMomentNotice(" in APP
    and "func refreshMomentNotices() async -> [MomentNotice]" in APP
    and "func momentNoticesSnapshot()" in API
    and "MomentNotice.visible(" in DISCOVER
    and "MomentNotice.visible(" in NOTICES
    and "MomentNotice.visible(app.momentNotices, clearedAt: clearedAt)" in NOTICES,
    "the bell, peek and complete list must derive from one account-scoped "
    "notice snapshot instead of storing separate counts and rows",
)
require(
    "private struct MomentNoticeEyes: View" in DISCOVER
    and "MomentNoticeBell" not in DISCOVER
    and "private var momentNoticeState: MomentNoticePresentationState" in DISCOVER
    and "momentNoticePresentationState(\n            app,\n            clearedAt: momentNoticesClearedAt\n        )"
    in DISCOVER
    and "enum MomentNoticePresentationState: Equatable" in NOTICES
    and "static func resolve(" in NOTICES
    and "items.isEmpty, serverUnread > 0" in NOTICES
    and "let motion = eyeMotion(" in DISCOVER
    and "let time = date.timeIntervalSinceReferenceDate" in DISCOVER
    and "!reduceMotion && surfaceMotionActive" in DISCOVER
    and "private var eyeOpacity: Double" in DISCOVER
    and "case .unread:\n            return 1" in DISCOVER
    and "y: max(0.16, 1 - blink * 0.90)" in DISCOVER
    and "x: max(0.82, 1 - blink * 0.18)" in DISCOVER
    and "let targetsX: [CGFloat]" in DISCOVER
    and "let targetsY: [CGFloat]" in DISCOVER
    and "let gazePeriod = 4.6" in DISCOVER
    and "let blinkPeriod = 4.3" in DISCOVER
    and "RadialGradient(" in DISCOVER[
        DISCOVER.index("private struct MomentNoticeEyes: View"):
        DISCOVER.index("private struct MomentNoticePeekCard: View")
    ]
    and "return ZStack {\n"
        "            RoundedRectangle(cornerRadius: 5.0, style: .continuous)"
    in DISCOVER
    and "playArrivalBounce()" in DISCOVER
    and "private var momentNoticeAlertActive: Bool" in DISCOVER
    and "momentNoticeState.isUnread" in DISCOVER
    and "MomentNoticeEyes(\n                    state: state" in DISCOVER
    and "MomentNoticeEyes(\n                        state: momentNoticeState" in DISCOVER
    and "showsBadge: false" in DISCOVER
    and "blinkLoop" not in DISCOVER
    and "glanceLoop" not in DISCOVER
    and "private var momentNoticeLocallySeenIds" in APP
    and "normalizedMomentNotices(" in APP
    and "momentNoticeLocallySeenIds.formUnion(" in APP
    and DISCOVER.count("acknowledgeMomentNotices(app)") >= 2
    and "func acknowledgeMomentNotices(_ app: AppState)" in NOTICES
    and NOTICES.count("app.clearMomentNoticeUnread()") >= 2
    and NOTICES.count("await API.shared.markMomentNoticesSeen()") >= 2,
    "the rebuilt Life Circle eyes must use NOMI-like luminous glass orbs, "
    "shared-time saccades, natural single/double blinks and arrival bounce "
    "while unread intensity and badge state derive from the visible notice "
    "state, and "
    "clearing or opening notices must synchronize list and server seen state",
)
require(
    'else if ev.type == "moment-notice",\n'
    '                  let n = obj["unread"] as? Int' in REALTIME
    and 'obj["notices"] as? [[String: Any]]' in REALTIME
    and "momentNoticeUnread: unread" in SERVER
    and "function pushMomentNoticeSnapshot(toUserId)" in SERVER
    and "notices: items" in SERVER
    and ".forEach(pushMomentNoticeSnapshot)" in SERVER,
    "new notice pushes, retractions and seen state must carry the same "
    "authoritative unread count and active rows back to every live client",
)
require(
    "Array(items.prefix(2).enumerated())" in card
    and "noticeRow(notice)" in card
    and "Button { onOpen(notice) }" in card
    and "Button(action: onSeeAll)" in card
    and 'Text(Tr("查看全部互动"))' in card,
    "the eyes must expose at most two tappable notices plus the full list entry",
)
require(
    "onOpen: { notice in\n                            openMomentNoticeFromPeek(notice)"
    in DISCOVER
    and "openNotice(notice)" in DISCOVER
    and "showNoticeList = true" in all_action,
    "a peek row must open its moment while the footer opens the complete list",
)
require(
    "if let like = items.first(where: { $0.kind == \"like\" })" in API
    and '$0.kind == "comment" || $0.kind == "reply"' in API
    and "Array(result.prefix(2))" in API,
    "the compact preview must contain one latest like and one latest comment/reply",
)
require(
    "momentPreview: String((moment && moment.content) || '').slice(0, 60)" in SERVER
    and "momentThumb: String(" in SERVER
    and "const active = mine.filter((r) => momentNoticeState(r) !== 'retracted')" in SERVER
    and "if (parts[0] === 'moments' && parts.length === 2 && method === 'GET')" in SERVER
    and "func moment(id: String) async -> Moment?" in API_SWIFT
    and "await API.shared.moment(id: mid)" in DISCOVER,
    "notice rows need a persisted moment snapshot and a direct moment fetch "
    "so a different owner shard cannot erase the bell contents",
)
require(
    "private var rowHeightCache: [String: CGFloat] = [:]\n"
    "        private var rowHeightWidth: CGFloat = 0" in FEED
    and "heightForRowAt indexPath: IndexPath" in FEED
    and "measuredHeight(for: item, width: width)" in FEED
    and "sizingCell.configure(" in FEED
    and "invalidateRowHeight(for: id)" in FEED
    and "table.rowHeight = 1" in FEED
    and "table.estimatedRowHeight = 0" in FEED
    and "height: 4_096" in FEED
    and "UITableView.automaticDimension" not in FEED,
    "moment rows need measured, cached heights so scrolling cannot compress "
    "cards while estimated or ambiguous sizing catches up",
)
require(
    "const MOMENT_NOTICE_STATES = new Set(['unread', 'seen', 'retracted'])" in SERVER
    and "row.state = 'retracted'" in SERVER
    and "queueMomentReplicationRecords([{ notice: row }])" in SERVER
    and "noticeSeen: { userId: user.id, at: seenAt }" in SERVER
    and "momentNoticeState(row) !== 'retracted'" in SERVER
    and "const active = mine.filter(" in SERVER
    and "both cross-shard interactions must be unread" in SERVER_TEST
    and "every((row) => row.state === 'seen')" in SERVER_TEST,
    "moment notices must complete the unread/seen/retracted state machine "
    "across shards instead of writing to one cell only",
)
require(
    "python3 tools/verify-moment-notice-peek.py" in WORKFLOW,
    "the notice peek and stable row-height regression must run in the iOS gate",
)

print("moment-notice-peek: passed")
