#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatList.swift").read_text(encoding="utf-8")
CARD = (ROOT / "Sources" / "NativeChatDeleteCard.swift").read_text(
    encoding="utf-8"
)
ROW_ORDER = (
    ROOT / "Sources" / "ConversationRowOrderStore.swift"
).read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat-list-order verification failed: " + message)


require("var listTimestamp" in API, "chat must expose a fallback timestamp")
require("var listActivityDate" in API, "chat must expose the ordering date")
require("let date = row.listActivityDate" in APP,
        "chat ordering must use the shared fallback date")
ORDER = APP.split("private func orderedChatsForList", 1)[1].split(
    "private func mergeServerChat", 1
)[0]
require(
    "stableOfficialIdentity" in API
    and "var isOfficialConversation: Bool" in API
    and "let normalRows = resolvedRows.filter { $0.pinned != true }" in ORDER
    and "let normalOfficial = normalRows" in ORDER
    and ".filter(\\.isOfficialConversation)" in ORDER
    and "stableOfficialListRank($0)" in ORDER
    and ORDER.index("let normalPersonal = normalRows")
        < ORDER.index("let ta = activity[$0.id] ?? .distantPast")
        < ORDER.index("if ta != tb { return ta > tb }")
    and ORDER.index("if ta != tb { return ta > tb }")
        < ORDER.index("let normalOfficial = normalRows"),
    "official rows must use a stable identity bucket independent of activity time",
)
require(CHATS.count("TimeFmt.listConversation(chat.listTimestamp)") >= 2,
        "all chat-list time labels must use the shared fallback timestamp")
require("TimeFmt.date($0.lastMessage?.createdAt ?? $0.updatedAt)" not in APP,
        "ordering must not discard a valid updatedAt after a malformed message time")
ENTRIES = CHATS.split("private func nativeChatEntries", 1)[1].split(
    "private var nativeChatAppearance", 1
)[0]
require(
    'id: "weather"' in ENTRIES
    and 'kind: .weather' in ENTRIES
    and 'id: "official"' in ENTRIES
    and "officialConversationRow" in CHATS
    and "let hasSystemTeam = chatEntries.contains" in ENTRIES
    and "if !hasSystemTeam" in ENTRIES
    and "OfficialNoticeCenterView.activeNoticeCount" in CHATS
    and '"weather": 2' in CHATS
    and 'keys.append("weather")' in CHATS,
    "weather and the counted official announcement row must stay fixed "
    "without duplicating a real system-team conversation",
)
require(
    "chat.stableOfficialIdentity" in CHATS
    and "func identity(_ chat: Chat)" not in CHATS
    and
    "private var sortedOfficialRowKeys: [String]" in CHATS
    and "for key in sortedOfficialRowKeys" in ENTRIES
    and "systemOfficialRows" not in CHATS
    and "if left != right { return left > right }" in CHATS
    and "let left = officialRowStamp(lhs)" not in CHATS,
    "built-in official service entries must keep a fixed priority instead of moving by activity time",
)
require(
    "rawRegularEntries.enumerated().map" in ENTRIES
    and "entry.chat?.listActivityDate ?? .distantPast" in ENTRIES
    and "return lhs.date > rhs.date" in ENTRIES
    and "return lhs.offset < rhs.offset" in ENTRIES,
    "the conversation-page presentation layer must interleave official and "
    "personal chats by latest activity without changing the protected core order",
)
require(
    "locallyHiddenLastMessage" in APP
    and "locallyHiddenLastMessageAt" in APP
    and "hiddenChatHasNewerActivity(incomingChat)" in APP
    and "private func applyRealtimeDelivery(" in APP,
    "stale realtime snapshots must not revive a deleted or hidden conversation",
)
require(
    "timeIntervalSince(locallyHiddenAt[id] ?? .distantPast) > 3" not in APP,
    "deleted or hidden conversations must not expire back into the list after three seconds",
)
require(
    "private var chatListOrderMessageKey" in APP
    and "private var chatListOrderActivity" in APP
    and "private func stableChatListActivity" in APP
    and "private func chatOrderMessageKey(_ row: Chat)" in APP
    and "if key == chatListOrderMessageKey[row.id]" in APP
    and "private func pruneChatOrderCache(keeping ids: Set<String>)" in APP
    and "let pa = previousPosition[$0.id] ?? Int.max" in APP
    and "if pa != pb { return pa < pb }" in APP,
    "unchanged conversations must keep one semantic message key and prior tie order",
)
require(
    "let ra = $0.botRank" not in ORDER
    and "let rb = $1.botRank" not in ORDER
    and "let ta = activity[$0.id] ?? .distantPast" in ORDER
    and "if ta != tb { return ta > tb }" in ORDER,
    "normal conversation order must depend only on stable activity, never transient rank fields",
)
require(
    "func promoteToFront(_ chatId: String)" in ROW_ORDER
    and "orderedChatIds.removeAll { $0 == chatId }" in ROW_ORDER
    and "private func moveToFront(_ chatId: String) -> Bool" in ROW_ORDER
    and "orderedChatIds.insert(chatId, at: 0)" in ROW_ORDER
    and "activityDriven: Bool = false" in ROW_ORDER
    and "activityLeaderStamp: String = \"\"" in ROW_ORDER
    and "private struct ActivityCursor" in ROW_ORDER
    and "activityCursor != nextCursor" in ROW_ORDER
    and "_ = moveToFront(leader)" in ROW_ORDER
    and "private func persistActivityLeader(" in ROW_ORDER
    and "let tracksActivity = chatFilter == .all" in CHATS
    and "activityDriven: tracksActivity" in CHATS
    and "private func nativeConversationActivityStamp(" in CHATS
    and "ConversationRowOrderStore.shared.promoteToFront(" in (
        ROOT / "Sources" / "MessageActions.swift"
    ).read_text(encoding="utf-8")
    and "promoteConversationForRecentActivity" not in APP,
    "fresh outgoing or incoming activity must promote that ordinary "
    "conversation to the first row in the presentation layer without "
    "touching AppState, rebuilding the list or ignoring the user's saved "
    "order for unchanged rows",
)
BADGE = APP.split("func refreshDotCounts()", 1)[1].split(
    "func rememberLastUser()", 1
)[0]
require(
    "preserveCurrentOrder: true" in BADGE
    and "let needsOrdering = updated.contains" in BADGE
    and "needsOrdering ? orderedChatsForList(updated) : updated" in BADGE
    and "let combined = recent" not in BADGE
    and "orderedChatsForList(combined)" not in BADGE,
    "the periodic badge poll must update rows in place and never sort a recent-chat subset",
)
MERGE = APP.split("private func mergeServerChats(", 1)[1].split(
    "private func orderedChatsForList", 1
)[0]
require(
    "preserveCurrentOrder: Bool = false" in MERGE
    and "if !preserveCurrentOrder {" in MERGE
    and "if preserveCurrentOrder {" in MERGE
    and "let updated = chats.map { nextById[$0.id] ?? $0 }" in MERGE
    and "return applyLocalRemarksToChats(additions + updated)" in MERGE
    and "pruneChatOrderCache(keeping: Set(canonical.map(\\.id)))" in MERGE,
    "subset merges must preserve the existing visible order and only full snapshots may prune order cache",
)
require(
    "private func visibleOrderAnchor(" in NATIVE
    and "let visibleAnchor = visibleOrderAnchor(" in NATIVE
    and "targetOrder: nextOrder" in NATIVE
    and "let targetPositions = Dictionary(" in NATIVE
    and "anchoring that row would drag the whole viewport" in NATIVE
    and "if lhs.shift != rhs.shift { return lhs.shift < rhs.shift }" in NATIVE
    and "let indexPath = dataSource.indexPath(for: visibleAnchor.id)" in NATIVE
    and "target.y = table.rectForRow(at: indexPath).minY" in NATIVE,
    "list reorders must anchor the visible conversation instead of an offscreen prefix",
)
REFRESH = NATIVE.split("private func refreshVisibleRows(ids:", 1)[1].split(
    "private func visibleOrderAnchor", 1
)[0]
require(
    "refreshVisibleRows(ids: Set(reload))" in NATIVE
    and "snapshot.reloadItems(reload)" not in NATIVE
    and "dataSource.apply(snapshot, animatingDifferences: animated) {\n"
        "                    applyCompletion()\n"
        "                }" in NATIVE
    and "layoutIfNeeded" not in REFRESH
    and "setContentOffset" not in REFRESH,
    "content-only row updates must reconfigure in place without forced table layout or offset writes",
)
require(
    "private func presentNativeChatDeleteConfirmation(" in NATIVE
    and 'title: Tr("删除这个会话？")' in NATIVE
    and 'title: Tr("确认删除")' in CARD
    and "NativeChatDeleteCardViewController" in CARD
    and "UIVisualEffectView" in CARD
    and "presentNativeChatDeleteCard(" in NATIVE
    and "onCancel: @escaping () -> Void" in NATIVE
    and "onConfirm: @escaping () -> Void" in NATIVE
    and 'title: Tr("取消")' in CARD
    and "onCancel: onCancel" in NATIVE
    and "onConfirm: onConfirm" in NATIVE
    and "if confirmed {\n                    self.onConfirm()\n                } else {\n                    self.onCancel()\n                }" in CARD
    and "contextMenuConfigurationForRowAt indexPath: IndexPath" in NATIVE
    and "return UIMenu(" in NATIVE
    and "attributes: .destructive" in NATIVE
    and "configuration.onDelete()" in NATIVE
    and "UISwipeActionsConfiguration" not in NATIVE
    and "UIContextualAction" not in NATIVE,
    "long-press deletion must use one native context-menu action and one "
    "refined system-material confirmation card before committing",
)

print("chat-list-order: passed")
