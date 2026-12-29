import Foundation

struct GroupNameOperation: Equatable {
    let id: UUID
    let chatId: String
    let previousName: String
    let desiredName: String
}

struct GroupNameSettlement: Equatable {
    let name: String
    let acceptedByServer: Bool
}

@MainActor
final class GroupNameSyncState {
    private struct StoredOverride: Codable {
        var name: String
        var staleNames: [String]
        var at: Date
        var acceptedByServer: Bool?
    }

    private static let maximumOverrideAge: TimeInterval = 120

    private var userId = ""
    private var pending: [String: GroupNameOperation] = [:]
    private var overrides: [String: StoredOverride] = [:]
    private var rollbackOverrides: [UUID: StoredOverride] = [:]

    func reset() {
        userId = ""
        pending.removeAll()
        overrides.removeAll()
        rollbackOverrides.removeAll()
    }

    func bind(userId nextUserId: String) {
        guard !nextUserId.isEmpty, nextUserId != userId else { return }
        userId = nextUserId
        pending.removeAll()
        rollbackOverrides.removeAll()
        guard let data = UserDefaults.standard.data(
            forKey: Self.storageKey(nextUserId)
        ),
              let decoded = try? JSONDecoder().decode(
                  [String: StoredOverride].self,
                  from: data
              ) else {
            overrides.removeAll()
            return
        }
        let now = Date()
        overrides = decoded.filter {
            now.timeIntervalSince($0.value.at) < Self.maximumOverrideAge
        }
        persist()
    }

    func begin(
        chatId: String,
        previousName: String,
        desiredName: String
    ) -> GroupNameOperation? {
        let next = desiredName.trimmingCharacters(in: .whitespacesAndNewlines)
        let old = previousName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !chatId.isEmpty, !next.isEmpty,
              next != old,
              pending[chatId] == nil else { return nil }
        let operation = GroupNameOperation(
            id: UUID(),
            chatId: chatId,
            previousName: old,
            desiredName: next
        )
        pending[chatId] = operation
        if let existing = overrides[chatId] {
            rollbackOverrides[operation.id] = existing
        }
        var stale = Set(overrides[chatId]?.staleNames ?? [])
        if let existing = overrides[chatId] {
            stale.insert(existing.name)
        }
        if !old.isEmpty { stale.insert(old) }
        overrides[chatId] = StoredOverride(
            name: next,
            staleNames: Array(stale),
            at: Date(),
            acceptedByServer: false
        )
        persist()
        return operation
    }

    func settle(
        _ operation: GroupNameOperation,
        serverName: String?
    ) -> GroupNameSettlement? {
        guard pending[operation.chatId]?.id == operation.id else { return nil }
        pending.removeValue(forKey: operation.chatId)
        let previousOverride = rollbackOverrides.removeValue(
            forKey: operation.id
        )
        if let serverName {
            let clean = serverName
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !clean.isEmpty {
                var stale = Set(overrides[operation.chatId]?.staleNames ?? [])
                if !operation.previousName.isEmpty {
                    stale.insert(operation.previousName)
                }
                overrides[operation.chatId] = StoredOverride(
                    name: clean,
                    staleNames: Array(stale),
                    at: Date(),
                    acceptedByServer: true
                )
                persist()
                return GroupNameSettlement(
                    name: clean,
                    acceptedByServer: true
                )
            }
        }
        if let previousOverride {
            overrides[operation.chatId] = previousOverride
        } else {
            overrides.removeValue(forKey: operation.chatId)
        }
        persist()
        return GroupNameSettlement(
            name: operation.previousName,
            acceptedByServer: false
        )
    }

    func protectedName(
        chatId: String,
        serverName: String,
        now: Date = Date()
    ) -> String? {
        if let operation = pending[chatId] {
            return operation.desiredName
        }
        guard let override = overrides[chatId] else { return nil }
        let cleanServer = serverName
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if cleanServer == override.name {
            overrides.removeValue(forKey: chatId)
            persist()
            return nil
        }
        /* 服务端出现既不是旧名也不是本地新名时，说明别的端做了更新，
           立即接受远端事实；只有尚未追平的旧快照才由本地覆盖保护。 */
        if !cleanServer.isEmpty,
           !override.staleNames.contains(cleanServer) {
            overrides.removeValue(forKey: chatId)
            persist()
            return nil
        }
        if override.acceptedByServer != true,
           now.timeIntervalSince(override.at) >= Self.maximumOverrideAge {
            overrides.removeValue(forKey: chatId)
            persist()
            return nil
        }
        return override.name
    }

    private func persist() {
        guard !userId.isEmpty else { return }
        let key = Self.storageKey(userId)
        if overrides.isEmpty {
            UserDefaults.standard.removeObject(forKey: key)
            return
        }
        guard let data = try? JSONEncoder().encode(overrides) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    private static func storageKey(_ userId: String) -> String {
        "chris.groupNameOverrides." + userId
    }
}
