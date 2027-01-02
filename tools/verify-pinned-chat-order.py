#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
STATE = (ROOT / "Sources" / "PinnedConversationState.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
GROUP = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
OFFICIAL_STATE = (ROOT / "Sources" / "OfficialAccountState.swift").read_text(
    encoding="utf-8"
)
SETTINGS = (ROOT / "Sources" / "AppleSettingsView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("pinned chat order verification failed: " + message)


order_block = APP[
    APP.index("private func orderedChatsForList"):
    APP.index("private func mergeServerChat", APP.index("private func orderedChatsForList"))
]
require(
    "pinnedConversationState.sortedPinned(" in order_block
    and "serverBacked: true" in APP
    and "pinnedConversationState.applyingPending(" in order_block
    and "serverBacked: serverBacked" in order_block
    and "resolvedRows.filter { $0.pinned == true }" in order_block,
    "pending pin changes must survive stale refreshes with a stable rank",
)
require(
    "guard let finalPinned = app.finishPinnedTransition(" in CHATS
    and "app.show(finalPinned ? Tr(\"已置顶\") : Tr(\"已取消置顶\"))" in CHATS
    and GROUP.count("guard let finalPinned = app.finishPinnedTransition(") == 2
    and GROUP.count("pinned = finalPinned") == 2,
    "conversation and group-info pin transitions must discard stale callbacks "
    "before mutating list or local toggle state and showing feedback",
)
require(
    "enum PinnedChatPhase" in STATE
    and "case pinning" in STATE
    and "case unpinning" in STATE
    and '"chris.pinnedOrder." + nextUserId' in STATE
    and '"chris.pinnedOrder." + userId' in STATE,
    "pinned order must persist per signed-in account",
)
require(
    '"chris.pinnedRevisions." + nextUserId' in STATE
    and '"chris.pinnedServerState." + nextUserId' in STATE
    and '"chris.pinnedRevisions." + userId' in STATE
    and '"chris.pinnedServerState." + userId' in STATE
    and "latestRevision = decoded" in STATE
    and "latestServerPinned = decoded" in STATE
    and "var metadataChanged = false" in STATE
    and "if changed || metadataChanged { persist() }" in STATE,
    "pinned revisions and confirmed server pin state must survive relaunches "
    "per account so an older shard snapshot cannot flip pinned rows on startup",
)
require(
    "pending[chatId] = operation" in STATE
    and "pending[chatId]?.id == operation.id" in STATE
    and "guard pending[chatId]?.id == operation.id else { return nil }" in STATE
    and "ranks[chatId] = (ranks.values.min() ?? 0) - 1" in STATE
    and "ranks.removeValue(forKey: chatId)" in STATE,
    "new pins must enter at the top and unpins must release their slot",
)
apply_block = STATE[
    STATE.index("func applyingPending"):
    STATE.index("func reconcilePinnedOrder")
]
require(
    "private var latestRevision: [String: Int] = [:]" in STATE
    and "private var latestServerPinned: [String: Bool] = [:]" in STATE
    and "serverRevision: Int?" in STATE
    and "let nextRevision = max(" in STATE
    and "latestRevision[chatId] = nextRevision" in STATE
    and "let incomingRevision = max(0, resolved[index].pinRevision ?? 0)" in STATE
    and "let knownRevision = latestRevision[chatId] ?? -1" in STATE
    and "if incomingRevision <= knownRevision," in STATE
    and "let shouldProtect = knownRevision > 0 || stable" in STATE
    and "if shouldProtect {" in STATE
    and "resolved[index].pinned = stable" in STATE
    and "guard !pending.isEmpty || !latestRevision.isEmpty else { return rows }"
    not in apply_block
    and "guard !rows.isEmpty else { return rows }" in apply_block
    and "pinRevision" in (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8"),
    "pin state must use a monotonic server revision so stale or same-revision "
    "conflicting shard snapshots can never overwrite a confirmed pin, while "
    "zero-revision legacy pins still converge when an initially stale snapshot "
    "is followed by a valid pinned snapshot",
)
require(
    "if let operation = pending[chatId] {" in apply_block
    and apply_block.index("if let operation = pending[chatId] {")
    < apply_block.index("let incomingRevision = max(0, resolved[index].pinRevision ?? 0)"),
    "a new pending pin or unpin must override any previous confirmed value",
)
require(
    "func reconcilePinnedOrder(in rows: [Chat]) -> [Chat]" in STATE
    and "resolvedRows = pinnedConversationState.reconcilePinnedOrder(" in APP
    and "guard let finalPinned = pinnedConversationState.settle(" in APP
    and ") -> Bool? {" in STATE
    and "Array(rows.enumerated()).sorted" in STATE
    and "return lhs.offset < rhs.offset" in STATE,
    "pinned rows missing a local rank must get a persistent stable slot and "
    "stale network completions must never overwrite a newer list state",
)
require(
    "if desiredPinned {" in STATE
    and "resolved[index].pinned = operation.desiredPinned" in STATE,
    "pinning must reserve the top rank while an unpin keeps the prior rank until confirmation",
)
require(
    "beginPinnedTransition" in CHATS
    and "finishPinnedTransition" in APP
    and "API.shared.setPinned" in CHATS,
    "the UI must enter the transition state before awaiting the server",
)
require(
    "private enum ChatHydrationPhase" in APP
    and "private func beginChatHydration(userId: String)" in APP
    and "private func settleChatHydration(epoch: Int)" in APP
    and "chatHydrationPhase == .hydrating" in APP
    and "return preservingCurrentChatOrder(canonical)" in APP
    and "await syncDeviceChats()" in APP
    and "settleChatHydration(epoch: hydrationEpoch)" in APP,
    "new-account hydration must freeze list order until the first sync settles",
)
require(
    "let pinnedEntries = chatEntries.filter { $0.chat?.pinned == true }" in CHATS
    and "let pinnedChats = pinnedEntries.compactMap(\\.chat)" in CHATS
    and "kind: .pinned" in CHATS
    and "chats: pinnedChats" in CHATS
    and CHATS.index("kind: .pinned")
        < CHATS.index("for key in sortedOfficialRowKeys")
        < CHATS.index("entries.append(contentsOf: regularEntries)")
        and 'id: "serviceHeader"' not in CHATS
        and "private var serviceConversationHeader" not in CHATS
        and "private func pinnedConversationStrip" in CHATS
        and "static func == (lhs: NativeChatEntry, rhs: NativeChatEntry)" in CHATS
        and "return lhs.chats.map(\\.id) == rhs.chats.map(\\.id)" in CHATS
        and "private func livePinnedConversationChats" in CHATS
        and "let liveChats = livePinnedConversationChats(chats)" in CHATS
        and "pinnedConversationScroll(" in CHATS
        and "selectedChatID: selectedChatID" in CHATS
        and "LandscapePinnedSelectionObserver" in CHATS
        and "pinnedStripAnchor" in CHATS
        and "ScrollViewReader { proxy in" in CHATS
        and "recordPinnedStripAnchorIfNeeded" in CHATS
        and "restoreRemovedPinnedStripAnchor" in CHATS
        and ".scrollPosition(id: $pinnedStripAnchor)" not in CHATS
        and "private func pinnedConversationScroll" in CHATS
        and "private func pinnedConversationAvatarBadge" in CHATS
        and ".frame(width: 68, height: 68)" in CHATS
        and "trim(from: 0.06, to: 0.34)" in CHATS
        and "Color.white.opacity(dark ? 0.19 : 0.96)" in CHATS
        and "if dark {\n"
            "                    Circle()\n"
            "                        .fill(\n"
            "                            RadialGradient(" in CHATS
        and "Color(hex: 0xD5EEFF)" in CHATS
        and "Color(hex: 0x3A98FF).opacity(0.24)" in CHATS
        and "Color(hex: 0xBDE5FF)" in CHATS
        and ".frame(width: 86, height: 88, alignment: .top)" in CHATS
        and "chat.lastMessage?.preview" not in CHATS[
            CHATS.index("let pinnedSignature = pinnedChats.map"):
            CHATS.index("entries.append(NativeChatEntry(\n                id: \"pinned\"")
        ],
    "the horizontal strip must show pinned conversations and reuse its "
    "hosting cell across content refreshes; only pinned membership/order "
    "changes may rebuild it, while landscape selection updates through one "
    "shared observer without replacing the horizontal scroll view",
)
require(
    'let priority = [' in CHATS
    and '"digest": 4,' in CHATS
    and '"official": 3,' in CHATS
    and 'keys.append("official")' in CHATS
    and "officialAccounts.builtInVisible(.digest)" in CHATS
    and "officialAccounts.builtInVisible(.announcements)" in CHATS
    and "officialAccounts.builtInVisible(.weather)" in CHATS
    and "officialAccounts.builtInVisible(.pay)" in CHATS
    and 'case "official":' in CHATS
    and "officialConversationRow" in CHATS
    and 'id: "official"' in CHATS
    and 'case "weather":' in CHATS
    and "weatherConversationRow" in CHATS
    and 'id: "weather"' in CHATS
    and "var builtInPinnedVisible: Bool" in OFFICIAL_STATE
    and "func setBuiltInPinnedVisible(_ visible: Bool)" in OFFICIAL_STATE
    and "private struct SettingsOfficialPinnedToggle: View" in SETTINGS
    and 'Label(Tr("会话页官方置顶"), systemImage: "pin.fill")' in SETTINGS
    and "officialAccounts.setBuiltInPinnedVisible(value)" in SETTINGS,
    "official rows must stay pinned above regular conversations without a "
    "services group, and the pinned section must remain user-disableable",
)
official_row_menus = [
    CHATS[
        CHATS.index("private var officialConversationRow"):
        CHATS.index("private var digestConversationRow")
    ],
    CHATS[
        CHATS.index("private var digestConversationRow"):
        CHATS.index("private var weatherRowName")
    ],
    CHATS[
        CHATS.index("private var payOfficialConversationRow"):
        CHATS.index("private var weatherConversationRow")
    ],
    CHATS[
        CHATS.index("private var weatherConversationRow"):
        CHATS.index("private func nativeChatEntries")
    ],
]
require(
    "private func unpinOfficialRow(_ kind: OfficialAccountKind)" in CHATS
    and "officialAccounts.setBuiltInVisible(kind, visible: false)" in CHATS
    and all(".contextMenu {" in block for block in official_row_menus)
    and all('Label(Tr("取消置顶"), systemImage: "pin.slash")' in block
            for block in official_row_menus)
    and "unpinOfficialRow(.announcements)" in official_row_menus[0]
    and "unpinOfficialRow(.digest)" in official_row_menus[1]
    and "unpinOfficialRow(.pay)" in official_row_menus[2]
    and "unpinOfficialRow(.weather)" in official_row_menus[3],
    "each official pinned row must support its own long-press unpin action "
    "and persist the removal through OfficialAccountStore",
)
pin_button = CHATS[
    CHATS.index("private func pinnedConversationButton"):
    CHATS.index("private func pinnedConversationLabel")
]
require(
    ".contextMenu {" in pin_button
    and "togglePin(chat, pinned: false)" in pin_button
    and "markUnread(chat)" in pin_button
    and "markRead(chat)" in pin_button
    and "hide(chat, clear: false)" in pin_button
    and "pinnedDeleteChat = chat" in pin_button
    and 'Label(Tr("取消置顶"), systemImage: "pin.slash")' in pin_button
    and "@State private var pinnedDeleteChat: Chat?" in CHATS
    and "remove(chat)" in CHATS
    and 'Tr("删除这个会话？")' in CHATS,
    "every horizontal pinned avatar must support the full long-press menu "
    "for unpin, unread, hide and confirmed delete",
)

print("pinned-chat-order: passed")
