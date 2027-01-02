import SwiftUI
import UIKit
import CoreImage

struct HandwritingPointRecord: Codable, Hashable {
    var x: Float
    var y: Float
    var t: Float
}

struct HandwritingStrokeRecord: Codable, Hashable {
    var points: [HandwritingPointRecord]
    var color: String
    var width: Float
    var start: Float
}

struct HandwritingMessagePayload: Codable, Hashable {
    static let currentVersion = 1
    static let maximumStrokeCount = 24
    static let maximumPointCount = 3_600
    static let maximumDuration: Float = 120

    var version: Int
    var mode: MessageHandwritingMode
    var aspect: Float
    var background: String
    var strokes: [HandwritingStrokeRecord]
    var duration: Float

    init?(
        version: Int = HandwritingMessagePayload.currentVersion,
        mode: MessageHandwritingMode,
        aspect: Float,
        background: String,
        strokes: [HandwritingStrokeRecord],
        duration: Float
    ) {
        guard version == Self.currentVersion,
              aspect.isFinite,
              (0.32 ... 3.2).contains(aspect),
              Self.isValidColor(background),
              !strokes.isEmpty,
              strokes.count <= Self.maximumStrokeCount,
              duration.isFinite,
              duration >= 0,
              duration <= Self.maximumDuration else {
            return nil
        }
        var pointCount = 0
        for stroke in strokes {
            guard !stroke.points.isEmpty,
                  stroke.points.count <= Self.maximumPointCount,
                  Self.isValidColor(stroke.color),
                  stroke.width.isFinite,
                  (0.002 ... 0.12).contains(stroke.width),
                  stroke.start.isFinite,
                  (0 ... Self.maximumDuration).contains(stroke.start) else {
                return nil
            }
            pointCount += stroke.points.count
            guard pointCount <= Self.maximumPointCount else {
                return nil
            }
            for point in stroke.points {
                guard point.x.isFinite,
                      point.y.isFinite,
                      point.t.isFinite,
                      (0 ... 1).contains(point.x),
                      (0 ... 1).contains(point.y),
                      (0 ... Self.maximumDuration).contains(point.t) else {
                    return nil
                }
            }
        }
        self.version = version
        self.mode = mode
        self.aspect = aspect
        self.background = background.uppercased()
        self.strokes = strokes
        self.duration = duration
    }

    init?(json: String) {
        guard let data = json.data(using: .utf8) else { return nil }
        if let decoded = try? JSONDecoder().decode(
            Self.self,
            from: data
        ),
           let validated = HandwritingMessagePayload(
               version: decoded.version,
               mode: decoded.mode,
               aspect: decoded.aspect,
               background: decoded.background,
               strokes: decoded.strokes,
               duration: decoded.duration
           ) {
            self = validated
            return
        }
        guard let compact = HandwritingCompactWire.decode(
            from: data
        ) else {
            return nil
        }
        self = compact
    }

    /// Older chat servers did not know `kind=handwriting`, so they stored the
    /// vector body as text and sometimes truncated it to the text limit or a
    /// list preview. Recover every intact payload and keep broken historical
    /// rows on the native handwriting card instead of exposing raw JSON.
    static func resolvedKind(
        kind rawKind: String,
        content: String
    ) -> String? {
        let kind = rawKind
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        guard kind.isEmpty || kind == "text" else { return nil }
        let trimmed = content.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard trimmed.first == "{", trimmed.utf8.count >= 32 else {
            return nil
        }
        if let data = trimmed.data(using: .utf8),
           (try? JSONSerialization.jsonObject(with: data)) != nil {
            return Self(json: trimmed) == nil ? nil : "handwriting"
        }
        let head = String(trimmed.prefix(220))
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "\n", with: "")
            .replacingOccurrences(of: "\r", with: "")
            .replacingOccurrences(of: "\t", with: "")
        guard head.contains("\"version\":1"),
              head.contains("\"mode\":\"handwriting\"")
                || head.contains("\"mode\":\"doodle\"") else {
            return nil
        }
        return "handwriting"
    }

    var encodedJSON: String? {
        guard let data = try? JSONEncoder().encode(self),
              let standard = String(
                  data: data,
                  encoding: .utf8
              ) else { return nil }
        if standard.utf8.count <= HandwritingCompactWire.maximumJSONBytes {
            return standard
        }
        if let compact = HandwritingCompactWire.encode(self),
           compact.utf8.count <= HandwritingCompactWire.maximumJSONBytes {
            return compact
        }
        return standard.utf8.count <= 160_000 ? standard : nil
    }

    var bubbleSourceSize: CGSize {
        let safeAspect = max(0.32, min(3.2, CGFloat(aspect)))
        return CGSize(width: safeAspect * 1_000, height: 1_000)
    }

    var packedPointCount: Int {
        strokes.reduce(0) { $0 + $1.points.count }
    }

    private static func isValidColor(_ value: String) -> Bool {
        guard value.count == 9, value.first == "#" else {
            return false
        }
        return value.dropFirst().unicodeScalars.allSatisfy {
            ($0.value >= 48 && $0.value <= 57)
                || ($0.value >= 65 && $0.value <= 70)
                || ($0.value >= 97 && $0.value <= 102)
        }
    }
}

private enum HandwritingCompactWire {
    static let maximumJSONBytes = 3_950

    private struct Envelope: Decodable {
        var version: Int
        var mode: MessageHandwritingMode
        var aspect: Float
        var background: String
        var duration: Float
        var packed: String
    }

    static func encode(
        _ payload: HandwritingMessagePayload
    ) -> String? {
        let minimum = max(1, payload.strokes.count)
        guard payload.strokes.count > 0,
              payload.strokes.count <= HandwritingMessagePayload.maximumStrokeCount
        else { return nil }
        var target = min(
            max(minimum, 512),
            max(minimum, payload.packedPointCount)
        )
        while target >= minimum {
            let strokes = payload.strokes.map {
                sampled($0, targetCount: target, totalCount: max(1, payload.packedPointCount))
            }
            guard let packed = pack(strokes) else { return nil }
            let json = "{\"version\":\(payload.version),"
                + "\"mode\":\"\(payload.mode.rawValue)\","
                + "\"aspect\":\(payload.aspect),"
                + "\"background\":\"\(payload.background)\","
                + "\"duration\":\(payload.duration),"
                + "\"packed\":\"\(packed)\"}"
            guard json.utf8.count <= maximumJSONBytes else {
                guard target > minimum else { return nil }
                let reduced = max(
                    minimum,
                    Int((Double(target) * 0.86).rounded(.down))
                )
                target = min(target - 1, reduced)
                continue
            }
            guard let data = json.data(using: .utf8),
                  (try? JSONDecoder().decode(
                      Envelope.self,
                      from: data
                  )) != nil else {
                return nil
            }
            return json
        }
        return nil
    }

    static func decode(
        from data: Data
    ) -> HandwritingMessagePayload? {
        guard let envelope = try? JSONDecoder().decode(
            Envelope.self,
            from: data
        ),
              envelope.version == HandwritingMessagePayload.currentVersion,
              let packed = Data(base64Encoded: envelope.packed),
              let strokes = unpack(packed) else {
            return nil
        }
        return HandwritingMessagePayload(
            version: envelope.version,
            mode: envelope.mode,
            aspect: envelope.aspect,
            background: envelope.background,
            strokes: strokes,
            duration: envelope.duration
        )
    }

    private static func sampled(
        _ stroke: HandwritingStrokeRecord,
        targetCount: Int,
        totalCount: Int
    ) -> HandwritingStrokeRecord {
        let sourceCount = stroke.points.count
        guard sourceCount > 1, targetCount < totalCount else {
            return stroke
        }
        let share = Double(sourceCount) / Double(max(1, totalCount))
        let desired = max(
            1,
            min(
                sourceCount,
                Int((share * Double(targetCount)).rounded())
            )
        )
        guard desired < sourceCount else { return stroke }
        let points: [HandwritingPointRecord]
        if desired <= 1 {
            points = [stroke.points[0]]
        } else {
            let step = Double(sourceCount - 1) / Double(desired - 1)
            points = (0..<desired).map { index in
                let source = min(
                    sourceCount - 1,
                    Int((Double(index) * step).rounded())
                )
                return stroke.points[source]
            }
        }
        return HandwritingStrokeRecord(
            points: points,
            color: stroke.color,
            width: stroke.width,
            start: stroke.start
        )
    }

    private static func pack(
        _ strokes: [HandwritingStrokeRecord]
    ) -> String? {
        guard strokes.count > 0,
              strokes.count <= HandwritingMessagePayload.maximumStrokeCount
        else { return nil }
        var bytes: [UInt8] = [UInt8(strokes.count)]
        for stroke in strokes {
            let color = colorBytes(stroke.color)
            bytes.append(contentsOf: color)
            append16(quantized(stroke.width, scale: 10_000), to: &bytes)
            append16(quantized(stroke.start, scale: 100), to: &bytes)
            append16(UInt16(stroke.points.count), to: &bytes)
            for point in stroke.points {
                append16(quantized(point.x, scale: 4_095), to: &bytes)
                append16(quantized(point.y, scale: 4_095), to: &bytes)
                append16(quantized(point.t, scale: 100), to: &bytes)
            }
        }
        return Data(bytes).base64EncodedString()
    }

    private static func unpack(
        _ data: Data
    ) -> [HandwritingStrokeRecord]? {
        guard let first = data.first else { return nil }
        let count = Int(first)
        guard count > 0,
              count <= HandwritingMessagePayload.maximumStrokeCount else {
            return nil
        }
        var offset = 1
        var totalPoints = 0
        var strokes: [HandwritingStrokeRecord] = []
        strokes.reserveCapacity(count)
        for _ in 0..<count {
            guard offset + 10 <= data.count else { return nil }
            let red = Int(data[offset])
            let green = Int(data[offset + 1])
            let blue = Int(data[offset + 2])
            let alpha = Int(data[offset + 3])
            guard let widthRaw = read16(data, offset: offset + 4),
                  let startRaw = read16(data, offset: offset + 6),
                  let pointCount = read16(data, offset: offset + 8) else {
                return nil
            }
            offset += 10
            guard pointCount > 0,
                  totalPoints + pointCount
                    <= HandwritingMessagePayload.maximumPointCount,
                  offset + pointCount * 6 <= data.count else {
                return nil
            }
            totalPoints += pointCount
            var points: [HandwritingPointRecord] = []
            points.reserveCapacity(pointCount)
            for _ in 0..<pointCount {
                guard let xRaw = read16(data, offset: offset),
                      let yRaw = read16(data, offset: offset + 2),
                      let timeRaw = read16(data, offset: offset + 4),
                      xRaw <= 4_095,
                      yRaw <= 4_095,
                      timeRaw <= 12_000 else {
                    return nil
                }
                offset += 6
                points.append(HandwritingPointRecord(
                    x: Float(xRaw) / 4_095,
                    y: Float(yRaw) / 4_095,
                    t: Float(timeRaw) / 100
                ))
            }
            let color = String(
                format: "#%02X%02X%02X%02X",
                red,
                green,
                blue,
                alpha
            )
            strokes.append(HandwritingStrokeRecord(
                points: points,
                color: color,
                width: Float(widthRaw) / 10_000,
                start: Float(startRaw) / 100
            ))
        }
        return offset == data.count ? strokes : nil
    }

    private static func colorBytes(_ value: String) -> [UInt8] {
        let clean = value.dropFirst()
        guard let code = UInt32(clean, radix: 16) else {
            return [0, 0, 0, 255]
        }
        return [
            UInt8((code >> 24) & 0xFF),
            UInt8((code >> 16) & 0xFF),
            UInt8((code >> 8) & 0xFF),
            UInt8(code & 0xFF)
        ]
    }

    private static func quantized(
        _ value: Float,
        scale: Float
    ) -> UInt16 {
        let clamped = max(0, min(1, value))
        return UInt16((clamped * scale).rounded())
    }

    private static func append16(
        _ value: UInt16,
        to bytes: inout [UInt8]
    ) {
        bytes.append(UInt8(value & 0xFF))
        bytes.append(UInt8((value >> 8) & 0xFF))
    }

    private static func read16(
        _ data: Data,
        offset: Int
    ) -> Int? {
        guard offset >= 0, offset + 2 <= data.count else { return nil }
        return Int(data[offset]) | (Int(data[offset + 1]) << 8)
    }
}

final class HandwritingPlaybackRegistry {
    static let shared = HandwritingPlaybackRegistry()

    private let lock = NSLock()
    private var seen: Set<String> = []
    private var order: [String] = []

    private init() {}

    func claim(_ id: String) -> Bool {
        guard !id.isEmpty else { return true }
        lock.lock()
        defer { lock.unlock() }
        if seen.insert(id).inserted {
            order.append(id)
            if order.count > 512 {
                let overflow = order.count - 512
                let expired = order.prefix(overflow)
                order.removeFirst(overflow)
                for expiredID in expired {
                    seen.remove(expiredID)
                }
            }
            return true
        }
        return false
    }
}

private struct HandwritingStroke {
    var points: [CGPoint]
    var times: [TimeInterval]
    var startedAt: TimeInterval
    var color: UIColor
    var width: CGFloat
}

private enum HandwritingStrokeRenderer {
    static func path(for stroke: HandwritingStroke) -> UIBezierPath {
        path(for: stroke.points)
    }

    static func path(for points: [CGPoint]) -> UIBezierPath {
        let path = UIBezierPath()
        guard let first = points.first else { return path }
        path.move(to: first)
        guard points.count > 1 else {
            path.addLine(
                to: CGPoint(x: first.x + 0.1, y: first.y + 0.1)
            )
            return path
        }
        if points.count == 2 {
            path.addLine(to: points[1])
            return path
        }
        for index in 1..<(points.count - 1) {
            let control = points[index]
            let next = points[index + 1]
            let midpoint = CGPoint(
                x: (control.x + next.x) / 2,
                y: (control.y + next.y) / 2
            )
            path.addQuadCurve(to: midpoint, controlPoint: control)
        }
        if let last = points.last {
            path.addQuadCurve(
                to: last,
                controlPoint: points[points.count - 2]
            )
        }
        return path
    }

    static func draw(
        _ stroke: HandwritingStroke,
        in context: CGContext
    ) {
        context.saveGState()
        let path = path(for: stroke)
        context.setStrokeColor(stroke.color.cgColor)
        context.setFillColor(stroke.color.cgColor)
        context.setLineWidth(stroke.width)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.addPath(path.cgPath)
        context.strokePath()
        if stroke.points.count == 1, let first = stroke.points.first {
            context.fillEllipse(
                in: CGRect(
                    x: first.x - stroke.width / 2,
                    y: first.y - stroke.width / 2,
                    width: stroke.width,
                    height: stroke.width
                )
            )
        }
        context.restoreGState()
    }
}

private enum HandwritingVectorExporter {
    static func payload(
        strokes: [HandwritingStroke],
        canvasSize: CGSize,
        mode: MessageHandwritingMode,
        background: UIColor
    ) -> HandwritingMessagePayload? {
        let allPoints = strokes.flatMap(\.points)
        guard canvasSize.width > 1,
              canvasSize.height > 1,
              !allPoints.isEmpty,
              let originTime = strokes.map(\.startedAt).min() else {
            return nil
        }
        var minX = CGFloat.greatestFiniteMagnitude
        var minY = CGFloat.greatestFiniteMagnitude
        var maxX = -CGFloat.greatestFiniteMagnitude
        var maxY = -CGFloat.greatestFiniteMagnitude
        var maxWidth: CGFloat = 1
        for stroke in strokes {
            maxWidth = max(maxWidth, stroke.width)
            for point in stroke.points {
                minX = min(minX, point.x)
                minY = min(minY, point.y)
                maxX = max(maxX, point.x)
                maxY = max(maxY, point.y)
            }
        }
        let padding = max(11, maxWidth * 1.75)
        var crop = CGRect(
            x: minX - padding,
            y: minY - padding,
            width: max(1, maxX - minX + padding * 2),
            height: max(1, maxY - minY + padding * 2)
        )
        let rawAspect = crop.width / max(1, crop.height)
        if rawAspect > 2.4 {
            let expanded = crop.width / 2.4
            crop = crop.insetBy(
                dx: 0,
                dy: -(expanded - crop.height) / 2
            )
        } else if rawAspect < 0.55 {
            let expanded = crop.height * 0.55
            crop = crop.insetBy(
                dx: -(expanded - crop.width) / 2,
                dy: 0
            )
        }
        let minimumSide = maxWidth / 0.11
        let cropMin = min(crop.width, crop.height)
        if cropMin < minimumSide {
            let expansion = minimumSide / max(1, cropMin)
            crop = crop.insetBy(
                dx: -(crop.width * (expansion - 1)) / 2,
                dy: -(crop.height * (expansion - 1)) / 2
            )
        }
        let tolerance = max(
            0.72,
            min(canvasSize.width, canvasSize.height) / 900
        )
        var compressedStrokes = strokes.map { stroke in
            simplified(
                points: stroke.points,
                times: stroke.times,
                tolerance: tolerance
            )
        }
        let simplifiedCount = compressedStrokes.reduce(0) {
            $0 + $1.points.count
        }
        if simplifiedCount > HandwritingMessagePayload.maximumPointCount {
            let fixedCount = compressedStrokes.reduce(0) {
                $0 + ($1.points.count <= 2 ? $1.points.count : 0)
            }
            let scalableCount = max(0, simplifiedCount - fixedCount)
            let available = max(
                0,
                HandwritingMessagePayload.maximumPointCount - fixedCount
            )
            let ratio = Double(
                min(available, scalableCount)
            ) / Double(max(1, scalableCount))
            compressedStrokes = compressedStrokes.map {
                decimated(
                    points: $0.points,
                    times: $0.times,
                    ratio: ratio
                )
            }
        }
        let cropMinSide = max(1, min(crop.width, crop.height))
        var records: [HandwritingStrokeRecord] = []
        records.reserveCapacity(strokes.count)
        var totalDuration: Float = 0
        for (index, stroke) in strokes.enumerated() {
            let simplifiedStroke = compressedStrokes[index]
            var points: [HandwritingPointRecord] = []
            points.reserveCapacity(simplifiedStroke.points.count)
            for pointIndex in simplifiedStroke.points.indices {
                let point = simplifiedStroke.points[pointIndex]
                let time = simplifiedStroke.times.indices.contains(pointIndex)
                    ? simplifiedStroke.times[pointIndex]
                    : Double(pointIndex) * 0.012
                let clampedTime = min(120, max(0, time))
                let strokeStart = min(
                    120,
                    max(0, stroke.startedAt - originTime)
                )
                points.append(
                    HandwritingPointRecord(
                        x: Float((point.x - crop.minX) / crop.width),
                        y: Float((point.y - crop.minY) / crop.height),
                        t: Float(clampedTime)
                    )
                )
                totalDuration = max(
                    totalDuration,
                    min(120, Float(strokeStart) + Float(clampedTime))
                )
            }
            records.append(
                HandwritingStrokeRecord(
                    points: points,
                    color: rgbaHex(stroke.color),
                    width: Float(stroke.width / cropMinSide),
                    start: Float(min(120, max(0, stroke.startedAt - originTime)))
                )
            )
        }
        return HandwritingMessagePayload(
            mode: mode,
            aspect: Float(crop.width / crop.height),
            background: rgbaHex(background),
            strokes: records,
            duration: totalDuration
        )
    }

    private static func simplified(
        points: [CGPoint],
        times: [TimeInterval],
        tolerance: CGFloat
    ) -> (points: [CGPoint], times: [TimeInterval]) {
        guard points.count > 2 else {
            return normalizedSamples(points: points, times: times)
        }
        var keep = Array(repeating: false, count: points.count)
        keep[0] = true
        keep[points.count - 1] = true
        var stack: [(Int, Int)] = [(0, points.count - 1)]
        let threshold = tolerance * tolerance
        while let (start, end) = stack.popLast() {
            guard end > start + 1 else { continue }
            let a = points[start]
            let b = points[end]
            let dx = b.x - a.x
            let dy = b.y - a.y
            let lengthSquared = max(0.000_001, dx * dx + dy * dy)
            var farthest = start
            var farthestDistance: CGFloat = 0
            for index in (start + 1)..<end {
                let p = points[index]
                let cross = abs(
                    dx * (p.y - a.y) - dy * (p.x - a.x)
                )
                let distance = cross * cross / lengthSquared
                if distance > farthestDistance {
                    farthestDistance = distance
                    farthest = index
                }
            }
            if farthestDistance > threshold {
                keep[farthest] = true
                stack.append((start, farthest))
                stack.append((farthest, end))
            }
        }
        let normalized = normalizedSamples(points: points, times: times)
        var outputPoints: [CGPoint] = []
        var outputTimes: [TimeInterval] = []
        outputPoints.reserveCapacity(max(1, points.count / 2))
        outputTimes.reserveCapacity(max(1, times.count / 2))
        for index in points.indices where keep[index] {
            outputPoints.append(normalized.points[index])
            outputTimes.append(normalized.times[index])
        }
        return (outputPoints, outputTimes)
    }

    private static func normalizedSamples(
        points: [CGPoint],
        times: [TimeInterval]
    ) -> (points: [CGPoint], times: [TimeInterval]) {
        let safeTimes = points.indices.map { index in
            times.indices.contains(index)
                ? max(0, times[index])
                : Double(index) * 0.012
        }
        return (points, safeTimes)
    }

    private static func decimated(
        points: [CGPoint],
        times: [TimeInterval],
        ratio: Double
    ) -> (points: [CGPoint], times: [TimeInterval]) {
        guard points.count > 2 else { return (points, times) }
        let count = max(
            2,
            min(points.count, Int(Double(points.count) * ratio))
        )
        let normalized = normalizedSamples(points: points, times: times)
        var outputPoints: [CGPoint] = []
        var outputTimes: [TimeInterval] = []
        outputPoints.reserveCapacity(count)
        outputTimes.reserveCapacity(count)
        for offset in 0..<count {
            let progress = Double(offset) / Double(max(1, count - 1))
            let index = min(
                points.count - 1,
                Int((progress * Double(points.count - 1)).rounded())
            )
            outputPoints.append(normalized.points[index])
            outputTimes.append(normalized.times[index])
        }
        return (outputPoints, outputTimes)
    }

    private static func rgbaHex(_ color: UIColor) -> String {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 1
        if !color.getRed(
            &red,
            green: &green,
            blue: &blue,
            alpha: &alpha
        ) {
            let fallback = CIColor(color: color)
            red = fallback.red
            green = fallback.green
            blue = fallback.blue
            alpha = fallback.alpha
        }
        return String(
            format: "#%02X%02X%02X%02X",
            Int(max(0, min(1, red)) * 255),
            Int(max(0, min(1, green)) * 255),
            Int(max(0, min(1, blue)) * 255),
            Int(max(0, min(1, alpha)) * 255)
        )
    }
}

private func handwritingColor(_ value: String) -> UIColor {
    let clean = value.trimmingCharacters(
        in: CharacterSet(charactersIn: "#")
    )
    guard clean.count == 8,
          let packed = UInt64(clean, radix: 16) else {
        return .label
    }
    return UIColor(
        red: CGFloat((packed >> 24) & 0xFF) / 255,
        green: CGFloat((packed >> 16) & 0xFF) / 255,
        blue: CGFloat((packed >> 8) & 0xFF) / 255,
        alpha: CGFloat(packed & 0xFF) / 255
    )
}

final class HandwritingPlaybackView: UIView {
    private var payload: HandwritingMessagePayload?
    private var renderedSize = CGSize.zero
    private var pendingAnimation = false
    private var strokeLayers: [CAShapeLayer] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = true
        isUserInteractionEnabled = false
        clipsToBounds = true
        layer.cornerCurve = .continuous
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(
        _ payload: HandwritingMessagePayload,
        animated: Bool
    ) {
        self.payload = payload
        backgroundColor = handwritingColor(payload.background)
        renderedSize = .zero
        pendingAnimation = animated
        setNeedsLayout()
    }

    func clear() {
        payload = nil
        pendingAnimation = false
        renderedSize = .zero
        strokeLayers.forEach { $0.removeFromSuperlayer() }
        strokeLayers.removeAll(keepingCapacity: true)
    }

    func replay(animated: Bool = true) {
        guard bounds.width > 1,
              bounds.height > 1,
              let payload else { return }
        render(payload, animated: animated)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if bounds.size != renderedSize, let payload {
            render(payload, animated: pendingAnimation)
            pendingAnimation = false
        }
    }

    private func render(
        _ payload: HandwritingMessagePayload,
        animated: Bool
    ) {
        guard bounds.width > 1, bounds.height > 1 else { return }
        renderedSize = bounds.size
        layer.removeAllAnimations()
        strokeLayers.forEach { $0.removeFromSuperlayer() }
        strokeLayers.removeAll(keepingCapacity: true)
        let scale = min(bounds.width, bounds.height)
        let total = max(0.35, Double(payload.duration))
        let timeScale = total > 3.2 ? 3.2 / total : 1.0
        let now = CACurrentMediaTime()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for stroke in payload.strokes {
            let points = stroke.points.map { point in
                CGPoint(
                    x: CGFloat(point.x) * bounds.width,
                    y: CGFloat(point.y) * bounds.height
                )
            }
            let path = HandwritingStrokeRenderer.path(
                for: points
            ).cgPath
            let shape = CAShapeLayer()
            shape.frame = bounds
            shape.fillColor = UIColor.clear.cgColor
            shape.strokeColor = handwritingColor(stroke.color).cgColor
            shape.lineWidth = max(1, CGFloat(stroke.width) * scale)
            shape.lineCap = .round
            shape.lineJoin = .round
            shape.path = path
            layer.addSublayer(shape)
            strokeLayers.append(shape)
            let lastTime = Double(stroke.points.last?.t ?? 0)
            if animated, !UIAccessibility.isReduceMotionEnabled {
                shape.strokeEnd = 1
                let reveal = CABasicAnimation(
                    keyPath: "strokeEnd"
                )
                reveal.fromValue = 0
                reveal.toValue = 1
                reveal.beginTime = now
                    + Double(stroke.start) * timeScale
                reveal.duration = max(
                    0.055,
                    lastTime * timeScale
                )
                reveal.timingFunction = CAMediaTimingFunction(
                    name: .easeInEaseOut
                )
                reveal.fillMode = .both
                reveal.isRemovedOnCompletion = false
                shape.add(reveal, forKey: "handwriting.reveal")
            } else {
                shape.strokeEnd = 1
            }
        }
        CATransaction.commit()
    }
}

struct HandwritingReplayItem: Identifiable {
    let id: String
    let payload: HandwritingMessagePayload
}

private struct HandwritingPlaybackRepresentable: UIViewRepresentable {
    let payload: HandwritingMessagePayload
    let token: Int
    let animated: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> HandwritingPlaybackView {
        let view = HandwritingPlaybackView(frame: .zero)
        view.configure(payload, animated: animated)
        context.coordinator.lastToken = token
        return view
    }

    func updateUIView(
        _ uiView: HandwritingPlaybackView,
        context: Context
    ) {
        guard context.coordinator.lastToken != token else {
            return
        }
        context.coordinator.lastToken = token
        uiView.configure(payload, animated: animated)
    }

    final class Coordinator {
        var lastToken = -1
    }
}

struct HandwritingReplayView: View {
    let item: HandwritingReplayItem

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var replayToken = 0

    private var title: String {
        item.payload.mode == .doodle
            ? Tr("画笔")
            : Tr("手写消息")
    }

    var body: some View {
        GeometryReader { proxy in
            let aspect = max(
                0.32,
                min(3.2, CGFloat(item.payload.aspect))
            )
            let maxWidth = max(160, proxy.size.width - 32)
            let maxHeight = max(180, proxy.size.height - 172)
            let height = min(maxHeight, maxWidth / aspect)
            let width = min(maxWidth, height * aspect)

            ZStack {
                Color(hex: 0x050507)
                    .ignoresSafeArea()
                playbackStage(width: width, height: height)
                controls
            }
        }
        .statusBarHidden(true)
    }

    private func playbackStage(
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        HandwritingPlaybackRepresentable(
            payload: item.payload,
            token: replayToken,
            animated: !reduceMotion
        )
        .allowsHitTesting(false)
        .frame(width: width, height: height)
        .clipShape(
            RoundedRectangle(
                cornerRadius: 28,
                style: .continuous
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: 28,
                style: .continuous
            )
            .stroke(
                Color.white.opacity(0.13),
                lineWidth: 0.7
            )
        }
        .shadow(
            color: Color.black.opacity(0.48),
            radius: 34,
            y: 18
        )
    }

    private var controls: some View {
        VStack(spacing: 0) {
            topBar
            Spacer(minLength: 0)
            replayButton
                .padding(.bottom, max(12, L.safeBottom + 10))
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            glassIconButton(
                symbol: "xmark",
                label: Tr("关闭")
            ) {
                dismiss()
            }

            Spacer(minLength: 0)

            Text(title)
                .font(systemTextFont(
                    16,
                    .semibold,
                    relativeTo: .headline
                ))
                .foregroundStyle(.white)
                .padding(.horizontal, 15)
                .frame(height: 36)
                .background {
                    NativeMediaGlassSurface(
                        shape: AnyShape(
                            Capsule(style: .continuous)
                        ),
                        interactive: false,
                        showsEdge: true,
                        clear: true,
                        tint: nil,
                        liquid: true
                    )
                }

            Spacer(minLength: 0)

            glassIconButton(
                symbol: "arrow.counterclockwise",
                label: Tr("重播")
            ) {
                replay()
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, max(8, L.safeTop))
    }

    private var replayButton: some View {
        Button {
            replay()
        } label: {
            Label(
                Tr("重播"),
                systemImage: "arrow.counterclockwise"
            )
            .font(systemTextFont(
                14.5,
                .semibold,
                relativeTo: .subheadline
            ))
            .foregroundStyle(.white)
            .padding(.horizontal, 17)
            .frame(height: 44)
        }
        .buttonStyle(XDesignPressStyle(scale: 0.95))
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    Capsule(style: .continuous)
                ),
                interactive: true,
                showsEdge: true,
                clear: true,
                tint: nil,
                liquid: true
            )
        }
        .clipShape(Capsule(style: .continuous))
    }

    private func glassIconButton(
        symbol: String,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(
                    size: 15,
                    weight: .bold
                ))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(XDesignPressStyle(scale: 0.92))
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Circle()),
                interactive: true,
                showsEdge: true,
                clear: true,
                tint: nil,
                liquid: true
            )
        }
        .clipShape(Circle())
        .accessibilityLabel(label)
    }

    private func replay() {
        UIImpactFeedbackGenerator(style: .light)
            .impactOccurred(intensity: 0.72)
        replayToken &+= 1
    }
}

private final class HandwritingDraft: ObservableObject {
    @Published var canUndo = false
    @Published var canRedo = false
    @Published var isEmpty = true

    var strokes: [HandwritingStroke] = []
    private var redoStack: [HandwritingStroke] = []
    var strokeColor = UIColor(red: 0.08, green: 0.09, blue: 0.11, alpha: 1)
    var strokeWidth: CGFloat = 5.5
    weak var canvas: HandwritingCanvasView?

    func finishStroke(_ stroke: HandwritingStroke) {
        strokes.append(stroke)
        redoStack.removeAll(keepingCapacity: true)
        refreshState()
    }

    func undo() {
        guard let last = strokes.popLast() else { return }
        redoStack.append(last)
        canvas?.reloadStrokes(strokes)
        refreshState()
    }

    func redo() {
        guard let restored = redoStack.popLast() else { return }
        strokes.append(restored)
        canvas?.reloadStrokes(strokes)
        refreshState()
    }

    func clear() {
        guard !strokes.isEmpty else { return }
        canvas?.clearCanvas()
        redoStack = Array(strokes.reversed())
        strokes.removeAll(keepingCapacity: true)
        refreshState()
    }

    func refreshState() {
        canUndo = !strokes.isEmpty
        canRedo = !redoStack.isEmpty
        isEmpty = strokes.isEmpty
    }

    func render(on background: UIColor) -> UIImage? {
        guard let canvas else { return nil }
        return canvas.renderImage(
            strokes: strokes,
            background: background
        )
    }

    func payload(
        mode: MessageHandwritingMode,
        background: UIColor
    ) -> HandwritingMessagePayload? {
        guard let canvas else { return nil }
        return canvas.makePayload(
            strokes: strokes,
            mode: mode,
            background: background
        )
    }
}

private struct HandwritingCanvasRepresentable: UIViewRepresentable {
    @ObservedObject var draft: HandwritingDraft

    func makeUIView(context: Context) -> HandwritingCanvasView {
        let view = HandwritingCanvasView(frame: .zero)
        view.backgroundColor = .clear
        view.draft = draft
        draft.canvas = view
        return view
    }

    func updateUIView(
        _ uiView: HandwritingCanvasView,
        context: Context
    ) {
        if uiView.draft !== draft {
            uiView.draft = draft
            draft.canvas = uiView
        }
    }
}

private final class HandwritingCanvasView: UIView {
    weak var draft: HandwritingDraft?
    private var strokeLayers: [CAShapeLayer] = []
    private var currentPoints: [CGPoint] = []
    private var currentTimes: [TimeInterval] = []
    private var currentStartedAt: TimeInterval = 0
    private var currentLayer: CAShapeLayer?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false
        backgroundColor = .clear
        clipsToBounds = true
        isMultipleTouchEnabled = false
        contentMode = .redraw
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        strokeLayers.forEach { $0.frame = bounds }
        currentLayer?.frame = bounds
        CATransaction.commit()
    }

    override func touchesBegan(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        guard let touch = touches.first, let draft else { return }
        currentPoints = [touch.location(in: self)]
        currentStartedAt = touch.timestamp
        currentTimes = [0]
        let layer = CAShapeLayer()
        layer.frame = bounds
        layer.fillColor = UIColor.clear.cgColor
        layer.strokeColor = draft.strokeColor.cgColor
        layer.lineWidth = draft.strokeWidth
        layer.lineCap = .round
        layer.lineJoin = .round
        self.layer.addSublayer(layer)
        currentLayer = layer
        strokeLayers.append(layer)
        updateCurrentPath()
        UISelectionFeedbackGenerator().selectionChanged()
    }

    override func touchesMoved(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        guard let touch = touches.first else { return }
        let samples = event?.coalescedTouches(for: touch) ?? [touch]
        for sample in samples {
            let point = sample.location(in: self)
            guard let last = currentPoints.last,
                  hypot(point.x - last.x, point.y - last.y) > 0.35
            else { continue }
            currentPoints.append(point)
            currentTimes.append(
                max(0, sample.timestamp - currentStartedAt)
            )
        }
        updateCurrentPath()
    }

    override func touchesEnded(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        finishCurrentStroke()
    }

    override func touchesCancelled(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        finishCurrentStroke()
    }

    private func updateCurrentPath() {
        guard let layer = currentLayer, let draft else { return }
        let stroke = HandwritingStroke(
            points: currentPoints,
            times: currentTimes,
            startedAt: currentStartedAt,
            color: draft.strokeColor,
            width: draft.strokeWidth
        )
        layer.path = HandwritingStrokeRenderer.path(for: stroke).cgPath
    }

    private func finishCurrentStroke() {
        guard let draft, !currentPoints.isEmpty else {
            currentPoints.removeAll(keepingCapacity: true)
            currentTimes.removeAll(keepingCapacity: true)
            currentLayer = nil
            return
        }
        let stroke = HandwritingStroke(
            points: currentPoints,
            times: currentTimes,
            startedAt: currentStartedAt,
            color: draft.strokeColor,
            width: draft.strokeWidth
        )
        draft.finishStroke(stroke)
        currentPoints.removeAll(keepingCapacity: true)
        currentTimes.removeAll(keepingCapacity: true)
        currentLayer = nil
    }

    func reloadStrokes(_ strokes: [HandwritingStroke]) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        strokeLayers.forEach { $0.removeFromSuperlayer() }
        currentLayer?.removeFromSuperlayer()
        strokeLayers.removeAll(keepingCapacity: true)
        currentLayer = nil
        currentPoints.removeAll(keepingCapacity: true)
        currentTimes.removeAll(keepingCapacity: true)
        for stroke in strokes {
            let layer = CAShapeLayer()
            layer.frame = bounds
            layer.fillColor = UIColor.clear.cgColor
            layer.strokeColor = stroke.color.cgColor
            layer.lineWidth = stroke.width
            layer.lineCap = .round
            layer.lineJoin = .round
            layer.path = HandwritingStrokeRenderer.path(
                for: stroke
            ).cgPath
            self.layer.addSublayer(layer)
            strokeLayers.append(layer)
        }
        CATransaction.commit()
    }

    func clearCanvas() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        strokeLayers.forEach { $0.removeFromSuperlayer() }
        currentLayer?.removeFromSuperlayer()
        strokeLayers.removeAll(keepingCapacity: true)
        currentLayer = nil
        currentPoints.removeAll(keepingCapacity: true)
        currentTimes.removeAll(keepingCapacity: true)
        CATransaction.commit()
    }

    func makePayload(
        strokes: [HandwritingStroke],
        mode: MessageHandwritingMode,
        background: UIColor
    ) -> HandwritingMessagePayload? {
        HandwritingVectorExporter.payload(
            strokes: strokes,
            canvasSize: bounds.size,
            mode: mode,
            background: background
        )
    }

    func renderImage(
        strokes: [HandwritingStroke],
        background: UIColor
    ) -> UIImage? {
        guard bounds.width > 1,
              bounds.height > 1,
              !strokes.isEmpty else { return nil }
        let scale = min(1080 / bounds.width, 1440 / bounds.height)
        let outputSize = CGSize(
            width: floor(bounds.width * scale),
            height: floor(bounds.height * scale)
        )
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = true
        format.scale = 1
        return UIGraphicsImageRenderer(
            size: outputSize,
            format: format
        ).image { rendererContext in
            let context = rendererContext.cgContext
            background.setFill()
            context.fill(CGRect(origin: .zero, size: outputSize))
            context.scaleBy(x: scale, y: scale)
            for stroke in strokes {
                HandwritingStrokeRenderer.draw(stroke, in: context)
            }
        }
    }
}

private enum HandwritingInk: CaseIterable, Identifiable {
    case graphite
    case slate
    case red
    case blue
    case mint
    case teal
    case indigo
    case violet
    case rose
    case coral
    case orange
    case sunlight
    case custom

    static var presets: [HandwritingInk] {
        allCases.filter { $0 != .custom }
    }

    var id: String {
        switch self {
        case .graphite: return "graphite"
        case .slate: return "slate"
        case .red: return "red"
        case .blue: return "blue"
        case .mint: return "mint"
        case .teal: return "teal"
        case .indigo: return "indigo"
        case .violet: return "violet"
        case .rose: return "rose"
        case .coral: return "coral"
        case .orange: return "orange"
        case .sunlight: return "sunlight"
        case .custom: return "custom"
        }
    }

    var title: String {
        switch self {
        case .graphite:
            return Tr("石墨")
        case .slate:
            return Tr("岩灰")
        case .red:
            return Tr("朱红")
        case .blue:
            return Tr("短信蓝")
        case .mint:
            return Tr("薄荷")
        case .teal:
            return Tr("青蓝")
        case .indigo:
            return Tr("靛蓝")
        case .violet:
            return Tr("紫罗兰")
        case .rose:
            return Tr("玫瑰")
        case .coral:
            return Tr("珊瑚")
        case .orange:
            return Tr("暖橙")
        case .sunlight:
            return Tr("暖阳")
        case .custom:
            return Tr("自选")
        }
    }

    func color(dark: Bool) -> UIColor {
        switch self {
        case .graphite:
            return dark
                ? UIColor(red: 0.96, green: 0.97, blue: 0.99, alpha: 1)
                : UIColor(red: 0.08, green: 0.09, blue: 0.11, alpha: 1)
        case .slate:
            return dark
                ? UIColor(red: 0.72, green: 0.73, blue: 0.76, alpha: 1)
                : UIColor(red: 0.38, green: 0.39, blue: 0.42, alpha: 1)
        case .red:
            return UIColor(red: 1.0, green: 0.23, blue: 0.19, alpha: 1)
        case .blue:
            return UIColor(red: 0.04, green: 0.48, blue: 1.0, alpha: 1)
        case .mint:
            return UIColor(red: 0.20, green: 0.78, blue: 0.35, alpha: 1)
        case .teal:
            return UIColor(red: 0.20, green: 0.68, blue: 0.90, alpha: 1)
        case .indigo:
            return UIColor(red: 0.35, green: 0.34, blue: 0.84, alpha: 1)
        case .violet:
            return UIColor(red: 0.69, green: 0.32, blue: 0.87, alpha: 1)
        case .rose:
            return UIColor(red: 1.0, green: 0.18, blue: 0.33, alpha: 1)
        case .coral:
            return UIColor(red: 1.0, green: 0.36, blue: 0.26, alpha: 1)
        case .orange:
            return UIColor(red: 1.0, green: 0.52, blue: 0.10, alpha: 1)
        case .sunlight:
            return UIColor(red: 0.96, green: 0.72, blue: 0.08, alpha: 1)
        case .custom:
            return .systemBlue
        }
    }
}

private enum HandwritingTool: CaseIterable, Identifiable {
    case pen
    case highlighter
    case eraser

    var id: String { title }

    var title: String {
        switch self {
        case .pen: return Tr("画笔")
        case .highlighter: return Tr("荧光笔")
        case .eraser: return Tr("橡皮")
        }
    }

    var symbol: String {
        switch self {
        case .pen: return "pencil.tip"
        case .highlighter: return "highlighter"
        case .eraser: return "eraser"
        }
    }
}

private struct HandwritingPenSize: Identifiable {
    let width: CGFloat
    let title: String

    var id: CGFloat { width }

    static let all: [HandwritingPenSize] = [
        HandwritingPenSize(width: 3.8, title: Tr("细")),
        HandwritingPenSize(width: 5.5, title: Tr("中")),
        HandwritingPenSize(width: 8.0, title: Tr("粗"))
    ]
}

enum MessageHandwritingMode: String, Codable, Hashable {
    case handwriting
    case doodle

    var defaultTitle: String {
        switch self {
        case .handwriting: return Tr("手写")
        case .doodle: return Tr("涂鸦")
        }
    }

    var defaultSubtitle: String {
        switch self {
        case .handwriting: return Tr("手写消息")
        case .doodle: return Tr("画笔")
        }
    }
}

struct MessageHandwritingPadView: View {
    let dark: Bool
    var mode: MessageHandwritingMode = .handwriting
    var title: String? = nil
    var subtitle: String? = nil
    var sendTitle: String = Tr("发送")
    let onCancel: () -> Void
    var onSend: ((UIImage) -> Void)? = nil
    var onSendPayload: ((HandwritingMessagePayload) -> Void)? = nil

    @StateObject private var draft = HandwritingDraft()
    @State private var ink: HandwritingInk = .graphite
    @State private var tool: HandwritingTool = .pen
    @State private var penWidth: CGFloat = 5.5
    @State private var customColor = Color(
        red: 0.04,
        green: 0.48,
        blue: 1.0
    )

    private var selectedInkColor: UIColor {
        ink == .custom ? UIColor(customColor) : ink.color(dark: dark)
    }

    private var canvasBackground: UIColor {
        dark
            ? UIColor(red: 0.055, green: 0.060, blue: 0.071, alpha: 1)
            : UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1)
    }

    private var pageBackground: Color {
        dark ? Color(hex: 0x070709) : Color(hex: 0xF4F4F7)
    }

    private var displayTitle: String {
        title ?? mode.defaultTitle
    }

    private var displaySubtitle: String {
        subtitle ?? mode.defaultSubtitle
    }

    var body: some View {
        GeometryReader { proxy in
            let landscape = proxy.size.width > proxy.size.height
            ZStack {
                Color(uiColor: canvasBackground)

                if mode == .handwriting {
                    VStack(spacing: 0) {
                        ForEach(0..<4, id: \.self) { _ in
                            Spacer(minLength: 0)
                            Rectangle()
                                .fill(
                                    (dark
                                     ? Color.white
                                     : Color.black)
                                        .opacity(0.055)
                                )
                                .frame(height: 0.6)
                        }
                        Spacer(minLength: 0)
                    }
                    .allowsHitTesting(false)
                }

                HandwritingCanvasRepresentable(draft: draft)
                    .frame(
                        width: proxy.size.width,
                        height: proxy.size.height
                    )

                if draft.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "scribble.variable")
                            .font(.system(size: 31, weight: .light))
                            .symbolRenderingMode(.hierarchical)
                        Text(
                            mode == .handwriting
                                ? Tr("用手指写字")
                                : Tr("用手指涂鸦")
                        )
                            .font(systemTextFont(
                                16,
                                .medium,
                                relativeTo: .body
                            ))
        Text(
                            mode == .handwriting
                                ? Tr("矢量笔迹 · 可逐笔重播")
                                : Tr("松手后可继续画，也可以撤回")
                        )
                            .font(systemTextFont(
                                12.5,
                                .regular,
                                relativeTo: .footnote
                            ))
                            .foregroundStyle(C.subLabel)
                        if mode == .doodle {
                            Text(Tr("支持荧光笔、橡皮、重做与更多颜色"))
                                .font(systemTextFont(
                                    11.5,
                                    .regular,
                                    relativeTo: .caption1
                                ))
                                .foregroundStyle(
                                    C.subLabel.opacity(0.82)
                                )
                        }
                    }
                    .foregroundStyle(C.subLabel)
                    .allowsHitTesting(false)
                }

                VStack(spacing: 0) {
                    topBar(compact: landscape)

                    Spacer(minLength: 0)

                    if landscape {
                        compactToolBar
                    } else {
                        toolBar
                    }
                }
            }
            .frame(
                width: proxy.size.width,
                height: proxy.size.height
            )
        }
        .ignoresSafeArea()
        .background(pageBackground.ignoresSafeArea())
        .preferredColorScheme(dark ? .dark : .light)
        .onAppear {
            if mode == .handwriting {
                ink = .graphite
                tool = .pen
                penWidth = 5.5
            }
            applyDrawingStyle()
        }
        .statusBarHidden(true)
    }

    private func topBar(compact: Bool) -> some View {
        HStack(spacing: 12) {
            Button(action: onCancel) {
                Text(Tr("取消"))
                    .font(systemTextFont(
                        16,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(C.label)
                    .frame(height: compact ? 40 : 44)
                    .padding(.horizontal, 4)
            }
            .buttonStyle(XDesignPressStyle())
            .accessibilityLabel(Tr("取消"))

            Spacer(minLength: 0)

            VStack(spacing: 1) {
                Text(Tr(displayTitle))
                    .font(systemTextFont(
                        17,
                        .semibold,
                        relativeTo: .headline
                    ))
                    .foregroundStyle(C.label)
                Text(Tr(displaySubtitle))
                    .font(systemTextFont(
                        10.5,
                        .medium,
                        relativeTo: .caption2
                    ))
                    .tracking(0.8)
                    .foregroundStyle(C.subLabel)
            }

            Spacer(minLength: 0)

            Button(action: send) {
                Text(Tr(sendTitle))
                    .font(systemTextFont(
                        15.5,
                        .semibold,
                        relativeTo: .subheadline
                    ))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(height: compact ? 34 : 36)
                    .background(
                        Capsule().fill(
                            draft.isEmpty
                                ? Color(uiColor: .systemBlue).opacity(0.34)
                                : Color(uiColor: .systemBlue)
                        )
                    )
            }
            .buttonStyle(XDesignPressStyle())
            .disabled(draft.isEmpty)
            .accessibilityLabel(Tr("发送手写"))
        }
        .padding(.leading, max(16, L.safeLeft + 12))
        .padding(.trailing, max(16, L.safeRight + 12))
        .padding(.top, max(compact ? 4 : 8, L.safeTop))
        .padding(.bottom, compact ? 0 : 2)
    }

    @ViewBuilder
    private var toolBar: some View {
        if mode == .handwriting {
            handwritingToolBar
        } else {
            doodleToolBar
        }
    }

    private var handwritingToolBar: some View {
        VStack(spacing: 9) {
            Text(Tr("矢量笔迹 · 可逐笔重播"))
                .font(systemTextFont(
                    12,
                    .medium,
                    relativeTo: .footnote
                ))
                .foregroundStyle(C.subLabel)

            HStack(spacing: 8) {
                toolActionButton(
                    title: Tr("撤回"),
                    symbol: "arrow.uturn.backward",
                    enabled: draft.canUndo
                ) {
                    draft.undo()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }
                toolActionButton(
                    title: Tr("重做"),
                    symbol: "arrow.uturn.forward",
                    enabled: draft.canRedo
                ) {
                    draft.redo()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }
                toolActionButton(
                    title: Tr("清空"),
                    symbol: "trash",
                    tint: Color(uiColor: .systemRed),
                    enabled: !draft.isEmpty
                ) {
                    draft.clear()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }
            }
            .padding(.horizontal, 18)
        }
        .padding(.top, 12)
        .padding(.bottom, max(12, L.safeBottom + 4))
    }

    private var doodleToolBar: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(HandwritingInk.presets) { item in
                        inkButton(item)
                    }

                    ColorPicker(
                        "",
                        selection: Binding(
                            get: { customColor },
                            set: { value in
                                customColor = value
                                ink = .custom
                                if tool == .eraser {
                                    tool = .pen
                                }
                                UISelectionFeedbackGenerator()
                                    .selectionChanged()
                                applyDrawingStyle()
                            }
                        ),
                        supportsOpacity: true
                    )
                    .labelsHidden()
                    .frame(width: 36, height: 36)
                    .overlay {
                        if ink == .custom {
                            Circle()
                                .stroke(
                                    Color(uiColor: .systemBlue),
                                    lineWidth: 2.6
                                )
                                .frame(width: 32, height: 32)
                        }
                    }
                    .accessibilityLabel(Tr("自选颜色"))
                }
                .padding(.horizontal, 18)
            }

            HStack(spacing: 10) {
                HStack(spacing: 6) {
                    ForEach(HandwritingTool.allCases) { item in
                        Button {
                            UISelectionFeedbackGenerator()
                                .selectionChanged()
                            tool = item
                            applyDrawingStyle()
                        } label: {
                            VStack(spacing: 2) {
                                Image(systemName: item.symbol)
                                    .font(.system(
                                        size: 13,
                                        weight: .semibold
                                    ))
                                Text(item.title)
                                    .font(systemTextFont(
                                        10.5,
                                        .medium,
                                        relativeTo: .caption2
                                    ))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)
                            }
                            .foregroundStyle(
                                tool == item
                                    ? Color(uiColor: .systemBlue)
                                    : C.label
                            )
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(
                                tool == item
                                    ? Color(uiColor: .systemBlue)
                                        .opacity(0.12)
                                    : Color.primary.opacity(0.045),
                                in: RoundedRectangle(
                                    cornerRadius: 13,
                                    style: .continuous
                                )
                            )
                            .overlay {
                                RoundedRectangle(
                                    cornerRadius: 13,
                                    style: .continuous
                                )
                                .stroke(
                                    tool == item
                                        ? Color(uiColor: .systemBlue)
                                            .opacity(0.24)
                                        : Color.primary.opacity(0.06),
                                    lineWidth: 0.6
                                )
                            }
                        }
                        .buttonStyle(XDesignPressStyle())
                        .accessibilityLabel(item.title)
                        .accessibilityAddTraits(
                            tool == item ? .isSelected : []
                        )
                    }
                }
                .frame(maxWidth: .infinity)

                HStack(spacing: 4) {
                    ForEach(HandwritingPenSize.all) { item in
                        Button {
                            UISelectionFeedbackGenerator()
                                .selectionChanged()
                            penWidth = item.width
                            applyDrawingStyle()
                        } label: {
                            Circle()
                                .fill(
                                    penWidth == item.width
                                        ? Color(uiColor: .systemBlue)
                                        : C.subLabel
                                )
                                .frame(
                                    width: item.width + 8,
                                    height: item.width + 8
                                )
                                .frame(width: 34, height: 42)
                        }
                        .buttonStyle(XDesignPressStyle())
                        .accessibilityLabel(item.title)
                        .accessibilityAddTraits(
                            penWidth == item.width ? .isSelected : []
                        )
                    }
                }
            }
            .padding(.horizontal, 18)

            HStack(spacing: 8) {
                toolActionButton(
                    title: Tr("撤回"),
                    symbol: "arrow.uturn.backward",
                    enabled: draft.canUndo
                ) {
                    draft.undo()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }

                toolActionButton(
                    title: Tr("重做"),
                    symbol: "arrow.uturn.forward",
                    enabled: draft.canRedo
                ) {
                    draft.redo()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }

                toolActionButton(
                    title: Tr("清空"),
                    symbol: "trash",
                    tint: Color(uiColor: .systemRed),
                    enabled: !draft.isEmpty
                ) {
                    draft.clear()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }
            }
            .padding(.horizontal, 18)
        }
        .padding(.top, 12)
        .padding(.bottom, max(12, L.safeBottom + 4))
    }

    @ViewBuilder
    private var compactToolBar: some View {
        if mode == .handwriting {
            HStack(spacing: 8) {
                Text(Tr("矢量笔迹 · 可逐笔重播"))
                    .font(systemTextFont(
                        12,
                        .medium,
                        relativeTo: .footnote
                    ))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .foregroundStyle(C.subLabel)

                Spacer(minLength: 8)

                compactToolActionButton(
                    title: Tr("撤回"),
                    symbol: "arrow.uturn.backward",
                    enabled: draft.canUndo
                ) {
                    draft.undo()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }
                compactToolActionButton(
                    title: Tr("重做"),
                    symbol: "arrow.uturn.forward",
                    enabled: draft.canRedo
                ) {
                    draft.redo()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }
                compactToolActionButton(
                    title: Tr("清空"),
                    symbol: "trash",
                    tint: Color(uiColor: .systemRed),
                    enabled: !draft.isEmpty
                ) {
                    draft.clear()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 7)
            .padding(.bottom, max(7, L.safeBottom + 2))
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(HandwritingInk.presets) { item in
                        inkButton(item)
                    }

                    customColorPicker

                    Rectangle()
                        .fill(Color.primary.opacity(0.10))
                        .frame(width: 0.5, height: 26)
                        .padding(.horizontal, 2)

                    ForEach(HandwritingTool.allCases) { item in
                        compactToolSelectionButton(item)
                    }

                    Rectangle()
                        .fill(Color.primary.opacity(0.10))
                        .frame(width: 0.5, height: 26)
                        .padding(.horizontal, 2)

                    ForEach(HandwritingPenSize.all) { item in
                        compactPenSizeButton(item)
                    }

                    Rectangle()
                        .fill(Color.primary.opacity(0.10))
                        .frame(width: 0.5, height: 26)
                        .padding(.horizontal, 2)

                    compactToolActionButton(
                        title: Tr("撤回"),
                        symbol: "arrow.uturn.backward",
                        enabled: draft.canUndo
                    ) {
                        draft.undo()
                        UIImpactFeedbackGenerator(style: .light)
                            .impactOccurred()
                    }
                    compactToolActionButton(
                        title: Tr("重做"),
                        symbol: "arrow.uturn.forward",
                        enabled: draft.canRedo
                    ) {
                        draft.redo()
                        UIImpactFeedbackGenerator(style: .light)
                            .impactOccurred()
                    }
                    compactToolActionButton(
                        title: Tr("清空"),
                        symbol: "trash",
                        tint: Color(uiColor: .systemRed),
                        enabled: !draft.isEmpty
                    ) {
                        draft.clear()
                        UIImpactFeedbackGenerator(style: .light)
                            .impactOccurred()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
            }
            .padding(.bottom, max(0, L.safeBottom - 2))
        }
    }

    private var customColorPicker: some View {
        ColorPicker(
            "",
            selection: Binding(
                get: { customColor },
                set: { value in
                    customColor = value
                    ink = .custom
                    if tool == .eraser {
                        tool = .pen
                    }
                    UISelectionFeedbackGenerator()
                        .selectionChanged()
                    applyDrawingStyle()
                }
            ),
            supportsOpacity: true
        )
        .labelsHidden()
        .frame(width: 36, height: 36)
        .overlay {
            if ink == .custom {
                Circle()
                    .stroke(
                        Color(uiColor: .systemBlue),
                        lineWidth: 2.6
                    )
                    .frame(width: 32, height: 32)
            }
        }
        .accessibilityLabel(Tr("自选颜色"))
    }

    private func compactToolSelectionButton(
        _ item: HandwritingTool
    ) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            tool = item
            applyDrawingStyle()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: item.symbol)
                    .font(.system(size: 12.5, weight: .semibold))
                Text(item.title)
                    .font(systemTextFont(
                        11.5,
                        .medium,
                        relativeTo: .caption1
                    ))
                    .lineLimit(1)
            }
            .foregroundStyle(
                tool == item
                    ? Color(uiColor: .systemBlue)
                    : C.label
            )
            .padding(.horizontal, 10)
            .frame(height: 36)
            .background(
                tool == item
                    ? Color(uiColor: .systemBlue).opacity(0.12)
                    : Color.primary.opacity(0.045),
                in: RoundedRectangle(
                    cornerRadius: 11,
                    style: .continuous
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: 11,
                    style: .continuous
                )
                .stroke(
                    tool == item
                        ? Color(uiColor: .systemBlue).opacity(0.24)
                        : Color.primary.opacity(0.06),
                    lineWidth: 0.6
                )
            }
        }
        .buttonStyle(XDesignPressStyle())
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(
            tool == item ? .isSelected : []
        )
    }

    private func compactPenSizeButton(
        _ item: HandwritingPenSize
    ) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            penWidth = item.width
            applyDrawingStyle()
        } label: {
            Circle()
                .fill(
                    penWidth == item.width
                        ? Color(uiColor: .systemBlue)
                        : C.subLabel
                )
                .frame(
                    width: item.width + 8,
                    height: item.width + 8
                )
                .frame(width: 34, height: 36)
        }
        .buttonStyle(XDesignPressStyle())
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(
            penWidth == item.width ? .isSelected : []
        )
    }

    private func compactToolActionButton(
        title: String,
        symbol: String,
        tint: Color = C.label,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(systemTextFont(
                    12.5,
                    .medium,
                    relativeTo: .caption1
                ))
                .foregroundStyle(tint)
                .padding(.horizontal, 11)
                .frame(height: 36)
                .background(
                    Color.primary.opacity(0.055),
                    in: RoundedRectangle(
                        cornerRadius: 11,
                        style: .continuous
                    )
                )
        }
        .buttonStyle(XDesignPressStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.36)
    }

    private func inkButton(_ item: HandwritingInk) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            ink = item
            if tool == .eraser {
                tool = .pen
            }
            applyDrawingStyle()
        } label: {
            Circle()
                .fill(Color(uiColor: item.color(dark: dark)))
                .frame(width: 26, height: 26)
                .overlay {
                    Circle()
                        .stroke(
                            ink == item
                                ? Color(uiColor: .systemBlue)
                                : Color.primary.opacity(0.10),
                            lineWidth: ink == item ? 2.6 : 0.8
                        )
                        .padding(-3.5)
                }
                .frame(width: 36, height: 36)
        }
        .buttonStyle(XDesignPressStyle(scale: 0.92))
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(
            ink == item ? .isSelected : []
        )
    }

    private func toolActionButton(
        title: String,
        symbol: String,
        tint: Color = C.label,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(systemTextFont(
                    13.5,
                    .medium,
                    relativeTo: .subheadline
                ))
                .foregroundStyle(tint)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(
                    Color.primary.opacity(0.055),
                    in: RoundedRectangle(
                        cornerRadius: 13,
                        style: .continuous
                    )
                )
        }
        .buttonStyle(XDesignPressStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.36)
    }

    private func applyDrawingStyle() {
        if mode == .handwriting {
            draft.strokeColor = HandwritingInk.graphite.color(dark: dark)
            draft.strokeWidth = 5.5
            return
        }
        switch tool {
        case .pen:
            draft.strokeColor = selectedInkColor
            draft.strokeWidth = penWidth
        case .highlighter:
            draft.strokeColor = selectedInkColor
                .withAlphaComponent(0.38)
            draft.strokeWidth = penWidth * 2.35
        case .eraser:
            draft.strokeColor = canvasBackground
            draft.strokeWidth = penWidth * 2.25
        }
    }

    private func send() {
        if mode == .handwriting,
           let onSendPayload,
           let payload = draft.payload(
               mode: mode,
               background: canvasBackground
           ) {
            UIImpactFeedbackGenerator(style: .medium)
                .impactOccurred(intensity: 0.86)
            onSendPayload(payload)
            return
        }
        guard let onSend,
              let image = draft.render(on: canvasBackground) else {
            return
        }
        UIImpactFeedbackGenerator(style: .medium)
            .impactOccurred(intensity: 0.86)
        onSend(image)
    }
}
