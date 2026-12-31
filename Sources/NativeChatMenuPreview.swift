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

private enum NativeChatMenuPreviewMetrics {
    static let cardCornerRadius: CGFloat = 30
    static let regularHeaderHeight: CGFloat = 84
    static let compactHeaderHeight: CGFloat = 72
    static let bubbleMaxLines = 2
}

/// A full Messages-style conversation window used as the UIKit context-menu
/// preview. UIKit still owns the lift, drag, dismissal, blur and spring; this
/// controller only supplies the lifted conversation surface.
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
        // UIKit owns the context-menu lift and actions. The preview itself is
        // a non-interactive snapshot with no embedded chat controls.
        window.isUserInteractionEnabled = false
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
    private let headerSurface = UIView()
    private let headerHairline = UIView()
    private let avatarView = NativeChatAvatarView()
    private let titleLabel = UILabel()
    private let unreadDot = UIView()
    private let conversationCanvas = UIView()
    private let canvasGradient = CAGradientLayer()
    private let timeCapsule = UIView()
    private let timeLabel = UILabel()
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
        backCard.layer.cornerRadius = NativeChatMenuPreviewMetrics
            .cardCornerRadius
        backCard.layer.cornerCurve = .continuous
        backCard.layer.shadowColor = UIColor.black.cgColor
        backCard.layer.shadowOpacity = dark ? 0.46 : 0.22
        backCard.layer.shadowRadius = 18
        backCard.layer.shadowOffset = CGSize(width: 0, height: 10)
        backCard.isUserInteractionEnabled = false
        addSubview(backCard)

        frost.isUserInteractionEnabled = false
        frost.clipsToBounds = true
        frost.layer.cornerRadius = NativeChatMenuPreviewMetrics
            .cardCornerRadius
        frost.layer.cornerCurve = .continuous
        frost.layer.borderWidth = 0.8
        frost.layer.borderColor = (
            dark
                ? UIColor.white.withAlphaComponent(0.16)
                : UIColor.white.withAlphaComponent(0.88)
        ).cgColor
        frost.layer.allowsEdgeAntialiasing = true
        addSubview(frost)

        tint.backgroundColor = dark
            ? UIColor(hex: 0x17191E).withAlphaComponent(0.68)
            : UIColor(hex: 0xFFFFFF).withAlphaComponent(0.64)
        tint.clipsToBounds = true
        tint.layer.cornerRadius = NativeChatMenuPreviewMetrics
            .cardCornerRadius
        tint.layer.cornerCurve = .continuous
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

        buildHeader()
        buildCanvas()
        configureAccessibility()
    }

    private func buildHeader() {
        headerSurface.backgroundColor = dark
            ? UIColor(hex: 0x1B1C21).withAlphaComponent(0.72)
            : UIColor.white.withAlphaComponent(0.62)
        tint.addSubview(headerSurface)

        headerHairline.backgroundColor = dark
            ? UIColor.white.withAlphaComponent(0.075)
            : UIColor.black.withAlphaComponent(0.075)
        headerSurface.addSubview(headerHairline)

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
        headerSurface.addSubview(avatarView)

        titleLabel.text = model.title
        titleLabel.textColor = model.titleColor
        titleLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        titleLabel.textAlignment = .center
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.numberOfLines = 1
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.78
        titleLabel.adjustsFontForContentSizeCategory = true
        headerSurface.addSubview(titleLabel)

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
        headerSurface.addSubview(unreadDot)
    }

    private func buildCanvas() {
        conversationCanvas.backgroundColor = dark
            ? UIColor(hex: 0x070708)
            : UIColor.white
        conversationCanvas.clipsToBounds = true
        conversationCanvas.isUserInteractionEnabled = false
        canvasGradient.startPoint = CGPoint(x: 0.5, y: 0)
        canvasGradient.endPoint = CGPoint(x: 0.5, y: 1)
        canvasGradient.colors = dark
            ? [
                UIColor(hex: 0x0C0C0E).cgColor,
                UIColor(hex: 0x050506).cgColor
            ]
            : [
                UIColor(hex: 0xFAFAFC).cgColor,
                UIColor.white.cgColor
            ]
        conversationCanvas.layer.addSublayer(canvasGradient)
        tint.addSubview(conversationCanvas)

        timeCapsule.backgroundColor = dark
            ? UIColor.white.withAlphaComponent(0.075)
            : UIColor.black.withAlphaComponent(0.055)
        timeCapsule.layer.cornerRadius = 10
        timeCapsule.layer.cornerCurve = .continuous
        timeCapsule.isUserInteractionEnabled = false
        conversationCanvas.addSubview(timeCapsule)

        timeLabel.text = model.time
        timeLabel.textColor = dark
            ? UIColor.white.withAlphaComponent(0.56)
            : UIColor.black.withAlphaComponent(0.48)
        timeLabel.font = .monospacedDigitSystemFont(
            ofSize: 11.5,
            weight: .semibold
        )
        timeLabel.textAlignment = .center
        timeLabel.isUserInteractionEnabled = false
        timeCapsule.addSubview(timeLabel)

        let bubbleColor: UIColor
        let textColor: UIColor
        if model.lastMessageIsMine {
            bubbleColor = dark
                ? UIColor(hex: 0x0A84FF)
                : UIColor(hex: 0x007AFF)
            textColor = .white
        } else {
            bubbleColor = dark
                ? UIColor(hex: 0x2C2C2E)
                : UIColor(hex: 0xE5E5EA)
            textColor = dark
                ? UIColor.white.withAlphaComponent(0.94)
                : UIColor.black.withAlphaComponent(0.90)
        }

        bubbleTail.backgroundColor = bubbleColor
        bubbleTail.layer.cornerRadius = 4.5
        bubbleTail.layer.cornerCurve = .continuous
        bubbleTail.transform = CGAffineTransform(
            rotationAngle: model.lastMessageIsMine ? 0.55 : -0.55
        )
        bubbleTail.isUserInteractionEnabled = false
        conversationCanvas.addSubview(bubbleTail)

        bubble.backgroundColor = bubbleColor
        bubble.layer.cornerRadius = 19
        bubble.layer.cornerCurve = .continuous
        bubble.layer.borderWidth = 0.5
        bubble.layer.borderColor = (
            model.lastMessageIsMine
                ? UIColor.white.withAlphaComponent(0.18).cgColor
                : (
                    dark
                        ? UIColor.white.withAlphaComponent(0.075).cgColor
                        : UIColor.black.withAlphaComponent(0.035).cgColor
                )
        )
        bubble.layer.shadowColor = UIColor.black.cgColor
        bubble.layer.shadowOpacity = dark ? 0.18 : 0.06
        bubble.layer.shadowRadius = 5
        bubble.layer.shadowOffset = CGSize(width: 0, height: 2)
        bubble.isUserInteractionEnabled = false
        conversationCanvas.addSubview(bubble)

        let value = displayText
        previewLabel.text = value
        previewLabel.textColor = textColor
        previewLabel.font = .systemFont(ofSize: 15.5, weight: .regular)
        previewLabel.numberOfLines = NativeChatMenuPreviewMetrics
            .bubbleMaxLines
        previewLabel.lineBreakMode = .byTruncatingTail
        previewLabel.adjustsFontForContentSizeCategory = true
        previewLabel.isUserInteractionEnabled = false
        bubble.addSubview(previewLabel)
    }

    private var displayText: String {
        let value = (model.mentionPrefix + model.preview)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "…" : value
    }

    private func configureAccessibility() {
        isAccessibilityElement = true
        accessibilityLabel = "\(model.title)，\(model.time)，\(displayText)"
        accessibilityTraits = .none
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        let cornerRadius = NativeChatMenuPreviewMetrics.cardCornerRadius
        backCard.frame = bounds
            .insetBy(dx: 6, dy: 6)
            .offsetBy(dx: 0, dy: 4)
        backCard.layer.cornerRadius = cornerRadius
        backCard.layer.shadowPath = UIBezierPath(
            roundedRect: backCard.bounds,
            cornerRadius: cornerRadius
        ).cgPath

        frost.frame = bounds.insetBy(dx: 2, dy: 2)
        frost.layer.cornerRadius = cornerRadius
        tint.frame = frost.bounds
        tint.layer.cornerRadius = cornerRadius
        sheen.frame = CGRect(
            x: 0,
            y: 0,
            width: tint.bounds.width,
            height: min(104, tint.bounds.height * 0.34)
        )

        let compact = bounds.height < 320
        let headerHeight = compact
            ? NativeChatMenuPreviewMetrics.compactHeaderHeight
            : NativeChatMenuPreviewMetrics.regularHeaderHeight
        let fullWidth = bounds.width

        headerSurface.frame = CGRect(
            x: 0,
            y: 0,
            width: fullWidth,
            height: headerHeight
        )
        headerHairline.frame = CGRect(
            x: 0,
            y: headerHeight - 0.5,
            width: fullWidth,
            height: 0.5
        )

        let avatarSide: CGFloat = compact ? 30 : 34
        let avatarY: CGFloat = compact ? 14 : 20
        avatarView.frame = CGRect(
            x: (fullWidth - avatarSide) / 2,
            y: avatarY,
            width: avatarSide,
            height: avatarSide
        )
        unreadDot.frame = CGRect(
            x: avatarView.frame.maxX - ChatBadgeMetrics.dot + 1,
            y: avatarView.frame.minY - 2,
            width: ChatBadgeMetrics.dot,
            height: ChatBadgeMetrics.dot
        )
        titleLabel.frame = CGRect(
            x: 54,
            y: avatarView.frame.maxY + 1,
            width: max(80, fullWidth - 108),
            height: compact ? 17 : 18
        )

        conversationCanvas.frame = CGRect(
            x: 0,
            y: headerHeight,
            width: fullWidth,
            height: max(1, bounds.height - headerHeight)
        )
        canvasGradient.frame = conversationCanvas.bounds
        layoutConversation()
        CATransaction.commit()
    }

    private func layoutConversation() {
        let canvasSize = conversationCanvas.bounds.size
        let compactCanvas = canvasSize.height < 150
        let timeHeight: CGFloat = 20
        let timeY: CGFloat = compactCanvas ? 9 : 13
        let trimmedTime = model.time.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        timeCapsule.isHidden = trimmedTime.isEmpty
        if trimmedTime.isEmpty {
            timeCapsule.frame = .zero
        } else {
            let measured = (trimmedTime as NSString).size(
                withAttributes: [.font: timeLabel.font as Any]
            )
            let capsuleWidth = min(
                max(42, ceil(measured.width) + 18),
                max(42, canvasSize.width - 28)
            )
            timeCapsule.frame = CGRect(
                x: (canvasSize.width - capsuleWidth) / 2,
                y: timeY,
                width: capsuleWidth,
                height: timeHeight
            )
            timeLabel.frame = timeCapsule.bounds.insetBy(dx: 7, dy: 0)
        }

        let font = previewLabel.font
            ?? UIFont.systemFont(ofSize: 15.5)
        let maxBubbleWidth = max(76, canvasSize.width * 0.78)
        let maxTextWidth = max(48, maxBubbleWidth - 28)
        let measured = (displayText as NSString).boundingRect(
            with: CGSize(width: maxTextWidth, height: 96),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font],
            context: nil
        )
        let bubbleWidth = min(
            maxBubbleWidth,
            max(58, ceil(measured.width) + 28)
        )
        let maximumBubbleHeight: CGFloat = compactCanvas ? 54 : 68
        let bubbleHeight = min(
            maximumBubbleHeight,
            max(42, ceil(measured.height) + 20)
        )
        let bottomInset: CGFloat = compactCanvas ? 10 : 16
        let bubbleY = min(
            max(
                timeCapsule.isHidden
                    ? 10
                    : timeCapsule.frame.maxY + 8,
                canvasSize.height - bottomInset - bubbleHeight
            ),
            max(8, canvasSize.height - bubbleHeight - 8)
        )
        let bubbleX = model.lastMessageIsMine
            ? canvasSize.width - 14 - bubbleWidth
            : 14
        bubble.frame = CGRect(
            x: bubbleX,
            y: bubbleY,
            width: bubbleWidth,
            height: bubbleHeight
        )
        previewLabel.frame = bubble.bounds.insetBy(dx: 14, dy: 10)

        let tailX = model.lastMessageIsMine
            ? bubble.frame.maxX - 10
            : bubble.frame.minX - 1
        bubbleTail.frame = CGRect(
            x: tailX,
            y: bubble.frame.maxY - 11,
            width: 11,
            height: 11
        )
    }
}
