#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
KERNEL = (ROOT / "Sources" / "ChatUnreadKernel.swift").read_text(encoding="utf-8")
REALTIME = (ROOT / "Sources" / "Realtime.swift").read_text(encoding="utf-8")
SESSION = (ROOT / "Sources" / "SessionTokenState.swift").read_text(encoding="utf-8")
NATIVE_LIST = (ROOT / "Sources" / "NativeChatList.swift").read_text(encoding="utf-8")
NATIVE_ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
LOCAL_NOTIFY = (ROOT / "Sources" / "LocalNotify.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
MENTION_INDEX = (ROOT / "server" / "lib" / "mention-index.js").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("realtime chat state verification failed: " + message)


require(
    "Realtime.shared.setChatEventHandler { [weak self] event in" in APP
    and "if Self.isChatStateEvent(ev.type) {" in REALTIME
    and "ev.tick = tick" in REALTIME
    and "chatEventHandler?(ev)" in REALTIME
    and "if Realtime.isChatStateEvent(ev.type) {\n                // AppState"
    in APP,
    "chat state events must bypass the lossy single-slot SwiftUI event path",
)
require(
    "case \"message\", \"chat\", \"read\", \"receipt\", \"sync\", \"recall\", \"ready\":"
    in REALTIME,
    "every event that mutates the conversation list must use the direct handler",
)
require(
    "private func applyRealtimeDelivery(chat incomingChat: Chat?," in APP
    and "let advances: Bool" in APP
    and "applyRealtimeDelivery(\n                chat: ev.chat," in APP
    and "private func applyRealtimeChat(" not in APP
    and "private func applyRealtimeMessage(" not in APP
    and "private func ensureIncomingUnread(" not in APP,
    "realtime chat and message state must have one native atomic reducer",
)
require(
    "private func mergeSameMessageSummary(" in APP
    and "private func hasUnresolvedMention(server: Chat, local: Chat) -> Bool" in APP
    and "!hasUnresolvedMention(server: server, local: local)" in APP
    and "&& previous?.lastMessage?.mentionMe == true)" in APP
    and "if (x.lastMessage?.mentionMe ?? false)"
    in APP,
    "same-message snapshots must preserve a pending mention until the server catches up",
)
require(
    "private func beginChatSnapshot() -> Int" in APP
    and "private func invalidateChatSnapshots()" in APP
    and "guard acceptsChatSnapshot(chatGeneration) else { return }" in APP
    and APP.count("invalidateChatSnapshots()") >= 7,
    "older conversation-list responses must not overwrite a newer live state",
)
require(
    all(marker not in APP + KERNEL + REALTIME + NATIVE_LIST + NATIVE_ROW
        for marker in ("CHRIS_", "FIX_V", "补丁")),
    "chat delivery and native list code must not retain versioned patch markers",
)
require(
    "static let foregroundRecoveryDelay: UInt64 = 3_000_000_000" in KERNEL
    and "static let backgroundRecoveryDelay: UInt64 = 15_000_000_000" in KERNEL
    and "ChatUnreadKernel.foregroundRecoveryDelay" in APP
    and "ChatUnreadKernel.backgroundRecoveryDelay" in APP
    and "await self?.refreshDotCounts()\n                await self?.syncRecentMessages"
    in APP,
    "foreground badge recovery must be fast and run immediately after realtime reconnect",
)
require(
    "static func realtimeUnread(" in KERNEL
    and "guard openChatId != chatId else { return 0 }" in KERNEL
    and "ChatUnreadKernel.realtimeUnread(" in APP
    and "ChatUnreadKernel.unreadAfterReceivingMessage(" in APP
    and "private func reconcileIncomingNotification(" in APP
    and "ChatUnreadKernel.shouldNotify(" in APP
    and APP.count("reconcileIncomingNotification(") >= 5
    and "notifyIncomingRow(immediate)" not in APP,
    "all native message sources must share one unread and notification transition kernel",
)
require(
    "static func iconValue(" in KERNEL
    and "return clamp(authoritativeTotal - max(0, locallyHiddenUnread))" in KERNEL
    and "ChatUnreadKernel.iconValue(" in APP
    and "systemBotUnread" not in APP,
    "all badge surfaces must use the authoritative native unread kernel",
)
require(
    "let iconBadge = max(0, min(999, badge))" in LOCAL_NOTIFY,
    "a zero badge must clear instead of being forced back to one",
)
require(
    "function deliveryOnlineIds()" in SERVER
    and "function deliveryPresenceSet()" in SERVER
    and "const deliveryOnline = deliveryPresenceSet();" in SERVER
    and "const visibleOnline = onlinePresenceSet();" in SERVER
    and "const recipients = onlineMembersOfChat(chat, deliveryOnline);" in SERVER
    and "online: visibleOnline," in SERVER
    and "online: deliveryOnlineIds()," in SERVER,
    "message delivery must be independent from visible online-status mode",
)
require(
    "const localCallActive = localCallActiveFor(user.id);" in SERVER
    and SERVER.index("ws.sendText(socket, JSON.stringify({\n    type: 'ready'")
        < SERVER.index("authoritativeCallActiveFor(user.id).then")
    and "}, 220);" in SERVER
    and "type: 'callState'" in SERVER
    and 'if ev.type == "callState"' in (
        ROOT / "Sources" / "CallCenter.swift"
    ).read_text(encoding="utf-8")
    and '"callState"' in REALTIME,
    "ready must not wait for the cross-shard call authority; call state follows separately",
)
require(
    "ws.sendText(socket, JSON.stringify({ type: 'socketReady' }));" in SERVER
    and SERVER.index("type: 'socketReady'")
        < SERVER.index("const localCallActive")
    and 'if ev.type == "socketReady"' in REALTIME,
    "the UI ready acknowledgement must arrive before business snapshots",
)
require(
    "const index = (summaryContext && summaryContext.mentionIndex)" in SERVER
    and "mentionMe = hasUnreadMention(index, forUserId, readSeq);" in SERVER
    and "summaryContext.mentionIndex = mentionIndexForChat(chat.id, messageRows);"
    in SERVER
    and "messageRows.slice(-40)" not in SERVER,
    "unread mentions must survive beyond the most recent forty group messages",
)
require(
    "enum RealtimePhase: Equatable" in REALTIME
    and "case recovering(attempt: Int, retryAfter: TimeInterval)" in REALTIME
    and "private func transition(to next: RealtimePhase)" in REALTIME
    and "private var socketSession: URLSession?" in REALTIME
    and "private var socketGeneration = 0" in REALTIME
    and "let transport = makeRealtimeSession()" in REALTIME
    and "req.assumesHTTP3Capable = false" in REALTIME
    and 'forHTTPHeaderField: "X-Xingyan-Device-Id"' in REALTIME
    and 'forHTTPHeaderField: "X-Device-Id"' not in REALTIME
    and "self.socketGeneration == generation" in REALTIME
    and "if ready || age < 12 { return }" in REALTIME
    and "noFirstFrame: true" in REALTIME
    and "failedSession?.invalidateAndCancel()" in REALTIME
    and "if wasReady, Date().timeIntervalSince(socketUpAt) > 10" in REALTIME
    and "func retryNow()" in REALTIME
    and "directFallbackHost = \"43.242.194.89:8443\"" in REALTIME
    and "preferDirectTransport" in REALTIME
    and "private var preferDirectTransport = false" in REALTIME
    and "if directTransportFailures >= 1" in REALTIME
    and "let firstFrameTimeout: UInt64 = usesDirectFallback ? 5 : 12" in REALTIME
    and "ceiling = 1.2" in REALTIME
    and "let publicIngressConnection = isPublicIngressConnection" in REALTIME
    and "error.code == .cannotParseResponse" in REALTIME
    and "forceDirectFallback" in REALTIME
    and "if sessionValid && Date().timeIntervalSince(socketUpAt) < 3" in REALTIME
    and "socket?.cancel(with: .goingAway, reason: nil)" in REALTIME
    and "&nonce=" in REALTIME,
    "realtime must preserve the verified B2612092124 recovery strategy "
    "and bounded retry state",
)
boot_start = APP.index("func boot() async")
boot_end = APP.index("static func cachedUser(username:", boot_start)
boot = APP[boot_start:boot_end]
require(
    "Realtime.shared.start()" in boot
    and boot.index("Realtime.shared.start()") < boot.index("await refreshUI(force: true)"),
    "startup must begin the realtime handshake before profile and UI refresh work",
)
quick_start = APP.index("func quickLogin(")
quick_end = APP.index("func contact(for id: String)", quick_start)
quick = APP[quick_start:quick_end]
require(
    quick.index("API.shared.setToken(nextToken)") < quick.index("Realtime.shared.start()")
    < quick.index("let s = try await API.shared.session()"),
    "quick login must start realtime immediately after token install, before session refresh",
)
scene_start = APP.index(".onChange(of: scenePhase)")
scene = APP[scene_start:APP.index(".onReceive(NotificationCenter.default.publisher", scene_start)]
require(
    "KeepAlive.shared.stop()\n                Realtime.shared.start()\n                Task {"
    in scene,
    "foreground recovery must start realtime before the refresh queue",
)
require(
    "enum SessionTokenPhase: Equatable" in SESSION
    and "case rejected(SessionTokenRejection)" in SESSION
    and "func networkDegraded()" in SESSION
    and "func rejected(_ reason: SessionTokenRejection)" in SESSION
    and "SessionTokenState.shared.tokenInstalled()" in API
    and "SessionTokenState.shared.tokenCleared()" in API
    and "SessionTokenState.shared.authenticated()" in REALTIME,
    "login token validity must be separate from transient network failures",
)
require(
    "transitionDeviceSession" in SERVER
    and "async function commitDeviceSession(" in SERVER
    and "parsed.pathname === '/__shard/device-session'" in SERVER
    and "deviceSessionActive(user, {" in SERVER
    and "body.ds = String(deviceSession.deviceKey)" in SERVER,
    "device replacement and removal must use one owner-shard state authority",
)
require(
    "function hasUnreadMention(index, userId, lastReadSeq)" in MENTION_INDEX
    and "index.byUser.get(userId)" in MENTION_INDEX
    and "if (!message || message.recalled || seq <= 0) return null;" in MENTION_INDEX,
    "the server mention index must be incremental, per-user and recall-aware",
)
require(
    "python3 tools/verify-realtime-chat-state.py" in WORKFLOW
    and "node server/test/mention-index.test.js" in WORKFLOW,
    "realtime conversation-state regressions must run in the build gate",
)
header_start = CHATS.index("private var chatHeaderState: ChatHeaderState")
header = CHATS[header_start:CHATS.index("private var chatHeaderTint:", header_start)]
require(
    header.index("realtime.connected && realtime.ready")
    < header.index("if app.loadingChats")
    and header.index("realtime.connected && realtime.ready")
    < header.index("if app.syncing"),
    "a ready realtime transport must display connected before background refresh states",
)

print("realtime-chat-state: passed")
