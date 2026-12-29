import Foundation

enum PinnedChatPhase: String {
    case unpinned
    case pinning
    case pinned
    case unpinning
}

struct PinnedPinOperation: Equatable {
    let id: UUID
    let previousPinned: Bool
    let desiredPinned: Bool
    let phase: PinnedChatPhase
}

@MainActor
final class PinnedConversationState {
    private var userId = ""
    private var ranks: [String: Int] = [:]
    private var pending: [String: PinnedPinOperation] = [:]
    private var latestRevision: [String: Int] = [:]
    private var latestServerPinned: [String: Bool] = [:]

    func bind(userId nextUserId: String) {
        guard userId != nextUserId else { return }
        guard !nextUserId.isEmpty else { return }
        userId = nextUserId
        pending.removeAll()
        latestRevision.removeAll()
        latestServerPinned.removeAll()
        guard !nextUserId.isEmpty,
              let data = UserDefaults.standard.data(
                forKey: "chris.pinnedOrder." + nextUserId
              ),
              let decoded = try? JSONDecoder().decode(
                [String: Int].self,
                from: data
              ) else {
            ranks = [:]
            return
        }
        ranks = decoded
    }

    func begin(chatId: String,
               desiredPinned: Bool,
               previousPinned: Bool) -> PinnedPinOperation? {
        guard desiredPinned != previousPinned else { return nil }
        guard pending[chatId] == nil else { return nil }
        let operation = PinnedPinOperation(
            id: UUID(),
            previousPinned: previousPinned,
            desiredPinned: desiredPinned,
            phase: desiredPinned ? .pinning : .unpinning
        )
        pending[chatId] = operation
        if desiredPinned {
            setRank(chatId: chatId, pinned: true, preserveExisting: true)
        }
        persist()
        return operation
    }

    func settle(
        _ operation: PinnedPinOperation,
        chatId: String,
        serverPinned: Bool?,
        serverRevision: Int?
    ) -> Bool? {
        guard pending[chatId]?.id == operation.id else { return nil }
        pending.removeValue(forKey: chatId)
        let finalPinned = serverPinned ?? operation.previousPinned
        if serverPinned != nil {
            // 兼容尚未返回 pinRevision 的旧服务端：本地生成一个
            // 单调版本，仍能挡住本次确认前发出的旧快照。
            let nextRevision = max(
                serverRevision ?? 0,
                (latestRevision[chatId] ?? 0) + 1
            )
            latestRevision[chatId] = nextRevision
            latestServerPinned[chatId] = finalPinned
        }
        setRank(chatId: chatId,
                pinned: finalPinned,
                preserveExisting: true)
        persist()
        return finalPinned
    }

    func applyingPending(to rows: [Chat], serverBacked: Bool = false) -> [Chat] {
        _ = serverBacked
        // Seed the revision map from the first normal list response too.
        // Pinning protection must not depend on first performing a local pin
        // transition in this process; otherwise equal-revision conflicting
        // shard snapshots can still make a pre-existing pin disappear.
        guard !rows.isEmpty else { return rows }
        var resolved = rows
        var changed = false
        for index in resolved.indices {
            let chatId = resolved[index].id
            if let operation = pending[chatId] {
                if resolved[index].pinned != operation.desiredPinned {
                    resolved[index].pinned = operation.desiredPinned
                    changed = true
                }
                continue
            }
            let incomingRevision = max(0, resolved[index].pinRevision ?? 0)
            let knownRevision = latestRevision[chatId] ?? -1
            if incomingRevision <= knownRevision,
               let stable = latestServerPinned[chatId] {
                if resolved[index].pinned != stable {
                    resolved[index].pinned = stable
                    changed = true
                }
                if stable {
                    setRank(
                        chatId: chatId,
                        pinned: true,
                        preserveExisting: true
                    )
                }
                continue
            }
            latestRevision[chatId] = incomingRevision
            latestServerPinned[chatId] = resolved[index].pinned == true
        }
        if changed { persist() }
        return resolved
    }

    func reconcilePinnedOrder(in rows: [Chat]) -> [Chat] {
        var changed = false
        var nextRank = (ranks.values.max() ?? -1) + 1
        for row in rows where row.pinned == true && ranks[row.id] == nil {
            ranks[row.id] = nextRank
            nextRank += 1
            changed = true
        }
        for row in rows where row.pinned != true && pending[row.id] == nil
            && latestServerPinned[row.id] != true {
            if ranks.removeValue(forKey: row.id) != nil {
                changed = true
            }
        }
        if changed { persist() }
        return rows
    }

    func sortedPinned(_ rows: [Chat]) -> [Chat] {
        Array(rows.enumerated()).sorted { lhs, rhs in
            let left = ranks[lhs.element.id] ?? Int.max
            let right = ranks[rhs.element.id] ?? Int.max
            if left != right { return left < right }
            return lhs.offset < rhs.offset
        }.map(\.element)
    }

    private func setRank(chatId: String,
                         pinned: Bool,
                         preserveExisting: Bool) {
        if pinned {
            guard !preserveExisting || ranks[chatId] == nil else { return }
            ranks[chatId] = (ranks.values.min() ?? 0) - 1
        } else {
            ranks.removeValue(forKey: chatId)
        }
    }

    private func persist() {
        guard !userId.isEmpty,
              let data = try? JSONEncoder().encode(ranks) else { return }
        UserDefaults.standard.set(
            data,
            forKey: "chris.pinnedOrder." + userId
        )
    }
}
