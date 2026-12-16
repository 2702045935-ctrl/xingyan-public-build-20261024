import SwiftUI
import UIKit
import QuartzCore

enum StickerFullscreenEffect: String, Equatable {
    case bomb
    case firework
    case confetti
    case hearts

    var duration: TimeInterval {
        switch self {
        case .bomb: return 1.28
        case .firework: return 2.0
        case .confetti: return 2.0
        case .hearts: return 1.75
        }
    }

    static func detect(
        in raw: String,
        stickerPath: Bool = false
    ) -> StickerFullscreenEffect? {
        guard !raw.isEmpty else { return nil }
        if stickerPath {
            let decoded = raw.removingPercentEncoding ?? raw
            let lower = decoded.lowercased()
            if lower.contains("bomb")
                || lower.contains("boom")
                || decoded.contains("炸弹") {
                return .bomb
            }
            if lower.contains("firework")
                || decoded.contains("烟花") {
                return .firework
            }
            if lower.contains("confetti")
                || lower.contains("celebrat")
                || decoded.contains("庆祝") {
                return .confetti
            }
            if lower.contains("heart")
                || lower.contains("love")
                || decoded.contains("爱心") {
                return .hearts
            }
            return nil
        }

        // 全屏动效只由单条表情触发；普通句子里夹一个表情不打断聊天。
        let compact = raw
            .replacingOccurrences(of: "\u{FE0F}", with: "")
            .components(separatedBy: .whitespacesAndNewlines)
            .joined()
        if compact == "💣" || compact == "[炸弹]" {
            return .bomb
        }
        if compact == "🎆"
            || compact == "🎇"
            || compact == "[烟花]" {
            return .firework
        }
        if compact == "🎉"
            || compact == "🎊"
            || compact == "[庆祝]" {
            return .confetti
        }
        if compact == "❤"
            || compact == "💖"
            || compact == "💗"
            || compact == "💓"
            || compact == "💕"
            || compact == "💞"
            || compact == "[爱心]" {
            return .hearts
        }
        return nil
    }
}

struct StickerEffectPlayback: Identifiable, Equatable {
    let id = UUID()
    let effect: StickerFullscreenEffect
}

struct StickerEffectOverlay: View {
    let playback: StickerEffectPlayback
    let onFinished: (UUID) -> Void

    var body: some View {
        StickerEffectStageRepresentable(
            playback: playback,
            onFinished: onFinished
        )
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct StickerEffectStageRepresentable: UIViewRepresentable {
    let playback: StickerEffectPlayback
    let onFinished: (UUID) -> Void

    final class Coordinator {
        var token: UUID?
        var onFinished: ((UUID) -> Void)?
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> StickerEffectStageView {
        StickerEffectStageView()
    }

    func updateUIView(_ view: StickerEffectStageView,
                      context: Context) {
        context.coordinator.onFinished = onFinished
        guard context.coordinator.token != playback.id else { return }
        context.coordinator.token = playback.id
        view.play(
            effect: playback.effect,
            token: playback.id
        ) { finished in
            context.coordinator.onFinished?(finished)
        }
    }

    static func dismantleUIView(
        _ view: StickerEffectStageView,
        coordinator: Coordinator
    ) {
        view.stop()
        coordinator.token = nil
    }
}

private enum StickerParticleArt {
    static let glow: CGImage = makeGlow()
    static let spark: CGImage = makeSpark()
    static let heart: CGImage = makeHeart()
    static let confetti: CGImage = makeConfetti()

    private static func makeGlow() -> CGImage {
        let side: CGFloat = 40
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { context in
            let colors = [
                UIColor.white.withAlphaComponent(0.95).cgColor,
                UIColor.white.withAlphaComponent(0.55).cgColor,
                UIColor.white.withAlphaComponent(0).cgColor
            ] as CFArray
            if let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: [0, 0.34, 1]
            ) {
                let center = CGPoint(x: side / 2, y: side / 2)
                context.cgContext.drawRadialGradient(
                    gradient,
                    startCenter: center,
                    startRadius: 0,
                    endCenter: center,
                    endRadius: side / 2,
                    options: []
                )
            }
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makeSpark() -> CGImage {
        let side: CGFloat = 24
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { context in
            let colors = [
                UIColor.white.cgColor,
                UIColor.white.withAlphaComponent(0.92).cgColor,
                UIColor.white.withAlphaComponent(0.28).cgColor,
                UIColor.white.withAlphaComponent(0).cgColor
            ] as CFArray
            if let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: [0, 0.24, 0.58, 1]
            ) {
                let center = CGPoint(x: side / 2, y: side / 2)
                context.cgContext.drawRadialGradient(
                    gradient,
                    startCenter: center,
                    startRadius: 0,
                    endCenter: center,
                    endRadius: side / 2,
                    options: []
                )
            }
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makeHeart() -> CGImage {
        let side: CGFloat = 64
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { _ in
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 32, y: 56))
            path.addCurve(
                to: CGPoint(x: 6, y: 25),
                controlPoint1: CGPoint(x: 13, y: 45),
                controlPoint2: CGPoint(x: 4, y: 34)
            )
            path.addCurve(
                to: CGPoint(x: 32, y: 18),
                controlPoint1: CGPoint(x: 8, y: 7),
                controlPoint2: CGPoint(x: 25, y: 8)
            )
            path.addCurve(
                to: CGPoint(x: 58, y: 25),
                controlPoint1: CGPoint(x: 39, y: 8),
                controlPoint2: CGPoint(x: 56, y: 7)
            )
            path.addCurve(
                to: CGPoint(x: 32, y: 56),
                controlPoint1: CGPoint(x: 60, y: 34),
                controlPoint2: CGPoint(x: 51, y: 45)
            )
            path.close()
            UIColor.white.setFill()
            path.fill()
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makeConfetti() -> CGImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: 20, height: 14),
            format: format
        ).image { context in
            UIColor.white.setFill()
            UIBezierPath(
                roundedRect: CGRect(x: 2, y: 2, width: 16, height: 10),
                cornerRadius: 3
            ).fill()
        }
        return image.cgImage ?? UIImage().cgImage!
    }
}

private final class StickerEffectStageView: UIView {
    private struct EmitterLayout {
        let layer: CAEmitterLayer
        let x: CGFloat
        let y: CGFloat
        let width: CGFloat
        let height: CGFloat
    }

    private var currentToken: UUID?
    private var currentEffect: StickerFullscreenEffect?
    private var effectLayers: [CALayer] = []
    private var emitterLayouts: [EmitterLayout] = []
    private var scheduled: [DispatchWorkItem] = []
    private var onFinished: ((UUID) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
        layer.masksToBounds = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        for layout in emitterLayouts {
            layout.layer.frame = bounds
            layout.layer.emitterPosition = CGPoint(
                x: bounds.width * layout.x,
                y: bounds.height * layout.y
            )
            layout.layer.emitterSize = CGSize(
                width: bounds.width * layout.width,
                height: max(1, bounds.height * layout.height)
            )
        }
    }

    func play(effect: StickerFullscreenEffect,
              token: UUID,
              onFinished: @escaping (UUID) -> Void) {
        clearVisuals()
        currentToken = token
        currentEffect = effect
        self.onFinished = onFinished
        switch effect {
        case .bomb:
            playBomb(token: token)
        case .firework:
            playFirework(token: token)
        case .confetti:
            playConfetti(token: token)
        case .hearts:
            playHearts(token: token)
        }
        schedule(after: effect.duration, token: token) { [weak self] in
            guard let self, self.currentToken == token else { return }
            let callback = self.onFinished
            self.currentToken = nil
            self.clearVisuals()
            callback?(token)
        }
    }

    func stop() {
        currentToken = nil
        clearVisuals()
    }

    private func clearVisuals() {
        scheduled.forEach { $0.cancel() }
        scheduled.removeAll()
        layer.removeAnimation(forKey: "sticker.shake.x")
        layer.removeAnimation(forKey: "sticker.shake.y")
        effectLayers.forEach { $0.removeFromSuperlayer() }
        effectLayers.removeAll()
        emitterLayouts.removeAll()
        currentEffect = nil
    }

    private func schedule(after delay: TimeInterval,
                          token: UUID,
                          _ work: @escaping () -> Void) {
        let item = DispatchWorkItem { [weak self] in
            guard let self, self.currentToken == token else { return }
            work()
        }
        scheduled.append(item)
        DispatchQueue.main.asyncAfter(
            deadline: .now() + delay,
            execute: item
        )
    }

    private func addLayer(_ layer: CALayer) {
        effectLayers.append(layer)
        self.layer.addSublayer(layer)
    }

    private func addEmitter(_ emitter: CAEmitterLayer,
                            x: CGFloat,
                            y: CGFloat,
                            width: CGFloat,
                            height: CGFloat) {
        addLayer(emitter)
        emitterLayouts.append(
            EmitterLayout(
                layer: emitter,
                x: x,
                y: y,
                width: width,
                height: height
            )
        )
    }

    private func makeEmitter() -> CAEmitterLayer {
        let emitter = CAEmitterLayer()
        emitter.frame = bounds
        emitter.renderMode = .additive
        emitter.beginTime = CACurrentMediaTime()
        emitter.birthRate = 1
        emitter.emitterShape = .line
        emitter.emitterMode = .outline
        emitter.zPosition = 10
        return emitter
    }

    private func particleCell(
        content: CGImage,
        color: UIColor,
        birthRate: Float,
        lifetime: Float,
        velocity: CGFloat,
        velocityRange: CGFloat,
        emissionLongitude: CGFloat,
        emissionRange: CGFloat,
        scale: CGFloat,
        scaleRange: CGFloat,
        scaleSpeed: CGFloat,
        alphaSpeed: Float,
        spin: CGFloat,
        spinRange: CGFloat,
        yAcceleration: CGFloat
    ) -> CAEmitterCell {
        let cell = CAEmitterCell()
        cell.contents = content
        cell.color = color.cgColor
        cell.birthRate = birthRate
        cell.lifetime = lifetime
        cell.velocity = velocity
        cell.velocityRange = velocityRange
        cell.emissionLongitude = emissionLongitude
        cell.emissionRange = emissionRange
        cell.scale = scale
        cell.scaleRange = scaleRange
        cell.scaleSpeed = scaleSpeed
        cell.alphaSpeed = alphaSpeed
        cell.spin = spin
        cell.spinRange = spinRange
        cell.yAcceleration = yAcceleration
        return cell
    }

    private func addVeil(strength: CGFloat, duration: TimeInterval) {
        let veil = CALayer()
        veil.frame = bounds
        veil.backgroundColor = UIColor.black.cgColor
        veil.opacity = 0
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, strength, strength * 0.5, 0]
        fade.keyTimes = [0, 0.10, 0.58, 1]
        fade.duration = duration
        fade.fillMode = .both
        fade.isRemovedOnCompletion = false
        veil.add(fade, forKey: "sticker.veil")
        addLayer(veil)
    }

    private func playBomb(token: UUID) {
        addVeil(strength: 0.34, duration: 1.1)
        let center = CGPoint(x: bounds.midX, y: bounds.midY)

        let flash = CAGradientLayer()
        flash.type = .radial
        flash.frame = bounds
        flash.startPoint = CGPoint(x: 0.5, y: 0.5)
        flash.endPoint = CGPoint(x: 1, y: 1)
        flash.colors = [
            UIColor.white.cgColor,
            UIColor(hex: 0xFFF3B0).cgColor,
            UIColor(hex: 0xFF8B1F).cgColor,
            UIColor.clear.cgColor
        ]
        flash.locations = [0, 0.16, 0.50, 1]
        flash.opacity = 0
        let flashScale = CABasicAnimation(keyPath: "transform.scale")
        flashScale.fromValue = 0.06
        flashScale.toValue = 2.0
        flashScale.duration = 0.62
        flashScale.timingFunction = CAMediaTimingFunction(name: .easeOut)
        flashScale.fillMode = .both
        flashScale.isRemovedOnCompletion = false
        flash.add(flashScale, forKey: "bomb.flash.scale")
        let flashFade = CAKeyframeAnimation(keyPath: "opacity")
        flashFade.values = [0, 1, 0.9, 0]
        flashFade.keyTimes = [0, 0.08, 0.24, 1]
        flashFade.duration = 0.68
        flashFade.fillMode = .both
        flashFade.isRemovedOnCompletion = false
        flash.add(flashFade, forKey: "bomb.flash.opacity")
        addLayer(flash)

        let ring = CAShapeLayer()
        ring.bounds = CGRect(x: 0, y: 0, width: 200, height: 200)
        ring.position = center
        ring.path = UIBezierPath(
            ovalIn: CGRect(x: 10, y: 10, width: 180, height: 180)
        ).cgPath
        ring.fillColor = UIColor.clear.cgColor
        ring.strokeColor = UIColor(hex: 0xFFF1B5).withAlphaComponent(0.9).cgColor
        ring.lineWidth = 7
        ring.opacity = 0
        let ringScale = CABasicAnimation(keyPath: "transform.scale")
        ringScale.fromValue = 0.12
        ringScale.toValue = 2.7
        ringScale.duration = 0.54
        ringScale.timingFunction = CAMediaTimingFunction(name: .easeOut)
        ringScale.fillMode = .both
        ringScale.isRemovedOnCompletion = false
        ring.add(ringScale, forKey: "bomb.ring.scale")
        let ringFade = CAKeyframeAnimation(keyPath: "opacity")
        ringFade.values = [0, 0.95, 0.55, 0]
        ringFade.keyTimes = [0, 0.08, 0.42, 1]
        ringFade.duration = 0.56
        ringFade.fillMode = .both
        ringFade.isRemovedOnCompletion = false
        ring.add(ringFade, forKey: "bomb.ring.opacity")
        addLayer(ring)

        let emitter = makeEmitter()
        emitter.emitterShape = .point
        emitter.emitterMode = .outline
        emitter.emitterPosition = center
        emitter.emitterSize = CGSize(width: 8, height: 8)
        let gold = particleCell(
            content: StickerParticleArt.spark,
            color: UIColor(hex: 0xFFD84D),
            birthRate: 640,
            lifetime: 0.82,
            velocity: 270,
            velocityRange: 190,
            emissionLongitude: 0,
            emissionRange: .pi * 2,
            scale: 0.52,
            scaleRange: 0.30,
            scaleSpeed: -0.62,
            alphaSpeed: -1.45,
            spin: 2.4,
            spinRange: 5,
            yAcceleration: 330
        )
        let ember = particleCell(
            content: StickerParticleArt.glow,
            color: UIColor(hex: 0xFF7A1F),
            birthRate: 480,
            lifetime: 0.72,
            velocity: 185,
            velocityRange: 150,
            emissionLongitude: 0,
            emissionRange: .pi * 2,
            scale: 0.44,
            scaleRange: 0.28,
            scaleSpeed: -0.46,
            alphaSpeed: -1.55,
            spin: 1.8,
            spinRange: 4,
            yAcceleration: 280
        )
        emitter.emitterCells = [gold, ember]
        addEmitter(
            emitter,
            x: 0.5,
            y: 0.5,
            width: 8 / max(1, bounds.width),
            height: 8 / max(1, bounds.height)
        )
        schedule(after: 0.11, token: token) {
            emitter.birthRate = 0
        }

        let shakeX = CAKeyframeAnimation(keyPath: "transform.translation.x")
        shakeX.values = [0, -8, 7, -5, 4, -2, 0]
        shakeX.duration = 0.38
        shakeX.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(shakeX, forKey: "sticker.shake.x")

        let shakeY = CAKeyframeAnimation(keyPath: "transform.translation.y")
        shakeY.values = [0, 4, -4, 3, -2, 1, 0]
        shakeY.duration = 0.38
        shakeY.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(shakeY, forKey: "sticker.shake.y")

        let heavy = UIImpactFeedbackGenerator(style: .heavy)
        heavy.prepare()
        heavy.impactOccurred(intensity: 1)
        schedule(after: 0.20, token: token) {
            SystemHaptics.medium()
        }
    }

    private func playFirework(token: UUID) {
        addVeil(strength: 0.22, duration: 1.8)
        let bursts: [(CGFloat, CGFloat, UIColor, TimeInterval)] = [
            (0.28, 0.30, UIColor(hex: 0x55E6FF), 0.02),
            (0.72, 0.25, UIColor(hex: 0xFF72C8), 0.22),
            (0.50, 0.44, UIColor(hex: 0xFFD76A), 0.44),
            (0.34, 0.58, UIColor(hex: 0x7CFFB2), 0.64)
        ]
        for (x, y, color, delay) in bursts {
            schedule(after: delay, token: token) { [weak self] in
                guard let self else { return }
                let emitter = self.makeEmitter()
                emitter.emitterShape = .point
                emitter.emitterMode = .outline
                let cellA = self.particleCell(
                    content: StickerParticleArt.spark,
                    color: color,
                    birthRate: 520,
                    lifetime: 0.96,
                    velocity: 245,
                    velocityRange: 145,
                    emissionLongitude: 0,
                    emissionRange: .pi * 2,
                    scale: 0.34,
                    scaleRange: 0.22,
                    scaleSpeed: -0.20,
                    alphaSpeed: -1.0,
                    spin: 2.4,
                    spinRange: 5,
                    yAcceleration: 95
                )
                let cellB = self.particleCell(
                    content: StickerParticleArt.glow,
                    color: color.withAlphaComponent(0.72),
                    birthRate: 360,
                    lifetime: 0.88,
                    velocity: 180,
                    velocityRange: 110,
                    emissionLongitude: 0,
                    emissionRange: .pi * 2,
                    scale: 0.40,
                    scaleRange: 0.24,
                    scaleSpeed: -0.16,
                    alphaSpeed: -1.04,
                    spin: 1.6,
                    spinRange: 3,
                    yAcceleration: 75
                )
                emitter.emitterCells = [cellA, cellB]
                self.addEmitter(
                    emitter,
                    x: x,
                    y: y,
                    width: 0,
                    height: 0
                )
                self.schedule(after: 0.11, token: token) {
                    emitter.birthRate = 0
                }
                SystemHaptics.soft()
            }
        }
        SystemHaptics.light()
    }

    private func playConfetti(token: UUID) {
        addVeil(strength: 0.08, duration: 1.85)
        let colors: [UIColor] = [
            UIColor(hex: 0xFFD84D),
            UIColor(hex: 0xFF6B8A),
            UIColor(hex: 0x63D7FF),
            UIColor(hex: 0x7CFFB2),
            UIColor(hex: 0xB68AFF),
            UIColor(hex: 0xFFA35C)
        ]
        let emitter = makeEmitter()
        emitter.emitterPosition = CGPoint(x: bounds.midX, y: -18)
        emitter.emitterSize = CGSize(width: max(1, bounds.width * 0.94), height: 1)
        emitter.emitterCells = colors.map { color in
            particleCell(
                content: StickerParticleArt.confetti,
                color: color,
                birthRate: 26,
                lifetime: 2.3,
                velocity: 170,
                velocityRange: 60,
                emissionLongitude: .pi / 2,
                emissionRange: 0.56,
                scale: 0.42,
                scaleRange: 0.22,
                scaleSpeed: 0.015,
                alphaSpeed: -0.24,
                spin: 3.5,
                spinRange: 4.5,
                yAcceleration: 175
            )
        }
        addEmitter(
            emitter,
            x: 0.5,
            y: -0.02,
            width: 0.94,
            height: 0
        )
        schedule(after: 1.20, token: token) {
            emitter.birthRate = 0
        }
        SystemHaptics.light()
    }

    private func playHearts(token: UUID) {
        addVeil(strength: 0.05, duration: 1.65)
        let colors: [UIColor] = [
            UIColor(hex: 0xFF4D7A),
            UIColor(hex: 0xFF7EB6),
            UIColor(hex: 0xFFB3D1),
            UIColor(hex: 0xB78AFF)
        ]
        let emitter = makeEmitter()
        emitter.renderMode = .additive
        emitter.emitterPosition = CGPoint(x: bounds.midX, y: bounds.height + 18)
        emitter.emitterSize = CGSize(width: max(1, bounds.width * 0.72), height: 1)
        emitter.emitterCells = colors.map { color in
            particleCell(
                content: StickerParticleArt.heart,
                color: color,
                birthRate: 15,
                lifetime: 2.0,
                velocity: 165,
                velocityRange: 55,
                emissionLongitude: -.pi / 2,
                emissionRange: 0.55,
                scale: 0.44,
                scaleRange: 0.20,
                scaleSpeed: -0.08,
                alphaSpeed: -0.32,
                spin: 0.35,
                spinRange: 0.75,
                yAcceleration: -48
            )
        }
        addEmitter(
            emitter,
            x: 0.5,
            y: 1.02,
            width: 0.72,
            height: 0
        )
        schedule(after: 1.12, token: token) {
            emitter.birthRate = 0
        }
        SystemHaptics.selection()
    }
}
