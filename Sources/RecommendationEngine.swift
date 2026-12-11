import Foundation

enum RecommendationAction: String, Codable, CaseIterable {
    case exposure
    case click
    case play
    case complete
    case skip
    case like
    case unlike
    case share
    case search
}

final class RecommendationEventStore {
    static let shared = RecommendationEventStore()

    private struct Stat: Codable {
        var counts: [String: Int] = [:]
        var lastAt: Double = 0
    }

    private struct RemoteEvent: Codable {
        var itemId: String
        var action: String
        var weight: Int
        var at: Double

        var dictionary: [String: Any] {
            [
                "itemId": itemId,
                "action": action,
                "weight": weight,
                "at": at
            ]
        }
    }

    private let lock = NSLock()
    private let key: String
    private let outboxKey: String
    private var stats: [String: Stat]
    private var outbox: [RemoteEvent]
    private var flushing = false

    private init() {
        key = "chris.recommendation.v1." + API.shared.cacheNamespace
        outboxKey = "chris.recommendation.outbox.v1." + API.shared.cacheNamespace
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode([String: Stat].self, from: data) {
            stats = saved
        } else {
            stats = [:]
        }
        if let data = UserDefaults.standard.data(forKey: outboxKey),
           let saved = try? JSONDecoder().decode([RemoteEvent].self, from: data) {
            outbox = saved
        } else {
            outbox = []
        }
    }

    func record(_ itemId: String, _ action: RecommendationAction, weight: Int = 1) {
        guard !itemId.isEmpty, weight > 0 else { return }
        lock.lock()

        var stat = stats[itemId] ?? Stat()
        stat.counts[action.rawValue, default: 0] += weight
        stat.lastAt = Date().timeIntervalSince1970
        stats[itemId] = stat
        outbox.append(RemoteEvent(
            itemId: itemId,
            action: action.rawValue,
            weight: weight,
            at: Date().timeIntervalSince1970 * 1000
        ))
        if outbox.count > 240 {
            outbox.removeFirst(outbox.count - 240)
        }

        if stats.count > 4_000 {
            stats = Dictionary(
                stats.sorted { $0.value.lastAt > $1.value.lastAt }
                    .prefix(3_000)
                    .map { ($0.key, $0.value) },
                uniquingKeysWith: { _, latest in latest }
            )
        }
        persist()
        persistOutbox()
        let immediate: Set<RecommendationAction> = [
            .play, .complete, .like, .unlike, .share
        ]
        let shouldFlush = immediate.contains(action) || outbox.count >= 8
        lock.unlock()

        if shouldFlush {
            flushRemote()
        }
    }

    func score(_ itemId: String) -> Double {
        lock.lock()
        defer { lock.unlock() }
        guard let stat = stats[itemId] else { return 0 }

        func count(_ action: RecommendationAction) -> Double {
            Double(stat.counts[action.rawValue] ?? 0)
        }

        let ageDays = max(0, Date().timeIntervalSince1970 - stat.lastAt) / 86_400
        let decay = exp(-ageDays / 28)
        let raw = count(.click) * 1.8
            + count(.play) * 2.4
            + count(.complete) * 5.5
            + count(.like) * 9
            + count(.share) * 7.5
            + count(.search) * 1.2
            - count(.skip) * 5.2
            - count(.unlike) * 8
            - count(.exposure) * 0.05
        return max(-24, min(80, raw)) * decay
    }

    func quality(_ itemId: String) -> Double {
        lock.lock()
        defer { lock.unlock() }
        guard let stat = stats[itemId] else { return 0.5 }

        func count(_ action: RecommendationAction) -> Double {
            Double(stat.counts[action.rawValue] ?? 0)
        }

        let exposure = count(.exposure)
        let clicks = count(.click)
        let plays = count(.play)
        let completes = count(.complete)
        let skips = count(.skip)
        let likes = count(.like)
        let shares = count(.share)

        // Bayesian smoothing: sparse items stay near neutral instead of being
        // promoted or buried by one accidental tap.
        let clickRate = (clicks + 2.0) / (exposure + 20.0)
        let playRate = (plays + 2.8) / (clicks + 20.0)
        let finishRate = (completes + 9.0) / (plays + 20.0)
        let likeRate = (likes + 0.9) / (plays + 25.0)
        let shareRate = (shares + 0.2) / (plays + 30.0)
        let skipRate = (skips + 3.0) / (plays + 20.0)

        let value = clickRate * 0.17
            + playRate * 0.21
            + finishRate * 0.25
            + likeRate * 1.8
            + shareRate * 2.6
            + max(0, 1 - skipRate) * 0.08
        return max(0, min(1, value))
    }

    func exposureCount(_ itemId: String) -> Int {
        lock.lock()
        defer { lock.unlock() }
        return stats[itemId]?.counts[RecommendationAction.exposure.rawValue] ?? 0
    }

    func clear() {
        lock.lock()
        defer { lock.unlock() }
        stats = [:]
        outbox = []
        UserDefaults.standard.removeObject(forKey: key)
        UserDefaults.standard.removeObject(forKey: outboxKey)
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(stats) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    private func persistOutbox() {
        guard let data = try? JSONEncoder().encode(outbox) else { return }
        UserDefaults.standard.set(data, forKey: outboxKey)
    }

    func flushRemote() {
        lock.lock()
        guard !flushing, !outbox.isEmpty else {
            lock.unlock()
            return
        }
        flushing = true
        let batch = Array(outbox.prefix(50))
        outbox.removeFirst(batch.count)
        persistOutbox()
        lock.unlock()

        Task {
            let ok = await API.shared.musicEvents(batch.map(\.dictionary))
            self.lock.lock()
            if !ok {
                self.outbox.insert(contentsOf: batch, at: 0)
                if self.outbox.count > 240 {
                    self.outbox.removeLast(self.outbox.count - 240)
                }
            }
            self.flushing = false
            self.persistOutbox()
            let retry = ok && !self.outbox.isEmpty
            self.lock.unlock()
            if retry { self.flushRemote() }
        }
    }
}
