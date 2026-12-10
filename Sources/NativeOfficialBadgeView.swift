import UIKit

/// Compact verified mark used by every official account row in the native
/// conversation list.
final class NativeOfficialBadgeView: UIView {
    private let gradient = CAGradientLayer()
    private let mark = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isOpaque = false

        gradient.colors = [
            UIColor(hex: 0x2BCB8B).cgColor,
            UIColor(hex: 0x118D6A).cgColor
        ]
        gradient.startPoint = CGPoint(x: 0.15, y: 0.08)
        gradient.endPoint = CGPoint(x: 0.88, y: 1)
        layer.insertSublayer(gradient, at: 0)
        layer.borderColor = UIColor.white.withAlphaComponent(0.42).cgColor
        layer.borderWidth = 0.55
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.18
        layer.shadowRadius = 1.4
        layer.shadowOffset = CGSize(width: 0, height: 0.7)

        mark.text = "✓"
        mark.textAlignment = .center
        mark.textColor = .white
        mark.font = .systemFont(ofSize: 9.4, weight: .bold)
        mark.translatesAutoresizingMaskIntoConstraints = false
        addSubview(mark)
        setContentCompressionResistancePriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .vertical)
        setContentHuggingPriority(.required, for: .horizontal)
        setContentHuggingPriority(.required, for: .vertical)
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 14),
            heightAnchor.constraint(equalToConstant: 14),
            mark.centerXAnchor.constraint(equalTo: centerXAnchor),
            mark.centerYAnchor.constraint(equalTo: centerYAnchor, constant: -0.3)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: 14, height: 14)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = bounds
        layer.cornerRadius = min(bounds.width, bounds.height) * 0.5
        gradient.cornerRadius = layer.cornerRadius
    }
}
