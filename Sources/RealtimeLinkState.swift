import Combine
import SwiftUI

/// Views that only need connection status must not observe the high-frequency
/// event stream. Publishing status through this small bridge prevents chat
/// pages from re-evaluating their entire SwiftUI body for every message,
/// receipt and typing event.
@MainActor
final class RealtimeLinkState: ObservableObject {
    static let shared = RealtimeLinkState()

    @Published private(set) var connected = false
    @Published private(set) var ready = false
    @Published private(set) var networkAvailable = true

    private var cancellables = Set<AnyCancellable>()

    private init() {
        let realtime = Realtime.shared
        connected = realtime.connected
        ready = realtime.ready
        networkAvailable = realtime.networkAvailable

        realtime.$phase
            .sink { [weak self] phase in
                Task { @MainActor in
                    self?.apply(phase)
                }
            }
            .store(in: &cancellables)

        realtime.$networkAvailable
            .sink { [weak self] available in
                Task { @MainActor in
                    guard let self, self.networkAvailable != available else {
                        return
                    }
                    self.networkAvailable = available
                }
            }
            .store(in: &cancellables)
    }

    private func apply(_ phase: RealtimePhase) {
        let nextReady = phase == .ready
        let nextConnected: Bool
        switch phase {
        case .socketOpen, .ready:
            nextConnected = true
        default:
            nextConnected = false
        }
        if ready != nextReady { ready = nextReady }
        if connected != nextConnected { connected = nextConnected }
    }
}
