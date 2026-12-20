#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
LOCAL = (ROOT / "Sources" / "LocalNotify.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
TAB = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
NOTE = (ROOT / "Sources" / "InAppGroupNotification.swift").read_text(
    encoding="utf-8"
)
L10N = (ROOT / "Sources" / "L10n.swift").read_text(encoding="utf-8")
RU = (ROOT / "Sources" / "L10nRussian.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("in-app group notification verification failed: " + message)


require(
    "@Published var inAppGroupNotification: InAppGroupNotification?" in APP
    and "private var inAppGroupNotificationTask: Task<Void, Never>?" in APP
    and "inAppOpenAfterCoverTask" not in APP
    and "cancelInAppOpenAfterCover" not in APP
    and "private var openingInAppNotificationID = \"\"" in APP
    and "func dismissInAppGroupNotification()" in APP
    and "func openInAppGroupNotification(_ note: InAppGroupNotification)" in APP
    and "guard openingInAppNotificationID != note.messageId else { return }" in APP
    and "func openChatFromNotification(chatId: String) -> Bool" in APP
    and "openChatFromNotification(chatId: note.chatId)" in APP[
        APP.index("func openInAppGroupNotification"):
        APP.index("func minimizeFloatingChat")
    ]
    and "presentFloatingChat(chat)" in APP[
        APP.index("func openChatFromNotification"):
        APP.index("func dismissInAppGroupNotification")
    ]
    and "LocalStore.cachedChatTail" not in APP[
        APP.index("func presentFloatingChat"):
        APP.index("func openChatFromNotification")
    ]
    and "openChat = chat" not in APP[
        APP.index("func openInAppGroupNotification"):
        APP.index("func minimizeFloatingChat")
    ]
    and "app.dismissInAppGroupNotification()" in APP,
    "in-app notification taps must enter the existing floating chat state "
    "machine directly without racing a full-screen cover",
)

require(
    "let activeGroupNotification = UIApplication.shared.applicationState == .active"
    in APP
    and "&& isGroup" in APP
    and "&& c.id != notificationOpenChatId" in APP
    and "systemNotification: !activeGroupNotification" in APP
    and "if activeGroupNotification, delivered" in APP
    and "presentInAppGroupNotification(" in APP
    and "let senderAvatar = contact(for: senderId)?.avatarPath ?? \"\"" in APP
    and "count: previousCount + 1" in APP
    and "try? await Task.sleep(nanoseconds: 5_800_000_000)" in APP
    and "self.inAppGroupNotification?.messageId == messageId" in APP
    and "if phase != .active {\n                app.dismissInAppGroupNotification()"
    in APP,
    "active group messages must use the in-app glass notification while background "
    "messages remain on the system notification path",
)

require(
    "systemNotification: Bool = true) -> Bool" in LOCAL
    and "guard settings.on else { return false }" in LOCAL
    and "guard !mutedNow() else { return false }" in LOCAL
    and "guard systemNotification else { return true }" in LOCAL
    and "return true" in LOCAL,
    "LocalNotify must preserve sound, vibration, badge, mute settings and the "
    "background system notification while allowing the foreground in-app banner",
)

require(
    "struct InAppGroupNotification: Identifiable, Equatable" in NOTE
    and "struct InAppGroupNotificationHost: View" in NOTE
    and "var isEnabled: Bool = true" in NOTE
    and "NativeMediaGlassSurface(" in NOTE
    and "cornerRadius: 17" in NOTE
    and "interactive: false" in NOTE
    and "frame(maxWidth: 560)" in NOTE
    and ".padding(.top, max(6, topInset + 6))" in NOTE
    and ".padding(.horizontal, 8)" in NOTE
    and "minHeight: 60" in NOTE
    and "private struct InAppLocalGroupAvatar: View" in NOTE
    and "private struct InAppLocalAvatarArt: View" in NOTE
    and "senderId: String" in NOTE
    and "senderAvatar: String" in NOTE
    and "ImageStore.shared.diskRead(stable)" in NOTE
    and "LocalStore.read(stable)" in NOTE
    and "RemoteImage(path:" not in NOTE
    and "Text(note.groupName.isEmpty" in NOTE
    and "Text(\"\\(note.count)\")" in NOTE
    and "lineLimit(1)" in NOTE,
    "the foreground notification must be a compact WeChat-style horizontal "
    "strip with a real avatar, one-line preview and coalesced count",
)

require(
    "DragGesture(minimumDistance: 8, coordinateSpace: .local)" in NOTE
    and ".simultaneousGesture(" in NOTE
    and "value.translation.height < -24" in NOTE
    and "value.predictedEndTranslation.height < -58" in NOTE
    and "SystemHaptics.light()" in NOTE
    and "app.dismissInAppGroupNotification()" in NOTE
    and "app.openInAppGroupNotification(note)" in NOTE
    and ".offset(y: -64)" in NOTE
    and ".spring(response: 0.34, dampingFraction: 0.88)" in NOTE
    and ".xPressFeedback(" in NOTE,
    "the horizontal bar must keep native press feedback, a short top slide, "
    "non-conflicting tap-to-open and an upward swipe dismissal",
)

require(
    "InAppGroupNotificationHost(\n                        topInset: max(geo.safeAreaInsets.top, L.safeTop)"
    ",\n                        isEnabled: inAppNotificationRootEnabled\n                    )" in APP
    and "private var inAppNotificationRootEnabled: Bool" in APP
    and "InAppGroupNotificationHost(topInset: L.safeTop)" in CHAT
    and TAB.count("InAppGroupNotificationHost(topInset: L.safeTop)") >= 4,
    "only the topmost foreground host may render the notification strip; "
    "covered shells must stay inert so duplicate glass bars cannot race",
)

for phrase in [
    "群消息",
    "群聊",
    "现在",
    "%d 条新消息",
    "你收到一条群消息",
    "你收到一条群公告",
    "关闭通知",
    "展开群公告",
    "收起群公告",
    "关闭群公告",
]:
    require(
        '"' + phrase + '"' in L10N and '"' + phrase + '"' in RU,
        "foreground group notification copy must be localized: " + phrase,
    )

require(
    "python3 tools/verify-inapp-group-notification.py" in WORKFLOW,
    "the foreground group notification regression must run in the iOS gate",
)

print("inapp-group-notification: passed")
