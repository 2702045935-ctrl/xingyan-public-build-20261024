#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
PUSH = (ROOT / "Sources" / "PushCenter.swift").read_text(encoding="utf-8")
REALTIME = (ROOT / "Sources" / "Realtime.swift").read_text(encoding="utf-8")
LOCAL = (ROOT / "Sources" / "LocalNotify.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("push multi-device verification failed: " + message)


require(
    "parts[0] === 'sync' && parts[1] === 'state'" in SERVER
    and "parts[0] === 'sync' && parts[1] === 'ack'" in SERVER
    and "messageReliability.deviceCursor(user.id, deviceId, chat.id)" in SERVER
    and "messageReliability.ackDevice(user.id, deviceId, chatId, requested)" in SERVER,
    "server must expose authoritative device sync state and idempotent acknowledgements",
)
require(
    "const readSeq = Math.min(lastSeq" in SERVER
    and "deliveredSeq: 0" not in SERVER.split("parts[0] === 'sync'")[1][:5000],
    "account-wide reads must be shared while delivery cursors stay device scoped",
)
require(
    "recordEvent('chat.removed'" in SERVER
    and "recordEvent('friend.removed'" in SERVER
    and "case \"chat.removed\":" in APP
    and "case \"friend.removed\":" in APP
    and "var ownerId: String?" in (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
    and "var targetId: String?" in (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8"),
    "chat and friend tombstones must survive offline multi-device recovery",
)
require(
    "headers['apns-collapse-id'] = String(collapseId).slice(0, 64)" in SERVER
    and "'thread-id': opts.chatId || opts.kind || 'chris'" in SERVER
    and "opts.collapse || ''" in SERVER,
    "APNs collapse and thread identifiers must be sent as protocol headers/aps fields",
)
require(
    "collapse: String(message.id || chat.id).slice(0, 64)" in SERVER
    and 'else if !msgId.isEmpty { id = "msg-" + msgId }' in LOCAL
    and 'else { id = "msg-" + UUID().uuidString }' in LOCAL
    and 'if !chatId.isEmpty { c.threadIdentifier = chatId }' in LOCAL,
    "each message needs a unique banner identity while staying grouped by chat",
)
require(
    "private static let notifyLock = NSLock()" in LOCAL
    and "private static var lastNotifiedAt: [String: String]" in LOCAL
    and "incoming < previous" in LOCAL
    and "static func shouldNotifyMoment(" in LOCAL
    and "notificationIdentifier: String = \"\"" in LOCAL
    and "static func clearMomentNotices()" in LOCAL
    and "LocalNotify.shouldNotifyMoment(" in APP
    and "notificationIdentifier: \"moment-\" + nt.id" in APP
    and "LocalNotify.clearMomentNotices()" in APP
    and "LocalNotify.clearChat(chatId)" in APP,
    "local notification identity, recency and moment deduplication must be "
    "serialized so reconnect replays cannot emit duplicate or old banners",
)
require(
    "final class NotificationRouteQueue" in PUSH
    and "func enqueueChat(_ chatId: String)" in PUSH
    and "func takeChat() -> String?" in PUSH
    and "NotificationRouteQueue.shared.enqueueChat(chatId)" in PUSH
    and "NotificationRouteQueue.shared.enqueueChat(chatId)" in (
        ROOT / "Sources" / "MainTab.swift"
    ).read_text(encoding="utf-8")
    and "private func routePendingNotificationChat()" in (
        ROOT / "Sources" / "MainTab.swift"
    ).read_text(encoding="utf-8")
    and "routePendingNotificationChat()" in (
        ROOT / "Sources" / "MainTab.swift"
    ).read_text(encoding="utf-8"),
    "notification taps must survive cold-launch observer timing and route "
    "exactly once through the native floating chat entry",
)
require(
    "private var dotRefreshGeneration: UInt64 = 0" in APP
    and "let generation = dotRefreshGeneration" in APP
    and "generation == dotRefreshGeneration else { return }" in APP
    and APP.index(
        "authoritativeUnreadTotal = d.unreadTotal\n            syncIconBadge()"
    ) < APP.index(
        "for row in merged where serverRows[row.id] != nil",
        APP.index("func refreshDotCounts()")
    ),
    "overlapping badge polls must not regress state, and notification badges "
    "must observe the authoritative total before posting",
)
require(
    "if (deviceId) exist.deviceId = deviceId" in SERVER
    and "list.push({ token, env, platform, deviceId, updatedAt: now() })" in SERVER,
    "push registrations must bind tokens to a device identity",
)
require(
    "func syncDeviceChats(" in APP
    and "func syncMessageEvents()" in APP
    and "await self?.syncDeviceChats()" in APP
    and "await self?.syncMessageEvents()" in APP,
    "client reconnect and foreground recovery must pull both message pages and event tombstones",
)
require(
    "func registerPushToken(_ token: String, sandbox: Bool)" in (
        ROOT / "Sources" / "API.swift"
    ).read_text(encoding="utf-8")
    and "didRegisterForRemoteNotificationsWithDeviceToken" in PUSH
    and "requestAuthorization(options: [.alert, .sound, .badge])" in PUSH,
    "push token registration must preserve alert, sound and badge delivery",
)
require(
    "var bannerAllowed" in PUSH
    and "var provisional" in PUSH
    and "s.alertStyle != .none" in PUSH
    and "s.authorizationStatus == .provisional" in PUSH
    and "仅在通知中心" in (
        ROOT / "Sources" / "PrivacyView.swift"
    ).read_text(encoding="utf-8")
    and "静默授权" in (
        ROOT / "Sources" / "PrivacyView.swift"
    ).read_text(encoding="utf-8")
    and "系统横幅已关闭" in (
        ROOT / "Sources" / "PrivacyView.swift"
    ).read_text(encoding="utf-8"),
    "notification diagnostics must distinguish authorization from banner presentation",
)
require(
    ".onChange(of: scenePhase)" in APP
    and "if phase == .active && app.me != nil" in APP
    and "syncDeviceChats()" in APP
    and "syncMessageEvents()" in APP,
    "foreground recovery must reconcile multi-device state",
)
require(
    "node server/test/device-sync-state.test.js" in WORKFLOW
    and "python3 tools/verify-push-multidevice.py" in WORKFLOW,
    "push and multi-device regression must run in the iOS gate",
)

print("push-multidevice: passed")
