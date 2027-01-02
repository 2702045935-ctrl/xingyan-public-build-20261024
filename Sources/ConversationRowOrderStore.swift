import Foundation

/// Stores the user's manual order for ordinary conversation rows.
///
/// This is a presentation-only preference. Pinned conversations, official
/// service rows, filtering and the chat data kernel keep their existing
/// ownership and ordering rules.
final class ConversationRowOrderStore {
    private struct ActivityCursor: Codable, Equatable {
        var chatId: String
        var stamp: String
    }

    static let shared = ConversationRowOrderStore()

    private let defaults: UserDefaults
    private var owner = ""
    private var orderedChatIds: [String] = []
    private var activityCursor: ActivityCursor?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func bind(userId: String) {
        let nextOwner = userId.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard nextOwner != owner else { return }
        owner = nextOwner
        orderedChatIds = []
        activityCursor = nil
        guard !nextOwner.isEmpty else { return }
        if let data = defaults.data(forKey: activityCursorKey(nextOwner)),
           let decoded = try? JSONDecoder().decode(
                ActivityCursor.self,
                from: data
           ) {
            activityCursor = decoded
        }
        guard let data = defaults.data(forKey: storageKey(nextOwner)),
              let decoded = try? JSONDecoder().decode(
                [String].self,
                from: data
              ) else {
            return
        }
        orderedChatIds = unique(decoded)
    }

    /// Applies the saved order to the rows that are visible in the current
    /// filter. Newly discovered chats enter above the saved region so they are
    /// never hidden behind an old manual arrangement.
    func resolvedOrder(
        for baselineChatIds: [String],
        activityDriven: Bool = false,
        activityLeaderStamp: String = ""
    ) -> [String] {
        let baseline = unique(baselineChatIds)
        guard !baseline.isEmpty else { return [] }
        if orderedChatIds.isEmpty {
            // Seed in memory from the initial full list. A later filtered drag
            // can then update only its visible slots without disturbing rows
            // hidden by that filter.
            orderedChatIds = baseline
            if activityDriven {
                persistActivityLeader(
                    chatId: baseline.first ?? "",
                    stamp: activityLeaderStamp
                )
            }
            return baseline
        }
        if activityDriven,
           let leader = baseline.first {
            let nextCursor = ActivityCursor(
                chatId: leader,
                stamp: activityLeaderStamp
            )
            let activityChanged = activityCursor != nil
                && activityCursor != nextCursor
            if activityChanged, orderedChatIds.contains(leader) {
                _ = moveToFront(leader)
                persist()
            }
            persistActivityLeader(
                chatId: leader,
                stamp: activityLeaderStamp
            )
        }
        let visible = Set(baseline)
        let known = orderedChatIds.filter(visible.contains)
        let knownSet = Set(known)
        let fresh = baseline.filter { !knownSet.contains($0) }
        return fresh + known
    }

    /// A conversation with fresh activity always returns to the head of the
    /// ordinary conversation run, even after the user arranged rows by hand.
    /// The seed guard keeps a cold deep-open from replacing the complete order
    /// with a one-item list; once seeded, this is one remove/insert and one
    /// small defaults write.
    func promoteToFront(_ chatId: String) {
        let clean = chatId.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !clean.isEmpty, !orderedChatIds.isEmpty else { return }
        guard moveToFront(clean) else { return }
        persist()
    }

    private func moveToFront(_ chatId: String) -> Bool {
        let before = orderedChatIds
        orderedChatIds.removeAll { $0 == chatId }
        orderedChatIds.insert(chatId, at: 0)
        return orderedChatIds != before
    }

    private func persistActivityLeader(chatId: String, stamp: String) {
        let next = ActivityCursor(chatId: chatId, stamp: stamp)
        guard activityCursor != next else { return }
        activityCursor = next
        guard !owner.isEmpty,
              let data = try? JSONEncoder().encode(next) else {
            return
        }
        defaults.set(data, forKey: activityCursorKey(owner))
    }

    /// Commits the result of one native drag session.
    ///
    /// On the unfiltered list this replaces the saved order. In a filtered
    /// list only the slots occupied by visible chats are rewritten, preserving
    /// the relative positions of every hidden chat.
    func commit(
        reorderedVisibleChatIds: [String],
        baselineVisibleChatIds: [String],
        replacesFullRegularOrder: Bool
    ) {
        let reordered = unique(reorderedVisibleChatIds)
        guard !reordered.isEmpty else { return }
        if replacesFullRegularOrder {
            orderedChatIds = reordered
            persist()
            return
        }

        var working = orderedChatIds
        let workingSet = Set(working)
        let baseline = unique(baselineVisibleChatIds)
        let unseen = baseline.filter { !workingSet.contains($0) }
        if !unseen.isEmpty {
            working.insert(contentsOf: unseen, at: 0)
        }

        let visible = Set(reordered)
        var iterator = reordered.makeIterator()
        for index in working.indices where visible.contains(working[index]) {
            guard let replacement = iterator.next() else { break }
            working[index] = replacement
        }
        let leftovers = reordered.filter { !working.contains($0) }
        if !leftovers.isEmpty {
            working.insert(contentsOf: leftovers, at: 0)
        }
        orderedChatIds = unique(working)
        persist()
    }

    private func unique(_ values: [String]) -> [String] {
        var seen = Set<String>()
        return values.filter { value in
            guard !value.isEmpty else { return false }
            return seen.insert(value).inserted
        }
    }

    private func storageKey(_ userId: String) -> String {
        "chris.conversationRowOrder." + userId
    }

    private func activityCursorKey(_ userId: String) -> String {
        "chris.conversationRowActivity." + userId
    }

    private func persist() {
        guard !owner.isEmpty,
              let data = try? JSONEncoder().encode(orderedChatIds) else {
            return
        }
        defaults.set(data, forKey: storageKey(owner))
    }
}
