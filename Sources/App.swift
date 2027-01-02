import SwiftUI
import XingyanMusicFeature
import XingyanVideoFeature
import LocalAuthentication
import UIKit
import CoreImage

@MainActor
final class AppState: ObservableObject {
    private enum ChatHydrationPhase: Equatable {
        case idle
        case hydrating
        case settled
    }

    private struct HiddenChatTombstone: Codable {
        var id: String
        var hiddenAt: Date
        var lastMessageID: String
        var lastMessageAt: Date?
        var lastMessageSeq: Int?
        var clearThrough: Int?
        var unread: Int
        var terminal: Bool?
        var operation: String?
        var visible: Bool?
    }

    private struct PendingAnnouncementMutation {
        var value: String
        var announcementId: String?
        var startedAt: Date
    }

    @Published var booting = true

    @Published var pairApproveCode = ""

    @Published var nearbyDropInvite: NearbyDropInvite?

    @Published var offline = false

    /// 实时事件先上屏的会话摘要；旧列表响应不能用空值把它冲掉。
    private var optimisticChats: [String: Chat] = [:]
    private var optimisticAt: [String: Date] = [:]
    /// 公告发布/删除已在本机提交、但列表或实时快照可能还没追上时，
    /// 用同一份待确认状态压住旧值，避免编辑完成的公告被旧分片快照盖回空。
    private var pendingAnnouncementMutations: [String: PendingAnnouncementMutation] = [:]
    /// 删除/不显示后的本地可见性快照。旧列表、旧实时事件和重连快照都不能
    /// 把会话放回来；只有服务端确认了更新的一条消息，才按微信行为重新出现。
    private var locallyHiddenChats: Set<String> = []
    private var terminatedGroupIds: Set<String> = []
    private var locallyHiddenAt: [String: Date] = [:]
    private var locallyHiddenLastMessage: [String: String] = [:]
    private var locallyHiddenLastMessageAt: [String: Date] = [:]
    private var locallyHiddenLastMessageSeq: [String: Int] = [:]
    private var locallyHiddenClearThrough: [String: Int] = [:]
    private var locallyHiddenUnread: [String: Int] = [:]
    private var hiddenTombstoneOwner = ""
    private var hiddenChatOperations: [String: String] = [:]
    private var pendingChatVisibilitySync = false
    /// 刚读过的会话会短暂挡住分片旧快照，避免服务端尚未追上阅读游标时红点闪回。
    private var locallyReadAt: [String: Date] = [:]
    private var suspiciousChatDropCount = 0
    private var chatSnapshotGeneration = 0
    private var dotRefreshGeneration: UInt64 = 0
    private var relationshipEdges: [String: RelationshipEdge] = [:]
    private var relationshipStateOwner = ""
    private var relationshipSyncTask: Task<Void, Never>?
    private var chatHydrationPhase: ChatHydrationPhase = .idle
    private var chatHydrationOwner = ""
    private var chatHydrationEpoch = -1
    private var chatHydrationDeadlineTask: Task<Void, Never>?
    private let pinnedConversationState = PinnedConversationState()
    private let groupNameState = GroupNameSyncState()
    private var chatListOrderMessageKey: [String: String] = [:]
    private var chatListOrderActivity: [String: Date] = [:]

    init() {
        Realtime.shared.setChatEventHandler { [weak self] event in
            self?.handle(event)
        }
        let cached = Self.cachedUser()
        if let cached, !cached.id.isEmpty {
            restoreHiddenChatTombstones(userId: cached.id)
            restoreRelationshipEdges(userId: cached.id)
            chats = LocalStore.cachedChatList(userId: cached.id).filter {
                !locallyHiddenChats.contains($0.id)
            }
            contacts = Self.cachedContacts(userId: cached.id).filter {
                relationshipEdges[$0.id]?.friendState != "deleted"
            }.map { user in
                var out = user
                out.block = relationshipEdges[user.id]?.blockState == "blocked"
                return out
            }
            prefetchContactAvatars(contacts)
        }
        if ContactStressFixture.isActive {
            contacts = ContactStressFixture.contacts
        }
        installMessageStressFixture(myId: cached?.id ?? "")
        applyCachedUIConfig()
    }

    private func installMessageStressFixture(myId: String) {
        guard MessageStressFixture.isActive,
              !myId.isEmpty,
              let first = MessageStressFixture.firstChat else { return }
        let eager = StressTestConfiguration.eagerMessageMaterialization
        let page = MessageStressFixture.page(
            chatId: first.id,
            limit: eager ? MessageStressFixture.count : 200,
            before: nil,
            since: nil,
            all: eager,
            myId: myId
        )
        if !page.messages.isEmpty {
            prefetched[first.id] = page.messages
        }
    }

    func checkReachability() async {
        await API.shared.ping()
        if offline != API.shared.offline { offline = API.shared.offline }
    }

    @Published var sliderLogin = true
    @Published var me: User? {
        didSet {
            rememberLastUser()
            contactVisualRevision &+= 1
            if let cover = me?.momentCover, !cover.isEmpty {
                ImageStore.shared.prefetchImage(cover, maxSide: 720)
            }

            if me != nil { startDotWatch() } else { dotTask?.cancel() }
        }
    }
    private var localProfileOverrides: [String: (value: String, at: Date)] = [:]
    private var pendingAvatar: (userId: String, path: String)? = {
        let defaults = UserDefaults.standard
        let userId = defaults.string(forKey: "chris.pendingAvatar.userId") ?? ""
        let path = defaults.string(forKey: "chris.pendingAvatar.path") ?? ""
        guard !userId.isEmpty, !path.isEmpty else { return nil }
        return (userId, path)
    }()
    private var confirmedAvatar: (
        userId: String,
        path: String,
        until: Date
    )?
    private var pendingAvatarSyncTask: Task<Void, Never>?
    private var pendingAvatarSyncRevision = 0
    private var pendingOnboardingUserID: String =
        UserDefaults.standard.string(forKey: "chris.pendingOnboarding.userId") ?? ""
    private var pendingOnboardingSyncTask: Task<Void, Never>?
    private var pendingOnboardingSyncRevision = 0

    @Published var lastAvatar: String = UserDefaults.standard.string(forKey: "chris.lastAvatar") ?? ""
    @Published var lastName: String = UserDefaults.standard.string(forKey: "chris.lastName") ?? ""

    @Published var needConfirmLogin = false

    @Published var showSavedLogin = false

    @Published var accounts: [SavedAccount] = AccountStore.load()

    @Published var friendRequests = 0
    @Published var localOutgoingFriendRequests: [User] = []

    @Published var badges: [String: String] = [:]

    @Published var forcedUpdate: AppUpdateInfo? = nil

    @Published var optionalUpdate: AppUpdateInfo? = nil

    @Published var noticeAlert: NoticeInfo? = nil

    static var buildNumber: Int {
        let s = AppInfo.build
        guard let r = s.range(of: "B") else { return 0 }
        let digits = s[r.upperBound...].prefix { $0.isNumber }
        return Int(digits) ?? 0
    }

    static func buildNumberOf(_ v: String?) -> Int {
        let s = String(v ?? "")
        guard let r = s.range(of: "B") else { return 0 }
        let digits = s[r.upperBound...].prefix { $0.isNumber }
        return Int(digits) ?? 0
    }

    private static func parseTime(_ s: String?) -> Date? {
        let t = String(s ?? "").trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        for fmt in ["yyyy-MM-dd HH:mm", "yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd"] {
            f.dateFormat = fmt
            if let d = f.date(from: t) { return d }
        }
        return nil
    }

    private static func inWindow(start: String?, end: String?) -> Bool {
        let now = Date()
        if let s = parseTime(start), now < s { return false }
        if let e = parseTime(end), now > e { return false }
        return true
    }

    private static func versionInRange(_ n: NoticeInfo) -> Bool {
        let mine = buildNumber
        let lo = buildNumberOf(n.minVersion)
        let hi = buildNumberOf(n.maxVersion)
        if lo > 0 && mine < lo { return false }
        if hi > 0 && mine > hi { return false }
        return true
    }

    private static func noticeKey(_ n: NoticeInfo) -> String {
        let s = (n.title ?? "") + "|" + (n.content ?? "")
        return String(s.prefix(40)) + "-" + String(s.count)
    }
    private static func dayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    func checkVersionAndNotice() async {
        let (info, notice) = await API.shared.versionInfo()
        if let info = info {
            let want = Self.buildNumberOf(info.version)
            if want > Self.buildNumber {
                if info.force == true {
                    forcedUpdate = info
                } else {
                    let key = "chris.update.seen." + String(want)
                    if !UserDefaults.standard.bool(forKey: key) { optionalUpdate = info }
                }
            }
        }
        if let n = notice, !(n.content ?? "").isEmpty,
           Self.inWindow(start: n.startAt, end: n.endAt), Self.versionInRange(n) {
            let kind = n.kind ?? "popup"
            let key = "chris.notice.seen." + Self.noticeKey(n)
            switch kind {
            case "once":
                if !UserDefaults.standard.bool(forKey: key) { noticeAlert = n }
            case "daily":
                if UserDefaults.standard.string(forKey: key) != Self.dayKey() { noticeAlert = n }
            default:
                noticeAlert = n
            }
        }
    }

    func dismissNotice() {
        if let n = noticeAlert {
            let kind = n.kind ?? "popup"
            let key = "chris.notice.seen." + Self.noticeKey(n)

            if kind == "once" { UserDefaults.standard.set(true, forKey: key) }
            if kind == "daily" { UserDefaults.standard.set(Self.dayKey(), forKey: key) }
        }
        noticeAlert = nil
    }

    func dismissOptionalUpdate() {
        if let u = optionalUpdate {
            let want = Self.buildNumberOf(u.version)
            if want > 0 { UserDefaults.standard.set(true, forKey: "chris.update.seen." + String(want)) }
        }
        optionalUpdate = nil
    }

    func openUpdate(_ u: AppUpdateInfo) {
        let fallback = (u.downloadPage?.isEmpty == false ? u.downloadPage! : (u.url ?? ""))
        Task {

            let signed = await API.shared.appDownloadTicket()
            let s = signed ?? fallback

            if let url = URL(string: s) {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
            dismissOptionalUpdate()
        }
    }

    func showDot(_ key: String, auto: Bool) -> Bool {
        switch badges[key] ?? "auto" {
        case "on": return true
        case "off": return false
        default: return auto
        }
    }

    func loadBadges() async {
        badges = await API.shared.badgeConfig()
    }
    private static let deletedGroupAnnouncementsKey =
        "chris.groupAnnouncement.deleted"
    @Published var chats: [Chat] = []
    @Published private var deletedGroupAnnouncements: Set<String> = Set(
        UserDefaults.standard.stringArray(
            forKey: AppState.deletedGroupAnnouncementsKey
        ) ?? []
    )
    @Published private var authoritativeUnreadTotal: Int?

    @Published var contacts: [User] = [] {
        didSet {
            if contacts.isEmpty {
                UserProfileDirectory.shared.removeAll()
            } else {
                UserProfileDirectory.shared.merge(contacts)
            }
            rebuildContactIndex()
            contactVisualRevision &+= 1
        }
    }
    @Published private(set) var contactVisualRevision = 0
    private var contactIndex: [String: User] = [:]
    private func rebuildContactIndex() {
        var m = [String: User](minimumCapacity: contacts.count)
        for u in contacts { m[u.id] = u }
        contactIndex = m
    }
    @Published var moments: [Moment] = []

    @Published var momentsUnread = 0

    @Published var momentNoticeUnread = 0
    @Published private(set) var momentNotices: [MomentNotice] = []
    private var momentNoticeRevision: UInt64 = 0
    private var momentNoticeSnapshotProtectedUntil = Date.distantPast
    private var momentNoticeLocallySeenIds: Set<String> = []
    private static let momentNoticeSnapshotLimit = 120
    private static let momentNoticeLocallySeenLimit = 600

    @Published var quickChips: [QuickChip] = QuickChip.defaults

    @Published var plusButton = PlusButtonCfg()

    @Published var langVersion = 0

    @Published var defaultChatBackground = ""

    @Published var toast: AppToastNotice?

    @Published var inAppGroupNotification: InAppGroupNotification?
    private var inAppGroupNotificationTask: Task<Void, Never>?
    private var openingInAppNotificationID = ""

    @Published var payScan: PayScanInfo?

    @Published var payScanText: String = ""

    @Published var scanCardUser: User?
    @Published var scanWebURL: String?
    @Published var scanTextResult: String?

    @Published var openChat: Chat? {
        didSet {
            if let chat = openChat {
                prepareChatForImmediatePresentation(chat)
            }
        }
    }
    private var pendingChatAfterCoverDismissal: Chat?

    /// The last visible conversation is only "read" while the app is actually
    /// active. Keeping its id while backgrounded silently swallowed pushes for
    /// the conversation the user was in immediately before leaving the app.
    private var notificationOpenChatId: String? {
        guard UIApplication.shared.applicationState == .active else { return nil }
        if let floatingChat, floatingChatExpanded {
            return floatingChat.id
        }
        return openChat?.id
    }

    @Published var pendingPushChatId: String?

    @Published var floatingChat: Chat? {
        didSet { syncFloatingChatOrientation() }
    }
    @Published var floatingChatExpanded = true {
        didSet { syncFloatingChatOrientation() }
    }

    private func syncFloatingChatOrientation() {
        PushCenter.setFloatingChatLandscape(
            floatingChat != nil && floatingChatExpanded
        )
    }

    @Published var wantChatsTab = false

    func openChatViaList(_ c: Chat) {
        prepareChatForImmediatePresentation(c)
        floatingChat = nil
        wantChatsTab = true
        pendingPushChatId = c.id
    }

    func presentFloatingChat(_ chat: Chat) {
        if openChat?.id == chat.id {
            closeFloatingChat()
            return
        }
        // Notification taps must stay allocation/IO-light on the main actor.
        // The PiP chat reads its local tail and outbox off-main in .task, so
        // presenting it never waits on SQLite or a legacy-file migration.
        ChatThemeStore.shared.activate(chat.id)
        pendingPushChatId = nil
        floatingChatExpanded = true
        floatingChat = chat
    }

    /// One routing entry for in-app banners and APNs taps. Notifications
    /// always enter the floating state machine directly and never present or
    /// dismiss the full-screen chat cover from an overlay callback.
    @discardableResult
    func openChatFromNotification(chatId: String) -> Bool {
        pendingPushChatId = nil
        guard let chat = chats.first(where: { $0.id == chatId }) else {
            return false
        }
        if openChat?.id == chat.id {
            closeFloatingChat()
            return true
        }
        if floatingChat?.id == chat.id {
            floatingChatExpanded = true
            return true
        }
        presentFloatingChat(chat)
        return true
    }

    func dismissInAppGroupNotification() {
        inAppGroupNotificationTask?.cancel()
        inAppGroupNotificationTask = nil
        guard inAppGroupNotification != nil else { return }
        inAppGroupNotification = nil
    }

    func openInAppGroupNotification(_ note: InAppGroupNotification) {
        guard openingInAppNotificationID != note.messageId else { return }
        openingInAppNotificationID = note.messageId
        dismissInAppGroupNotification()
        _ = openChatFromNotification(chatId: note.chatId)
        Task { @MainActor [weak self] in
            await Task.yield()
            self?.openingInAppNotificationID = ""
        }
    }

    func minimizeFloatingChat() {
        floatingChatExpanded = false
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }

    func closeFloatingChat() {
        guard floatingChat != nil || !floatingChatExpanded else { return }
        floatingChatExpanded = true
        floatingChat = nil
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }

    /// Warm navigations already have their first message page in memory.
    /// Cold chats prewarm the same bounded snapshot on a utility task so a
    /// SQLite read or legacy-file migration can never stall the navigation.
    func prepareChatForImmediatePresentation(_ chat: Chat) {
        ChatThemeStore.shared.activate(chat.id)
        // Warm chats already carry their first page in memory. For a cold
        // chat, hydrate off-main instead of blocking the navigation frame on
        // SQLite or a legacy JSON migration; ChatDetailView's task consumes
        // the same bounded tail as soon as it is ready.
        guard (prefetched[chat.id] ?? []).isEmpty else { return }
        guard chatPrewarmInFlight.insert(chat.id).inserted else { return }
        let chatId = chat.id
        let epoch = accountEpoch
        Task.detached(priority: .userInitiated) { [weak self] in
            let cached = LocalStore.cachedChatTail(chatId, limit: 200)
            await MainActor.run {
                guard let self else { return }
                self.chatPrewarmInFlight.remove(chatId)
                guard self.accountEpoch == epoch else { return }
                self.rememberChatPageMessages(chatId, cached)
            }
        }
    }

    func presentChatAfterCardDismissal(_ chat: Chat) {
        prepareChatForImmediatePresentation(chat)
        if openChat?.id == chat.id {
            return
        }
        if openChat == nil {
            openChat = chat
        } else {
            pendingChatAfterCoverDismissal = chat
            openChat = nil
        }
    }

    func openChatCoverDidDismiss() {
        guard let chat = pendingChatAfterCoverDismissal else { return }
        pendingChatAfterCoverDismissal = nil
        Task { @MainActor in
            await Task.yield()
            openChat = chat
        }
    }

    /// Keep the in-memory first-frame page and the durable chat page in sync.
    /// A sent message can be acknowledged before the delayed disk write, so a
    /// quick exit/re-entry must merge both sources instead of trusting the old
    /// in-memory page.
    func rememberChatPageMessages(_ chatId: String, _ incoming: [Message]) {
        guard !incoming.isEmpty else { return }
        var byId: [String: Message] = [:]
        for message in prefetched[chatId] ?? [] {
            byId[message.id] = message
        }
        for message in incoming {
            byId[message.id] = message
        }
        let ordered = byId.values.sorted {
            let left = ($0.createdAt ?? "", $0.seq ?? 0, $0.id)
            let right = ($1.createdAt ?? "", $1.seq ?? 0, $1.id)
            return left < right
        }
        prefetched[chatId] = Array(ordered.suffix(240))
    }

    func returnToChatsList() {
        pendingPushChatId = nil
        openChat = nil
        resetTabBarOcclusion()
        wantChatsTab = true
    }

    @Published var openMiniApp: MiniApp?
    /// 从小程序返回时恢复原来的聊天；小程序始终只由一个全屏窗口承载。
    @Published var resumeChatAfterMiniApp: Chat?
    private var miniAppReturnTask: Task<Void, Never>?

    func launchMiniApp(_ mini: MiniApp, returningTo chat: Chat? = nil) {
        miniAppReturnTask?.cancel()
        miniAppReturnTask = nil
        resumeChatAfterMiniApp = chat
        if openChat != nil {
            openChat = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) { [weak self] in
                self?.openMiniApp = mini
            }
        } else {
            openMiniApp = mini
        }
    }

    func miniAppDidClose() {
        openMiniApp = nil
        miniAppReturnTask?.cancel()
        guard let chat = resumeChatAfterMiniApp else { return }
        resumeChatAfterMiniApp = nil
        miniAppReturnTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }
            self?.openChat = chat
            self?.miniAppReturnTask = nil
        }
    }
    @Published var loadingChats = false
    @Published var loadError: String?

    @Published var uiVersion = 0
    /// 登录成功时单独推进根视图身份，避免依赖回到前台后的配置刷新。
    @Published private(set) var authVersion = 0

    @Published var tabBarDepth = 0
    private var tabBarOcclusionTokens: Set<UUID> = []

    @Published var floorFull = false
    var tabBarHidden: Bool { tabBarDepth > 0 || floorFull }

    func setTabBarOccluded(_ token: UUID, _ hidden: Bool) {
        if hidden {
            tabBarOcclusionTokens.insert(token)
        } else {
            tabBarOcclusionTokens.remove(token)
        }
        let next = tabBarOcclusionTokens.count
        if tabBarDepth != next {
            tabBarDepth = next
        }
    }

    func resetTabBarOcclusion() {
        tabBarOcclusionTokens.removeAll(keepingCapacity: true)
        if tabBarDepth != 0 {
            tabBarDepth = 0
        }
    }

    @Published var appearance: String = UserDefaults.standard.string(forKey: "chris.appearance") ?? "auto"
    @Published var appearanceVeilOpacity: Double = 0
    @Published var chatTransitionVeilOpacity: Double = 0
    private var appearanceTransitionTask: Task<Void, Never>?

    var preferredInterfaceStyle: UIUserInterfaceStyle {
        switch appearance {
        case "light": return .light
        case "dark": return .dark
        default: return .unspecified
        }
    }

    func syncWindowAppearance() {
        let windowStyle = preferredInterfaceStyle
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows where window.overrideUserInterfaceStyle != windowStyle {
                window.overrideUserInterfaceStyle = windowStyle
            }
        }
    }

    func setAppearance(_ v: String) {
        guard v != appearance else {
            syncWindowAppearance()
            return
        }

        appearanceTransitionTask?.cancel()
        appearanceTransitionTask = nil
        // Theme switching is a system-level appearance update, not a screen
        // transition. Every account, sheet and native surface must resolve the
        // new semantic colors in the same update instead of lagging behind a
        // timed veil animation.
        appearance = v
        // preferredColorScheme propagates through SwiftUI on the next
        // transaction. Setting the owning window first makes dynamic UIKit
        // colors and every native list change together.
        syncWindowAppearance()
        UserDefaults.standard.set(v, forKey: "chris.appearance")
        appearanceVeilOpacity = 0
    }

    func withSoftChatTransition(_ action: @escaping () -> Void) {
        guard chatTransitionVeilOpacity < 0.001 else { return }
        withAnimation(.easeOut(duration: 0.10)) {
            chatTransitionVeilOpacity = 0.08
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
            action()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.035) {
                withAnimation(.easeInOut(duration: 0.28)) {
                    self.chatTransitionVeilOpacity = 0
                }
            }
        }
    }
    var preferredScheme: ColorScheme? {
        appearance == "light" ? .light : (appearance == "dark" ? .dark : nil)
    }
    private var lastUIConfig = ""
    private var refreshTask: Task<Void, Never>?
    private var avatarPrefetchTask: Task<Void, Never>?
    private var accountEpoch = 0

    private var uiRetryScheduled = false

    private var uiCacheKey: String {
        "chris.uiConfigJSON." + API.shared.cacheNamespace
    }
    private var uiIconCacheKey: String {
        "chris.uiIconsJSON." + API.shared.cacheNamespace
    }

    private func coalesce(_ work: @escaping () async -> Void) {
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            if Task.isCancelled { return }
            await work()
            self?.refreshTask = nil
        }
    }

    @discardableResult
    private func beginChatSnapshot() -> Int {
        chatSnapshotGeneration &+= 1
        return chatSnapshotGeneration
    }

    private func invalidateChatSnapshots() {
        chatSnapshotGeneration &+= 1
    }

    private func acceptsChatSnapshot(_ generation: Int) -> Bool {
        generation == chatSnapshotGeneration
    }

    /// 切号时先清掉账号作用域的数据和旧任务，避免旧账号响应落到新账号界面。
    private func beginAccountTransition() {
        accountEpoch += 1
        MusicPlayer.shared.resetForAccountChange()
        dotRefreshGeneration &+= 1
        NotificationRouteQueue.shared.clear()
        chatHydrationDeadlineTask?.cancel()
        chatHydrationDeadlineTask = nil
        chatHydrationPhase = .idle
        chatHydrationOwner = ""
        chatHydrationEpoch = -1
        groupNameState.reset()
        chatListOrderMessageKey.removeAll()
        chatListOrderActivity.removeAll()
        refreshTask?.cancel()
        refreshTask = nil
        syncInFlight = false
        syncing = false
        syncText = ""
        loadingChats = false
        loadError = nil
        optimisticChats.removeAll()
        optimisticAt.removeAll()
        pendingAnnouncementMutations.removeAll()
        locallyHiddenChats.removeAll()
        terminatedGroupIds.removeAll()
        locallyHiddenAt.removeAll()
        locallyHiddenLastMessage.removeAll()
        locallyHiddenLastMessageAt.removeAll()
        locallyHiddenLastMessageSeq.removeAll()
        locallyHiddenClearThrough.removeAll()
        locallyHiddenUnread.removeAll()
        hiddenChatOperations.removeAll()
        hiddenTombstoneOwner = ""
        suspiciousChatDropCount = 0
        prefetched.removeAll()
        chatPrewarmInFlight.removeAll()
        relationshipEdges.removeAll()
        relationshipStateOwner = ""
        relationshipSyncTask?.cancel()
        relationshipSyncTask = nil
        chats = []
        authoritativeUnreadTotal = nil
        contacts = []
        moments = []
        momentsUnread = 0
        momentNoticeUnread = 0
        momentNotices = []
        momentNoticeRevision &+= 1
        momentNoticeSnapshotProtectedUntil = .distantPast
        momentNoticeLocallySeenIds.removeAll()
        friendRequests = 0
        localOutgoingFriendRequests = []
        openChat = nil
        pendingPushChatId = nil
        floatingChat = nil
        floatingChatExpanded = true
        wantChatsTab = false
        dismissInAppGroupNotification()
        openingInAppNotificationID = ""
        resumeChatAfterMiniApp = nil
        miniAppReturnTask?.cancel()
        miniAppReturnTask = nil
        openMiniApp = nil
        scanCardUser = nil
        scanWebURL = nil
        scanTextResult = nil
        payScan = nil
        payScanText = ""
        resetTabBarOcclusion()
        floorFull = false
        OtherLogin.shared.reset()
        CallCenter.shared.resetForAccountChange()
        GrowthStore.shared.stop()
        Realtime.shared.stop()
        KeepAlive.shared.stop()
        syncIconBadge()
    }

    private func beginChatHydration(userId: String) {
        guard !userId.isEmpty else { return }
        chatHydrationDeadlineTask?.cancel()
        chatHydrationOwner = userId
        chatHydrationEpoch = accountEpoch
        chatHydrationPhase = .hydrating
        let epoch = accountEpoch
        chatHydrationDeadlineTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 12_000_000_000)
            guard !Task.isCancelled else { return }
            self?.settleChatHydration(epoch: epoch)
        }
    }

    private func settleChatHydration(epoch: Int) {
        guard chatHydrationPhase == .hydrating,
              chatHydrationEpoch == epoch,
              epoch == accountEpoch,
              chatHydrationOwner == (me?.id ?? "") else { return }
        chatHydrationDeadlineTask?.cancel()
        chatHydrationDeadlineTask = nil
        chatHydrationPhase = .settled
        let ordered = orderedChatsForList(chats)
        if !AppState.sameChats(chats, ordered) {
            chats = ordered
            persistCurrentChatList()
        }
    }

    private func isCurrentAccount(_ epoch: Int) -> Bool {
        epoch == accountEpoch && me != nil && !API.shared.token.isEmpty
    }

    private func relationshipCursorKey(_ userId: String) -> String {
        "relationship.cursor." + userId
    }

    @discardableResult
    private func applyRelationshipEdge(_ incoming: RelationshipEdge) -> Bool {
        guard let myId = me?.id, incoming.ownerId == myId else { return false }
        ensureRelationshipEdgesLoaded()
        var merged = relationshipEdges[incoming.peerId] ?? RelationshipEdge()
        merged.ownerId = myId
        merged.peerId = incoming.peerId
        var changed = false
        if incoming.friendVersion > merged.friendVersion {
            merged.friendState = incoming.friendState
            merged.friendVersion = incoming.friendVersion
            merged.updatedAt = incoming.updatedAt
            changed = true
        }
        if incoming.blockVersion > merged.blockVersion {
            merged.blockState = incoming.blockState
            merged.blockVersion = incoming.blockVersion
            merged.updatedAt = incoming.updatedAt
            changed = true
        }
        if changed {
            relationshipEdges[incoming.peerId] = merged
            persistRelationshipEdges()
            applyRelationshipSideEffects(
                peerId: incoming.peerId,
                edge: merged
            )
        }
        return changed
    }

    func syncRelationshipChanges() async {
        guard let userId = me?.id, !userId.isEmpty else { return }
        let key = relationshipCursorKey(userId)
        var cursor = max(0, UserDefaults.standard.integer(forKey: key))
        let epoch = accountEpoch
        var changed = false
        for _ in 0..<100 {
            guard isCurrentAccount(epoch) else { return }
            guard let page = try? await API.shared.relationshipChanges(since: cursor) else { return }
            page.changes.forEach { incoming in
                if applyRelationshipEdge(incoming) { changed = true }
            }
            cursor = max(cursor, page.cursor)
            UserDefaults.standard.set(cursor, forKey: key)
            if !page.hasMore || page.changes.isEmpty { break }
        }
        if changed {
            await loadContacts()
            await loadChats()
        }
    }

    func handle(_ ev: PushEvent) {
        guard me != nil else { return }

        if let u = ev.user, u.id == me?.id {
            me = mergeLocalProfileOverrides(u)
            coalesce { [weak self] in
                await self?.loadChats()
                await self?.loadContacts()
            }
            return
        }
        if let b = ev.balance, var me = me {
            me.balance = b
            self.me = me
        }
        if !ev.announce.isEmpty && ev.type == "announce" {
            show("系统公告：" + ev.announce)
        }
        if let n = ev.momentUnread { momentsUnread = n }
        if let n = ev.momentUnreadDelta {
            momentsUnread = max(0, momentsUnread + n)
        }
        if let n = ev.friendRequests {

            let changed = n != friendRequests
            friendRequests = n
            if changed { coalesce { [weak self] in await self?.loadContacts() } }
        }
        switch ev.type {
        case "message", "chat":
            let removal = ev.action == "removed" || ev.action == "deleted"
            if ev.type == "chat"
                && (removal || (ev.cleared && ev.hidden == false)) {
                applyRemoteConversationRemoval(
                    ev.chatId,
                    cleared: ev.cleared || ev.action == "deleted",
                    clearedSeq: ev.clearedSeq,
                    hide: ev.hidden ?? true
                )
            }

            if let message = ev.message {
                collectAdminSticker(from: message)
            }
            if let chat = ev.chat, let announce = chat.announce {
                reconcileGroupAnnouncement(
                    chatId: chat.id,
                    announce: announce
                )
            }
            let applied = applyRealtimeDelivery(
                chat: ev.chat,
                message: ev.message,
                chatId: ev.chatId
            )
            if !applied {
                coalesce { [weak self] in
                    await self?.loadChats()
                }
            }
        case "transfer":

            if ev.transferStatus == "received", ev.transferFromId == me?.id,
               let a = ev.transferAmount {
                show("对方已收款 ¥" + money(a))
            }
            coalesce { [weak self] in await self?.loadChats() }
        case "moment":
            if ev.action == "like", ev.userId == me?.id {
                return
            }
            if ev.action == "delete", !ev.momentId.isEmpty {
                moments.removeAll { $0.id == ev.momentId }
                if let userId = me?.id, !userId.isEmpty {
                    LocalStore.saveMoments(moments, userId: userId)
                }
            } else {
                momentsUnread = max(1, momentsUnread)
            }
            coalesce { [weak self] in await self?.loadMoments() }
        case "moment-notice":
            receiveMomentNotice(
                ev.momentNotice,
                snapshot: ev.momentNoticeItems,
                unread: ev.momentNoticeUnread
            )
            if let nt = ev.momentNotice,
               nt.deleted != true,
               (nt.state == "unread" || nt.state == nil),
               LocalNotify.shouldNotifyMoment(
                   noticeId: nt.id,
                   at: nt.at
               ) {
                let who = nt.name ?? "有人"
                let what: String
                switch nt.kind ?? "" {
                case "like": what = "赞了你的朋友圈"
                case "reply": what = "回复了你"
                default: what = "评论了你的朋友圈"
                }
                LocalNotify.incoming(
                    title: Tr("生活圈"),
                    body: who + what,
                    badge: unreadForIcon,
                    notificationIdentifier: "moment-" + nt.id,
                    notificationKind: "moment"
                )
            }
        case "relationship":
            if let edge = ev.relationshipEdge, applyRelationshipEdge(edge) {
                coalesce { [weak self] in
                    await self?.loadContacts()
                    await self?.loadChats()
                }
            }
        case "friend", "presence", "profile":
            if ev.type == "friend", ev.action == "accepted", let user = ev.user {
                applyFriendAccepted(user)
                if let chat = ev.chat {
                    ensureChatVisible(chat)
                }
                refreshTask?.cancel()
                refreshTask = Task { [weak self] in
                    await self?.loadContacts()
                    await self?.loadChats()
                    self?.refreshTask = nil
                }
            } else if ev.type == "friend", ev.action == "removed", !ev.userId.isEmpty {
                applyFriendRemoved(userId: ev.userId)
                coalesce { [weak self] in
                    await self?.loadContacts()
                    await self?.loadChats()
                }
            } else {
                if ev.type == "profile", let user = ev.user {
                    applyProfileUpdate(user)
                }
                coalesce { [weak self] in
                    await self?.loadContacts()
                    if ev.type == "presence" { await self?.loadChats() }
                }
            }
        case "recall":
            if !ev.chatId.isEmpty {
                applyRecallSummaryLocally(ev.chatId, messageId: ev.messageId)
            }
            coalesce { [weak self] in
                await self?.loadChats()
            }
        case "read":
            if !ev.chatId.isEmpty,
               ev.userId.isEmpty || ev.userId == me?.id {
                markChatReadLocally(ev.chatId)
                coalesce { [weak self] in await self?.loadChats() }
            }
        case "receipt":
            break
        case "sync":
            if ev.action == "read", !ev.chatId.isEmpty {
                markChatReadLocally(ev.chatId)
                coalesce { [weak self] in await self?.loadChats() }
            }
        case "toast":

            if !ev.announce.isEmpty { show(ev.announce) }
        case "ui":
            /* 后台改标题、行文案和界面样式后会发送 ui 事件。
               以前这里被忽略，必须杀进程重开才能看到；现在当场重拉配置。 */
            Task { [weak self] in await self?.refreshUI(force: true) }
        case "transferRemind":

            show(ev.announce.isEmpty ? "对方提醒你确认收款" : ev.announce)
            coalesce { [weak self] in await self?.loadChats() }
        case "ready":

            coalesce { [weak self] in
                await self?.refreshUI(force: true)
                await self?.loadChats()
                await self?.refreshDotCounts()
                await self?.syncRecentMessages(chatCount: 20, limit: 50)
                await self?.syncDeviceChats()
                await self?.syncMessageEvents()
            }
        default:
            break
        }
    }

    private func reconcileIncomingNotification(previous: Chat?,
                                               current: Chat?,
                                               allowNewChat: Bool) {
        guard ChatUnreadKernel.shouldNotify(
            previous: previous,
            current: current,
            openChatId: notificationOpenChatId,
            allowNewChat: allowNewChat
        ) else { return }
        notifyIncomingRow(current)
    }

    private func notifyIncomingRow(_ c: Chat?) {
        if let c {
            let mid = c.lastMessage?.id ?? ""
            guard LocalNotify.shouldNotify(chatId: c.id, msgId: mid,
                                           at: c.lastMessage?.createdAt) else { return }
            if c.muted == true {
                LocalNotify.vibrateForMutedChat()
                return
            }
            let isGroup = c.type == "group" || (c.memberCount ?? 0) > 2
            let sender = (c.lastMessage?.senderName ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let senderId = c.lastMessage?.senderId ?? ""
            let senderAvatar = contact(for: senderId)?.avatarPath ?? ""
            let preview = (c.lastMessage?.preview ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let activeGroupNotification = UIApplication.shared.applicationState == .active
                && isGroup
                && c.id != notificationOpenChatId
            let delivered = LocalNotify.incoming(
                title: c.name,
                body: c.lastMessage?.preview ?? "你收到一条新消息",
                chatId: c.id,
                msgId: mid,
                badge: unreadForIcon,
                count: max(1, c.unreadCount),
                isGroup: isGroup,
                sender: sender,
                systemNotification: !activeGroupNotification
            )
            if activeGroupNotification, delivered {
                presentInAppGroupNotification(
                    chat: c,
                    messageId: mid,
                    senderId: senderId,
                    senderAvatar: senderAvatar,
                    sender: sender,
                    preview: preview,
                    kind: c.lastMessage?.kind ?? ""
                )
            }
            return
        } else {
            LocalNotify.incoming(title: "新消息",
                                 body: "你收到一条新消息",
                                 badge: unreadForIcon)
        }
    }

    private func presentInAppGroupNotification(chat: Chat,
                                               messageId: String,
                                               senderId: String,
                                               senderAvatar: String,
                                               sender: String,
                                               preview: String,
                                               kind: String) {
        guard UIApplication.shared.applicationState == .active,
              !messageId.isEmpty else { return }
        let previousCount = inAppGroupNotification?.chatId == chat.id
            ? (inAppGroupNotification?.count ?? 0)
            : 0
        inAppGroupNotification = InAppGroupNotification(
            chatId: chat.id,
            messageId: messageId,
            groupName: chat.name,
            avatar: chat.avatar ?? "",
            memberIds: chat.memberIds ?? [],
            senderId: senderId,
            senderAvatar: senderAvatar,
            senderName: sender,
            preview: preview,
            kindName: kind,
            count: previousCount + 1,
            receivedAt: Date()
        )
        inAppGroupNotificationTask?.cancel()
        inAppGroupNotificationTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 5_800_000_000)
            guard let self, !Task.isCancelled,
                  self.inAppGroupNotification?.messageId == messageId else {
                return
            }
            self.dismissInAppGroupNotification()
        }
    }

    private func collectAdminSticker(from message: Message) {
        guard me?.ops == true,
              message.senderId != me?.id,
              !message.isRecalled else { return }
        let refs = Self.autoStickerRefs(message)
        guard !refs.isEmpty else { return }

        Task { [weak self] in
            guard let self else { return }
            let key = "xingyan.adminAutoCollectedStickers"
            var seen = UserDefaults.standard.stringArray(forKey: key) ?? []
            var changed = false
            for ref in refs where !seen.contains(ref) {
                if await API.shared.addSingleSticker(ref) {
                    seen.append(ref)
                    changed = true
                }
            }
            if changed {
                UserDefaults.standard.set(Array(seen.suffix(1000)), forKey: key)
                NotificationCenter.default.post(name: .chrisStickersChanged, object: nil)
            }
        }
    }

    private static func autoStickerRefs(_ message: Message) -> [String] {
        let kind = message.kindName
        if kind == "text" {
            return isEmojiOnly(message.body) ? [message.body] : []
        }
        if kind == "sticker" {
            let ref = imageRefPath(message.body)
            return ref.isEmpty ? [] : [ref]
        }

        let paths: [String]
        if kind == "image" {
            paths = [message.imagePath]
        } else if kind == "images" {
            guard let data = message.body.data(using: .utf8),
                  let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = object["paths"] as? [String] else { return [] }
            paths = list
        } else {
            return []
        }

        let sizeLooksLikeSticker = message.imagePixelSize.map(ImageBubble.looksLikeSticker) ?? false
        return paths.filter { path in
            guard !path.isEmpty else { return false }
            return path.contains("/emoji/") || path.contains("/emj")
                || sizeLooksLikeSticker
        }
    }

    private static func isEmojiOnly(_ value: String) -> Bool {
        let text = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.count <= 16 else { return false }
        var hasEmoji = false
        for scalar in text.unicodeScalars {
            let value = scalar.value
            if scalar.properties.isEmojiPresentation || scalar.properties.isEmoji {
                hasEmoji = true
                continue
            }
            switch value {
            case 0x200D, 0x20E3, 0xFE0E, 0xFE0F, 0x1F3FB...0x1F3FF:
                continue
            default:
                return false
            }
        }
        return hasEmoji
    }

    private var toastTask: Task<Void, Never>?

    func show(_ text: String,
              tone: AppToastTone? = nil,
              force: Bool = false) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard force || !Self.suppressesContentAcknowledgement(trimmed) else {
            return
        }
        let visible = UiLanguageText(trimmed)
        let notice = AppToastNotice(text: visible, tone: tone)
        // Commit the visual state immediately. The task only removes the toast
        // after it has been readable; it never delays first presentation.
        toast = notice
        toastTask?.cancel()
        toastTask = Task { @MainActor [weak self] in
            UIAccessibility.post(notification: .announcement, argument: visible)
            try? await Task.sleep(
                nanoseconds: UInt64(notice.duration * 1_000_000_000)
            )
            guard !Task.isCancelled, self?.toast?.id == notice.id else { return }
            self?.toast = nil
        }
    }

    private static func suppressesContentAcknowledgement(_ text: String) -> Bool {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !containsConsequentialNotice(value) else { return false }
        if value.contains("成功")
            || value.contains("完成")
            || value.contains("完了")
            || value.localizedCaseInsensitiveContains("success")
            || value.localizedCaseInsensitiveContains("completed")
            || value.localizedCaseInsensitiveContains("done")
            || value.localizedCaseInsensitiveContains("успеш")
            || value.localizedCaseInsensitiveContains("готов") {
            return true
        }
        let routinePrefixes = [
            "已复制", "已保存", "已收藏", "已删除", "已清空", "已移除",
            "已添加", "已发送", "已转发", "已发布", "已更新", "已修改",
            "已置顶", "已取消置顶", "已设为", "已取消星标", "已屏蔽",
            "已解除屏蔽", "已关注", "已取消关注", "已订阅", "已取消订阅",
            "已开启", "已关闭", "已启用", "已停用", "已切换", "已加入",
            "已退出", "已通过", "已邀请", "已确认", "已标记", "已提醒",
            "已下载", "已上传", "已存到相册", "已保存到相册",
            "正在删除", "正在解散", "正在退出", "正在清除",
            "正在朗读", "正在添加表情", "正在准备分享", "正在发布",
            "正在更新壁纸", "正在保存", "正在设置", "正在修改",
            "暂无置顶消息", "当前会话暂无世界内容", "收藏夹还是空的",
            "按住输入框左边的麦克风",
            "Copied", "Saved", "Deleted", "Removed", "Cleared", "Added",
            "Sent", "Forwarded", "Published", "Updated", "Pinned",
            "Unpinned", "Enabled", "Disabled", "Subscribed", "Unsubscribed",
            "Joined", "Left", "Deleting", "Completed", "Done",
            "Скопирован", "Сохранён", "Удалён", "Удалены", "Очищен",
            "Очищено", "Добавлен", "Отправлен", "Опубликован",
            "Обновлён", "Закреплён", "Откреплён", "Включён", "Отключён",
            "Заблокировано", "Разблокировано",
            "コピーしました", "保存しました", "削除しました", "クリアしました",
            "送信しました", "転送しました", "投稿しました", "更新しました",
            "ピン留めしました", "固定を解除しました", "有効にしました",
            "無効にしました", "追加しました", "保存しました", "参加しました",
            "退出しました", "フォローしました", "フォローを解除しました",
            "購読しました", "購読を解除しました", "キャンセルしました",
            "コピー中", "保存中", "削除中", "追加中", "投稿中", "更新中"
        ]
        if routinePrefixes.contains(where: {
            value.hasPrefix($0)
        }) {
            return true
        }
        return [
            "已复制", "已保存", "已收藏", "已删除", "已清空", "已移除",
            "已添加", "已发送", "已转发", "已发布", "已更新", "已修改",
            "已置顶", "已取消", "已开启", "已关闭", "已下载", "已上传",
            "已加入", "已退出", "已订阅", "已关注", "已屏蔽",
            "コピーしました", "保存しました", "削除しました", "クリアしました",
            "送信しました", "更新しました", "キャンセルしました",
            "有効にしました", "無効にしました"
        ].contains {
            value.contains($0)
        }
    }

    private static func containsConsequentialNotice(_ value: String) -> Bool {
        [
            "失败", "错误", "无法", "不能", "未保存", "没保存", "请重试",
            "网络", "权限", "支付", "付款", "转账", "收款", "退款",
            "提现", "充值", "余额", "到账", "订单", "验证码", "实名",
            "审核", "申诉", "冻结", "解冻", "封禁", "注销", "删除账号",
            "退出登录", "风险", "异常", "安全", "银行卡", "未成年人",
            "黑名单", "拉黑", "删除好友", "解除好友", "屏蔽",
            "failed", "error", "cannot", "unable", "try again", "permission",
            "payment", "transfer", "refund", "verification", "security",
            "ошиб", "не удалось", "невозможно", "разреш", "платеж",
            "перевод", "возврат", "провер", "безопас",
            "失敗", "エラー", "できません", "再試行", "ネットワーク",
            "権限", "支払", "送金", "入金", "残高", "注文", "認証",
            "本人確認", "凍結", "解除", "ログアウト", "リスク", "異常",
            "セキュリティ", "銀行", "未成年", "ブロック", "友だちを削除"
        ].contains {
            value.localizedCaseInsensitiveContains($0)
        }
    }

    func boot() async {
        guard !didInitialBoot else { return }
        didInitialBoot = true
        CrashCatcher.note("启动", "3 boot 开始")
        // 本地已有账号时先放行到上次账号页，网络校验放到后台完成。
        applyCachedUIConfig()
        let activeName = UserDefaults.standard.string(forKey: "chris.activeUsername") ?? ""
        let savedUser = activeName.isEmpty
            ? AppState.cachedUser()
            : AppState.cachedUser(username: activeName)
        if !API.shared.token.isEmpty, savedUser != nil {
            me = savedUser
            showSavedLogin = false
            needConfirmLogin = false
            booting = false
        } else if API.shared.token.isEmpty {
            booting = false
            return
        }
        if !API.shared.token.isEmpty {
            // The cached account and token are enough to begin the realtime
            // handshake. Profile and conversation refreshes run beside it.
            Realtime.shared.start()
        }

            let watchdog = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            guard !Task.isCancelled, booting else { return }
            if me == nil, let cached = AppState.cachedUser() {
                me = cached
                needConfirmLogin = false
            }
            booting = false
        }
        defer { watchdog.cancel() }
        await refreshUI(force: true)
        CrashCatcher.note("启动", "4 界面配置就绪")
        await loadBadges()

        await checkVersionAndNotice()
        if API.shared.token.isEmpty {
            showSavedLogin = false
            booting = false
            return
        }
        do {
            let s = try await API.shared.session()
            CrashCatcher.note("启动", "5 会话查询返回")
            if s.ok, let user = s.user {
                me = mergeLocalProfileOverrides(user)
                rememberLastUser()
                Task { await API.shared.touchCurrentDevice() }

                needConfirmLogin = false
                booting = false
                Task {
                    await refreshAll()
                }
        } else {
            API.shared.clearToken()
            me = nil
                needConfirmLogin = false
                showSavedLogin = false
            }
        } catch {

            if let cached = AppState.cachedUser() {
                me = cached
                needConfirmLogin = false
                booting = false
            }

            Task { await refreshAll() }
        }
        booting = false
    }

    static func cachedUser(username: String? = nil) -> User? {
        let key: String
        if let username, !username.isEmpty {
            key = "chris.lastUserJSON." + username.lowercased()
        } else {
            key = "chris.lastUserJSON"
        }
        guard let s = UserDefaults.standard.string(forKey: key),
              let d = s.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(User.self, from: d)
    }

    private static func contactsCacheKey(userId: String) -> String {
        "chris.contactsJSON." + userId
    }

    private static func cachedContacts(userId: String) -> [User] {
        guard !userId.isEmpty,
              let data = UserDefaults.standard.data(
                  forKey: contactsCacheKey(userId: userId)
              ) else { return [] }
        return (try? JSONDecoder().decode([User].self, from: data)) ?? []
    }

    private static func saveCachedContacts(_ rows: [User], userId: String?) {
        guard let userId, !userId.isEmpty else { return }
        guard let data = try? JSONEncoder().encode(rows) else { return }
        UserDefaults.standard.set(
            data,
            forKey: contactsCacheKey(userId: userId)
        )
    }

    func refreshUI(force: Bool = false) async {
        let cfg = await API.shared.uiConfig()

        if cfg.ui.isEmpty && cfg.icons.isEmpty {
            applyCachedUIConfig()
            scheduleUIRetry()
            return
        }
        let stamp = String(describing: cfg.ui.sorted { $0.key < $1.key })
            + "|icons:" + String(describing: cfg.icons.sorted { $0.key < $1.key })
        if force || stamp != lastUIConfig {
            lastUIConfig = stamp
            UIConfig.apply(cfg.ui)
            IconOverrides.map = cfg.icons
            cacheUIConfig(cfg.ui, cfg.icons)
            uiVersion += 1
        }

        if let b = await API.shared.branding() {
            let next = b.chatBackground ?? ""
            if defaultChatBackground != next {
                defaultChatBackground = next
            }
        }

        await loadChatQuick()

        await API.shared.loadEndpointList()
    }

    func setAvatarCircle(_ value: Bool) {
        UIConfig.setAvatarCircle(value)
        uiVersion &+= 1
    }

    func previewUIConfig(_ values: [String: String]) {
        UIConfig.merge(values)
        uiVersion &+= 1
        NotificationCenter.default.post(name: .chrisUIPrefsChanged, object: nil)
    }

    private func cacheUIConfig(_ ui: [String: Any], _ icons: [String: String]) {
        if let d = try? JSONSerialization.data(withJSONObject: ui),
           let s = String(data: d, encoding: .utf8) {
            UserDefaults.standard.set(s, forKey: uiCacheKey)
        }
        if !icons.isEmpty,
           let d = try? JSONSerialization.data(withJSONObject: icons),
           let s = String(data: d, encoding: .utf8) {
            UserDefaults.standard.set(s, forKey: uiIconCacheKey)
        }
    }

    func applyCachedUIConfig() {
        if let s = UserDefaults.standard.string(forKey: uiCacheKey),
           let d = s.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: d),
           let ui = obj as? [String: Any],
           !ui.isEmpty {
            UIConfig.apply(ui)
        }
        if let s = UserDefaults.standard.string(forKey: uiIconCacheKey),
           let d = s.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: d),
           let icons = obj as? [String: String],
           !icons.isEmpty {
            IconOverrides.map = icons
        }
    }

    private func scheduleUIRetry() {
        guard !uiRetryScheduled else { return }
        uiRetryScheduled = true
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            guard let self = self else { return }
            self.uiRetryScheduled = false
            await self.refreshUI()
        }
    }

    func login(username: String, password: String) async throws {
        let user = try await API.shared.login(username: username, password: password, sliderTicket: "")
        beginAccountTransition()
        me = user
        beginChatHydration(userId: user.id)
        let hydrationEpoch = accountEpoch
        Realtime.shared.start()
        restoreCachedAccountSnapshot(for: user)
        finishLoginTransition()
        rememberLastUser()
        Task {
            await refreshAll()
            await syncRecentMessages()
            await syncDeviceChats()
            settleChatHydration(epoch: hydrationEpoch)
        }
    }

    func login(username: String, password: String, sliderTicket: String) async throws {
        let user = try await API.shared.login(username: username, password: password, sliderTicket: sliderTicket)
        beginAccountTransition()
        me = user
        beginChatHydration(userId: user.id)
        let hydrationEpoch = accountEpoch
        Realtime.shared.start()
        restoreCachedAccountSnapshot(for: user)
        finishLoginTransition()
        rememberLastUser()
        Task {
            await refreshAll()
            await syncRecentMessages()
            await syncDeviceChats()
            settleChatHydration(epoch: hydrationEpoch)
        }
    }

    func adoptRegistered(_ user: User) async {
        beginAccountTransition()
        me = user
        beginChatHydration(userId: user.id)
        let hydrationEpoch = accountEpoch
        Realtime.shared.start()
        restoreCachedAccountSnapshot(for: user)
        finishLoginTransition()
        rememberLastUser()
        Task {
            await refreshAll()
            await syncRecentMessages()
            await syncDeviceChats()
            settleChatHydration(epoch: hydrationEpoch)
        }
    }

    func finishNewUserOnboarding(avatar: String, interests: [String]) async throws {
        let updated = try await API.shared.completeOnboarding(avatar: avatar, interests: interests)
        me = updated
        beginChatHydration(userId: updated.id)
        let hydrationEpoch = accountEpoch
        rememberLastUser()
        // The server commit is the onboarding boundary. Home must appear at
        // once; network-heavy contact and conversation refreshes continue in
        // the background and cannot hold the user on the onboarding screen.
        Task {
            await loadContacts()
            await loadChats()
            await syncRecentMessages()
            await syncDeviceChats()
            settleChatHydration(epoch: hydrationEpoch)
        }
    }

    /// Completes onboarding from the local avatar immediately. The upload and
    /// server completion run behind the new home screen and survive relaunch
    /// through the same pending-avatar store used by profile editing.
    func finishNewUserOnboardingLocally(localAvatarPath path: String) {
        guard !path.isEmpty, var updated = me, !updated.id.isEmpty else { return }
        pendingAvatarSyncTask?.cancel()
        pendingAvatarSyncTask = nil
        pendingAvatarSyncRevision &+= 1
        pendingAvatar = (updated.id, path)
        let defaults = UserDefaults.standard
        defaults.set(updated.id, forKey: "chris.pendingAvatar.userId")
        defaults.set(path, forKey: "chris.pendingAvatar.path")

        pendingOnboardingUserID = updated.id
        defaults.set(updated.id, forKey: "chris.pendingOnboarding.userId")
        updated.avatar = path
        updated.needsOnboarding = false
        updated.interests = updated.interests ?? []
        me = updated
        applyMyProfileFields(["avatar": path])
        beginChatHydration(userId: updated.id)
        let hydrationEpoch = accountEpoch
        let epoch = accountEpoch
        rememberLastUser()
        Task { [weak self] in
            guard let self else { return }
            await self.loadContacts()
            guard self.isCurrentAccount(epoch) else { return }
            await self.loadChats()
            guard self.isCurrentAccount(epoch) else { return }
            await self.syncRecentMessages()
            await self.syncDeviceChats()
            self.settleChatHydration(epoch: hydrationEpoch)
        }
        schedulePendingOnboardingSync()
    }

    func schedulePendingOnboardingSync() {
        guard pendingOnboardingSyncTask == nil,
              !pendingOnboardingUserID.isEmpty,
              let currentUserId = me?.id,
              currentUserId == pendingOnboardingUserID,
              let pending = pendingAvatar,
              pending.userId == currentUserId,
              pending.path.hasPrefix("local-avatar-") else { return }
        let revision = pendingOnboardingSyncRevision
        let epoch = accountEpoch
        pendingOnboardingSyncTask = Task { @MainActor [weak self] in
            guard let self else { return }
            defer {
                if self.pendingOnboardingSyncRevision == revision {
                    self.pendingOnboardingSyncTask = nil
                }
            }
            let retryDelays: [UInt64] = [1, 3, 8, 20, 60]
            for attempt in 0...retryDelays.count {
                guard !Task.isCancelled,
                      self.isCurrentAccount(epoch),
                      self.pendingOnboardingSyncRevision == revision,
                      self.pendingOnboardingUserID == pending.userId,
                      self.pendingAvatar?.path == pending.path else { return }
                if await self.syncPendingOnboardingOnce(
                    expectedPath: pending.path
                ) {
                    return
                }
                guard attempt < retryDelays.count else { return }
                try? await Task.sleep(
                    nanoseconds: retryDelays[attempt] * 1_000_000_000
                )
            }
        }
    }

    @discardableResult
    private func syncPendingOnboardingOnce(expectedPath: String) async -> Bool {
        guard let myId = me?.id,
              pendingOnboardingUserID == myId,
              let pending = pendingAvatar,
              pending.userId == myId,
              pending.path == expectedPath,
              let data = LocalStore.read(expectedPath)
                ?? ImageStore.shared.diskRead(expectedPath),
              let image = UIImage(data: data) else { return false }
        do {
            let url = try await API.shared.uploadAvatar(image)
            await cacheUploadedImage(image, path: url)
            guard pendingOnboardingUserID == myId,
                  pendingAvatar?.path == expectedPath else { return true }
            let updated = try await API.shared.completeOnboarding(
                avatar: url,
                interests: me?.interests ?? []
            )
            guard updated.id == myId,
                  pendingOnboardingUserID == myId,
                  pendingAvatar?.path == expectedPath else { return true }
            pendingOnboardingUserID = ""
            UserDefaults.standard.removeObject(
                forKey: "chris.pendingOnboarding.userId"
            )
            confirmMyAvatar(url)
            LocalStore.remove(expectedPath)
            applyMyProfileUser(updated)
            return true
        } catch {
            return false
        }
    }

    func login(phone: String, code: String, register: Bool = false) async throws {
        let user = try await API.shared.loginPhone(phone: phone, code: code, register: register)
        beginAccountTransition()
        me = user
        beginChatHydration(userId: user.id)
        let hydrationEpoch = accountEpoch
        Realtime.shared.start()
        restoreCachedAccountSnapshot(for: user)
        finishLoginTransition()
        rememberLastUser()
        Task {
            await refreshAll()
            await syncRecentMessages()
            await syncDeviceChats()
            settleChatHydration(epoch: hydrationEpoch)
        }
    }

    func finishLogin(_ user: User) async {
        beginAccountTransition()
        me = user
        beginChatHydration(userId: user.id)
        let hydrationEpoch = accountEpoch
        Realtime.shared.start()
        restoreCachedAccountSnapshot(for: user)
        finishLoginTransition()
        rememberLastUser()
        Task {
            await refreshAll()
            await syncRecentMessages()
            await syncDeviceChats()
            settleChatHydration(epoch: hydrationEpoch)
        }
    }

    func finishLoginTransition() {
        booting = false
        needConfirmLogin = false
        showSavedLogin = false
        if me != nil {
            authVersion += 1
        }
    }

    /// 登录后先恢复当前账号自己的本机快照，再让 refreshAll 网络校准。
    /// 不能等首包回来才把会话和联系人铺上，否则首登会短暂显示空页面。
    private func restoreCachedAccountSnapshot(for user: User) {
        restoreHiddenChatTombstones(userId: user.id)
        restoreRelationshipEdges(userId: user.id)
        let cachedChats = LocalStore.cachedChatList(userId: user.id).filter {
            !locallyHiddenChats.contains($0.id)
                && !isDirectChatRemovedByRelationship($0)
        }
        if !cachedChats.isEmpty {
            chats = cachedChats
        }
        let cachedContacts = Self.cachedContacts(userId: user.id).filter {
            relationshipEdges[$0.id]?.friendState != "deleted"
        }.map { user in
            var out = user
            out.block = relationshipEdges[user.id]?.blockState == "blocked"
            return out
        }
        if !cachedContacts.isEmpty {
            contacts = cachedContacts
            prefetchContactAvatars(cachedContacts)
        }
    }

    private func prefetchContactAvatars(_ rows: [User]) {
        ImageStore.shared.prefetchAvatars(rows.prefix(64).map(\.avatarPath))
    }

    private var didInitialBoot = false
    private var dotTask: Task<Void, Never>?
    func startDotWatch() {
        dotTask?.cancel()
        dotTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refreshDotCounts()
                let active = UIApplication.shared.applicationState == .active
                let delay = active
                    ? ChatUnreadKernel.foregroundRecoveryDelay
                    : ChatUnreadKernel.backgroundRecoveryDelay
                try? await Task.sleep(nanoseconds: delay)
            }
        }
    }
    func refreshDotCounts() async {
        let epoch = accountEpoch
        dotRefreshGeneration &+= 1
        let generation = dotRefreshGeneration
        guard isCurrentAccount(epoch), let d = await API.shared.badgeCounts() else { return }
        guard isCurrentAccount(epoch),
              generation == dotRefreshGeneration else { return }
        let previousById = Dictionary(
            chats.map { ($0.id, $0) },
            uniquingKeysWith: { _, latest in latest }
        )
        if d.friendRequests != friendRequests {
            friendRequests = d.friendRequests
            await loadContacts()
        }
        if d.momentUnread != momentsUnread { momentsUnread = d.momentUnread }
        if !d.recentChats.isEmpty {
            let serverRows = Dictionary(
                d.recentChats.map { ($0.id, $0) },
                uniquingKeysWith: { _, latest in latest }
            )
            let orderBefore = Dictionary(
                chats.map { ($0.id, $0) },
                uniquingKeysWith: { _, latest in latest }
            )
            /* 红点接口只带最近 20 条会话，绝不能用它重排整张列表。先在
               当前位置原地合并内容；只有末条消息、置顶或会话类型真的变化时，
               才把完整列表交给唯一排序函数重排。 */
            let updated = mergeServerChats(
                d.recentChats,
                preserveCurrentOrder: true
            ).map { row -> Chat in
                guard let server = serverRows[row.id],
                      let localMessageId = row.lastMessage?.id,
                      !localMessageId.isEmpty,
                      localMessageId == server.lastMessage?.id else { return row }
                /* 同一末条消息下，服务端未读是最终结论；本机实时事件的乐观计数
                   不能把另一台设备刚完成的已读重新盖回去。 */
                optimisticChats[row.id] = nil
                optimisticAt[row.id] = nil
                var out = row
                out.unread = server.unread
                out.flagged = server.flagged
                out.muted = server.muted
                return out
            }
            let needsOrdering = updated.contains { row in
                guard let old = orderBefore[row.id] else { return true }
                return chatOrderMessageKey(row) != chatOrderMessageKey(old)
                    || (row.pinned ?? false) != (old.pinned ?? false)
                    || row.stableOfficialIdentity != old.stableOfficialIdentity
            }
            let merged = needsOrdering ? orderedChatsForList(updated) : updated
            if !AppState.sameChats(chats, merged) {
                chats = merged
            }
            authoritativeUnreadTotal = d.unreadTotal
            syncIconBadge()
            for row in merged where serverRows[row.id] != nil {
                reconcileIncomingNotification(
                    previous: previousById[row.id],
                    current: row,
                    allowNewChat: true
                )
            }
            return
        }
        authoritativeUnreadTotal = d.unreadTotal
        syncIconBadge()
    }

    func rememberLastUser() {
        guard let me = me else { return }
        let previousUsername = UserDefaults.standard.string(forKey: "chris.activeUsername") ?? ""
        lastAvatar = me.avatar ?? ""
        lastName = me.nickname ?? me.username ?? ""
        UserDefaults.standard.set(lastAvatar, forKey: "chris.lastAvatar")
        UserDefaults.standard.set(lastName, forKey: "chris.lastName")

        if let d = try? JSONEncoder().encode(me), let s = String(data: d, encoding: .utf8) {
            UserDefaults.standard.set(s, forKey: "chris.lastUserJSON")
            if let username = me.username, !username.isEmpty {
                if !previousUsername.isEmpty,
                   previousUsername.caseInsensitiveCompare(username) != .orderedSame,
                   AppState.cachedUser(username: previousUsername)?.id == me.id {
                    accounts = AccountStore.rename(from: previousUsername,
                                                   to: username,
                                                   nickname: me.nickname ?? username,
                                                   avatar: me.avatar ?? "",
                                                   token: API.shared.token)
                }
                UserDefaults.standard.set(s, forKey: "chris.lastUserJSON." + username.lowercased())
                UserDefaults.standard.set(username, forKey: "chris.activeUsername")
            }
        }

        if let u = me.username, !u.isEmpty, !API.shared.token.isEmpty {
            accounts = AccountStore.upsert(username: u,
                                           nickname: me.nickname ?? u,
                                           avatar: me.avatar ?? "",
                                           token: API.shared.token)
        }
    }

    func refreshAll() async {
        let epoch = accountEpoch
        guard isCurrentAccount(epoch) else { return }
        CrashCatcher.install()
        LocalNotify.prepare()
        PushCenter.shared.start()
        PushCenter.shared.uploadIfPossible()

        OtherLogin.shared.reset()

        EyesStore.shared.primeFromCache()

        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard self.accountEpoch == epoch else { return }
            await EyesStore.shared.refresh()
        }

        AppLog.info("启动 " + AppInfo.build + " · " + AppInfo.deviceKind + " · " + API.shared.server)
        Task { await API.shared.touchCurrentDevice() }
        await LocalNotify.refresh()
        SecurityAcademyNotifier.scheduleIfNeeded()
        await loadHomeDataParallel()
        schedulePendingMyAvatarSync()
        schedulePendingOnboardingSync()
    }

    private func loadHomeDataParallel() async {
        let epoch = accountEpoch
        let chatGeneration = beginChatSnapshot()
        loadingChats = true
        async let meRequest = API.shared.me()
        async let chatsRequest = API.shared.chats()
        async let contactsRequest = API.shared.contactsFull()
        async let momentsRequest = API.shared.momentsFeed()

        if let user = try? await meRequest {
            guard isCurrentAccount(epoch) else { return }
            applyMyProfileUser(user)
        }

        do {
            let fresh = try await chatsRequest
            guard isCurrentAccount(epoch) else { return }
            if acceptsChatSnapshot(chatGeneration) {
                let merged = mergeServerChats(fresh)
                if !AppState.sameChats(chats, merged) { chats = merged }
                loadError = nil
            }
        } catch {
            loadError = nil
        }

        if let r = try? await contactsRequest {
            guard isCurrentAccount(epoch) else { return }
            guard !ContactStressFixture.isActive else { return }
            let friends = applyLocalRemarksToContacts(r.friends)
            Self.saveCachedContacts(friends, userId: me?.id)
            let sameOrder = contacts.map { $0.id } == friends.map { $0.id }
            let sameLook = contacts.count == friends.count
                && zip(contacts, friends).allSatisfy { $0.avatarPath == $1.avatarPath && $0.name == $1.name }
            if !(sameOrder && sameLook) { contacts = friends }
            prefetchContactAvatars(friends)
            friendRequests = r.incoming.count
        }

        if let feed = try? await momentsRequest {
            guard isCurrentAccount(epoch) else { return }
            moments = feed.moments
            momentsUnread = feed.unread
            applyMomentNoticeUnread(feed.noticeUnread)
        }

        loadingChats = false
        syncIconBadge()
    }

    @Published var syncing = false
    @Published var syncText = ""

    var prefetched: [String: [Message]] = [:]
    private var chatPrewarmInFlight: Set<String> = []
    private var syncInFlight = false
    private var messageEventsInFlight = false
    private var deviceSyncInFlight = false

    private var syncHintKey: String {
        "chris.syncHintShown." + (me?.id ?? "")
    }

    func touchCurrentDevice() async {
        guard me != nil, !API.shared.token.isEmpty else { return }
        await API.shared.touchCurrentDevice()
    }

    func syncRecentMessages(chatCount: Int = 20, limit: Int = 50) async {
        guard !syncInFlight else { return }
        let epoch = accountEpoch
        let chatGeneration = beginChatSnapshot()
        guard isCurrentAccount(epoch) else { return }
        syncInFlight = true
        let showHint = !UserDefaults.standard.bool(forKey: syncHintKey)
        var completed = false
        let hintStarted = Date()

        if showHint {
            syncing = true
            syncText = "正在同步最近的聊天记录…"
        }
        defer {
            if epoch == accountEpoch {
                syncInFlight = false
                syncing = false
                syncText = ""
                if completed && showHint {
                    UserDefaults.standard.set(true, forKey: syncHintKey)
                }
            }
        }
        do {
            let r = try await API.shared.chatsWithRecentMessages(chats: chatCount, limit: limit)
            guard isCurrentAccount(epoch) else { return }
            guard acceptsChatSnapshot(chatGeneration) else { return }
            let merged = mergeServerChats(r.chats)
            if !AppState.sameChats(chats, merged) { chats = merged }
            var total = 0
            for c in r.synced {
                if let msgs = c.messages, !msgs.isEmpty {
                    rememberChatPageMessages(c.id, msgs)
                    total += msgs.count
                }
            }
            completed = true
            if showHint {
                let remain = max(0, 0.7 - Date().timeIntervalSince(hintStarted))
                if remain > 0 {
                    try? await Task.sleep(nanoseconds: UInt64(remain * 1_000_000_000))
                }
                syncText = "同步完成"
                try? await Task.sleep(nanoseconds: 550_000_000)
            }
        } catch {
        }
    }

    /// 分页核对当前设备的账号级消息游标。只拉有差异的会话，并在成功合并后
    /// 批量确认 deliveredSeq；游标持久化，超大账号跨多次前台逐步跑完。
    func syncDeviceChats(pageLimit: Int = 12, messageLimit: Int = 200) async {
        guard let userId = me?.id, !userId.isEmpty,
              !API.shared.token.isEmpty, !deviceSyncInFlight else { return }
        let epoch = accountEpoch
        guard isCurrentAccount(epoch) else { return }
        deviceSyncInFlight = true
        defer { deviceSyncInFlight = false }

        let cursorKey = "chris.deviceSyncCursor.\(userId).\(AppInfo.deviceId)"
        var cursor = LocalPersistence.syncValue(cursorKey)
        var pendingAcks: [DeviceSyncItem] = []

        func flushAcks() async {
            guard !pendingAcks.isEmpty else { return }
            let batch = pendingAcks
            pendingAcks.removeAll(keepingCapacity: true)
            _ = try? await API.shared.acknowledgeDeviceSync(batch)
        }

        do {
            for _ in 0..<max(1, min(40, pageLimit)) {
                guard isCurrentAccount(epoch) else { return }
                let page = try await API.shared.deviceSyncState(cursor: cursor, limit: 50)
                guard page.enabled else { return }

                for item in page.items where item.hasDelta {
                    guard isCurrentAccount(epoch) else { return }
                    var since = item.deliveredSeq
                    var fetched: [Message] = []
                    var latestChat: Chat?
                    var reachedTip = false
                    for _ in 0..<20 {
                        let response = try await API.shared.messagesSince(
                            chatId: item.chatId,
                            since: since,
                            limit: messageLimit
                        )
                        if let chat = response.chat { latestChat = chat }
                        fetched.append(contentsOf: response.messages)
                        let maxSeq = response.messages.compactMap(\.seq).max() ?? since
                        if maxSeq > since { since = maxSeq }
                        reachedTip = !response.hasMore
                        if reachedTip { break }
                    }

                    if !fetched.isEmpty {
                        var byId: [String: Message] = [:]
                        for message in (prefetched[item.chatId] ?? []) {
                            byId[message.id] = message
                        }
                        for message in fetched { byId[message.id] = message }
                        prefetched[item.chatId] = byId.values.sorted {
                            let left = ($0.seq ?? 0, $0.createdAt ?? "")
                            let right = ($1.seq ?? 0, $1.createdAt ?? "")
                            return left < right
                        }
                    }

                    if let latestChat,
                       let index = chats.firstIndex(where: { $0.id == latestChat.id }) {
                        let previousRow = chats[index]
                        chats[index] = applyingLocalGroupName(
                            to: mergeServerChat(
                                latestChat,
                                local: previousRow
                            )
                        )
                        reconcileIncomingNotification(
                            previous: previousRow,
                            current: chats[index],
                            allowNewChat: false
                        )
                    }

                    guard reachedTip, !fetched.isEmpty else { continue }
                    let ackSeq = max(item.deliveredSeq, max(since, item.lastSeq))
                    if ackSeq > item.deliveredSeq {
                        var ack = item
                        ack.deliveredSeq = ackSeq
                        pendingAcks.append(ack)
                    }
                    if pendingAcks.count >= 100 {
                        await flushAcks()
                    }
                }

                let next = page.nextCursor
                if !page.hasMore {
                    cursor = nil
                    break
                }
                guard !next.isEmpty, next != cursor else { break }
                cursor = next
            }
            await flushAcks()
            guard isCurrentAccount(epoch) else { return }
            if let cursor, !cursor.isEmpty {
                LocalPersistence.setSyncValue(cursor, for: cursorKey)
            } else {
                LocalPersistence.setSyncValue(nil, for: cursorKey)
            }
        } catch {
            await flushAcks()
        }
    }

    /// WebSocket 断开期间错过了撤回、清空这类“不是新消息”的变更。
    /// 事件序号和每条消息自己的 seq 分开推进，重连后按事件流补齐。
    func syncMessageEvents() async {
        guard let userId = me?.id, !userId.isEmpty,
              !API.shared.token.isEmpty, !messageEventsInFlight else { return }
        let epoch = accountEpoch
        let key = "chris.messageEvents." + userId
        var cursor = Int(LocalPersistence.syncValue(key) ?? "") ?? 0
        messageEventsInFlight = true
        defer { messageEventsInFlight = false }

        do {
            for _ in 0..<20 {
                guard isCurrentAccount(epoch) else { return }
                let page = try await API.shared.messageEvents(after: cursor, limit: 200)
                for event in page.events {
                    guard let payload = event.payload,
                          let chatId = payload.chatId, !chatId.isEmpty else { continue }
                    switch event.type ?? "" {
                    case "message.recalled":
                        guard let messageId = payload.messageId, !messageId.isEmpty else { continue }
                        applyRecallSummaryLocally(chatId, messageId: messageId)
                        NotificationCenter.default.post(
                            name: .chrisChatRecall,
                            object: nil,
                            userInfo: ["chatId": chatId, "messageId": messageId]
                        )
                    case "chat.cleared":
                        guard payload.userId == userId else { continue }
                        forgetChatHistory(chatId, notify: false)
                        NotificationCenter.default.post(name: .chrisChatCleared, object: chatId)
                    case "chat.read":
                        guard payload.userId == userId else { continue }
                        markChatReadLocally(chatId)
                    case "chat.removed":
                        guard payload.ownerId == userId else { continue }
                        applyRemoteConversationRemoval(
                            chatId,
                            cleared: payload.cleared == true,
                            clearedSeq: payload.clearedSeq,
                            hide: payload.hidden ?? true
                        )
                    case "friend.removed":
                        guard payload.ownerId == userId,
                              let removedId = payload.targetId,
                              !removedId.isEmpty else { continue }
                        applyFriendRemoved(userId: removedId)
                    default:
                        break
                    }
                }
                if page.sequence > cursor {
                    cursor = page.sequence
                    LocalPersistence.setSyncValue(String(cursor), for: key)
                }
                if !page.hasMore { break }
            }
        } catch {
            /* 保留旧游标，下次 ready / 回前台继续补。 */
        }
    }

    func loadChats() async {
        ensureHiddenChatTombstonesLoaded()
        await flushPendingChatVisibilitySync()
        ensureRelationshipEdgesLoaded()
        let epoch = accountEpoch
        let previousById = Dictionary(
            chats.map { ($0.id, $0) },
            uniquingKeysWith: { _, latest in latest }
        )
        let chatGeneration = beginChatSnapshot()
        let showInitialLoading = chats.isEmpty && !loadingChats
        if showInitialLoading { loadingChats = true }
        defer {
            if epoch == accountEpoch && showInitialLoading {
                loadingChats = false
            }
        }
        do {
            let fresh = try await API.shared.chats()
            guard let userId = me?.id, !userId.isEmpty, isCurrentAccount(epoch) else { return }
            guard acceptsChatSnapshot(chatGeneration) else { return }
            let merged = mergeServerChats(fresh)
            let suspiciousDrop = !chats.isEmpty
                && (merged.isEmpty || merged.count < max(1, chats.count / 2))
            if suspiciousDrop {
                suspiciousChatDropCount += 1
                if suspiciousChatDropCount < 2 {
                    loadError = nil
                    syncIconBadge()
                    return
                }
            } else {
                suspiciousChatDropCount = 0
            }

            if !AppState.sameChats(chats, merged) { chats = merged }
            LocalStore.saveChatList(chats, userId: userId)
            prefetchChatAvatars(merged)
            for row in merged {
                reconcileIncomingNotification(
                    previous: previousById[row.id],
                    current: row,
                    allowNewChat: false
                )
            }
            loadError = nil
        } catch {
            loadError = nil
        }
        syncIconBadge()
    }

    private func prefetchChatAvatars(_ rows: [Chat]) {
        avatarPrefetchTask?.cancel()
        var paths: [String] = []
        var seen = Set<String>()
        for row in rows.prefix(80) {
            let candidates = [row.avatar ?? ""]
                + Array((row.memberIds ?? []).prefix(4)).map {
                    contact(for: $0)?.avatarPath ?? ""
                }
            for path in candidates where !path.isEmpty && seen.insert(path).inserted {
                paths.append(path)
            }
        }
        guard !paths.isEmpty else { return }
        avatarPrefetchTask = Task.detached(priority: .utility) { [weak self] in
            var available = false
            for path in paths {
                if Task.isCancelled { return }
                let stablePath = ImageCacheKey.stablePath(path)
                let key = ImageCacheKey.avatar(path)
                if ImageStore.shared.get(key) != nil {
                    available = true
                    continue
                }
                if let disk = ImageStore.shared.diskRead(stablePath),
                   let image = await Task.detached(priority: .utility, operation: {
                       RemoteImage.downsampled(disk, maxSide: 150) ?? UIImage(data: disk)
                   }).value {
                    ImageStore.shared.put(key, image)
                    available = true
                    continue
                }
                guard let url = API.shared.assetURL(path),
                      let data = try? await API.shared.imageData(url) else { continue }
                guard !Task.isCancelled else { return }
                if let image = await Task.detached(priority: .utility, operation: {
                    RemoteImage.downsampled(data, maxSide: 150) ?? UIImage(data: data)
                }).value {
                    ImageStore.shared.put(key, image)
                    ImageStore.shared.diskWrite(stablePath, data)
                    available = true
                }
            }
            guard available, !Task.isCancelled, let self else { return }
            await MainActor.run {
                NotificationCenter.default.post(name: .chrisUIPrefsChanged, object: nil)
                self.syncIconBadge()
            }
        }
    }

    private func mergeServerChats(
        _ fresh: [Chat],
        preserveCurrentOrder: Bool = false
    ) -> [Chat] {
        let now = Date()
        for chat in fresh where locallyHiddenChats.contains(chat.id)
            && hiddenChatHasNewerActivity(chat) {
            revealChatLocally(chat.id)
        }
        Array(locallyReadAt.keys).forEach { id in
            if now.timeIntervalSince(locallyReadAt[id] ?? .distantPast) > 120 {
                locallyReadAt[id] = nil
            }
        }
        let visibleFresh = fresh.filter {
            !locallyHiddenChats.contains($0.id)
                && !isDismissedGroup($0)
                && !isDirectChatRemovedByRelationship($0)
        }
        var current: [String: Chat] = [:]
        for chat in chats { current[chat.id] = chat }
        var merged = visibleFresh.map { server -> Chat in
            let stamp = optimisticAt[server.id]
            if let stamp, now.timeIntervalSince(stamp) >= 86_400 {
                optimisticChats[server.id] = nil
                optimisticAt[server.id] = nil
            }
            guard let local = optimisticChats[server.id] ?? current[server.id] else {
                return applyingLocalGroupName(
                    to: applyAnnouncementOverlay(server, local: nil)
                )
            }
            var out = mergeServerChat(server, local: local)
            /* 阅读请求发出后，其他分片可能还会短暂返回同一条消息的未读快照。
               只压掉“最后一条完全相同”的旧计数；真正的新消息仍会正常亮红点。 */
            if let readAt = locallyReadAt[server.id],
               now.timeIntervalSince(readAt) < 120,
               local.unreadCount == 0,
               server.lastMessage?.id == local.lastMessage?.id {
                out = removeReadMentionMarker(from: out)
            }
            /* 实时消息先把未读数加上，随后 400ms 的列表刷新可能拿到尚未追上
               阅读游标的旧快照。短时间内必须保留本地较大的未读数，否则红点会闪一下消失。 */
            if let stamp, now.timeIntervalSince(stamp) < 90,
               local.unreadCount > out.unreadCount {
                let sameLast = !(server.lastMessage?.id ?? "").isEmpty
                    && server.lastMessage?.id == local.lastMessage?.id
                if !sameLast || now.timeIntervalSince(stamp) < 2 {
                    out.unread = local.unreadCount
                }
            }
            /* 同一末条消息稳定超过 2 秒后，以服务端计数为准。
               另一台设备已读时，本地乐观未读不能继续压住红点。 */
            if let stamp,
               now.timeIntervalSince(stamp) >= 2,
               !(server.lastMessage?.id ?? "").isEmpty,
               server.lastMessage?.id == local.lastMessage?.id,
               !hasUnresolvedMention(server: server, local: local) {
                optimisticChats[server.id] = nil
                optimisticAt[server.id] = nil
                out = mergeServerChat(server, local: local)
                out.unread = server.unread
                out.flagged = server.flagged
            }
            if let stamp = optimisticAt[server.id], now.timeIntervalSince(stamp) < 86_400,
               serverCaughtUp(server, local: local) {
                optimisticChats[server.id] = nil
                optimisticAt[server.id] = nil
                out = applyAnnouncementOverlay(server, local: local)
            }
            return applyingLocalGroupName(to: out)
        }

        if !preserveCurrentOrder {
            let freshIds = Set(visibleFresh.map(\.id))
            var staleOptimisticIds: [String] = []
            for (id, local) in optimisticChats where !freshIds.contains(id) {
                if isDismissedGroup(local) {
                    optimisticChats[id] = nil
                    optimisticAt[id] = nil
                    continue
                }
                if let stamp = optimisticAt[id],
                   now.timeIntervalSince(stamp) < 86_400 {
                    if local.unreadCount > 0 { merged.insert(local, at: 0) }
                } else {
                    staleOptimisticIds.append(id)
                }
            }
            for id in staleOptimisticIds {
                optimisticChats[id] = nil
                optimisticAt[id] = nil
            }
        }

        let nextById = Dictionary(
            merged.map { ($0.id, $0) },
            uniquingKeysWith: { _, latest in latest }
        )
        if preserveCurrentOrder {
            let currentIds = Set(chats.map(\.id))
            let additions = merged.filter { !currentIds.contains($0.id) }
            let updated = chats.map { nextById[$0.id] ?? $0 }
            return applyLocalRemarksToChats(additions + updated)
        }

        var byId: [String: Chat] = [:]
        for row in merged { byId[row.id] = row }
        var ordered: [Chat] = []
        var seen = Set<String>()
        for row in chats {
            if let next = byId[row.id], seen.insert(row.id).inserted {
                ordered.append(next)
            }
        }
        for row in merged where seen.insert(row.id).inserted {
            ordered.append(row)
        }
        let canonical = orderedChatsForList(
            ordered.isEmpty ? merged : ordered,
            serverBacked: true
        )
        pruneChatOrderCache(keeping: Set(canonical.map(\.id)))
        return applyLocalRemarksToChats(canonical)
    }

    /// 微信式会话排序：置顶区保持原顺序，普通会话按最新消息时间从新到旧。
    /// 列表数据在滚动期间由 NativeChatList 暂存，手指离开后才真正换位。
    private func orderedChatsForList(_ rows: [Chat],
                                     serverBacked: Bool = false) -> [Chat] {
        pinnedConversationState.bind(userId: me?.id ?? "")
        var resolvedRows = pinnedConversationState.applyingPending(
            to: rows,
            serverBacked: serverBacked
        )
        resolvedRows = pinnedConversationState.reconcilePinnedOrder(
            in: resolvedRows
        )
        let activity = stableChatListActivity(resolvedRows)
        let previousPosition = Dictionary(
            chats.enumerated().map { ($0.element.id, $0.offset) },
            uniquingKeysWith: { first, _ in first }
        )
        let pinned = pinnedConversationState.sortedPinned(
            resolvedRows.filter { $0.pinned == true }
        )
        let pinnedPersonal = pinned.filter { !$0.isOfficialConversation }
        let pinnedOfficial = pinned
            .filter(\.isOfficialConversation)
            .sorted {
                let left = stableOfficialListRank($0)
                let right = stableOfficialListRank($1)
                return left == right ? $0.id < $1.id : left < right
            }
        let normalRows = resolvedRows.filter { $0.pinned != true }
        let normalPersonal = normalRows
            .filter { !$0.isOfficialConversation }
            .sorted {
                let ta = activity[$0.id] ?? .distantPast
                let tb = activity[$1.id] ?? .distantPast
                if ta != tb { return ta > tb }
                let pa = previousPosition[$0.id] ?? Int.max
                let pb = previousPosition[$1.id] ?? Int.max
                if pa != pb { return pa < pb }
                return $0.id < $1.id
            }
        let normalOfficial = normalRows
            .filter(\.isOfficialConversation)
            .sorted {
                let left = stableOfficialListRank($0)
                let right = stableOfficialListRank($1)
                return left == right ? $0.id < $1.id : left < right
            }
        /* 官方号与普通会话分成两个稳定区：官方号只按固定身份排序，
           不再让后到的 botRank、新消息或刷新把整行上下换位。 */
        let canonical = pinnedPersonal
            + pinnedOfficial
            + normalPersonal
            + normalOfficial
        if chatHydrationPhase == .hydrating,
           serverBacked,
           !chats.isEmpty {
            return preservingCurrentChatOrder(canonical)
        }
        return canonical
    }

    /// A conversation's position changes only when its last message changes.
    /// Polling can briefly return an older or malformed updatedAt for the same
    /// message; carrying the previous activity date prevents that snapshot from
    /// moving an otherwise unchanged row. Equal activity keeps the order the
    /// user already sees instead of falling back to a random identifier sort.
    private func stableChatListActivity(_ rows: [Chat]) -> [String: Date] {
        var resolved: [String: Date] = [:]
        resolved.reserveCapacity(rows.count)
        for row in rows {
            let key = chatOrderMessageKey(row)
            if key == chatListOrderMessageKey[row.id],
               let previousDate = chatListOrderActivity[row.id] {
                resolved[row.id] = previousDate
            } else {
                let date = row.listActivityDate
                resolved[row.id] = date
                chatListOrderMessageKey[row.id] = key
                chatListOrderActivity[row.id] = date
            }
        }
        return resolved
    }

    /// Stable semantic identity for the row's latest message. The server may
    /// omit ids on legacy rows, so sequence or creation time is the fallback.
    private func chatOrderMessageKey(_ row: Chat) -> String {
        guard let message = row.lastMessage else { return "none" }
        let id = (message.id ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !id.isEmpty { return "id:" + id }
        if let seq = message.seq, seq > 0 { return "seq:\(seq)" }
        let created = (message.createdAt ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !created.isEmpty { return "at:" + created }
        return "none"
    }

    private func pruneChatOrderCache(keeping ids: Set<String>) {
        chatListOrderMessageKey = chatListOrderMessageKey.filter {
            ids.contains($0.key)
        }
        chatListOrderActivity = chatListOrderActivity.filter {
            ids.contains($0.key)
        }
    }

    private func preservingCurrentChatOrder(_ rows: [Chat]) -> [Chat] {
        let byId = Dictionary(
            rows.map { ($0.id, $0) },
            uniquingKeysWith: { _, latest in latest }
        )
        var ordered: [Chat] = []
        var seen = Set<String>()
        for chat in chats {
            guard let next = byId[chat.id], seen.insert(chat.id).inserted else {
                continue
            }
            ordered.append(next)
        }
        for chat in rows where seen.insert(chat.id).inserted {
            ordered.append(chat)
        }
        return ordered
    }

    private func stableOfficialListRank(_ chat: Chat) -> String {
        if chat.sysTeam == true { return "00:team" }
        switch (chat.bot ?? "").lowercased() {
        case "ai": return "10:ai"
        case "qqnews": return "20:news"
        case "kefu": return "30:support"
        default:
            return "40:" + (chat.stableOfficialIdentity ?? chat.id)
        }
    }

    private func mergeServerChat(_ server: Chat, local: Chat) -> Chat {
        var out = applyAnnouncementOverlay(server, local: local)
        guard let localLast = local.lastMessage else { return out }
        let sameMessage = !(server.lastMessage?.id ?? "").isEmpty
            && server.lastMessage?.id == localLast.id
        let serverNewer: Bool
        if let serverLast = server.lastMessage {
            serverNewer = (serverLast.createdAt ?? "") > (localLast.createdAt ?? "")
        } else {
            serverNewer = false
        }

        if sameMessage {
            if recallSummary(localLast),
               !recallSummary(server.lastMessage) {
                // 撤回请求成功后，会话快照仍可能短暂返回同一条消息的旧正文。
                // 已撤回摘要必须压住旧快照，直到服务端追上或出现新的末条消息。
                out.lastMessage = localLast
            } else if let serverLast = server.lastMessage {
                out.lastMessage = mergeSameMessageSummary(
                    server: serverLast,
                    local: localLast,
                    serverUnread: server.unreadCount,
                    localUnread: local.unreadCount
                )
            }
        } else if !serverNewer {
            out.lastMessage = localLast
        }

        if !serverNewer, local.unreadCount > out.unreadCount {
            out.unread = local.unreadCount
        }
        if !serverNewer {
            out.updatedAt = max(out.updatedAt ?? "", local.updatedAt ?? "")
        }
        return out
    }

    /// 同一末条消息下，服务端偶尔先返回没有 mention 标记的旧摘要。
    /// 在服务端追上未读状态前，本地 `@` 只能升级不能降级。
    private func mergeSameMessageSummary(server: LastMessage,
                                         local: LastMessage,
                                         serverUnread: Int,
                                         localUnread: Int) -> LastMessage {
        var out = server
        if (out.id ?? "").isEmpty { out.id = local.id }
        if (out.preview ?? "").isEmpty { out.preview = local.preview }
        if (out.senderId ?? "").isEmpty { out.senderId = local.senderId }
        if (out.senderName ?? "").isEmpty { out.senderName = local.senderName }
        if (out.kind ?? "").isEmpty { out.kind = local.kind }
        if (out.createdAt ?? "").isEmpty { out.createdAt = local.createdAt }
        if out.kind == "sticker" {
            if (out.sticker ?? "").isEmpty { out.sticker = local.sticker }
            let preview = (out.preview ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if preview.isEmpty || preview == "sticker"
                || preview == "[动画表情]" {
                out.preview = local.preview ?? "[动画表情]"
            }
        }

        let serverMentioned = serverUnread > 0 && out.mentionMe == true
        let localMentioned = localUnread > 0 && local.mentionMe == true
        if serverUnread == 0 {
            out.mentionMe = false
        } else if localMentioned && !serverMentioned {
            out.mentionMe = true
        }
        return out
    }

    private func hasPendingMention(_ chat: Chat) -> Bool {
        chat.unreadCount > 0 && chat.lastMessage?.mentionMe == true
    }

    private func hasUnresolvedMention(server: Chat, local: Chat) -> Bool {
        guard !(server.lastMessage?.id ?? "").isEmpty,
              server.lastMessage?.id == local.lastMessage?.id else { return false }
        return hasPendingMention(local)
            && server.unreadCount > 0
            && !hasPendingMention(server)
    }

    private func serverCaughtUp(_ server: Chat, local: Chat) -> Bool {
        guard let serverLast = server.lastMessage,
              let localLast = local.lastMessage else {
            return local.lastMessage == nil
        }
        if serverLast.id == localLast.id {
            if hasUnresolvedMention(server: server, local: local) {
                return false
            }
            if recallSummary(localLast), !recallSummary(serverLast) {
                return false
            }
            let serverHasPreview = !(serverLast.preview ?? "").isEmpty
            let localHasPreview = !(localLast.preview ?? "").isEmpty
            return server.unreadCount >= local.unreadCount
                && (serverHasPreview || !localHasPreview)
        }
        return (serverLast.createdAt ?? "") > (localLast.createdAt ?? "")
            && server.unreadCount >= local.unreadCount
    }

    private func recallSummary(_ message: LastMessage?) -> Bool {
        guard let raw = message?.preview?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty else { return false }
        let markers = [
            Tr("你撤回了一条消息"),
            Tr("对方撤回了一条消息"),
            Tr("[消息已撤回]")
        ]
        if markers.contains(raw) { return true }
        let groupAction = Tr("撤回了一条消息")
        return raw == groupAction || raw.hasSuffix(" " + groupAction)
    }

    /// 桌面角标以服务端总数为准；实时事件只修正这一个会话带来的差值。
    /// 不能把权威总数清空后再按当前列表重算，否则跨分片或列表被截断时数字会回跳。
    private func unreadContribution(_ chat: Chat?) -> Int {
        guard let chat, chat.muted != true else { return 0 }
        return max(0, chat.unreadCount)
    }

    private func adjustAuthoritativeUnread(from old: Chat?, to new: Chat?) {
        guard let current = authoritativeUnreadTotal else { return }
        let delta = unreadContribution(new) - unreadContribution(old)
        guard delta != 0 else { return }
        authoritativeUnreadTotal = min(999, max(0, current + delta))
    }

    func markChatReadLocally(_ chatId: String) {
        invalidateChatSnapshots()
        LocalNotify.clearChat(chatId)
        optimisticChats[chatId] = nil
        optimisticAt[chatId] = nil
        locallyReadAt[chatId] = Date()
        if let i = chats.firstIndex(where: { $0.id == chatId }) {
            let before = chats[i]
            let after = removeReadMentionMarker(from: before)
            if before != after {
                chats[i] = after
                adjustAuthoritativeUnread(from: before, to: after)
            }
        }
        syncIconBadge()
    }

    private func removeReadMentionMarker(from source: Chat) -> Chat {
        var row = source
        row.unread = 0
        row.flagged = false
        if var last = row.lastMessage {
            last.mentionMe = false
            var preview = last.preview ?? ""
            for prefix in ["[有人@我]", "[Mentioned you]", "[Упомянули вас]"] {
                guard preview.hasPrefix(prefix) else { continue }
                preview = String(preview.dropFirst(prefix.count))
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
            last.preview = preview
            row.lastMessage = last
        }
        return row
    }

    private func isDismissedGroup(_ chat: Chat) -> Bool {
        terminatedGroupIds.contains(chat.id)
            || chat.dismissed == true
            || (chat.type == "group"
            && ((chat.memberIds ?? []).isEmpty || chat.memberCount == 0)
            )
    }

    private func isDirectChatRemovedByRelationship(_ chat: Chat) -> Bool {
        guard (chat.type ?? "direct") == "direct" else { return false }
        return (chat.memberIds ?? []).contains {
            relationshipEdges[$0]?.friendState == "deleted"
        }
    }

    func setChatUnreadLocally(_ chatId: String, unread: Int?, flagged: Bool?) {
        invalidateChatSnapshots()
        guard let index = chats.firstIndex(where: { $0.id == chatId }) else { return }
        let before = chats[index]
        if (unread ?? 0) > 0 || flagged == true {
            locallyReadAt[chatId] = nil
        }
        chats[index].unread = unread
        chats[index].flagged = flagged
        adjustAuthoritativeUnread(from: before, to: chats[index])
        syncIconBadge()
    }

    func dropOptimisticSummary(_ chatId: String) {
        optimisticChats[chatId] = nil
        optimisticAt[chatId] = nil
    }

    func applyRecallSummaryLocally(_ chatId: String, messageId: String) {
        guard !chatId.isEmpty, !messageId.isEmpty else { return }
        invalidateChatSnapshots()
        prefetched[chatId] = nil
        optimisticChats[chatId] = nil
        optimisticAt[chatId] = nil

        guard let index = chats.firstIndex(where: { $0.id == chatId }) else { return }
        var row = chats[index]
        guard row.lastMessage?.id == messageId,
              var last = row.lastMessage else { return }

        if last.senderId == me?.id {
            last.preview = Tr("你撤回了一条消息")
        } else if row.type == "group" {
            let sender = (last.senderName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let action = Tr("撤回了一条消息")
            last.preview = sender.isEmpty ? action : sender + " " + action
        } else {
            last.preview = Tr("对方撤回了一条消息")
        }
        row.lastMessage = last
        chats[index] = row
        if let userId = me?.id, !userId.isEmpty {
            LocalStore.saveChatList(chats, userId: userId)
        }
    }

    func hideChatLocally(_ chatId: String,
                         operation: String? = nil,
                         clearThrough: Int? = nil) {
        ensureHiddenChatTombstonesLoaded()
        invalidateChatSnapshots()
        let hidden = chats.first(where: { $0.id == chatId })
        let isDelete = operation == "delete"
        locallyHiddenChats.insert(chatId)
        locallyHiddenAt[chatId] = Date()
        locallyHiddenLastMessage[chatId] = hidden?.lastMessage?.id ?? ""
        locallyHiddenLastMessageAt[chatId] = TimeFmt.date(
            hidden?.lastMessage?.createdAt ?? hidden?.updatedAt ?? ""
        )
        if let seq = hidden?.lastMessage?.seq {
            locallyHiddenLastMessageSeq[chatId] = max(0, seq)
        } else {
            locallyHiddenLastMessageSeq.removeValue(forKey: chatId)
        }
        if isDelete {
            locallyHiddenUnread[chatId] = 0
            if let clearThrough {
                locallyHiddenClearThrough[chatId] = max(0, clearThrough)
            } else if hidden?.lastMessage == nil {
                locallyHiddenClearThrough[chatId] = 0
            } else {
                locallyHiddenClearThrough.removeValue(forKey: chatId)
            }
        } else {
            locallyHiddenUnread[chatId] = hidden?.muted == true
                ? 0
                : max(0, hidden?.unreadCount ?? 0)
            locallyHiddenClearThrough.removeValue(forKey: chatId)
        }
        if let operation, !operation.isEmpty {
            hiddenChatOperations[chatId] = operation
        }
        optimisticChats[chatId] = nil
        optimisticAt[chatId] = nil
        chats.removeAll { $0.id == chatId }
        adjustAuthoritativeUnread(from: hidden, to: nil)
        syncIconBadge()
        persistHiddenChatTombstones()
    }

    func chatVisibilityThrough(_ chat: Chat) -> Int? {
        guard let last = chat.lastMessage else { return 0 }
        return last.seq
    }

    /// 微信“删除”的唯一本地入口：按当前最后序号做截止点，清空本地记录，
    /// 再进入可重试的服务端同步；不能把操作后到达的新消息一起删掉。
    @discardableResult
    func beginChatDeletionLocally(_ chat: Chat) -> Int? {
        let through = chatVisibilityThrough(chat)
        hideChatLocally(
            chat.id,
            operation: "delete",
            clearThrough: through
        )
        forgetChatHistory(chat.id)
        dropOptimisticSummary(chat.id)
        return through
    }

    /// Server removal is stronger than a local hide: no surface may keep a
    /// stale conversation alive after a member leaves or a group is dismissed.
    func removeChatLocally(_ chatId: String, operation: String? = nil) {
        hideChatLocally(chatId, operation: operation)
        if operation == nil {
            markChatVisibilitySynced(chatId)
        }
        locallyHiddenChats.insert(chatId)
        closeChatSurfaces(chatId)
    }

    func applyRemoteConversationRemoval(_ chatId: String,
                                        cleared: Bool,
                                        clearedSeq: Int?,
                                        hide: Bool = true) {
        if hide {
            hideChatLocally(
                chatId,
                clearThrough: cleared ? max(0, clearedSeq ?? 0) : nil
            )
        } else {
            revealChatLocally(chatId)
            markChatVisibilitySynced(chatId)
        }
        if cleared {
            if hide {
                locallyHiddenUnread[chatId] = 0
                locallyHiddenClearThrough[chatId] = max(
                    0,
                    clearedSeq ?? locallyHiddenLastMessageSeq[chatId] ?? 0
                )
            }
            forgetChatHistory(chatId, notify: false)
            if hide {
                persistHiddenChatTombstones()
            }
            NotificationCenter.default.post(
                name: .chrisChatCleared,
                object: chatId
            )
        }
        if hide {
            markChatVisibilitySynced(chatId)
            closeChatSurfaces(chatId)
        }
    }

    private func closeChatSurfaces(_ chatId: String) {
        if openChat?.id == chatId {
            openChat = nil
        }
        if floatingChat?.id == chatId {
            floatingChat = nil
            floatingChatExpanded = true
        }
        if pendingPushChatId == chatId {
            pendingPushChatId = nil
        }
        NotificationCenter.default.post(
            name: .chrisChatUnavailable,
            object: chatId,
            userInfo: ["clearPending": true]
        )
    }

    func terminateGroupLocally(_ chatId: String, operation: String? = nil) {
        terminatedGroupIds.insert(chatId)
        removeChatLocally(chatId, operation: operation)
    }

    func revealChatLocally(_ chatId: String) {
        let pendingOperation = hiddenChatOperations[chatId]
        if pendingOperation != "delete" {
            terminatedGroupIds.remove(chatId)
        }
        locallyHiddenChats.remove(chatId)
        locallyHiddenLastMessage.removeValue(forKey: chatId)
        locallyHiddenLastMessageAt.removeValue(forKey: chatId)
        locallyHiddenLastMessageSeq.removeValue(forKey: chatId)
        locallyHiddenUnread.removeValue(forKey: chatId)
        if pendingOperation != "delete" {
            locallyHiddenAt.removeValue(forKey: chatId)
            locallyHiddenClearThrough.removeValue(forKey: chatId)
            hiddenChatOperations.removeValue(forKey: chatId)
        }
        persistHiddenChatTombstones()
    }

    func markChatVisibilitySynced(_ chatId: String) {
        guard hiddenChatOperations.removeValue(forKey: chatId) != nil else {
            return
        }
        if !locallyHiddenChats.contains(chatId) {
            locallyHiddenAt.removeValue(forKey: chatId)
            locallyHiddenLastMessage.removeValue(forKey: chatId)
            locallyHiddenLastMessageAt.removeValue(forKey: chatId)
            locallyHiddenLastMessageSeq.removeValue(forKey: chatId)
            locallyHiddenClearThrough.removeValue(forKey: chatId)
            locallyHiddenUnread.removeValue(forKey: chatId)
        }
        persistHiddenChatTombstones()
    }

    private func ensureHiddenChatTombstonesLoaded() {
        guard let userId = me?.id, !userId.isEmpty else { return }
        guard hiddenTombstoneOwner != userId else { return }
        locallyHiddenChats.removeAll()
        locallyHiddenAt.removeAll()
        locallyHiddenLastMessage.removeAll()
        locallyHiddenLastMessageAt.removeAll()
        locallyHiddenLastMessageSeq.removeAll()
        locallyHiddenClearThrough.removeAll()
        locallyHiddenUnread.removeAll()
        hiddenChatOperations.removeAll()
        restoreHiddenChatTombstones(userId: userId)
    }

    private func restoreHiddenChatTombstones(userId: String) {
        guard !userId.isEmpty else { return }
        hiddenTombstoneOwner = userId
        let key = "chris.hiddenChats.v1." + userId
        guard let data = UserDefaults.standard.data(forKey: key),
              let rows = try? JSONDecoder().decode(
                [HiddenChatTombstone].self,
                from: data
              ) else { return }
        for row in rows where !row.id.isEmpty {
            locallyHiddenAt[row.id] = row.hiddenAt
            locallyHiddenLastMessage[row.id] = row.lastMessageID
            if let at = row.lastMessageAt {
                locallyHiddenLastMessageAt[row.id] = at
            }
            if let seq = row.lastMessageSeq {
                locallyHiddenLastMessageSeq[row.id] = max(0, seq)
            }
            if let through = row.clearThrough {
                locallyHiddenClearThrough[row.id] = max(0, through)
            }
            locallyHiddenUnread[row.id] = max(0, row.unread)
            if row.visible != true {
                locallyHiddenChats.insert(row.id)
            }
            if let operation = row.operation, !operation.isEmpty {
                hiddenChatOperations[row.id] = operation
            }
            if row.terminal == true {
                terminatedGroupIds.insert(row.id)
            } else {
                terminatedGroupIds.remove(row.id)
            }
        }
    }

    private func persistHiddenChatTombstones() {
        guard !hiddenTombstoneOwner.isEmpty else { return }
        let durableIDs = locallyHiddenChats
            .union(hiddenChatOperations.keys)
            .sorted()
            .prefix(2_000)
        let rows = durableIDs.compactMap {
            id -> HiddenChatTombstone? in
            guard let hiddenAt = locallyHiddenAt[id] else { return nil }
            return HiddenChatTombstone(
                id: id,
                hiddenAt: hiddenAt,
                lastMessageID: locallyHiddenLastMessage[id] ?? "",
                lastMessageAt: locallyHiddenLastMessageAt[id],
                lastMessageSeq: locallyHiddenLastMessageSeq[id],
                clearThrough: locallyHiddenClearThrough[id],
                unread: max(0, locallyHiddenUnread[id] ?? 0),
                terminal: terminatedGroupIds.contains(id),
                operation: hiddenChatOperations[id],
                visible: locallyHiddenChats.contains(id) ? nil : true
            )
        }
        let key = "chris.hiddenChats.v1." + hiddenTombstoneOwner
        if rows.isEmpty {
            UserDefaults.standard.removeObject(forKey: key)
        } else if let data = try? JSONEncoder().encode(Array(rows)) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func flushPendingChatVisibilitySync() async {
        ensureHiddenChatTombstonesLoaded()
        guard !pendingChatVisibilitySync,
              !hiddenChatOperations.isEmpty else { return }
        pendingChatVisibilitySync = true
        defer { pendingChatVisibilitySync = false }
        let epoch = accountEpoch
        let pending = hiddenChatOperations
        for (chatId, operation) in pending {
            guard isCurrentAccount(epoch) else { return }
            let error: String?
            if operation == "delete" {
                error = await API.shared.deleteChat(
                    chatId: chatId,
                    through: locallyHiddenClearThrough[chatId]
                )
            } else if operation == "dismiss" {
                error = await API.shared.dismissGroup(chatId: chatId)
            } else if operation == "leave" {
                error = await API.shared.leaveGroup(chatId: chatId)
            } else {
                error = await API.shared.hideChat(
                    chatId: chatId,
                    through: locallyHiddenLastMessageSeq[chatId]
                )
            }
            if error == nil {
                markChatVisibilitySynced(chatId)
            }
        }
    }

    private func hiddenChatHasNewerActivity(_ chat: Chat) -> Bool {
        guard locallyHiddenChats.contains(chat.id) else { return false }
        let previousSeq = locallyHiddenLastMessageSeq[chat.id]
        let nextSeq = chat.lastMessage?.seq
        if let previousSeq, let nextSeq,
           previousSeq > 0 || nextSeq > 0 {
            return nextSeq > previousSeq
        }
        let previousID = locallyHiddenLastMessage[chat.id] ?? ""
        let nextID = chat.lastMessage?.id ?? ""
        guard !nextID.isEmpty else { return false }
        if nextID == previousID { return false }
        let previousAt = locallyHiddenLastMessageAt[chat.id]
            ?? locallyHiddenAt[chat.id]
            ?? .distantPast
        guard let raw = chat.lastMessage?.createdAt ?? chat.updatedAt,
              let nextAt = TimeFmt.date(raw) else {
            return nextID != previousID
        }
        return nextAt >= previousAt
    }

    /// 从联系人发出第一条消息时，服务端会话摘要可能比消息接口晚一拍。
    /// 先在本地补上会话，列表才不会短暂或长期漏掉新聊天。
    func ensureChatVisible(_ chat: Chat, latest: Message? = nil) {
        ensureHiddenChatTombstonesLoaded()
        guard let myId = me?.id, !myId.isEmpty else { return }
        invalidateChatSnapshots()
        guard !isDismissedGroup(chat) else {
            removeChatLocally(chat.id)
            return
        }
        if let members = chat.memberIds, !members.isEmpty, !members.contains(myId) {
            return
        }
        if locallyHiddenChats.contains(chat.id) {
            let hiddenMessageID = locallyHiddenLastMessage[chat.id] ?? ""
            let nextMessageID = latest?.id
                ?? chat.lastMessage?.id
                ?? ""
            let hasExplicitNewMessage = !nextMessageID.isEmpty
                && nextMessageID != hiddenMessageID
            guard hasExplicitNewMessage
                    || hiddenChatHasNewerActivity(chat) else {
                optimisticChats[chat.id] = nil
                optimisticAt[chat.id] = nil
                chats.removeAll { $0.id == chat.id }
                return
            }
        }
        revealChatLocally(chat.id)
        let before = chats.first(where: { $0.id == chat.id })
        var row = before ?? chat
        var advancedSummary = false
        if let latest {
            let candidateAt = latest.createdAt ?? ""
            let currentAt = row.lastMessage?.createdAt ?? ""
            let isSameMessage = row.lastMessage?.id == latest.id
            let shouldAdvance = row.lastMessage == nil
                || candidateAt > currentAt
                || (candidateAt == currentAt && !isSameMessage)
            if shouldAdvance {
                row.lastMessage = LastMessage(
                    id: latest.id,
                    seq: latest.seq,
                    senderId: latest.senderId,
                    senderName: latest.senderName,
                    kind: latest.kind,
                    preview: previewText(for: latest),
                    sticker: latest.kindName == "sticker"
                        ? imageRefPath(latest.body) : nil,
                    createdAt: latest.createdAt,
                    mentionMe: false
                )
                row.updatedAt = latest.createdAt ?? row.updatedAt
                advancedSummary = true
            }
        }
        row.unread = 0
        if advancedSummary {
            // A pending preview was written on tap. Only a non-regressing
            // candidate may replace that optimistic list row.
            optimisticChats[chat.id] = row
            optimisticAt[chat.id] = Date()
        }
        if let index = chats.firstIndex(where: { $0.id == chat.id }) {
            chats[index] = row
        } else {
            chats.append(row)
        }
        chats = orderedChatsForList(chats)
        adjustAuthoritativeUnread(from: before, to: row)
        if let userId = me?.id, !userId.isEmpty {
            LocalStore.saveChatList(chats, userId: userId)
        }
        syncIconBadge()
    }

    /// 搜索、名片等“主动点进会话”入口：先补齐本地删除截止点，
    /// 再只恢复当前账号在服务端的隐藏状态，最后才提交页面跳转。
    func prepareChatForExplicitOpen(_ chat: Chat) async {
        await flushPendingChatVisibilitySync()
        let shown = await API.shared.showChat(chatId: chat.id) ?? chat
        revealChatLocally(shown.id)
        ensureChatVisible(shown)
    }

    /// The composer shows its pending bubble immediately. Mirror that same
    /// pending row into the conversation list so backing out before the send
    /// acknowledgement cannot leave the previous message in the list preview.
    func previewOutgoingMessage(_ chat: Chat,
                                clientId: String,
                                kind: String,
                                content: String,
                                mentions: [String] = []) {
        guard let myId = me?.id, !myId.isEmpty else { return }
        let now = TimeFmt.isoFrac.string(from: Date())
        let pending = Message(
            id: "pending-" + clientId,
            clientId: clientId,
            chatId: chat.id,
            senderId: myId,
            kind: kind,
            content: content,
            createdAt: now,
            senderName: me?.name,
            mentions: mentions
        )
        ensureChatVisible(chat, latest: pending)
    }

    func noteFriendRequestSent(_ user: User, note: String) {
        var row = user
        row.requestMessage = note
        localOutgoingFriendRequests.removeAll { $0.id == user.id }
        localOutgoingFriendRequests.insert(row, at: 0)
    }

    private func previewText(for message: Message) -> String {
        Self.localMessagePreview(message)
    }

    @discardableResult
    func beginPinnedTransition(chatId: String,
                               pinned: Bool) -> PinnedPinOperation? {
        guard let i = chats.firstIndex(where: { $0.id == chatId }) else {
            return nil
        }
        pinnedConversationState.bind(userId: me?.id ?? "")
        let previous = chats[i].pinned == true
        guard let operation = pinnedConversationState.begin(
            chatId: chatId,
            desiredPinned: pinned,
            previousPinned: previous
        ) else { return nil }
        chats[i].pinned = pinned
        chats = orderedChatsForList(chats)
        persistCurrentChatList()
        return operation
    }

    @discardableResult
    func finishPinnedTransition(_ operation: PinnedPinOperation,
                                chatId: String,
                                serverPinned: Bool?,
                                serverRevision: Int?) -> Bool? {
        guard let finalPinned = pinnedConversationState.settle(
            operation,
            chatId: chatId,
            serverPinned: serverPinned,
            serverRevision: serverRevision
        ) else { return nil }
        if let i = chats.firstIndex(where: { $0.id == chatId }) {
            chats[i].pinned = finalPinned
            chats = orderedChatsForList(chats)
            persistCurrentChatList()
        }
        return finalPinned
    }

    @discardableResult
    func beginGroupNameChange(
        chatId: String,
        name: String
    ) -> GroupNameOperation? {
        let next = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !next.isEmpty,
              let index = chats.firstIndex(where: { $0.id == chatId }) else {
            return nil
        }
        groupNameState.bind(userId: me?.id ?? "")
        guard let operation = groupNameState.begin(
            chatId: chatId,
            previousName: chats[index].name,
            desiredName: next
        ) else { return nil }

        var updated = chats
        updated[index].title = operation.desiredName
        chats = updated
        if var cached = optimisticChats[chatId] {
            cached.title = operation.desiredName
            optimisticChats[chatId] = cached
        }
        updateActiveGroupNotificationName(
            chatId: chatId,
            name: operation.desiredName
        )
        syncRenamedGroupSnapshots(
            chatId: chatId,
            name: operation.desiredName
        )
        persistCurrentChatList()
        return operation
    }

    @discardableResult
    func finishGroupNameChange(
        _ operation: GroupNameOperation,
        serverName: String?
    ) -> GroupNameSettlement? {
        guard let settlement = groupNameState.settle(
            operation,
            serverName: serverName
        ) else { return nil }
        if let index = chats.firstIndex(where: {
            $0.id == operation.chatId
        }) {
            var updated = chats
            updated[index].title = settlement.name
            chats = updated
        }
        if var cached = optimisticChats[operation.chatId] {
            cached.title = settlement.name
            optimisticChats[operation.chatId] = cached
        }
        updateActiveGroupNotificationName(
            chatId: operation.chatId,
            name: settlement.name
        )
        syncRenamedGroupSnapshots(
            chatId: operation.chatId,
            name: settlement.name
        )
        persistCurrentChatList()
        return settlement
    }

    private func applyingLocalGroupName(to chat: Chat) -> Chat {
        groupNameState.bind(userId: me?.id ?? "")
        guard let name = groupNameState.protectedName(
            chatId: chat.id,
            serverName: chat.title ?? ""
        ), (chat.title ?? "") != name else { return chat }
        var out = chat
        out.title = name
        return out
    }

    private func updateActiveGroupNotificationName(
        chatId: String,
        name: String
    ) {
        guard let note = inAppGroupNotification,
              note.chatId == chatId,
              note.groupName != name else { return }
        inAppGroupNotification = note.replacingGroupName(name)
    }

    private func syncRenamedGroupSnapshots(
        chatId: String,
        name: String
    ) {
        if var live = openChat, live.id == chatId,
           live.title != name {
            live.title = name
            openChat = live
        }
        if var pip = floatingChat, pip.id == chatId,
           pip.title != name {
            pip.title = name
            floatingChat = pip
        }
        CallCenter.shared.replaceGroupTitle(
            chatId: chatId,
            name: name
        )
    }

    private func persistCurrentChatList() {
        guard let userId = me?.id, !userId.isEmpty else { return }
        LocalStore.saveChatList(chats, userId: userId)
    }

    func applyChatAnnouncementLocally(chatId: String, announce: String) {
        let value = announce.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.isEmpty {
            deletedGroupAnnouncements.insert(chatId)
        } else {
            deletedGroupAnnouncements.remove(chatId)
        }
        persistDeletedGroupAnnouncements()
        let previous = pendingAnnouncementMutations[chatId]
        pendingAnnouncementMutations[chatId] = PendingAnnouncementMutation(
            value: value,
            announcementId: previous?.value == value
                ? previous?.announcementId
                : nil,
            startedAt: Date()
        )
        guard let index = chats.firstIndex(where: { $0.id == chatId }) else {
            return
        }
        chats[index].announce = value
        if var cached = optimisticChats[chatId] {
            cached.announce = value
            cached.announces = chats[index].announces
            optimisticChats[chatId] = cached
        }
        if let userId = me?.id, !userId.isEmpty {
            LocalStore.saveChatList(chats, userId: userId)
        }
    }

    func recordChatAnnouncementLocally(chatId: String,
                                       announcement: ChatAnnouncement) {
        let text = announcement.text.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !text.isEmpty,
              let index = chats.firstIndex(where: { $0.id == chatId }) else {
            return
        }
        var records = chats[index].announces ?? []
        records.removeAll {
            $0.id == announcement.id || $0.text == text
        }
        records.insert(announcement, at: 0)
        if records.count > 100 {
            records = Array(records.prefix(100))
        }
        chats[index].announces = records
        if var cached = optimisticChats[chatId] {
            cached.announce = chats[index].announce
            cached.announces = records
            optimisticChats[chatId] = cached
        }
        if var pending = pendingAnnouncementMutations[chatId],
           pending.value == text {
            pending.announcementId = announcement.id
            pendingAnnouncementMutations[chatId] = pending
        }
        if let userId = me?.id, !userId.isEmpty {
            LocalStore.saveChatList(chats, userId: userId)
        }
    }

    func effectiveGroupAnnouncement(chatId: String,
                                    fallback: String? = nil) -> String {
        if deletedGroupAnnouncements.contains(chatId) { return "" }
        if let live = chats.first(where: { $0.id == chatId })?.announce {
            return live.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return (fallback ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func reconcileGroupAnnouncement(chatId: String,
                                            announce: String) {
        let value = announce.trimmingCharacters(in: .whitespacesAndNewlines)
        if let pending = pendingAnnouncementMutations[chatId] {
            if value != pending.value,
               Date().timeIntervalSince(pending.startedAt) <= 20 {
                return
            }
            pendingAnnouncementMutations[chatId] = nil
        }
        if value.isEmpty {
            deletedGroupAnnouncements.insert(chatId)
        } else {
            deletedGroupAnnouncements.remove(chatId)
        }
        persistDeletedGroupAnnouncements()
    }

    /// A confirmed local publish/delete must not be overwritten by a list or
    /// realtime snapshot from a shard that has not observed the write yet.
    private func applyAnnouncementOverlay(_ server: Chat,
                                          local: Chat?) -> Chat {
        var out = server
        guard let pending = pendingAnnouncementMutations[server.id] else {
            return out
        }
        let serverValue = (server.announce ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let serverHasRecord = pending.announcementId.map { recordId in
            (server.announces ?? []).contains(where: { $0.id == recordId })
        } ?? false
        let caughtUp = (pending.announcementId != nil && serverHasRecord)
            || serverValue == pending.value
        if caughtUp || Date().timeIntervalSince(pending.startedAt) > 20 {
            pendingAnnouncementMutations[server.id] = nil
            return out
        }
        out.announce = pending.value
        if let local, !pending.value.isEmpty {
            out.announces = local.announces ?? out.announces
        }
        return out
    }

    private func persistDeletedGroupAnnouncements() {
        UserDefaults.standard.set(
            Array(deletedGroupAnnouncements),
            forKey: Self.deletedGroupAnnouncementsKey
        )
    }

    func applyGroupMemberRemovalLocally(chatId: String, userId: String) {
        guard let index = chats.firstIndex(where: { $0.id == chatId }) else {
            return
        }
        var updated = chats[index]
        let before = updated.memberIds ?? []
        updated.memberIds = before.filter { $0 != userId }
        updated.onlineMemberIds = updated.onlineMemberIds?.filter {
            $0 != userId
        }
        if updated.memberIds?.count != before.count
            || (updated.memberCount ?? 0) > 0 {
            updated.memberCount = max(
                0,
                (updated.memberCount ?? before.count) - 1
            )
        }
        chats[index] = updated
        if openChat?.id == chatId {
            openChat = updated
        }
        if floatingChat?.id == chatId {
            floatingChat = updated
        }
        if let currentUserId = me?.id, !currentUserId.isEmpty {
            LocalStore.saveChatList(chats, userId: currentUserId)
        }
    }

    func applyMutedLocally(chatId: String, muted: Bool) {
        guard let i = chats.firstIndex(where: { $0.id == chatId }) else { return }
        let before = chats[i]
        chats[i].muted = muted
        adjustAuthoritativeUnread(from: before, to: chats[i])
        syncIconBadge()
    }

    func applyMuteAllLocally(chatId: String, on: Bool) {
        guard let i = chats.firstIndex(where: { $0.id == chatId }) else { return }
        chats[i].muteAll = on
        if let userId = me?.id, !userId.isEmpty {
            LocalStore.saveChatList(chats, userId: userId)
        }
    }

    func applyFriendRemarkLocally(userId: String, displayName: String, remark: String? = nil) {
        let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        var remarks = localFriendRemarkMap
        let stored = (remark ?? name).trimmingCharacters(in: .whitespacesAndNewlines)
        if stored.isEmpty {
            remarks.removeValue(forKey: userId)
        } else {
            remarks[userId] = stored
        }
        UserDefaults.standard.set(remarks, forKey: localFriendRemarksKey)
        for i in contacts.indices where contacts[i].id == userId {
            if (contacts[i].realNickname ?? "").isEmpty {
                contacts[i].realNickname = contacts[i].nickname
            }
            contacts[i].nickname = name
            contacts[i].remark = remark ?? name
        }
        for i in chats.indices where (chats[i].type ?? "direct") == "direct"
            && chats[i].memberIds?.contains(userId) == true {
            chats[i].title = name
        }
    }

    private var localFriendRemarksKey: String {
        "chris.localFriendRemarks.v1." + (me?.id ?? "guest")
    }

    private var localFriendRemarkMap: [String: String] {
        let raw = UserDefaults.standard.dictionary(forKey: localFriendRemarksKey) ?? [:]
        return raw.reduce(into: [:]) { out, pair in
            if let value = pair.value as? String, !value.isEmpty { out[pair.key] = value }
        }
    }

    private func applyLocalRemarksToContacts(_ users: [User]) -> [User] {
        let remarks = localFriendRemarkMap
        guard !remarks.isEmpty else { return users }
        return users.map { user in
            guard let remark = remarks[user.id], !remark.isEmpty else { return user }
            var out = user
            if (out.realNickname ?? "").isEmpty { out.realNickname = out.nickname }
            out.remark = remark
            out.nickname = remark
            return out
        }
    }

    private func applyLocalRemarksToChats(_ rows: [Chat]) -> [Chat] {
        let remarks = localFriendRemarkMap
        guard !remarks.isEmpty else { return rows }
        return rows.map { chat in
            guard (chat.type ?? "direct") == "direct" else { return chat }
            guard let peer = (chat.memberIds ?? []).first(where: { remarks[$0] != nil }),
                  let remark = remarks[peer] else { return chat }
            var out = chat
            out.title = remark
            return out
        }
    }

    func applyFriendAccepted(_ user: User) {
        updateRelationshipEdge(
            peerId: user.id,
            friendState: "accepted",
            blockState: nil
        )
        var merged = user
        merged.relation = "friend"
        merged.block = relationshipEdges[user.id]?.blockState == "blocked"
        if let index = contacts.firstIndex(where: { $0.id == user.id }) {
            let old = contacts[index]
            merged.avatar = merged.avatar ?? old.avatar
            merged.nickname = merged.nickname ?? old.nickname
            merged.realNickname = merged.realNickname ?? old.realNickname
            merged.remark = merged.remark ?? old.remark
            contacts[index] = applyLocalRemarksToContacts([merged]).first ?? merged
        } else {
            contacts.append(applyLocalRemarksToContacts([merged]).first ?? merged)
        }
    }

    func applyFriendRemoved(userId: String) {
        guard !userId.isEmpty else { return }
        updateRelationshipEdge(
            peerId: userId,
            friendState: "deleted",
            blockState: nil
        )
        if let edge = relationshipEdges[userId] {
            applyRelationshipSideEffects(peerId: userId, edge: edge)
        }
    }

    func applyFriendBlocked(userId: String,
                            blocked: Bool,
                            persist: Bool = true) {
        guard !userId.isEmpty else { return }
        let wasBlocked = isFriendBlocked(userId)
        updateRelationshipEdge(
            peerId: userId,
            friendState: nil,
            blockState: blocked ? "blocked" : "normal",
            persist: persist
        )
        if let index = contacts.firstIndex(where: { $0.id == userId }) {
            contacts[index].block = blocked
        }
        if wasBlocked != blocked {
            contactVisualRevision &+= 1
        }
    }

    func isFriendBlocked(_ userId: String) -> Bool {
        guard !userId.isEmpty else { return false }
        ensureRelationshipEdgesLoaded()
        return relationshipEdges[userId]?.blockState == "blocked"
    }

    func isFriendRemoved(_ userId: String) -> Bool {
        guard !userId.isEmpty else { return false }
        ensureRelationshipEdgesLoaded()
        return relationshipEdges[userId]?.friendState == "deleted"
    }

    private func ensureRelationshipEdgesLoaded() {
        guard let userId = me?.id, !userId.isEmpty else { return }
        guard relationshipStateOwner != userId else { return }
        relationshipEdges.removeAll()
        restoreRelationshipEdges(userId: userId)
    }

    private func restoreRelationshipEdges(userId: String) {
        guard !userId.isEmpty else { return }
        relationshipStateOwner = userId
        let key = "chris.relationshipEdges.v1." + userId
        guard let data = UserDefaults.standard.data(forKey: key),
              let rows = try? JSONDecoder().decode(
                [String: RelationshipEdge].self,
                from: data
              )
        else { return }
        relationshipEdges = rows.filter { !$0.key.isEmpty }
        for index in contacts.indices {
            let id = contacts[index].id
            if let edge = relationshipEdges[id] {
                contacts[index].block = edge.blockState == "blocked"
            }
        }
    }

    private func persistRelationshipEdges() {
        guard !relationshipStateOwner.isEmpty else { return }
        let key = "chris.relationshipEdges.v1." + relationshipStateOwner
        if relationshipEdges.isEmpty {
            UserDefaults.standard.removeObject(forKey: key)
        } else if let data = try? JSONEncoder().encode(relationshipEdges) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func updateRelationshipEdge(
        peerId: String,
        friendState: String?,
        blockState: String?,
        persist: Bool = true
    ) {
        guard !peerId.isEmpty, let ownerId = me?.id, !ownerId.isEmpty else {
            return
        }
        ensureRelationshipEdgesLoaded()
        var edge = relationshipEdges[peerId] ?? RelationshipEdge()
        edge.ownerId = ownerId
        edge.peerId = peerId
        if let friendState, !friendState.isEmpty {
            edge.friendState = friendState
        }
        if let blockState, !blockState.isEmpty {
            edge.blockState = blockState
        }
        edge.updatedAt = ISO8601DateFormatter().string(from: Date())
        relationshipEdges[peerId] = edge
        if persist { persistRelationshipEdges() }
    }

    private func applyRelationshipSideEffects(
        peerId: String,
        edge: RelationshipEdge
    ) {
        guard !peerId.isEmpty else { return }
        let blocked = edge.blockState == "blocked"
        if let index = contacts.firstIndex(where: { $0.id == peerId }) {
            if contacts[index].block != blocked {
                contacts[index].block = blocked
                contactVisualRevision &+= 1
            }
        }
        guard edge.friendState == "deleted" else { return }
        contacts.removeAll { $0.id == peerId }
        let removed = chats.filter {
            ($0.type ?? "direct") == "direct"
                && ($0.memberIds ?? []).contains(peerId)
        }
        for chat in removed {
            hideChatLocally(chat.id)
        }
    }

    func applyProfileUpdate(_ user: User) {
        guard let index = contacts.firstIndex(where: { $0.id == user.id }) else { return }
        let old = contacts[index]
        var merged = user
        merged.avatar = merged.avatar ?? old.avatar
        merged.nickname = merged.nickname ?? old.nickname
        merged.realNickname = merged.realNickname ?? old.realNickname
        merged.remark = merged.remark ?? old.remark
        merged.relation = merged.relation ?? old.relation
        merged.block = relationshipEdges[user.id]?.blockState == "blocked"
        merged.momentCover = merged.momentCover ?? old.momentCover
        merged.momentCoverVideo = merged.momentCoverVideo ?? old.momentCoverVideo
        merged.worksCover = merged.worksCover ?? old.worksCover
        let updated = applyLocalRemarksToContacts([merged]).first ?? merged
        contacts[index] = updated
        for i in chats.indices where (chats[i].type ?? "direct") == "direct"
            && chats[i].memberIds?.contains(user.id) == true {
            chats[i].avatar = updated.avatarPath
            if let remark = updated.remark?.trimmingCharacters(in: .whitespacesAndNewlines),
               !remark.isEmpty {
                chats[i].title = remark
            } else {
                chats[i].title = updated.name
            }
        }
    }

    func applyMyProfileFields(_ fields: [String: Any]) {
        guard var me = me else { return }
        func text(_ key: String) -> String? { fields[key] as? String }
        let now = Date()
        var changed = false
        for key in ["nickname", "bio", "region", "gender", "birthday",
                    "patText", "phone", "username", "avatar", "momentCover",
                    "momentCoverVideo", "worksCover", "chatBackground"] {
            if let value = fields[key] as? String {
                localProfileOverrides[key] = (value, now)
            }
        }
        if let value = text("nickname"), me.nickname != value {
            me.nickname = value
            changed = true
        }
        if let value = text("bio"), me.bio != value {
            me.bio = value
            changed = true
        }
        if let value = text("region"), me.region != value {
            me.region = value
            changed = true
        }
        if let value = text("gender"), me.gender != value {
            me.gender = value
            changed = true
        }
        if let value = text("birthday"), me.birthday != value {
            me.birthday = value
            changed = true
        }
        if let value = text("patText"), me.patText != value {
            me.patText = value
            changed = true
        }
        if let value = text("phone"), me.phone != value {
            me.phone = value
            changed = true
        }
        if let value = text("username"), me.username != value {
            me.username = value
            changed = true
        }
        if let value = text("avatar"), me.avatar != value {
            me.avatar = value
            changed = true
        }
        if let value = text("momentCover"), me.momentCover != value {
            me.momentCover = value
            changed = true
        }
        if let value = text("momentCoverVideo"), me.momentCoverVideo != value {
            me.momentCoverVideo = value
            changed = true
        }
        if let value = text("worksCover"), me.worksCover != value {
            me.worksCover = value
            changed = true
        }
        if let value = text("chatBackground"), me.chatBackground != value {
            me.chatBackground = value
            changed = true
        }
        guard changed else { return }
        self.me = me
        rememberLastUser()
    }

    /// 资料保存后以服务端返回值作为唯一真源，避免只改本地状态、
    /// 下一次轮询又从旧用户行覆盖回来。
    func applyMyProfileUser(_ user: User) {
        /*
         服务端返回的是已提交的完整资料。这里必须清掉乐观覆盖，
         否则本机为了秒显而写入的旧头像/封面/昵称会在 120 秒内
         反过来压住真正保存成功的数据，也会挡住另一台设备发来的更新。
         */
        var acceptedUser = user
        if let pendingAvatar,
           pendingAvatar.userId == user.id {
            acceptedUser.avatar = pendingAvatar.path
        } else if let confirmedAvatar,
           confirmedAvatar.userId == user.id,
           Date() < confirmedAvatar.until {
            acceptedUser.avatar = confirmedAvatar.path
        }
        let now = Date()
        let recentCover = localProfileOverrides["momentCover"].flatMap { hit in
            now.timeIntervalSince(hit.at) < 30 && !hit.value.isEmpty
                ? hit
                : nil
        }
        let recentCoverVideo = localProfileOverrides["momentCoverVideo"]
            .flatMap { hit in
                now.timeIntervalSince(hit.at) < 30 && !hit.value.isEmpty
                    ? hit
                    : nil
            }
        let recentWorksCover = localProfileOverrides["worksCover"].flatMap { hit in
            now.timeIntervalSince(hit.at) < 30 && !hit.value.isEmpty
                ? hit
                : nil
        }
        localProfileOverrides.removeAll()
        if let recentCover {
            localProfileOverrides["momentCover"] = recentCover
        }
        if let recentCoverVideo {
            localProfileOverrides["momentCoverVideo"] = recentCoverVideo
        }
        if let recentWorksCover {
            localProfileOverrides["worksCover"] = recentWorksCover
        }
        if let pendingAvatar,
           pendingAvatar.userId == acceptedUser.id {
            localProfileOverrides["avatar"] = (pendingAvatar.path, Date())
        } else if let confirmedAvatar,
           confirmedAvatar.userId == acceptedUser.id,
           Date() < confirmedAvatar.until {
            localProfileOverrides["avatar"] = (
                confirmedAvatar.path,
                Date()
            )
        }
        guard var merged = me else {
            me = acceptedUser
            rememberLastUser()
            installMessageStressFixture(myId: acceptedUser.id)
            return
        }
        merged.nickname = acceptedUser.nickname ?? merged.nickname
        merged.bio = acceptedUser.bio ?? merged.bio
        merged.region = acceptedUser.region ?? merged.region
        merged.gender = acceptedUser.gender ?? merged.gender
        merged.birthday = acceptedUser.birthday ?? merged.birthday
        merged.patText = acceptedUser.patText ?? merged.patText
        merged.phone = acceptedUser.phone ?? merged.phone
        merged.username = acceptedUser.username ?? merged.username
        merged.avatar = acceptedUser.avatar ?? merged.avatar
        merged.momentCover = recentCover?.value
            ?? acceptedUser.momentCover
            ?? merged.momentCover
        merged.momentCoverVideo = recentCoverVideo?.value
            ?? acceptedUser.momentCoverVideo
            ?? merged.momentCoverVideo
        merged.worksCover = recentWorksCover?.value
            ?? acceptedUser.worksCover
            ?? merged.worksCover
        merged.chatBackground = acceptedUser.chatBackground ?? merged.chatBackground
        merged.interests = acceptedUser.interests ?? merged.interests
        if pendingOnboardingUserID == acceptedUser.id {
            merged.needsOnboarding = false
        } else if let needsOnboarding = acceptedUser.needsOnboarding {
            merged.needsOnboarding = needsOnboarding
        }
        me = merged
        rememberLastUser()
        installMessageStressFixture(myId: merged.id)
    }

    func confirmMyAvatar(_ url: String) {
        guard !url.isEmpty, let userId = me?.id, !userId.isEmpty else { return }
        pendingAvatarSyncRevision &+= 1
        pendingAvatarSyncTask = nil
        clearPendingAvatar()
        confirmedAvatar = (
            userId: userId,
            path: url,
            until: Date().addingTimeInterval(600)
        )
        applyMyProfileFields(["avatar": url])
    }

    func markMyAvatarPending(path: String) {
        guard !path.isEmpty, let userId = me?.id, !userId.isEmpty else { return }
        pendingAvatarSyncTask?.cancel()
        pendingAvatarSyncTask = nil
        pendingAvatarSyncRevision &+= 1
        pendingAvatar = (userId, path)
        let defaults = UserDefaults.standard
        defaults.set(userId, forKey: "chris.pendingAvatar.userId")
        defaults.set(path, forKey: "chris.pendingAvatar.path")
        applyMyProfileFields(["avatar": path])
    }

    private func clearPendingAvatar() {
        pendingAvatar = nil
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: "chris.pendingAvatar.userId")
        defaults.removeObject(forKey: "chris.pendingAvatar.path")
    }

    /// Retries a locally committed avatar across foregrounds and app launches.
    /// The revision check keeps a superseded upload from replacing a newer pick.
    func schedulePendingMyAvatarSync() {
        guard pendingAvatarSyncTask == nil,
              let pending = pendingAvatar,
              pending.userId == me?.id,
              pendingOnboardingUserID != pending.userId,
              pending.path.hasPrefix("local-avatar-") else { return }
        let revision = pendingAvatarSyncRevision
        let epoch = accountEpoch
        pendingAvatarSyncTask = Task { @MainActor [weak self] in
            guard let self else { return }
            defer {
                if self.pendingAvatarSyncRevision == revision {
                    self.pendingAvatarSyncTask = nil
                }
            }
            let retryDelays: [UInt64] = [2, 8, 20, 60]
            for attempt in 0...retryDelays.count {
                guard !Task.isCancelled,
                      self.isCurrentAccount(epoch),
                      self.pendingAvatarSyncRevision == revision,
                      self.pendingAvatar?.path == pending.path else { return }
                if await self.syncPendingMyAvatarOnce(
                    expectedPath: pending.path
                ) {
                    return
                }
                guard attempt < retryDelays.count else { return }
                try? await Task.sleep(
                    nanoseconds: retryDelays[attempt] * 1_000_000_000
                )
            }
        }
    }

    @discardableResult
    private func syncPendingMyAvatarOnce(expectedPath: String) async -> Bool {
        guard let myId = me?.id,
              let pending = pendingAvatar,
              pending.userId == myId,
              pending.path == expectedPath,
              let data = LocalStore.read(expectedPath)
                ?? ImageStore.shared.diskRead(expectedPath),
              let image = UIImage(data: data) else { return false }
        do {
            let url = try await API.shared.uploadAvatar(image)
            await cacheUploadedImage(image, path: url)
            guard pendingAvatar?.path == expectedPath else { return true }
            guard let updated = try await API.shared.updateMyAvatar(url) else {
                throw APIError.message("服务器没有确认新头像")
            }
            guard pendingAvatar?.path == expectedPath,
                  pendingAvatar?.userId == updated.id else { return true }
            confirmMyAvatar(url)
            LocalStore.remove(expectedPath)
            applyMyProfileUser(updated)
            await refreshMyProfile()
            return true
        } catch {
            return false
        }
    }

    /// 前后台切换或弱网漏掉 WebSocket 事件时，主动从服务端校准自己的资料。
    func refreshMyProfile() async {
        guard isCurrentAccount(accountEpoch) else { return }
        if let user = try? await API.shared.me() {
            guard isCurrentAccount(accountEpoch) else { return }
            applyMyProfileUser(user)
        }
    }

    private func mergeLocalProfileOverrides(_ user: User) -> User {
        let now = Date()
        if let pendingAvatar, pendingAvatar.userId == user.id {
            localProfileOverrides["avatar"] = (pendingAvatar.path, now)
        }
        localProfileOverrides = localProfileOverrides.filter {
            now.timeIntervalSince($0.value.at) < 120
        }
        guard !localProfileOverrides.isEmpty else { return user }
        var out = user

        func merge(_ key: String, current: String?, apply: (String) -> Void) {
            guard let hit = localProfileOverrides[key] else { return }
            if (current ?? "") == hit.value {
                localProfileOverrides.removeValue(forKey: key)
            } else {
                apply(hit.value)
            }
        }

        merge("nickname", current: user.nickname) { out.nickname = $0 }
        merge("bio", current: user.bio) { out.bio = $0 }
        merge("region", current: user.region) { out.region = $0 }
        merge("gender", current: user.gender) { out.gender = $0 }
        merge("birthday", current: user.birthday) { out.birthday = $0 }
        merge("patText", current: user.patText) { out.patText = $0 }
        merge("phone", current: user.phone) { out.phone = $0 }
        merge("username", current: user.username) { out.username = $0 }
        merge("avatar", current: user.avatar) { out.avatar = $0 }
        merge("momentCover", current: user.momentCover) { out.momentCover = $0 }
        merge("momentCoverVideo", current: user.momentCoverVideo) { out.momentCoverVideo = $0 }
        merge("worksCover", current: user.worksCover) { out.worksCover = $0 }
        merge("chatBackground", current: user.chatBackground) { out.chatBackground = $0 }
        return out
    }

    /// One atomic reducer for every realtime conversation delivery.
    @discardableResult
    private func applyRealtimeDelivery(chat incomingChat: Chat?,
                                       message: Message?,
                                       chatId: String) -> Bool {
        ensureHiddenChatTombstonesLoaded()
        invalidateChatSnapshots()
        let ids = [incomingChat?.id ?? "", message?.chatId ?? "", chatId]
        guard let id = ids.first(where: { !$0.isEmpty }) else { return false }
        if terminatedGroupIds.contains(id) {
            removeChatLocally(id)
            return true
        }
        if let incomingChat, isDismissedGroup(incomingChat) {
            removeChatLocally(incomingChat.id)
            return true
        }

        var rows = chats
        let previous = rows.first(where: { $0.id == id })
        if let incomingChat,
           locallyHiddenChats.contains(id),
           !hiddenChatHasNewerActivity(incomingChat) {
            return true
        }
        guard previous != nil || incomingChat != nil else { return false }

        revealChatLocally(id)

        var row: Chat
        if let incomingChat {
            row = previous.map {
                applyingLocalGroupName(
                    to: mergeServerChat(incomingChat, local: $0)
                )
            } ?? applyingLocalGroupName(
                to: applyAnnouncementOverlay(incomingChat, local: nil)
            )
            row.unread = ChatUnreadKernel.realtimeUnread(
                current: previous?.unreadCount ?? 0,
                incoming: incomingChat.unreadCount,
                previousMessageId: previous?.lastMessage?.id ?? "",
                newMessageId: incomingChat.lastMessage?.id ?? "",
                senderIsMe: incomingChat.lastMessage?.senderId == me?.id,
                openChatId: notificationOpenChatId,
                chatId: id
            )
        } else if let previous {
            row = previous
        } else {
            return false
        }

        if let message {
            let sameMessage = row.lastMessage?.id == message.id
            let incomingAt = TimeFmt.date(message.createdAt)
            let currentAt = TimeFmt.date(row.lastMessage?.createdAt ?? "")
            let advances: Bool
            if row.lastMessage == nil || sameMessage {
                advances = true
            } else if let incomingAt, let currentAt {
                advances = incomingAt >= currentAt
            } else {
                advances = true
            }
            if advances {
                var preview = Self.realtimePreview(message)
                if row.type == "group", message.senderId != me?.id,
                   let sender = message.senderName,
                   !sender.isEmpty, !preview.isEmpty {
                    preview = sender + "：" + preview
                }
                if incomingChat == nil {
                    row.unread = ChatUnreadKernel.unreadAfterReceivingMessage(
                        current: row.unreadCount,
                        isNewMessage: !sameMessage,
                        senderIsMe: message.senderId == me?.id,
                        openChatId: notificationOpenChatId,
                        chatId: id
                    )
                }
                row.lastMessage = LastMessage(
                    id: message.id,
                    seq: message.seq,
                    senderId: message.senderId,
                    senderName: message.senderName,
                    kind: message.kindName,
                    preview: preview,
                    sticker: message.kindName == "sticker"
                        ? imageRefPath(message.body) : nil,
                    createdAt: message.createdAt,
                    mentionMe: message.mentionsUser(me?.id ?? "")
                        || (row.unreadCount > 0
                            && previous?.lastMessage?.mentionMe == true)
                )
                row.updatedAt = message.createdAt ?? row.updatedAt
            }
        }

        if openChat?.id == id { row.flagged = false }
        if let index = rows.firstIndex(where: { $0.id == id }) {
            rows[index] = row
        } else {
            rows.insert(row, at: 0)
        }
        chats = orderedChatsForList(rows)
        adjustAuthoritativeUnread(from: previous, to: row)
        if row.lastMessage?.senderId != me?.id {
            optimisticChats[id] = row
            optimisticAt[id] = Date()
        }
        syncIconBadge()
        reconcileIncomingNotification(
            previous: previous,
            current: row,
            allowNewChat: true
        )
        return true
    }

    private static func realtimePreview(_ message: Message) -> String {
        localMessagePreview(message)
    }

    private static func localMessagePreview(_ message: Message) -> String {
        MessagePreviewCatalog.conversationPreview(
            kind: message.kindName,
            content: message.body,
            amount: message.moneyCardAmount,
            hasQuote: message.quote != nil
        )
    }

    /// 清空聊天记录后立即丢掉列表预览、预取缓存和本机底稿。
    /// 不能等下一次 loadChats：否则会短暂显示旧预览，重新进会话还会从本机缓存“复活”。
    func forgetChatHistory(_ chatId: String, notify: Bool = true) {
        invalidateChatSnapshots()
        if let i = chats.firstIndex(where: { $0.id == chatId }) {
            let before = chats[i]
            var c = chats[i]
            c.lastMessage = nil
            c.unread = 0
            c.flagged = false
            chats[i] = c
            adjustAuthoritativeUnread(from: before, to: c)
        }
        prefetched[chatId] = nil
        optimisticChats[chatId] = nil
        optimisticAt[chatId] = nil
        LocalStore.clearChat(chatId)
        if locallyHiddenChats.contains(chatId) {
            locallyHiddenUnread[chatId] = 0
            persistHiddenChatTombstones()
        }
        if notify {
            NotificationCenter.default.post(name: .chrisChatCleared, object: chatId)
        }
    }

    static func sameChats(_ a: [Chat], _ b: [Chat]) -> Bool {
        if a.count != b.count { return false }
        for i in 0..<a.count {
            let x = a[i], y = b[i]
            if x.id != y.id { return false }
            if x.unreadCount != y.unreadCount { return false }
            if (x.pinned ?? false) != (y.pinned ?? false) { return false }
            if (x.pinRevision ?? 0) != (y.pinRevision ?? 0) { return false }
            if (x.muted ?? false) != (y.muted ?? false) { return false }

            if (x.flagged ?? false) != (y.flagged ?? false) { return false }
            if (x.title ?? "") != (y.title ?? "") { return false }
            if (x.avatar ?? "") != (y.avatar ?? "") { return false }
            if (x.moodIcon ?? "") != (y.moodIcon ?? "") { return false }
            if (x.onlineMemberIds ?? []) != (y.onlineMemberIds ?? []) { return false }
            if (x.lastMessage?.id ?? "") != (y.lastMessage?.id ?? "") { return false }
            if (x.lastMessage?.seq ?? 0) != (y.lastMessage?.seq ?? 0) { return false }
            if (x.lastMessage?.senderId ?? "") != (y.lastMessage?.senderId ?? "") { return false }
            if (x.lastMessage?.senderName ?? "") != (y.lastMessage?.senderName ?? "") { return false }
            if (x.lastMessage?.kind ?? "") != (y.lastMessage?.kind ?? "") { return false }
            if (x.lastMessage?.preview ?? "") != (y.lastMessage?.preview ?? "") { return false }
            if (x.lastMessage?.createdAt ?? "") != (y.lastMessage?.createdAt ?? "") { return false }
            if (x.lastMessage?.mentionMe ?? false) != (y.lastMessage?.mentionMe ?? false) { return false }
            if (x.updatedAt ?? "") != (y.updatedAt ?? "") { return false }
            if (x.announce ?? "") != (y.announce ?? "") { return false }
            if (x.announces ?? []) != (y.announces ?? []) { return false }
            if (x.ownerId ?? "") != (y.ownerId ?? "") { return false }
            if (x.muteAll ?? false) != (y.muteAll ?? false) { return false }
            if (x.meMuted ?? false) != (y.meMuted ?? false) { return false }
        }
        return true
    }

    var unreadForIcon: Int {
        ChatUnreadKernel.iconValue(
            authoritativeTotal: authoritativeUnreadTotal,
            locallyHiddenUnread: locallyHiddenUnread.values.reduce(0, +),
            chats: chats
        )
    }

    private var lastSyncedIconBadge: Int?

    func syncIconBadge() {
        let v = unreadForIcon
        guard lastSyncedIconBadge != v else { return }
        lastSyncedIconBadge = v
        DispatchQueue.main.async {
            UIApplication.shared.applicationIconBadgeNumber = v
        }
    }

    func loadContacts() async {
        guard !ContactStressFixture.isActive else { return }
        ensureRelationshipEdgesLoaded()
        let epoch = accountEpoch
        if let r = try? await API.shared.contactsFull() {
            guard isCurrentAccount(epoch) else { return }

            let friends = applyLocalRemarksToContacts(r.friends).filter {
                relationshipEdges[$0.id]?.friendState != "deleted"
            }
            let markedFriends = friends.map { user -> User in
                var out = user
                out.block = relationshipEdges[user.id]?.blockState == "blocked"
                return out
            }
            Self.saveCachedContacts(markedFriends, userId: me?.id)
            let sameOrder = contacts.map { $0.id } == markedFriends.map { $0.id }
            let sameLook = contacts.count == markedFriends.count
                && zip(contacts, markedFriends).allSatisfy {
                    $0.avatarPath == $1.avatarPath && $0.name == $1.name
                        && ($0.remark ?? "") == ($1.remark ?? "")
                        && ($0.block ?? false) == ($1.block ?? false)
                }
            if !(sameOrder && sameLook) { contacts = markedFriends }
            friendRequests = r.incoming.count
        }
    }

    func receiveMomentNoticeUnread(_ value: Int) {
        momentNoticeRevision &+= 1
        setAuthoritativeMomentNoticeUnread(value)
    }

    func receiveMomentNotice(
        _ notice: MomentNotice?,
        snapshot: [MomentNotice]? = nil,
        unread: Int?
    ) {
        momentNoticeRevision &+= 1
        if let snapshot {
            momentNotices = normalizedMomentNotices(Array(
                snapshot.prefix(Self.momentNoticeSnapshotLimit)
            ))
        } else if let notice {
            let notice = normalizedMomentNotice(notice)
            if let index = momentNotices.firstIndex(where: {
                $0.id == notice.id
            }) {
                momentNotices[index] = notice
            } else {
                momentNotices.insert(notice, at: 0)
                if momentNotices.count > Self.momentNoticeSnapshotLimit {
                    momentNotices.removeLast(
                        momentNotices.count - Self.momentNoticeSnapshotLimit
                    )
                }
            }
        }
        let next: Int
        if let unread {
            next = unread
        } else if notice?.state == "unread" {
            next = momentNoticeUnread + 1
        } else {
            next = momentNoticeUnread
        }
        setAuthoritativeMomentNoticeUnread(next)
    }

    private func setAuthoritativeMomentNoticeUnread(_ value: Int) {
        let next = max(0, value)
        momentNoticeUnread = next
        momentNoticeSnapshotProtectedUntil = Date().addingTimeInterval(4)
    }

    func applyMomentNoticeUnread(_ serverValue: Int) {
        guard Date() >= momentNoticeSnapshotProtectedUntil else { return }
        let next = max(0, serverValue)
        momentNoticeUnread = next
    }

    func clearMomentNoticeUnread() {
        momentNoticeRevision &+= 1
        momentNoticeUnread = 0
        LocalNotify.clearMomentNotices()
        momentNoticeLocallySeenIds.formUnion(
            momentNotices.map(\.id)
        )
        if momentNoticeLocallySeenIds.count
            > Self.momentNoticeLocallySeenLimit {
            momentNoticeLocallySeenIds = Set(
                momentNotices
                    .prefix(Self.momentNoticeSnapshotLimit)
                    .map(\.id)
            )
        }
        momentNotices = momentNotices.map { notice in
            guard notice.state == "unread" else { return notice }
            var next = notice
            next.state = "seen"
            return next
        }
        momentNoticeSnapshotProtectedUntil = Date().addingTimeInterval(4)
    }

    func refreshMomentNotices() async -> [MomentNotice] {
        let epoch = accountEpoch
        let revision = momentNoticeRevision
        guard let snapshot = await API.shared.momentNoticesSnapshot(),
              isCurrentAccount(epoch) else {
            return momentNotices
        }
        guard revision == momentNoticeRevision else {
            return momentNotices
        }
        momentNoticeRevision &+= 1
        momentNotices = normalizedMomentNotices(Array(
            snapshot.items.prefix(Self.momentNoticeSnapshotLimit)
        ))
        setAuthoritativeMomentNoticeUnread(snapshot.unread)
        return momentNotices
    }

    private func normalizedMomentNotices(
        _ items: [MomentNotice]
    ) -> [MomentNotice] {
        items.map(normalizedMomentNotice)
    }

    private func normalizedMomentNotice(
        _ notice: MomentNotice
    ) -> MomentNotice {
        guard notice.state == "unread",
              momentNoticeLocallySeenIds.contains(notice.id) else {
            return notice
        }
        var next = notice
        next.state = "seen"
        return next
    }

    func loadMoments() async {
        let epoch = accountEpoch
        if let feed = try? await API.shared.momentsFeed() {
            guard isCurrentAccount(epoch) else { return }
            moments = feed.moments
            momentsUnread = feed.unread
            applyMomentNoticeUnread(feed.noticeUnread)
            if let userId = me?.id, !userId.isEmpty {
                LocalStore.saveMoments(feed.moments, userId: userId)
            }
        }
    }

    func loadChatQuick() async {
        guard let c = try? await API.shared.plusConfig() else { return }
        if !c.quick.isEmpty, quickChips != c.quick {
            quickChips = c.quick
        }
        if plusButton != c.plus {
            plusButton = c.plus
        }
    }

    func logout(keepSavedAccount: Bool = true) async {
        if let userId = me?.id, !userId.isEmpty {
            UserDefaults.standard.removeObject(forKey: "chris.syncHintShown." + userId)
        }
        beginAccountTransition()

        KeepAlive.shared.stop()
        OtherLogin.shared.reset()

        if !keepSavedAccount {
            Realtime.shared.stop()
            API.shared.clearToken()
            me = nil
            chats = []
            pendingAnnouncementMutations.removeAll()
            locallyHiddenChats.removeAll()
            terminatedGroupIds.removeAll()
            locallyHiddenAt.removeAll()
            locallyHiddenLastMessage.removeAll()
            locallyHiddenLastMessageAt.removeAll()
            locallyHiddenLastMessageSeq.removeAll()
            locallyHiddenClearThrough.removeAll()
            locallyHiddenUnread.removeAll()
            contacts = []
            moments = []
            showSavedLogin = false
            needConfirmLogin = false
            syncIconBadge()
            return
        }

        CallCenter.shared.resetForAccountChange()
        Realtime.shared.stop()
        await API.shared.unregisterPushToken(PushCenter.shared.token)
        await API.shared.logout()
        Realtime.shared.stop()
        me = nil
        chats = []
        pendingAnnouncementMutations.removeAll()
        locallyHiddenChats.removeAll()
        terminatedGroupIds.removeAll()
        locallyHiddenAt.removeAll()
        locallyHiddenLastMessage.removeAll()
        locallyHiddenLastMessageAt.removeAll()
        locallyHiddenLastMessageSeq.removeAll()
        locallyHiddenClearThrough.removeAll()
        locallyHiddenUnread.removeAll()
        contacts = []
        moments = []
        showSavedLogin = true
        needConfirmLogin = false
        syncIconBadge()
    }

    func quickLogin(token: String? = nil, username: String? = nil,
                    switchingAccount: Bool = false) async -> Bool {
        let nextToken = token?.trimmingCharacters(in: .whitespacesAndNewlines) ?? API.shared.token
        guard !nextToken.isEmpty else { return false }
        if switchingAccount {
            guard let token, !token.isEmpty else { return false }
        }
        beginAccountTransition()
        if let username, !username.isEmpty {
            UserDefaults.standard.set(username, forKey: "chris.activeUsername")
        }
        API.shared.setToken(nextToken)
        guard !API.shared.token.isEmpty else { return false }
        Realtime.shared.start()
        if switchingAccount,
           let username,
           !username.isEmpty,
           let cached = AppState.cachedUser(username: username),
           !cached.id.isEmpty,
           cached.username?.caseInsensitiveCompare(username) == .orderedSame {
            me = cached
            beginChatHydration(userId: cached.id)
            let hydrationEpoch = accountEpoch
            restoreHiddenChatTombstones(userId: cached.id)
            restoreRelationshipEdges(userId: cached.id)
            let cachedChats = LocalStore.cachedChatList(userId: cached.id).filter {
                !locallyHiddenChats.contains($0.id)
                    && !isDirectChatRemovedByRelationship($0)
            }
            if !cachedChats.isEmpty { chats = cachedChats }
            contacts = Self.cachedContacts(userId: cached.id).filter {
                relationshipEdges[$0.id]?.friendState != "deleted"
            }.map { user in
                var out = user
                out.block = relationshipEdges[user.id]?.blockState == "blocked"
                return out
            }
            finishLoginTransition()
            rememberLastUser()
            GrowthStore.shared.start()
            Task {
                if let session = try? await API.shared.session(),
                   session.ok,
                   let fresh = session.user {
                    applyMyProfileUser(fresh)
                }
                await refreshAll()
                await syncRecentMessages()
                await syncDeviceChats()
                settleChatHydration(epoch: hydrationEpoch)
            }
            return true
        }
        let epoch = accountEpoch
        do {
            let s = try await API.shared.session()
            guard epoch == accountEpoch else { return false }
            guard s.ok, let user = s.user else {
                API.shared.clearToken()
                return false
            }
            if let username, !username.isEmpty,
               user.username?.caseInsensitiveCompare(username) != .orderedSame {
                API.shared.clearToken()
                return false
            }
            me = user
            let cachedChats = LocalStore.cachedChatList(userId: user.id)
            if !cachedChats.isEmpty { chats = cachedChats }
        } catch {
            /* 网络短暂失败不能删登录令牌，否则用户会被错误地要求重新输账号密码。 */
            guard epoch == accountEpoch,
                  let cached = AppState.cachedUser(username: username) else { return false }
            if let username, !username.isEmpty,
               cached.username?.caseInsensitiveCompare(username) != .orderedSame { return false }
            me = cached
        }
        if let userId = me?.id {
            beginChatHydration(userId: userId)
        }
        let hydrationEpoch = accountEpoch
        finishLoginTransition()
        rememberLastUser()
        if switchingAccount {
            GrowthStore.shared.start()
            Task {
                await refreshAll()
                await syncRecentMessages()
                await syncDeviceChats()
                settleChatHydration(epoch: hydrationEpoch)
            }
            return true
        }
        await refreshAll()
        GrowthStore.shared.start()
        Task {
            await syncRecentMessages()
            await syncDeviceChats()
            settleChatHydration(epoch: hydrationEpoch)
        }
        return true
    }

    func contact(for id: String) -> User? {
        if me?.id == id { return me }

        if let hit = contactIndex[id] { return hit }
        if let hit = UserProfileDirectory.shared.profile(id: id) { return hit }
        if contactIndex.isEmpty { return contacts.first { $0.id == id } }
        return nil
    }
}

@main
struct CHRISApp: App {
    @StateObject private var app = AppState()
    @StateObject private var externalFiles = ExternalFileInbox.shared
    @StateObject private var launchCover = LaunchCoverStore.shared
    @ObservedObject private var lang = LangStore.shared
    @State private var startupFinished = false

    @UIApplicationDelegateAdaptor(PushCenter.self) private var push

    init() {

        CrashCatcher.install()
        SystemHaptics.prepare()
        let pageCanvas = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(hex: 0x191919)
                : UIColor(hex: 0xF2F2F7)
        }
        UITableView.appearance().backgroundColor = pageCanvas
        UICollectionView.appearance().backgroundColor = pageCanvas
        AppMetrics.shared.start()
        MusicFeature.attach(MusicFeatureHostAdapter.shared)
        VideoFeature.attach(VideoFeatureHostAdapter.shared)
        MiniAppFeature.attach(MiniAppFeatureHostAdapter.shared)

        CrashCatcher.note("启动", "1 App init")

        URLCache.shared = URLCache(memoryCapacity: 16 * 1024 * 1024,
                                   diskCapacity: 512 * 1024 * 1024,
                                   diskPath: "chris-media-cache")
    }

    var body: some Scene {
        WindowGroup {

            ZStack {
                RootView()
                    .environmentObject(app)
                    .environmentObject(externalFiles)
                    .environment(\.locale, lang.locale)
                    .preferredColorScheme(app.preferredScheme)
                    .onAppear {
                        VideoFeatureHostAdapter.shared.bind(app)
                        MusicFeatureHostAdapter.shared.bind(app)
                        MiniAppFeatureHostAdapter.shared.bind(app)
                        MusicFeature.updateSession(
                            userID: app.me?.id ?? "",
                            isAdmin: app.me?.ops == true,
                            mode: CopyVoiceStore.shared.mode.rawValue
                        )
                    }
                    .onChange(of: app.me?.id) { _ in
                        VideoFeatureHostAdapter.shared.bind(app)
                        MusicFeatureHostAdapter.shared.bind(app)
                        MiniAppFeatureHostAdapter.shared.bind(app)
                        MusicFeature.updateSession(
                            userID: app.me?.id ?? "",
                            isAdmin: app.me?.ops == true,
                            mode: CopyVoiceStore.shared.mode.rawValue
                        )
                    }
                    .onChange(of: app.me?.ops) { _ in
                        MusicFeature.updateSession(
                            userID: app.me?.id ?? "",
                            isAdmin: app.me?.ops == true,
                            mode: CopyVoiceStore.shared.mode.rawValue
                        )
                    }
                    .onChange(of: app.contactVisualRevision) { _ in
                        VideoFeatureHostAdapter.shared.bind(app)
                    }
                    .onChange(of: app.appearance) { _ in
                        VideoFeatureHostAdapter.shared.bind(app)
                    }
                    .onOpenURL { url in
                        if url.isFileURL { ExternalFileInbox.shared.accept([url]) }
                    }
                    .sheet(isPresented: $externalFiles.present) {
                        ExternalFileSendView()
                            .environmentObject(app)
                            .environmentObject(externalFiles)
                    }
                if launchCover.visible, !launchCover.image.isEmpty {
                    LaunchCoverOverlay(path: launchCover.image)
                        .transition(.opacity)
                        .zIndex(30)
                }

                if !startupFinished {
                    AppStartupView(ready: !app.booting) {
                        startupFinished = true
                    }
                    .transition(.opacity)
                    .zIndex(100)
                }

                Color.clear
                    .frame(width: 0, height: 0)
                    .sheet(isPresented: Binding(
                        get: { !app.pairApproveCode.isEmpty },
                        set: { if !$0 { app.pairApproveCode = "" } }
                    )) {
                        PairApproveView(startCode: app.pairApproveCode) { app.pairApproveCode = "" }
                            .environmentObject(app)
                    }
                if let n = app.noticeAlert {
                    CenterCard(title: (n.title?.isEmpty == false ? n.title! : Tr("公告")),
                               text: n.content ?? "",
                               primary: Tr("我知道了"),
                               onPrimary: { app.dismissNotice() })
                        .transition(.opacity)
                        .zIndex(12)
                }
                if let u = app.optionalUpdate {
                    CenterCard(title: Tr("发现新版本") + " " + (u.version ?? ""),
                               text: u.notes ?? "",
                               primary: Tr("立即更新"),
                               onPrimary: { app.openUpdate(u) },
                               secondary: Tr("以后再说"),
                               onSecondary: { app.dismissOptionalUpdate() })
                        .transition(.opacity)
                        .zIndex(13)
                }
                Color.black
                    .opacity(max(app.appearanceVeilOpacity,
                                 app.chatTransitionVeilOpacity))
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .zIndex(18)
                if let u = app.forcedUpdate {
                    ForceUpdateView(info: u)
                        .transition(.opacity)
                        .zIndex(20)
                }
            }
            .onAppear { launchCover.start() }
        }
        .commands {
            CommandMenu(Tr("导航")) {
                Button(C.tabText0) {
                    NotificationCenter.default.post(name: .chrisSwitchMainTab,
                                                    object: nil,
                                                    userInfo: ["tab": 0])
                }
                .keyboardShortcut("1", modifiers: .command)
                Button(C.tabText1) {
                    NotificationCenter.default.post(name: .chrisSwitchMainTab,
                                                    object: nil,
                                                    userInfo: ["tab": 1])
                }
                .keyboardShortcut("2", modifiers: .command)
                Button(C.tabText2) {
                    NotificationCenter.default.post(name: .chrisSwitchMainTab,
                                                    object: nil,
                                                    userInfo: ["tab": 3])
                }
                .keyboardShortcut("3", modifiers: .command)
                Button(C.tabTextVideo) {
                    NotificationCenter.default.post(name: .chrisSwitchMainTab,
                                                    object: nil,
                                                    userInfo: ["tab": 2])
                }
                .keyboardShortcut("v", modifiers: .command)
                Button(C.tabText3) {
                    NotificationCenter.default.post(name: .chrisSwitchMainTab,
                                                    object: nil,
                                                    userInfo: ["tab": 4])
                }
                .keyboardShortcut("4", modifiers: .command)
            }
        }
    }
}

struct SavedLoginConfirm: View {
    @EnvironmentObject var app: AppState
    @State private var appear = false
    @State private var busy = false

    private var savedAccount: SavedAccount? {
        if let a = app.accounts.first(where: { $0.avatar == app.lastAvatar }) {
            let t = AccountStore.token(for: a.username)
            if !t.isEmpty { return a }
        }
        for a in app.accounts {
            let t = AccountStore.token(for: a.username)
            if !t.isEmpty { return a }
        }
        return nil
    }

    private var savedToken: String {
        guard let account = savedAccount else { return "" }
        return AccountStore.token(for: account.username)
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)

            VStack(spacing: 16) {
                Avatar(path: app.lastAvatar, size: 88, radius: 12, circle: false)
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(C.hairline, lineWidth: 0.6))
                    .shadow(color: Color.black.opacity(0.14), radius: 14, y: 6)

                VStack(spacing: 5) {
                    Text(app.lastName.isEmpty ? Tr("星言用户") : app.lastName)
                        .font(pf(20, .semibold))
                        .foregroundColor(C.label)
                        .lineLimit(1)
                    Text(Tr("上次登录的账号"))
                        .font(pf(12.5))
                        .foregroundColor(C.subLabel)
                }
            }
            .scaleEffect(appear ? 1 : 0.94)
            .opacity(appear ? 1 : 0)

            Spacer(minLength: 0)

            VStack(spacing: 14) {
                Button {
                    go()
                } label: {
                    Text(Tr("登录"))
                        .font(pf(16, .medium))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(Capsule().fill(LinearGradient(
                            colors: [C.green, C.green.opacity(0.78)],
                            startPoint: .topLeading, endPoint: .bottomTrailing)))
                }
                .buttonStyle(.plain)

                Button {

                    API.shared.clearToken()
                    app.me = nil
                    app.needConfirmLogin = false
                    app.showSavedLogin = false
                } label: {
                    Text(Tr("切换账号"))
                        .font(pf(15))
                        .foregroundColor(C.subLabel)
                        .padding(.horizontal, 14)
                        .frame(height: 34)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 26)
            .padding(.bottom, 44)
            .opacity(appear ? 1 : 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(C.pageBg.ignoresSafeArea())
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.82)) { appear = true }
        }
    }

    private func go() {
        if app.me != nil {
            withAnimation(.easeOut(duration: 0.18)) { app.finishLoginTransition() }
            return
        }
        guard !busy else { return }
        busy = true
        Task {
            let ok = await app.quickLogin(token: savedToken,
                                          username: savedAccount?.username,
                                          switchingAccount: savedAccount != nil)
            busy = false
            if ok {
                app.showSavedLogin = false
            } else {
                app.showSavedLogin = false
            }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var realtime = RealtimeLinkState.shared
    @ObservedObject private var appFont = AppFontStore.shared
    @ObservedObject private var mallSheet = MallSheet.shared
    /// 二级登录确认默认关闭；保留 SavedLoginConfirm，后续可通过该开关恢复。
    @AppStorage("chris.savedLoginConfirmEnabled") private var savedLoginConfirmEnabled = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if !app.booting {
                    if savedLoginConfirmEnabled && (app.needConfirmLogin || app.showSavedLogin) {

                        SavedLoginConfirm()
                    } else if app.me == nil {

                        HarmonyLoginView()
                    } else if app.me?.needsOnboarding == true {
                        NewUserOnboardingView()
                            .environmentObject(app)
                    } else {
                        MainTabView()
                    }
                }

                if let notice = app.toast {
                    VStack {
                        Spacer()
                        AppToastView(notice: notice)
                            .id(notice.id)
                            .transition(
                                .asymmetric(
                                    insertion: .scale(scale: 0.96, anchor: .bottom)
                                        .combined(with: .opacity),
                                    removal: .opacity
                                )
                            )
                            .padding(.bottom, L.tabH + L.safeBottom + 40)
                    }
                    .allowsHitTesting(false)
                    .zIndex(19)
                }

                if app.me != nil, !app.booting {
                    InAppGroupNotificationHost(
                        topInset: max(geo.safeAreaInsets.top, L.safeTop),
                        isEnabled: inAppNotificationRootEnabled
                    )
                    .zIndex(17)
                }
            }
            .animation(
                .spring(response: 0.26, dampingFraction: 0.90),
                value: app.toast?.id
            )
            .background {
                WindowAppearanceBridge(style: app.preferredInterfaceStyle)
                    .frame(width: 0, height: 0)
            }
            // UI 配置刷新只应重绘界面，不能重建主 Tab 容器；否则当前 Tab、
            // 导航栈和滚动位置都会被重置。账号登录完成仍可通过 authVersion
            // 重建一次根视图，确保新账号从干净的首页开始。
            .id(app.authVersion)

            .background(C.pageBg.ignoresSafeArea())
            .onAppear {
                app.syncWindowAppearance()
            }
        }
        .font(pf(17))
        .modifier(ThemedScrollIndicators())
        .task {
            await app.boot()
            AppMetrics.shared.markFirstContent()
        }
        .task {
            // 后台改图标等界面配置时实时事件可能被弱网丢掉；前台定时校准一次。
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 60_000_000_000)
                guard !Task.isCancelled else { break }
                if scenePhase == .active && app.me != nil {
                    await app.refreshUI()
                    app.schedulePendingMyAvatarSync()
                    app.schedulePendingOnboardingSync()
                }
            }
        }
        .onChange(of: scenePhase) { phase in
            AppMetrics.shared.markScene(String(describing: phase))
            if phase != .active {
                app.dismissInAppGroupNotification()
            }
            if phase == .active {
                app.syncWindowAppearance()
            }
            if phase == .active && app.me != nil {
                KeepAlive.shared.stop()
                Realtime.shared.start()
                Task {
                    GrowthStore.shared.start()
                    Task { await app.touchCurrentDevice() }
                    await app.refreshUI()
                    await app.refreshMyProfile()
                    app.schedulePendingMyAvatarSync()
                    app.schedulePendingOnboardingSync()
                    await app.loadChats()
                    await app.loadContacts()
                    await app.refreshDotCounts()
                    await app.syncRecentMessages()
                    await app.syncDeviceChats()
                    await app.syncMessageEvents()
                    CallCenter.shared.restorePendingAfterActivation()
                }
            } else if phase == .background {
                GrowthStore.shared.stop()
                GameRuntimeWarmup.cool()
                KeepAlive.shared.start()
            }
        }
        .onReceive(NotificationCenter.default.publisher(
            for: UIApplication.didReceiveMemoryWarningNotification
        )) { _ in
            GameRuntimeWarmup.cool()
        }
        .onReceive(NotificationCenter.default.publisher(for: .chrisChatRead)) { note in
            if let id = note.object as? String, !id.isEmpty {
                Task { @MainActor in app.markChatReadLocally(id) }
            }
        }
        .onChange(of: realtime.ready) { ready in
            if ready {
                Task { await app.syncRelationshipChanges() }
            }
        }
        .onReceive(Realtime.shared.$event) { ev in
            guard ev.tick > 0 else { return }
            if Realtime.isChatStateEvent(ev.type) {
                // AppState 通过逐条事件入口消费这些类型，避免高频消息被
                // SwiftUI 对单个 @Published 值的合并刷新吃掉。
                return
            }

            if ev.type == "ui" {
                Task { await app.refreshUI(force: true) }
                return
            }

            if ev.type == "growth" {
                Task { await GrowthStore.shared.refresh() }
                return
            }
            app.handle(ev)
        }
    }

    private var inAppNotificationRootEnabled: Bool {
        app.openChat == nil
            && app.openMiniApp == nil
            && app.scanWebURL == nil
            && app.nearbyDropInvite == nil
            && !mallSheet.open
    }
}

private final class WindowAppearanceUIView: UIView {
    var style: UIUserInterfaceStyle = .unspecified {
        didSet { applyStyle() }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        applyStyle()
    }

    private func applyStyle() {
        guard let window, window.overrideUserInterfaceStyle != style else { return }
        window.overrideUserInterfaceStyle = style
    }
}

private struct WindowAppearanceBridge: UIViewRepresentable {
    let style: UIUserInterfaceStyle

    func makeUIView(context: Context) -> WindowAppearanceUIView {
        let view = WindowAppearanceUIView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        view.style = style
        return view
    }

    func updateUIView(_ uiView: WindowAppearanceUIView, context: Context) {
        uiView.style = style
    }
}

struct LoginViewOld: View {
    @EnvironmentObject var app: AppState
    @Environment(\.colorScheme) private var scheme
    @FocusState private var focus: Field?

    private enum Field: Hashable { case phone, code, user, pass }

    @State private var usePassword = false
    @State private var country = "中国大陆 (+86)"

    @State private var phone = UserDefaults.standard.string(forKey: "chris.lastPhone") ?? ""
    @State private var code = ""
    @State private var username = ""
    @State private var password = ""
    @State private var syncHistory = true
    @State private var busy = false
    @State private var error: String?
    @State private var codeSent = false
    @State private var showServer = false
    @State private var server = API.shared.server

    var body: some View {
        ZStack {

            LoginTheme.bg(scheme).ignoresSafeArea()
            VStack(spacing: 0) {
                nav
                ScrollView {
                    VStack(spacing: 0) {
                        panel
                        if let error = error {
                            Text(UiLanguageText(error))
                                .font(pf(13.5))
                                .foregroundColor(LoginTheme.pageBg == nil ? C.red : Color(hex: 0xFF8E8E))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 18)
                                .padding(.top, 12)
                        }
                        if !usePassword {
                            Text(Tr("仅上述手机号用于登录验证"))
                                .font(pf(13.5))
                                .foregroundColor(LoginTheme.onBgSub(scheme))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 18)
                                .padding(.top, 11)
                        }
                        Spacer(minLength: 30)
                    }
                    .padding(.top, 14)
                    .frame(minHeight: 660, alignment: .top)
                }
                foot
            }
        }
        .onAppear {

            if phone.isEmpty, let last = UserDefaults.standard.string(forKey: "chris.lastPhone"), !last.isEmpty {
                phone = last
            }
        }
        .sheet(isPresented: $showServer) {
            ServerSheet(server: $server) {
                API.shared.setServer(server)
                server = API.shared.server
                showServer = false
                if Lang.isJapanese {
                    app.show("サーバーを \(server) に変更しました")
                } else {
                    app.show(Lang.isEnglish ? "Server changed to \(server)" : "服务器已改成 \(server)")
                }
            }
        }
    }

    private var switchLink: some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            Button {
                withAnimation(.easeInOut(duration: 0.16)) { usePassword.toggle() }
                error = nil
                focus = nil
            } label: {
                HStack(spacing: 3) {
                    Text(Tr(usePassword ? "用手机号登录" : "账号密码登录"))
                        .font(pf(14))
                    Image(systemName: "chevron.right")
                        .font(pf(11, .semibold))
                }
                .foregroundColor(LoginTheme.onBg(scheme))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 11)
    }

    private var nav: some View {
        ZStack {
            Text(usePassword ? Tr("账号密码登录") : Tr("手机号登录"))
                .font(pf(18, .semibold))
                .foregroundColor(LoginTheme.onBg(scheme))
            HStack {
                Button {
                    focus = nil
                } label: {
                    Image(systemName: "chevron.left")
                        .font(pf(22, .regular))
                        .foregroundColor(LoginTheme.onBg(scheme))
                        .frame(width: 44, height: 52)
                }
                Spacer()
            }
        }
        .frame(height: 52)
    }

    private var panel: some View {
        VStack(spacing: 0) {
            if !usePassword {
                loginRow(label: Tr("国家/地区")) {
                    Spacer()
                    Text(country).font(pf(16)).foregroundColor(LoginTheme.inkSub(scheme))
                    Chevron(size: 9, line: 1.6, color: LoginTheme.inkSub(scheme))
                }
                HairLine(color: LoginTheme.ink(scheme).opacity(0.09))
                loginRow(label: Tr("手机号")) {
                    Text("+86").font(pf(17)).foregroundColor(LoginTheme.ink(scheme))
                    TextField("", text: $phone)
                        .focused($focus, equals: .phone)
                        .keyboardType(.numberPad)
                        .textContentType(.telephoneNumber)
                        .font(pf(17.5))
                        .foregroundColor(LoginTheme.ink(scheme))
                        .frame(height: 46)
                }
                HairLine(color: LoginTheme.ink(scheme).opacity(0.09))
                loginRow(label: Tr("验证码")) {
                    TextField("", text: $code)
                        .focused($focus, equals: .code)
                        .keyboardType(.numberPad)

                        .textContentType(.oneTimeCode)
                        .font(pf(17.5))
                        .foregroundColor(LoginTheme.ink(scheme))
                        .frame(height: 46)
                    Button {
                        sendCode()
                    } label: {
                        Text(codeSent ? Tr("已发送") : Tr("获取验证码"))
                            .font(pf(15, .medium))
                            .foregroundColor(codeSent ? LoginTheme.inkSub(scheme) : LoginTheme.accent)
                            .padding(.vertical, 6)
                    }
                }
            } else {
                loginRow(label: Tr("账号")) {
                    TextField("", text: $username)
                        .focused($focus, equals: .user)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .font(pf(17.5))
                        .foregroundColor(LoginTheme.ink(scheme))
                        .frame(height: 46)
                }
                HairLine(color: LoginTheme.ink(scheme).opacity(0.09))
                loginRow(label: Tr("密码")) {
                    SecureField("", text: $password)
                        .focused($focus, equals: .pass)

                        .autocorrectionDisabled(true)
                        .textInputAutocapitalization(.never)
                        .privacySensitive()
                        .font(pf(17.5))
                        .foregroundColor(LoginTheme.ink(scheme))
                        .frame(height: 46)
                }
            }
        }
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(LoginTheme.cardBg(scheme)))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .stroke(LoginTheme.ink(scheme).opacity(0.06), lineWidth: 0.8))
        .shadow(color: Color.black.opacity(LoginTheme.pageBg == nil ? 0 : 0.12), radius: 12, y: 5)
        .padding(.horizontal, 16)
    }

    private func loginRow<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 10.9) {
            Text(label)
                .font(pf(17))
                .foregroundColor(LoginTheme.ink(scheme))
                .frame(width: 74, alignment: .leading)
            content()
        }
        .padding(.horizontal, 18)
        .frame(height: 60)
    }

    private var foot: some View {
        VStack(spacing: 0) {
            Button {
                syncHistory.toggle()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: syncHistory ? "checkmark.circle.fill" : "circle")
                        .font(pf(15))
                        .foregroundColor(
                            syncHistory
                                ? CheckmarkVisual.blue
                                : LoginTheme.onBgSub(scheme)
                        )
                    Text(Tr("登录后同步最近的聊天记录"))
                        .font(pf(13.5))
                        .foregroundColor(LoginTheme.onBgSub(scheme))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
            }
            .padding(.bottom, 12.6)

            switchLink

            Button {
                submit()
            } label: {
                Text(busy ? Tr("登录中…") : Tr("同意并继续"))
                    .font(pf(17, .medium))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(RoundedRectangle(cornerRadius: 8)
                        .fill(busy ? LoginTheme.accent.opacity(0.6) : LoginTheme.accent))
            }
            .disabled(busy)

            Button {
                showServer = true
            } label: {
                Text(Lang.isJapanese
                     ? "サーバー \(server)・長押しで変更"
                     : (Lang.isEnglish ? "Server \(server) · Long-press to edit"
                                       : "服务器 \(server)（长按可改）"))
                    .font(pf(11))
                    .foregroundColor(LoginTheme.onBgSub(scheme).opacity(0.7))
            }
            .padding(.top, 10)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, max(16, L.safeBottom))
        .background(LoginTheme.bg(scheme))
    }

    private func sendCode() {
        let p = phone.trimmingCharacters(in: .whitespaces)
        if p.count < 5 { error = "请填写手机号"; return }
        error = nil
        Task {
            do {
                let dev = try await API.shared.phoneCode(phone: p)
                codeSent = true
                if let c = dev {
                    code = c
                    app.show(Lang.isJapanese ? "認証コード：\(c)" : "验证码：\(c)")
                } else {
                    app.show(Tr("验证码已发送"))
                }
            } catch {
                self.error = (error as? APIError)?.errorDescription ?? "发送失败"
            }
        }
    }

    private func submit() {
        busy = true
        error = nil
        Task {
            do {
                if usePassword {
                    let u = username.trimmingCharacters(in: .whitespaces)
                    if u.isEmpty || password.isEmpty { throw APIError.message("请填写账号和密码") }
                    try await app.login(username: u, password: password)
                } else {
                    let p = phone.trimmingCharacters(in: .whitespaces)
                    if p.isEmpty || code.isEmpty { throw APIError.message("请填写手机号和验证码") }
                    try await app.login(phone: p, code: code)

                    UserDefaults.standard.set(p, forKey: "chris.lastPhone")
                }
            } catch {
                self.error = (error as? APIError)?.errorDescription ?? "登录失败"
            }
            busy = false
        }
    }
}

struct ServerSheet: View {
    @Binding var server: String
    var onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(Tr("电脑的局域网地址（IP:端口）"))) {
            TextField(Tr("aa.x8iu.com（加密）"), text: $server)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .keyboardType(.numbersAndPunctuation)
                }
                Section(footer: Text(Tr("电脑上运行 CHRIS聊天，手机连同一个 Wi-Fi，用电脑的 IP 填这里。"))) {
                    EmptyView()
                }
            }
            .navigationTitle(Tr("服务器"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button(Tr("取消")) { dismiss() } }
                ToolbarItem(placement: .navigationBarTrailing) { Button(Tr("保存")) { onSave() } }
            }
        }
    }
}

struct CaptchaView: View {
    let svg: String
    var body: some View {
        Canvas { ctx, size in
            let sx = size.width / 160.0, sy = size.height / 64.0
            let groups = CaptchaView.parseGroups(svg)
            for g in groups {
                let color = Color(hexString: g.fill)
                for r in g.rects {
                    var p = Path(roundedRect: CGRect(x: r.x * sx, y: r.y * sy,
                                                     width: r.w * sx, height: r.h * sy),
                                 cornerRadius: r.rx * min(sx, sy))
                    if g.angle != 0 {
                        var t = CGAffineTransform(translationX: g.cx * sx, y: g.cy * sy)
                        t = t.rotated(by: g.angle * .pi / 180)
                        t = t.translatedBy(x: -g.cx * sx, y: -g.cy * sy)
                        p = p.applying(t)
                    }
                    ctx.fill(p, with: .color(color))
                }
            }
        }
        .background(Color.white)
    }

    struct Rect { var x, y, w, h, rx: CGFloat }
    struct Group { var fill: String; var angle: CGFloat; var cx, cy: CGFloat; var rects: [Rect] }

    static func parseGroups(_ svg: String) -> [Group] {
        var out: [Group] = []
        let ns = svg as NSString
        guard let gRe = try? NSRegularExpression(pattern: "<g\\s+fill=\"([^\"]+)\"([^>]*)>([\\s\\S]*?)</g>") else { return out }
        let rRe = try? NSRegularExpression(pattern: "<rect\\s+x=\"([-\\d.]+)\"\\s+y=\"([-\\d.]+)\"\\s+width=\"([-\\d.]+)\"\\s+height=\"([-\\d.]+)\"(?:\\s+rx=\"([-\\d.]+)\")?")
        let tRe = try? NSRegularExpression(pattern: "rotate\\(\\s*([-\\d.]+)\\s+([-\\d.]+)\\s+([-\\d.]+)\\s*\\)")
        gRe.enumerateMatches(in: svg, range: NSRange(location: 0, length: ns.length)) { m, _, _ in
            guard let m = m else { return }
            let fill = ns.substring(with: m.range(at: 1))
            let attrs = ns.substring(with: m.range(at: 2))
            let body = ns.substring(with: m.range(at: 3))
            var angle: CGFloat = 0, cx: CGFloat = 0, cy: CGFloat = 0
            if let tRe = tRe, let tm = tRe.firstMatch(in: attrs, range: NSRange(location: 0, length: (attrs as NSString).length)) {
                let a = attrs as NSString
                angle = CGFloat(Double(a.substring(with: tm.range(at: 1))) ?? 0)
                cx = CGFloat(Double(a.substring(with: tm.range(at: 2))) ?? 0)
                cy = CGFloat(Double(a.substring(with: tm.range(at: 3))) ?? 0)
            }
            var rects: [Rect] = []
            let bs = body as NSString
            rRe?.enumerateMatches(in: body, range: NSRange(location: 0, length: bs.length)) { rm, _, _ in
                guard let rm = rm else { return }
                func num(_ i: Int, _ d: Double) -> CGFloat { CGFloat(Double(bs.substring(with: rm.range(at: i))) ?? d) }
                rects.append(Rect(x: num(1, 0), y: num(2, 0), w: num(3, 0), h: num(4, 0), rx: num(5, 0)))
            }
            if !rects.isEmpty { out.append(Group(fill: fill, angle: angle, cx: cx, cy: cy, rects: rects)) }
        }
        return out
    }
}

private struct LoginPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.84 : 1)
            .animation(
                reduceMotion ? nil : .easeOut(duration: 0.10),
                value: configuration.isPressed
            )
    }
}

struct LoginView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    @FocusState private var focus: Field?

    private enum Field: Hashable { case phone, code, user, pass, regUser, regNick, regPass, regCap }

    @State private var isAgree = false
    @State private var showPair = false
    @State private var showTerms = false
    @State private var termsKind = 0
    @State private var sheet: Way? = nil
    @State private var appName = "我的App"
    @State private var logoPath: String?

    @State private var bgImage = ""

    @State private var themeTick = 0

    @State private var quickBusy = false

    @State private var error: String?

    @State private var avatarIndex = 0

    @State private var showVoiceLock = false

    @State private var showMoreWays = false

    @State private var diag = ""

    enum Way: String, Identifiable { case phone, password; var id: String { rawValue } }

    var body: some View {
        ZStack {
            loginBackground

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    loginBrandHeader
                        .padding(.top, max(56, L.safeTop + 34))

                    if let account = selectedLoginAccount {
                        loginAccountCard(account)
                            .padding(.top, 38)
                    } else {
                        Text(Tr("一个账号，连接消息、生活圈与重要的人"))
                            .font(pfStyled(size: 15, weight: .regular))
                            .foregroundColor(LoginTheme.inkSub(colorScheme))
                            .lineSpacing(4)
                            .padding(.top, 18)
                    }

                    loginActions
                        .padding(.top, 38)

                    loginAgreement
                        .padding(.top, 24)

                    if let e = error {
                        Text(UiLanguageText(e))
                            .font(pfStyled(size: 13))
                            .foregroundColor(C.red)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 12)
                    }

                    loginFooter
                        .padding(.top, 34)
                }
                .frame(maxWidth: 520, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.horizontal, 24)
                .padding(.bottom, max(28, L.safeBottom + 20))
                .frame(minHeight: UIScreen.main.bounds.height - 20, alignment: .top)
            }
            .scrollContentBackground(.hidden)
        }
        .sheet(isPresented: $showPair) { PairSheet() }
        .sheet(isPresented: $showTerms) { TermsSheet(kind: termsKind) }
        .sheet(isPresented: $showVoiceLock) {

            VoiceUnlockView { voiceLoginPassed() }
        }
        .sheet(item: $sheet) { w in
            if w == .phone { PhoneLoginView() } else { AccountLoginSheet(mode: w) }
        }
        .sheet(isPresented: $showMoreWays) {
            LoginWaysSheet(
                onPhone: { openWay(.phone) },
                onPassword: { openWay(.password) },
                onFace: {
                    if requireAgree() {
                        showMoreWays = false
                        afterSheet { faceLogin() }
                    }
                },
                onVoice: {
                    if requireAgree() {
                        showMoreWays = false
                        afterSheet { voiceLogin() }
                    }
                }
            )
        }
        .onAppear {
            Task {
                await loadLoginBranding()
            }
        }
    }

    private var selectedLoginAccount: SavedAccount? {
        guard !app.accounts.isEmpty else { return nil }
        return app.accounts[min(max(0, avatarIndex), app.accounts.count - 1)]
    }

    private var loginBrandHeader: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Text(Tr("欢迎回来"))
                    .font(pfStyled(size: 14, weight: .medium))
                    .tracking(0.5)
                    .foregroundColor(LoginTheme.inkSub(colorScheme))

                Text(appName)
                    .font(systemTextFont(34, .bold, relativeTo: .largeTitle))
                    .tracking(-0.8)
                    .foregroundColor(LoginTheme.ink(colorScheme))
                    .lineLimit(2)
                    .minimumScaleFactor(0.78)

                Text(Tr("登录后同步最近的聊天记录"))
                    .font(pfStyled(size: 15))
                    .foregroundColor(LoginTheme.inkSub(colorScheme))
            }

            Spacer(minLength: 10)

            Group {
                if let p = logoPath {
                    RemoteImage(path: p, icon: "message.fill", mode: .fill)
                } else if let img = AppIconImage.image {
                    Image(uiImage: img).resizable()
                } else {
                    Image(systemName: "message.fill")
                        .font(.system(size: 25, weight: .semibold))
                        .foregroundColor(LoginTheme.accent)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(LoginTheme.accent.opacity(0.10))
                }
            }
            .frame(width: 62, height: 62)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(LoginTheme.ink(colorScheme).opacity(0.07), lineWidth: 0.6)
            }
        }
    }

    private func loginAccountCard(_ account: SavedAccount) -> some View {
        HStack(spacing: 13) {
                Group {
                    if !account.avatar.isEmpty {
                        RemoteImage(path: account.avatar,
                                    icon: "person.fill",
                                    mode: .fill)
                    } else {
                        Circle()
                            .fill(LoginTheme.accent.opacity(0.13))
                            .overlay {
                                Text(String(account.nickname.prefix(1)))
                                    .font(pfStyled(size: 20, weight: .semibold))
                                    .foregroundColor(LoginTheme.accent)
                            }
                    }
                }
                .frame(width: 48, height: 48)
                .clipShape(Circle())

                VStack(alignment: .leading, spacing: 3) {
                    Text(account.nickname)
                        .font(systemTextFont(17, .semibold, relativeTo: .headline))
                        .foregroundColor(LoginTheme.ink(colorScheme))
                        .lineLimit(1)
                    Text("@" + account.username)
                        .font(pfStyled(size: 12.5, design: .monospaced))
                        .tracking(0.25)
                        .foregroundColor(LoginTheme.inkSub(colorScheme))
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                if app.accounts.count > 1 {
                    Button {
                        withAnimation(.easeOut(duration: 0.18)) {
                            avatarIndex = (avatarIndex + 1) % app.accounts.count
                        }
                    } label: {
                        Text(Tr("切换"))
                            .font(pfStyled(size: 12.5, weight: .medium))
                            .foregroundColor(LoginTheme.inkSub(colorScheme))
                            .padding(.horizontal, 9)
                            .frame(height: 28)
                            .background(
                                LoginTheme.ink(colorScheme).opacity(0.055),
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                } else {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(LoginTheme.accent)
                }
            }
            .padding(14)
            .background(
                LoginTheme.cardBg(colorScheme),
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(LoginTheme.ink(colorScheme).opacity(0.065), lineWidth: 0.7)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                quickLogin(account: account)
            }
            .accessibilityAddTraits(.isButton)
    }

    private var loginActions: some View {
        VStack(spacing: 0) {
            Button {
                guard requireAgree() else { return }
                if let account = selectedLoginAccount {
                    quickLogin(account: account)
                } else {
                    openWay(.phone)
                }
            } label: {
                HStack(spacing: 8) {
                    if quickBusy {
                        ProgressView().tint(.white)
                    }
                    Text(selectedLoginAccount == nil
                         ? Tr("手机号登录")
                         : Tr("登录"))
                        .font(pfStyled(size: 17, weight: .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(
                    LoginTheme.accent.opacity(quickBusy ? 0.66 : 1),
                    in: Capsule()
                )
            }
            .buttonStyle(LoginPressStyle())
            .disabled(quickBusy)

            HStack(spacing: 18) {
                Button { openWay(.password) } label: {
                    Text(Tr("账号密码登录"))
                        .font(pfStyled(size: 14, weight: .medium))
                        .foregroundColor(LoginTheme.ink(colorScheme))
                }
                .buttonStyle(.plain)

                Rectangle()
                    .fill(LoginTheme.ink(colorScheme).opacity(0.12))
                    .frame(width: 1, height: 12)

                Button { showMoreWays = true } label: {
                    Text(Tr("更多登录方式"))
                        .font(pfStyled(size: 14, weight: .medium))
                        .foregroundColor(LoginTheme.inkSub(colorScheme))
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 18)
        }
    }

    private var loginAgreement: some View {
        HStack(alignment: .top, spacing: 9) {
            Button { isAgree.toggle() } label: {
                Circle()
                    .stroke(
                        isAgree
                            ? Color(hex: 0xFF3B30)
                            : LoginTheme.disabledGray,
                        lineWidth: 1.3
                    )
                    .background(
                        Circle().fill(
                            isAgree ? Color(hex: 0xFF3B30) : Color.clear
                        )
                    )
                    .frame(width: 18, height: 18)
                    .overlay {
                        if isAgree {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
            }
            .buttonStyle(.plain)

            Text(.init(Tr("我已阅读并同意 [《用户协议》](terms://0) 和 [《隐私政策》](terms://1)")))
                .font(pfStyled(size: 12.5))
                .foregroundColor(LoginTheme.inkSub(colorScheme))
                .tint(Color(hex: 0xFF3B30))
                .environment(\.openURL, OpenURLAction { url in
                    if url.scheme == "terms" {
                        termsKind = Int(url.host ?? "0") ?? 0
                        showTerms = true
                    }
                    return .handled
                })
        }
    }

    private var loginFooter: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 5) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 11))
                Text(Tr("全程 HTTPS 加密传输"))
                    .font(pfStyled(size: 11.5))
            }
            .foregroundColor(LoginTheme.inkSub(colorScheme).opacity(0.82))

            HStack {
                Text("V1.0.0")
                Spacer()
                Button {
                    showServerDiagnostics()
                } label: {
                    Text(Tr("连接诊断"))
                }
            }
            .font(pfStyled(size: 10.5))
            .foregroundColor(LoginTheme.inkSub(colorScheme).opacity(0.62))

            if !diag.isEmpty {
                Text(diag)
                    .font(pfStyled(size: 10.5, design: .monospaced))
                    .foregroundColor(LoginTheme.inkSub(colorScheme))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        LoginTheme.ink(colorScheme).opacity(0.045),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                    )
            }
        }
    }

    private func showServerDiagnostics() {
        diag = "诊断中…"
        Task {
            var lines: [String] = []
            let saved = UserDefaults.standard.string(forKey: "chris.server") ?? "(空)"
            lines.append("缓存地址: \(saved)")
            lines.append("主入口: \(API.shared.server)")
            lines.append("候选: " + API.shared.diagCandidates.joined(separator: " → "))
            let host = String(API.shared.server.split(separator: ":").first ?? "")
            let ips = API.resolve(host)
            lines.append("DNS(\(host)): " + (ips.isEmpty ? "解析不出来" : ips.joined(separator: ", ")))
            lines.append("请求: " + (await API.shared.probe("/api/version")))
            lines.append("公网 apple: " + (await API.shared.probeAbsolute("https://www.apple.com/")))
            let br = await API.shared.probeText(API.shared.base + "/api/branding", 1500)
            if let r = br.range(of: "iceServers") {
                lines.append("ICE: " + String(String(br[r.lowerBound...]).prefix(110)))
            } else {
                lines.append("ICE: " + String(br.prefix(80)))
            }
            diag = lines.joined(separator: "\n")
        }
    }

    private func loadLoginBranding() async {
        for attempt in 0..<4 {
            if let b = await API.shared.branding() {
                LoginTheme.apply(b)

                app.sliderLogin = b.sliderLogin ?? true
                if let n = b.harmonyLogin?.appName ?? b.login?.appName ?? b.appName, !n.isEmpty { appName = n }
                if let lg = b.harmonyLogin?.logo ?? b.login?.logo ?? b.logo, !lg.isEmpty { logoPath = lg }
                bgImage = b.login?.bgImage ?? ""
                themeTick += 1
                return
            }
            if attempt < 3 { try? await Task.sleep(nanoseconds: 1_500_000_000) }
        }
    }

    private var avatarPager: some View {
        VStack(spacing: 8) {
            if app.accounts.isEmpty {

                Group {
                    if let p = logoPath {
                        RemoteImage(path: p, icon: "message.fill", mode: .fill)
                    } else if let img = AppIconImage.image {
                        Image(uiImage: img).resizable()
                    } else {
                        Circle().foregroundColor(.gray.opacity(0.2))
                    }
                }
                .frame(width: 80, height: 80)
                .clipShape(Circle())
            } else {
                HStack(spacing: 6) {
                    if app.accounts.count > 1 {
                        Button { withAnimation { avatarIndex = max(0, avatarIndex - 1) } } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(avatarIndex > 0 ? LoginTheme.accent : LoginTheme.disabledGray)
                                .frame(width: 30, height: 60)
                        }
                        .disabled(avatarIndex <= 0)
                    }
                    TabView(selection: $avatarIndex) {
                    ForEach(Array(app.accounts.enumerated()), id: \.element.id) { idx, acc in
                        Group {
                            if !acc.avatar.isEmpty {
                                RemoteImage(path: acc.avatar, icon: "person.fill", mode: .fill)
                            } else {
                                Circle().fill(LoginTheme.accent.opacity(0.25))
                                    .overlay(Text(String(acc.nickname.prefix(1)))
                                        .font(pfStyled(size: 30, weight: .semibold))
                                        .foregroundColor(LoginTheme.accent))
                            }
                        }
                        .frame(width: 80, height: 80)
                        .clipShape(Circle())
                        .contentShape(Circle())
                        .onTapGesture { quickLogin(account: acc) }
                        .tag(idx)
                    }
                }
                    .tabViewStyle(.page(indexDisplayMode: app.accounts.count > 1 ? .always : .never))
                    .frame(height: 108)
                    .frame(maxWidth: app.accounts.count > 1 ? .infinity : 96)
                    if app.accounts.count > 1 {
                        Button { withAnimation { avatarIndex = min(app.accounts.count - 1, avatarIndex + 1) } } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(avatarIndex < app.accounts.count - 1 ? LoginTheme.accent : LoginTheme.disabledGray)
                                .frame(width: 30, height: 60)
                        }
                        .disabled(avatarIndex >= app.accounts.count - 1)
                    }
                }

                if app.accounts.count > 1 {
                    Text(Tr("← 左右滑动切换账号，点头像直接登录 →"))
                        .font(pfStyled(size: 11))
                        .foregroundColor(LoginTheme.sub ?? .secondary)
                } else {
                    Text(quickBusy ? Tr("正在登录…") : Tr("点一下头像，快捷登录"))
                        .font(pfStyled(size: 12))
                        .foregroundColor(LoginTheme.accent)
                }
                Text(app.accounts[min(avatarIndex, app.accounts.count - 1)].nickname)
                    .font(pfStyled(size: 13))
                    .foregroundColor(LoginTheme.sub ?? .secondary)
            }
        }
        .onChange(of: app.accounts.count) { _ in clampAvatarIndex() }
    }

    private func clampAvatarIndex() {
        let maxIdx = max(0, app.accounts.count - 1)
        if avatarIndex > maxIdx { avatarIndex = maxIdx }
    }

    private var loginBackground: some View {
        ZStack {
            if !bgImage.isEmpty {
                RemoteImage(path: bgImage, icon: "photo", mode: .fill)
                    .ignoresSafeArea()
                C.pageBg.opacity(0.30).ignoresSafeArea()
            } else {
                C.pageBg.ignoresSafeArea()
            }
        }
        .id(themeTick)
    }

    func loginWithWechat() {

        showPair = true
    }

    @discardableResult
    private func requireAgree() -> Bool {
        if isAgree { return true }
        error = "请先勾选并同意《用户协议》和《隐私政策》"
        return false
    }

    private func afterSheet(_ run: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { run() }
    }

    private func openWay(_ w: Way) {
        guard requireAgree() else { return }
        showMoreWays = false
        afterSheet { sheet = w }
    }

    private var hasSavedLogin: Bool {
        !API.shared.token.isEmpty || !app.lastAvatar.isEmpty
    }

    private func faceLogin() {
        guard !quickBusy else { return }
        let ctx = LAContext()
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err) else {
            error = "这台设备还不能用人脸识别（要先在密码登录里登过一次，且手机支持 Face ID）"
            return
        }
        let list = app.accounts
        guard !list.isEmpty else {
            error = "先用密码或手机号登录一次，之后就能刷脸进"
            return
        }
        let acc = list[min(avatarIndex, list.count - 1)]
        quickBusy = true
        error = nil
        ctx.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics,
                           localizedReason: "刷脸登录 CHRIS") { ok, _ in
            DispatchQueue.main.async {
                quickBusy = false
                if ok { quickLogin(account: acc) }
                else { error = "人脸没认出来，或者你取消了" }
            }
        }
    }

    private func quickLogin(account: SavedAccount? = nil) {
        guard requireAgree() else { return }
        guard !quickBusy else { return }
        quickBusy = true
        error = nil
        Task {
            let saved = account.map { AccountStore.token(for: $0.username) } ?? ""
            let ok = await app.quickLogin(token: saved.isEmpty ? nil : saved,
                                          username: account?.username,
                                          switchingAccount: account != nil)
            quickBusy = false
            if !ok { error = "登录状态已过期，请重新输入密码登录" }
        }
    }

    private func voiceLogin() {
        guard !quickBusy else { return }
        guard VoiceLockStore.enabled else {
            error = "这台手机还没开通声音锁：先用密码登录一次，再到 我 → 设置 → 账号与安全 → 声音锁 里开通"
            return
        }
        guard !app.accounts.isEmpty else {
            error = "先用密码登录一次，之后就能用声音锁进"
            return
        }
        error = nil
        showVoiceLock = true
    }

    private func voiceLoginPassed() {
        let list = app.accounts
        guard !list.isEmpty else { return }
        let bound = VoiceLockStore.boundUser
        let acc = list.first(where: { $0.username == bound }) ?? list[min(avatarIndex, list.count - 1)]
        if let i = list.firstIndex(where: { $0.username == acc.username }) { avatarIndex = i }
        quickLogin(account: acc)
    }
}

struct AccountLoginSheet: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @FocusState private var focus: Field?

    private enum Field: Hashable { case phone, code, user, pass }

    var mode: LoginView.Way

    @State private var phone = ""
    @State private var code = ""
    @State private var username = ""
    @State private var password = ""
    @State private var busy = false
    @State private var error: String?
    @State private var showReg = false
    @State private var showUnfreeze = false
    @State private var showReset = false

    @State private var sliderTicket = ""
    @State private var captchaKey = 0

    @State private var showSlider = false

    @State private var showPassword = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    if mode == .phone {
                        row { TextField(Tr("手机号"), text: $phone).keyboardType(.numberPad).focused($focus, equals: .phone)
                            .foregroundColor(LoginTheme.ink(colorScheme)) }
                        HairLine(color: C.navLine)
                        row {
                            TextField(Tr("验证码"), text: $code).keyboardType(.numberPad).focused($focus, equals: .code)
                                .foregroundColor(LoginTheme.ink(colorScheme))
                            Button(Tr("获取验证码")) { sendCode() }
                                .font(pfStyled(14)).foregroundColor(C.loginGreen)
                        }
                    } else {
                        row { TextField(Tr("账号 / 用户名"), text: $username).focused($focus, equals: .user)
                            .foregroundColor(LoginTheme.ink(colorScheme))
                            .textInputAutocapitalization(.never).autocorrectionDisabled(true) }
                        HairLine(color: C.navLine)

                        row {
                            Group {
                                if showPassword {
                                    TextField(Tr("密码"), text: $password)
                                } else {
                                    SecureField(Tr("密码"), text: $password)
                                }
                            }
                            .focused($focus, equals: .pass)
                            .autocorrectionDisabled(true)
                            .textInputAutocapitalization(.never)
                            .privacySensitive()
                            .foregroundColor(LoginTheme.ink(colorScheme))

                            Button {
                                let wasFocus = (focus == .pass)
                                showPassword.toggle()
                                if wasFocus {
                                    DispatchQueue.main.async { focus = .pass }
                                }
                            } label: {
                                Image(systemName: showPassword ? "eye.slash" : "eye")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(LoginTheme.ink(colorScheme).opacity(0.45))
                                    .frame(width: 34, height: 34)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if let e = error {
                        Text(UiLanguageText(e)).font(pfStyled(size: 13)).foregroundColor(C.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 12)
                    }

                    if isBanned {
                        Button {
                            app.show(error ?? Tr("该账号已被限制登录，请通过客服提交申诉"))
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "exclamationmark.shield.fill")
                                Text(Tr("账号已被限制登录 · 查看处罚说明"))
                            }
                            .font(pfStyled(size: 14, weight: .medium))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(LoginTheme.accent2)
                            .cornerRadius(14)
                        }
                        .padding(.top, 12)
                    }

                    if isFrozen {
                        Button {
                            showUnfreeze = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "snowflake")
                                Text(Tr("账号被冻结了？点这里自助解冻"))
                            }
                            .font(pfStyled(size: 14, weight: .medium))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(LoginTheme.accent2)
                            .cornerRadius(14)
                        }
                        .padding(.top, 12)
                    }
                    Button { submit() } label: {
                        HStack(spacing: 8) {
                            if busy { ProgressView().progressViewStyle(.circular).tint(.white) }
                            Text(busy ? Tr("请稍候…") : Tr("登 录")).font(pfStyled(size: 16, weight: .medium))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(LoginTheme.accent, in: Capsule())
                    }
                    .disabled(busy)
                    .padding(.top, 20)

                    if mode == .password {
                        HStack(spacing: 16) {

                            Button(Tr("忘记密码？")) { showReset = true }
                            Text("·").foregroundColor(C.subLabel)
                            Button(Tr("还没有账号？去注册")) { showReg = true }
                        }
                        .font(pfStyled(size: 13)).foregroundColor(LoginTheme.accent2)
                        .padding(.top, 16)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
            }
            .background(C.pageBg.ignoresSafeArea())
            .navigationTitle(mode == .phone ? Tr("手机号登录") : Tr("账号密码登录"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button(Tr("取消")) { dismiss() } }
            }
            .sheet(isPresented: $showReg) { RegisterSheet() }

            .sheet(isPresented: $showSlider) {
                SliderSheet(freshKey: captchaKey, onPass: { t in
                    sliderTicket = t
                    error = nil
                    submit()
                })
            }
            .sheet(isPresented: $showReset) { ResetPasswordSheet() }
            .sheet(isPresented: $showUnfreeze) {
                UnfreezeSheet().environmentObject(app)
            }
        }
    }

    private var isBanned: Bool {
        let e = error ?? ""
        return e.contains("禁用") || e.contains("封禁")
    }

    private var isFrozen: Bool {
        (error ?? "").contains("冻结")
    }

    private func row<Content: View>(@ViewBuilder _ c: () -> Content) -> some View {
        HStack(spacing: 8) { c() }
            .font(pfStyled(15))
            .frame(height: 54).padding(.horizontal, 14)
            .background(C.cardBg)
    }

    private func sendCode() {
        let p = phone.trimmingCharacters(in: .whitespaces)
        if p.count < 5 { error = "请填写手机号"; return }
        error = nil
        Task {
            do {
                if let dev = try await API.shared.phoneCode(phone: p) {
                    code = dev
                    app.show(Lang.isJapanese ? "認証コード：\(dev)" : "验证码：\(dev)")
                } else { app.show(Tr("验证码已发送")) }
            } catch { self.error = (error as? APIError)?.errorDescription ?? "发送失败" }
        }
    }

    private func submit() {
        busy = true; error = nil
        Task {
            do {
                if mode == .phone {
                    let p = phone.trimmingCharacters(in: .whitespaces)
                    if p.isEmpty || code.isEmpty { throw APIError.message("请填写手机号和验证码") }
                    try await app.login(phone: p, code: code)
                } else {
                    let u = username.trimmingCharacters(in: .whitespaces)
                    if u.isEmpty || password.isEmpty { throw APIError.message("请填写账号和密码") }

                    try await app.login(username: u, password: password, sliderTicket: sliderTicket)
                }
                dismiss()
            } catch APIError.needSlider {

                sliderTicket = ""
                captchaKey += 1
                showSlider = true
                error = nil
            } catch {
                let msg = (error as? APIError)?.errorDescription ?? "登录失败"
                self.error = msg

                if msg.contains("滑动验证") || msg.contains("安全验证") {
                    sliderTicket = ""
                    captchaKey += 1
                }
            }
            busy = false
        }
    }
}

struct UnbanSheet: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    let preUser: String
    let prePass: String

    @State private var username = ""
    @State private var password = ""
    @State private var idCard = ""
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(Tr("账号被管理员禁用后，可以在这里用身份证号自己解开。号码要真实合法（18 位，最后一位可能是 X）。同一张身份证只能绑定一个账号，解封动作会写进后台审计日志。"))
                        .font(pfStyled(size: 12.5))
                        .foregroundColor(.secondary)
                        .padding(.bottom, 14)

                    field { TextField(Tr("被封的账号（用户名 / 手机号）"), text: $username)
                        .textInputAutocapitalization(.never).autocorrectionDisabled(true) }
                    HairLine(color: C.navLine)
                    field { SecureField(Tr("该账号的密码"), text: $password)
                        .autocorrectionDisabled(true)
                        .textInputAutocapitalization(.never)
                        .privacySensitive() }
                    HairLine(color: C.navLine)
                    field { TextField(Tr("身份证号（18 位）"), text: $idCard)
                        .textInputAutocapitalization(.characters).autocorrectionDisabled(true) }

                    if let e = error {
                        Text(UiLanguageText(e)).font(pfStyled(size: 13)).foregroundColor(C.red)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 12)
                    }

                    Button { submit() } label: {
                        HStack(spacing: 8) {
                            if busy { ProgressView().progressViewStyle(.circular).tint(.white) }
                            Text(busy ? Tr("正在核验…") : Tr("提交并解封")).font(pfStyled(size: 16, weight: .medium))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(LoginTheme.accent, in: Capsule())
                    }
                    .disabled(busy)
                    .padding(.top, 20)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
            }
            .background(C.pageBg.ignoresSafeArea())
            .navigationTitle(Tr("身份证自助解封"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button(Tr("取消")) { dismiss() } }
            }
        }
        .onAppear {
            if username.isEmpty { username = preUser }
            if password.isEmpty { password = prePass }
        }
    }

    private func field<Content: View>(@ViewBuilder _ c: () -> Content) -> some View {
        HStack(spacing: 8) { c() }
            .font(pfStyled(15))
            .frame(height: 54).padding(.horizontal, 14)
            .background(C.cardBg)
    }

    private func submit() {
        let u = username.trimmingCharacters(in: .whitespaces)
        let idc = idCard.trimmingCharacters(in: .whitespaces).uppercased()
        if u.isEmpty { error = "请填写被封的账号"; return }
        if password.isEmpty { error = "请填写账号密码"; return }
        if idc.count != 18 { error = "身份证要 18 位，最后一位可以是 X"; return }
        busy = true; error = nil
        Task {
            do {
                let user = try await API.shared.unban(username: u, password: password, idCard: idc)
                await app.finishLogin(user)
                app.show(Tr("解封成功，已登录"))
                dismiss()
            } catch { self.error = (error as? APIError)?.errorDescription ?? "解封失败" }
            busy = false
        }
    }
}

struct RegisterSheet: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    private enum Field: Hashable {
        case username, nickname, password, phone, code, captcha
    }
    private enum Mode {
        case account, phone
    }

    @State private var mode: Mode = .account
    @State private var username = ""
    @State private var nickname = ""
    @State private var password = ""
    @State private var phone = UserDefaults.standard.string(forKey: "chris.lastPhone") ?? ""
    @State private var code = ""
    @State private var captcha = ""
    @State private var captchaId = ""
    @State private var captchaSVG = ""
    @State private var loadingCaptcha = false
    @State private var needsManualCaptcha = false
    @State private var showPassword = false
    @State private var countdown = 0
    @State private var codeSent = false
    @State private var busy = false
    @State private var error: String?
    @State private var sliderTicket = ""
    @State private var sliderSeed = 0
    @State private var showSlider = false
    @State private var registrationRequestId = UUID().uuidString
    @State private var countdownTask: Task<Void, Never>?
    @FocusState private var focus: Field?

    private var validPhone: Bool {
        phone.range(of: #"^1[3-9]\d{9}$"#, options: .regularExpression) != nil
    }

    private var validUsername: Bool {
        username.range(of: #"^[A-Za-z0-9_]{3,24}$"#, options: .regularExpression) != nil
    }

    private var canSubmit: Bool {
        guard !busy else { return false }
        switch mode {
        case .account:
            return validUsername
                && password.count >= 6
                && validPhone
                && codeSent
                && code.count == 6
        case .phone:
            return validPhone && codeSent && code.count == 6
        }
    }

    private var registrationGreen: Color {
        Color(hex: 0x06C755)
    }

    private var registrationCanvas: Color {
        Color.dyn(0xF7F8FA, 0x111111)
    }

    private var registrationField: Color {
        scheme == .dark ? Color(hex: 0x1E1E1E) : .white
    }

    private var registrationLine: Color {
        scheme == .dark ? Color(hex: 0x333333) : Color(hex: 0xE5E7EB)
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    registrationHeader
                    registrationModeTabs

                    Group {
                        if mode == .account {
                            accountRegistrationForm
                        } else {
                            phoneRegistrationForm
                        }
                    }
                    .transition(.opacity.combined(with: .move(edge: .bottom)))

                    if let error {
                        Text(UiLanguageText(error))
                            .font(pfStyled(size: 13))
                            .foregroundColor(C.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    submitButton

                    HStack(spacing: 7) {
                        Image(systemName: "lock.shield.fill")
                        Text(mode == .account
                             ? Tr("密码只保存加密哈希，短信验证仅用于本次注册")
                             : Tr("验证码仅用于本次注册 · 加密传输"))
                    }
                    .font(pfStyled(size: 11.5))
                    .foregroundColor(C.subLabel)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 2)
                }
                .padding(.horizontal, 22)
                .padding(.top, 18)
                .padding(.bottom, max(24, L.safeBottom))
            }
            .background(registrationCanvas.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(Tr("创建账号"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarLeading) { Button(Tr("取消")) { dismiss() } } }
        }
        .sheet(isPresented: $showSlider) {
            SliderSheet(freshKey: sliderSeed) { ticket in
                sliderTicket = ticket
                showSlider = false
                requestCode()
            }
        }
        .onDisappear { countdownTask?.cancel() }
    }

    private var canRequestCode: Bool {
        validPhone && countdown == 0 && !busy
    }

    private var registrationHeader: some View {
        VStack(spacing: 13) {
            Group {
                if let icon = AppIconImage.image {
                    Image(uiImage: icon)
                        .resizable()
                        .interpolation(.high)
                } else {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.system(size: 29, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(registrationGreen)
                }
            }
            .frame(width: 72, height: 72)
            .clipShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
            .shadow(color: registrationGreen.opacity(0.18), radius: 14, y: 6)

            VStack(spacing: 7) {
                Text((Lang.isEnglish || Lang.isRussian) ? "Star chat" : "星言")
                    .font(pfStyled(size: 25, weight: .bold))
                    .foregroundColor(C.label)
                Text(Tr("用星言号或手机号创建，短信验证后即可登录"))
                    .font(pfStyled(size: 13))
                    .foregroundColor(C.subLabel)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, 14)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private var registrationModeTabs: some View {
        HStack(spacing: 24) {
            registrationTab(Tr("星言号注册"), selected: mode == .account) {
                mode = .account
                error = nil
            }
            registrationTab(Tr("手机号注册"), selected: mode == .phone) {
                mode = .phone
                error = nil
            }
            Spacer(minLength: 0)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(registrationLine)
                .frame(height: 0.6)
        }
    }

    private func registrationTab(_ title: String,
                                 selected: Bool,
                                 action: @escaping () -> Void) -> some View {
        Button {
            SystemHaptics.selection()
            action()
        } label: {
            VStack(spacing: 9) {
                Text(title)
                    .font(pfStyled(size: 14.5, weight: selected ? .semibold : .regular))
                    .foregroundColor(selected ? registrationGreen : C.subLabel)
                Rectangle()
                    .fill(selected ? registrationGreen : Color.clear)
                    .frame(height: 2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.985))
    }

    private var accountRegistrationForm: some View {
        VStack(alignment: .leading, spacing: 14) {
            registrationField(Tr("星言号")) {
                HStack(spacing: 6) {
                    Text("@")
                        .foregroundColor(C.subLabel)
                    TextField(Tr("3-24 位字母、数字或下划线"), text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textContentType(.username)
                        .focused($focus, equals: .username)
                        .onChange(of: username) { value in
                            username = String(value
                                .filter { $0.isLetter || $0.isNumber || $0 == "_" }
                                .prefix(24))
                            error = nil
                        }
                }
            }

            Text(Tr("注册后可直接使用这个星言号登录"))
                .font(pfStyled(size: 11.5))
                .foregroundColor(C.subLabel)
                .padding(.leading, 2)
                .padding(.top, -5)

            registrationField(Tr("登录密码")) {
                HStack(spacing: 8) {
                    Group {
                        if showPassword {
                            TextField(Tr("至少 6 位"), text: $password)
                        } else {
                            SecureField(Tr("至少 6 位"), text: $password)
                        }
                    }
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textContentType(.newPassword)
                    .focused($focus, equals: .password)
                    .onChange(of: password) { _ in error = nil }

                    Button { showPassword.toggle() } label: {
                        Image(systemName: showPassword ? "eye.slash" : "eye")
                            .foregroundColor(C.subLabel)
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(XDesignPressStyle(scale: 0.94))
                }
            }

            registrationField(Tr("昵称")) {
                TextField(Tr("可留空，默认使用星言号"), text: $nickname)
                    .focused($focus, equals: .nickname)
                    .onChange(of: nickname) { value in
                        nickname = String(value.prefix(24))
                        error = nil
                    }
            }

            accountPhoneFields

            if needsManualCaptcha {
                VStack(alignment: .leading, spacing: 7) {
                    Text(Tr("安全验证"))
                        .font(pfStyled(size: 12.5, weight: .medium))
                        .foregroundColor(C.subLabel)

                    HStack(spacing: 10) {
                        TextField(Tr("请输入验证码"), text: $captcha)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .focused($focus, equals: .captcha)
                            .onChange(of: captcha) { value in
                                captcha = String(value
                                    .filter { $0.isLetter || $0.isNumber }
                                    .uppercased()
                                    .prefix(4))
                                error = nil
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 54)
                            .background(registrationField)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(registrationLine, lineWidth: 0.6))

                        Button { loadCaptcha() } label: {
                            Group {
                                if !captchaSVG.isEmpty {
                                    CaptchaView(svg: captchaSVG)
                                } else if loadingCaptcha {
                                    ProgressView()
                                        .tint(registrationGreen)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                        .background(Color.white)
                                } else {
                                    Text(Tr("换一张"))
                                        .font(pfStyled(size: 12.5, weight: .medium))
                                        .foregroundColor(registrationGreen)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                }
                            }
                            .frame(width: 116, height: 46)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(registrationLine, lineWidth: 0.6))
                        }
                        .buttonStyle(XDesignPressStyle(scale: 0.97))
                        .disabled(loadingCaptcha || busy)
                    }
                }
            } else {
                Text(Tr("星言号、密码和手机号短信验证即可注册，不显示图形字母验证码。"))
                    .font(pfStyled(size: 11.5))
                    .foregroundColor(C.subLabel)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 2)
            }
        }
    }

    private var accountPhoneFields: some View {
        Group {
            registrationField(Tr("手机号")) {
                HStack(spacing: 10) {
                    Text("+86").foregroundColor(C.label)
                    Rectangle()
                        .fill(registrationLine)
                        .frame(width: 0.7, height: 20)
                    TextField(Tr("请输入手机号"), text: $phone)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                        .focused($focus, equals: .phone)
                        .onChange(of: phone) { value in
                            phone = String(value.filter(\.isNumber).prefix(11))
                            error = nil
                        }
                }
            }

            registrationField(Tr("短信验证码")) {
                HStack(spacing: 10) {
                    TextField(Tr("6 位短信验证码"), text: $code)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .focused($focus, equals: .code)
                        .onChange(of: code) { value in
                            code = String(value.filter(\.isNumber).prefix(6))
                            error = nil
                        }
                    Button(countdown > 0
                           ? "\(countdown) 秒"
                           : (codeSent ? Tr("重新获取") : Tr("获取验证码"))) {
                        requestCode()
                    }
                    .font(pfStyled(13.5, .medium))
                    .foregroundColor(canRequestCode ? registrationGreen : C.subLabel)
                    .disabled(!canRequestCode)
                    .buttonStyle(XDesignPressStyle(scale: 0.97))
                }
            }
        }
    }

    private var phoneRegistrationForm: some View {
        VStack(alignment: .leading, spacing: 14) {
            registrationField(Tr("手机号")) {
                HStack(spacing: 10) {
                    Text("+86")
                        .foregroundColor(C.label)
                    Rectangle()
                        .fill(registrationLine)
                        .frame(width: 0.7, height: 20)
                    TextField(Tr("请输入手机号"), text: $phone)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                        .focused($focus, equals: .phone)
                        .onChange(of: phone) { value in
                            phone = String(value.filter(\.isNumber).prefix(11))
                            error = nil
                        }
                }
            }

            registrationField(Tr("短信验证码")) {
                HStack(spacing: 10) {
                    TextField(Tr("6 位短信验证码"), text: $code)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .focused($focus, equals: .code)
                        .onChange(of: code) { value in
                            code = String(value.filter(\.isNumber).prefix(6))
                            error = nil
                        }
                    Button(countdown > 0
                           ? "\(countdown) 秒"
                           : (codeSent ? Tr("重新获取") : Tr("获取验证码"))) {
                        requestCode()
                    }
                    .font(pfStyled(13.5, .medium))
                    .foregroundColor(canRequestCode ? registrationGreen : C.subLabel)
                    .disabled(!canRequestCode)
                    .buttonStyle(XDesignPressStyle(scale: 0.97))
                }
            }

            Text(Tr("手机号验证后自动生成星言号，之后可用手机号或星言号登录。"))
                .font(pfStyled(size: 11.5))
                .foregroundColor(C.subLabel)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, 2)
        }
    }

    private func registrationField<Content: View>(_ title: String,
                                                   @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(pfStyled(size: 12.5, weight: .medium))
                .foregroundColor(C.subLabel)

            content()
                .font(pfStyled(size: 16.5))
                .foregroundColor(C.label)
                .tint(registrationGreen)
                .padding(.horizontal, 14)
                .frame(minHeight: 54)
                .background(registrationField)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(registrationLine, lineWidth: 0.6))
                .shadow(color: Color.black.opacity(scheme == .dark ? 0 : 0.035),
                        radius: 7, y: 2)
        }
    }

    private var submitButton: some View {
        Button { submit() } label: {
            HStack(spacing: 8) {
                if busy {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(0.85)
                }
                Text(busy ? Tr("请稍候…") : Tr("注册并登录"))
                    .font(pfStyled(size: 16, weight: .medium))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(
                canSubmit ? registrationGreen : LoginTheme.disabledGray.opacity(0.72),
                in: Capsule()
            )
            .shadow(color: canSubmit ? registrationGreen.opacity(0.20) : .clear,
                    radius: 10, y: 4)
        }
        .buttonStyle(XDesignPressStyle(scale: 0.985))
        .disabled(!canSubmit)
    }

    private func loadCaptcha(clearError: Bool = true) {
        guard !loadingCaptcha else { return }
        loadingCaptcha = true
        if clearError { error = nil }
        Task { @MainActor in
            do {
                let payload = try await API.shared.captcha()
                captchaId = payload.id
                captchaSVG = payload.svg
                captcha = ""
                if payload.id.isEmpty || payload.svg.isEmpty {
                    self.error = "图形验证码加载失败，点一下换一张"
                }
            } catch {
                captchaId = ""
                captchaSVG = ""
                self.error = (error as? APIError)?.errorDescription ?? "图形验证码加载失败"
            }
            loadingCaptcha = false
        }
    }

    private func requestCode() {
        guard canRequestCode else { return }
        SystemHaptics.selection()
        busy = true
        error = nil
        Task {
            do {
                let dev = try await API.shared.phoneCode(phone: phone,
                                                          sliderTicket: sliderTicket,
                                                          register: true)
                sliderTicket = ""
                codeSent = true
                startCountdown()
                if let dev, !dev.isEmpty {
                    code = dev
                    focus = .code
                }
            } catch APIError.needSlider {
                sliderTicket = ""
                sliderSeed += 1
                showSlider = true
            } catch {
                self.error = (error as? APIError)?.errorDescription ?? "验证码没发出去"
            }
            busy = false
        }
    }

    private func submit() {
        guard canSubmit else {
            if mode == .phone && !codeSent { requestCode() }
            return
        }
        busy = true
        error = nil
        Task { @MainActor in
            do {
                if mode == .account {
                    let account = username.trimmingCharacters(in: .whitespacesAndNewlines)
                    let user = try await API.shared.register(
                        username: account,
                        password: password,
                        nickname: nickname,
                        phone: phone,
                        smsCode: code,
                        requirePhoneCode: true,
                        quick: true,
                        requestId: registrationRequestId
                    )
                    registrationRequestId = UUID().uuidString
                    UserDefaults.standard.set(account, forKey: "chris.lastUser")
                    await app.adoptRegistered(user)
                } else {
                    try await app.login(phone: phone, code: code, register: true)
                    UserDefaults.standard.set(phone, forKey: "chris.lastPhone")
                }
                app.show(Tr("注册成功"))
                dismiss()
            } catch {
                let text = (error as? APIError)?.errorDescription ?? "注册失败"
                self.error = text
                registrationRequestId = UUID().uuidString
            }
            busy = false
        }
    }

    private func startCountdown() {
        countdownTask?.cancel()
        countdown = 60
        countdownTask = Task { @MainActor in
            while countdown > 0, !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                countdown -= 1
            }
        }
    }
}

func qrImage(_ text: String, size: CGFloat) -> UIImage? {
    guard !text.isEmpty, let f = CIFilter(name: "CIQRCodeGenerator") else { return nil }
    f.setValue(Data(text.utf8), forKey: "inputMessage")
    f.setValue("M", forKey: "inputCorrectionLevel")
    guard let out = f.outputImage else { return nil }
    let scale = size / max(out.extent.width, 1)
    let scaled = out.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    let ctx = CIContext(options: nil)
    guard let cg = ctx.createCGImage(scaled, from: scaled.extent) else { return nil }
    return UIImage(cgImage: cg)
}

struct PairSheet: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var code = ""
    @State private var status = "正在生成…"
    @State private var fail = false
    @State private var timer: Timer?

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Text(Tr("用已登录的手机确认，这台设备就能进入"))
                    .font(pfStyled(size: 14)).foregroundColor(.secondary)
                    .multilineTextAlignment(.center).padding(.top, 20)

                if let q = qrImage("xingyan://pair?code=" + code, size: 190) {
                    Image(uiImage: q)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 190, height: 190)
                        .padding(10)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.black.opacity(0.08), lineWidth: 0.5))
                        .opacity(code.isEmpty || fail ? 0.22 : 1)
                } else {
                    ProgressView().frame(width: 190, height: 190)
                }

                Text(code.isEmpty ? "······" : code)
                    .font(pfStyled(size: 24, weight: .semibold, design: .monospaced))
                    .tracking(6)

                Text(fail
                     ? "这个码过期了，点下面重新生成"
                     : "另一台已登录的手机：星言 → 扫一扫；或者 我 → 设置 → 登录设备管理 → 确认新设备登录，把这 6 位数字填进去")
                    .font(pfStyled(size: 12.5)).foregroundColor(.secondary)
                    .multilineTextAlignment(.center).padding(.horizontal, 24)

                if fail {
                    Button(Tr("重新生成")) { start() }
                        .font(pfStyled(size: 15, weight: .semibold)).foregroundColor(C.loginGreen)
                } else {
                    ProgressView()
                    Text(UiLanguageText(status)).font(pfStyled(size: 12)).foregroundColor(.secondary)
                }
                Spacer()
            }
            .frame(maxWidth: .infinity)
            .background(C.pageBg.ignoresSafeArea())
            .navigationTitle(Tr("星言登录"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarLeading) { Button(Tr("取消")) { stop(); dismiss() } } }
        }
        .onAppear { start() }
        .onDisappear { stop() }
    }

    private func start() {
        fail = false; status = "正在生成…"
        Task {
            do {

                let dev = AppInfo.deviceModel + " · " + AppInfo.deviceOs
                let r = try await API.shared.pairStart(device: dev)
                code = r.code; status = "等待确认…"
                timer?.invalidate()
                timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in poll() }
            } catch {
                fail = true
                status = (error as? APIError)?.errorDescription ?? "生成失败"
            }
        }
    }
    private func poll() {
        guard !code.isEmpty else { return }
        Task {
            guard let r = try? await API.shared.pairStatus(code: code) else { return }
            switch r.status {
            case "approved":
                stop()
                if let t = r.token, !t.isEmpty { API.shared.setToken(t) }
                Realtime.shared.start(); await app.refreshAll(); dismiss()
            case "expired":
                stop(); fail = true
            default:
                status = "等待确认…"
            }
        }
    }
    private func stop() { timer?.invalidate(); timer = nil }
}

struct TermsSheet: View {
    @Environment(\.dismiss) private var dismiss
    var kind: Int

    private var document: NativeLegalDocument {
        NativeLegalDocuments.document(kind: kind)
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    Text(UiLanguageText(document.title))
                        .font(.system(size: 29, weight: .bold))
                        .tracking(-0.5)

                    Text(Tr("更新日期：") + document.updatedAt + Tr(" · 生效版本 V1.0"))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)

                    Rectangle()
                        .fill(Color.primary.opacity(0.08))
                        .frame(height: 0.7)

                    ForEach(Array(document.sections.enumerated()),
                            id: \.offset) { _, section in
                        VStack(alignment: .leading, spacing: 9) {
                            Text(UiLanguageText(section.title))
                                .font(.system(size: 17, weight: .semibold))
                            Text(UiLanguageText(section.body))
                                .font(.system(size: 15))
                                .lineSpacing(8)
                                .foregroundStyle(Color.primary.opacity(0.88))
                        }
                    }
                }
                .frame(maxWidth: 680, alignment: .leading)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 22)
                .padding(.top, 22)
                .padding(.bottom, max(48, L.safeBottom + 28))
            }
            .background(C.pageBg.ignoresSafeArea())
            .navigationTitle(UiLanguageText(document.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(Tr("完成")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }
}

struct DialRegion: Identifiable, Hashable {
    let id: String
    let flag: String
    let name: String
    let dial: String

    var indexKey: String {
        let english = Locale(identifier: "en_US")
            .localizedString(forRegionCode: id) ?? name
        return String(english.first ?? "#").uppercased()
    }
}

let dialRegions: [DialRegion] = [
    .init(id: "CN", flag: "🇨🇳", name: "中国大陆", dial: "86"),
    .init(id: "HK", flag: "🇭🇰", name: "中国香港", dial: "852"),
    .init(id: "MO", flag: "🇲🇴", name: "中国澳门", dial: "853"),
    .init(id: "TW", flag: "🇹🇼", name: "中国台湾", dial: "886"),
    .init(id: "US", flag: "🇺🇸", name: "美国 / 加拿大", dial: "1"),
    .init(id: "JP", flag: "🇯🇵", name: "日本", dial: "81"),
    .init(id: "KR", flag: "🇰🇷", name: "韩国", dial: "82"),
    .init(id: "SG", flag: "🇸🇬", name: "新加坡", dial: "65"),
    .init(id: "MY", flag: "🇲🇾", name: "马来西亚", dial: "60"),
    .init(id: "TH", flag: "🇹🇭", name: "泰国", dial: "66"),
    .init(id: "VN", flag: "🇻🇳", name: "越南", dial: "84"),
    .init(id: "PH", flag: "🇵🇭", name: "菲律宾", dial: "63"),
    .init(id: "ID", flag: "🇮🇩", name: "印度尼西亚", dial: "62"),
    .init(id: "IN", flag: "🇮🇳", name: "印度", dial: "91"),
    .init(id: "PK", flag: "🇵🇰", name: "巴基斯坦", dial: "92"),
    .init(id: "BD", flag: "🇧🇩", name: "孟加拉国", dial: "880"),
    .init(id: "LK", flag: "🇱🇰", name: "斯里兰卡", dial: "94"),
    .init(id: "MM", flag: "🇲🇲", name: "缅甸", dial: "95"),
    .init(id: "KH", flag: "🇰🇭", name: "柬埔寨", dial: "855"),
    .init(id: "LA", flag: "🇱🇦", name: "老挝", dial: "856"),
    .init(id: "NP", flag: "🇳🇵", name: "尼泊尔", dial: "977"),
    .init(id: "AE", flag: "🇦🇪", name: "阿联酋", dial: "971"),
    .init(id: "SA", flag: "🇸🇦", name: "沙特阿拉伯", dial: "966"),
    .init(id: "IL", flag: "🇮🇱", name: "以色列", dial: "972"),
    .init(id: "TR", flag: "🇹🇷", name: "土耳其", dial: "90"),
    .init(id: "RU", flag: "🇷🇺", name: "俄罗斯", dial: "7"),
    .init(id: "GB", flag: "🇬🇧", name: "英国", dial: "44"),
    .init(id: "FR", flag: "🇫🇷", name: "法国", dial: "33"),
    .init(id: "DE", flag: "🇩🇪", name: "德国", dial: "49"),
    .init(id: "IT", flag: "🇮🇹", name: "意大利", dial: "39"),
    .init(id: "ES", flag: "🇪🇸", name: "西班牙", dial: "34"),
    .init(id: "NL", flag: "🇳🇱", name: "荷兰", dial: "31"),
    .init(id: "CH", flag: "🇨🇭", name: "瑞士", dial: "41"),
    .init(id: "SE", flag: "🇸🇪", name: "瑞典", dial: "46"),
    .init(id: "NO", flag: "🇳🇴", name: "挪威", dial: "47"),
    .init(id: "DK", flag: "🇩🇰", name: "丹麦", dial: "45"),
    .init(id: "FI", flag: "🇫🇮", name: "芬兰", dial: "358"),
    .init(id: "PL", flag: "🇵🇱", name: "波兰", dial: "48"),
    .init(id: "UA", flag: "🇺🇦", name: "乌克兰", dial: "380"),
    .init(id: "AU", flag: "🇦🇺", name: "澳大利亚", dial: "61"),
    .init(id: "NZ", flag: "🇳🇿", name: "新西兰", dial: "64"),
    .init(id: "BR", flag: "🇧🇷", name: "巴西", dial: "55"),
    .init(id: "MX", flag: "🇲🇽", name: "墨西哥", dial: "52"),
    .init(id: "AR", flag: "🇦🇷", name: "阿根廷", dial: "54"),
    .init(id: "CL", flag: "🇨🇱", name: "智利", dial: "56"),
    .init(id: "CO", flag: "🇨🇴", name: "哥伦比亚", dial: "57"),
    .init(id: "ZA", flag: "🇿🇦", name: "南非", dial: "27"),
    .init(id: "EG", flag: "🇪🇬", name: "埃及", dial: "20"),
    .init(id: "NG", flag: "🇳🇬", name: "尼日利亚", dial: "234"),
    .init(id: "KE", flag: "🇰🇪", name: "肯尼亚", dial: "254")
]

struct CountryPickerView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) private var scheme
    @Binding var index: Int
    @State private var q = ""
    @State private var activeSection = ""
    @State private var lastRailIndex = -1

    private var list: [Int] {
        dialRegions.indices.filter { i in
            let r = dialRegions[i]
            return q.isEmpty
                || r.name.contains(q)
                || r.dial.contains(q)
                || r.id.lowercased().contains(q.lowercased())
        }
    }

    private var sections: [(letter: String, rows: [Int])] {
        Dictionary(grouping: list) { dialRegions[$0].indexKey }
            .map { entry in
                (
                    letter: entry.key,
                    rows: entry.value.sorted { left, right in
                        dialRegions[left].name.localizedCompare(
                            dialRegions[right].name
                        ) == .orderedAscending
                    }
                )
            }
            .sorted { $0.letter < $1.letter }
    }

    private var canvas: Color {
        scheme == .dark ? Color(hex: 0x151517) : LoginTheme.lightCanvas
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .trailing) {
                canvas.ignoresSafeArea()

                VStack(spacing: 0) {
                    countrySearch
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)

                    ScrollViewReader { proxy in
                        ZStack(alignment: .trailing) {
                            ScrollView(showsIndicators: false) {
                                LazyVStack(alignment: .leading,
                                           spacing: 0) {
                                    ForEach(sections, id: \.letter) { section in
                                        Text(section.letter)
                                            .font(.system(
                                                size: 12,
                                                weight: .semibold
                                            ))
                                            .foregroundStyle(C.subLabel)
                                            .padding(.horizontal, 18)
                                            .padding(.top, 12)
                                            .padding(.bottom, 6)
                                            .id(section.letter)

                                        VStack(spacing: 0) {
                                            ForEach(
                                                Array(section.rows.enumerated()),
                                                id: \.element
                                            ) { offset, i in
                                                countryRow(i)
                                                if offset
                                                    < section.rows.count - 1 {
                                                    HairLine(inset: 56)
                                                }
                                            }
                                        }
                                        .background(C.cardBg)
                                        .clipShape(
                                            RoundedRectangle(
                                                cornerRadius: 16,
                                                style: .continuous
                                            )
                                        )
                                        .padding(.horizontal, 16)
                                    }
                                }
                                .padding(.bottom, 20)
                            }
                            .onChange(of: q) { _ in
                                activeSection = sections.first?.letter ?? ""
                            }

                            if q.isEmpty && sections.count > 1 {
                                indexRail(proxy)
                            }
                        }
                    }
                }
            }
            .navigationTitle(Tr("选择国家和地区"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button(Tr("取消")) { dismiss() } } }
        }
    }

    private var countrySearch: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(C.subLabel)
            TextField(Tr("搜索国家或区号"), text: $q)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.system(size: 15))
            if !q.isEmpty {
                Button {
                    q = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(C.subLabel.opacity(0.62))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 42)
        .background(C.fieldBg, in: Capsule())
    }

    private func countryRow(_ i: Int) -> some View {
        let r = dialRegions[i]
        return Button {
            index = i
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Text(r.flag).font(pfStyled(size: 21))
                Text(r.name)
                    .font(.system(size: 16))
                    .foregroundStyle(C.label)
                Spacer(minLength: 8)
                Text("+" + r.dial)
                    .font(.system(size: 15, design: .rounded))
                    .foregroundStyle(C.subLabel)
                    .monospacedDigit()
                if i == index {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(CheckmarkVisual.blue)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func indexRail(
        _ proxy: ScrollViewProxy
    ) -> some View {
        let letters = sections.map(\.letter)
        let rowHeight: CGFloat = 15
        let verticalPadding: CGFloat = 6
        let contentHeight = rowHeight * CGFloat(letters.count)
        return VStack(spacing: 0) {
            ForEach(letters, id: \.self) { letter in
                Text(letter)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(
                        activeSection == letter
                            ? CheckmarkVisual.blue
                            : C.subLabel
                    )
                    .frame(width: 34, height: rowHeight)
            }
        }
        .padding(.vertical, verticalPadding)
        .padding(.horizontal, 2)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .onChanged { value in
                    guard !letters.isEmpty else { return }
                    let y = min(
                        contentHeight - 0.1,
                        max(
                            0,
                            value.location.y - verticalPadding
                        )
                    )
                    let index = min(
                        letters.count - 1,
                        max(0, Int(y / rowHeight))
                    )
                    guard index != lastRailIndex else { return }
                    lastRailIndex = index
                    let letter = letters[index]
                    activeSection = letter
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(.easeOut(duration: 0.18)) {
                        proxy.scrollTo(letter, anchor: .top)
                    }
                }
                .onEnded { _ in
                    lastRailIndex = -1
                }
        )
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Capsule(style: .continuous)),
                interactive: true,
                showsEdge: true
            )
        }
        .padding(.trailing, 2)
        .zIndex(20)
    }
}

struct PhoneLoginView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) var dismiss
    var onSwitchToPassword: (() -> Void)? = nil

    @Environment(\.colorScheme) private var colorScheme
    @State private var phone = ""
    @State private var code = ""
    @State private var isAgree = false
    @State private var countDown = 0
    @State private var timer: Timer?
    @State private var error: String?
    @State private var busy = false
    @State private var showTerms = false
    @State private var termsKind = 0
    @State private var sliderTicket = ""
    @State private var sliderSeed = 0
    @State private var showSlider = false
    @FocusState private var focused: Bool

    @State private var showCountryPicker = false
    @State private var dialIdx = 0
    private var dial: DialRegion { dialRegions[min(max(dialIdx, 0), dialRegions.count - 1)] }

    private var fullPhone: String { dial.dial == "86" ? phone : ("+" + dial.dial + phone) }

    private var phoneLenOK: Bool {
        dial.dial == "86" ? phone.count == 11 : (phone.count >= 5 && phone.count <= 15)
    }

    private var canvas: Color {
        colorScheme == .dark
            ? LoginTheme.darkCanvas
            : LoginTheme.lightCanvas
    }

    private var cardFill: Color {
        LoginTheme.cardBg(colorScheme)
    }

    private var hairline: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.075))
            .frame(height: 0.6)
            .padding(.leading, 16)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                canvas.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        phoneHeader

                        VStack(alignment: .leading, spacing: 8) {
                            Text(Tr("输入手机号"))
                                .font(.system(size: 28,
                                              weight: .bold))
                                .tracking(-0.45)
                                .foregroundStyle(C.label)
                            Text(Tr("使用短信验证码安全登录"))
                                .font(.system(size: 14.5))
                                .foregroundStyle(C.subLabel)
                        }
                        .padding(.top, 28)

                        phoneForm
                            .padding(.top, 28)

                        Text(Tr("获取验证码后会收到一条短信，把 6 位数字填在上面"))
                            .font(.system(size: 12))
                            .foregroundStyle(C.subLabel)
                            .padding(.horizontal, 4)
                            .padding(.top, 10)

                        Button {
                            phoneLogin()
                        } label: {
                            HStack(spacing: 8) {
                                if busy {
                                    ProgressView()
                                        .controlSize(.small)
                                        .tint(.white)
                                }
                                Text(Tr("登录"))
                                    .font(.system(size: 16.5,
                                                  weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background {
                                Capsule(style: .continuous)
                                    .fill(
                                        canSubmit
                                            ? LoginTheme.accent2
                                            : LoginTheme.disabledGray
                                    )
                                    .overlay {
                                        Capsule(style: .continuous)
                                            .fill(
                                                LinearGradient(
                                                    stops: [
                                                        .init(
                                                            color: .white.opacity(0.16),
                                                            location: 0
                                                        ),
                                                        .init(color: .clear,
                                                              location: 0.44),
                                                        .init(
                                                            color: .black.opacity(0.06),
                                                            location: 1
                                                        )
                                                    ],
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                    }
                            }
                            .overlay {
                                Capsule(style: .continuous)
                                    .strokeBorder(
                                        Color.white.opacity(canSubmit ? 0.14 : 0),
                                        lineWidth: 0.7
                                    )
                            }
                            .shadow(
                                color: canSubmit
                                    ? LoginTheme.accent2.opacity(0.22)
                                    : .clear,
                                radius: 12,
                                y: 6
                            )
                        }
                        .buttonStyle(PhoneLoginPressStyle())
                        .disabled(!canSubmit)
                        .padding(.top, 22)

                        if let e = error {
                            Label(e, systemImage: "exclamationmark.circle.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(C.red)
                                .padding(.top, 14)
                        }

                        HStack(alignment: .top, spacing: 9) {
                            Button {
                                isAgree.toggle()
                                UISelectionFeedbackGenerator()
                                    .selectionChanged()
                            } label: {
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(
                                        isAgree
                                            ? CheckmarkVisual.blue
                                            : LoginTheme.disabledGray,
                                        lineWidth: 1.4
                                    )
                                    .background(
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(
                                                isAgree
                                                    ? CheckmarkVisual.blue
                                                    : Color.clear
                                            )
                                    )
                                    .frame(width: 18, height: 18)
                                    .overlay {
                                        if isAgree {
                                            Image(systemName: "checkmark")
                                                .font(.system(
                                                    size: 11,
                                                    weight: .bold
                                                ))
                                                .foregroundStyle(.white)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 1)

                            Text(.init(Tr("我已阅读并同意 [《用户协议》](terms://0)、[《隐私政策》](terms://1) 和 [《未成年人个人信息保护规则》](terms://2)")))
                                .font(.system(size: 12))
                                .foregroundStyle(C.subLabel)
                                .tint(LoginTheme.accent2)
                                .environment(\.openURL,
                                             OpenURLAction { url in
                                    if url.scheme == "terms" {
                                        termsKind = Int(url.host ?? "0") ?? 0
                                        showTerms = true
                                    }
                                    return .handled
                                })
                        }
                        .padding(.top, 20)

                        Button {
                            switchToPassword()
                        } label: {
                            Text(Tr("账号密码登录"))
                                .font(.system(size: 13.5,
                                              weight: .semibold))
                                .foregroundStyle(LoginTheme.accent2)
                                .frame(maxWidth: .infinity)
                                .frame(height: 42)
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 14)

                        Spacer(minLength: 24)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, max(20, L.safeBottom))
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $showTerms) { TermsSheet(kind: termsKind) }
        .sheet(isPresented: $showCountryPicker) { CountryPickerView(index: $dialIdx) }
        .sheet(isPresented: $showSlider) {
            SliderSheet(freshKey: sliderSeed) { ticket in
                sliderTicket = ticket
                showSlider = false
                sendCode()
            }
        }
        .onDisappear {
            timer?.invalidate()
        }
    }

    private var phoneHeader: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(C.label)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)

            Spacer()

            Text(Tr("手机号登录"))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(C.label)

            Spacer()

            Color.clear.frame(width: 40, height: 40)
        }
        .frame(height: 48)
        .padding(.top, 6)
    }

    private var phoneForm: some View {
        VStack(spacing: 0) {
            Button {
                showCountryPicker = true
            } label: {
                HStack(spacing: 10) {
                    Text(dial.flag)
                        .font(pfStyled(size: 21))
                    Text(dial.name)
                        .font(.system(size: 16))
                        .foregroundStyle(C.label)
                    Spacer(minLength: 8)
                    Text("+" + dial.dial)
                        .font(.system(size: 15, design: .rounded))
                        .foregroundStyle(C.subLabel)
                        .monospacedDigit()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(C.subLabel.opacity(0.62))
                }
                .padding(.horizontal, 16)
                .frame(height: 58)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            hairline

            TextField(Tr("请输入手机号"), text: $phone)
                .keyboardType(.numberPad)
                .textContentType(.telephoneNumber)
                .font(.system(size: 16.5))
                .foregroundStyle(C.label)
                .padding(.horizontal, 16)
                .frame(height: 58)
                .focused($focused)

            hairline

            HStack(spacing: 10) {
                TextField(Tr("请输入验证码"), text: $code)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .font(.system(size: 16.5))
                    .foregroundStyle(C.label)

                Button {
                    sendCode()
                } label: {
                    Text(countDown > 0
                         ? "\(countDown)s"
                         : Tr("获取验证码"))
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(
                            countDown > 0 || !phoneLenOK
                                ? LoginTheme.disabledGray
                                : LoginTheme.accent2
                        )
                        .padding(.horizontal, 12)
                        .frame(height: 34)
                        .background(
                            LoginTheme.accent2.opacity(
                                countDown > 0 || !phoneLenOK ? 0.04 : 0.10
                            ),
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
                .disabled(countDown > 0 || !phoneLenOK)
            }
            .padding(.horizontal, 16)
            .frame(height: 58)
        }
        .background(
            cardFill,
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .shadow(
            color: Color.black.opacity(colorScheme == .dark ? 0.14 : 0.05),
            radius: 14,
            y: 6
        )
    }

    private func switchToPassword() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        onSwitchToPassword?()
        dismiss()
    }

    var canSubmit: Bool {
        isAgree && phoneLenOK && code.count >= 4 && !busy
    }

    func sendCode() {
        error = nil
        Task {
            do {
                let dev = try await API.shared.phoneCode(phone: fullPhone,
                                                          sliderTicket: sliderTicket)
                sliderTicket = ""
                if let dev {
                    code = dev
                    app.show(Lang.isJapanese ? "認証コード：\(dev)" : "验证码：\(dev)")
                } else {
                    app.show(Tr("验证码已发送"))
                }
            } catch APIError.needSlider {
                sliderTicket = ""
                sliderSeed += 1
                showSlider = true
            } catch {
                self.error = (error as? APIError)?.errorDescription ?? "发送失败"
            }
        }
        countDown = 60
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
            if countDown > 0 {
                countDown -= 1
            } else {
                t.invalidate()
            }
        }
    }

    func phoneLogin() {
        busy = true
        error = nil
        Task {
            do {
                try await app.login(phone: fullPhone, code: code)
                dismiss()
            } catch {
                self.error = (error as? APIError)?.errorDescription ?? "登录失败"
            }
            busy = false
        }
    }
}

private struct PhoneLoginPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? -0.025 : 0)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.12),
                       value: configuration.isPressed)
    }
}
