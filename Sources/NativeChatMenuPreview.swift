import UIKit

struct NativeChatMenuPreviewModel {
    let title: String
    let preview: String
    let mentionPrefix: String
    let time: String
    let titleColor: UIColor
    let previewColor: UIColor
    let avatarPaths: [String]
    let avatarIsGroup: Bool
    let groupMemberIds: [String]
    let groupPreviewTotal: Int
    let chatId: String
    let unread: Int
    let unreadMuted: Bool
    let isManuallyUnread: Bool
    let lastMessageIsMine: Bool

    init(configuration: NativeChatRowConfiguration) {
        title = configuration.title
        preview = configuration.preview
        mentionPrefix = configuration.mentionPrefix
        time = configuration.time
        titleColor = configuration.titleColor
        previewColor = configuration.previewColor
        avatarPaths = configuration.avatarPaths
        avatarIsGroup = configuration.avatarIsGroup
        groupMemberIds = configuration.groupMemberIds
        groupPreviewTotal = configuration.groupPreviewTotal
        chatId = configuration.chatId
        unread = configuration.unread
        unreadMuted = configuration.unreadMuted
        isManuallyUnread = configuration.isManuallyUnread
        lastMessageIsMine = configuration.lastMessageIsMine
    }
}

/// A compact Messages-style window used as the UIKit context-menu preview.
/// The system owns the lift/blur/spring; this controller supplies the
/// floating conversation card and its miniature message thread.
final class NativeChatMenuPreviewController: UIViewController {
    private let model: NativeChatMenuPreviewModel
    private let cardSize: CGSize
    private let dark: Bool

    init(
        model: NativeChatMenuPreviewModel,
        cardSize: CGSize,
        dark: Bool
    ) {
        self.model = model
        self.cardSize = cardSize
        self.dark = dark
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
        root.backgroundColor = .clear
        root.clipsToBounds = false
        let window = NativeChatMenuWindowView(
            frame: root.bounds,
            model: model,
            dark: dark
        )
        window.autoresizingMask = [
            .flexibleWidth,
            .flexibleHeight
        ]
        root.addSubview(window)
        view = root
    }
}

private final class NativeChatMenuWindowView: UIView {
    private let model: NativeChatMenuPreviewModel
    private let dark: Bool
    private let backCard = UIView()
    private let frost = UIVisualEffectView(
        effect: UIBlurEffect(style: .systemThickMaterial)
    )
    private let tint = UIView()
    private let sheen = CAGradientLayer()
    private let grabber = UIView()
    private let avatarView = NativeChatAvatarView()
    private let titleLabel = UILabel()
    private let timeLabel = UILabel()
    private let unreadDot = UIView()
    private let bubbleTail = UIView()
    private let bubble = UIView()
    private let previewLabel = UILabel()

    init(
        frame: CGRect,
        model: NativeChatMenuPreviewModel,
        dark: Bool
    ) {
        self.model = model
        self.dark = dark
        super.init(frame: frame)
        backgroundColor = .clear
        clipsToBounds = false
        build()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func build() {
        backCard.backgroundColor = dark
            ? UIColor(hex: 0x24252A).withAlphaComponent(0.70)
            : UIColor(hex: 0xD8DAE0).withAlphaComponent(0.58)
        backCard.layer.cornerRadius = 29
        backCard.layer.cornerCurve = .continuous
        backCard.isUserInteractionEnabled = false
        addSubview(backCard)

        frost.isUserInteractionEnabled = false
        frost.clipsToBounds = true
        frost.layer.cornerRadius = 28
        frost.layer.cornerCurve = .continuous
        frost.layer.borderWidth = 0.8
        frost.layer.borderColor = (
            dark
                ? UIColor.white.withAlphaComponent(0.16)
                : UIColor.white.withAlphaComponent(0.88)
        ).cgColor
        addSubview(frost)

        tint.backgroundColor = dark
            ? UIColor(hex: 0x17191E).withAlphaComponent(0.68)
            : UIColor(hex: 0xFFFFFF).withAlphaComponent(0.64)
        tint.isUserInteractionEnabled = false
        frost.contentView.addSubview(tint)

        sheen.colors = [
            UIColor.white.withAlphaComponent(dark ? 0.15 : 0.62).cgColor,
            UIColor.white.withAlphaComponent(0.02).cgColor,
            UIColor.clear.cgColor
        ]
        sheen.locations = [0, 0.42, 1]
        sheen.startPoint = CGPoint(x: 0.5, y: 0)
        sheen.endPoint = CGPoint(x: 0.5, y: 1)
        tint.layer.addSublayer(sheen)

        grabber.backgroundColor = dark
            ? UIColor.white.withAlphaComponent(0.24)
            : UIColor.black.withAlphaComponent(0.17)
        grabber.layer.cornerRadius = 2
        grabber.layer.cornerCurve = .continuous
        tint.addSubview(grabber)

        avatarView.isUserInteractionEnabled = false
        avatarView.configure(
            paths: model.avatarPaths,
            chatId: model.chatId,
            memberIds: model.groupMemberIds,
            totalGroupMembers: model.groupPreviewTotal,
            group: model.avatarIsGroup,
            online: false,
            listening: false,
            mood: "",
            name: model.title
        )
        tint.addSubview(avatarView)

        titleLabel.text = model.title
        titleLabel.textColor = model.titleColor
        titleLabel.font = .systemFont(ofSize: 16.5, weight: .semibold)
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.numberOfLines = 1
        titleLabel.adjustsFontForContentSizeCategory = true
        tint.addSubview(titleLabel)

        timeLabel.text = model.time
        timeLabel.textColor = dark
            ? UIColor(hex: 0x8B8B91)
            : UIColor.secondaryLabel
        timeLabel.font = .monospacedDigitSystemFont(
            ofSize: 12.5,
            weight: .regular
        )
        timeLabel.textAlignment = .right
        tint.addSubview(timeLabel)

        unreadDot.backgroundColor = ChatNotificationVisual.ui
        unreadDot.layer.cornerRadius = ChatBadgeMetrics.dot / 2
        unreadDot.layer.borderWidth = ChatBadgeMetrics.ring
        unreadDot.layer.borderColor = (
            dark
                ? UIColor(hex: 0x1D1F25).cgColor
                : UIColor.white.cgColor
        )
        unreadDot.layer.shadowColor = UIColor.black.cgColor
        unreadDot.layer.shadowOpacity = 0.14
        unreadDot.layer.shadowRadius = 1.8
        unreadDot.layer.shadowOffset = CGSize(width: 0, height: 1)
        unreadDot.isHidden = model.unread <= 0 && !model.isManuallyUnread
        unreadDot.alpha = model.unreadMuted ? 0.78 : 1
        tint.addSubview(unreadDot)

        let bubbleColor: UIColor
        let textColor: UIColor
        if model.lastMessageIsMine {
            bubbleColor = dark
                ? UIColor(hex: 0x0A84FF)
                : UIColor(hex: 0x007AFF)
            textColor = .white
        } else {
            bubbleColor = dark
                ? UIColor.white.withAlphaComponent(0.12)
                : UIColor.black.withAlphaComponent(0.065)
            textColor = model.previewColor
        }
        bubbleTail.backgroundColor = bubbleColor
        bubbleTail.layer.cornerRadius = 5
        bubbleTail.layer.cornerCurve = .continuous
        bubbleTail.transform = CGAffineTransform(
            rotationAngle: model.lastMessageIsMine ? 0.55 : -0.55
        )
        tint.addSubview(bubbleTail)

        bubble.backgroundColor = bubbleColor
        bubble.layer.cornerRadius = 18
        bubble.layer.cornerCurve = .continuous
        bubble.layer.borderWidth = 0.5
        bubble.layer.borderColor = (
            model.lastMessageIsMine
                ? UIColor.white.withAlphaComponent(0.18).cgColor
                : (
                    dark
                        ? UIColor.white.withAlphaComponent(0.07).cgColor
                        : UIColor.black.withAlphaComponent(0.04).cgColor
                )
        )
        tint.addSubview(bubble)

        let value = (model.mentionPrefix + model.preview)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        previewLabel.text = value.isEmpty ? "…" : value
        previewLabel.textColor = textColor
        previewLabel.font = .systemFont(ofSize: 14.5, weight: .regular)
        previewLabel.numberOfLines = 2
        previewLabel.lineBreakMode = .byTruncatingTail
        previewLabel.adjustsFontForContentSizeCategory = true
        bubble.addSubview(previewLabel)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let inset: CGFloat = 2
        backCard.frame = bounds
            .insetBy(dx: inset + 3, dy: inset + 4)
            .offsetBy(dx: 0, dy: 4)
        backCard.layer.cornerRadius = 27

        frost.frame = bounds.insetBy(dx: inset, dy: inset)
        frost.layer.cornerRadius = 27
        tint.frame = frost.bounds
        sheen.frame = CGRect(
            x: 0,
            y: 0,
            width: tint.bounds.width,
            height: 64
        )

        grabber.frame = CGRect(
            x: (bounds.width - 28) / 2,
            y: 8,
            width: 28,
            height: 4
        )
        avatarView.frame = CGRect(x: 18, y: 31, width: 44, height: 44)
        let timeWidth: CGFloat = 82
        timeLabel.frame = CGRect(
            x: bounds.width - 18 - timeWidth,
            y: 32,
            width: timeWidth,
            height: 18
        )
        titleLabel.frame = CGRect(
            x: 74,
            y: 29,
            width: max(40, bounds.width - 74 - 18 - timeWidth - 8),
            height: 23
        )
        unreadDot.frame = CGRect(
            x: bounds.width - 18 - ChatBadgeMetrics.dot,
            y: 53,
            width: ChatBadgeMetrics.dot,
            height: ChatBadgeMetrics.dot
        )
        let bubbleY: CGFloat = 85
        let bubbleHeight = max(
            48,
            min(56, bounds.height - bubbleY - 16)
        )
        bubble.frame = CGRect(
            x: 18,
            y: bubbleY,
            width: max(80, bounds.width - 36),
            height: bubbleHeight
        )
        let tailX = model.lastMessageIsMine
            ? bubble.frame.maxX - 15
            : bubble.frame.minX + 3
        bubbleTail.frame = CGRect(
            x: tailX,
            y: bubble.frame.maxY - 12,
            width: 12,
            height: 12
        )
        previewLabel.frame = bubble.bounds.insetBy(dx: 14, dy: 11)
        CATransaction.commit()
    }
}
