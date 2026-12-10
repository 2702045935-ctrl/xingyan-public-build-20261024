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
    private var confirmed: [String: Bool] = [:]

    func bind(userId nextUserId: String) {
        guard userId != nextUserId else { return }
        userId = nextUserId
        pending.removeAll()
        confirmed.removeAll()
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

    func settle(_ operation: PinnedPinOperation,
                chatId: String,
                serverPinned: Bool?) -> Bool {
        guard pending[chatId]?.id == operation.id else {
            return serverPinned ?? operation.previousPinned
        }
        pending.removeValue(forKey: chatId)
        let finalPinned = serverPinned ?? operation.previousPinned
        if serverPinned != nil {
            confirmed[chatId] = finalPinned
        } else {
            confirmed.removeValue(forKey: chatId)
        }
        setRank(chatId: chatId,
                pinned: finalPinned,
                preserveExisting: true)
        persist()
        return finalPinned
    }

    func applyingPending(to rows: [Chat], serverBacked: Bool = false) -> [Chat] {
        guard !pending.isEmpty || !confirmed.isEmpty else { return rows }
        var resolved = rows
        var changed = false
        for index in resolved.indices {
            let chatId = resolved[index].id
            if let operation = pending[chatId],
               resolved[index].pinned != operation.desiredPinned {
                resolved[index].pinned = operation.desiredPinned
                changed = true
            }
            guard let expected = confirmed[chatId] else { continue }
            if resolved[index].pinned == expected {
                if serverBacked {
                    confirmed.removeValue(forKey: chatId)
                }
                continue
            }
            resolved[index].pinned = expected
            if expected {
                setRank(chatId: chatId, pinned: true, preserveExisting: true)
            }
            changed = true
        }
        if changed { persist() }
        return resolved
    }

    func sortedPinned(_ rows: [Chat]) -> [Chat] {
        rows.sorted {
            let left = ranks[$0.id] ?? Int.max
            let right = ranks[$1.id] ?? Int.max
            if left != right { return left < right }
            return $0.id < $1.id
        }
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
