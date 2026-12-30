import UIKit

/// Native context-menu preview for a conversation row. UIKit owns the lift,
/// blur and spring transition; this controller only supplies the rounded row
/// card so long-press feels like Apple's native list interactions.
final class NativeChatMenuPreviewController: UIViewController {
    private let snapshot: UIView
    private let sourceSize: CGSize
    private let cardSize: CGSize
    private let dark: Bool
    private let rowBackground: UIColor

    init(
        snapshot: UIView,
        sourceSize: CGSize,
        cardSize: CGSize,
        dark: Bool,
        rowBackground: UIColor
    ) {
        self.snapshot = snapshot
        self.sourceSize = sourceSize
        self.cardSize = cardSize
        self.dark = dark
        self.rowBackground = rowBackground
        super.init(nibName: nil, bundle: nil)
        preferredContentSize = cardSize
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        let root = UIView(
            frame: CGRect(origin: .zero, size: cardSize)
        )
        root.backgroundColor = rowBackground
        root.clipsToBounds = true
        root.layer.cornerRadius = 22
        root.layer.cornerCurve = .continuous
        root.layer.borderWidth = 0.6
        root.layer.borderColor = (
            dark
                ? UIColor.white.withAlphaComponent(0.12)
                : UIColor.black.withAlphaComponent(0.06)
        ).cgColor

        snapshottedCard(in: root)
        view = root
    }

    private func snapshottedCard(in root: UIView) {
        guard sourceSize.width > 1, sourceSize.height > 1 else {
            return
        }
        snapshot.frame = CGRect(origin: .zero, size: sourceSize)
        snapshot.transform = CGAffineTransform(
            scaleX: cardSize.width / sourceSize.width,
            y: cardSize.height / sourceSize.height
        )
        snapshot.center = CGPoint(
            x: cardSize.width / 2,
            y: cardSize.height / 2
        )
        snapshot.isUserInteractionEnabled = false
        root.addSubview(snapshot)
    }
}
