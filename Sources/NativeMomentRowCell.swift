import SwiftUI
import UIKit
import AVFoundation

struct NativeMomentActions {
    let openComments: (Moment) -> Void
    let openImage: (Moment, Int) -> Void
    let openVideo: (URL) -> Void
    let openAvatar: (User) -> Void
    let openLikes: ([MomentLike]) -> Void
    let avatarPathFor: (String) -> String
    let currentUser: () -> User?
    let isFriend: (String) -> Bool
    let like: (Moment, Bool, @escaping @MainActor (String?) -> Void) -> Void
    let more: (Moment) -> Void
    var contentHeightChanged: ((Moment) -> Void)? = nil
    var allowsMore = true
    var nearbyLikeEffects = false
    var islandTheme = false
    var currentCity: () -> String = { "" }
    var openAvatarImage: ((String) -> Void)? = nil
}

private enum NativeMomentCommentGlyph {
    static let image: UIImage? = render()

    private static func render() -> UIImage? {
        let side: CGFloat = 21
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = UIScreen.main.scale
        format.preferredRange = .extended

        let image = UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { renderer in
            let context = renderer.cgContext
            context.setAllowsAntialiasing(true)
            context.setShouldAntialias(true)
            context.saveGState()
            context.scaleBy(
                x: side / 24,
                y: side / 24
            )

            // A restrained rear echo gives the comment glyph depth without
            // adding color, shadows or a second visual language beside the heart.
            let echo = UIBezierPath()
            echo.move(to: CGPoint(x: 10.2, y: 2.3))
            echo.addLine(to: CGPoint(x: 15.4, y: 2.3))
            echo.addCurve(
                to: CGPoint(x: 21.1, y: 8.0),
                controlPoint1: CGPoint(x: 19.0, y: 2.3),
                controlPoint2: CGPoint(x: 21.1, y: 4.6)
            )
            echo.addLine(to: CGPoint(x: 21.1, y: 11.2))
            echo.addCurve(
                to: CGPoint(x: 18.4, y: 15.2),
                controlPoint1: CGPoint(x: 21.1, y: 13.4),
                controlPoint2: CGPoint(x: 20.0, y: 14.6)
            )
            echo.lineWidth = 1.42
            echo.lineCapStyle = .round
            echo.lineJoinStyle = .round
            UIColor.black.withAlphaComponent(0.42).setStroke()
            echo.stroke()

            let bubble = UIBezierPath()
            bubble.move(to: CGPoint(x: 8.0, y: 4.3))
            bubble.addLine(to: CGPoint(x: 14.7, y: 4.3))
            bubble.addCurve(
                to: CGPoint(x: 19.8, y: 9.4),
                controlPoint1: CGPoint(x: 17.6, y: 4.3),
                controlPoint2: CGPoint(x: 19.8, y: 6.5)
            )
            bubble.addLine(to: CGPoint(x: 19.8, y: 12.5))
            bubble.addCurve(
                to: CGPoint(x: 14.7, y: 17.6),
                controlPoint1: CGPoint(x: 19.8, y: 15.4),
                controlPoint2: CGPoint(x: 17.6, y: 17.6)
            )
            bubble.addLine(to: CGPoint(x: 10.0, y: 17.6))
            bubble.addCurve(
                to: CGPoint(x: 6.1, y: 20.4),
                controlPoint1: CGPoint(x: 8.5, y: 17.6),
                controlPoint2: CGPoint(x: 7.1, y: 19.0)
            )
            bubble.addLine(to: CGPoint(x: 6.0, y: 17.3))
            bubble.addCurve(
                to: CGPoint(x: 3.1, y: 12.6),
                controlPoint1: CGPoint(x: 4.3, y: 17.0),
                controlPoint2: CGPoint(x: 3.1, y: 15.2)
            )
            bubble.addLine(to: CGPoint(x: 3.1, y: 9.4))
            bubble.addCurve(
                to: CGPoint(x: 8.0, y: 4.3),
                controlPoint1: CGPoint(x: 3.1, y: 6.5),
                controlPoint2: CGPoint(x: 5.3, y: 4.3)
            )
            bubble.close()

            // Knock the rear echo out beneath the front card, then add only a
            // trace of translucent body tone so the outline feels dimensional.
            context.setBlendMode(.clear)
            bubble.fill()
            context.setBlendMode(.normal)
            UIColor.black.withAlphaComponent(0.055).setFill()
            bubble.fill()

            bubble.lineWidth = 1.82
            bubble.lineCapStyle = .round
            bubble.lineJoinStyle = .round
            UIColor.black.setStroke()
            bubble.stroke()

            let textLines = UIBezierPath()
            textLines.move(to: CGPoint(x: 7.0, y: 8.8))
            textLines.addLine(to: CGPoint(x: 13.5, y: 8.8))
            textLines.move(to: CGPoint(x: 7.0, y: 12.0))
            textLines.addLine(to: CGPoint(x: 11.4, y: 12.0))
            textLines.lineWidth = 1.48
            textLines.lineCapStyle = .round
            UIColor.black.withAlphaComponent(0.74).setStroke()
            textLines.stroke()
            context.restoreGState()
        }
        return image.withRenderingMode(.alwaysTemplate)
    }
}

final class NativeMomentImageStore {
    static let shared = NativeMomentImageStore()

    func memoryCached(path: String, maxSide: CGFloat) -> UIImage? {
        let key = cacheKey(path, maxSide: maxSide)
        return ImageStore.shared.get(key)
            ?? ImageStore.shared.getBestAvailable(path)
    }

    func cached(path: String, maxSide: CGFloat) -> UIImage? {
        let key = cacheKey(path, maxSide: maxSide)
        if let memory = memoryCached(path: path, maxSide: maxSide) {
            return memory
        }
        let rawKey = ImageCacheKey.stablePath(path)
        guard let data = ImageStore.shared.diskRead(key)
                ?? ImageStore.shared.diskRead(rawKey),
              let image = UIImage(data: data) else { return nil }
        let display = image.momentResized(maxSide: maxSide) ?? image
        ImageStore.shared.put(key, display)
        return display
    }

    func load(path: String, maxSide: CGFloat,
              completion: @escaping (UIImage?) -> Void) {
        let normalized = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else {
            completion(nil)
            return
        }
        if let image = memoryCached(path: normalized, maxSide: maxSide) {
            completion(image)
            return
        }
        let key = cacheKey(normalized, maxSide: maxSide)
        Task.detached(priority: .utility) {
            if let cached = NativeMomentImageStore.shared.cached(
                path: normalized,
                maxSide: maxSide
            ) {
                await MainActor.run { completion(cached) }
                return
            }
            // Local-first moments can still point at a staged file while the
            // background upload is in flight. Decode that file before touching
            // the network, then fall through to the shared loader which knows
            // data URLs and every legacy media origin.
            let localURL: URL? = {
                if let url = URL(string: normalized), url.isFileURL {
                    return url
                }
                if normalized.hasPrefix("/"),
                   FileManager.default.fileExists(atPath: normalized) {
                    return URL(fileURLWithPath: normalized)
                }
                return nil
            }()
            if let localURL,
               let data = try? Data(contentsOf: localURL),
               let full = UIImage(data: data) {
                let image = full.momentResized(maxSide: maxSide) ?? full
                ImageStore.shared.diskWrite(key, data)
                ImageStore.shared.put(key, image)
                ImageStore.shared.put(normalized, image)
                await MainActor.run { completion(image) }
                return
            }
            guard let loaded = await ImageStore.shared.loadImage(
                normalized,
                maxSide: maxSide
            ) else {
                await MainActor.run { completion(nil) }
                return
            }
            let image = loaded.momentResized(maxSide: maxSide) ?? loaded
            ImageStore.shared.put(key, image)
            await MainActor.run { completion(image) }
        }
    }

    private func cacheKey(_ path: String, maxSide: CGFloat) -> String {
        ImageCacheKey.stablePath(path) + "#moment-\(Int(maxSide.rounded()))"
    }

    func prime(path: String, image: UIImage, maxSide: CGFloat = 1440) {
        let normalized = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return }
        let display = image.momentResized(maxSide: maxSide) ?? image
        ImageStore.shared.put(
            cacheKey(normalized, maxSide: maxSide),
            display
        )
        ImageStore.shared.put(normalized, display)
    }

    func persist(path: String, image: UIImage, maxSide: CGFloat = 1440) {
        guard let data = image.jpegData(compressionQuality: 0.86) else { return }
        persist(path: path, data: data, maxSide: maxSide)
    }

    func persist(path: String, data: Data, maxSide: CGFloat = 1440) {
        let normalized = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty, !data.isEmpty,
              let image = UIImage(data: data) else { return }
        let display = image.momentResized(maxSide: maxSide) ?? image
        let sizedKey = cacheKey(normalized, maxSide: maxSide)
        ImageStore.shared.put(sizedKey, display)
        ImageStore.shared.put(normalized, display)
        ImageStore.shared.diskWrite(sizedKey, data)
        let rawKey = ImageCacheKey.stablePath(normalized)
        if rawKey != sizedKey {
            ImageStore.shared.diskWrite(rawKey, data)
        }
    }
}

private extension UIImage {
    func momentResized(maxSide: CGFloat) -> UIImage? {
        guard max(size.width, size.height) > maxSide else { return self }
        let ratio = maxSide / max(size.width, size.height)
        let target = CGSize(width: max(1, size.width * ratio),
                            height: max(1, size.height * ratio))
        let renderer = UIGraphicsImageRenderer(size: target)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
    }
}

private final class NativeMomentImageView: UIImageView {
    private var requestID = UUID()
    private var currentPath = ""
    private var pendingPath = ""
    private var pendingMaxSide: CGFloat = 0
    private var pendingStarted = false
    private var retryTask: Task<Void, Never>?
    private var retryCount = 0
    private let placeholder = UIImageView()

    init() {
        super.init(frame: .zero)
        backgroundColor = UIColor(C.searchBg)
        contentMode = .scaleAspectFill
        clipsToBounds = true
        isUserInteractionEnabled = false
        placeholder.tintColor = UIColor(C.subLabel).withAlphaComponent(0.62)
        placeholder.contentMode = .scaleAspectFit
        placeholder.translatesAutoresizingMaskIntoConstraints = false
        addSubview(placeholder)
        NSLayoutConstraint.activate([
            placeholder.centerXAnchor.constraint(equalTo: centerXAnchor),
            placeholder.centerYAnchor.constraint(equalTo: centerYAnchor),
            placeholder.widthAnchor.constraint(equalToConstant: 22),
            placeholder.heightAnchor.constraint(equalToConstant: 22)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func set(path: String, maxSide: CGFloat, symbol: String? = nil) {
        let normalized = path.trimmingCharacters(in: .whitespacesAndNewlines)
        let pathChanged = normalized != currentPath
        if !pathChanged, image != nil || pendingStarted { return }
        if pathChanged {
            retryTask?.cancel()
            retryTask = nil
            retryCount = 0
        }
        currentPath = normalized
        requestID = UUID()
        let current = requestID
        pendingPath = normalized
        pendingMaxSide = maxSide
        pendingStarted = false
        if let cached = NativeMomentImageStore.shared.memoryCached(
            path: normalized,
            maxSide: maxSide
        ) {
            retryTask?.cancel()
            retryTask = nil
            retryCount = 0
            image = cached
            placeholder.isHidden = true
            pendingStarted = false
            pendingPath = ""
            return
        }
        UIView.performWithoutAnimation {
            image = nil
            placeholder.image = symbol.flatMap { UIImage(systemName: $0) }
            placeholder.isHidden = false
        }
        loadPendingIfVisible(request: current)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            retryTask?.cancel()
            retryTask = nil
            retryCount = 0
            loadPendingIfVisible(request: requestID)
        } else {
            retryTask?.cancel()
            retryTask = nil
        }
    }

    private func loadPendingIfVisible(request: UUID) {
        guard window != nil, !pendingStarted, !pendingPath.isEmpty else { return }
        pendingStarted = true
        let path = pendingPath
        let maxSide = pendingMaxSide
        NativeMomentImageStore.shared.load(path: path, maxSide: maxSide) {
            [weak self] loaded in
            guard let self, self.requestID == request else { return }
            self.pendingStarted = false
            if let loaded {
                self.pendingPath = ""
                self.retryTask?.cancel()
                self.retryTask = nil
                self.retryCount = 0
                UIView.performWithoutAnimation {
                    self.image = loaded
                    self.placeholder.isHidden = true
                }
            } else {
                UIView.performWithoutAnimation {
                    self.image = nil
                    self.placeholder.isHidden = false
                }
                self.scheduleRetry(request: request)
            }
        }
    }

    private func scheduleRetry(request: UUID) {
        guard retryCount < 3 else { return }
        retryCount += 1
        retryTask?.cancel()
        let delay = UInt64(retryCount) * 1_200_000_000
        retryTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: delay)
            guard !Task.isCancelled, let self,
                  self.requestID == request,
                  self.window != nil,
                  self.image == nil,
                  !self.pendingPath.isEmpty,
                  !self.pendingStarted else { return }
            self.retryTask = nil
            self.loadPendingIfVisible(request: request)
        }
    }

    func reset() {
        retryTask?.cancel()
        retryTask = nil
        retryCount = 0
        requestID = UUID()
        currentPath = ""
        pendingPath = ""
        pendingStarted = false
        UIView.performWithoutAnimation {
            image = nil
            placeholder.image = nil
            placeholder.isHidden = false
        }
    }
}

enum MomentTagStyle {
    static let signatureColor =
        Color.dyn(0x67538A, 0xC2ACE9)

    static let colors: [Color] = [
        Color.dyn(0x315A7A, 0x8FB7D8), // 远星蓝
        Color.dyn(0x376C6A, 0x93CBC8), // 月海青
        Color.dyn(0x7C6138, 0xD0B77F), // 琥珀光
        Color.dyn(0x7E4D5D, 0xD0A4B1), // 玫瑰尘
        Color.dyn(0x66517E, 0xB9A8D4), // 紫晶云
        Color.dyn(0x42695A, 0x9AC7B5), // 玉衡绿
        Color.dyn(0x7F503F, 0xCBA48F), // 赤陶星
        Color.dyn(0x4B5966, 0xAAB7C3)  // 暮灰蓝
    ]

    static func color(for raw: String) -> Color {
        let normalized = MomentTagPolicy.labelBody(raw).lowercased()
        if ["星言", "星光", "星轨"].contains(where: {
            normalized.hasPrefix($0)
        }) {
            return signatureColor
        }
        var hash: UInt32 = 2_166_136_261
        for scalar in normalized.unicodeScalars {
            hash ^= scalar.value
            hash = hash &* 16_777_619
        }
        return colors[Int(hash % UInt32(colors.count))]
    }

    static func uiColor(for raw: String) -> UIColor {
        UIColor(color(for: raw))
    }
}

enum MomentTagPolicy {
    /// WeChat-grade topic recognition: the marker must start a token,
    /// contain at least one letter, stop at punctuation/whitespace and
    /// accept an optional closing marker.
    static let pattern =
        #"(?<![A-Za-z0-9_/&=])[#＃][^\s#＃，。！？、,.!?;；:：]{1,40}[#＃]?"#

    static func labelBody(_ raw: String) -> String {
        raw.trimmingCharacters(
            in: CharacterSet(charactersIn: "#＃ ")
        )
    }

    static func isTopic(_ raw: String) -> Bool {
        let body = labelBody(raw)
        guard !body.isEmpty else { return false }
        let scalars = Array(body.unicodeScalars)
        guard scalars.contains(where: {
            CharacterSet.letters.contains($0)
        }) else { return false }
        let values = scalars.map(\.value)
        let isHexColor = [3, 4, 6, 8].contains(values.count)
            && values.allSatisfy { value in
                (48...57).contains(value)
                    || (65...70).contains(value)
                    || (97...102).contains(value)
            }
            && values.contains { (48...57).contains($0) }
        return !isHexColor
    }

    static func labels(in text: String) -> [String] {
        guard !text.isEmpty,
              let regex = try? NSRegularExpression(
                pattern: pattern,
                options: [.caseInsensitive]
              ) else { return [] }
        let source = text as NSString
        let range = NSRange(location: 0, length: source.length)
        var seen = Set<String>()
        return regex.matches(in: text, range: range).compactMap { match in
            let raw = source.substring(with: match.range)
            guard isTopic(raw) else { return nil }
            let key = labelBody(raw).lowercased()
            return seen.insert(key).inserted ? raw : nil
        }
    }
}

private enum NativeMomentTextLayout {
    static func normalized(_ raw: String) -> String {
        let lines = raw
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.replacingOccurrences(
                of: #"[ \t]+$"#,
                with: "",
                options: .regularExpression
            ) }
        var out: [String] = []
        var blankRun = 0
        for line in lines {
            if line.isEmpty {
                blankRun += 1
                if blankRun > 1 { continue }
            } else {
                blankRun = 0
            }
            out.append(line)
        }
        return out.joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private enum NativeMomentTimelineMetrics {
    static let horizontalInset: CGFloat = 16
    static let trailingInset: CGFloat = 16
    static let avatar: CGFloat = 40
    static let avatarGap: CGFloat = 10
    static let contentInset = horizontalInset + avatar + avatarGap
    static let dividerAlpha: CGFloat = 0.52
}

private enum NativeMomentSocialMetrics {
    static let likesHeight: CGFloat = 24
    static let ruleHeight: CGFloat = 0.5
    static let verticalInset: CGFloat = 10
    static let spacing: CGFloat = 8

    static var surface: UIColor {
        UIColor(Color.dyn(0xF8F8F6, 0x1A1A1C))
    }
}

private enum NativeMomentNearbyEffect {
    case rose
    case lightning
}

private final class NativeMomentLikeButton: UIButton {
    private let orbitPrimary = CAShapeLayer()
    private let orbitAccent = CAShapeLayer()
    private let sheen = CAGradientLayer()
    private var nearbyEffectLayers: [CALayer] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = false
        configureEffectLayers()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.insetBy(dx: -6, dy: -6).contains(point)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateEffectGeometry()
    }

    private func configureEffectLayers() {
        for layer in [orbitPrimary, orbitAccent] {
            layer.fillColor = UIColor.clear.cgColor
            layer.lineCap = .round
            layer.lineJoin = .round
            layer.opacity = 0
            layer.zPosition = 9
            self.layer.addSublayer(layer)
        }
        orbitPrimary.strokeColor = UIColor(hex: 0xFF5C7C).cgColor
        orbitPrimary.lineWidth = 1.1
        orbitAccent.strokeColor = UIColor.white
            .withAlphaComponent(0.92).cgColor
        orbitAccent.lineWidth = 1.35
        orbitAccent.zPosition = 10

        sheen.colors = [
            UIColor.clear.cgColor,
            UIColor.white.withAlphaComponent(0.92).cgColor,
            UIColor.clear.cgColor
        ]
        sheen.locations = [0, 0.48, 1]
        sheen.startPoint = CGPoint(x: 0, y: 0.2)
        sheen.endPoint = CGPoint(x: 1, y: 0.8)
        sheen.opacity = 0
        sheen.zPosition = 12
        sheen.masksToBounds = true
        layer.addSublayer(sheen)
    }

    private func updateEffectGeometry() {
        guard bounds.width > 1, bounds.height > 1 else { return }
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let radius = max(6, min(bounds.width, bounds.height) * 0.5 - 1)
        orbitPrimary.frame = bounds
        orbitAccent.frame = bounds
        orbitPrimary.path = UIBezierPath(
            arcCenter: center,
            radius: radius,
            startAngle: -.pi * 0.42,
            endAngle: .pi * 1.18,
            clockwise: true
        ).cgPath
        orbitAccent.path = UIBezierPath(
            arcCenter: center,
            radius: radius,
            startAngle: -.pi * 0.08,
            endAngle: .pi * 0.30,
            clockwise: true
        ).cgPath
        sheen.frame = bounds.insetBy(dx: -5, dy: -5)
        sheen.cornerRadius = bounds.height / 2
    }

    func playLikeEffect() {
        playLikeEffect(nearbyEffect: nil)
    }

    func playLikeEffect(nearbyEffect: NativeMomentNearbyEffect?) {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        layoutIfNeeded()
        updateEffectGeometry()
        cancelLikeEffect()

        let bounce = CAKeyframeAnimation(keyPath: "transform.scale")
        bounce.values = [1, 0.84, 1.12, 1]
        bounce.keyTimes = [0, 0.20, 0.62, 1]
        bounce.duration = 0.50
        bounce.timingFunctions = [
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeOut)
        ]
        layer.add(bounce, forKey: "moment-like-bounce")

        addOrbit(
            orbitPrimary,
            fromScale: 0.52,
            toScale: 1.36,
            fromRotation: -0.52,
            toRotation: 0.42,
            duration: 0.58,
            delay: 0
        )
        addOrbit(
            orbitAccent,
            fromScale: 0.64,
            toScale: 1.20,
            fromRotation: 0.58,
            toRotation: -0.22,
            duration: 0.46,
            delay: 0.025
        )

        let sweepOpacity = CAKeyframeAnimation(keyPath: "opacity")
        sweepOpacity.values = [0, 0.84, 0]
        sweepOpacity.keyTimes = [0, 0.34, 1]
        sweepOpacity.duration = 0.48
        sweepOpacity.isRemovedOnCompletion = true
        let sweepMove = CABasicAnimation(keyPath: "transform.translation.x")
        sweepMove.fromValue = -bounds.width * 0.85
        sweepMove.toValue = bounds.width * 0.85
        sweepMove.duration = 0.48
        sweepMove.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        sheen.opacity = 0
        sheen.add(sweepOpacity, forKey: "moment-like-sheen-opacity")
        sheen.add(sweepMove, forKey: "moment-like-sheen-move")

        if let nearbyEffect {
            switch nearbyEffect {
            case .rose:
                playNearbyRose()
            case .lightning:
                playNearbyLightning()
            }
        }
    }

    func cancelLikeEffect() {
        layer.removeAnimation(forKey: "moment-like-bounce")
        for item in [orbitPrimary, orbitAccent] {
            item.removeAllAnimations()
            item.opacity = 0
        }
        sheen.removeAllAnimations()
        sheen.opacity = 0
        nearbyEffectLayers.forEach { $0.removeFromSuperlayer() }
        nearbyEffectLayers.removeAll(keepingCapacity: true)
    }

    private func playNearbyRose() {
        let replicator = CAReplicatorLayer()
        replicator.frame = bounds
        replicator.instanceCount = 7
        replicator.instanceDelay = 0.018
        replicator.instanceTransform = CATransform3DMakeRotation(
            (.pi * 2) / 7,
            0,
            0,
            1
        )
        replicator.zPosition = 14

        let petal = CAShapeLayer()
        petal.bounds = CGRect(x: 0, y: 0, width: 7, height: 14)
        petal.position = CGPoint(x: bounds.midX, y: bounds.midY)
        petal.path = UIBezierPath(
            ovalIn: CGRect(x: 0, y: 0, width: 7, height: 14)
        ).cgPath
        petal.fillColor = UIColor(hex: 0xFF5877).cgColor

        let move = CAKeyframeAnimation(keyPath: "transform.translation.y")
        move.values = [5, -6, -18]
        move.keyTimes = [0, 0.38, 1]
        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.34, 1.0, 0.62]
        scale.keyTimes = [0, 0.42, 1]
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.96, 0]
        fade.keyTimes = [0, 0.20, 1]
        let group = CAAnimationGroup()
        group.animations = [move, scale, fade]
        group.duration = 0.72
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        group.isRemovedOnCompletion = true
        petal.opacity = 0
        petal.add(group, forKey: "moment-nearby-rose")
        replicator.addSublayer(petal)
        layer.addSublayer(replicator)
        nearbyEffectLayers.append(replicator)
        removeNearbyEffect(replicator, after: 0.80)
    }

    private func playNearbyLightning() {
        let bolt = CAShapeLayer()
        bolt.frame = bounds
        bolt.fillColor = UIColor.clear.cgColor
        bolt.strokeColor = UIColor(hex: 0xFFE15A).cgColor
        bolt.lineWidth = 1.7
        bolt.lineCap = .round
        bolt.lineJoin = .round
        bolt.shadowColor = UIColor(hex: 0xFFE15A).cgColor
        bolt.shadowOpacity = 0.72
        bolt.shadowRadius = 3
        bolt.shadowOffset = .zero
        bolt.zPosition = 14
        bolt.opacity = 0

        let path = UIBezierPath()
        path.move(to: CGPoint(x: 2.5, y: bounds.midY + 1))
        path.addLine(to: CGPoint(x: 7.5, y: bounds.midY - 2))
        path.addLine(to: CGPoint(x: 10.5, y: bounds.midY + 4))
        path.addLine(to: CGPoint(x: 14.5, y: bounds.midY - 4))
        path.addLine(to: CGPoint(x: 18.5, y: bounds.midY + 3))
        path.addLine(to: CGPoint(x: 22.5, y: bounds.midY - 3))
        path.addLine(to: CGPoint(x: 27.5, y: bounds.midY + 1))
        bolt.path = path.cgPath

        let draw = CABasicAnimation(keyPath: "strokeEnd")
        draw.fromValue = 0
        draw.toValue = 1
        draw.duration = 0.24
        draw.timingFunction = CAMediaTimingFunction(name: .easeOut)
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 0]
        fade.keyTimes = [0, 0.32, 1]
        fade.duration = 0.38
        fade.timingFunction = CAMediaTimingFunction(name: .easeOut)
        bolt.add(draw, forKey: "moment-nearby-lightning-draw")
        bolt.add(fade, forKey: "moment-nearby-lightning-fade")
        layer.addSublayer(bolt)
        nearbyEffectLayers.append(bolt)
        removeNearbyEffect(bolt, after: 0.42)
    }

    private func removeNearbyEffect(
        _ layer: CALayer,
        after delay: TimeInterval
    ) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self, weak layer] in
            guard let self, let layer else { return }
            layer.removeFromSuperlayer()
            self.nearbyEffectLayers.removeAll { $0 === layer }
        }
    }

    private func addOrbit(
        _ shape: CAShapeLayer,
        fromScale: CGFloat,
        toScale: CGFloat,
        fromRotation: CGFloat,
        toRotation: CGFloat,
        duration: CFTimeInterval,
        delay: CFTimeInterval
    ) {
        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = fromScale
        scale.toValue = toScale
        let rotation = CABasicAnimation(keyPath: "transform.rotation.z")
        rotation.fromValue = fromRotation
        rotation.toValue = toRotation
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.88
        fade.toValue = 0
        let group = CAAnimationGroup()
        group.animations = [scale, rotation, fade]
        group.duration = duration
        group.beginTime = CACurrentMediaTime() + delay
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        group.isRemovedOnCompletion = true
        shape.opacity = 0
        shape.add(group, forKey: "moment-like-orbit")
    }
}

private final class NativeMomentAvatarView: UIImageView {
    private var requestID = UUID()
    private var ringColor: UIColor?

    init(size: CGFloat, ringColor: UIColor? = nil) {
        self.ringColor = ringColor
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        widthAnchor.constraint(equalToConstant: size).isActive = true
        heightAnchor.constraint(equalToConstant: size).isActive = true
        layer.cornerRadius = size / 2
        layer.borderWidth = ringColor == nil ? 0 : 1.5
        applyRingColor()
        clipsToBounds = true
        contentMode = .scaleAspectFill
        backgroundColor = UIColor(C.searchBg)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard previousTraitCollection?.userInterfaceStyle
                != traitCollection.userInterfaceStyle else { return }
        applyRingColor()
    }

    private func applyRingColor() {
        layer.borderColor = ringColor?
            .resolvedColor(with: traitCollection).cgColor
    }

    func setRingColor(_ color: UIColor?) {
        ringColor = color
        layer.borderWidth = color == nil ? 0 : 1.5
        applyRingColor()
    }

    func set(path: String, size: CGFloat) {
        requestID = UUID()
        let current = requestID
        let key = ImageCacheKey.avatar(path)
        if let cached = ImageStore.shared.get(key) ?? ImageStore.shared.getBestAvailable(path) {
            image = cached
            return
        }
        image = nil
        NativeMomentImageStore.shared.load(path: path, maxSide: max(80, size * 3)) {
            [weak self] loaded in
            guard let self, self.requestID == current, let loaded else { return }
            self.image = loaded
            ImageStore.shared.putAvatar(key, loaded)
        }
    }

    func setPlaceholder(_ text: String) {
        requestID = UUID()
        image = NativeMomentAvatarView.letterImage(text)
    }

    private static func letterImage(_ text: String) -> UIImage {
        let side: CGFloat = 72
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side))
        return renderer.image { _ in
            UIColor(C.searchBg).setFill()
            UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: side, height: side)).fill()
            let value = String(text.prefix(1)) as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: pfUIFont(27, .semibold),
                .foregroundColor: UIColor(C.subLabel)
            ]
            let size = value.size(withAttributes: attrs)
            value.draw(at: CGPoint(x: (side - size.width) / 2,
                                   y: (side - size.height) / 2),
                       withAttributes: attrs)
        }
    }
}

struct NativeMomentVideoPlaybackCandidate {
    let visibility: CGFloat
    let visibleArea: CGFloat
    let visibleHeight: CGFloat
}

private final class NativeMomentMediaControl: UIControl {
    private static weak var activePlaybackControl: NativeMomentMediaControl?

    let imageView = NativeMomentImageView()
    private let videoSurface = UIView()
    private var playerLayer: AVPlayerLayer?
    private var player: AVPlayer?
    private var endObserver: NSObjectProtocol?
    private var statusObservation: NSKeyValueObservation?
    private var timeControlObservation: NSKeyValueObservation?
    private var pendingVideoPath = ""
    private var playbackActive = false
    private var hasRenderedVideo = false
    private let playCircle = UIView()
    private let playIcon = UIImageView(image: UIImage(systemName: "play.fill"))
    private let durationLabel = UILabel()
    private let pinnedLabel = UILabel()
    private let pinnedIcon = UIImageView(image: UIImage(systemName: "pin.fill"))

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        imageView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(imageView)
        NSLayoutConstraint.activate([
            imageView.leadingAnchor.constraint(equalTo: leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: trailingAnchor),
            imageView.topAnchor.constraint(equalTo: topAnchor),
            imageView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        videoSurface.translatesAutoresizingMaskIntoConstraints = false
        videoSurface.isUserInteractionEnabled = false
        addSubview(videoSurface)
        NSLayoutConstraint.activate([
            videoSurface.leadingAnchor.constraint(equalTo: leadingAnchor),
            videoSurface.trailingAnchor.constraint(equalTo: trailingAnchor),
            videoSurface.topAnchor.constraint(equalTo: topAnchor),
            videoSurface.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        playCircle.translatesAutoresizingMaskIntoConstraints = false
        playCircle.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        playCircle.layer.cornerRadius = 27
        playCircle.isUserInteractionEnabled = false
        addSubview(playCircle)
        playIcon.translatesAutoresizingMaskIntoConstraints = false
        playIcon.tintColor = .white
        playIcon.contentMode = .scaleAspectFit
        playCircle.addSubview(playIcon)
        NSLayoutConstraint.activate([
            playCircle.centerXAnchor.constraint(equalTo: centerXAnchor),
            playCircle.centerYAnchor.constraint(equalTo: centerYAnchor),
            playCircle.widthAnchor.constraint(equalToConstant: 54),
            playCircle.heightAnchor.constraint(equalToConstant: 54),
            playIcon.centerXAnchor.constraint(equalTo: playCircle.centerXAnchor, constant: 1.5),
            playIcon.centerYAnchor.constraint(equalTo: playCircle.centerYAnchor),
            playIcon.widthAnchor.constraint(equalToConstant: 21),
            playIcon.heightAnchor.constraint(equalToConstant: 21)
        ])

        durationLabel.translatesAutoresizingMaskIntoConstraints = false
        durationLabel.font = pfUIFont(11.5, .medium)
        durationLabel.textColor = .white
        durationLabel.backgroundColor = UIColor.black.withAlphaComponent(0.62)
        durationLabel.layer.cornerRadius = 9
        durationLabel.clipsToBounds = true
        durationLabel.textAlignment = .center
        durationLabel.isHidden = true
        addSubview(durationLabel)
        NSLayoutConstraint.activate([
            durationLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            durationLabel.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            durationLabel.heightAnchor.constraint(equalToConstant: 20),
            durationLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 48)
        ])

        pinnedLabel.translatesAutoresizingMaskIntoConstraints = false
        pinnedLabel.font = pfUIFont(10.5, .semibold)
        pinnedLabel.textColor = .white
        pinnedLabel.text = Tr("置顶")
        pinnedLabel.backgroundColor = UIColor.black.withAlphaComponent(0.62)
        pinnedLabel.layer.cornerRadius = 10
        pinnedLabel.clipsToBounds = true
        pinnedLabel.textAlignment = .center
        pinnedLabel.isHidden = true
        addSubview(pinnedLabel)
        pinnedIcon.translatesAutoresizingMaskIntoConstraints = false
        pinnedIcon.tintColor = .white
        pinnedIcon.contentMode = .scaleAspectFit
        addSubview(pinnedIcon)
        NSLayoutConstraint.activate([
            pinnedIcon.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            pinnedIcon.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            pinnedIcon.widthAnchor.constraint(equalToConstant: 9),
            pinnedIcon.heightAnchor.constraint(equalToConstant: 9),
            pinnedLabel.leadingAnchor.constraint(equalTo: pinnedIcon.trailingAnchor, constant: 4),
            pinnedLabel.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            pinnedLabel.heightAnchor.constraint(equalToConstant: 22),
            pinnedLabel.widthAnchor.constraint(equalToConstant: 48)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configureImage(path: String, radius: CGFloat) {
        imageView.set(path: path, maxSide: 1440, symbol: "photo")
        clearVideo()
        playCircle.isHidden = true
        pinnedLabel.isHidden = true
        pinnedIcon.isHidden = true
        durationLabel.isHidden = true
        layer.cornerRadius = radius
        layer.borderWidth = 0.6
        layer.borderColor = UIColor(C.label).withAlphaComponent(0.075).cgColor
    }

    func configureVideo(cover: String,
                        videoPath: String,
                        seconds: Int,
                        pinned: Bool,
                        radius: CGFloat) {
        imageView.set(path: cover, maxSide: 1440, symbol: "video")
        clearVideo()
        pendingVideoPath = videoPath
        playCircle.isHidden = false
        pinnedLabel.isHidden = !pinned
        pinnedIcon.isHidden = !pinned
        durationLabel.isHidden = seconds <= 0
        durationLabel.text = String(format: "  %02d:%02d  ",
                                    max(0, seconds) / 60, max(0, seconds) % 60)
        layer.cornerRadius = radius
        layer.borderWidth = 0.6
        layer.borderColor = UIColor(C.label).withAlphaComponent(0.075).cgColor
    }

    func setPlaybackActive(_ active: Bool) {
        if playbackActive == active {
            if active, player == nil {
                installVideoPlayerIfNeeded()
                startPlaybackWhenReady()
            }
            return
        }
        playbackActive = active
        guard !pendingVideoPath.isEmpty else { return }
        if active {
            if let current = Self.activePlaybackControl, current !== self {
                current.playbackActive = false
                current.player?.pause()
                current.timeControlObservation?.invalidate()
                current.timeControlObservation = nil
                current.hasRenderedVideo = false
                current.imageView.isHidden = false
                current.playCircle.isHidden = false
            }
            Self.activePlaybackControl = self
            installVideoPlayerIfNeeded()
            startPlaybackWhenReady()
        } else {
            player?.pause()
            statusObservation?.invalidate()
            statusObservation = nil
            timeControlObservation?.invalidate()
            timeControlObservation = nil
            hasRenderedVideo = false
            imageView.isHidden = false
            if !pendingVideoPath.isEmpty {
                playCircle.isHidden = false
            }
            if Self.activePlaybackControl === self {
                Self.activePlaybackControl = nil
            }
        }
    }

    func videoPlaybackCandidate(
        in ancestor: UIView
    ) -> NativeMomentVideoPlaybackCandidate? {
        guard !pendingVideoPath.isEmpty,
              videoSurface.window != nil else { return nil }
        let rect = videoSurface.convert(videoSurface.bounds, to: ancestor)
        guard rect.width > 0, rect.height > 0 else { return nil }
        let visible = rect.intersection(ancestor.bounds)
        guard !visible.isNull, !visible.isEmpty else {
            return NativeMomentVideoPlaybackCandidate(
                visibility: 0,
                visibleArea: 0,
                visibleHeight: 0
            )
        }
        return NativeMomentVideoPlaybackCandidate(
            visibility: min(
                1,
                max(
                    0,
                    visible.width * visible.height
                        / (rect.width * rect.height)
                )
            ),
            visibleArea: visible.width * visible.height,
            visibleHeight: visible.height
        )
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer?.frame = videoSurface.bounds
    }

    private func clearVideo() {
        player?.pause()
        player = nil
        playerLayer?.removeFromSuperlayer()
        playerLayer = nil
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
        statusObservation?.invalidate()
        statusObservation = nil
        timeControlObservation?.invalidate()
        timeControlObservation = nil
        hasRenderedVideo = false
        imageView.isHidden = false
        pendingVideoPath = ""
    }

    private func installVideoPlayerIfNeeded() {
        guard player == nil, !pendingVideoPath.isEmpty,
              let url = Self.videoURL(for: pendingVideoPath) else { return }
        let player = AVPlayer(url: url)
        player.isMuted = true
        player.automaticallyWaitsToMinimizeStalling = false
        player.actionAtItemEnd = .pause
        let layer = AVPlayerLayer(player: player)
        layer.videoGravity = .resizeAspectFill
        layer.frame = videoSurface.bounds
        videoSurface.layer.addSublayer(layer)
        self.player = player
        playerLayer = layer
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: player.currentItem,
            queue: .main
        ) { [weak self] _ in
            guard let self, self.playbackActive else { return }
            player.seek(to: .zero)
            player.playImmediately(atRate: 1)
        }
    }

    private func startPlaybackWhenReady() {
        guard let player, let item = player.currentItem else { return }
        if item.status != .failed {
            player.playImmediately(atRate: 1)
        }
        statusObservation?.invalidate()
        statusObservation = item.observe(\.status, options: [.new]) {
            [weak self, weak player] item, _ in
            DispatchQueue.main.async {
                guard let self, let player, self.playbackActive else { return }
                if item.status == .readyToPlay {
                    player.playImmediately(atRate: 1)
                } else if item.status == .failed {
                    self.hasRenderedVideo = false
                    self.imageView.isHidden = false
                    self.playCircle.isHidden = false
                }
            }
        }
        timeControlObservation?.invalidate()
        timeControlObservation = player.observe(
            \.timeControlStatus,
            options: [.initial, .new]
        ) { [weak self] player, _ in
            DispatchQueue.main.async {
                guard let self, self.playbackActive else { return }
                let playing = player.timeControlStatus == .playing
                if playing {
                    self.hasRenderedVideo = true
                    self.imageView.isHidden = true
                    self.playCircle.isHidden = true
                } else {
                    self.imageView.isHidden = self.hasRenderedVideo
                    self.playCircle.isHidden = self.hasRenderedVideo
                }
            }
        }
    }

    private static func videoURL(for rawPath: String) -> URL? {
        MomentVideoResolver.url(for: rawPath)
    }
}

final class NativeMomentRowCell: UITableViewCell {
    static let reuseIdentifier = "NativeMomentRowCell"

    private let rootStack = UIStackView()
    private let stressView = UIView()
    private let stressLabel = UILabel()
    private let cardHost = UIView()
    private let card = UIView()
    private let cardStack = UIStackView()
    private let dividerHost = UIView()
    private let rowDivider = UIView()

    private let promotionView = UIView()
    private let promotionIcon = UIImageView()
    private let promotionLabel = UILabel()
    private let sponsorLabel = UILabel()
    private let adLabel = UILabel()

    private let headerView = UIView()
    private let avatar = NativeMomentAvatarView(
        size: NativeMomentTimelineMetrics.avatar
    )
    private let detailStack = UIStackView()
    private let nameLine = UIView()
    private let nameRow = UIStackView()
    private let nameLabel = UILabel()
    private let pinnedIcon = UIImageView(image: UIImage(systemName: "pin.fill"))
    private let timeLabel = UILabel()
    private let sameCityBadge = UIView()
    private let sameCityLabel = UILabel()
    private let moreButton = UIButton(type: .system)
    private let metaRow = UIStackView()

    private let bodyView = UITextView()
    private let expandHost = UIView()
    private let expandButton = UIButton(type: .system)
    private let mediaHost = UIView()
    private let mediaCanvas = UIView()
    private var mediaControls: [NativeMomentMediaControl] = []
    private var mediaWidthConstraint: NSLayoutConstraint!
    private var mediaHeightConstraint: NSLayoutConstraint!

    func playbackCandidate(
        in table: UITableView
    ) -> NativeMomentVideoPlaybackCandidate? {
        mediaControls.compactMap {
            $0.videoPlaybackCandidate(in: table)
        }.max {
            $0.visibleArea < $1.visibleArea
        }
    }

    private let actionHost = UIView()
    private let actionPill = UIView()
    private let actionStack = UIStackView()
    private let likeButton = NativeMomentLikeButton(type: .system)
    private let commentButton = UIButton(type: .system)

    private let socialView = UIView()
    private let socialStack = UIStackView()
    private let likesButton = UIControl()
    private let likeAvatarStack = UIStackView()
    private let likeAvatarViews = (0..<3).map { _ in
        NativeMomentAvatarView(
            size: 18,
            ringColor: NativeMomentSocialMetrics.surface
        )
    }
    private let likeSummaryLabel = UILabel()
    private let socialRule = UIView()
    private let socialCommentsLabel = UILabel()
    private var socialCommentsHeightConstraint: NSLayoutConstraint!
    private var socialHeightConstraint: NSLayoutConstraint!

    private let footerView = UIView()
    private let footerSpinner = UIActivityIndicatorView(style: .medium)
    private let footerLabel = UILabel()

    private var moment: Moment?
    private var actions: NativeMomentActions?
    private var stressHeightConstraint: NSLayoutConstraint!
    private var dividerHeightConstraint: NSLayoutConstraint!
    private var promotionHeightConstraint: NSLayoutConstraint!
    private var pinnedWidthConstraint: NSLayoutConstraint!
    private var pinnedHeightConstraint: NSLayoutConstraint!
    private var moreHeightConstraint: NSLayoutConstraint!
    private var expandHeightConstraint: NSLayoutConstraint!
    private var likesHeightConstraint: NSLayoutConstraint!
    private var socialRuleHeightConstraint: NSLayoutConstraint!
    private var optimisticLiked: Bool?
    private var likeInFlight = false
    private var confirmedLiked = false
    private var queuedLikeDesired: Bool?
    private var likeGeneration = 0
    private var likeAvatarPaths: [Int: String] = [:]
    private let likeHaptic = UIImpactFeedbackGenerator(style: .light)
    private var topInset: NSLayoutConstraint!
    private var bodyIsLong = false
    private var bodyExpanded = false
    private var onToggleBodyExpanded: (() -> Void)?
    private var configuredLayoutWidth: CGFloat = 0
    private var installedMediaSignature = ""
    private var islandTheme = false
    private var feedSurfaceOverride: UIColor?
    private var socialSurfaceOverride: UIColor?
    private var dividerOverride: UIColor?

    private var themedDark: Bool {
        traitCollection.userInterfaceStyle == .dark
    }

    private var themedPrimaryInk: UIColor {
        islandTheme
            ? UIColor(NearbyIslandPalette.primaryInk(themedDark))
            : UIColor(C.label)
    }

    private var themedSecondaryInk: UIColor {
        islandTheme
            ? UIColor(NearbyIslandPalette.secondaryInk(themedDark))
            : UIColor(C.subLabel)
    }

    private var themedLinkInk: UIColor {
        islandTheme
            ? UIColor(NearbyIslandPalette.coral(themedDark))
            : UIColor(C.link)
    }

    private var themedAuthorInk: UIColor {
        islandTheme
            ? UIColor(NearbyIslandPalette.coral(themedDark))
            : MomentSemanticColor.authorNameUI
    }

    private var themedLikeNameInk: UIColor {
        islandTheme
            ? UIColor(NearbyIslandPalette.coral(themedDark))
            : MomentSemanticColor.likeNameUI
    }

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundColor = UIColor(C.momentsBg)
        contentView.backgroundColor = UIColor(C.momentsBg)
        configureHierarchy()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            installMediaIfNeeded()
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        transform = .identity
        contentView.transform = .identity
        layer.removeAllAnimations()
        contentView.layer.removeAllAnimations()
        moment = nil
        actions = nil
        optimisticLiked = nil
        likeInFlight = false
        queuedLikeDesired = nil
        likeGeneration &+= 1
        likeAvatarPaths.removeAll(keepingCapacity: true)
        likeButton.cancelLikeEffect()
        bodyView.attributedText = nil
        onToggleBodyExpanded = nil
        mediaCanvas.subviews.forEach { $0.removeFromSuperview() }
        mediaControls.forEach { $0.setPlaybackActive(false) }
        mediaControls.removeAll(keepingCapacity: true)
        installedMediaSignature = ""
        sameCityBadge.isHidden = true
    }

    static func prefetch(_ moment: Moment) {
        let avatar = moment.author?.avatarPath ?? ""
        if !avatar.isEmpty {
            NativeMomentImageStore.shared.load(path: avatar, maxSide: 120) { _ in }
        }
        for path in moment.images ?? [] {
            NativeMomentImageStore.shared.load(path: path, maxSide: 1440) { _ in }
        }
        if let cover = moment.videoCover, !cover.isEmpty {
            NativeMomentImageStore.shared.load(path: cover, maxSide: 1440) { _ in }
        }
    }

    func configure(item: NativeMomentFeedItem,
                   actions: NativeMomentActions,
                   feedSurface: UIColor? = nil,
                   socialSurface: UIColor? = nil,
                   divider: UIColor? = nil,
                   stressText: String?,
                   footerText: String?,
                   footerWaiting: Bool,
                   bodyExpanded: Bool = false,
                   onToggleBodyExpanded: (() -> Void)? = nil,
                   layoutWidth: CGFloat? = nil) {
        let previousMomentID = moment?.id
        let pendingLike = optimisticLiked
        configuredLayoutWidth = max(1, layoutWidth ?? bounds.width)
        moment = item.moment
        self.actions = actions
        self.bodyExpanded = bodyExpanded
        self.islandTheme = actions.islandTheme
        self.feedSurfaceOverride = feedSurface
        self.socialSurfaceOverride = socialSurface
        self.dividerOverride = divider
        self.onToggleBodyExpanded = onToggleBodyExpanded
        let sameMoment = previousMomentID == item.moment.id
        if !sameMoment {
            confirmedLiked = item.moment.likedByMe == true
            optimisticLiked = nil
            likeInFlight = false
            queuedLikeDesired = nil
            likeGeneration &+= 1
        } else {
            if !likeInFlight, queuedLikeDesired == nil {
                confirmedLiked = item.moment.likedByMe == true
            }
            if let pendingLike {
                if item.moment.likedByMe == pendingLike,
                   !likeInFlight,
                   queuedLikeDesired == nil {
                    optimisticLiked = nil
                } else {
                    optimisticLiked = pendingLike
                }
            }
        }
        backgroundColor = UIColor(C.momentsBg)
        contentView.backgroundColor = UIColor(C.momentsBg)
        applyVisualTheme()
        topInset.constant = item.isFirst ? 18 : 0
        dividerHost.isHidden = item.isLast
        dividerHeightConstraint.constant = item.isLast
            ? 0
            : 1 / max(1, traitCollection.displayScale)

        let hasStress = stressText != nil
        stressView.isHidden = !hasStress
        stressHeightConstraint.constant = hasStress ? 28 : 0
        stressLabel.text = stressText

        configurePromotion(item.moment.promotion)
        configureHeader(item.moment, actions: actions)
        configureBody(item.moment, actions: actions)
        configureMedia(item.moment, actions: actions)
        configureActions(item.moment, actions: actions)
        configureSocial(item.moment, actions: actions)
        updateDetailRhythm()
        configureFooter(text: footerText,
                        waiting: footerWaiting,
                        isLast: item.isLast)
    }

    private func applyVisualTheme() {
        let dark = themedDark
        let surface = islandTheme
            ? UIColor(NearbyIslandPalette.feedSurface(dark))
            : (feedSurfaceOverride ?? UIColor(C.momentsBg))
        backgroundColor = surface
        contentView.backgroundColor = surface
        cardHost.backgroundColor = surface
        card.backgroundColor = surface
        stressView.backgroundColor = surface
        dividerHost.backgroundColor = surface
        footerView.backgroundColor = surface

        let socialSurface = islandTheme
            ? UIColor(NearbyIslandPalette.socialSurface(dark))
            : (socialSurfaceOverride ?? NativeMomentSocialMetrics.surface)
        socialView.backgroundColor = socialSurface
        likeAvatarViews.forEach { $0.setRingColor(socialSurface) }

        let line = islandTheme
            ? UIColor(NearbyIslandPalette.divider(dark))
            : (dividerOverride ?? UIColor(C.hairline))
        rowDivider.backgroundColor = line.withAlphaComponent(
            NativeMomentTimelineMetrics.dividerAlpha
        )
        socialRule.backgroundColor = line

        stressLabel.textColor = themedSecondaryInk
        footerSpinner.color = themedSecondaryInk
        footerLabel.textColor = themedSecondaryInk
        likeSummaryLabel.textColor = themedSecondaryInk
            .withAlphaComponent(0.88)
        socialCommentsLabel.textColor = themedPrimaryInk
    }

    func updateFeedSurfaceStyle(
        feedSurface: UIColor?,
        socialSurface: UIColor?,
        divider: UIColor?
    ) {
        guard feedSurfaceOverride != feedSurface
                || socialSurfaceOverride != socialSurface
                || dividerOverride != divider else {
            return
        }
        feedSurfaceOverride = feedSurface
        socialSurfaceOverride = socialSurface
        dividerOverride = divider
        applyVisualTheme()
    }

    func setBodyExpanded(_ expanded: Bool) {
        guard bodyIsLong else { return }
        bodyExpanded = expanded
        applyBodyExpansion()
    }

    func setPlaybackActive(_ active: Bool) {
        if active {
            installMediaIfNeeded()
        }
        mediaControls.forEach { $0.setPlaybackActive(active) }
    }

    func clearScrollPresentationAnimations() {
        UIView.performWithoutAnimation {
            transform = .identity
            contentView.transform = .identity
            layer.removeAllAnimations()
            contentView.layer.removeAllAnimations()
            mediaCanvas.transform = .identity
            mediaCanvas.layer.removeAllAnimations()
            for control in mediaControls {
                control.transform = .identity
                control.imageView.transform = .identity
                control.layer.removeAllAnimations()
                control.imageView.layer.removeAllAnimations()
            }
        }
    }

    private func configureHierarchy() {
        rootStack.axis = .vertical
        rootStack.alignment = .fill
        rootStack.spacing = 0
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(rootStack)
        topInset = rootStack.topAnchor.constraint(equalTo: contentView.topAnchor)
        NSLayoutConstraint.activate([
            rootStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            rootStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            topInset,
            rootStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])

        configureStressView()
        configureCard()
        configureDivider()
        configureFooter()
        [
            rootStack,
            cardStack,
            detailStack,
            nameLine,
            metaRow,
            actionHost,
            bodyView,
            mediaHost,
            mediaCanvas,
            socialView,
            socialStack
        ].forEach(Self.lockVerticalLayout)

        rootStack.addArrangedSubview(stressView)
        rootStack.addArrangedSubview(cardHost)
        rootStack.addArrangedSubview(dividerHost)
        rootStack.addArrangedSubview(footerView)
    }

    private static func lockVerticalLayout(_ view: UIView) {
        view.setContentCompressionResistancePriority(.required, for: .vertical)
        view.setContentHuggingPriority(.required, for: .vertical)
    }

    private func configureStressView() {
        stressView.backgroundColor = UIColor(C.momentsBg)
        stressLabel.translatesAutoresizingMaskIntoConstraints = false
        stressLabel.font = pfUIFont(12, .medium)
        stressLabel.textColor = UIColor(C.subLabel)
        stressView.addSubview(stressLabel)
        stressHeightConstraint = stressView.heightAnchor.constraint(
            equalToConstant: 28
        )
        NSLayoutConstraint.activate([
            stressHeightConstraint,
            stressLabel.leadingAnchor.constraint(equalTo: stressView.leadingAnchor,
                                                  constant: L.momentPadH),
            stressLabel.centerYAnchor.constraint(equalTo: stressView.centerYAnchor)
        ])
    }

    private func configureCard() {
        cardHost.backgroundColor = UIColor(C.momentsBg)
        card.translatesAutoresizingMaskIntoConstraints = false
        card.backgroundColor = UIColor(C.momentsBg)
        card.layer.cornerRadius = 0
        card.layer.cornerCurve = .continuous
        card.layer.borderWidth = 0
        card.layer.borderColor = UIColor.clear.cgColor
        cardHost.addSubview(card)
        NSLayoutConstraint.activate([
            card.leadingAnchor.constraint(equalTo: cardHost.leadingAnchor),
            card.trailingAnchor.constraint(equalTo: cardHost.trailingAnchor),
            card.topAnchor.constraint(equalTo: cardHost.topAnchor),
            card.bottomAnchor.constraint(equalTo: cardHost.bottomAnchor)
        ])

        cardStack.axis = .vertical
        cardStack.alignment = .fill
        cardStack.spacing = 0
        cardStack.isLayoutMarginsRelativeArrangement = true
        cardStack.layoutMargins = UIEdgeInsets(
            top: 18,
            left: NativeMomentTimelineMetrics.horizontalInset,
            bottom: 18,
            right: NativeMomentTimelineMetrics.trailingInset
        )
        cardStack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(cardStack)
        NSLayoutConstraint.activate([
            cardStack.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            cardStack.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            cardStack.topAnchor.constraint(equalTo: card.topAnchor),
            cardStack.bottomAnchor.constraint(equalTo: card.bottomAnchor)
        ])

        configurePromotionView()
        configureHeaderView()
        configureBodyView()
        configureMediaCanvas()
        configureActionHost()
        configureSocialView()
        cardStack.addArrangedSubview(promotionView)
        cardStack.addArrangedSubview(headerView)
        cardStack.setCustomSpacing(10, after: promotionView)
    }

    private func configureDivider() {
        dividerHost.backgroundColor = UIColor(C.momentsBg)
        rowDivider.translatesAutoresizingMaskIntoConstraints = false
        rowDivider.backgroundColor = UIColor(C.hairline)
            .withAlphaComponent(NativeMomentTimelineMetrics.dividerAlpha)
        dividerHost.addSubview(rowDivider)
        dividerHeightConstraint = dividerHost.heightAnchor.constraint(
            equalToConstant: 1 / max(1, traitCollection.displayScale)
        )
        NSLayoutConstraint.activate([
            dividerHeightConstraint,
            rowDivider.leadingAnchor.constraint(
                equalTo: dividerHost.leadingAnchor,
                constant: NativeMomentTimelineMetrics.contentInset
            ),
            rowDivider.trailingAnchor.constraint(
                equalTo: dividerHost.trailingAnchor,
                constant: -NativeMomentTimelineMetrics.trailingInset
            ),
            rowDivider.topAnchor.constraint(equalTo: dividerHost.topAnchor),
            rowDivider.bottomAnchor.constraint(equalTo: dividerHost.bottomAnchor)
        ])
    }

    private func configurePromotionView() {
        promotionView.backgroundColor = UIColor(Color.dyn(0xF5F4F7, 0x1F1F21))
        promotionView.layer.cornerRadius = 10
        promotionView.layer.cornerCurve = .continuous
        promotionView.layer.borderWidth = 0
        promotionView.layer.borderColor = UIColor(hex: 0xA66B28)
            .withAlphaComponent(0.18).cgColor
        promotionView.clipsToBounds = true
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        promotionIcon.image = UIImage(
            systemName: "megaphone.fill",
            withConfiguration: UIImage.SymbolConfiguration(
                pointSize: 11,
                weight: .semibold
            )
        )
        promotionIcon.contentMode = .scaleAspectFit
        promotionIcon.setContentHuggingPriority(.required, for: .horizontal)
        promotionLabel.font = pfUIFont(10.5, .semibold)
        promotionLabel.textColor = UIColor(hex: 0xA66B28)
        promotionLabel.backgroundColor = .clear
        promotionLabel.textAlignment = .left
        promotionLabel.setContentHuggingPriority(.required, for: .horizontal)
        sponsorLabel.font = pfUIFont(12.5, .medium)
        sponsorLabel.textColor = themedPrimaryInk.withAlphaComponent(0.92)
        sponsorLabel.lineBreakMode = .byTruncatingTail
        sponsorLabel.setContentCompressionResistancePriority(
            .defaultLow,
            for: .horizontal
        )
        adLabel.font = pfUIFont(9.5, .semibold)
        adLabel.textColor = themedSecondaryInk
        adLabel.backgroundColor = UIColor(
            Color.dyn(0xE8E8ED, 0x303034)
        )
        adLabel.textAlignment = .center
        adLabel.layer.cornerRadius = 8
        adLabel.clipsToBounds = true
        adLabel.text = Tr("广告")
        stack.addArrangedSubview(promotionIcon)
        stack.addArrangedSubview(promotionLabel)
        stack.addArrangedSubview(sponsorLabel)
        stack.addArrangedSubview(UIView())
        stack.addArrangedSubview(adLabel)
        promotionView.addSubview(stack)
        promotionHeightConstraint = promotionView.heightAnchor.constraint(
            equalToConstant: 34
        )
        NSLayoutConstraint.activate([
            promotionHeightConstraint,
            promotionIcon.widthAnchor.constraint(equalToConstant: 12),
            promotionIcon.heightAnchor.constraint(equalToConstant: 12),
            promotionLabel.heightAnchor.constraint(equalToConstant: 18),
            adLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 36),
            adLabel.heightAnchor.constraint(equalToConstant: 20),
            stack.leadingAnchor.constraint(equalTo: promotionView.leadingAnchor, constant: 11),
            stack.trailingAnchor.constraint(equalTo: promotionView.trailingAnchor, constant: -9),
            stack.centerYAnchor.constraint(equalTo: promotionView.centerYAnchor)
        ])
    }

    private func configureHeaderView() {
        avatar.contentMode = .scaleAspectFill
        avatar.translatesAutoresizingMaskIntoConstraints = false
        avatar.isUserInteractionEnabled = true
        avatar.addGestureRecognizer(UITapGestureRecognizer(target: self,
                                                           action: #selector(openAvatarImage)))

        nameLabel.font = NicknameTypography.uiFont(.moment)
        nameLabel.textColor = MomentSemanticColor.authorNameUI
        nameLabel.lineBreakMode = .byTruncatingTail
        nameLabel.isUserInteractionEnabled = true
        nameLabel.addGestureRecognizer(
            UITapGestureRecognizer(target: self, action: #selector(openAuthor))
        )
        pinnedIcon.tintColor = UIColor(C.subLabel)
        pinnedIcon.contentMode = .scaleAspectFit
        pinnedIcon.isUserInteractionEnabled = true
        pinnedIcon.addGestureRecognizer(
            UITapGestureRecognizer(target: self, action: #selector(openAuthor))
        )
        pinnedIcon.translatesAutoresizingMaskIntoConstraints = false
        pinnedWidthConstraint = pinnedIcon.widthAnchor.constraint(equalToConstant: 10)
        pinnedHeightConstraint = pinnedIcon.heightAnchor.constraint(equalToConstant: 10)
        NSLayoutConstraint.activate([pinnedWidthConstraint, pinnedHeightConstraint])

        nameRow.arrangedSubviews.forEach {
            nameRow.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        nameRow.addArrangedSubview(nameLabel)
        nameRow.addArrangedSubview(pinnedIcon)
        nameRow.addArrangedSubview(UIView())
        var moreConfig = UIButton.Configuration.plain()
        moreConfig.image = UIImage(systemName: "ellipsis")
        moreConfig.baseForegroundColor = UIColor(C.subLabel)
        moreConfig.contentInsets = NSDirectionalEdgeInsets(
            top: 3, leading: 6, bottom: 3, trailing: 0
        )
        moreButton.configuration = moreConfig
        moreButton.translatesAutoresizingMaskIntoConstraints = false
        moreButton.widthAnchor.constraint(equalToConstant: 30).isActive = true
        moreHeightConstraint = moreButton.heightAnchor.constraint(equalToConstant: 24)
        moreHeightConstraint.isActive = true
        moreButton.addTarget(self, action: #selector(openMore), for: .touchUpInside)
        moreButton.accessibilityLabel = Tr("更多")
        nameRow.addArrangedSubview(moreButton)
        nameRow.axis = .horizontal
        nameRow.alignment = .center
        nameRow.spacing = 5
        nameRow.translatesAutoresizingMaskIntoConstraints = false
        timeLabel.font = momentUIFont(12.5, .regular, relativeTo: .caption1)
        timeLabel.textColor = UIColor(C.subLabel).withAlphaComponent(0.88)
        timeLabel.lineBreakMode = .byTruncatingTail
        timeLabel.setContentCompressionResistancePriority(.defaultLow,
                                                          for: .horizontal)

        sameCityBadge.translatesAutoresizingMaskIntoConstraints = false
        sameCityBadge.isHidden = true
        sameCityBadge.isAccessibilityElement = true
        sameCityBadge.accessibilityLabel = Tr("同城")
        sameCityBadge.layer.cornerRadius = 9
        sameCityBadge.layer.cornerCurve = .continuous
        sameCityBadge.layer.borderWidth = 0.5

        sameCityLabel.translatesAutoresizingMaskIntoConstraints = false
        sameCityLabel.text = Tr("同城")
        sameCityLabel.font = UIFontMetrics(forTextStyle: .caption2).scaledFont(
            for: .systemFont(ofSize: 10.5, weight: .semibold),
            maximumPointSize: 11.5
        )
        sameCityLabel.adjustsFontForContentSizeCategory = true
        sameCityLabel.setContentCompressionResistancePriority(.required,
                                                              for: .horizontal)
        sameCityBadge.addSubview(sameCityLabel)
        NSLayoutConstraint.activate([
            sameCityBadge.heightAnchor.constraint(equalToConstant: 18),
            sameCityLabel.leadingAnchor.constraint(
                equalTo: sameCityBadge.leadingAnchor,
                constant: 6
            ),
            sameCityLabel.trailingAnchor.constraint(
                equalTo: sameCityBadge.trailingAnchor,
                constant: -6
            ),
            sameCityLabel.centerYAnchor.constraint(
                equalTo: sameCityBadge.centerYAnchor
            )
        ])

        metaRow.axis = .horizontal
        metaRow.alignment = .center
        metaRow.spacing = 8
        metaRow.translatesAutoresizingMaskIntoConstraints = false
        metaRow.addArrangedSubview(timeLabel)
        metaRow.addArrangedSubview(sameCityBadge)
        metaRow.addArrangedSubview(UIView())
        metaRow.addArrangedSubview(actionHost)
        NSLayoutConstraint.activate([
            metaRow.heightAnchor.constraint(equalToConstant: 24),
            actionHost.widthAnchor.constraint(equalToConstant: 72)
        ])

        nameLine.addSubview(nameRow)
        NSLayoutConstraint.activate([
            nameLine.heightAnchor.constraint(equalToConstant: 24),
            nameRow.leadingAnchor.constraint(equalTo: nameLine.leadingAnchor),
            nameRow.trailingAnchor.constraint(equalTo: nameLine.trailingAnchor),
            nameRow.topAnchor.constraint(equalTo: nameLine.topAnchor),
            nameRow.bottomAnchor.constraint(equalTo: nameLine.bottomAnchor)
        ])

        detailStack.axis = .vertical
        detailStack.alignment = .fill
        detailStack.spacing = 0
        detailStack.addArrangedSubview(nameLine)
        detailStack.addArrangedSubview(bodyView)
        detailStack.addArrangedSubview(expandHost)
        detailStack.addArrangedSubview(mediaHost)
        detailStack.addArrangedSubview(metaRow)
        detailStack.addArrangedSubview(socialView)
        detailStack.setCustomSpacing(3, after: nameLine)
        detailStack.setCustomSpacing(7, after: bodyView)
        detailStack.setCustomSpacing(7, after: mediaHost)

        let row = UIStackView(arrangedSubviews: [avatar, detailStack])
        row.axis = .horizontal
        row.alignment = .top
        row.spacing = NativeMomentTimelineMetrics.avatarGap
        row.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: headerView.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: headerView.trailingAnchor),
            row.topAnchor.constraint(equalTo: headerView.topAnchor),
            row.bottomAnchor.constraint(equalTo: headerView.bottomAnchor)
        ])
    }

    @objc private func openMore() {
        guard let moment else { return }
        actions?.more(moment)
    }

    private func updateDetailRhythm() {
        let nameToBody: CGFloat = bodyView.isHidden ? 8 : 8
        let bodyToNext: CGFloat = mediaHost.isHidden ? 12 : 16
        detailStack.setCustomSpacing(nameToBody, after: nameLine)
        detailStack.setCustomSpacing(bodyIsLong ? 2 : bodyToNext, after: bodyView)
        detailStack.setCustomSpacing(bodyToNext, after: expandHost)
        detailStack.setCustomSpacing(16, after: mediaHost)
        detailStack.setCustomSpacing(socialView.isHidden ? 0 : 10,
                                     after: metaRow)
    }

    private func configureBodyView() {
        bodyView.backgroundColor = .clear
        bodyView.isEditable = false
        bodyView.isScrollEnabled = false
        bodyView.isSelectable = true
        bodyView.textContainerInset = .zero
        bodyView.textContainer.lineFragmentPadding = 0
        bodyView.textContainer.widthTracksTextView = true
        bodyView.adjustsFontForContentSizeCategory = true
        bodyView.delegate = self
        bodyView.addGestureRecognizer(UITapGestureRecognizer(target: self,
                                                              action: #selector(openComments)))

        expandHost.translatesAutoresizingMaskIntoConstraints = false
        expandButton.translatesAutoresizingMaskIntoConstraints = false
        expandButton.contentHorizontalAlignment = .trailing
        expandButton.titleLabel?.font = momentUIFont(13, .semibold,
                                                     relativeTo: .subheadline)
        expandButton.setTitleColor(UIColor(C.link), for: .normal)
        expandButton.addTarget(self, action: #selector(toggleBodyExpanded),
                               for: .touchUpInside)
        expandHost.addSubview(expandButton)
        expandHeightConstraint = expandHost.heightAnchor.constraint(
            equalToConstant: 22
        )
        NSLayoutConstraint.activate([
            expandHeightConstraint,
            expandButton.leadingAnchor.constraint(equalTo: expandHost.leadingAnchor),
            expandButton.trailingAnchor.constraint(equalTo: expandHost.trailingAnchor),
            expandButton.topAnchor.constraint(equalTo: expandHost.topAnchor),
            expandButton.bottomAnchor.constraint(equalTo: expandHost.bottomAnchor)
        ])
        expandHost.isHidden = true
    }

    private func configureMediaCanvas() {
        mediaHost.translatesAutoresizingMaskIntoConstraints = false
        mediaHost.clipsToBounds = false
        mediaHost.addSubview(mediaCanvas)
        mediaCanvas.translatesAutoresizingMaskIntoConstraints = false
        mediaCanvas.clipsToBounds = true
        mediaWidthConstraint = mediaCanvas.widthAnchor.constraint(equalToConstant: 1)
        mediaHeightConstraint = mediaCanvas.heightAnchor.constraint(equalToConstant: 1)
        NSLayoutConstraint.activate([
            mediaCanvas.leadingAnchor.constraint(equalTo: mediaHost.leadingAnchor),
            mediaCanvas.topAnchor.constraint(equalTo: mediaHost.topAnchor),
            mediaCanvas.bottomAnchor.constraint(equalTo: mediaHost.bottomAnchor),
            mediaCanvas.trailingAnchor.constraint(
                lessThanOrEqualTo: mediaHost.trailingAnchor
            ),
            mediaWidthConstraint,
            mediaHeightConstraint
        ])
    }

    private func configureActionHost() {
        actionHost.backgroundColor = .clear
        actionPill.backgroundColor = .clear
        actionPill.layer.cornerRadius = 0
        actionPill.layer.cornerCurve = .continuous
        actionPill.layer.borderWidth = 0
        actionPill.translatesAutoresizingMaskIntoConstraints = false
        actionHost.addSubview(actionPill)

        actionStack.axis = .horizontal
        actionStack.alignment = .center
        actionStack.spacing = 8
        actionStack.translatesAutoresizingMaskIntoConstraints = false
        actionPill.addSubview(actionStack)

        configureIconButton(likeButton, action: #selector(toggleLike))
        configureIconButton(commentButton, action: #selector(openComments))
        likeButton.widthAnchor.constraint(equalToConstant: 30).isActive = true
        commentButton.widthAnchor.constraint(equalToConstant: 30).isActive = true
        actionStack.addArrangedSubview(likeButton)
        actionStack.addArrangedSubview(commentButton)

        NSLayoutConstraint.activate([
            actionHost.heightAnchor.constraint(equalToConstant: 24),
            actionPill.topAnchor.constraint(equalTo: actionHost.topAnchor),
            actionPill.bottomAnchor.constraint(equalTo: actionHost.bottomAnchor),
            actionPill.leadingAnchor.constraint(greaterThanOrEqualTo: actionHost.leadingAnchor),
            actionPill.trailingAnchor.constraint(equalTo: actionHost.trailingAnchor),
            actionStack.leadingAnchor.constraint(equalTo: actionPill.leadingAnchor),
            actionStack.trailingAnchor.constraint(equalTo: actionPill.trailingAnchor),
            actionStack.topAnchor.constraint(equalTo: actionPill.topAnchor),
            actionStack.bottomAnchor.constraint(equalTo: actionPill.bottomAnchor)
        ])
    }

    private func configureSocialView() {
        socialView.backgroundColor = NativeMomentSocialMetrics.surface
        socialView.layer.cornerRadius = 8
        socialView.layer.cornerCurve = .continuous
        socialView.layer.borderWidth = 0
        socialStack.axis = .vertical
        socialStack.alignment = .fill
        socialStack.spacing = NativeMomentSocialMetrics.spacing
        socialStack.isLayoutMarginsRelativeArrangement = true
        socialStack.layoutMargins = UIEdgeInsets(
            top: NativeMomentSocialMetrics.verticalInset,
            left: 11,
            bottom: NativeMomentSocialMetrics.verticalInset,
            right: 11
        )
        socialStack.translatesAutoresizingMaskIntoConstraints = false
        socialView.addSubview(socialStack)
        NSLayoutConstraint.activate([
            socialStack.leadingAnchor.constraint(equalTo: socialView.leadingAnchor),
            socialStack.trailingAnchor.constraint(equalTo: socialView.trailingAnchor),
            socialStack.topAnchor.constraint(equalTo: socialView.topAnchor),
            socialStack.bottomAnchor.constraint(equalTo: socialView.bottomAnchor)
        ])
        socialHeightConstraint = socialView.heightAnchor.constraint(
            equalToConstant: 0
        )
        socialHeightConstraint.priority = .required
        socialHeightConstraint.isActive = true

        likeAvatarStack.axis = .horizontal
        likeAvatarStack.alignment = .center
        likeAvatarStack.spacing = -6
        likeAvatarStack.translatesAutoresizingMaskIntoConstraints = false
        likeAvatarViews.forEach {
            $0.isHidden = true
            likeAvatarStack.addArrangedSubview($0)
        }
        likeSummaryLabel.font = momentUIFont(14, .regular, relativeTo: .subheadline)
        likeSummaryLabel.textColor = UIColor(C.label).withAlphaComponent(0.82)
        likeSummaryLabel.numberOfLines = 0
        likeSummaryLabel.lineBreakMode = .byWordWrapping
        let row = UIStackView(arrangedSubviews: [
            likeAvatarStack,
            likeSummaryLabel,
            UIView()
        ])
        row.axis = .horizontal
        row.alignment = .top
        row.spacing = 6
        row.translatesAutoresizingMaskIntoConstraints = false
        likesButton.addSubview(row)
        likesButton.addTarget(self, action: #selector(openLikes), for: .touchUpInside)
        likesHeightConstraint = likesButton.heightAnchor.constraint(
            equalToConstant: NativeMomentSocialMetrics.likesHeight
        )
        NSLayoutConstraint.activate([
            likesHeightConstraint,
            row.leadingAnchor.constraint(equalTo: likesButton.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: likesButton.trailingAnchor),
            row.topAnchor.constraint(equalTo: likesButton.topAnchor),
            row.bottomAnchor.constraint(equalTo: likesButton.bottomAnchor)
        ])

        socialRule.backgroundColor = UIColor(C.hairline)
        socialRule.translatesAutoresizingMaskIntoConstraints = false
        socialRuleHeightConstraint = socialRule.heightAnchor.constraint(
            equalToConstant: NativeMomentSocialMetrics.ruleHeight
        )
        socialRuleHeightConstraint.isActive = true

        socialCommentsLabel.numberOfLines = 0
        socialCommentsLabel.lineBreakMode = .byWordWrapping
        socialCommentsLabel.textColor = UIColor(C.label)
        socialCommentsLabel.isUserInteractionEnabled = true
        socialCommentsLabel.addGestureRecognizer(UITapGestureRecognizer(
            target: self,
            action: #selector(openComments)
        ))
        socialCommentsHeightConstraint = socialCommentsLabel.heightAnchor
            .constraint(equalToConstant: 0)
        socialCommentsHeightConstraint.isActive = true
        Self.lockVerticalLayout(socialCommentsLabel)

        socialStack.addArrangedSubview(likesButton)
        socialStack.addArrangedSubview(socialRule)
        socialStack.addArrangedSubview(socialCommentsLabel)
    }

    private func configureFooter() {
        footerView.backgroundColor = UIColor(C.momentsBg)
        footerSpinner.translatesAutoresizingMaskIntoConstraints = false
        footerSpinner.color = UIColor(C.subLabel)
        footerLabel.translatesAutoresizingMaskIntoConstraints = false
        footerLabel.font = pfUIFont(13)
        footerLabel.textColor = UIColor(C.subLabel)
        footerLabel.numberOfLines = 0
        footerLabel.textAlignment = .center
        footerView.addSubview(footerSpinner)
        footerView.addSubview(footerLabel)
        NSLayoutConstraint.activate([
            footerSpinner.leadingAnchor.constraint(equalTo: footerView.leadingAnchor,
                                                   constant: 16),
            footerSpinner.centerYAnchor.constraint(equalTo: footerLabel.centerYAnchor),
            footerLabel.leadingAnchor.constraint(equalTo: footerView.leadingAnchor, constant: 16),
            footerLabel.trailingAnchor.constraint(equalTo: footerView.trailingAnchor, constant: -16),
            footerLabel.topAnchor.constraint(equalTo: footerView.topAnchor, constant: 8),
            footerLabel.bottomAnchor.constraint(equalTo: footerView.bottomAnchor, constant: -8)
        ])
    }

    private func configurePromotion(_ promotion: MomentPromotion?) {
        let dark = themedDark
        let gold = islandTheme
            ? UIColor(NearbyIslandPalette.gold(dark))
            : UIColor(hex: dark ? 0xD8A95F : 0xA66B28)
        promotionView.backgroundColor = islandTheme
            ? UIColor(NearbyIslandPalette.socialSurface(dark))
            : UIColor(Color.dyn(0xF5F4F7, 0x1F1F21))
        promotionView.layer.borderWidth = promotion == nil ? 0 : 0.55
        promotionView.layer.borderColor = (
            islandTheme
                ? gold
                : UIColor(hex: 0xA66B28)
        ).withAlphaComponent(islandTheme ? 0.24 : 0.18).cgColor
        promotionIcon.tintColor = gold
        promotionLabel.backgroundColor = .clear
        promotionLabel.textColor = gold
        sponsorLabel.textColor = themedPrimaryInk.withAlphaComponent(0.92)
        adLabel.backgroundColor = islandTheme
            ? UIColor.white.withAlphaComponent(0.12)
            : UIColor(Color.dyn(0xE8E8ED, 0x303034))
        adLabel.textColor = themedSecondaryInk
        promotionHeightConstraint.constant = promotion == nil ? 0 : 32
        promotionView.isHidden = promotion == nil
        guard let promotion else { return }
        let label = (promotion.label ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let promotionText = (label.isEmpty ? Tr("推广") : label).uppercased()
        promotionLabel.attributedText = NSAttributedString(
            string: promotionText,
            attributes: [
                .font: pfUIFont(10.5, .semibold),
                .foregroundColor: gold,
                .kern: 0.55
            ]
        )
        let disclosure = (promotion.disclosure ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        sponsorLabel.text = disclosure.isEmpty
            ? Tr("品牌内容")
            : disclosure
        adLabel.text = Tr("广告")
    }

    private func configureHeader(_ moment: Moment, actions: NativeMomentActions) {
        let isMine = !(moment.author?.id ?? "").isEmpty
            && moment.author?.id == actions.currentUser()?.id
        let canManage = isMine && actions.allowsMore
        let avatarPath = moment.author?.avatarPath ?? ""
        if avatarPath.isEmpty {
            avatar.setPlaceholder(moment.author?.name ?? Tr("星"))
        } else {
            avatar.set(path: avatarPath, size: NativeMomentTimelineMetrics.avatar)
        }
        let isPromotion = moment.promotion != nil
        let sponsor = (moment.promotion?.sponsor ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        nameLabel.text = sponsor.isEmpty
            ? (moment.author?.name ?? "")
            : sponsor
        let pinned = moment.pinned == true
        pinnedIcon.isHidden = !pinned
        pinnedWidthConstraint.constant = pinned ? 10 : 0
        pinnedHeightConstraint.constant = pinned ? 10 : 0
        moreButton.isHidden = !canManage
        moreHeightConstraint.constant = canManage ? 24 : 0
        moreButton.isUserInteractionEnabled = canManage
        var time = TimeFmt.ago(moment.createdAt)
        if let location = moment.location?.trimmingCharacters(in: .whitespacesAndNewlines),
           !location.isEmpty {
            time += "  ·  " + location
        }
        if let km = moment.nearbyKm, km.isFinite, km >= 0 {
            let distance = km < 1
                ? "\(max(1, Int((km * 1000).rounded()))) m"
                : String(format: "%.1f km", km)
            time += "  ·  " + Tr("附近") + " " + distance
        }
        timeLabel.text = time
        let sameCity = MomentCityIdentity.isSameCity(
            moment,
            currentCity: actions.currentCity()
        )
        sameCityBadge.isHidden = !sameCity
        if sameCity {
            let tint = themedLinkInk
            sameCityLabel.textColor = tint
            sameCityBadge.backgroundColor = tint.withAlphaComponent(
                islandTheme ? 0.18 : (themedDark ? 0.17 : 0.10)
            )
            sameCityBadge.layer.borderColor = tint.withAlphaComponent(
                islandTheme ? 0.34 : (themedDark ? 0.30 : 0.20)
            ).cgColor
        }
        nameLabel.textColor = isPromotion
            ? themedPrimaryInk
            : themedAuthorInk
        timeLabel.textColor = themedSecondaryInk.withAlphaComponent(0.90)
        pinnedIcon.tintColor = themedSecondaryInk
        if var more = moreButton.configuration {
            more.baseForegroundColor = themedSecondaryInk
            moreButton.configuration = more
        }
        self.actions = actions
    }

    private func configureBody(_ moment: Moment, actions: NativeMomentActions) {
        let text = moment.content?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        bodyView.isHidden = text.isEmpty
        guard !text.isEmpty else {
            bodyView.attributedText = nil
            bodyIsLong = false
            bodyExpanded = false
            applyBodyExpansion()
            return
        }
        let normalized = NativeMomentTextLayout.normalized(text)
        let linked = RichText.lines(normalized, size: 17)
        let value = NSMutableAttributedString(attributedString: NSAttributedString(linked))
        let range = NSRange(location: 0, length: value.length)
        let bodyFont = momentUIFont(17, .regular, relativeTo: .body)
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .natural
        paragraph.baseWritingDirection = .natural
        paragraph.lineBreakMode = .byWordWrapping
        paragraph.lineBreakStrategy = .standard
        paragraph.lineSpacing = 5
        paragraph.paragraphSpacing = 11
        paragraph.paragraphSpacingBefore = 0
        paragraph.firstLineHeadIndent = 0
        paragraph.headIndent = 0
        paragraph.hyphenationFactor = 0
        value.addAttributes([
            .font: bodyFont,
            .foregroundColor: themedPrimaryInk,
            .paragraphStyle: paragraph
        ], range: range)
        value.enumerateAttribute(.link, in: range) { link, linkRange, _ in
            guard link != nil else { return }
            value.addAttribute(.foregroundColor,
                               value: themedLinkInk,
                               range: linkRange)
        }
        applyMomentSpecialColors(
            to: value,
            range: range,
            font: bodyFont
        )
        bodyView.attributedText = value
        bodyView.linkTextAttributes = [
            .foregroundColor: themedLinkInk
        ]
        expandButton.setTitleColor(themedLinkInk, for: .normal)
        let availableWidth = max(
            120,
            configuredLayoutWidth
                - NativeMomentTimelineMetrics.contentInset
                - NativeMomentTimelineMetrics.trailingInset
        )
        let textBounds = value.boundingRect(
            with: CGSize(width: availableWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            context: nil
        )
        let collapsedHeight = ceil(
            (bodyFont.lineHeight + paragraph.lineSpacing) * 6
        ) + 1
        bodyIsLong = textBounds.height > collapsedHeight
        applyBodyExpansion()
        self.actions = actions
    }

    private func applyMomentSpecialColors(
        to value: NSMutableAttributedString,
        range: NSRange,
        font: UIFont
    ) {
        var linkRanges: [NSRange] = []
        value.enumerateAttribute(.link, in: range) { link, linkRange, _ in
            if link != nil { linkRanges.append(linkRange) }
        }
        func overlapsLink(_ candidate: NSRange) -> Bool {
            linkRanges.contains {
                NSIntersectionRange($0, candidate).length > 0
            }
        }
        var semanticRanges: [NSRange] = []
        func overlapsSemantic(_ candidate: NSRange) -> Bool {
            semanticRanges.contains {
                NSIntersectionRange($0, candidate).length > 0
            }
        }
        if let tags = try? NSRegularExpression(
            pattern: MomentTagPolicy.pattern,
            options: [.caseInsensitive]
        ) {
            for match in tags.matches(in: value.string, range: range) {
                guard !overlapsLink(match.range) else { continue }
                let raw = (value.string as NSString).substring(with: match.range)
                guard MomentTagPolicy.isTopic(raw) else { continue }
                value.addAttributes(
                    [
                        .foregroundColor: MomentTagStyle.uiColor(for: raw),
                        .font: font
                    ],
                    range: match.range
                )
                semanticRanges.append(match.range)
            }
        }
        if let mentions = try? NSRegularExpression(
            pattern: #"(?<![A-Za-z0-9._%+\-])@[\p{L}\p{N}_.\-]{1,32}"#,
            options: [.caseInsensitive]
        ) {
            let mentionColor = UIColor(Color.dyn(0xA64D00, 0xFFB65C))
            for match in mentions.matches(in: value.string, range: range) {
                guard !overlapsLink(match.range),
                      !overlapsSemantic(match.range) else { continue }
                value.addAttributes(
                    [
                        .foregroundColor: mentionColor,
                        .font: font
                    ],
                    range: match.range
                )
                semanticRanges.append(match.range)
            }
        }
    }

    private func applyBodyExpansion() {
        bodyView.textContainer.maximumNumberOfLines = bodyIsLong && !bodyExpanded ? 6 : 0
        bodyView.textContainer.lineBreakMode = bodyIsLong && !bodyExpanded
            ? .byTruncatingTail
            : .byWordWrapping
        expandHost.isHidden = !bodyIsLong
        expandHeightConstraint.constant = bodyIsLong ? 22 : 0
        expandButton.setTitle(Tr(bodyExpanded ? "收起" : "全文"), for: .normal)
        expandButton.accessibilityLabel = Tr(bodyExpanded ? "收起全文" : "展开全文")
        bodyView.invalidateIntrinsicContentSize()
        bodyView.setNeedsLayout()
        updateDetailRhythm()
        setNeedsLayout()
    }

    @objc private func toggleBodyExpanded() {
        guard bodyIsLong else { return }
        bodyExpanded.toggle()
        applyBodyExpansion()
        onToggleBodyExpanded?()
    }

    private func configureMedia(_ moment: Moment, actions: NativeMomentActions) {
        mediaControls.forEach { $0.setPlaybackActive(false) }
        mediaControls.removeAll(keepingCapacity: true)
        mediaCanvas.subviews.forEach { $0.removeFromSuperview() }
        installedMediaSignature = ""
        let images = moment.images ?? []
        let video = moment.video ?? ""
        let hasMedia = !images.isEmpty || !video.isEmpty
        mediaHost.isHidden = !hasMedia
        mediaCanvas.isHidden = !hasMedia
        guard hasMedia else {
            mediaWidthConstraint.constant = 0
            mediaHeightConstraint.constant = 0
            return
        }

        let cardWidth = max(
            220,
            configuredLayoutWidth - NativeMomentTimelineMetrics.contentInset
                - NativeMomentTimelineMetrics.trailingInset
        )
        if !video.isEmpty {
            let size = Self.videoCardSize(for: moment, cardWidth: cardWidth)
            mediaWidthConstraint.constant = size.width
            mediaHeightConstraint.constant = size.height
        } else if images.count == 1 {
            let path = images[0]
            let size = moment.imageSizes?[path]
            let knownSize = (size?.count ?? 0) >= 2 && (size?[1] ?? 0) > 0
                ? CGSize(width: CGFloat(size![0]), height: CGFloat(size![1]))
                : nil
            let fitted = MomentMediaLayout.singleImageSize(knownSize: knownSize,
                                                            width: cardWidth)
            mediaWidthConstraint.constant = fitted.width
            mediaHeightConstraint.constant = fitted.height
        } else {
            let columns = MomentMediaLayout.columns(for: images.count)
            let cellSize = MomentMediaLayout.gridCellSize(count: images.count,
                                                           width: cardWidth)
            let gap = MomentMediaLayout.gap
            let rowCount = Int(ceil(Double(images.count) / Double(columns)))
            mediaWidthConstraint.constant = cellSize.width * CGFloat(columns)
                + gap * CGFloat(max(0, columns - 1))
            mediaHeightConstraint.constant = cellSize.height * CGFloat(rowCount)
                + gap * CGFloat(max(0, rowCount - 1))
        }
        if window != nil {
            installMediaIfNeeded()
        }
    }

    private func installMediaIfNeeded() {
        guard window != nil, !mediaHost.isHidden,
              let moment, let actions else { return }
        let images = moment.images ?? []
        let video = moment.video ?? ""
        let signature = [
            video,
            images.joined(separator: "|"),
            String(Int(configuredLayoutWidth.rounded()))
        ].joined(separator: "#")
        guard signature != installedMediaSignature else { return }
        installedMediaSignature = signature
        mediaControls.forEach { $0.setPlaybackActive(false) }
        mediaControls.removeAll(keepingCapacity: true)
        mediaCanvas.subviews.forEach { $0.removeFromSuperview() }

        let cardWidth = max(
            220,
            configuredLayoutWidth - NativeMomentTimelineMetrics.contentInset
                - NativeMomentTimelineMetrics.trailingInset
        )
        if !video.isEmpty {
            installVideoMedia(moment, actions: actions, cardWidth: cardWidth)
        } else if images.count == 1 {
            installSingleImage(images[0], actions: actions, cardWidth: cardWidth)
        } else if !images.isEmpty {
            installImageGrid(images, actions: actions, cardWidth: cardWidth)
        }
    }

    private func installVideoMedia(_ moment: Moment,
                                   actions: NativeMomentActions,
                                   cardWidth: CGFloat) {
        let video = moment.video ?? ""
        let size = Self.videoCardSize(for: moment, cardWidth: cardWidth)
        let control = NativeMomentMediaControl()
        control.translatesAutoresizingMaskIntoConstraints = false
        control.configureVideo(cover: moment.videoCover ?? "",
                               videoPath: video,
                               seconds: moment.videoSeconds ?? 0,
                               pinned: moment.pinned == true,
                               radius: 18)
        mediaControls.append(control)
        control.addAction(UIAction { [weak self] _ in
            guard let self, let moment = self.moment else { return }
            let raw = moment.video ?? ""
            if let url = MomentVideoResolver.url(for: raw) {
                actions.openVideo(url)
            }
        }, for: .touchUpInside)
        mediaCanvas.addSubview(control)
        NSLayoutConstraint.activate([
            control.leadingAnchor.constraint(equalTo: mediaCanvas.leadingAnchor),
            control.topAnchor.constraint(equalTo: mediaCanvas.topAnchor),
            control.widthAnchor.constraint(equalToConstant: size.width),
            control.heightAnchor.constraint(equalToConstant: size.height)
        ])
    }

    private static func videoCardSize(for moment: Moment,
                                      cardWidth: CGFloat) -> CGSize {
        let maxWidth = min(240, cardWidth)
        let maxHeight: CGFloat = 240
        let rawWidth = CGFloat(moment.videoW ?? 0)
        let rawHeight = CGFloat(moment.videoH ?? 0)
        let ratio: CGFloat
        if rawWidth > 0, rawHeight > 0 {
            ratio = min(16.0 / 9.0, max(9.0 / 16.0, rawWidth / rawHeight))
        } else {
            ratio = 4.0 / 3.0
        }
        if ratio >= 1 {
            let width = maxWidth
            return CGSize(width: width, height: ceil(width / ratio))
        }
        let height = maxHeight
        return CGSize(width: ceil(height * ratio), height: height)
    }

    private func installSingleImage(_ path: String,
                                    actions: NativeMomentActions,
                                    cardWidth: CGFloat) {
        let size = moment?.imageSizes?[path]
        let knownSize = (size?.count ?? 0) >= 2 && (size?[1] ?? 0) > 0
            ? CGSize(width: CGFloat(size![0]), height: CGFloat(size![1]))
            : nil
        let fitted = MomentMediaLayout.singleImageSize(knownSize: knownSize,
                                                        width: cardWidth)
        let control = NativeMomentMediaControl()
        control.translatesAutoresizingMaskIntoConstraints = false
        control.configureImage(path: path,
                               radius: MomentMediaLayout.singleRadius)
        mediaControls.append(control)
        control.addAction(UIAction { [weak self] _ in
            guard let moment = self?.moment else { return }
            actions.openImage(moment, 0)
        }, for: .touchUpInside)
        mediaCanvas.addSubview(control)
        NSLayoutConstraint.activate([
            control.leadingAnchor.constraint(equalTo: mediaCanvas.leadingAnchor),
            control.topAnchor.constraint(equalTo: mediaCanvas.topAnchor),
            control.widthAnchor.constraint(equalToConstant: fitted.width),
            control.heightAnchor.constraint(equalToConstant: fitted.height)
        ])
    }

    private func installImageGrid(_ images: [String],
                                  actions: NativeMomentActions,
                                  cardWidth: CGFloat) {
        let columns = MomentMediaLayout.columns(for: images.count)
        let cellSize = MomentMediaLayout.gridCellSize(count: images.count,
                                                       width: cardWidth)
        let gap = MomentMediaLayout.gap
        let rowCount = Int(ceil(Double(images.count) / Double(columns)))
        let gridWidth = cellSize.width * CGFloat(columns)
            + gap * CGFloat(max(0, columns - 1))
        let gridHeight = cellSize.height * CGFloat(rowCount)
            + gap * CGFloat(max(0, rowCount - 1))
        let gridHost = UIView()
        gridHost.translatesAutoresizingMaskIntoConstraints = false
        mediaCanvas.addSubview(gridHost)
        NSLayoutConstraint.activate([
            gridHost.leadingAnchor.constraint(equalTo: mediaCanvas.leadingAnchor),
            gridHost.topAnchor.constraint(equalTo: mediaCanvas.topAnchor),
            gridHost.widthAnchor.constraint(equalToConstant: gridWidth),
            gridHost.heightAnchor.constraint(equalToConstant: gridHeight)
        ])
        for (index, path) in images.enumerated() {
            let row = index / columns
            let column = index % columns
            let control = NativeMomentMediaControl()
            control.translatesAutoresizingMaskIntoConstraints = false
            control.configureImage(path: path,
                                   radius: MomentMediaLayout.gridRadius)
            mediaControls.append(control)
            control.addAction(UIAction { [weak self] _ in
                guard let moment = self?.moment else { return }
                actions.openImage(moment, index)
            }, for: .touchUpInside)
            gridHost.addSubview(control)
            NSLayoutConstraint.activate([
                control.leadingAnchor.constraint(
                    equalTo: gridHost.leadingAnchor,
                    constant: CGFloat(column) * (cellSize.width + gap)
                ),
                control.topAnchor.constraint(
                    equalTo: gridHost.topAnchor,
                    constant: CGFloat(row) * (cellSize.height + gap)
                ),
                control.widthAnchor.constraint(equalToConstant: cellSize.width),
                control.heightAnchor.constraint(equalToConstant: cellSize.height)
            ])
        }
    }

    private func configureActions(_ moment: Moment, actions: NativeMomentActions) {
        let liked = optimisticLiked ?? (moment.likedByMe == true)
        var likeConfig = UIButton.Configuration.plain()
        likeConfig.image = UIImage(systemName: liked ? "heart.fill" : "heart")
        likeConfig.baseForegroundColor = liked
            ? (
                islandTheme
                    ? UIColor(NearbyIslandPalette.coral(themedDark))
                    : UIColor(hex: 0xFF3B4D)
            )
            : themedPrimaryInk.withAlphaComponent(0.94)
        likeConfig.contentInsets = .zero
        likeConfig.preferredSymbolConfigurationForImage =
            UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
        likeButton.configuration = likeConfig

        let comments = moment.comments ?? []
        var commentConfig = UIButton.Configuration.plain()
        commentConfig.image = NativeMomentCommentGlyph.image
        commentConfig.baseForegroundColor = themedPrimaryInk
            .withAlphaComponent(0.94)
        commentConfig.contentInsets = .zero
        commentButton.configuration = commentConfig

        self.actions = actions
    }

    private func configureSocial(_ moment: Moment, actions: NativeMomentActions) {
        let comments = moment.comments ?? []
        let commentNameFont = NicknameTypography.uiFont(.participant)
        let commentBodyFont = momentUIFont(
            14,
            .regular,
            relativeTo: .subheadline
        )
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byWordWrapping
        paragraph.lineSpacing = 2
        let commentWidth = max(
            120,
            configuredLayoutWidth
                - NativeMomentTimelineMetrics.contentInset
                - NativeMomentTimelineMetrics.trailingInset
                - 22
        )
        let commentText = NSMutableAttributedString(string: "")
        for (index, comment) in comments.enumerated() {
            if index > 0 {
                commentText.append(NSAttributedString(
                    string: "\n",
                    attributes: [
                        .font: commentBodyFont,
                        .foregroundColor: themedPrimaryInk,
                        .paragraphStyle: paragraph
                    ]
                ))
            }
            let name = comment.nickname ?? ""
            let reply = comment.replyToName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let content = comment.content ?? ""
            let commentNameColor = themedAuthorInk
            commentText.append(NSAttributedString(
                string: name,
                attributes: [
                    .font: commentNameFont,
                    .foregroundColor: commentNameColor,
                    .paragraphStyle: paragraph
                ]
            ))
            if reply.isEmpty {
                commentText.append(NSAttributedString(
                    string: "：\(content)",
                    attributes: [
                        .font: commentBodyFont,
                        .foregroundColor: themedPrimaryInk,
                        .paragraphStyle: paragraph
                    ]
                ))
            } else {
                commentText.append(NSAttributedString(
                    string: " 回复 ",
                    attributes: [
                        .font: commentBodyFont,
                        .foregroundColor: themedPrimaryInk,
                        .paragraphStyle: paragraph
                    ]
                ))
                commentText.append(NSAttributedString(
                    string: reply,
                    attributes: [
                        .font: commentNameFont,
                        .foregroundColor: commentNameColor,
                        .paragraphStyle: paragraph
                    ]
                ))
                commentText.append(NSAttributedString(
                    string: "：\(content)",
                    attributes: [
                        .font: commentBodyFont,
                        .foregroundColor: themedPrimaryInk,
                        .paragraphStyle: paragraph
                    ]
                ))
            }
        }
        socialCommentsLabel.attributedText = comments.isEmpty ? nil : commentText
        socialCommentsLabel.isHidden = comments.isEmpty
        if comments.isEmpty {
            socialCommentsHeightConstraint.constant = 0
        } else {
            let measured = commentText.boundingRect(
                with: CGSize(
                    width: commentWidth,
                    height: .greatestFiniteMagnitude
                ),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                context: nil
            ).height
            socialCommentsHeightConstraint.constant = max(
                ceil(commentBodyFont.lineHeight),
                ceil(measured) + 2
            )
        }
        refreshLikePresentation(moment, actions: actions)
    }

    private func refreshLikePresentation(_ moment: Moment,
                                         actions: NativeMomentActions) {
        let likes = displayedLikes(moment, actions: actions)
        let hasComments = !(moment.comments ?? []).isEmpty

        if likes.isEmpty {
            likesButton.isHidden = true
            likesHeightConstraint.constant = 0
            socialRule.isHidden = true
            socialRuleHeightConstraint.constant = 0
            socialView.isHidden = !hasComments
            updateDetailRhythm()
            updateSocialHeight()
            setNeedsLayout()
            return
        }

        socialView.isHidden = false
        likesButton.isHidden = false
        let summary = styledLikeSummary(
            likes,
            moment: moment
        )
        likeSummaryLabel.attributedText = summary
        let likeWidth = max(
            80,
            configuredLayoutWidth
                - NativeMomentTimelineMetrics.contentInset
                - NativeMomentTimelineMetrics.trailingInset
                - 22 - 48
        )
        let summaryHeight = summary.boundingRect(
            with: CGSize(
                width: likeWidth,
                height: .greatestFiniteMagnitude
            ),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            context: nil
        ).height
        likesHeightConstraint.constant = max(
            NativeMomentSocialMetrics.likesHeight,
            ceil(summaryHeight) + 2
        )
        configureLikeAvatars(likes, actions: actions)
        socialRule.isHidden = !hasComments
        socialRuleHeightConstraint.constant = hasComments
            ? NativeMomentSocialMetrics.ruleHeight
            : 0
        updateDetailRhythm()
        updateSocialHeight()
        setNeedsLayout()
    }

    private func updateSocialHeight() {
        guard !socialView.isHidden else {
            socialHeightConstraint.constant = 0
            return
        }
        var content: CGFloat = 0
        var visibleCount = 0
        if !likesButton.isHidden {
            content += likesHeightConstraint.constant
            visibleCount += 1
        }
        if !socialRule.isHidden {
            content += NativeMomentSocialMetrics.ruleHeight
            visibleCount += 1
        }
        if !socialCommentsLabel.isHidden {
            content += socialCommentsHeightConstraint.constant
            visibleCount += 1
        }
        let spacing = NativeMomentSocialMetrics.spacing
            * CGFloat(max(0, visibleCount - 1))
        socialHeightConstraint.constant = ceil(
            NativeMomentSocialMetrics.verticalInset * 2
                + content
                + spacing
        )
    }

    private func configureFooter(text: String?, waiting: Bool, isLast: Bool) {
        footerView.isHidden = !isLast || text == nil
        guard isLast, let text else { return }
        footerLabel.text = text
        if waiting {
            footerSpinner.startAnimating()
            footerSpinner.isHidden = false
            footerLabel.textAlignment = .center
            footerLabel.text = "       " + text
        } else {
            footerSpinner.stopAnimating()
            footerSpinner.isHidden = true
            footerLabel.textAlignment = .center
        }
    }

    private func stableOrderedLikes(_ likes: [MomentLike],
                                    actions: NativeMomentActions) -> [MomentLike] {
        var seen = Set<String>()
        var friends: [MomentLike] = []
        var others: [MomentLike] = []
        friends.reserveCapacity(likes.count)
        others.reserveCapacity(likes.count)
        for like in likes {
            let key = like.userId?.isEmpty == false
                ? like.userId! : (like.nickname ?? UUID().uuidString)
            guard seen.insert(key).inserted else { continue }
            if actions.isFriend(like.userId ?? "") {
                friends.append(like)
            } else {
                others.append(like)
            }
        }
        return friends + others
    }

    private func displayedLikes(_ moment: Moment,
                                actions: NativeMomentActions,
                                likedOverride: Bool? = nil) -> [MomentLike] {
        let serverLiked = moment.likedByMe == true
        let liked = likedOverride ?? optimisticLiked ?? serverLiked
        var likes = stableOrderedLikes(moment.likes ?? [], actions: actions)
        let myId = actions.currentUser()?.id ?? ""
        guard !myId.isEmpty else { return likes }
        if liked {
            if !likes.contains(where: { $0.userId == myId }) {
                likes.insert(
                    MomentLike(
                        userId: myId,
                        nickname: actions.currentUser()?.name ?? Tr("我"),
                        at: nil
                    ),
                    at: 0
                )
            }
        } else {
            likes.removeAll { $0.userId == myId }
        }
        return likes
    }

    private func effectiveMoment(_ moment: Moment,
                                 liked: Bool,
                                 actions: NativeMomentActions) -> Moment {
        var next = moment
        next.likes = displayedLikes(
            moment,
            actions: actions,
            likedOverride: liked
        )
        next.likedByMe = liked
        return next
    }

    /// Grow the table row before its new social content is installed. The
    /// reverse order lets UIKit lay the taller content out inside the old
    /// cell height for one frame, which reads as a vertical squeeze.
    private func presentLike(_ desired: Bool,
                             from displayed: Bool,
                             moment: Moment,
                             actions: NativeMomentActions) {
        let effective = effectiveMoment(
            moment,
            liked: desired,
            actions: actions
        )
        if desired, !displayed {
            actions.contentHeightChanged?(effective)
            optimisticLiked = desired
            configureActions(effective, actions: actions)
            refreshLikePresentation(effective, actions: actions)
        } else {
            optimisticLiked = desired
            configureActions(effective, actions: actions)
            refreshLikePresentation(effective, actions: actions)
            actions.contentHeightChanged?(effective)
        }
    }

    private func likeSummary(_ likes: [MomentLike], moment: Moment) -> String {
        let names = likes.compactMap(\.nickname).filter { !$0.isEmpty }
        let count = likes.count
        if Lang.isJapanese {
            if names.isEmpty {
                return "\(count) 人が「いいね」しました"
            }
            let joined = names.joined(separator: "、")
            return names.count < count
                ? "\(joined) ほか \(count - names.count) 人"
                : joined
        }
        if Lang.isEnglish {
            if names.isEmpty {
                return count == 1 ? "1 person likes this" : "\(count) people like this"
            }
            let joined = names.joined(separator: ", ")
            return names.count < count ? "\(joined) and \(count - names.count) others" : joined
        }
        if names.isEmpty {
            return "\(count) 人觉得不错"
        }
        let joined = names.joined(separator: "、")
        return names.count < count ? "\(joined)等 \(count) 人" : joined
    }

    private func styledLikeSummary(_ likes: [MomentLike],
                                   moment: Moment) -> NSAttributedString {
        let text = likeSummary(likes, moment: moment)
        let attributed = NSMutableAttributedString(
            string: text,
            attributes: [
                .font: momentUIFont(
                    14,
                    .regular,
                    relativeTo: .subheadline
                ),
                .foregroundColor: islandTheme
                    ? themedSecondaryInk.withAlphaComponent(0.88)
                    : UIColor(C.label).withAlphaComponent(0.82)
            ]
        )
        let ns = text as NSString
        var seen = Set<String>()
        for like in likes {
            let name = like.nickname?.trimmingCharacters(
                in: .whitespacesAndNewlines
            ) ?? ""
            guard !name.isEmpty, seen.insert(name).inserted else { continue }
            let range = ns.range(of: name)
            guard range.location != NSNotFound else { continue }
            attributed.addAttributes(
                [
                    .font: momentUIFont(
                        14,
                        .semibold,
                        relativeTo: .subheadline
                    ),
                    .foregroundColor: themedLikeNameInk
                ],
                range: range
            )
        }
        return attributed
    }

    private func configureLikeAvatars(_ likes: [MomentLike],
                                      actions: NativeMomentActions) {
        let visible = Array(likes.prefix(likeAvatarViews.count))
        for (index, avatar) in likeAvatarViews.enumerated() {
            guard index < visible.count else {
                avatar.isHidden = true
                avatar.image = nil
                likeAvatarPaths.removeValue(forKey: index)
                continue
            }
            avatar.isHidden = false
            let like = visible[index]
            let userId = like.userId ?? ""
            let path = actions.avatarPathFor(userId)
            guard likeAvatarPaths[index] != path else { continue }
            likeAvatarPaths[index] = path
            if path.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                avatar.setPlaceholder(like.nickname ?? Tr("星"))
            } else {
                avatar.set(path: path, size: 18)
            }
        }
        likeAvatarStack.isHidden = visible.isEmpty
    }

    private func configureIconButton(_ button: UIButton, action: Selector) {
        button.tintColor = UIColor(C.subLabel)
        button.addTarget(self, action: action, for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.heightAnchor.constraint(equalToConstant: 24).isActive = true
    }

    private func momentUIFont(_ size: CGFloat, _ weight: Font.Weight,
                              relativeTo style: UIFont.TextStyle) -> UIFont {
        let preferred = max(11, size * fontScale * CareMode.scale)
        let scaled = UIFontMetrics(forTextStyle: style)
            .scaledValue(for: preferred).rounded()
        if !AppFontPrefs.family.isEmpty,
           let name = pfName(weight),
           let font = UIFont(name: name, size: scaled) {
            return font
        }
        let uiWeight: UIFont.Weight = weight == .semibold ? .semibold
            : (weight == .medium ? .medium : (weight == .bold ? .bold : .regular))
        return .systemFont(ofSize: scaled, weight: uiWeight)
    }

    @objc private func openComments() {
        guard let moment else { return }
        actions?.openComments(moment)
    }

    @objc private func openAuthor() {
        guard let user = moment?.author else { return }
        actions?.openAvatar(user)
    }

    @objc private func openAvatarImage() {
        guard let moment, let actions else { return }
        let authorId = moment.author?.id ?? moment.authorId ?? ""
        let direct = (moment.author?.avatarPath ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let resolved = direct.isEmpty
            ? actions.avatarPathFor(authorId)
            : direct
        if !resolved.isEmpty,
           let open = actions.openAvatarImage {
            open(resolved)
        } else if let user = moment.author {
            actions.openAvatar(user)
        }
    }

    @objc private func toggleLike() {
        guard let moment, let actions else { return }
        let base = optimisticLiked ?? confirmedLiked
        let desired = !base
        optimisticLiked = desired
        if desired {
            likeHaptic.prepare()
            likeHaptic.impactOccurred()
        }
        presentLike(
            desired,
            from: base,
            moment: moment,
            actions: actions
        )
        if desired {
            if actions.nearbyLikeEffects {
                let seed = moment.id.utf8.reduce(0) {
                    ($0 &* 31 &+ Int($1)) & 0x7fffffff
                }
                likeButton.playLikeEffect(
                    nearbyEffect: seed % 2 == 0 ? .rose : .lightning
                )
            } else {
                likeButton.playLikeEffect()
            }
        } else {
            likeButton.cancelLikeEffect()
        }
        if likeInFlight {
            queuedLikeDesired = desired
            return
        }
        sendLike(moment, desired: desired, actions: actions)
    }

    private func sendLike(_ moment: Moment,
                          desired: Bool,
                          actions: NativeMomentActions) {
        likeInFlight = true
        likeGeneration &+= 1
        let generation = likeGeneration
        actions.like(moment, desired) { [weak self] error in
            guard let self, self.likeGeneration == generation else {
                return
            }
            self.likeInFlight = false
            if error != nil {
                self.queuedLikeDesired = nil
                self.presentLike(
                    self.confirmedLiked,
                    from: desired,
                    moment: self.moment ?? moment,
                    actions: actions
                )
                return
            }
            self.confirmedLiked = desired
            guard let queued = self.queuedLikeDesired else {
                return
            }
            self.queuedLikeDesired = nil
            self.optimisticLiked = queued
            if queued != self.confirmedLiked {
                self.sendLike(
                    self.moment ?? moment,
                    desired: queued,
                    actions: actions
                )
            }
        }
    }

    @objc private func openLikes() {
        guard let moment, let actions else { return }
        actions.openLikes(displayedLikes(moment, actions: actions))
    }
}

extension NativeMomentRowCell: UITextViewDelegate {
    func textView(_ textView: UITextView, shouldInteractWith URL: URL,
                  in characterRange: NSRange,
                  interaction: UITextItemInteraction) -> Bool {
        UIApplication.shared.open(URL)
        return false
    }
}

private final class PaddedLabel: UILabel {
    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.insetBy(dx: 4, dy: 2))
    }
}
