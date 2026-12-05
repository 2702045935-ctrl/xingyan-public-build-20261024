import CoreGraphics

/// Owns the measured geometry of native chat rows.
///
/// A row has exactly one cached height for its current signature and width.
/// The collection view, the hosting cell and the measurement host all use that
/// same value, so a later image/card load cannot silently grow one view into
/// the next row.
final class NativeChatRowSizeStore<ID: Hashable> {
    private var heights: [ID: CGFloat] = [:]

    func height(for id: ID) -> CGFloat? {
        heights[id]
    }

    func setHeight(_ height: CGFloat, for id: ID) {
        heights[id] = max(1, height)
    }

    func remove<S: Sequence>(_ ids: S) where S.Element == ID {
        for id in ids {
            heights.removeValue(forKey: id)
        }
    }

    func removeAll() {
        heights.removeAll(keepingCapacity: true)
    }

    func retainOnly(_ ids: Set<ID>) {
        heights = heights.filter { ids.contains($0.key) }
    }
}
