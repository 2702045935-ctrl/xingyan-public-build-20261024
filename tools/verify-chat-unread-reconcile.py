#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat unread reconcile verification failed: " + message)


require("var recentChats: [Chat]?" in API
        and "var unreadTotal: Int?" in API
        and "unreadTotal: Int?, recentChats: [Chat])?" in API,
        "badge polling must decode recent chat snapshots")
require("mergeServerChats(\n                d.recentChats,\n                preserveCurrentOrder: true" in APP
        and "let needsOrdering = updated.contains" in APP
        and "needsOrdering ? orderedChatsForList(updated) : updated" in APP
        and "let combined = recent" not in APP,
        "foreground badge polling must merge partial recent snapshots in place "
        "without reordering or dropping chats")
require(
    "let serverRows = Dictionary(" in APP
    and "d.recentChats.map { ($0.id, $0) }" in APP
    and "out.unread = server.unread" in APP
    and "out.flagged = server.flagged" in APP
    and "optimisticChats[row.id] = nil" in APP,
    "foreground polling must let an authoritative same-message snapshot clear stale row unread",
)
require(".slice(0, 20)" in SERVER and ".map((chat) => chatSummary(chat, user.id))" in SERVER,
        "badge-counts must return a bounded recent chat snapshot")
require(
    "unreadTotal: unreadTotalOf(user.id)" in SERVER
    and "if ((c.mutedFor || []).includes(userId)) return;" in SERVER
    and "authoritativeUnreadTotal = d.unreadTotal" in APP
    and "app.unreadForIcon" in (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8"),
    "foreground and APNs badges must share the same muted-aware total",
)
require(
    "now.timeIntervalSince(stamp) >= 2" in APP
    and "out.unread = server.unread" in APP
    and "optimisticChats[server.id] = nil" in APP,
    "a stable server snapshot must retire stale optimistic unread counters",
)
require(
    "private func adjustAuthoritativeUnread(from old: Chat?, to new: Chat?)" in APP
    and "let delta = unreadContribution(new) - unreadContribution(old)" in APP
    and APP.count("authoritativeUnreadTotal = nil") == 1,
    "realtime chat changes must preserve the server total and apply only their own delta",
)
require(
    "private var notificationOpenChatId: String?" in APP
    and "guard UIApplication.shared.applicationState == .active else { return nil }" in APP
    and APP.count("openChatId: notificationOpenChatId") == 3,
    "a backgrounded app must not treat the last visible chat as read",
)
require(
    "private func unreadContribution(_ chat: Chat?) -> Int" in APP
    and "guard let chat, chat.muted != true else { return 0 }" in APP
    and "return max(0, chat.unreadCount)" in APP,
    "badge accounting must keep the same muted-session rule as the server",
)
require(
    "type: 'read',\n      chatId: chat.id,\n      userId: user.id,\n      seq: lastSeq" in SERVER,
    "cross-device read events must identify the reading user",
)
require(
    "function scheduleBadgePush" in SERVER
    and "silent: true" in SERVER
    and "'content-available': 1" in SERVER
    and "silent ? 'background' : 'alert'" in SERVER,
    "offline devices need a badge-only APNs update after cross-device read",
)
require(
    "ev.userId.isEmpty || ev.userId == me?.id" in APP,
    "the client must accept old read events that omitted the user id",
)
require(
    "while !Task.isCancelled {\n                await self?.refreshDotCounts()" in APP,
    "dot polling must calibrate immediately before waiting for the next interval",
)
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
LIST = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(encoding="utf-8")
REALTIME = (ROOT / "Sources" / "Realtime.swift").read_text(encoding="utf-8")
KERNEL = (ROOT / "Sources" / "ChatUnreadKernel.swift").read_text(encoding="utf-8")
require(
    "struct ChatUnreadPresentation: Equatable" in KERNEL
    and "mutating func receive(" in KERNEL
    and "mutating func consume(" in KERNEL
    and "mutating func markRead()" in KERNEL
    and "guard hasUserScrolled else { return }" in KERNEL
    and "let incomingMessage = message.senderId != myId" in CHAT
    and "if incomingMessage && !atBottomNow" in CHAT
    and "unreadPresentation.receive(" in CHAT
    and "let entryUnread = max(0, initialUnreadCount ?? chat.unreadCount)" in CHAT
    and "initialUnreadCount: Int? = nil" in CHAT
    and "ChatUnreadPresentation(" in CHAT
    and "_unreadPresentation = State(" in CHAT
    and "@State private var unreadPresentation = ChatUnreadPresentation()" in CHAT
    and "unreadPresentation.raiseTo(" in CHAT
    and "unreadPresentation.markRead()" in CHAT
    and "else if incomingMessage" in CHAT
    and "private func markConversationReadSoon() {\n        guard atBottomNow else { return }"
    in CHAT
    and "let count = unreadPresentation.count" in CHAT
    and "private var chatUnreadJumpCount: Int {\n"
        "        unreadPresentation.count" in CHAT
    and "unreadHere" not in CHAT
    and "unreadMessageIds" not in CHAT
    and "userScrolledSinceEntry" not in CHAT
    and "await app.loadChats()" not in CHAT[
        CHAT.index("private func markConversationReadSoon()"):
        CHAT.index(
            "private func seedUnreadMessageIDsIfNeeded()",
            CHAT.index("private func markConversationReadSoon()")
        )
    ]
    and "visibleTopItemID" not in CHAT
    and "visibleBottomItemID" not in CHAT,
    "the back count and right-side unread capsule must consume one native "
    "ChatUnreadPresentation state machine for entry snapshot, live arrival "
    "deduplication and reading progress without invalidating the message list",
)
require(
    "private var messagesChatHeader: some View" in CHAT
    and "messagesBackUnreadControl(action: back)" in CHAT
    and "private func messagesBackUnreadControl(" in CHAT
    and 'Image(systemName: "chevron.left")' in CHAT
    and "Text(UnreadBadgeText.value(count))" in CHAT
    and "foregroundStyle(adaptiveTopAccent)" in CHAT
    and "messagesBackUnreadControl(action: back)" in CHAT[
        CHAT.index("private var messagesChatHeader: some View"):
        CHAT.index("private var chatTopNavigation: AnyView")
    ],
    "the Messages back lane must combine the native interactive glass "
    "chevron and adaptive unread count inside one capsule without a "
    "separate floating badge",
)
require(
    "let onVisibleRange: ((Item.ID, Item.ID) -> Void)?" in LIST
    and "private func publishVisibleRange(_ collection: UICollectionView)" in LIST
    and "firstID != lastVisibleFirstID" in LIST
    and "parent.onVisibleRange?(firstID, lastID)" in LIST
    and "onVisibleRange: { firstID, lastID in" in CHAT
    and "unreadPresentation.messageIDs.isEmpty" in CHAT
    and "unreadPresentation.seed(messageIDs:" in CHAT
    and "unreadPresentation.hasUserScrolled" in CHAT
    and "unreadPresentation.consume(" in CHAT
    and "unreadPresentation.beginReading()" in CHAT
    and "jumpToFirstUnread()" in CHAT
    and "private func jumpToFirstUnread()" in CHAT
    and "clearVisibleUnreadProgress()" in CHAT,
    "visible item ranges and both unread controls must drive the same state "
    "machine only after real user reading progress",
)
require(
    "@Published private(set) var networkAvailable = true" in REALTIME
    and "app.offline || !realtime.networkAvailable" in CHAT
    and "Tr(\"离线 · 本机消息\")" in CHAT
    and "model.deliveryText = Tr(\"等待网络\")" in CHAT
    and "!chatOffline else { return }" in CHAT
    and "outbox[current].failed = false" in CHAT,
    "offline delivery must remain queued and quiet instead of becoming an error card",
)

print("chat-unread-reconcile: passed")
