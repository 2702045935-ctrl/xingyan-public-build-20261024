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
require("let recent = mergeServerChats(d.recentChats)" in APP
        and "let recentIds = Set(d.recentChats.map(\\.id))" in APP
        and "combined.append(row)" in APP,
        "foreground badge polling must reconcile partial recent snapshots without dropping chats")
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
require(
    "let incomingMessage = message.senderId != myId" in CHAT
    and "if incomingMessage && !atBottomNow" in CHAT
    and "unreadHere += 1" in CHAT
    and "_unreadHere = State(initialValue: max(0, chat.unreadCount))" in CHAT
    and "unreadHere = max(unreadHere, chat.unreadCount)" in CHAT
    and "else if incomingMessage" in CHAT
    and "private func markConversationReadSoon() {\n        guard atBottomNow else { return }"
    in CHAT,
    "the back control must preserve the entry snapshot and accumulate newer unread messages",
)
require(
    "ChatHeaderGlassGroup(lightInk: topBarUsesLightInk)" in CHAT
    and "if let badge = leftUnreadBadge" in CHAT
    and "Image(systemName: \"chevron.left\")" in CHAT
    and ".fill(adaptiveTopInk.opacity(0.10))" in CHAT,
    "the native back chevron and unread count must share one glass control",
)
require(
    "let onVisibleRange: ((Item.ID, Item.ID) -> Void)?" in LIST
    and "private func publishVisibleRange(_ collection: UICollectionView)" in LIST
    and "firstID != lastVisibleFirstID" in LIST
    and "parent.onVisibleRange?(firstID, lastID)" in LIST
    and "onVisibleRange: { firstID, lastID in" in CHAT
    and "unreadMessageIds.subtract(consumed)" in CHAT
    and "unreadHere = min(unreadHere, unreadMessageIds.count)" in CHAT
    and "private func chatNavigationOrb(" in CHAT
    and "count: unreadMessageIds.count" in CHAT
    and "count: unreadHere" in CHAT
    and "private func unreadDirectionBadge(count: Int)" in CHAT
    and "@State private var userScrolledSinceEntry = false" in CHAT
    and "if userScrolledSinceEntry," in CHAT
    and "if next, userScrolledSinceEntry" in CHAT
    and "jumpToFirstUnread()" in CHAT
    and "private func jumpToFirstUnread()" in CHAT
    and "private func updateVerticalEdgeState()" in CHAT
    and "private func jumpToConversationStart()" in CHAT
    and "private func jumpToBottomAndMarkRead()" in CHAT
    and 'Text(Tr("跳到最早消息"))' in CHAT
    and 'Text(Tr("跳到最新并清除未读"))' in CHAT
    and "ChatNavigationOrbStyle()" in CHAT
    and "if !atTop" in CHAT
    and "clearVisibleUnreadProgress()" in CHAT,
    "visible item ranges and both arrow controls must drive unread consumption",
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
