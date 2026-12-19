import UIKit

enum NativeChatDeleteCardMetrics {
    static let cardWidth: CGFloat = 318
    static let cardRadius: CGFloat = 26
    static let contentInset: CGFloat = 20
    static let actionHeight: CGFloat = 46
    static let actionRadius: CGFloat = 14
}

private final class NativeChatDeleteCardActionButton: UIButton {
    private let gradient = CAGradientLayer()

    init(title: String, destructive: Bool, dark: Bool) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        layer.cornerRadius = NativeChatDeleteCardMetrics.actionRadius
        layer.cornerCurve = .continuous
        layer.masksToBounds = true
        clipsToBounds = true
        setTitle(title, for: .normal)
        titleLabel?.font = .systemFont(ofSize: 15.5, weight: .semibold)
        setTitleColor(.white, for: .normal)
        if destructive {
            backgroundColor = .clear
            gradient.colors = [
                UIColor(hex: 0xFF6469).cgColor,
                UIColor(hex: 0xD92F4A).cgColor
            ]
            gradient.startPoint = CGPoint(x: 0.5, y: 0)
            gradient.endPoint = CGPoint(x: 0.5, y: 1)
            gradient.cornerRadius = NativeChatDeleteCardMetrics.actionRadius
            gradient.cornerCurve = .continuous
            layer.insertSublayer(gradient, at: 0)
        } else {
            backgroundColor = dark
                ? UIColor.white.withAlphaComponent(0.085)
                : UIColor.black.withAlphaComponent(0.052)
            setTitleColor(
                dark
                    ? UIColor.white.withAlphaComponent(0.92)
                    : UIColor(hex: 0x1D2126),
                for: .normal
            )
            layer.borderWidth = 0.5
            layer.borderColor = (
                dark
                    ? UIColor.white.withAlphaComponent(0.08)
                    : UIColor.black.withAlphaComponent(0.055)
            ).cgColor
        }
        addTarget(
            self,
            action: #selector(pressDown),
            for: [.touchDown, .touchDragEnter]
        )
        addTarget(
            self,
            action: #selector(pressUp),
            for: [
                .touchUpInside,
                .touchUpOutside,
                .touchCancel,
                .touchDragExit
            ]
        )
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = bounds
    }

    @objc private func pressDown() {
        UIView.animate(
            withDuration: 0.10,
            delay: 0,
            options: [.beginFromCurrentState, .allowUserInteraction]
        ) {
            self.transform = CGAffineTransform(scaleX: 0.975, y: 0.975)
            self.alpha = 0.88
        }
    }

    @objc private func pressUp() {
        UIView.animate(
            withDuration: 0.20,
            delay: 0,
            usingSpringWithDamping: 0.84,
            initialSpringVelocity: 0.25,
            options: [.beginFromCurrentState, .allowUserInteraction]
        ) {
            self.transform = .identity
            self.alpha = 1
        }
    }
}

final class NativeChatDeleteCardViewController: UIViewController {
    private let titleText: String
    private let messageText: String
    private let dark: Bool
    private let onCancel: () -> Void
    private let onConfirm: () -> Void

    private let scrim = UIControl()
    private let cardHost = UIView()
    private let cardMaterial = UIVisualEffectView(effect: nil)
    private let cardContent = UIView()
    private var closing = false

    init(title: String,
         message: String,
         dark: Bool,
         onCancel: @escaping () -> Void,
         onConfirm: @escaping () -> Void) {
        self.titleText = title
        self.messageText = message
        self.dark = dark
        self.onCancel = onCancel
        self.onConfirm = onConfirm
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
        overrideUserInterfaceStyle = dark ? .dark : .light
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.accessibilityViewIsModal = true
        buildHierarchy()
        buildContent()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        scrim.alpha = 0
        cardHost.alpha = 0
        cardHost.transform = CGAffineTransform(scaleX: 0.94, y: 0.94)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        let reduce = UIAccessibility.isReduceMotionEnabled
        UIView.animate(
            withDuration: reduce ? 0.01 : 0.30,
            delay: 0,
            usingSpringWithDamping: 0.88,
            initialSpringVelocity: 0.18,
            options: [.beginFromCurrentState, .allowUserInteraction]
        ) {
            self.scrim.alpha = 1
            self.cardHost.alpha = 1
            self.cardHost.transform = .identity
        }
    }

    private func buildHierarchy() {
        scrim.translatesAutoresizingMaskIntoConstraints = false
        scrim.backgroundColor = UIColor.black.withAlphaComponent(
            dark ? 0.48 : 0.20
        )
        scrim.addTarget(
            self,
            action: #selector(cancel),
            for: .touchUpInside
        )
        view.addSubview(scrim)

        cardHost.translatesAutoresizingMaskIntoConstraints = false
        cardHost.backgroundColor = .clear
        cardHost.layer.shadowColor = UIColor.black.cgColor
        cardHost.layer.shadowOpacity = dark ? 0.42 : 0.16
        cardHost.layer.shadowRadius = 28
        cardHost.layer.shadowOffset = CGSize(width: 0, height: 16)
        view.addSubview(cardHost)

        cardMaterial.translatesAutoresizingMaskIntoConstraints = false
        cardMaterial.clipsToBounds = true
        cardMaterial.layer.cornerRadius = NativeChatDeleteCardMetrics.cardRadius
        cardMaterial.layer.cornerCurve = .continuous
        cardMaterial.layer.borderWidth = 0.7
        cardMaterial.layer.borderColor = (
            dark
                ? UIColor.white.withAlphaComponent(0.12)
                : UIColor.white.withAlphaComponent(0.78)
        ).cgColor
        cardMaterial.effect = UIBlurEffect(
            style: dark
                ? .systemThickMaterialDark
                : .systemThickMaterialLight
        )
        cardMaterial.contentView.backgroundColor = dark
            ? UIColor(hex: 0x17191D).withAlphaComponent(0.42)
            : UIColor.white.withAlphaComponent(0.30)
        cardHost.addSubview(cardMaterial)

        cardContent.translatesAutoresizingMaskIntoConstraints = false
        cardContent.backgroundColor = .clear
        cardHost.addSubview(cardContent)

        let preferredWidth = cardHost.widthAnchor.constraint(
            equalToConstant: NativeChatDeleteCardMetrics.cardWidth
        )
        preferredWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            scrim.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrim.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrim.topAnchor.constraint(equalTo: view.topAnchor),
            scrim.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            cardHost.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            cardHost.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            preferredWidth,
            cardHost.widthAnchor.constraint(
                lessThanOrEqualToConstant: NativeChatDeleteCardMetrics.cardWidth
            ),
            cardHost.leadingAnchor.constraint(
                greaterThanOrEqualTo: view.leadingAnchor,
                constant: 24
            ),
            cardHost.trailingAnchor.constraint(
                lessThanOrEqualTo: view.trailingAnchor,
                constant: -24
            ),

            cardMaterial.leadingAnchor.constraint(
                equalTo: cardHost.leadingAnchor
            ),
            cardMaterial.trailingAnchor.constraint(
                equalTo: cardHost.trailingAnchor
            ),
            cardMaterial.topAnchor.constraint(equalTo: cardHost.topAnchor),
            cardMaterial.bottomAnchor.constraint(equalTo: cardHost.bottomAnchor),

            cardContent.leadingAnchor.constraint(
                equalTo: cardHost.leadingAnchor
            ),
            cardContent.trailingAnchor.constraint(
                equalTo: cardHost.trailingAnchor
            ),
            cardContent.topAnchor.constraint(equalTo: cardHost.topAnchor),
            cardContent.bottomAnchor.constraint(equalTo: cardHost.bottomAnchor)
        ])
    }

    private func buildContent() {
        let iconBox = UIView()
        iconBox.translatesAutoresizingMaskIntoConstraints = false
        iconBox.backgroundColor = dark
            ? UIColor(hex: 0xFF5A61).withAlphaComponent(0.15)
            : UIColor(hex: 0xFF3B45).withAlphaComponent(0.095)
        iconBox.layer.cornerRadius = 15
        iconBox.layer.cornerCurve = .continuous

        let icon = UIImageView(
            image: UIImage(
                systemName: "trash.fill",
                withConfiguration: UIImage.SymbolConfiguration(
                    pointSize: 19,
                    weight: .semibold
                )
            )
        )
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.contentMode = .scaleAspectFit
        icon.tintColor = dark
            ? UIColor(hex: 0xFF777D)
            : UIColor(hex: 0xE53E49)
        iconBox.addSubview(icon)

        let title = UILabel()
        title.translatesAutoresizingMaskIntoConstraints = false
        title.text = titleText
        title.textAlignment = .center
        title.font = .systemFont(ofSize: 18, weight: .semibold)
        title.textColor = dark
            ? UIColor.white.withAlphaComponent(0.96)
            : UIColor(hex: 0x17191C)
        title.numberOfLines = 2

        let message = UILabel()
        message.translatesAutoresizingMaskIntoConstraints = false
        message.text = messageText
        message.textAlignment = .center
        message.font = .systemFont(ofSize: 13.5, weight: .regular)
        message.textColor = dark
            ? UIColor.white.withAlphaComponent(0.64)
            : UIColor(hex: 0x555C64)
        message.numberOfLines = 0

        let cancelButton = NativeChatDeleteCardActionButton(
            title: Tr("取消"),
            destructive: false,
            dark: dark
        )
        cancelButton.addTarget(
            self,
            action: #selector(cancel),
            for: .touchUpInside
        )

        let deleteButton = NativeChatDeleteCardActionButton(
            title: Tr("确认删除"),
            destructive: true,
            dark: dark
        )
        deleteButton.addTarget(
            self,
            action: #selector(confirm),
            for: .touchUpInside
        )

        let actions = UIStackView(arrangedSubviews: [
            cancelButton,
            deleteButton
        ])
        actions.translatesAutoresizingMaskIntoConstraints = false
        actions.axis = .horizontal
        actions.alignment = .fill
        actions.distribution = .fillEqually
        actions.spacing = 10

        let stack = UIStackView(arrangedSubviews: [
            iconBox,
            title,
            message,
            actions
        ])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 7
        stack.setCustomSpacing(15, after: iconBox)
        stack.setCustomSpacing(17, after: message)
        cardContent.addSubview(stack)

        NSLayoutConstraint.activate([
            iconBox.widthAnchor.constraint(equalToConstant: 48),
            iconBox.heightAnchor.constraint(equalToConstant: 48),
            icon.centerXAnchor.constraint(equalTo: iconBox.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: iconBox.centerYAnchor),

            title.widthAnchor.constraint(equalTo: stack.widthAnchor),
            message.widthAnchor.constraint(equalTo: stack.widthAnchor),
            actions.widthAnchor.constraint(equalTo: stack.widthAnchor),
            cancelButton.heightAnchor.constraint(
                equalToConstant: NativeChatDeleteCardMetrics.actionHeight
            ),

            stack.leadingAnchor.constraint(
                equalTo: cardContent.leadingAnchor,
                constant: NativeChatDeleteCardMetrics.contentInset
            ),
            stack.trailingAnchor.constraint(
                equalTo: cardContent.trailingAnchor,
                constant: -NativeChatDeleteCardMetrics.contentInset
            ),
            stack.topAnchor.constraint(
                equalTo: cardContent.topAnchor,
                constant: 22
            ),
            stack.bottomAnchor.constraint(
                equalTo: cardContent.bottomAnchor,
                constant: -16
            )
        ])
    }

    @objc private func cancel() {
        finish(confirmed: false)
    }

    @objc private func confirm() {
        finish(confirmed: true)
    }

    private func finish(confirmed: Bool) {
        guard !closing else { return }
        closing = true
        let reduce = UIAccessibility.isReduceMotionEnabled
        UIView.animate(
            withDuration: reduce ? 0.01 : 0.18,
            delay: 0,
            options: [.beginFromCurrentState, .allowUserInteraction]
        ) {
            self.scrim.alpha = 0
            self.cardHost.alpha = 0
            self.cardHost.transform = CGAffineTransform(
                scaleX: 0.965,
                y: 0.965
            )
        } completion: { _ in
            self.dismiss(animated: false) {
                if confirmed {
                    self.onConfirm()
                } else {
                    self.onCancel()
                }
            }
        }
    }
}

@MainActor
func presentNativeChatDeleteCard(
    from view: UIView?,
    title: String,
    message: String,
    onCancel: @escaping () -> Void,
    onConfirm: @escaping () -> Void
) {
    guard let view,
          var presenter = view.window?.rootViewController else {
        onCancel()
        return
    }
    while let presented = presenter.presentedViewController {
        presenter = presented
    }
    let style = view.traitCollection.userInterfaceStyle
    let dark = style == .dark
        || (style == .unspecified
            && presenter.traitCollection.userInterfaceStyle == .dark)
    let controller = NativeChatDeleteCardViewController(
        title: title,
        message: message,
        dark: dark,
        onCancel: onCancel,
        onConfirm: onConfirm
    )
    presenter.present(controller, animated: false)
}
