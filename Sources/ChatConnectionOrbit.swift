import SwiftUI
import UIKit

enum ChatConnectionIndicatorState: Equatable {
    case connecting
    case collecting
    case refreshing
    case updating
    case offline
    case live
    case updated

    var isWorking: Bool {
        switch self {
        case .connecting, .collecting, .refreshing, .updating:
            return true
        case .offline, .live, .updated:
            return false
        }
    }

    var orbitStrokeEnd: CGFloat {
        switch self {
        case .connecting: return 0.26
        case .collecting: return 0.40
        case .refreshing: return 0.31
        case .updating: return 0.54
        case .offline, .live, .updated: return 0
        }
    }

    var orbitStartAngle: CGFloat {
        switch self {
        case .connecting: return 0
        case .collecting: return -CGFloat.pi / 2
        case .refreshing: return CGFloat.pi / 6
        case .updating: return CGFloat.pi
        case .offline, .live, .updated: return 0
        }
    }

    var symbolName: String? {
        switch self {
        case .offline: return "wifi.slash"
        case .live, .updated: return "checkmark"
        case .connecting, .collecting, .refreshing, .updating:
            return nil
        }
    }
}

struct ChatConnectionOrbit: UIViewRepresentable {
    let state: ChatConnectionIndicatorState
    let tint: Color
    let duration: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeUIView(context: Context) -> ChatConnectionOrbitView {
        let view = ChatConnectionOrbitView()
        view.isUserInteractionEnabled = false
        view.isAccessibilityElement = false
        return view
    }

    func updateUIView(_ view: ChatConnectionOrbitView,
                      context: Context) {
        view.update(
            state: state,
            tint: UIColor(tint),
            duration: duration,
            animated: !reduceMotion
        )
    }
}

final class ChatConnectionOrbitView: UIView {
    private let glassView = UIVisualEffectView(effect: nil)
    private let foregroundView = UIView()
    private let halo = CAShapeLayer()
    private let track = CAShapeLayer()
    private let orbit = CAShapeLayer()
    private let core = CAShapeLayer()
    private let symbolView = UIImageView()
    private var appliedState: ChatConnectionIndicatorState?
    private var appliedTint: UIColor?
    private var appliedDuration: Double = 0
    private var appliedAnimated: Bool?
    private var appliedDark: Bool?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false

        glassView.isUserInteractionEnabled = false
        glassView.isAccessibilityElement = false
        glassView.clipsToBounds = true
        glassView.layer.cornerCurve = .continuous
        addSubview(glassView)

        foregroundView.isUserInteractionEnabled = false
        foregroundView.backgroundColor = .clear
        addSubview(foregroundView)

        halo.fillColor = UIColor.clear.cgColor
        halo.lineWidth = 1.1
        halo.opacity = 0
        foregroundView.layer.addSublayer(halo)

        track.fillColor = UIColor.clear.cgColor
        track.lineWidth = 1.05
        track.lineCap = .round
        foregroundView.layer.addSublayer(track)

        orbit.fillColor = UIColor.clear.cgColor
        orbit.lineWidth = 1.65
        orbit.lineCap = .round
        orbit.shadowOffset = .zero
        foregroundView.layer.addSublayer(orbit)

        core.fillColor = UIColor.clear.cgColor
        core.shadowOffset = .zero
        foregroundView.layer.addSublayer(core)

        symbolView.contentMode = .center
        symbolView.isAccessibilityElement = false
        symbolView.isHidden = true
        symbolView.layer.shadowColor = UIColor.black.cgColor
        symbolView.layer.shadowOffset = CGSize(width: 0, height: 0.7)
        symbolView.layer.shadowOpacity = 0.22
        symbolView.layer.shadowRadius = 1.2
        foregroundView.addSubview(symbolView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let side = min(bounds.width, bounds.height)
        guard side > 0 else { return }

        glassView.frame = bounds.insetBy(dx: 0.5, dy: 0.5)
        glassView.layer.cornerRadius = min(
            glassView.bounds.width,
            glassView.bounds.height
        ) / 2
        foregroundView.frame = bounds

        let ringRect = bounds.insetBy(
            dx: side * 0.225,
            dy: side * 0.225
        )
        let ringPath = UIBezierPath(ovalIn: ringRect).cgPath
        let haloPath = UIBezierPath(
            ovalIn: bounds.insetBy(dx: side * 0.11, dy: side * 0.11)
        ).cgPath
        let coreRadius = side * 0.095
        let coreRect = CGRect(
            x: bounds.midX - coreRadius,
            y: bounds.midY - coreRadius,
            width: coreRadius * 2,
            height: coreRadius * 2
        )
        let corePath = UIBezierPath(ovalIn: coreRect).cgPath

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        halo.frame = foregroundView.bounds
        halo.path = haloPath
        track.frame = foregroundView.bounds
        track.path = ringPath
        orbit.frame = foregroundView.bounds
        orbit.path = ringPath
        core.frame = foregroundView.bounds
        core.path = corePath
        symbolView.frame = foregroundView.bounds
        CATransaction.commit()
    }

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard previousTraitCollection?.userInterfaceStyle
            != traitCollection.userInterfaceStyle else { return }
        updateGlassEffect()
        appliedDark = traitCollection.userInterfaceStyle == .dark
    }

    func update(state: ChatConnectionIndicatorState,
                tint: UIColor,
                duration: Double,
                animated: Bool) {
        let nextDuration = max(0.8, duration)
        let dark = traitCollection.userInterfaceStyle == .dark
        let tintChanged = appliedTint.map { !$0.isEqual(tint) } ?? true
        let stateChanged = appliedState != state
        let timingChanged = abs(nextDuration - appliedDuration) > 0.01
        let motionChanged = appliedAnimated != animated
        let appearanceChanged = appliedDark != dark

        appliedState = state
        appliedTint = tint
        appliedDuration = nextDuration
        appliedAnimated = animated
        appliedDark = dark

        guard stateChanged
            || tintChanged
            || timingChanged
            || motionChanged
            || appearanceChanged else { return }

        updateGlassEffect()
        configureContent(
            state: state,
            tint: tint,
            animated: animated
        )
    }

    private func updateGlassEffect() {
        let tint = appliedTint ?? UIColor.systemBlue
        if UIAccessibility.isReduceTransparencyEnabled {
            glassView.effect = nil
            glassView.backgroundColor = tint.withAlphaComponent(0.20)
        } else {
            glassView.backgroundColor = .clear
            glassView.effect = nativeSystemGlassEffect(
                interactive: false,
                dark: traitCollection.userInterfaceStyle == .dark,
                tint: tint
            )
        }
    }

    private func configureContent(
        state: ChatConnectionIndicatorState,
        tint: UIColor,
        animated: Bool
    ) {
        removeAnimations()

        let ringColor = tint.withAlphaComponent(0.96)
        halo.strokeColor = tint.withAlphaComponent(0.42).cgColor
        track.strokeColor = tint.withAlphaComponent(0.19).cgColor
        orbit.strokeColor = ringColor.cgColor
        orbit.shadowColor = tint.cgColor
        core.fillColor = tint.withAlphaComponent(0.94).cgColor
        core.shadowColor = tint.cgColor
        symbolView.tintColor = .white

        track.isHidden = !state.isWorking
        orbit.isHidden = !state.isWorking
        core.isHidden = !state.isWorking
        symbolView.isHidden = state.symbolName == nil

        if let symbolName = state.symbolName {
            let configuration = UIImage.SymbolConfiguration(
                pointSize: 10.5,
                weight: .bold
            )
            symbolView.image = UIImage(
                systemName: symbolName,
                withConfiguration: configuration
            )
        } else {
            symbolView.image = nil
        }

        orbit.strokeEnd = state.orbitStrokeEnd
        orbit.transform = CATransform3DMakeRotation(
            state.orbitStartAngle,
            0,
            0,
            1
        )
        orbit.shadowOpacity = state.isWorking ? 0.52 : 0
        orbit.shadowRadius = 2.1
        core.shadowOpacity = state.isWorking ? 0.48 : 0
        core.shadowRadius = 2.4
        halo.opacity = 0
        core.transform = CATransform3DIdentity
        symbolView.transform = .identity
        symbolView.alpha = 1

        if state.isWorking {
            if animated {
                addWorkingAnimations(
                    state: state,
                    duration: appliedDuration
                )
            } else {
                halo.opacity = 0.16
            }
            return
        }

        guard animated else { return }
        if state == .live || state == .updated {
            addConfirmationAnimations(tint: tint)
        } else if state == .offline {
            addOfflineEntrance()
        }
    }

    private func addWorkingAnimations(
        state: ChatConnectionIndicatorState,
        duration: Double
    ) {
        let start = state.orbitStartAngle
        let spin = CABasicAnimation(keyPath: "transform.rotation.z")
        spin.fromValue = start
        spin.toValue = start + CGFloat.pi * 2
        spin.duration = duration
        spin.repeatCount = .infinity
        spin.timingFunction = CAMediaTimingFunction(name: .linear)
        spin.isRemovedOnCompletion = false
        orbit.add(spin, forKey: "chat.connection.orbit")

        let restingEnd = state.orbitStrokeEnd
        let breathingStroke = CAKeyframeAnimation(keyPath: "strokeEnd")
        breathingStroke.values = [
            restingEnd * 0.72,
            restingEnd,
            restingEnd * 0.86,
            restingEnd * 0.72
        ]
        breathingStroke.keyTimes = [0, 0.36, 0.68, 1]
        breathingStroke.duration = duration * 1.18
        breathingStroke.repeatCount = .infinity
        breathingStroke.timingFunction =
            CAMediaTimingFunction(name: .easeInEaseOut)
        breathingStroke.isRemovedOnCompletion = false
        orbit.add(
            breathingStroke,
            forKey: "chat.connection.respiration"
        )

        let corePulse = CABasicAnimation(keyPath: "transform.scale")
        corePulse.fromValue = 0.84
        corePulse.toValue = 1.14
        corePulse.duration = min(0.92, max(0.68, duration * 0.54))
        corePulse.autoreverses = true
        corePulse.repeatCount = .infinity
        corePulse.timingFunction =
            CAMediaTimingFunction(name: .easeInEaseOut)
        corePulse.isRemovedOnCompletion = false
        core.add(corePulse, forKey: "chat.connection.core")

        halo.opacity = 1
        let haloGrow = CABasicAnimation(keyPath: "transform.scale")
        haloGrow.fromValue = 0.68
        haloGrow.toValue = 1.10
        let haloFade = CABasicAnimation(keyPath: "opacity")
        haloFade.fromValue = 0.32
        haloFade.toValue = 0
        let haloGroup = CAAnimationGroup()
        haloGroup.animations = [haloGrow, haloFade]
        haloGroup.duration = duration * 1.18
        haloGroup.repeatCount = .infinity
        haloGroup.timingFunction =
            CAMediaTimingFunction(name: .easeOut)
        haloGroup.isRemovedOnCompletion = false
        halo.add(haloGroup, forKey: "chat.connection.aura")
    }

    private func addConfirmationAnimations(tint: UIColor) {
        let bloom = CABasicAnimation(keyPath: "transform.scale")
        bloom.fromValue = 0.56
        bloom.toValue = 1.28
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.54
        fade.toValue = 0
        let group = CAAnimationGroup()
        group.animations = [bloom, fade]
        group.duration = 0.72
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        halo.strokeColor = tint.withAlphaComponent(0.58).cgColor
        halo.opacity = 0
        halo.add(group, forKey: "chat.connection.confirmation")

        symbolView.alpha = 0
        symbolView.transform = CGAffineTransform(
            scaleX: 0.62,
            y: 0.62
        )
        let settle = CASpringAnimation(keyPath: "transform.scale")
        settle.fromValue = 0.62
        settle.toValue = 1
        settle.mass = 0.72
        settle.stiffness = 310
        settle.damping = 19
        settle.initialVelocity = 0.35
        settle.duration = settle.settlingDuration
        symbolView.transform = .identity
        symbolView.layer.add(
            settle,
            forKey: "chat.connection.symbol"
        )
        UIView.animate(
            withDuration: 0.24,
            delay: 0,
            options: [.curveEaseOut, .allowUserInteraction]
        ) {
            self.symbolView.alpha = 1
        }
    }

    private func addOfflineEntrance() {
        symbolView.alpha = 0.78
        symbolView.transform = CGAffineTransform(
            scaleX: 0.90,
            y: 0.90
        )
        UIView.animate(
            withDuration: 0.34,
            delay: 0,
            usingSpringWithDamping: 0.80,
            initialSpringVelocity: 0.22,
            options: [.allowUserInteraction, .beginFromCurrentState]
        ) {
            self.symbolView.alpha = 1
            self.symbolView.transform = .identity
        }
    }

    private func removeAnimations() {
        halo.removeAllAnimations()
        track.removeAllAnimations()
        orbit.removeAllAnimations()
        core.removeAllAnimations()
        symbolView.layer.removeAllAnimations()
    }
}
