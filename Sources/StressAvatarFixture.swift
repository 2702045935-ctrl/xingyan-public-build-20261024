import Foundation

/// Deterministic local avatar source for pressure tests. Every cache key is
/// unique while the encoded PNG remains tiny, so tests exercise image decoding,
/// task scheduling and cache eviction without requiring the network.
enum StressAvatarFixture {
    private static let base =
        "data:image/png;base64,"
        + "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAusB9Y9Zl1sAAAAASUVORK5CYII="

    static func path(_ index: Int) -> String {
        base + "#stress-avatar-\(index)"
    }
}
