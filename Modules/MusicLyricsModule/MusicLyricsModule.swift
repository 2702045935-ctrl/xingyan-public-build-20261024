import Foundation

public enum XingyanMusicLyricsCore {
    public static let identifier = "xingyan.music.lyrics"
}

public struct CoreLyricLine: Identifiable, Equatable, Sendable {
    public let id: Int
    public let time: Double
    public let text: String

    public init(id: Int, time: Double, text: String) {
        self.id = id
        self.time = time
        self.text = text
    }
}

public enum LyricParser {
    private static let timestamp = try! NSRegularExpression(
        pattern: "\\[(\\d{1,2}):(\\d{1,2})(?:[.:](\\d{1,3}))?\\]"
    )

    public static func parse(_ raw: String, duration: Double) -> [CoreLyricLine] {
        let text = raw.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let rows = text.split(separator: "\n", omittingEmptySubsequences: false)
            .map { String($0).trimmingCharacters(in: .whitespaces) }
        guard !rows.isEmpty else { return [] }

        var out: [CoreLyricLine] = []
        for row in rows {
            let ns = row as NSString
            let matches = timestamp.matches(
                in: row,
                options: [],
                range: NSRange(location: 0, length: ns.length)
            )
            guard let last = matches.last else { continue }
            let body = ns.substring(from: last.range.location + last.range.length)
                .trimmingCharacters(in: .whitespaces)
            guard !body.isEmpty else { continue }
            for match in matches {
                let minutes = Double(ns.substring(with: match.range(at: 1))) ?? 0
                let seconds = Double(ns.substring(with: match.range(at: 2))) ?? 0
                var fraction = 0.0
                if match.range(at: 3).location != NSNotFound {
                    let rawFraction = ns.substring(with: match.range(at: 3))
                    fraction = (Double(rawFraction) ?? 0)
                        / pow(10, Double(max(1, rawFraction.count)))
                }
                out.append(CoreLyricLine(
                    id: out.count,
                    time: minutes * 60 + seconds + fraction,
                    text: body
                ))
            }
        }
        if !out.isEmpty {
            return out.sorted { $0.time < $1.time }
                .enumerated()
                .map { CoreLyricLine(id: $0.offset, time: $0.element.time, text: $0.element.text) }
        }

        let plain = rows.filter { !$0.isEmpty && !$0.hasPrefix("[") }
        guard !plain.isEmpty else { return [] }
        let span = duration > 1 ? duration : Double(plain.count) * 4
        let lead = span * 0.08
        let step = (span - lead) / Double(plain.count)
        return plain.enumerated().map {
            CoreLyricLine(id: $0.offset, time: lead + step * Double($0.offset), text: $0.element)
        }
    }

    public static func currentIndex(_ lines: [CoreLyricLine], at time: Double) -> Int {
        guard !lines.isEmpty else { return -1 }
        var result = 0
        for (index, line) in lines.enumerated() {
            if line.time <= time + 0.2 {
                result = index
            } else {
                break
            }
        }
        return result
    }
}

public final class LyricCacheCore {
    public static let shared = LyricCacheCore()
    private let lock = NSLock()
    private var values: [String: [CoreLyricLine]] = [:]
    private var order: [String] = []
    private let workQueue = DispatchQueue(
        label: "xingyan.music.lyrics.parse",
        qos: .utility
    )

    private init() {}

    public func lines(id: String,
                      raw: String,
                      duration: Double) -> [CoreLyricLine] {
        let key = cacheKey(id: id, raw: raw, duration: duration)
        lock.lock()
        if let hit = values[key] {
            lock.unlock()
            return hit
        }
        lock.unlock()

        let parsed = LyricParser.parse(raw, duration: duration)
        lock.lock()
        values[key] = parsed
        order.append(key)
        while order.count > 24 {
            let old = order.removeFirst()
            values.removeValue(forKey: old)
        }
        lock.unlock()
        return parsed
    }

    /// Timed LRC files do not depend on player duration. Prewarming them on the
    /// module queue avoids parsing the lyric body on the first render.
    public func prewarm(id: String, raw: String, duration: Double = 0) {
        guard !raw.isEmpty else { return }
        workQueue.async { [weak self] in
            _ = self?.lines(id: id, raw: raw, duration: duration)
        }
    }

    private func cacheKey(id: String, raw: String, duration: Double) -> String {
        let timed = raw.range(
            of: #"\[\d{1,2}:\d{1,2}"#,
            options: .regularExpression
        ) != nil
        let bucket = timed ? 0 : Int(max(0, duration).rounded())
        return "\(id)|\(bucket)|\(raw.count)|\(raw.hashValue)"
    }
}
