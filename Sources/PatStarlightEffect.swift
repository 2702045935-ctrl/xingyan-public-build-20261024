import QuartzCore
import SwiftUI
import UIKit

struct PatStarlightPlayback: Identifiable, Equatable {
    let id = UUID()
    let from: CGPoint?
    let to: CGPoint?
    let incoming: Bool
}

/// A restrained, system-level starlight link for pat interactions. The
/// curved thread connects the sender avatar to the exact avatar that was
/// patted, then converges into one sparkle bloom. It never dims the
/// conversation and automatically removes every layer.
struct PatStarlightOverlay: View {
    let playback: PatStarlightPlayback
    let onFinished: (UUID) -> Void

    var body: some View {
        PatStarlightRepresentable(
            playback: playback,
            onFinished: onFinished
        )
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct PatStarlightRepresentable: UIViewRepresentable {
    let playback: PatStarlightPlayback
    let onFinished: (UUID) -> Void

    final class Coordinator {}

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> PatStarlightView {
        let view = PatStarlightView()
        view.onFinished = onFinished
        return view
    }

    func updateUIView(_ view: PatStarlightView, context: Context) {
        view.onFinished = onFinished
        view.play(playback)
    }

    static func dismantleUIView(
        _ uiView: PatStarlightView,
        coordinator: Coordinator
    ) {
        uiView.stop()
    }
}

private final class PatStarlightView: UIView {
    var onFinished: ((UUID) -> Void)?

    private var activeID: UUID?
    private var cleanupWork: DispatchWorkItem?
    private var effectLayers: [CALayer] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false
        backgroundColor = .clear
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 1, bounds.height > 1 else { return }
        renderIfNeeded()
    }

    func play(_ playback: PatStarlightPlayback) {
        guard playback.id != activeID else { return }
        stop()
        activeID = playback.id
        self.playback = playback
        setNeedsLayout()
        layoutIfNeeded()
    }

    private var playback: PatStarlightPlayback?

    func stop() {
        cleanupWork?.cancel()
        cleanupWork = nil
        effectLayers.forEach { $0.removeFromSuperlayer() }
        effectLayers.removeAll()
    }

    private func renderIfNeeded() {
        guard let playback, playback.id == activeID, bounds.width > 1 else {
            return
        }
        self.playback = nil
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        let endpoints = resolvedEndpoints(playback)
        let origin = endpoints.from
        let target = endpoints.to
        if reduceMotion {
            addSoftPulse(at: target, color: Self.ice)
            addStar(at: target, size: 28, color: Self.ice)
        } else {
            addAmbientGlow(at: target)
            addTrail(from: origin, to: target)
            addOrbitStars(from: origin, to: target)
            addStar(at: origin, size: 34, color: Self.gold)
            addTargetBloom(at: target)
            addSparkleEmitter(at: target)
        }
        scheduleCleanup(for: playback.id)
    }

    private func resolvedEndpoints(
        _ playback: PatStarlightPlayback
    ) -> (from: CGPoint, to: CGPoint) {
        let middle = CGPoint(x: bounds.midX, y: bounds.height * 0.62)
        let left = CGPoint(
            x: min(92, bounds.width * 0.22),
            y: min(max(154, middle.y - 16), bounds.height - 130)
        )
        let right = CGPoint(
            x: max(bounds.width - 92, bounds.width * 0.78),
            y: min(max(138, middle.y - 42), bounds.height - 112)
        )
        let fallbackFrom = playback.incoming ? left : right
        let fallbackTo = playback.incoming ? right : left
        return (
            convertRaw(playback.from) ?? fallbackFrom,
            convertRaw(playback.to) ?? fallbackTo
        )
    }

    private func convertRaw(_ raw: CGPoint?) -> CGPoint? {
        guard let raw else { return nil }
        let converted = convert(raw, from: nil)
        guard converted.x.isFinite, converted.y.isFinite else { return nil }
        return CGPoint(
            x: min(max(24, converted.x), max(24, bounds.width - 24)),
            y: min(max(24, converted.y), max(24, bounds.height - 24))
        )
    }

    private func addAmbientGlow(at point: CGPoint) {
        let glow = CAGradientLayer()
        glow.type = .radial
        glow.frame = bounds
        glow.startPoint = CGPoint(
            x: point.x / max(1, bounds.width),
            y: point.y / max(1, bounds.height)
        )
        glow.endPoint = CGPoint(x: glow.startPoint.x + 0.22,
                                y: glow.startPoint.y + 0.22)
        glow.colors = [
            Self.gold.withAlphaComponent(0.24).cgColor,
            Self.ice.withAlphaComponent(0.09).cgColor,
            UIColor.clear.cgColor
        ]
        glow.locations = [0, 0.42, 1]
        glow.opacity = 0
        layer.addSublayer(glow)
        effectLayers.append(glow)

        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 0.72, 0]
        fade.keyTimes = [0, 0.24, 0.58, 1]
        fade.duration = 1.05
        fade.timingFunctions = [
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeIn)
        ]
        fade.fillMode = .forwards
        fade.isRemovedOnCompletion = false
        glow.add(fade, forKey: "pat.starlight.glow")
    }

    private func addTrail(from origin: CGPoint, to target: CGPoint) {
        let path = UIBezierPath()
        path.move(to: origin)
        path.addCurve(
            to: target,
            controlPoint1: CGPoint(
                x: origin.x - min(62, bounds.width * 0.12),
                y: origin.y - 48
            ),
            controlPoint2: CGPoint(
                x: target.x + min(48, bounds.width * 0.09),
                y: target.y + 68
            )
        )

        let halo = CAShapeLayer()
        halo.path = path.cgPath
        halo.fillColor = UIColor.clear.cgColor
        halo.strokeColor = Self.ice.withAlphaComponent(0.36).cgColor
        halo.lineWidth = 7
        halo.lineCap = .round
        halo.shadowColor = Self.ice.cgColor
        halo.shadowRadius = 11
        halo.shadowOpacity = 0.62
        halo.shadowOffset = .zero
        halo.strokeEnd = 0
        layer.addSublayer(halo)
        effectLayers.append(halo)

        let core = CAShapeLayer()
        core.path = path.cgPath
        core.fillColor = UIColor.clear.cgColor
        core.strokeColor = Self.warmWhite.cgColor
        core.lineWidth = 1.65
        core.lineCap = .round
        core.strokeEnd = 0
        core.opacity = 0.96
        layer.addSublayer(core)
        effectLayers.append(core)

        let draw = CAKeyframeAnimation(keyPath: "strokeEnd")
        draw.values = [0, 0.62, 1]
        draw.keyTimes = [0, 0.52, 1]
        draw.duration = 0.42
        draw.timingFunctions = [
            CAMediaTimingFunction(controlPoints: 0.22, 0.78, 0.34, 1),
            CAMediaTimingFunction(name: .easeOut)
        ]
        draw.fillMode = .forwards
        draw.isRemovedOnCompletion = false
        halo.add(draw, forKey: "pat.starlight.draw")
        core.add(draw, forKey: "pat.starlight.draw")

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 1
        fade.toValue = 0
        fade.beginTime = CACurrentMediaTime() + 0.54
        fade.duration = 0.50
        fade.fillMode = .forwards
        halo.add(fade, forKey: "pat.starlight.fade")
        core.add(fade, forKey: "pat.starlight.fade")
    }

    private func addOrbitStars(from origin: CGPoint, to target: CGPoint) {
        let path = UIBezierPath()
        path.move(to: origin)
        path.addCurve(
            to: target,
            controlPoint1: CGPoint(x: origin.x - 58, y: origin.y - 52),
            controlPoint2: CGPoint(x: target.x + 44, y: target.y + 66)
        )
        let now = CACurrentMediaTime()
        for index in 0..<7 {
            let star = CAShapeLayer()
            star.path = Self.starPath(
                center: .zero,
                outer: index.isMultiple(of: 3) ? 7.5 : 5.4,
                inner: index.isMultiple(of: 3) ? 2.8 : 2.1,
                points: index.isMultiple(of: 2) ? 4 : 6
            ).cgPath
            star.fillColor = (index.isMultiple(of: 3)
                              ? Self.gold
                              : Self.warmWhite).cgColor
            star.shadowColor = Self.gold.cgColor
            star.shadowRadius = 8
            star.shadowOpacity = 0.62
            star.shadowOffset = .zero
            star.opacity = 0
            layer.addSublayer(star)
            effectLayers.append(star)

            let move = CAKeyframeAnimation(keyPath: "position")
            move.path = path.cgPath
            move.calculationMode = .paced
            move.duration = 0.62
            move.beginTime = now + 0.02 + Double(index) * 0.035
            move.timingFunction = CAMediaTimingFunction(
                controlPoints: 0.22, 0.70, 0.28, 1
            )
            move.fillMode = .forwards
            move.isRemovedOnCompletion = false
            star.add(move, forKey: "pat.starlight.path")

            let scale = CAKeyframeAnimation(keyPath: "transform.scale")
            scale.values = [0.18, 1.0, 0.72, 0.12]
            scale.keyTimes = [0, 0.22, 0.72, 1]
            scale.duration = 0.64
            scale.beginTime = move.beginTime
            scale.fillMode = .forwards
            scale.isRemovedOnCompletion = false
            star.add(scale, forKey: "pat.starlight.scale")

            let opacity = CAKeyframeAnimation(keyPath: "opacity")
            opacity.values = [0, 1, 0.92, 0]
            opacity.keyTimes = [0, 0.16, 0.70, 1]
            opacity.duration = 0.64
            opacity.beginTime = move.beginTime
            opacity.fillMode = .forwards
            opacity.isRemovedOnCompletion = false
            star.add(opacity, forKey: "pat.starlight.opacity")
        }
    }

    private func addStar(at point: CGPoint, size: CGFloat, color: UIColor) {
        let star = CAShapeLayer()
        star.path = Self.starPath(
            center: .zero,
            outer: size,
            inner: size * 0.24,
            points: 4
        ).cgPath
        star.fillColor = color.cgColor
        star.shadowColor = color.cgColor
        star.shadowRadius = 12
        star.shadowOpacity = 0.78
        star.shadowOffset = .zero
        star.position = point
        star.opacity = 0
        layer.addSublayer(star)
        effectLayers.append(star)

        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.12, 1.25, 0.86, 1.0, 0.22]
        scale.keyTimes = [0, 0.26, 0.54, 0.74, 1]
        scale.duration = 0.72
        scale.timingFunction = CAMediaTimingFunction(
            controlPoints: 0.22, 0.78, 0.30, 1
        )
        star.add(scale, forKey: "pat.starlight.starScale")

        let rotate = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        rotate.values = [-0.75, -0.12, 0.20]
        rotate.keyTimes = [0, 0.58, 1]
        rotate.duration = 0.72
        star.add(rotate, forKey: "pat.starlight.starRotate")

        let opacity = CAKeyframeAnimation(keyPath: "opacity")
        opacity.values = [0, 1, 0.95, 0]
        opacity.keyTimes = [0, 0.16, 0.72, 1]
        opacity.duration = 0.72
        star.add(opacity, forKey: "pat.starlight.starOpacity")
    }

    private func addTargetBloom(at point: CGPoint) {
        let now = CACurrentMediaTime()
        let ring = CAShapeLayer()
        ring.path = UIBezierPath(
            ovalIn: CGRect(x: -24, y: -24, width: 48, height: 48)
        ).cgPath
        ring.fillColor = UIColor.clear.cgColor
        ring.strokeColor = Self.gold.withAlphaComponent(0.72).cgColor
        ring.lineWidth = 1.2
        ring.position = point
        ring.opacity = 0
        layer.addSublayer(ring)
        effectLayers.append(ring)

        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 0.32
        scale.toValue = 1.55
        scale.beginTime = now + 0.27
        scale.duration = 0.58
        scale.timingFunction = CAMediaTimingFunction(name: .easeOut)
        ring.add(scale, forKey: "pat.starlight.ringScale")

        let opacity = CAKeyframeAnimation(keyPath: "opacity")
        opacity.values = [0, 0.86, 0]
        opacity.keyTimes = [0, 0.18, 1]
        opacity.beginTime = now + 0.27
        opacity.duration = 0.58
        ring.add(opacity, forKey: "pat.starlight.ringOpacity")

        addStar(
            at: point,
            size: 20,
            color: Self.warmWhite,
            delay: now + 0.25
        )
    }

    private func addStar(
        at point: CGPoint,
        size: CGFloat,
        color: UIColor,
        delay: CFTimeInterval
    ) {
        let star = CAShapeLayer()
        star.path = Self.starPath(
            center: .zero,
            outer: size,
            inner: size * 0.22,
            points: 4
        ).cgPath
        star.fillColor = color.cgColor
        star.shadowColor = Self.gold.cgColor
        star.shadowRadius = 10
        star.shadowOpacity = 0.66
        star.shadowOffset = .zero
        star.position = point
        star.opacity = 0
        layer.addSublayer(star)
        effectLayers.append(star)

        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.1, 1.1, 0.74, 0]
        scale.keyTimes = [0, 0.24, 0.62, 1]
        scale.beginTime = delay
        scale.duration = 0.60
        scale.fillMode = .forwards
        scale.isRemovedOnCompletion = false
        star.add(scale, forKey: "pat.starlight.bloomScale")

        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.95, 0.72, 0]
        fade.keyTimes = [0, 0.18, 0.58, 1]
        fade.beginTime = delay
        fade.duration = 0.60
        fade.fillMode = .forwards
        fade.isRemovedOnCompletion = false
        star.add(fade, forKey: "pat.starlight.bloomOpacity")
    }

    private func addSparkleEmitter(at point: CGPoint) {
        let emitter = CAEmitterLayer()
        emitter.frame = bounds
        emitter.emitterShape = .point
        emitter.emitterMode = .outline
        emitter.emitterPosition = point
        emitter.emitterSize = CGSize(width: 8, height: 8)
        emitter.birthRate = 1
        emitter.beginTime = CACurrentMediaTime() + 0.22
        emitter.seed = 0x5A17

        let star = CAEmitterCell()
        star.contents = Self.sparkleCGImage
        star.birthRate = 8.5
        star.lifetime = 0.82
        star.lifetimeRange = 0.24
        star.velocity = 34
        star.velocityRange = 42
        star.emissionRange = .pi * 2
        star.spin = 0.35
        star.spinRange = 1.3
        star.scale = 0.11
        star.scaleRange = 0.09
        star.scaleSpeed = -0.06
        star.alphaSpeed = -1.2
        star.color = UIColor(
            red: 1.0, green: 0.88, blue: 0.58, alpha: 0.90
        ).cgColor

        let dust = CAEmitterCell()
        dust.contents = Self.dustCGImage
        dust.birthRate = 6.5
        dust.lifetime = 0.72
        dust.lifetimeRange = 0.20
        dust.velocity = 18
        dust.velocityRange = 26
        dust.emissionRange = .pi * 2
        dust.scale = 0.08
        dust.scaleRange = 0.05
        dust.alphaSpeed = -1.35
        dust.color = Self.ice.withAlphaComponent(0.72).cgColor

        emitter.emitterCells = [star, dust]
        layer.addSublayer(emitter)
        effectLayers.append(emitter)

        let stop = DispatchWorkItem { [weak emitter] in
            emitter?.birthRate = 0
        }
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.30,
            execute: stop
        )
    }

    private func addSoftPulse(at point: CGPoint, color: UIColor) {
        let ring = CAShapeLayer()
        ring.path = UIBezierPath(
            ovalIn: CGRect(x: -18, y: -18, width: 36, height: 36)
        ).cgPath
        ring.position = point
        ring.fillColor = UIColor.clear.cgColor
        ring.strokeColor = color.withAlphaComponent(0.72).cgColor
        ring.lineWidth = 1.4
        ring.opacity = 0
        layer.addSublayer(ring)
        effectLayers.append(ring)

        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 0.65
        scale.toValue = 1.35
        scale.duration = 0.42
        scale.timingFunction = CAMediaTimingFunction(name: .easeOut)
        ring.add(scale, forKey: "pat.reduced.scale")

        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.7, 0]
        fade.keyTimes = [0, 0.25, 1]
        fade.duration = 0.42
        ring.add(fade, forKey: "pat.reduced.opacity")
    }

    private func scheduleCleanup(for id: UUID) {
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.activeID == id else { return }
            self.stop()
            self.activeID = nil
            self.onFinished?(id)
        }
        cleanupWork = work
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 1.25,
            execute: work
        )
    }

    private static let gold = UIColor(
        red: 1.0, green: 0.79, blue: 0.39, alpha: 1
    )
    private static let ice = UIColor(
        red: 0.68, green: 0.87, blue: 1.0, alpha: 1
    )
    private static let warmWhite = UIColor(
        red: 1.0, green: 0.97, blue: 0.88, alpha: 1
    )

    private static let sparkleCGImage: CGImage = {
        let side = 32
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { _ in
            let path = starPath(
                center: CGPoint(x: 16, y: 16),
                outer: 13,
                inner: 3.1,
                points: 4
            )
            UIColor.white.setFill()
            path.fill()
            let glow = UIBezierPath(
                ovalIn: CGRect(x: 10, y: 10, width: 12, height: 12)
            )
            UIColor.white.withAlphaComponent(0.42).setFill()
            glow.fill()
        }
        return image.cgImage!
    }()

    private static let dustCGImage: CGImage = {
        let side = 20
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { _ in
            let colors = [
                UIColor.white.cgColor,
                UIColor.white.withAlphaComponent(0.40).cgColor,
                UIColor.clear.cgColor
            ] as CFArray
            guard let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: [0, 0.38, 1]
            ), let context = UIGraphicsGetCurrentContext() else { return }
            context.drawRadialGradient(
                gradient,
                startCenter: CGPoint(x: 10, y: 10),
                startRadius: 0,
                endCenter: CGPoint(x: 10, y: 10),
                endRadius: 9,
                options: []
            )
        }
        return image.cgImage!
    }()

    private static func starPath(
        center: CGPoint,
        outer: CGFloat,
        inner: CGFloat,
        points: Int
    ) -> UIBezierPath {
        let path = UIBezierPath()
        let count = max(4, points)
        for index in 0..<(count * 2) {
            let radius = index.isMultiple(of: 2) ? outer : inner
            let angle = CGFloat(index) * .pi / CGFloat(count) - .pi / 2
            let point = CGPoint(
                x: center.x + cos(angle) * radius,
                y: center.y + sin(angle) * radius
            )
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.close()
        return path
    }
}
