import Foundation

/// Process-wide public profile cache keyed by user id.
///
/// A user who appears in many groups is represented once. Group-specific
/// aliases are deliberately removed before merging because they belong to a
/// membership, not to the shared public profile.
final class UserProfileDirectory {
    static let shared = UserProfileDirectory()

    private let lock = NSLock()
    private let limit: Int
    private var profiles: [String: User] = [:]
    private var access: [String: UInt64] = [:]
    private var sequence: UInt64 = 0

    private init(limit: Int = 12_000) {
        self.limit = max(512, limit)
    }

    func merge(_ users: [User], removeGroupAlias: Bool = false) {
        guard !users.isEmpty else { return }
        lock.lock()
        defer { lock.unlock() }
        for incoming in users where !incoming.id.isEmpty {
            var profile = incoming
            if removeGroupAlias {
                profile.alias = nil
            }
            profiles[profile.id] = profile
            sequence &+= 1
            access[profile.id] = sequence
        }
        trimIfNeeded()
    }

    func profile(id: String) -> User? {
        guard !id.isEmpty else { return nil }
        lock.lock()
        defer { lock.unlock() }
        guard let profile = profiles[id] else { return nil }
        sequence &+= 1
        access[id] = sequence
        return profile
    }

    func removeAll() {
        lock.lock()
        profiles.removeAll(keepingCapacity: false)
        access.removeAll(keepingCapacity: false)
        sequence = 0
        lock.unlock()
    }

    private func trimIfNeeded() {
        guard profiles.count > limit else { return }
        let target = limit - max(64, limit / 10)
        let ids = access.sorted { $0.value < $1.value }
            .prefix(max(0, profiles.count - target))
            .map(\.key)
        for id in ids {
            profiles.removeValue(forKey: id)
            access.removeValue(forKey: id)
        }
    }
}
