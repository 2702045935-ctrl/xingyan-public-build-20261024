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
    static let regularComposerHeight: CGFloat = 62
    static let compactComposerHeight: CGFloat = 54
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
    private let backControl = UIView()
    private let backGlyph = UIImageView()
    private let videoControl = UIView()
    private let videoGlyph = UIImageView()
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
    private let composer = UIView()
    private let composerHairline = UIView()
    private let plusControl = UIView()
    private let plusGlyph = UIImageView()
    private let entryField = UIView()
    private let placeholderLabel = UILabel()
    private let micGlyph = UIImageView()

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
        buildComposer()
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

        configureHeaderControl(backControl, glyph: backGlyph, symbol: "chevron.left")
        configureHeaderControl(videoControl, glyph: videoGlyph, symbol: "video")
        headerSurface.addSubview(backControl)
        headerSurface.addSubview(videoControl)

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

    private func configureHeaderControl(
        _ control: UIView,
        glyph: UIImageView,
        symbol: String
    ) {
        control.backgroundColor = dark
            ? UIColor.white.withAlphaComponent(0.095)
            : UIColor.white.withAlphaComponent(0.76)
        control.layer.cornerRadius = 17
        control.layer.cornerCurve = .continuous
        control.layer.borderWidth = 0.55
        control.layer.borderColor = (
            dark
                ? UIColor.white.withAlphaComponent(0.10).cgColor
                : UIColor.black.withAlphaComponent(0.055).cgColor
        )
        control.layer.shadowColor = UIColor.black.cgColor
        control.layer.shadowOpacity = dark ? 0.18 : 0.09
        control.layer.shadowRadius = 4
        control.layer.shadowOffset = CGSize(width: 0, height: 2)
        control.isUserInteractionEnabled = false

        glyph.image = UIImage(
            systemName: symbol,
            withConfiguration: UIImage.SymbolConfiguration(
                pointSize: symbol == "video" ? 15 : 16,
                weight: .semibold
            )
        )
        glyph.tintColor = .systemBlue
        glyph.contentMode = .scaleAspectFit
        glyph.isUserInteractionEnabled = false
        control.addSubview(glyph)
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

    private func buildComposer() {
        composer.backgroundColor = dark
            ? UIColor(hex: 0x111216).withAlphaComponent(0.90)
            : UIColor(hex: 0xFAFAFC).withAlphaComponent(0.92)
        composer.isUserInteractionEnabled = false
        tint.addSubview(composer)

        composerHairline.backgroundColor = dark
            ? UIColor.white.withAlphaComponent(0.075)
            : UIColor.black.withAlphaComponent(0.065)
        composer.addSubview(composerHairline)

        plusControl.backgroundColor = dark
            ? UIColor.white.withAlphaComponent(0.10)
            : UIColor.black.withAlphaComponent(0.055)
        plusControl.layer.cornerRadius = 17
        plusControl.layer.cornerCurve = .continuous
        plusControl.layer.borderWidth = 0.5
        plusControl.layer.borderColor = (
            dark
                ? UIColor.white.withAlphaComponent(0.09).cgColor
                : UIColor.black.withAlphaComponent(0.045).cgColor
        )
        composer.addSubview(plusControl)

        plusGlyph.image = UIImage(
            systemName: "plus",
            withConfiguration: UIImage.SymbolConfiguration(
                pointSize: 17,
                weight: .semibold
            )
        )
        plusGlyph.tintColor = dark
            ? UIColor.white.withAlphaComponent(0.88)
            : UIColor.black.withAlphaComponent(0.72)
        plusGlyph.contentMode = .scaleAspectFit
        plusControl.addSubview(plusGlyph)

        entryField.backgroundColor = dark
            ? UIColor.white.withAlphaComponent(0.10)
            : UIColor.black.withAlphaComponent(0.052)
        entryField.layer.cornerRadius = 18
        entryField.layer.cornerCurve = .continuous
        entryField.layer.borderWidth = 0.75
        entryField.layer.borderColor = (
            dark
                ? UIColor.white.withAlphaComponent(0.10).cgColor
                : UIColor.black.withAlphaComponent(0.055).cgColor
        )
        composer.addSubview(entryField)

        placeholderLabel.text = "iMessage"
        placeholderLabel.textColor = dark
            ? UIColor.white.withAlphaComponent(0.42)
            : UIColor.black.withAlphaComponent(0.34)
        placeholderLabel.font = .systemFont(ofSize: 15.5, weight: .regular)
        placeholderLabel.lineBreakMode = .byTruncatingTail
        placeholderLabel.adjustsFontForContentSizeCategory = true
        entryField.addSubview(placeholderLabel)

        micGlyph.image = UIImage(
            systemName: "waveform",
            withConfiguration: UIImage.SymbolConfiguration(
                pointSize: 17,
                weight: .medium
            )
        )
        micGlyph.tintColor = dark
            ? UIColor.white.withAlphaComponent(0.48)
            : UIColor.black.withAlphaComponent(0.40)
        micGlyph.contentMode = .scaleAspectFit
        entryField.addSubview(micGlyph)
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
        let composerHeight = compact
            ? NativeChatMenuPreviewMetrics.compactComposerHeight
            : NativeChatMenuPreviewMetrics.regularComposerHeight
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

        let controlSide: CGFloat = compact ? 30 : 34
        let controlY: CGFloat = compact ? 21 : 30
        backControl.frame = CGRect(x: 14, y: controlY, width: controlSide, height: controlSide)
        backControl.layer.cornerRadius = controlSide / 2
        backGlyph.frame = backControl.bounds.insetBy(dx: 8, dy: 8)
        videoControl.frame = CGRect(
            x: fullWidth - 14 - controlSide,
            y: controlY,
            width: controlSide,
            height: controlSide
        )
        videoControl.layer.cornerRadius = controlSide / 2
        videoGlyph.frame = videoControl.bounds.insetBy(dx: 8, dy: 8)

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
            height: max(1, bounds.height - headerHeight - composerHeight)
        )
        canvasGradient.frame = conversationCanvas.bounds
        layoutConversation()

        composer.frame = CGRect(
            x: 0,
            y: bounds.height - composerHeight,
            width: fullWidth,
            height: composerHeight
        )
        composerHairline.frame = CGRect(
            x: 0,
            y: 0,
            width: fullWidth,
            height: 0.5
        )
        let controlSideComposer: CGFloat = 34
        let composerControlY = (composerHeight - controlSideComposer) / 2
        plusControl.frame = CGRect(
            x: 14,
            y: composerControlY,
            width: controlSideComposer,
            height: controlSideComposer
        )
        plusControl.layer.cornerRadius = controlSideComposer / 2
        plusGlyph.frame = plusControl.bounds.insetBy(dx: 8, dy: 8)
        let fieldHeight: CGFloat = 36
        entryField.frame = CGRect(
            x: 58,
            y: (composerHeight - fieldHeight) / 2,
            width: max(80, fullWidth - 72),
            height: fieldHeight
        )
        entryField.layer.cornerRadius = fieldHeight / 2
        placeholderLabel.frame = CGRect(
            x: 15,
            y: 0,
            width: max(20, entryField.bounds.width - 50),
            height: entryField.bounds.height
        )
        micGlyph.frame = CGRect(
            x: entryField.bounds.width - 31,
            y: (entryField.bounds.height - 18) / 2,
            width: 18,
            height: 18
        )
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
