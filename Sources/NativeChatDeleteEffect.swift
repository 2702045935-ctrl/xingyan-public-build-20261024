import UIKit
import QuartzCore

/// One-shot local delete transition. The row is snapshotted in a window-level
/// layer so the original cell can leave the data source while a restrained
/// particle mist finishes dissolving in place.
final class NativeChatDeleteEffectView: UIView {
    private let snapshot: UIView
    private let particleTint: UIColor
    private let driftTowardTrailing: Bool
    private var cleanupWork: DispatchWorkItem?
    private var randomState: UInt64 = 0xD1B54A32D192ED03

    private static let mistBlue = UIColor(
        red: 0.72, green: 0.86, blue: 1.0, alpha: 1
    )

    init(
        frame: CGRect,
        snapshot: UIView,
        particleTint: UIColor,
        driftTowardTrailing: Bool
    ) {
        self.snapshot = snapshot
        self.particleTint = particleTint
        self.driftTowardTrailing = driftTowardTrailing
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
        layer.zPosition = 12_100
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

        animateSnapshot()
        addEdgeContraction()
        addParticleMist()

        let work = DispatchWorkItem { [weak self] in
            self?.removeFromSuperview()
        }
        cleanupWork = work
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.72,
            execute: work
        )
    }

    private func animateSnapshot() {
        snapshot.layer.removeAllAnimations()
        snapshot.alpha = 1
        snapshot.transform = .identity
        let horizontal: CGFloat = driftTowardTrailing ? 7 : -7
        UIView.animateKeyframes(
            withDuration: 0.42,
            delay: 0,
            options: [
                .beginFromCurrentState,
                .allowUserInteraction,
                .calculationModeCubic
            ],
            animations: {
                UIView.addKeyframe(
                    withRelativeStartTime: 0,
                    relativeDuration: 0.34
                ) {
                    self.snapshot.alpha = 0.88
                    self.snapshot.transform = CGAffineTransform(
                        scaleX: 0.992,
                        y: 0.992
                    ).translatedBy(x: horizontal * 0.18, y: 0)
                }
                UIView.addKeyframe(
                    withRelativeStartTime: 0.26,
                    relativeDuration: 0.74
                ) {
                    self.snapshot.alpha = 0
                    self.snapshot.transform = CGAffineTransform(
                        scaleX: 0.91,
                        y: 0.91
                    ).translatedBy(x: horizontal, y: -3)
                }
            },
            completion: { _ in
                self.snapshot.isHidden = true
            }
        )
    }

    private func addEdgeContraction() {
        let inset: CGFloat = 2
        let rect = bounds.insetBy(dx: inset, dy: inset)
        guard rect.width > 8, rect.height > 8 else { return }
        let shape = CAShapeLayer()
        shape.frame = bounds
        shape.path = UIBezierPath(
            roundedRect: rect,
            cornerRadius: min(20, rect.height * 0.38)
        ).cgPath
        shape.fillColor = UIColor.clear.cgColor
        shape.strokeColor = UIColor.white.withAlphaComponent(0.44).cgColor
        shape.lineWidth = 1.1
        shape.shadowColor = Self.mistBlue.cgColor
        shape.shadowOpacity = 0.42
        shape.shadowRadius = 7
        shape.shadowOffset = .zero
        shape.opacity = 0
        layer.addSublayer(shape)

        let contract = CABasicAnimation(keyPath: "transform.scale")
        contract.fromValue = 1.012
        contract.toValue = 0.945

        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.62, 0.24, 0]
        fade.keyTimes = [0, 0.18, 0.68, 1]

        let group = CAAnimationGroup()
        group.animations = [contract, fade]
        group.duration = 0.44
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        shape.add(group, forKey: "chat.delete.edge")
    }

    private func addParticleMist() {
        let usable = bounds.insetBy(dx: 10, dy: 8)
        let area = max(1, usable.width * usable.height)
        let count = min(56, max(20, Int(area / 1_050)))
        let palette = [
            particleTint.withAlphaComponent(0.72),
            Self.mistBlue.withAlphaComponent(0.58),
            UIColor.white.withAlphaComponent(0.68)
        ]

        for index in 0..<count {
            let xSeed = randomUnit()
            let ySeed = randomUnit()
            let origin = CGPoint(
                x: usable.minX + xSeed * usable.width,
                y: usable.minY + ySeed * usable.height
            )
            let direction: CGFloat = driftTowardTrailing ? 1 : -1
            let driftX = direction * (6 + xSeed * 34)
                + (xSeed - 0.5) * 22
            let lift = 10 + ySeed * 38
            let destination = CGPoint(
                x: origin.x + driftX,
                y: origin.y - lift
            )
            let control = CGPoint(
                x: origin.x + driftX * 0.46,
                y: origin.y - lift * 0.30
            )
            let side = 1.2 + randomUnit() * 2.8

            let particle = CAShapeLayer()
            particle.bounds = CGRect(
                x: 0,
                y: 0,
                width: side,
                height: side
            )
            particle.position = origin
            particle.path = UIBezierPath(
                roundedRect: particle.bounds,
                cornerRadius: side * 0.44
            ).cgPath
            let color = palette[index % palette.count]
            particle.fillColor = color.cgColor
            particle.shadowColor = color.cgColor
            particle.shadowOpacity = 0.48
            particle.shadowRadius = 2.4
            particle.shadowOffset = .zero
            particle.opacity = 0
            layer.addSublayer(particle)

            let path = UIBezierPath()
            path.move(to: origin)
            path.addQuadCurve(to: destination, controlPoint: control)
            let move = CAKeyframeAnimation(keyPath: "position")
            move.path = path.cgPath

            let scale = CAKeyframeAnimation(keyPath: "transform.scale")
            scale.values = [1.0, 0.86, 0.18]
            scale.keyTimes = [0, 0.38, 1]

            let opacity = CAKeyframeAnimation(keyPath: "opacity")
            opacity.values = [0, 0.86, 0.52, 0]
            opacity.keyTimes = [0, 0.14, 0.62, 1]

            let group = CAAnimationGroup()
            group.animations = [move, scale, opacity]
            group.duration = 0.38 + CFTimeInterval(ySeed) * 0.16
            group.beginTime = CACurrentMediaTime()
                + 0.015
                + CFTimeInterval(xSeed) * 0.09
            group.timingFunction = CAMediaTimingFunction(name: .easeOut)
            particle.add(group, forKey: "chat.delete.particle")
        }
    }

    private func randomUnit() -> CGFloat {
        randomState = randomState
            &* 6_364_136_223_846_793_005
            &+ 1_442_695_040_888_963_407
        return CGFloat(Double((randomState >> 33) & 0xFFFF)) / 65_535
    }
}
