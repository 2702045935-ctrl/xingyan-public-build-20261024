import SwiftUI

enum RichBodyCache {
    private static var store: [String: AttributedString] = [:]
    private static var order: [String] = []
    private static let countLimit = 4_000
    private static let trimHighWater = countLimit + 512
    private static let pressureLimit = 512

    static func get(_ key: String) -> AttributedString? { store[key] }

    static func put(_ key: String, _ value: AttributedString) {
        if store[key] == nil { order.append(key) }
        store[key] = value
        if order.count > trimHighWater {
            trim(to: countLimit)
        }
    }

    static func trimForMemoryPressure() {
        trim(to: pressureLimit)
    }

    private static func trim(to limit: Int) {
        guard order.count > limit else { return }
        let removeCount = order.count - limit
        let dropped = order.prefix(removeCount)
        order.removeFirst(removeCount)
        for key in dropped {
            store.removeValue(forKey: key)
        }
    }
}
