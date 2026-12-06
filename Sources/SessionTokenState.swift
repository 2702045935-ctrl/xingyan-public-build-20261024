import Foundation

enum SessionTokenRejection: Equatable {
    case displaced(device: String)
    case expired
    case restricted(reason: String)
}

enum SessionTokenPhase: Equatable {
    case missing
    case validating
    case active
    case networkDegraded
    case rejected(SessionTokenRejection)
}

/// One lifecycle for the persisted login token. A network failure keeps the
/// token for recovery; only an authentication rejection makes it terminal.
@MainActor
final class SessionTokenState: ObservableObject {
    static let shared = SessionTokenState()

    @Published private(set) var phase: SessionTokenPhase = .missing

    func restore(hasToken: Bool) {
        phase = hasToken ? .validating : .missing
    }

    func tokenInstalled() {
        phase = .validating
    }

    func authenticated() {
        if case .rejected = phase { return }
        phase = .active
    }

    func networkDegraded() {
        switch phase {
        case .validating, .active, .networkDegraded:
            phase = .networkDegraded
        case .missing, .rejected:
            break
        }
    }

    func rejected(_ reason: SessionTokenRejection) {
        phase = .rejected(reason)
        Realtime.shared.stop()
    }

    func tokenCleared() {
        phase = .missing
    }
}
