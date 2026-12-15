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
    and "func dismissInAppGroupNotification()" in APP
    and "func openInAppGroupNotification(_ note: InAppGroupNotification)" in APP
    and "presentChatAfterCardDismissal(chat)" in APP
    and "openChatViaList(chat)" in APP
    and "self.openChatViaList(chat)" in APP
    and "app.dismissInAppGroupNotification()" in APP,
    "AppState must own the notification lifecycle and route taps through the "
    "existing chat presentation paths",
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
    and "NativeMediaGlassSurface(" in NOTE
    and "cornerRadius: 24" in NOTE
    and "interactive: true" in NOTE
    and "frame(maxWidth: 420)" in NOTE
    and ".padding(.top, max(8, topInset + 8))" in NOTE
    and ".padding(.horizontal, 10)" in NOTE
    and "minHeight: 76" in NOTE
    and "private struct InAppLocalGroupAvatar: View" in NOTE
    and "private struct InAppLocalAvatarArt: View" in NOTE
    and "senderId: String" in NOTE
    and "senderAvatar: String" in NOTE
    and "ImageStore.shared.diskRead(stable)" in NOTE
    and "LocalStore.read(stable)" in NOTE
    and "RemoteImage(path:" not in NOTE
    and "Text(note.groupName.isEmpty ? Tr(\"群聊\") : note.groupName)" in NOTE
    and "String(format: Tr(\"%d 条新消息\"), note.count)" in NOTE
    and "lineLimit(2)" in NOTE,
    "the foreground banner must be an Apple-style centered glass notification "
    "with a 420pt cap, safe-area top offset, real group avatar and coalesced count",
)

require(
    "DragGesture(minimumDistance: 8, coordinateSpace: .local)" in NOTE
    and "value.translation.height < -24" in NOTE
    and "value.predictedEndTranslation.height < -58" in NOTE
    and "SystemHaptics.light()" in NOTE
    and "app.dismissInAppGroupNotification()" in NOTE
    and "app.openInAppGroupNotification(note)" in NOTE
    and ".offset(y: -86)" in NOTE
    and ".spring(response: 0.42, dampingFraction: 0.86)" in NOTE
    and ".xPressFeedback(" in NOTE,
    "the glass banner must have native press feedback, a top slide-in transition, "
    "tap-to-open and an upward swipe dismissal",
)

require(
    "InAppGroupNotificationHost(\n                        topInset: max(geo.safeAreaInsets.top, L.safeTop)"
    in APP
    and "InAppGroupNotificationHost(topInset: L.safeTop)" in CHAT
    and TAB.count("InAppGroupNotificationHost(topInset: L.safeTop)") >= 4,
    "the foreground notification host must cover the main shell, chat cover and "
    "other full-screen app surfaces without duplicating presentation logic",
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
