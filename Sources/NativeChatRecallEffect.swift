import UIKit

/// One-shot recall transition. The old bubble is snapshotted before the row
/// becomes a system notice, then its text dissolves into fine particles while
/// a restrained starlight thread retracts toward the sender edge.
final class NativeChatRecallEffectView: UIView {
    private let snapshot: UIView
    private let particleTint: UIColor
    private let retractTowardTrailing: Bool
    private var cleanupWork: DispatchWorkItem?
    private var randomState: UInt64 = 0x9E3779B97F4A7C15

    private static let gold = UIColor(
        red: 1.0, green: 0.82, blue: 0.48, alpha: 1
    )
    private static let ice = UIColor(
        red: 0.68, green: 0.87, blue: 1.0, alpha: 1
    )

    init(
        frame: CGRect,
        snapshot: UIView,
        particleTint: UIColor,
        retractTowardTrailing: Bool
    ) {
        self.snapshot = snapshot
        self.particleTint = particleTint
        self.retractTowardTrailing = retractTowardTrailing
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
        layer.zPosition = 12_000
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        cleanupWork?.cancel()
    }

    func play() {
        guard bounds.width > 4, bounds.height > 4 else {
            removeFromSuperview()
            return
        }
        snapshot.frame = bounds
        snapshot.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(snapshot)

        let retractPoint = CGPoint(
            x: retractTowardTrailing
                ? bounds.maxX - 18
                : bounds.minX + 18,
            y: min(18, max(12, bounds.height * 0.20))
        )
        let trailStart = CGPoint(
            x: retractTowardTrailing
                ? bounds.minX + 24
                : bounds.maxX - 24,
            y: bounds.maxY - min(18, max(10, bounds.height * 0.22))
        )
        let control = CGPoint(
            x: bounds.midX + (retractTowardTrailing ? 18 : -18),
            y: max(4, bounds.midY - 3)
        )

        animateSnapshot()
        addTrail(
            start: trailStart,
            control: control,
            end: retractPoint,
            color: Self.ice.withAlphaComponent(0.24),
            lineWidth: 4.6,
            glowRadius: 8,
            duration: 0.56
        )
        addTrail(
            start: trailStart,
            control: control,
            end: retractPoint,
            color: Self.gold.withAlphaComponent(0.94),
            lineWidth: 1.25,
            glowRadius: 5,
            duration: 0.56
        )
        addRetractingStars(to: retractPoint)
        addTextParticles(toward: retractPoint)
        addRetractGlint(at: retractPoint)

        let work = DispatchWorkItem { [weak self] in
            self?.removeFromSuperview()
        }
        cleanupWork = work
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.82,
            execute: work
        )
    }

    private func animateSnapshot() {
        snapshot.layer.removeAllAnimations()
        snapshot.alpha = 1
        snapshot.transform = .identity
        UIView.animateKeyframes(
            withDuration: 0.62,
            delay: 0,
            options: [
                .beginFromCurrentState,
                .allowUserInteraction,
                .calculationModeCubic
            ],
            animations: {
                UIView.addKeyframe(
                    withRelativeStartTime: 0,
                    relativeDuration: 0.44
                ) {
                    self.snapshot.alpha = 0.76
                    self.snapshot.transform = CGAffineTransform(
                        scaleX: 0.992,
                        y: 0.992
                    ).translatedBy(
                        x: self.retractTowardTrailing ? 1.5 : -1.5,
                        y: -1.5
                    )
                }
                UIView.addKeyframe(
                    withRelativeStartTime: 0.34,
                    relativeDuration: 0.66
                ) {
                    self.snapshot.alpha = 0
                    self.snapshot.transform = CGAffineTransform(
                        scaleX: 0.95,
                        y: 0.95
                    ).translatedBy(
                        x: self.retractTowardTrailing ? 8 : -8,
                        y: -4
                    )
                }
            }
        )
    }

    private func addTrail(
        start: CGPoint,
        control: CGPoint,
        end: CGPoint,
        color: UIColor,
        lineWidth: CGFloat,
        glowRadius: CGFloat,
        duration: CFTimeInterval
    ) {
        let path = UIBezierPath()
        path.move(to: start)
        path.addQuadCurve(to: end, controlPoint: control)

        let shape = CAShapeLayer()
        shape.frame = bounds
        shape.path = path.cgPath
        shape.fillColor = UIColor.clear.cgColor
        shape.strokeColor = color.cgColor
        shape.lineWidth = lineWidth
        shape.lineCap = .round
        shape.lineJoin = .round
        shape.shadowColor = color.cgColor
        shape.shadowOpacity = Float(
            min(0.72, color.cgColor.alpha)
        )
        shape.shadowRadius = glowRadius
        shape.shadowOffset = .zero
        shape.opacity = 0
        layer.addSublayer(shape)

        let grow = CAKeyframeAnimation(keyPath: "strokeEnd")
        grow.values = [0, 1, 1]
        grow.keyTimes = [0, 0.36, 1]

        let retract = CAKeyframeAnimation(keyPath: "strokeStart")
        retract.values = [0, 0, 1]
        retract.keyTimes = [0, 0.38, 1]

        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.86, 0.58, 0]
        fade.keyTimes = [0, 0.20, 0.72, 1]

        let group = CAAnimationGroup()
        group.animations = [grow, retract, fade]
        group.duration = duration
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        shape.add(group, forKey: "chat.recall.starlight.trail")
    }

    private func addRetractingStars(to target: CGPoint) {
        for index in 0..<5 {
            let progress = CGFloat(index) / 4
            let origin = CGPoint(
                x: bounds.minX + bounds.width * (0.16 + progress * 0.68),
                y: bounds.maxY - 10 - CGFloat(index % 2) * 9
            )
            let middle = CGPoint(
                x: origin.x + (target.x - origin.x) * 0.42,
                y: min(origin.y, target.y) + 12 + CGFloat(index % 2) * 4
            )
            let star = CAShapeLayer()
            star.bounds = CGRect(x: 0, y: 0, width: 12, height: 12)
            star.position = origin
            star.path = Self.starPath(
                center: CGPoint(x: 6, y: 6),
                outer: 5.0,
                inner: 1.45
            ).cgPath
            let color = index % 2 == 0 ? Self.gold : Self.ice
            star.fillColor = color.cgColor
            star.shadowColor = color.cgColor
            star.shadowOpacity = 0.68
            star.shadowRadius = 4
            star.shadowOffset = .zero
            star.opacity = 0
            layer.addSublayer(star)

            let move = CAKeyframeAnimation(keyPath: "position")
            move.values = [
                NSValue(cgPoint: origin),
                NSValue(cgPoint: middle),
                NSValue(cgPoint: target)
            ]
            move.keyTimes = [0, 0.42, 1]

            let scale = CAKeyframeAnimation(keyPath: "transform.scale")
            scale.values = [0.90, 0.78, 0.12]
            scale.keyTimes = [0, 0.46, 1]

            let opacity = CAKeyframeAnimation(keyPath: "opacity")
            opacity.values = [0, 0.94, 0.54, 0]
            opacity.keyTimes = [0, 0.18, 0.72, 1]

            let group = CAAnimationGroup()
            group.animations = [move, scale, opacity]
            group.duration = 0.46 + CFTimeInterval(index % 2) * 0.05
            group.beginTime = CACurrentMediaTime()
                + 0.02
                + CFTimeInterval(index) * 0.028
            group.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            star.add(group, forKey: "chat.recall.starlight.star")
        }
    }

    private func addTextParticles(toward target: CGPoint) {
        let width = max(8, bounds.width - 24)
        let height = max(8, bounds.height - 20)
        let count = min(34, max(18, Int((bounds.width * bounds.height) / 480)))
        let colors = [
            particleTint.withAlphaComponent(0.78),
            Self.gold.withAlphaComponent(0.62),
            Self.ice.withAlphaComponent(0.58)
        ]

        for index in 0..<count {
            let xrand = randomUnit()
            let yrand = randomUnit()
            let size = 1.6 + randomUnit() * 2.6
            let origin = CGPoint(
                x: bounds.minX + 12 + xrand * width,
                y: bounds.minY + 10 + yrand * height
            )
            let destination = CGPoint(
                x: origin.x + (target.x - origin.x) * (0.20 + xrand * 0.28),
                y: origin.y - 5 - yrand * 16
            )
            let middle = CGPoint(
                x: origin.x + (destination.x - origin.x) * 0.38,
                y: origin.y + (destination.y - origin.y) * 0.32
            )

            let particle = CALayer()
            particle.bounds = CGRect(x: 0, y: 0, width: size, height: size)
            particle.position = origin
            particle.cornerRadius = size * 0.34
            particle.backgroundColor = colors[index % colors.count].cgColor
            particle.opacity = 0
            layer.addSublayer(particle)

            let move = CAKeyframeAnimation(keyPath: "position")
            move.values = [
                NSValue(cgPoint: origin),
                NSValue(cgPoint: middle),
                NSValue(cgPoint: destination)
            ]
            move.keyTimes = [0, 0.36, 1]

            let scale = CAKeyframeAnimation(keyPath: "transform.scale")
            scale.values = [1.0, 0.82, 0.08]
            scale.keyTimes = [0, 0.42, 1]

            let opacity = CAKeyframeAnimation(keyPath: "opacity")
            opacity.values = [0, 0.88, 0.54, 0]
            opacity.keyTimes = [0, 0.14, 0.66, 1]

            let group = CAAnimationGroup()
            group.animations = [move, scale, opacity]
            group.duration = 0.40 + CFTimeInterval(yrand) * 0.18
            group.beginTime = CACurrentMediaTime()
                + 0.02
                + CFTimeInterval(xrand) * 0.16
            group.timingFunction = CAMediaTimingFunction(name: .easeOut)
            particle.add(group, forKey: "chat.recall.text.particle")
        }
    }

    private func addRetractGlint(at point: CGPoint) {
        let glint = CAShapeLayer()
        glint.bounds = CGRect(x: 0, y: 0, width: 24, height: 24)
        glint.position = point
        glint.path = Self.starPath(
            center: CGPoint(x: 12, y: 12),
            outer: 8.8,
            inner: 2.1
        ).cgPath
        glint.fillColor = Self.gold.cgColor
        glint.shadowColor = Self.gold.cgColor
        glint.shadowOpacity = 0.70
        glint.shadowRadius = 6
        glint.shadowOffset = .zero
        glint.opacity = 0
        layer.addSublayer(glint)

        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.16, 1.0, 0.34]
        scale.keyTimes = [0, 0.42, 1]

        let opacity = CAKeyframeAnimation(keyPath: "opacity")
        opacity.values = [0, 0.96, 0.72, 0]
        opacity.keyTimes = [0, 0.28, 0.68, 1]

        let group = CAAnimationGroup()
        group.animations = [scale, opacity]
        group.beginTime = CACurrentMediaTime() + 0.36
        group.duration = 0.34
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        glint.add(group, forKey: "chat.recall.starlight.glint")

        let pulse = CAShapeLayer()
        pulse.bounds = CGRect(x: 0, y: 0, width: 26, height: 26)
        pulse.position = point
        pulse.path = UIBezierPath(
            ovalIn: CGRect(x: 1, y: 1, width: 24, height: 24)
        ).cgPath
        pulse.fillColor = UIColor.clear.cgColor
        pulse.strokeColor = Self.ice.withAlphaComponent(0.66).cgColor
        pulse.lineWidth = 1.0
        pulse.opacity = 0
        layer.addSublayer(pulse)

        let pulseScale = CAKeyframeAnimation(keyPath: "transform.scale")
        pulseScale.values = [0.35, 1.0, 1.36]
        pulseScale.keyTimes = [0, 0.55, 1]
        let pulseFade = CAKeyframeAnimation(keyPath: "opacity")
        pulseFade.values = [0, 0.56, 0]
        pulseFade.keyTimes = [0, 0.32, 1]
        let pulseGroup = CAAnimationGroup()
        pulseGroup.animations = [pulseScale, pulseFade]
        pulseGroup.beginTime = CACurrentMediaTime() + 0.38
        pulseGroup.duration = 0.34
        pulse.add(pulseGroup, forKey: "chat.recall.starlight.pulse")
    }

    private func randomUnit() -> CGFloat {
        randomState = randomState
            &* 6_364_136_223_846_793_005
            &+ 1_442_695_040_888_963_407
        return CGFloat(Double((randomState >> 33) & 0xFFFF)) / 65_535
    }

    private static func starPath(
        center: CGPoint,
        outer: CGFloat,
        inner: CGFloat
    ) -> UIBezierPath {
        let path = UIBezierPath()
        for index in 0..<8 {
            let radius = index % 2 == 0 ? outer : inner
            let angle = Double(index) * .pi / 4 - .pi / 2
            let point = CGPoint(
                x: center.x + CGFloat(cos(angle)) * radius,
                y: center.y + CGFloat(sin(angle)) * radius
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
