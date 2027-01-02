import SwiftUI
import UIKit
import UserNotifications

enum HomeShortcutAction: String, CaseIterable {
    case unread
    case scan
    case moment
    case contacts

    var type: String {
        "com.chris.chatnative.shortcut." + rawValue
    }

    init?(type: String) {
        guard let raw = type.split(separator: ".").last else { return nil }
        self.init(rawValue: String(raw))
    }

    var title: String {
        switch self {
        case .unread:
            return homeShortcutCopy("未读消息", "Unread", "Непрочитанные")
        case .scan:
            return homeShortcutCopy("扫一扫", "Scan", "Скан")
        case .moment:
            return homeShortcutCopy("发动态", "Post", "Опубликовать")
        case .contacts:
            return homeShortcutCopy("通讯录", "Contacts", "Контакты")
        }
    }

    var subtitle: String {
        switch self {
        case .unread:
            return homeShortcutCopy(
                "查看所有未读会话",
                "Review unread chats",
                "Все непрочитанные чаты"
            )
        case .scan:
            return homeShortcutCopy(
                "扫码加好友或进群",
                "Scan a friend or group code",
                "Скан друга или группы"
            )
        case .moment:
            return homeShortcutCopy(
                "记录这一刻",
                "Share this moment",
                "Поделиться моментом"
            )
        case .contacts:
            return homeShortcutCopy(
                "查看联系人和群聊",
                "View people and groups",
                "Контакты и группы"
            )
        }
    }

    var icon: UIApplicationShortcutIcon {
        switch self {
        case .unread: return UIApplicationShortcutIcon(type: .message)
        case .scan: return UIApplicationShortcutIcon(type: .search)
        case .moment: return UIApplicationShortcutIcon(type: .compose)
        case .contacts: return UIApplicationShortcutIcon(type: .contact)
        }
    }

    private func homeShortcutCopy(
        _ zh: String,
        _ en: String,
        _ ru: String
    ) -> String {
        if Lang.code == "ru" { return ru }
        if Lang.code == "en" { return en }
        if Lang.isJapanese { return Tr(zh) }
        return zh
    }
}

final class HomeShortcutCenter {
    static let shared = HomeShortcutCenter()

    private var pendingAction: HomeShortcutAction?
    private var momentComposerPending = false

    private init() {}

    func handle(type: String) {
        guard let action = HomeShortcutAction(type: type) else { return }
        let apply = { [weak self] in
            guard let self else { return }
            self.pendingAction = action
            NotificationCenter.default.post(
                name: .chrisHomeShortcut,
                object: nil,
                userInfo: ["action": action.rawValue]
            )
        }
        if Thread.isMainThread {
            apply()
        } else {
            DispatchQueue.main.async(execute: apply)
        }
    }

    func claim(_ action: HomeShortcutAction) -> Bool {
        guard pendingAction == action else { return false }
        pendingAction = nil
        return true
    }

    func consumePending() -> HomeShortcutAction? {
        let action = pendingAction
        pendingAction = nil
        return action
    }

    func requestMomentComposer() {
        momentComposerPending = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            NotificationCenter.default.post(
                name: .chrisOpenMomentComposer,
                object: nil
            )
        }
    }

    func consumeMomentComposer() -> Bool {
        let pending = momentComposerPending
        momentComposerPending = false
        return pending
    }

    static func refreshShortcuts() {
        if !Thread.isMainThread {
            DispatchQueue.main.async { Self.refreshShortcuts() }
            return
        }
        UIApplication.shared.shortcutItems = HomeShortcutAction.allCases.map {
            UIApplicationShortcutItem(
                type: $0.type,
                localizedTitle: $0.title,
                localizedSubtitle: $0.subtitle,
                icon: $0.icon,
                userInfo: nil
            )
        }
    }
}

/// Keeps notification taps alive until the root navigation shell is mounted.
/// NotificationCenter delivery is synchronous, so a cold-launch response can
/// otherwise arrive before MainTabView begins observing it and be dropped.
final class NotificationRouteQueue {
    static let shared = NotificationRouteQueue()

    private let lock = NSLock()
    private var pendingChatId: String?
    private var queuedAt = Date.distantPast

    private init() {}

    func enqueueChat(_ chatId: String) {
        let clean = chatId.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !clean.isEmpty else { return }
        lock.lock()
        pendingChatId = clean
        queuedAt = Date()
        lock.unlock()
    }

    func takeChat() -> String? {
        lock.lock()
        defer { lock.unlock() }
        guard let pendingChatId else { return nil }
        if Date().timeIntervalSince(queuedAt) > 300 {
            self.pendingChatId = nil
            return nil
        }
        self.pendingChatId = nil
        return pendingChatId
    }

    func clear() {
        lock.lock()
        pendingChatId = nil
        queuedAt = .distantPast
        lock.unlock()
    }
}

final class PushCenter: NSObject, ObservableObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    static let shared = PushCenter()

    private static var supportedOrientations: UIInterfaceOrientationMask = .portrait
    private static var landscapeRequesters: Set<String> = []

    @Published private(set) var token = ""

    @Published private(set) var authorized = false
    @Published private(set) var bannerAllowed = true
    @Published private(set) var provisional = false

    @Published private(set) var lastError = "登记时间"
    @Published private(set) var registeredAt = ""

    override init() { super.init() }

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        HomeShortcutCenter.refreshShortcuts()
        if let shortcut = launchOptions?[.shortcutItem] as? UIApplicationShortcutItem {
            HomeShortcutCenter.shared.handle(type: shortcut.type)
        }
        return true
    }

    func application(
        _ application: UIApplication,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        HomeShortcutCenter.shared.handle(type: shortcutItem.type)
        completionHandler(true)
    }

    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        Self.supportedOrientations
    }

    @MainActor
    private static func foregroundWindowScene() -> UIWindowScene? {
        UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })
            ?? UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first
    }

    @MainActor
    private static func updateLandscapeRequest(_ id: String, enabled: Bool) {
        let before = landscapeRequesters
        if enabled {
            landscapeRequesters.insert(id)
        } else {
            landscapeRequesters.remove(id)
        }
        guard before != landscapeRequesters else { return }
        let allowed = !landscapeRequesters.isEmpty
        supportedOrientations = allowed
            ? [.portrait, .landscapeLeft, .landscapeRight]
            : .portrait
        guard let scene = foregroundWindowScene() else { return }
        scene.requestGeometryUpdate(
            .iOS(interfaceOrientations: allowed
                 ? [.portrait, .landscapeLeft, .landscapeRight]
                 : .portrait)
        )
    }

    @MainActor
    static func setFloatingChatLandscape(_ enabled: Bool) {
        updateLandscapeRequest("floatingChat", enabled: enabled)
    }

    @MainActor
    static func setRootLandscape(_ enabled: Bool) {
        updateLandscapeRequest("root", enabled: enabled)
    }

    @MainActor
    static func setChatDetailLandscape(_ requesterID: String, enabled: Bool) {
        updateLandscapeRequest("chatDetail:" + requesterID, enabled: enabled)
    }

    @MainActor
    static func setMomentsLandscape(_ requesterID: String, enabled: Bool) {
        updateLandscapeRequest("moments:" + requesterID, enabled: enabled)
    }

    @MainActor
    static func setVideoLandscape(_ enabled: Bool) {
        updateLandscapeRequest("video", enabled: enabled)
    }

    @MainActor
    static func setGameLandscape(_ requesterID: String, enabled: Bool) {
        updateLandscapeRequest("game:" + requesterID, enabled: enabled)
    }

    @MainActor
    static func setMusicLandscape(_ enabled: Bool) {
        updateLandscapeRequest("music", enabled: enabled)
    }

    @MainActor
    static func forceMusicPortrait() {
        landscapeRequesters.remove("music")
        let allowed = !landscapeRequesters.isEmpty
        supportedOrientations = allowed
            ? [.portrait, .landscapeLeft, .landscapeRight]
            : .portrait
        guard let scene = foregroundWindowScene() else { return }

        scene.requestGeometryUpdate(.iOS(interfaceOrientations: .portrait))
    }

    @MainActor
    static func forceMusicLandscape() {
        landscapeRequesters.insert("music")
        supportedOrientations = [.portrait, .landscapeLeft, .landscapeRight]
        guard let scene = foregroundWindowScene() else { return }

        scene.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight))
    }

    func application(_ application: UIApplication,
                     open url: URL,
                     options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        guard url.isFileURL else { return false }
        ExternalFileInbox.shared.accept([url])
        return true
    }

    func start() {
        UNUserNotificationCenter.current().getNotificationSettings { s in
            let ok = (s.authorizationStatus == .authorized || s.authorizationStatus == .provisional
                      || s.authorizationStatus == .ephemeral)
            DispatchQueue.main.async { self.authorized = ok }

            self.report(s)
            if s.authorizationStatus == .notDetermined {
                UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                    DispatchQueue.main.async { self.authorized = granted }
                    if granted { DispatchQueue.main.async { UIApplication.shared.registerForRemoteNotifications() } }
                    UNUserNotificationCenter.current().getNotificationSettings { s2 in self.report(s2) }
                }
            } else if ok {
                DispatchQueue.main.async { UIApplication.shared.registerForRemoteNotifications() }
            }
        }
    }

    private func report(_ s: UNNotificationSettings) {
        var status = "unknown"
        switch s.authorizationStatus {
        case .authorized: status = "authorized"
        case .denied: status = "denied"
        case .provisional: status = "provisional"
        case .ephemeral: status = "ephemeral"
        case .notDetermined: status = "not-determined"
        @unknown default: status = "unknown"
        }
        let badgeOn = (s.badgeSetting != .disabled)
        let alertOn = (s.alertSetting != .disabled)
        let soundOn = (s.soundSetting != .disabled)
        let isProvisional = s.authorizationStatus == .provisional
        let canBanner = alertOn
            && s.alertStyle != .none
            && !isProvisional
        DispatchQueue.main.async {
            self.bannerAllowed = canBanner
            self.provisional = isProvisional
        }
        Task {
            await API.shared.reportPushSettings(status: status, badge: badgeOn,
                                                alert: alertOn, sound: soundOn,
                                                token: token, sandbox: PushCenter.isSandbox)
        }
    }

    func uploadIfPossible() {
        guard !token.isEmpty else { return }
        Task {
            await API.shared.registerPushToken(token, sandbox: PushCenter.isSandbox)
            await MainActor.run {
                let f = DateFormatter()
                f.dateFormat = "MM-dd HH:mm"
                self.registeredAt = f.string(from: Date())
            }
        }
    }

    static var isSandbox: Bool {
        #if DEBUG
        return true
        #else
        let configured = String(
            describing: Bundle.main.object(
                forInfoDictionaryKey: "XingyanPushEnvironment"
            ) ?? ""
        ).lowercased()
        return configured == "sandbox"
        #endif
    }

    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let hex = deviceToken.map { String(format: "%02x", $0) }.joined()
        DispatchQueue.main.async {
            self.token = hex
            self.lastError = ""
        }
        uploadIfPossible()
    }

    func application(_ application: UIApplication,
                     didFailToRegisterForRemoteNotificationsWithError error: Error) {
        DispatchQueue.main.async { self.lastError = error.localizedDescription }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let info = notification.request.content.userInfo
        guard (info["kind"] as? String) == "call",
              let callId = info["callId"] as? String, !callId.isEmpty else {
            completionHandler([.banner, .sound, .list])
            return
        }

        Task { @MainActor in
            let c = CallCenter.shared
            let alreadyRinging = (c.phase == .incoming && c.callId == callId)
            completionHandler(alreadyRinging ? [] : [.banner, .sound, .list])
        }
    }

    func showPairRequest(code: String, device: String) {
        guard !code.isEmpty else { return }
        let c = UNMutableNotificationContent()
        c.title = "登录确认"
        c.body = (device.isEmpty ? "有设备" : "「" + device + "」")
            + "请求登录你的星言账号，点这里确认"
        c.sound = .default
        c.userInfo = ["kind": "pair", "code": code]
        let req = UNNotificationRequest(identifier: "pair-" + code, content: c, trigger: nil)
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo

        if response.actionIdentifier == "call.answer" {
            let callId = (info["callId"] as? String) ?? ""
            Task { @MainActor in
                for _ in 0..<25 {
                    if UIApplication.shared.applicationState == .active { break }
                    try? await Task.sleep(nanoseconds: 200_000_000)
                }
                CallCenter.shared.resumeFromPush(callId: callId, answer: true)
            }
            completionHandler()
            return
        }
        if response.actionIdentifier == "call.reject" {
            let callId = (info["callId"] as? String) ?? ""
            Task { @MainActor in
                CallCenter.shared.rejectFromPush(callId: callId)
            }
            completionHandler()
            return
        }

        if (info["kind"] as? String) == "call" {
            let callId = (info["callId"] as? String) ?? ""
            Task { @MainActor in
                for _ in 0..<25 {
                    if UIApplication.shared.applicationState == .active { break }
                    try? await Task.sleep(nanoseconds: 200_000_000)
                }
                try? await Task.sleep(nanoseconds: 800_000_000)
                if callId.isEmpty {
                    CallCenter.shared.restore()
                } else {
                    CallCenter.shared.resumeFromPush(callId: callId, answer: false)
                }
            }
        }

        if (info["kind"] as? String) == "pair",
           let code = info["code"] as? String, !code.isEmpty {
            NotificationCenter.default.post(name: .chrisOpenPair, object: nil, userInfo: ["code": code])
        }
        if let chatId = info["chatId"] as? String, !chatId.isEmpty {
            NotificationRouteQueue.shared.enqueueChat(chatId)
            NotificationCenter.default.post(name: .chrisOpenChat, object: nil, userInfo: ["chatId": chatId])
        }
        completionHandler()
    }
}

extension Notification.Name {

    static let chrisOpenChat = Notification.Name("chris.openChat")

    static let chrisOpenPair = Notification.Name("chris.openPair")

    static let chrisHomeShortcut = Notification.Name("chris.homeShortcut")

    static let chrisOpenMomentRoute = Notification.Name("chris.openMomentRoute")

    static let chrisOpenMomentComposer = Notification.Name(
        "chris.openMomentComposer"
    )
}
