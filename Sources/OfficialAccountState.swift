import Foundation
import SwiftUI

enum OfficialAccountKind: String, Equatable {
    case systemTeam
    case announcements
    case pay
    case weather
    case service
    case subscription
    case digest
    case bot
}

enum OfficialAccountDestination: Equatable {
    case chat(String)
    case announcements
    case pay
    case weather
    case officialAccount(String)
    case officialList
}

enum OfficialAccountDelivery: Equatable {
    case direct
    case digest
}

enum OfficialAccountLifecycleEvent: Equatable {
    case follow(OfficialAccountDelivery)
    case unfollow
    case receive(Int)
    case readAll
    case mute(Bool)
    case hideConversation
    case revealConversation
}

struct OfficialAccountLifecycle: Equatable {
    var following: Bool
    var conversationVisible: Bool
    var notificationsEnabled: Bool
    var delivery: OfficialAccountDelivery
    var unread: Int

    var canAppearInConversation: Bool {
        following && conversationVisible
    }

    static func system(unread: Int = 0) -> OfficialAccountLifecycle {
        OfficialAccountLifecycle(
            following: true,
            conversationVisible: true,
            notificationsEnabled: true,
            delivery: .direct,
            unread: max(0, unread)
        )
    }

    mutating func send(_ event: OfficialAccountLifecycleEvent) {
        switch event {
        case .follow(let channel):
            following = true
            conversationVisible = true
            delivery = channel
        case .unfollow:
            following = false
            conversationVisible = false
            unread = 0
        case .receive(let count):
            guard following else { return }
            conversationVisible = true
            if notificationsEnabled {
                unread = min(999, unread + max(0, count))
            }
        case .readAll:
            unread = 0
        case .mute(let muted):
            notificationsEnabled = !muted
            if muted { unread = 0 }
        case .hideConversation:
            conversationVisible = false
        case .revealConversation:
            if following { conversationVisible = true }
        }
    }
}

struct OfficialAccountState: Identifiable, Equatable {
    var id: String
    var kind: OfficialAccountKind
    var title: String
    var subtitle: String
    var avatar: String
    var activityAt: String?
    var verified: Bool
    var lifecycle: OfficialAccountLifecycle
    var destination: OfficialAccountDestination

    var unread: Int { lifecycle.unread }
    var following: Bool { lifecycle.following }
    var canUnsubscribe: Bool {
        lifecycle.following && (kind == .service || kind == .subscription)
    }

    init(id: String,
         kind: OfficialAccountKind,
         title: String,
         subtitle: String = "",
         avatar: String = "",
         unread: Int = 0,
         activityAt: String? = nil,
         verified: Bool = true,
         following: Bool = false,
         destination: OfficialAccountDestination) {
        self.id = id
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.avatar = avatar
        self.activityAt = activityAt
        self.verified = verified
        self.lifecycle = OfficialAccountLifecycle(
            following: following,
            conversationVisible: following,
            notificationsEnabled: true,
            delivery: (kind == .subscription || kind == .digest) ? .digest : .direct,
            unread: max(0, unread)
        )
        self.destination = destination
    }

    static func systemTeam(chatId: String,
                           title: String,
                           subtitle: String,
                           avatar: String,
                           unread: Int,
                           activityAt: String?) -> OfficialAccountState {
        OfficialAccountState(
            id: "system:team",
            kind: .systemTeam,
            title: title,
            subtitle: subtitle,
            avatar: avatar,
            unread: unread,
            activityAt: activityAt,
            following: true,
            destination: .chat(chatId)
        )
    }

    static func announcements(title: String,
                              subtitle: String,
                              avatar: String,
                              activityAt: String?) -> OfficialAccountState {
        OfficialAccountState(
            id: "system:announcements",
            kind: .announcements,
            title: title,
            subtitle: subtitle,
            avatar: avatar,
            activityAt: activityAt,
            following: true,
            destination: .announcements
        )
    }

    static func pay(title: String,
                    subtitle: String,
                    avatar: String,
                    unread: Int,
                    activityAt: String?) -> OfficialAccountState {
        OfficialAccountState(
            id: "system:pay",
            kind: .pay,
            title: title,
            subtitle: subtitle,
            avatar: avatar,
            unread: unread,
            activityAt: activityAt,
            following: true,
            destination: .pay
        )
    }

    static func weather(title: String,
                        subtitle: String,
                        avatar: String,
                        activityAt: String?) -> OfficialAccountState {
        OfficialAccountState(
            id: "system:weather",
            kind: .weather,
            title: title,
            subtitle: subtitle,
            avatar: avatar,
            activityAt: activityAt,
            following: true,
            destination: .weather
        )
    }

    static func digest(title: String,
                       subtitle: String,
                       unread: Int,
                       activityAt: String?) -> OfficialAccountState {
        OfficialAccountState(
            id: "system:digest",
            kind: .digest,
            title: title,
            subtitle: subtitle,
            unread: unread,
            activityAt: activityAt,
            following: true,
            destination: .officialList
        )
    }

    static func account(_ account: OAAccount) -> OfficialAccountState {
        OfficialAccountState(
            id: "oa:\(account.id)",
            kind: account.isService ? .service : .subscription,
            title: account.name,
            subtitle: account.about,
            avatar: account.avatarPath,
            activityAt: account.lastAt,
            following: account.followed,
            destination: .officialAccount(account.id)
        )
    }

    static func chat(_ chat: Chat) -> OfficialAccountState? {
        let kind: OfficialAccountKind
        let destination: OfficialAccountDestination
        if chat.sysTeam == true {
            kind = .systemTeam
            destination = .chat(chat.id)
        } else if let accountId = chat.oaId, !accountId.isEmpty {
            kind = .subscription
            destination = .officialAccount(accountId)
        } else if chat.oaDigest == true {
            kind = .digest
            destination = .officialList
        } else if let bot = chat.bot?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !bot.isEmpty {
            kind = .bot
            destination = .chat(chat.id)
        } else {
            return nil
        }
        var state = OfficialAccountState(
            id: "chat:\(chat.id)",
            kind: kind,
            title: chat.name,
            subtitle: chat.lastMessage?.preview ?? "",
            avatar: chat.avatar ?? "",
            unread: chat.unreadCount,
            activityAt: chat.listTimestamp,
            following: true,
            destination: destination
        )
        if chat.muted == true {
            state.lifecycle.send(.mute(true))
        }
        return state
    }
}

enum OfficialAccountPhase: Equatable {
    case ready
    case opening(String)
    case opened(String)
    case failed(String, String)

    var isOpening: Bool {
        if case .opening = self { return true }
        return false
    }
}

enum OfficialAccountEvent: Equatable {
    case open(String)
    case opened(String)
    case fail(String, String)
    case reset
}

struct OfficialAccountMachine: Equatable {
    private(set) var phase: OfficialAccountPhase = .ready

    mutating func send(_ event: OfficialAccountEvent) {
        switch (phase, event) {
        case (_, .reset):
            phase = .ready
        case (.ready, .open(let id)),
             (.opened, .open(let id)):
            phase = .opening(id)
        case (.opening(let active), .opened(let id)) where active == id:
            phase = .opened(id)
        case (.opening(let active), .fail(let id, let message)) where active == id:
            phase = .failed(id, message)
        default:
            break
        }
    }
}

@MainActor
final class OfficialAccountStore: ObservableObject {
    static let shared = OfficialAccountStore()

    @Published private(set) var phase: OfficialAccountPhase = .ready
    @Published private(set) var current: OfficialAccountState?
    @Published private(set) var accounts: [String: OfficialAccountState] = [:]
    @Published private(set) var accountsLoaded = false

    private var machine = OfficialAccountMachine()
    private var lastSyncedAt: Date?
    private var accountScope = ""
    private init() {}

    private var activeAccountScope: String {
        (UserDefaults.standard.string(forKey: "chris.activeUsername") ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }

    private var scopedAccounts: [String: OfficialAccountState] {
        accountScope == activeAccountScope ? accounts : [:]
    }

    func activateAccountScope(_ rawScope: String? = nil) {
        let next = (rawScope ?? activeAccountScope)
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        guard next != accountScope else { return }
        accountScope = next
        accounts.removeAll(keepingCapacity: true)
        accountsLoaded = false
        current = nil
        lastSyncedAt = nil
        phase = .ready
        machine = OfficialAccountMachine()
    }

    var digestAccounts: [OfficialAccountState] {
        scopedAccounts.values.filter {
            $0.kind == .subscription
                && $0.lifecycle.canAppearInConversation
                && $0.lifecycle.delivery == .digest
        }
    }

    var hasDigestAccounts: Bool {
        !digestAccounts.isEmpty
    }

    var digestUnread: Int {
        digestAccounts.reduce(0) { $0 + $1.unread }
    }

    var digestActivityAt: String? {
        digestAccounts.compactMap(\.activityAt).max()
    }

    private var builtInPinnedKinds: [OfficialAccountKind] {
        [.digest, .announcements, .weather, .pay]
    }

    var builtInPinnedVisible: Bool {
        builtInPinnedKinds.contains { builtInVisible($0) }
    }

    func setBuiltInPinnedVisible(_ visible: Bool) {
        for kind in builtInPinnedKinds {
            setBuiltInVisible(kind, visible: visible)
        }
    }

    func refreshIfNeeded(force: Bool = false) async {
        let scope = activeAccountScope
        activateAccountScope(scope)
        if !force,
           accountsLoaded,
           let lastSyncedAt,
           Date().timeIntervalSince(lastSyncedAt) < 300 {
            return
        }
        guard let list = try? await API.shared.oaList() else { return }
        guard scope == activeAccountScope, scope == accountScope else { return }
        sync(list.map(OfficialAccountState.account))
    }

    func sync(_ incoming: [OfficialAccountState]) {
        activateAccountScope(activeAccountScope)
        for next in incoming {
            if var previous = accounts[next.id] {
                let notificationsEnabled = previous.lifecycle.notificationsEnabled
                let unread = max(previous.unread, next.unread)
                previous = next
                previous.lifecycle.notificationsEnabled = notificationsEnabled
                previous.lifecycle.unread = unread
                accounts[next.id] = previous
            } else {
                accounts[next.id] = next
            }
        }
        accountsLoaded = true
        lastSyncedAt = Date()
        if let active = current, let updated = accounts[active.id] {
            current = updated
        }
    }

    func state(for chat: Chat) -> OfficialAccountState? {
        guard var state = OfficialAccountState.chat(chat) else { return nil }
        if let stored = scopedAccounts[state.id] {
            let chatUnread = state.unread
            let notificationsEnabled = state.lifecycle.notificationsEnabled
            state.kind = stored.kind
            state.title = stored.title
            state.subtitle = stored.subtitle
            state.avatar = stored.avatar
            state.activityAt = stored.activityAt ?? state.activityAt
            state.lifecycle = stored.lifecycle
            state.lifecycle.unread = max(chatUnread, stored.unread)
            if !notificationsEnabled {
                state.lifecycle.send(.mute(true))
            }
        }
        return state
    }

    /// Conversation visibility is a presentation choice, never a directory
    /// deletion. Search and 公众号 both consume this complete index.
    func directory(for chats: [Chat]) -> [OfficialAccountState] {
        var candidates: [OfficialAccountState] = Array(scopedAccounts.values)
        candidates.append(contentsOf: builtInDirectory())
        candidates.append(contentsOf: chats.compactMap { state(for: $0) })

        var byIdentity: [String: OfficialAccountState] = [:]
        for candidate in candidates {
            guard !candidate.title
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .isEmpty else { continue }
            let key = directoryIdentity(candidate.destination)
            guard !key.isEmpty else { continue }
            if let current = byIdentity[key] {
                if current.title.isEmpty || current.avatar.isEmpty {
                    byIdentity[key] = candidate
                }
            } else {
                byIdentity[key] = candidate
            }
        }
        return byIdentity.values.sorted {
            let lr = directoryRank($0.kind)
            let rr = directoryRank($1.kind)
            if lr != rr { return lr < rr }
            if $0.title != $1.title {
                return $0.title.localizedStandardCompare($1.title)
                    == .orderedAscending
            }
            return $0.id < $1.id
        }
    }

    private func builtInDirectory() -> [OfficialAccountState] {
        func title(_ key: String, _ fallback: String) -> String {
            let custom = UIConfig.text(key, "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return custom.isEmpty ? Tr(fallback) : custom
        }
        let announcements = OfficialAccountState.announcements(
            title: title("officialRowName", "官方公告"),
            subtitle: title("officialRowSubtitle",
                            "平台公告、安全学堂与反诈提醒"),
            avatar: UIConfig.text("officialRowAvatar", ""),
            activityAt: nil
        )
        let pay = OfficialAccountState.pay(
            title: title("payOfficialRowName", "星言支付"),
            subtitle: title("payOfficialRowSubtitle",
                            "收付款、账单与支付安全"),
            avatar: UIConfig.text("payOfficialRowAvatar", ""),
            unread: 0,
            activityAt: nil
        )
        let weather = OfficialAccountState.weather(
            title: title("weatherRowName", "星言天气"),
            subtitle: title("weatherRowSubtitle",
                            "今日天气、温度与出行提醒"),
            avatar: UIConfig.text("weatherRowAvatar", ""),
            activityAt: nil
        )
        let digest = OfficialAccountState.digest(
            title: Tr("订阅号消息"),
            subtitle: Tr("已关注订阅号的最新内容"),
            unread: digestUnread,
            activityAt: digestActivityAt
        )
        return [pay, announcements, weather, digest].map { candidate in
            guard var stored = scopedAccounts[candidate.id] else {
                return candidate
            }
            if stored.title.isEmpty { stored.title = candidate.title }
            if stored.subtitle.isEmpty { stored.subtitle = candidate.subtitle }
            if stored.avatar.isEmpty { stored.avatar = candidate.avatar }
            return stored
        }
    }

    private func directoryIdentity(
        _ destination: OfficialAccountDestination
    ) -> String {
        switch destination {
        case .chat(let id): return "chat:" + id
        case .officialAccount(let id): return "oa:" + id
        case .announcements: return "system:announcements"
        case .pay: return "system:pay"
        case .weather: return "system:weather"
        case .officialList: return "system:digest"
        }
    }

    private func directoryRank(_ kind: OfficialAccountKind) -> Int {
        switch kind {
        case .pay: return 0
        case .announcements: return 1
        case .weather: return 2
        case .systemTeam: return 3
        case .bot: return 4
        case .digest: return 5
        case .service: return 6
        case .subscription: return 7
        }
    }

    /// WeChat-style visibility: direct service-account messages appear in
    /// Chats, while subscription-account messages only appear in the digest.
    func shouldShowInConversation(_ chat: Chat) -> Bool {
        guard let state = state(for: chat) else { return true }
        switch state.kind {
        case .digest:
            // The native subscription digest row is synthesized from the
            // followed account state, so a server-provided digest chat must
            // not create a duplicate conversation.
            return accountsLoaded ? false : state.lifecycle.canAppearInConversation
        case .subscription:
            guard let stored = scopedAccounts[state.id] else { return true }
            return stored.lifecycle.canAppearInConversation
                && stored.lifecycle.delivery == .direct
        case .service, .systemTeam, .announcements, .pay, .weather, .bot:
            return state.lifecycle.canAppearInConversation
        }
    }

    func builtInVisible(_ kind: OfficialAccountKind) -> Bool {
        guard let id = builtInIdentity(kind) else { return true }
        if let stored = scopedAccounts[id] {
            return stored.lifecycle.canAppearInConversation
        }
        let key = builtInVisibilityKey(id, scope: activeAccountScope)
        if UserDefaults.standard.object(forKey: key) != nil {
            return UserDefaults.standard.bool(forKey: key)
        }
        return true
    }

    func setBuiltInVisible(_ kind: OfficialAccountKind, visible: Bool) {
        guard let id = builtInIdentity(kind) else { return }
        activateAccountScope(activeAccountScope)
        let destination: OfficialAccountDestination
        switch kind {
        case .announcements:
            destination = .announcements
        case .pay:
            destination = .pay
        case .weather:
            destination = .weather
        case .digest:
            destination = .officialList
        default: return
        }
        var state = accounts[id] ?? OfficialAccountState(
            id: id,
            kind: kind,
            title: "",
            following: true,
            destination: destination
        )
        state.lifecycle.send(visible ? .revealConversation : .hideConversation)
        accounts[id] = state
        UserDefaults.standard.set(
            visible,
            forKey: builtInVisibilityKey(id, scope: accountScope)
        )
    }

    private func builtInIdentity(_ kind: OfficialAccountKind) -> String? {
        switch kind {
        case .announcements: return "system:announcements"
        case .pay: return "system:pay"
        case .weather: return "system:weather"
        case .digest: return "system:digest"
        default: return nil
        }
    }

    private func builtInVisibilityKey(_ id: String, scope: String) -> String {
        "chris.officialConversationVisible."
            + (scope.isEmpty ? "unknown" : scope)
            + "." + id
    }

    func open(_ account: OfficialAccountState) -> OfficialAccountDestination? {
        activateAccountScope(activeAccountScope)
        guard !phase.isOpening else { return nil }
        machine.send(.open(account.id))
        phase = machine.phase
        current = account
        current?.lifecycle.send(.readAll)
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard let self, self.current?.id == account.id else { return }
            self.machine.send(.opened(account.id))
            self.phase = self.machine.phase
        }
        return account.destination
    }

    func updateSubscription(accountId: String,
                            following: Bool,
                            delivery: OfficialAccountDelivery) {
        activateAccountScope(activeAccountScope)
        let id = "oa:\(accountId)"
        var account: OfficialAccountState
        if let existing = accounts[id] {
            account = existing
        } else if let active = current, active.id == id {
            account = active
        } else {
            account = OfficialAccountState(
                id: id,
                kind: delivery == .direct ? .service : .subscription,
                title: "",
                following: !following,
                destination: .officialAccount(accountId)
            )
        }
        account.lifecycle.send(following ? .follow(delivery) : .unfollow)
        accounts[id] = account
        accountsLoaded = true
        if current?.id == id {
            current = account
        }
    }

    func fail(_ account: OfficialAccountState, message: String) {
        machine = OfficialAccountMachine()
        machine.send(.open(account.id))
        machine.send(.fail(account.id, message))
        phase = machine.phase
    }

    func reset() {
        machine.send(.reset)
        phase = machine.phase
        current = nil
    }
}
