#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
STATE = (ROOT / "Sources" / "PinnedConversationState.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")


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
    "enum PinnedChatPhase" in STATE
    and "case pinning" in STATE
    and "case unpinning" in STATE
    and '"chris.pinnedOrder." + nextUserId' in STATE
    and '"chris.pinnedOrder." + userId' in STATE,
    "pinned order must persist per signed-in account",
)
require(
    "pending[chatId] = operation" in STATE
    and "pending[chatId]?.id == operation.id" in STATE
    and "ranks[chatId] = (ranks.values.min() ?? 0) - 1" in STATE
    and "ranks.removeValue(forKey: chatId)" in STATE,
    "new pins must enter at the top and unpins must release their slot",
)
require(
    "private var confirmed: [String: Bool] = [:]" in STATE
    and "confirmed[chatId] = finalPinned" in STATE
    and "guard let expected = confirmed[chatId] else { continue }" in STATE
    and "resolved[index].pinned == expected" in STATE
    and "if serverBacked {" in STATE,
    "confirmed pin state must survive stale shard snapshots until the server converges",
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
    and "entries.append(contentsOf: pinnedEntries)" in CHATS
    and CHATS.index("entries.append(contentsOf: pinnedEntries)")
        < CHATS.index("for key in sortedOfficialRowKeys")
        < CHATS.index("entries.append(contentsOf: regularEntries)"),
    "pinned conversations must render above every official row",
)
require(
    'let priority = ["digest": 2, "pay": 1]' in CHATS
    and 'keys.append("official")' not in CHATS
    and 'keys.append("weather")' not in CHATS
    and "case weather" not in CHATS,
    "weather and announcement pseudo conversations must stay deleted",
)

print("pinned-chat-order: passed")
