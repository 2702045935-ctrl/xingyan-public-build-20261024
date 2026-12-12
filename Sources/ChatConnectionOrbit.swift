import SwiftUI
import UIKit

struct ChatConnectionOrbit: UIViewRepresentable {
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
            tint: UIColor(tint),
            duration: duration,
            animated: !reduceMotion
        )
    }
}

final class ChatConnectionOrbitView: UIView {
    private let rail = CAShapeLayer()
    private let arc = CAShapeLayer()
    private var appliedTint: UIColor?
    private var appliedDuration: Double = 0
    private var appliedAnimated = true

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false

        rail.fillColor = UIColor.clear.cgColor
        rail.lineWidth = 1.15
        rail.lineCap = .round
        layer.addSublayer(rail)

        arc.fillColor = UIColor.clear.cgColor
        arc.lineWidth = 1.35
        arc.lineCap = .round
        arc.strokeStart = 0
        arc.strokeEnd = 0.2
        layer.addSublayer(arc)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let side = min(bounds.width, bounds.height)
        let rect = CGRect(
            x: (bounds.width - side) / 2 + 1.35,
            y: (bounds.height - side) / 2 + 1.35,
            width: max(1, side - 2.7),
            height: max(1, side - 2.7)
        )
        let path = UIBezierPath(ovalIn: rect).cgPath
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        rail.frame = bounds
        arc.frame = bounds
        rail.path = path
        arc.path = path
        CATransaction.commit()
    }

    func update(tint: UIColor,
                duration: Double,
                animated: Bool) {
        let nextDuration = max(0.8, duration)
        guard tint != appliedTint
            || abs(nextDuration - appliedDuration) > 0.01
            || animated != appliedAnimated else { return }
        appliedTint = tint
        appliedDuration = nextDuration
        appliedAnimated = animated

        rail.strokeColor = tint.withAlphaComponent(0.16).cgColor
        arc.strokeColor = tint.withAlphaComponent(0.88).cgColor
        arc.removeAnimation(forKey: "chat.connection.orbit")
        guard animated else { return }

        let spin = CABasicAnimation(keyPath: "transform.rotation.z")
        spin.fromValue = 0
        spin.toValue = Double.pi * 2
        spin.duration = nextDuration
        spin.repeatCount = .infinity
        spin.timingFunction = CAMediaTimingFunction(name: .linear)
        spin.isRemovedOnCompletion = false
        arc.add(spin, forKey: "chat.connection.orbit")
    }
}
