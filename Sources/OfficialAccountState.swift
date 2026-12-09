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

struct OfficialAccountState: Identifiable, Equatable {
    var id: String
    var kind: OfficialAccountKind
    var title: String
    var subtitle: String
    var avatar: String
    var unread: Int
    var activityAt: String?
    var verified: Bool
    var following: Bool
    var canUnsubscribe: Bool
    var destination: OfficialAccountDestination

    init(id: String,
         kind: OfficialAccountKind,
         title: String,
         subtitle: String = "",
         avatar: String = "",
         unread: Int = 0,
         activityAt: String? = nil,
         verified: Bool = true,
         following: Bool = false,
         canUnsubscribe: Bool = false,
         destination: OfficialAccountDestination) {
        self.id = id
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.avatar = avatar
        self.unread = max(0, unread)
        self.activityAt = activityAt
        self.verified = verified
        self.following = following
        self.canUnsubscribe = canUnsubscribe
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
            destination: .weather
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
            canUnsubscribe: account.followed,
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
        return OfficialAccountState(
            id: "chat:\(chat.id)",
            kind: kind,
            title: chat.name,
            subtitle: chat.lastMessage?.preview ?? "",
            avatar: chat.avatar ?? "",
            unread: chat.unreadCount,
            activityAt: chat.listTimestamp,
            destination: destination
        )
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

    private var machine = OfficialAccountMachine()
    private init() {}

    func open(_ account: OfficialAccountState) -> OfficialAccountDestination? {
        guard !phase.isOpening else { return nil }
        machine.send(.open(account.id))
        phase = machine.phase
        current = account
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard let self, self.current?.id == account.id else { return }
            self.machine.send(.opened(account.id))
            self.phase = self.machine.phase
        }
        return account.destination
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
