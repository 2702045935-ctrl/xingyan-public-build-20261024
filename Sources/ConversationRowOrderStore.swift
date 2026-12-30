import Foundation

/// Stores the user's manual order for ordinary conversation rows.
///
/// This is a presentation-only preference. Pinned conversations, official
/// service rows, filtering and the chat data kernel keep their existing
/// ownership and ordering rules.
final class ConversationRowOrderStore {
    static let shared = ConversationRowOrderStore()

    private let defaults: UserDefaults
    private var owner = ""
    private var orderedChatIds: [String] = []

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
        guard !nextOwner.isEmpty,
              let data = defaults.data(forKey: storageKey(nextOwner)),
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
    func resolvedOrder(for baselineChatIds: [String]) -> [String] {
        let baseline = unique(baselineChatIds)
        guard !baseline.isEmpty else { return [] }
        if orderedChatIds.isEmpty {
            // Seed in memory from the initial full list. A later filtered drag
            // can then update only its visible slots without disturbing rows
            // hidden by that filter.
            orderedChatIds = baseline
            return baseline
        }
        let visible = Set(baseline)
        let known = orderedChatIds.filter(visible.contains)
        let knownSet = Set(known)
        let fresh = baseline.filter { !knownSet.contains($0) }
        return fresh + known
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

    private func persist() {
        guard !owner.isEmpty,
              let data = try? JSONEncoder().encode(orderedChatIds) else {
            return
        }
        defaults.set(data, forKey: storageKey(owner))
    }
}
