import Foundation

/// Local-only windowed fixtures for the game center and music library. Both
/// sources generate rows from an ordinal and keep only a small preview array
/// resident, so large pressure counts exercise the scrolling kernel rather than
/// eagerly constructing the full catalog.
enum GameStressFixture {
    static let count = StressTestConfiguration.gameCount
    static let isActive = count > 0
    static let previewCount = min(count, 120)

    static let preview: [MiniApp] = (0..<previewCount).compactMap(game(at:))

    static func game(at index: Int) -> MiniApp? {
        guard index >= 0, index < count else { return nil }
        return MiniApp(
            id: "stress-game-\(index)",
            name: "压力游戏 \(index + 1)",
            desc: "本地游戏列表压力测试 · \(index % 48 + 1)",
            icon: ["🎮", "🕹️", "🎲", "🧩"][index % 4],
            kind: "game",
            url: "",
            cover: StressAvatarFixture.path(2_000_000 + index),
            group: "压力游戏 \(index % 24 + 1)",
            action: "立即玩"
        )
    }
}
