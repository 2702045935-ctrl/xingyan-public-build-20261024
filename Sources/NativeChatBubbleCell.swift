import SwiftUI
import UIKit
import QuickLookThumbnailing
import MapKit

enum NativeChatBubbleStyle {
    case text
    case media
    case audio
    case file
    case card
    case system
    case pat
}

private enum NativeUserCardMetrics {
    static let height: CGFloat = 114
    static let footerHeight: CGFloat = 40
    static let avatarSide: CGFloat = 56
    static let avatarRadius: CGFloat = 28
    static let radius: CGFloat = 20
}

private enum NativeChatCardMetrics {
    static var width: CGFloat { ChatMessageSurface.cardWidth }
    static let compactHeight = ChatMessageSurface.compactHeight
    static let fileIcon: CGFloat = 36
    static let richHeight: CGFloat = 106
    static let richFooterHeight: CGFloat = 32
    static let richPreview: CGFloat = 48
    static let groupInvitePreview: CGFloat = 52
    static let linkHeight: CGFloat = 80
    static let linkPreview: CGFloat = 56
    static let simpleHeight: CGFloat = 58
    static let simpleIcon: CGFloat = 32
    static let chatRecordHeight: CGFloat = 164
    static let chatRecordFooterHeight: CGFloat = 36
    static let chatRecordIcon: CGFloat = 40
}

struct NativeChatBubbleModel {
    var id: String
    var senderId: String = ""
    var style: NativeChatBubbleStyle
    var mine: Bool
    var senderName: String = ""
    var showsSenderName = true
    var senderLevel = 0
    var avatarPath: String = ""
    var online = false
    var timeText = ""
    var title: String = ""
    var detail: String = ""
    var mentionedNames: [String] = []
    var mentionsCurrentUser = false
    var quote: NativeChatQuoteModel?
    var symbol = ""
    var imagePath = ""
    var handwriting: HandwritingMessagePayload?
    var videoPreviewPath = ""
    var galleryPaths: [String] = []
    var image: UIImage?
    var imageSize = CGSize(width: 180, height: 180)
    var sticker = false
    var livePhoto = false
    var linkURL = ""
    var latitude: Double?
    var longitude: Double?
    var footerTitle = ""
    var footerIconPath = ""
    var footerSymbol = ""
    var footerTrailing = ""
    var progress: Double?
    var selected = false
    var selectionMode = false
    var canReply = false
    var reaction = ""
    var deliveryText = ""
    var failed = false
    var failureText = ""
    var asrText = ""
    var asrBusy = false
    var voicePlaying = false
    var bottomGap: CGFloat = ChatFeedMetrics.runGap
    var chatRecord = false
    var chatRecordSource = ""
    var groupInvite: GroupInviteCardInfo?
    var isUserCard = false
    var cardAvatarPath = ""
    var groupInviteId = ""
    var groupInviteAvatarPath = ""
    var groupInviteMemberIds: [String] = []
    var groupInviteMemberPaths: [String] = []
    var groupInviteMemberCount = 0
    var groupInviteInviterAvatarPath = ""
    var groupInviteInviterName = ""
    var usesLightSystemInk = false
    var usesWallpaperBackdrop = false

    /// `__bottom` and `native-spacer` reserve composer clearance. They must
    /// keep their layout height but never paint an empty system-message pill.
    var isLayoutSpacer: Bool {
        id == "__bottom" || id == "native-spacer"
    }
}

struct NativeChatQuoteModel {
    var refId: String
    var sender: String
    var summary: String
    var thumbPath: String
    var kind: String = ""
}

private final class NativeInsetLabel: UILabel {
    var contentInsets = UIEdgeInsets.zero {
        didSet {
            invalidateIntrinsicContentSize()
            setNeedsDisplay()
        }
    }

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: contentInsets))
    }

    override var intrinsicContentSize: CGSize {
        let base = super.intrinsicContentSize
        return CGSize(
            width: base.width + contentInsets.left + contentInsets.right,
            height: base.height + contentInsets.top + contentInsets.bottom
        )
    }
}

final class NativeChatBubbleCell: UICollectionViewCell, UITextViewDelegate {
    static let reuseIdentifier = "NativeChatBubbleCell"
    private static let mapCache = NSCache<NSString, UIImage>()
    private static let mentionRegex = try? NSRegularExpression(
        pattern: "@[^\\s，。！？；：、（）()\\[\\]【】{}<>《》\"'!?,;:]+"
    )
    private static let inlineLinkCandidateRegex = try? NSRegularExpression(
        pattern: "(?:https?://|www\\.)[A-Za-z0-9._~:/?#@!$&'*+,;=%\\[\\]-]+"
            + "|(?:[A-Za-z0-9-]+\\.)+(?:com|cn|net|org|io|cc|me|tv|xyz|top|vip|shop|info|edu|gov|co|app|dev)"
            + "(?:/[A-Za-z0-9._~:/?#@!$&'*+,;=%\\[\\]-]*)?",
        options: [.caseInsensitive]
    )
    private static let readableBodyParagraphStyle: NSParagraphStyle =
        ChatFeedMetrics.bodyParagraphStyle
    private static let selectionSelectedImage = makeSelectionImage(
        selected: true,
        dark: true
    )
    private static let selectionIdleLightImage = makeSelectionImage(
        selected: false,
        dark: false
    )
    private static let selectionIdleDarkImage = makeSelectionImage(
        selected: false,
        dark: true
    )

    private static func makeSelectionImage(
        selected: Bool,
        dark: Bool
    ) -> UIImage {
        let side: CGFloat = 26
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = 3
        return UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { context in
            let configuration = UIImage.SymbolConfiguration(
                pointSize: 24,
                weight: .semibold
            )
            let symbol = UIImage(
                systemName: selected
                    ? "checkmark.circle.fill"
                    : "circle",
                withConfiguration: configuration
            )?.withTintColor(
                selected
                    ? .systemBlue
                    : (dark
                        ? UIColor.white.withAlphaComponent(0.66)
                        : UIColor.black.withAlphaComponent(0.28)),
                renderingMode: .alwaysOriginal
            )
            if let symbol {
                let size = symbol.size
                symbol.draw(
                    in: CGRect(
                        x: (side - size.width) / 2,
                        y: (side - size.height) / 2,
                        width: size.width,
                        height: size.height
                    )
                )
            }
        }
    }

    private func selectionImage(selected: Bool) -> UIImage {
        if selected { return Self.selectionSelectedImage }
        return traitCollection.userInterfaceStyle == .dark
            ? Self.selectionIdleDarkImage
            : Self.selectionIdleLightImage
    }

    private static func hasInlineLinkCandidate(_ raw: String) -> Bool {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !text.hasPrefix("```") else { return false }
        let lower = text.lowercased()
        guard lower.contains("http://")
                || lower.contains("https://")
                || lower.contains(".") else { return false }
        let range = NSRange(location: 0, length: (text as NSString).length)
        return inlineLinkCandidateRegex?.firstMatch(
            in: text,
            options: [],
            range: range
        ) != nil
    }

    private let timeLabel = UILabel()
    private let timeMaterialView = UIVisualEffectView(effect: nil)
    private let avatarView = NativeChatAvatarView()
    private let nameLabel = NativeInsetLabel()
    private let bubbleView = UIView()
    private let bubbleLayer = CAShapeLayer()
    private let bubbleGlassView = UIVisualEffectView(effect: nil)
    private let quoteContainer = UIView()
    private let quoteAccent = UIView()
    private let quoteGlyph = UIImageView()
    private let quoteSenderLabel = UILabel()
    private let quoteTextLabel = UILabel()
    private let quoteImageView = UIImageView()
    private let imageView = UIImageView()
    private let handwritingView = HandwritingPlaybackView()
    private let handwritingBadge = UIImageView()
    private let mediaShade = UIView()
    private let mediaGradient = CAGradientLayer()
    private let mediaMetaLabel = NativeInsetLabel()
    private let galleryDeckBacks = (0..<4).map { _ in UIView() }
    private let galleryCountIcon = UIImageView()
    private let liveBadge = UIView()
    private let liveBadgeIcon = UIImageView()
    private let liveBadgeLabel = UILabel()
    private let galleryViews = (0..<4).map { _ in UIImageView() }
    private let selectionGlowView = UIView()
    private let selectionView = UIImageView()
    private let selectionHitView = UIView()
    private var selectionAnimator: UIViewPropertyAnimator?
    private let replyHint = UIImageView()
    private let reactionBack = UIView()
    private let reactionLobeOuter = CAShapeLayer()
    private let reactionLobeInner = CAShapeLayer()
    private let reactionBurst = CAShapeLayer()
    private let reactionPill = UIView()
    private let reactionLabel = UILabel()
    private var reactionAnimationGeneration = 0
    private let iconView = UIImageView()
    private let groupInviteAvatarView = NativeChatAvatarView()
    private let groupInviteInviterAvatarView = UIImageView()
    private let cardFooter = UIView()
    private let cardFooterSeparator = UIView()
    private let cardFooterIcon = UIImageView()
    private let cardFooterSymbol = UIImageView()
    private let cardFooterLabel = UILabel()
    private let cardFooterAction = UILabel()
    private let cardFooterChevron = UIImageView()
    private let titleLabel = UILabel()
    private let chatRecordMetaLabel = UILabel()
    private let chatRecordPreviewSurface = UIView()
    private let bodyLabel = UILabel()
    private let bodyTextView = UITextView()
    private let detailLabel = NativeInsetLabel()
    private let playView = UIImageView()
    private let systemLabel = NativeInsetLabel()
    private let progressView = UIProgressView(progressViewStyle: .default)
    private let statusLabel = NativeInsetLabel()
    private let asrLabel = UILabel()

    private var model: NativeChatBubbleModel?
    var selectionID: String { model?.id ?? "" }
    private var arrivalEffectToken = UUID()
    private var arrivalEffectLayers: [CALayer] = []
    private var bodyTextCache: NSAttributedString?
    private var bodyTextCacheID = ""
    private var bodyTextCacheTitle = ""
    private var bodyTextCacheDark = false
    private var bodyTextCacheMine = false
    private var bodyTextCacheMentions = false
    private var bodyTextCachePrimary: UIColor?
    private var bodyTextCacheLink: UIColor?
    private var bodyTextCacheFont: UIFont?
    private var timeMaterialApplied = false
    private var timeMaterialHidden = false
    private var timeMaterialClear = false
    private var timeMaterialDark = false
    private var timeMaterialReduced = false
    private var timeMaterialBackdrop = false
    private var imageToken = UUID()
    private var quoteImageToken = UUID()
    private var galleryToken = UUID()
    private var galleryLayoutSignature = ""
    private var galleryPageIndex = 0
    private var galleryViewPaths = [String](
        repeating: "",
        count: 4
    )
    private var galleryViewTokens = (0..<4).map { _ in UUID() }
    private var footerIconToken = UUID()
    private var inviterAvatarToken = UUID()
    private var linkToken = UUID()
    private var mapToken = UUID()
    private var requestedImage = ""
    private var imageRetryTask: Task<Void, Never>?
    private var imageRetryCount = 0
    private var imageLoadInFlight = false
    private var bubbleShowsGlass = false
    private var onTap: ((String) -> Void)?
    private var onLongPress: ((String, CGRect, UIImage?) -> Void)?
    private var onAvatarTap: ((String) -> Void)?
    private var onAvatarDoubleTap: ((String) -> Void)?
    private var onOpenURL: ((URL) -> Void)?
    private var onOpenQuote: ((NativeChatQuoteModel) -> Void)?
    private var onSwipeReply: ((String) -> Void)?
    private var onDoubleTap: ((String) -> Void)?
    private lazy var swipeReply: UISwipeGestureRecognizer = {
        let gesture = UISwipeGestureRecognizer(
            target: self,
            action: #selector(handleSwipeReply)
        )
        gesture.direction = .right
        gesture.cancelsTouchesInView = true
        return gesture
    }()
    private lazy var gallerySwipeLeft: UISwipeGestureRecognizer = {
        let gesture = UISwipeGestureRecognizer(
            target: self,
            action: #selector(handleGallerySwipe(_:))
        )
        gesture.direction = .left
        gesture.cancelsTouchesInView = true
        return gesture
    }()
    private lazy var gallerySwipeRight: UISwipeGestureRecognizer = {
        let gesture = UISwipeGestureRecognizer(
            target: self,
            action: #selector(handleGallerySwipe(_:))
        )
        gesture.direction = .right
        gesture.cancelsTouchesInView = true
        return gesture
    }()
    private lazy var doubleTap: UITapGestureRecognizer = {
        let gesture = UITapGestureRecognizer(
            target: self,
            action: #selector(handleDoubleTap)
        )
        gesture.numberOfTapsRequired = 2
        gesture.cancelsTouchesInView = true
        return gesture
    }()

    override var isHighlighted: Bool {
        get { false }
        set { }
    }

    override var isSelected: Bool {
        get { false }
        set { }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundConfiguration = .clear()
        clipsToBounds = true
        contentView.clipsToBounds = true
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        timeLabel.font = Self.timeFont
        timeLabel.adjustsFontForContentSizeCategory = true
        timeLabel.textAlignment = .center
        timeLabel.numberOfLines = 1
        timeLabel.lineBreakMode = .byTruncatingTail
        timeLabel.minimumScaleFactor = 0.82
        timeLabel.layer.cornerCurve = .continuous
        timeLabel.clipsToBounds = true
        timeLabel.backgroundColor = .clear
        timeMaterialView.isUserInteractionEnabled = false
        timeMaterialView.clipsToBounds = true
        timeMaterialView.layer.cornerCurve = .continuous
        timeMaterialView.layer.borderWidth = 0.5

        nameLabel.font = ChatFeedMetrics.senderFont
        nameLabel.numberOfLines = 1
        nameLabel.lineBreakMode = .byTruncatingTail

        bubbleGlassView.isUserInteractionEnabled = false
        bubbleGlassView.isHidden = true
        bubbleGlassView.backgroundColor = .clear
        bubbleGlassView.contentView.backgroundColor = .clear
        bubbleGlassView.clipsToBounds = true
        bubbleView.addSubview(bubbleGlassView)
        bubbleView.layer.addSublayer(bubbleLayer)
        bubbleView.clipsToBounds = false
        quoteContainer.clipsToBounds = true
        quoteContainer.layer.cornerRadius = 12
        quoteContainer.layer.cornerCurve = .continuous
        quoteContainer.layer.borderWidth = 0.55
        quoteAccent.layer.cornerRadius = 1.1
        quoteAccent.layer.cornerCurve = .continuous
        quoteGlyph.image = UIImage(systemName: "text.quote")
        quoteGlyph.contentMode = .scaleAspectFit
        quoteGlyph.preferredSymbolConfiguration = UIImage.SymbolConfiguration(
            pointSize: 10,
            weight: .bold
        )
        quoteGlyph.isHidden = true
        quoteSenderLabel.font = ChatFeedMetrics.quoteSenderFont
        quoteSenderLabel.numberOfLines = 1
        quoteTextLabel.font = ChatFeedMetrics.quoteBodyFont
        quoteTextLabel.numberOfLines = 0
        quoteTextLabel.lineBreakMode = .byWordWrapping
        quoteImageView.contentMode = .scaleAspectFill
        quoteImageView.clipsToBounds = true
        quoteImageView.layer.cornerRadius = 9
        quoteImageView.layer.cornerCurve = .continuous
        quoteImageView.layer.borderWidth = 0.6
        quoteContainer.addSubview(quoteAccent)
        quoteContainer.addSubview(quoteGlyph)
        quoteContainer.addSubview(quoteSenderLabel)
        quoteContainer.addSubview(quoteTextLabel)
        quoteContainer.addSubview(quoteImageView)
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 18
        imageView.layer.cornerCurve = .continuous
        imageView.backgroundColor = .tertiarySystemFill
        handwritingView.isHidden = true
        handwritingView.layer.cornerRadius = 16
        handwritingView.layer.cornerCurve = .continuous
        handwritingBadge.image = UIImage(
            systemName: "arrow.counterclockwise.circle.fill"
        )
        handwritingBadge.tintColor = .white
        handwritingBadge.backgroundColor = UIColor.black
            .withAlphaComponent(0.42)
        handwritingBadge.layer.cornerRadius = 14
        handwritingBadge.layer.cornerCurve = .continuous
        handwritingBadge.clipsToBounds = true
        handwritingBadge.isHidden = true
        handwritingBadge.isUserInteractionEnabled = false
        galleryViews.forEach {
            $0.contentMode = .scaleAspectFill
            $0.clipsToBounds = true
            $0.layer.cornerRadius = ChatAlbumStackLayout.cornerRadius
            $0.layer.cornerCurve = .continuous
            $0.layer.borderWidth = 0.6
            $0.layer.borderColor = UIColor.white
                .withAlphaComponent(0.22).cgColor
            $0.backgroundColor = .tertiarySystemFill
            $0.isHidden = true
        }
        selectionView.contentMode = .scaleAspectFit
        selectionView.isHidden = true
        selectionGlowView.isUserInteractionEnabled = false
        selectionGlowView.backgroundColor = .clear
        selectionGlowView.alpha = 0
        selectionGlowView.layer.cornerCurve = .continuous
        selectionGlowView.layer.borderWidth = 0.5
        selectionGlowView.layer.borderColor = UIColor.systemBlue
            .withAlphaComponent(0.20).cgColor
        selectionGlowView.layer.shadowColor = UIColor.systemBlue.cgColor
        selectionGlowView.layer.shadowOpacity = 0.08
        selectionGlowView.layer.shadowRadius = 8
        selectionGlowView.layer.shadowOffset = .zero
        selectionHitView.backgroundColor = .clear
        selectionHitView.isHidden = true
        selectionHitView.isUserInteractionEnabled = false
        replyHint.image = UIImage(systemName: "arrowshape.turn.up.left.fill")
        replyHint.tintColor = UIColor(ChatTheme.link)
        replyHint.contentMode = .scaleAspectFit
        replyHint.alpha = 0
        replyHint.isUserInteractionEnabled = false
        reactionBack.isHidden = true
        reactionBack.isUserInteractionEnabled = false
        reactionBack.backgroundColor = .clear
        reactionBack.layer.shadowColor = UIColor.black.cgColor
        reactionBack.layer.shadowOpacity = 0.14
        reactionBack.layer.shadowRadius = 5
        reactionBack.layer.shadowOffset = CGSize(width: 0, height: 2)
        reactionLobeOuter.lineWidth = 0.75
        reactionLobeInner.lineWidth = 0.5
        reactionBurst.fillColor = UIColor.clear.cgColor
        reactionBurst.strokeColor = UIColor.white
            .withAlphaComponent(0.42).cgColor
        reactionBurst.lineWidth = 1.2
        reactionBurst.lineCap = .round
        reactionBack.layer.addSublayer(reactionLobeOuter)
        reactionBack.layer.addSublayer(reactionLobeInner)
        reactionBack.layer.addSublayer(reactionBurst)
        reactionPill.isHidden = true
        reactionPill.isUserInteractionEnabled = false
        reactionPill.backgroundColor = UIColor(hex: 0xF7F7FA)
        reactionPill.layer.cornerRadius = 16
        reactionPill.layer.cornerCurve = .continuous
        reactionPill.layer.borderWidth = 0.75
        reactionPill.layer.borderColor = UIColor.black
            .withAlphaComponent(0.07).cgColor
        reactionPill.layer.shadowColor = UIColor.black.cgColor
        reactionPill.layer.shadowOpacity = 0.16
        reactionPill.layer.shadowRadius = 5
        reactionPill.layer.shadowOffset = CGSize(width: 0, height: 2)
        reactionLabel.font = .systemFont(ofSize: 19.5)
        reactionLabel.textAlignment = .center
        reactionLabel.text = "❤️"
        reactionLabel.adjustsFontSizeToFitWidth = true
        reactionLabel.minimumScaleFactor = 0.72
        reactionPill.addSubview(reactionLabel)

        mediaShade.isUserInteractionEnabled = false
        mediaShade.clipsToBounds = true
        mediaShade.layer.cornerRadius = 18
        mediaShade.layer.cornerCurve = .continuous
        mediaGradient.colors = [
            UIColor.clear.cgColor,
            UIColor.black.withAlphaComponent(0.58).cgColor
        ]
        mediaGradient.startPoint = CGPoint(x: 0.5, y: 0.48)
        mediaGradient.endPoint = CGPoint(x: 0.5, y: 1)
        mediaShade.layer.addSublayer(mediaGradient)
        mediaMetaLabel.font = UIFontMetrics(forTextStyle: .caption1).scaledFont(
            for: .systemFont(ofSize: 11, weight: .semibold)
        )
        mediaMetaLabel.textColor = .white
        mediaMetaLabel.textAlignment = .center
        mediaMetaLabel.backgroundColor = UIColor.black.withAlphaComponent(0.34)
        mediaMetaLabel.layer.cornerRadius = 10
        mediaMetaLabel.layer.cornerCurve = .continuous
        mediaMetaLabel.layer.borderWidth = 0.5
        mediaMetaLabel.layer.borderColor = UIColor.white
            .withAlphaComponent(0.18).cgColor
        mediaMetaLabel.clipsToBounds = true
        galleryDeckBacks.enumerated().forEach { index, view in
            view.isUserInteractionEnabled = false
            view.isHidden = true
            view.clipsToBounds = false
            view.layer.cornerRadius = ChatAlbumStackLayout.cornerRadius
            view.layer.cornerCurve = .continuous
            view.layer.shadowColor = UIColor.black.cgColor
            view.layer.shadowOpacity = index == 0 ? 0.22 : 0.14
            view.layer.shadowRadius = index == 0 ? 7 : 4
            view.layer.shadowOffset = CGSize(
                width: 0,
                height: index == 0 ? 3 : 2
            )
            view.backgroundColor = UIColor(ChatMediaCardMetrics.photoSurface)
        }
        galleryCountIcon.image = UIImage(
            systemName: "photo.on.rectangle.angled"
        )
        galleryCountIcon.tintColor = .white
        galleryCountIcon.contentMode = .scaleAspectFit
        galleryCountIcon.isHidden = true
        liveBadge.backgroundColor = UIColor.black.withAlphaComponent(0.48)
        liveBadge.layer.cornerRadius = 10
        liveBadge.layer.cornerCurve = .continuous
        liveBadge.layer.borderWidth = 0.55
        liveBadge.layer.borderColor = UIColor.white
            .withAlphaComponent(0.20).cgColor
        liveBadge.isHidden = true
        liveBadgeIcon.image = UIImage(systemName: "livephoto")
        liveBadgeIcon.tintColor = .white
        liveBadgeIcon.contentMode = .scaleAspectFit
        liveBadgeLabel.text = "LIVE"
        liveBadgeLabel.font = UIFontMetrics(forTextStyle: .caption1).scaledFont(
            for: .systemFont(ofSize: 10, weight: .bold)
        )
        liveBadgeLabel.textColor = .white
        liveBadgeLabel.adjustsFontSizeToFitWidth = true
        liveBadgeLabel.minimumScaleFactor = 0.76
        liveBadge.addSubview(liveBadgeIcon)
        liveBadge.addSubview(liveBadgeLabel)

        iconView.contentMode = .scaleAspectFit
        iconView.tintColor = .white
        groupInviteAvatarView.isHidden = true
        groupInviteAvatarView.isUserInteractionEnabled = false
        groupInviteAvatarView.backgroundColor = .clear
        groupInviteInviterAvatarView.isHidden = true
        groupInviteInviterAvatarView.contentMode = .scaleAspectFill
        groupInviteInviterAvatarView.clipsToBounds = true
        groupInviteInviterAvatarView.layer.cornerRadius = 10
        groupInviteInviterAvatarView.layer.cornerCurve = .continuous
        groupInviteInviterAvatarView.layer.borderWidth = 2
        groupInviteInviterAvatarView.backgroundColor = UIColor(hex: 0xD1D7DB)
        cardFooter.backgroundColor = UIColor.tertiarySystemFill.withAlphaComponent(0.34)
        cardFooter.isHidden = true
        cardFooterSeparator.backgroundColor = UIColor.separator.withAlphaComponent(0.32)
        cardFooterIcon.contentMode = .scaleAspectFill
        cardFooterIcon.clipsToBounds = true
        cardFooterIcon.layer.cornerRadius = 5
        cardFooterIcon.layer.cornerCurve = .continuous
        cardFooterSymbol.contentMode = .scaleAspectFit
        cardFooterSymbol.tintColor = UIColor(ChatTheme.link)
        cardFooterLabel.font = UIFontMetrics(forTextStyle: .caption1).scaledFont(
            for: .systemFont(ofSize: 11.5, weight: .medium)
        )
        cardFooterLabel.textColor = UIColor(ChatTheme.secondary)
        cardFooterLabel.numberOfLines = 1
        cardFooterAction.font = UIFontMetrics(forTextStyle: .caption1).scaledFont(
            for: .systemFont(ofSize: 10.5, weight: .regular)
        )
        cardFooterAction.textColor = UIColor(ChatTheme.secondary)
        cardFooterAction.textAlignment = .right
        cardFooterAction.numberOfLines = 1
        cardFooterChevron.image = UIImage(systemName: "chevron.right")
        cardFooterChevron.tintColor = .quaternaryLabel
        cardFooterChevron.contentMode = .scaleAspectFit
        cardFooter.addSubview(cardFooterSeparator)
        cardFooter.addSubview(cardFooterIcon)
        cardFooter.addSubview(cardFooterSymbol)
        cardFooter.addSubview(cardFooterLabel)
        cardFooter.addSubview(cardFooterAction)
        cardFooter.addSubview(cardFooterChevron)
        titleLabel.font = ChatFeedMetrics.bodyFont
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0
        chatRecordMetaLabel.font = UIFontMetrics(forTextStyle: .caption1)
            .scaledFont(for: .systemFont(ofSize: 11.5, weight: .medium))
        chatRecordMetaLabel.adjustsFontForContentSizeCategory = true
        chatRecordMetaLabel.textColor = UIColor(ChatTheme.secondary)
        chatRecordMetaLabel.numberOfLines = 1
        chatRecordMetaLabel.lineBreakMode = .byTruncatingTail
        chatRecordMetaLabel.isHidden = true
        chatRecordPreviewSurface.isUserInteractionEnabled = false
        chatRecordPreviewSurface.layer.cornerRadius = 10
        chatRecordPreviewSurface.layer.cornerCurve = .continuous
        chatRecordPreviewSurface.layer.borderWidth = 0.5
        chatRecordPreviewSurface.isHidden = true
        bodyLabel.numberOfLines = 0
        bodyLabel.lineBreakMode = .byWordWrapping
        bodyLabel.backgroundColor = .clear
        bodyLabel.isOpaque = false
        bodyLabel.layer.isOpaque = false
        bodyLabel.isUserInteractionEnabled = false
        bodyLabel.isHidden = true
        bodyTextView.isEditable = false
        bodyTextView.isScrollEnabled = false
        bodyTextView.isSelectable = true
        bodyTextView.backgroundColor = .clear
        bodyTextView.isOpaque = false
        bodyTextView.layer.isOpaque = false
        bodyTextView.contentInsetAdjustmentBehavior = .never
        bodyTextView.textContainerInset = .zero
        bodyTextView.textContainer.lineFragmentPadding = 0
        bodyTextView.showsVerticalScrollIndicator = false
        bodyTextView.dataDetectorTypes = [.link]
        bodyTextView.delegate = self
        detailLabel.font = ChatFeedMetrics.detailFont
        detailLabel.adjustsFontForContentSizeCategory = true
        detailLabel.numberOfLines = 2

        playView.image = UIImage(systemName: "play.fill")
        playView.tintColor = .white
        playView.contentMode = .scaleAspectFit
        playView.backgroundColor = UIColor.black.withAlphaComponent(0.38)
        playView.layer.cornerRadius = 22
        playView.clipsToBounds = true

        systemLabel.font = .systemFont(ofSize: 12, weight: .medium)
        systemLabel.textAlignment = .center
        systemLabel.numberOfLines = 0
        systemLabel.lineBreakMode = .byWordWrapping
        progressView.trackTintColor = UIColor.white.withAlphaComponent(0.22)
        statusLabel.font = ChatFeedMetrics.statusFont
        statusLabel.textAlignment = .right
        statusLabel.numberOfLines = 2
        asrLabel.font = UIFontMetrics(forTextStyle: .footnote).scaledFont(
            for: .systemFont(ofSize: 12.5, weight: .regular)
        )
        asrLabel.numberOfLines = 3
        asrLabel.backgroundColor = .secondarySystemGroupedBackground
        asrLabel.layer.cornerRadius = 10
        asrLabel.layer.cornerCurve = .continuous
        asrLabel.clipsToBounds = true
        asrLabel.isHidden = true

        contentView.addSubview(timeMaterialView)
        contentView.addSubview(timeLabel)
        contentView.addSubview(avatarView)
        contentView.addSubview(nameLabel)
        contentView.addSubview(systemLabel)
        contentView.addSubview(selectionView)
        contentView.addSubview(replyHint)
        contentView.addSubview(selectionGlowView)
        contentView.addSubview(bubbleView)
        contentView.addSubview(asrLabel)
        contentView.addSubview(statusLabel)
        contentView.addSubview(reactionBack)
        contentView.addSubview(reactionPill)
        contentView.addSubview(selectionHitView)
        galleryDeckBacks.forEach { bubbleView.addSubview($0) }
        bubbleView.addSubview(imageView)
        bubbleView.addSubview(handwritingView)
        galleryViews.forEach { bubbleView.addSubview($0) }
        bubbleView.addSubview(quoteContainer)
        bubbleView.addSubview(mediaShade)
        bubbleView.addSubview(liveBadge)
        bubbleView.addSubview(iconView)
        bubbleView.addSubview(groupInviteAvatarView)
        bubbleView.addSubview(groupInviteInviterAvatarView)
        bubbleView.addSubview(cardFooter)
        bubbleView.addSubview(titleLabel)
        bubbleView.addSubview(chatRecordMetaLabel)
        bubbleView.addSubview(chatRecordPreviewSurface)
        bubbleView.addSubview(bodyLabel)
        bubbleView.addSubview(bodyTextView)
        bubbleView.addSubview(detailLabel)
        bubbleView.addSubview(playView)
        bubbleView.addSubview(mediaMetaLabel)
        bubbleView.addSubview(galleryCountIcon)
        bubbleView.addSubview(progressView)
        bubbleView.addSubview(handwritingBadge)

        // 拍一拍复用气泡层绘制胶囊底色，文字必须始终位于底色之上。
        // 多选控件继续压在最上层，保证选择态不会挡住勾选反馈。
        contentView.bringSubviewToFront(systemLabel)
        contentView.bringSubviewToFront(selectionView)
        contentView.bringSubviewToFront(selectionHitView)

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        bubbleView.addGestureRecognizer(tap)
        doubleTap.isEnabled = false
        bubbleView.addGestureRecognizer(doubleTap)
        tap.require(toFail: doubleTap)
        swipeReply.isEnabled = false
        bubbleView.addGestureRecognizer(swipeReply)
        gallerySwipeLeft.isEnabled = false
        gallerySwipeRight.isEnabled = false
        bubbleView.addGestureRecognizer(gallerySwipeLeft)
        bubbleView.addGestureRecognizer(gallerySwipeRight)
        let quoteTap = UITapGestureRecognizer(
            target: self,
            action: #selector(handleQuoteTap)
        )
        quoteTap.cancelsTouchesInView = true
        quoteContainer.addGestureRecognizer(quoteTap)
        tap.require(toFail: quoteTap)
        let hold = UILongPressGestureRecognizer(
            target: self,
            action: #selector(handleLongPress(_:))
        )
        hold.minimumPressDuration = 0.42
        bubbleView.addGestureRecognizer(hold)
        let textHold = UILongPressGestureRecognizer(
            target: self,
            action: #selector(handleLongPress(_:))
        )
        textHold.minimumPressDuration = 0.42
        bodyTextView.addGestureRecognizer(textHold)
        let systemTap = UITapGestureRecognizer(
            target: self,
            action: #selector(handleTap)
        )
        systemLabel.isUserInteractionEnabled = true
        systemLabel.addGestureRecognizer(systemTap)
        let systemHold = UILongPressGestureRecognizer(
            target: self,
            action: #selector(handleLongPress(_:))
        )
        systemHold.minimumPressDuration = 0.42
        systemLabel.addGestureRecognizer(systemHold)
        let avatarTap = UITapGestureRecognizer(
            target: self,
            action: #selector(handleAvatarTap)
        )
        avatarView.addGestureRecognizer(avatarTap)
        let avatarDoubleTap = UITapGestureRecognizer(
            target: self,
            action: #selector(handleAvatarDoubleTap)
        )
        avatarDoubleTap.numberOfTapsRequired = 2
        avatarView.addGestureRecognizer(avatarDoubleTap)
        avatarTap.require(toFail: avatarDoubleTap)
        let selectionTap = UITapGestureRecognizer(
            target: self,
            action: #selector(handleTap)
        )
        selectionTap.cancelsTouchesInView = true
        selectionHitView.addGestureRecognizer(selectionTap)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func avatarFrameInWindow() -> CGRect? {
        guard !avatarView.isHidden, avatarView.window != nil else { return nil }
        let frame = avatarView.convert(avatarView.bounds, to: nil)
        return frame.width > 1 && frame.height > 1 ? frame : nil
    }

    func bubbleFrameInWindow() -> CGRect? {
        guard !bubbleView.isHidden,
              bubbleView.alpha > 0.01,
              bubbleView.window != nil else { return nil }
        let frame = bubbleView.convert(bubbleView.bounds, to: nil)
        return frame.width > 1 && frame.height > 1 ? frame : nil
    }

    func setBubbleSendEffectVisibility(_ visible: Bool) {
        guard !bubbleView.isHidden else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        bubbleView.layer.removeAllAnimations()
        bubbleView.alpha = visible ? 1 : 0
        CATransaction.commit()
    }

    /// Authentic Messages scrolling keeps bubbles rigid on the scroll plane.
    /// Inertia, rubber-banding and the scroll-edge blur carry the motion;
    /// per-row scale or horizontal parallax makes the list feel unlike SMS.
    func applyScrollMotion(
        edgeProgress: CGFloat,
        verticalDirection: CGFloat,
        animated: Bool
    ) {
        _ = edgeProgress
        _ = verticalDirection
        _ = animated
        if contentView.transform != .identity
            || avatarView.transform != .identity {
            resetScrollMotion()
        }
    }

    func settleScrollMotion() {
        if contentView.transform != .identity
            || avatarView.transform != .identity {
            resetScrollMotion()
        }
    }

    func resetScrollMotion() {
        UIView.performWithoutAnimation {
            contentView.transform = .identity
            avatarView.transform = .identity
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        clearOutgoingArrivalEffect()
        contentView.alpha = 1
        contentView.transform = .identity
        avatarView.transform = .identity
        bubbleView.transform = .identity
        bubbleView.alpha = 1
        replyHint.alpha = 0
        reactionAnimationGeneration &+= 1
        reactionBack.isHidden = true
        reactionBack.transform = .identity
        reactionBack.alpha = 1
        reactionBack.layer.removeAllAnimations()
        reactionLobeOuter.removeAllAnimations()
        reactionLobeInner.removeAllAnimations()
        reactionBurst.removeAllAnimations()
        reactionBurst.isHidden = true
        reactionBurst.opacity = 0
        reactionPill.isHidden = true
        reactionPill.transform = .identity
        reactionPill.alpha = 1
        reactionPill.layer.removeAllAnimations()
        reactionLabel.transform = .identity
        reactionLabel.alpha = 1
        reactionLabel.layer.removeAllAnimations()
        bubbleView.layer.removeAllAnimations()
        model = nil
        imageToken = UUID()
        quoteImageToken = UUID()
        galleryToken = UUID()
        galleryViewPaths = galleryViewPaths.map { _ in "" }
        galleryViewTokens = galleryViewTokens.map { _ in UUID() }
        footerIconToken = UUID()
        inviterAvatarToken = UUID()
        linkToken = UUID()
        mapToken = UUID()
        requestedImage = ""
        imageRetryTask?.cancel()
        imageRetryTask = nil
        imageRetryCount = 0
        imageLoadInFlight = false
        imageView.image = nil
        handwritingView.clear()
        handwritingView.isHidden = true
        handwritingBadge.isHidden = true
        galleryViews.forEach {
            $0.image = nil
            $0.transform = .identity
            $0.isHidden = true
        }
        galleryDeckBacks.forEach {
            $0.transform = .identity
            $0.isHidden = true
            $0.layer.shadowPath = nil
        }
        groupInviteAvatarView.invalidate()
        groupInviteAvatarView.isHidden = true
        groupInviteInviterAvatarView.image = nil
        groupInviteInviterAvatarView.isHidden = true
        bodyLabel.attributedText = nil
        bodyTextView.attributedText = nil
        bodyTextCache = nil
        bodyTextCacheID = ""
        bodyTextCacheTitle = ""
        bodyTextCacheDark = false
        bodyTextCacheMine = false
        bodyTextCacheMentions = false
        bodyTextCachePrimary = nil
        bodyTextCacheLink = nil
        bodyTextCacheFont = nil
        onTap = nil
        onLongPress = nil
        onAvatarTap = nil
        onAvatarDoubleTap = nil
        onOpenURL = nil
        onOpenQuote = nil
        onSwipeReply = nil
        onDoubleTap = nil
        avatarView.invalidate()
    }

    private func clearOutgoingArrivalEffect() {
        arrivalEffectToken = UUID()
        arrivalEffectLayers.forEach { $0.removeFromSuperlayer() }
        arrivalEffectLayers.removeAll(keepingCapacity: true)
    }

    /// Signature outgoing arrival: the bubble lifts in from the trailing
    /// composer edge, while a single cold-white sheen crosses text bubbles
    /// and a small warm star ignites at the upper trailing shoulder.
    /// Everything is one-shot Core Animation and is torn down after settle.
    func playOutgoingOrbitArrival() {
        guard model?.mine == true,
              !UIAccessibility.isReduceMotionEnabled,
              bubbleView.bounds.width > 4,
              bubbleView.bounds.height > 4 else { return }
        clearOutgoingArrivalEffect()
        bubbleView.layer.removeAllAnimations()
        bubbleView.transform = CGAffineTransform(
            translationX: 5,
            y: 7
        ).scaledBy(x: 0.93, y: 0.88)
        /* 发送只做位移回弹，不再把气泡和文字从透明淡入。 */
        bubbleView.alpha = 1
        UIView.animate(
            withDuration: 0.50,
            delay: 0,
            usingSpringWithDamping: 0.80,
            initialSpringVelocity: 0.30,
            options: [
                .allowUserInteraction,
                .beginFromCurrentState,
                .curveEaseOut
            ]
        ) {
            self.bubbleView.transform = .identity
        }

        guard model?.style == .text else { return }
        let bounds = bubbleView.bounds
        let token = UUID()
        arrivalEffectToken = token

        if let bubblePath = bubbleLayer.path {
            let sweep = CAGradientLayer()
            sweep.frame = bounds
            sweep.startPoint = CGPoint(x: 0, y: 0.18)
            sweep.endPoint = CGPoint(x: 1, y: 0.82)
            let sheen = UIColor(
                red: 0.95,
                green: 0.99,
                blue: 1.0,
                alpha: 1
            )
            let ice = UIColor(
                red: 0.78,
                green: 0.91,
                blue: 1.0,
                alpha: 1
            )
            sweep.colors = [
                UIColor.clear.cgColor,
                ice.withAlphaComponent(0.11).cgColor,
                sheen.withAlphaComponent(0.34).cgColor,
                ice.withAlphaComponent(0.11).cgColor,
                UIColor.clear.cgColor
            ]
            sweep.locations = [
                NSNumber(value: -0.72),
                NSNumber(value: -0.58),
                NSNumber(value: -0.45),
                NSNumber(value: -0.32),
                NSNumber(value: -0.18)
            ]
            sweep.opacity = 0
            sweep.zPosition = 40
            let mask = CAShapeLayer()
            mask.frame = sweep.bounds
            mask.path = bubblePath
            mask.fillColor = UIColor.black.cgColor
            sweep.mask = mask
            bubbleView.layer.addSublayer(sweep)
            arrivalEffectLayers.append(sweep)

            let slide = CAKeyframeAnimation(keyPath: "locations")
            slide.values = [
                [
                    NSNumber(value: -0.72),
                    NSNumber(value: -0.58),
                    NSNumber(value: -0.45),
                    NSNumber(value: -0.32),
                    NSNumber(value: -0.18)
                ],
                [
                    NSNumber(value: 0.36),
                    NSNumber(value: 0.50),
                    NSNumber(value: 0.63),
                    NSNumber(value: 0.76),
                    NSNumber(value: 0.90)
                ],
                [
                    NSNumber(value: 1.08),
                    NSNumber(value: 1.22),
                    NSNumber(value: 1.35),
                    NSNumber(value: 1.48),
                    NSNumber(value: 1.62)
                ]
            ]
            slide.keyTimes = [0, 0.58, 1]
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 0.72, 0]
            fade.keyTimes = [0, 0.18, 0.72, 1]
            let group = CAAnimationGroup()
            group.animations = [slide, fade]
            group.beginTime = CACurrentMediaTime() + 0.02
            group.duration = 0.52
            group.timingFunction = CAMediaTimingFunction(
                controlPoints: 0.22, 0.61, 0.36, 1.0
            )
            sweep.add(group, forKey: "chat.send.orbit.sheen")
        }

        let star = makeOrbitSpark(
            side: 20,
            outer: 7.2,
            waist: 0.18,
            color: UIColor(red: 1.0, green: 0.95, blue: 0.86, alpha: 1),
            glow: 3.0
        )
        let origin = CGPoint(
            x: max(star.bounds.width * 0.5, bounds.maxX - 9),
            y: min(bounds.maxY - 5, 10)
        )
        star.position = origin
        bubbleView.layer.addSublayer(star)
        arrivalEffectLayers.append(star)

        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.10, 1.08, 0.92, 0.08]
        scale.keyTimes = [0, 0.34, 0.68, 1]
        let starFade = CAKeyframeAnimation(keyPath: "opacity")
        starFade.values = [0, 1.0, 0.82, 0]
        starFade.keyTimes = [0, 0.24, 0.68, 1]
        let drift = CAKeyframeAnimation(keyPath: "position")
        drift.values = [
            NSValue(cgPoint: origin),
            NSValue(cgPoint: CGPoint(x: origin.x + 0.8, y: origin.y - 1.8)),
            NSValue(cgPoint: CGPoint(x: origin.x + 1.8, y: origin.y - 3.6))
        ]
        drift.keyTimes = [0, 0.55, 1]
        let starGroup = CAAnimationGroup()
        starGroup.animations = [scale, starFade, drift]
        starGroup.beginTime = CACurrentMediaTime() + 0.14
        starGroup.duration = 0.42
        starGroup.timingFunction = CAMediaTimingFunction(name: .easeOut)
        star.add(starGroup, forKey: "chat.send.orbit.star")

        let micro = makeOrbitSpark(
            side: 10,
            outer: 3.4,
            waist: 0.20,
            color: UIColor(red: 0.86, green: 0.95, blue: 1.0, alpha: 1),
            glow: 2.0
        )
        let microOrigin = CGPoint(
            x: min(bounds.maxX - 4, origin.x - 9),
            y: min(bounds.maxY - 4, origin.y + 7)
        )
        micro.position = microOrigin
        bubbleView.layer.addSublayer(micro)
        arrivalEffectLayers.append(micro)

        let microScale = CAKeyframeAnimation(keyPath: "transform.scale")
        microScale.values = [0.10, 0.92, 0.10]
        microScale.keyTimes = [0, 0.42, 1]
        let microFade = CAKeyframeAnimation(keyPath: "opacity")
        microFade.values = [0, 0.86, 0]
        microFade.keyTimes = [0, 0.30, 1]
        let microGroup = CAAnimationGroup()
        microGroup.animations = [microScale, microFade]
        microGroup.beginTime = CACurrentMediaTime() + 0.24
        microGroup.duration = 0.32
        microGroup.timingFunction = CAMediaTimingFunction(name: .easeOut)
        micro.add(microGroup, forKey: "chat.send.orbit.star.glint")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.76) {
            [weak self] in
            guard let self, self.arrivalEffectToken == token else { return }
            self.clearOutgoingArrivalEffect()
        }
    }

    private func makeOrbitSpark(
        side: CGFloat,
        outer: CGFloat,
        waist: CGFloat,
        color: UIColor,
        glow: CGFloat
    ) -> CAShapeLayer {
        let layer = CAShapeLayer()
        layer.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        let center = CGPoint(x: side / 2, y: side / 2)
        layer.path = Self.orbitSparkPath(
            center: center,
            outer: outer,
            waist: waist
        ).cgPath
        layer.fillColor = color.cgColor
        layer.shadowColor = color.cgColor
        layer.shadowOpacity = 0.50
        layer.shadowRadius = glow
        layer.shadowOffset = .zero
        layer.opacity = 0
        layer.zPosition = 41
        return layer
    }

    private static func orbitSparkPath(
        center: CGPoint,
        outer: CGFloat,
        waist: CGFloat
    ) -> UIBezierPath {
        let path = UIBezierPath()
        let pull = outer * waist
        let top = CGPoint(x: center.x, y: center.y - outer)
        let right = CGPoint(x: center.x + outer, y: center.y)
        let bottom = CGPoint(x: center.x, y: center.y + outer)
        let left = CGPoint(x: center.x - outer, y: center.y)
        path.move(to: top)
        path.addQuadCurve(
            to: right,
            controlPoint: CGPoint(x: center.x + pull, y: center.y - pull)
        )
        path.addQuadCurve(
            to: bottom,
            controlPoint: CGPoint(x: center.x + pull, y: center.y + pull)
        )
        path.addQuadCurve(
            to: left,
            controlPoint: CGPoint(x: center.x - pull, y: center.y + pull)
        )
        path.addQuadCurve(
            to: top,
            controlPoint: CGPoint(x: center.x - pull, y: center.y - pull)
        )
        path.close()
        return path
    }

    @discardableResult
    func playRecallAnimation() -> Bool {
        guard !UIAccessibility.isReduceMotionEnabled,
              let model,
              model.style != .system,
              let window = self.window,
              bubbleView.bounds.width > 4,
              bubbleView.bounds.height > 4 else { return false }
        bubbleView.layoutIfNeeded()
        guard let snapshot = bubbleView.snapshotView(
            afterScreenUpdates: false
        ) else { return false }
        let frame = bubbleView.convert(bubbleView.bounds, to: window)
        let particleTint: UIColor
        if model.style == .text, !ChatTheme.usesClearGlass {
            particleTint = UIColor(
                model.mine ? ChatTheme.mineInk : ChatTheme.ink
            ).resolvedColor(with: traitCollection)
        } else {
            particleTint = UIColor.label.resolvedColor(
                with: traitCollection
            )
        }
        let effect = NativeChatRecallEffectView(
            frame: frame,
            snapshot: snapshot,
            particleTint: particleTint,
            retractTowardTrailing: model.mine
        )
        window.addSubview(effect)
        effect.play()
        return true
    }

    @discardableResult
    func playDeleteAnimation() -> Bool {
        guard !UIAccessibility.isReduceMotionEnabled,
              let model,
              let window = self.window,
              contentView.bounds.width > 4,
              contentView.bounds.height > 4 else { return false }
        contentView.layoutIfNeeded()
        guard let snapshot = contentView.snapshotView(
            afterScreenUpdates: false
        ) else { return false }

        let frame = contentView.convert(contentView.bounds, to: window)
        let particleTint: UIColor
        if model.style == .text, !ChatTheme.usesClearGlass {
            particleTint = UIColor(
                model.mine ? ChatTheme.mineInk : ChatTheme.ink
            ).resolvedColor(with: traitCollection)
        } else {
            particleTint = UIColor.label.resolvedColor(
                with: traitCollection
            )
        }

        let effect = NativeChatDeleteEffectView(
            frame: frame,
            snapshot: snapshot,
            particleTint: particleTint,
            driftTowardTrailing: model.mine
        )
        window.addSubview(effect)
        effect.play()
        contentView.alpha = 0

        // The data source removes the row while the window-level mist is still
        // finishing. Restore alpha defensively so a delayed update or unusual
        // reuse can never leave an invisible recycled cell behind.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.46) {
            [weak self] in
            self?.contentView.alpha = 1
        }
        return true
    }

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.preferredContentSizeCategory
            != traitCollection.preferredContentSizeCategory {
            timeLabel.font = Self.timeFont
            nameLabel.font = ChatFeedMetrics.senderFont
            quoteSenderLabel.font = ChatFeedMetrics.quoteSenderFont
            quoteTextLabel.font = ChatFeedMetrics.quoteBodyFont
            titleLabel.font = ChatFeedMetrics.bodyFont
            detailLabel.font = ChatFeedMetrics.detailFont
            bodyTextCache = nil
            bodyTextCacheID = ""
            setNeedsLayout()
        }
        if previousTraitCollection?.userInterfaceStyle
            != traitCollection.userInterfaceStyle {
            let materialDark = ChatTheme.usesClearGlass
                ? false
                : (model?.usesLightSystemInk
                    ?? (traitCollection.userInterfaceStyle == .dark))
            applyTimeMaterial(
                dark: materialDark
            )
            setNeedsLayout()
        }
    }

    func configure(
        _ model: NativeChatBubbleModel,
        dark: Bool,
        onTap: @escaping (String) -> Void,
        onLongPress: @escaping (String, CGRect, UIImage?) -> Void,
        onAvatarTap: @escaping (String) -> Void,
        onAvatarDoubleTap: @escaping (String) -> Void,
        onOpenURL: @escaping (URL) -> Void,
        onOpenQuote: @escaping (NativeChatQuoteModel) -> Void,
        onSwipeReply: @escaping (String) -> Void,
        onDoubleTap: @escaping (String) -> Void
    ) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        self.model = model
        let clearGlass = ChatTheme.usesClearGlass
        let systemLight = !clearGlass && model.usesLightSystemInk
        let adaptivePrimary = clearGlass
            ? UIColor(hex: 0x0A0B0C)
            : (systemLight
                ? UIColor.white.withAlphaComponent(0.98)
                : UIColor(hex: 0x17191C))
        let adaptiveSecondary = clearGlass
            ? UIColor(hex: 0x111315).withAlphaComponent(0.58)
            : (systemLight
                ? UIColor.white.withAlphaComponent(0.90)
                : UIColor(hex: 0x363C43))
        let adaptiveBackdrop = systemLight
            ? UIColor.black.withAlphaComponent(0.58)
            : UIColor.white.withAlphaComponent(0.82)
        let usesBackdrop = !clearGlass && model.usesWallpaperBackdrop
        let layoutSpacer = model.isLayoutSpacer
        let isGallery = model.style == .media
            && model.galleryPaths.count > 1
            && !model.sticker
        let gallerySignature = isGallery
            ? model.galleryPaths.joined(separator: "\u{1F}")
            : ""
        if gallerySignature != galleryLayoutSignature {
            galleryLayoutSignature = gallerySignature
            galleryPageIndex = 0
            galleryToken = UUID()
            galleryViewPaths = galleryViewPaths.map { _ in "" }
            galleryViewTokens = galleryViewTokens.map { _ in UUID() }
        }
        linkToken = UUID()
        mapToken = UUID()
        self.onTap = onTap
        self.onLongPress = onLongPress
        self.onAvatarTap = onAvatarTap
        self.onAvatarDoubleTap = onAvatarDoubleTap
        self.onOpenURL = onOpenURL
        self.onOpenQuote = onOpenQuote
        self.onSwipeReply = onSwipeReply
        self.onDoubleTap = onDoubleTap
        overrideUserInterfaceStyle = dark ? .dark : .light
        contentView.overrideUserInterfaceStyle = dark ? .dark : .light
        iconView.layer.shadowOpacity = 0
        iconView.layer.shadowRadius = 0

        timeLabel.text = model.timeText
        timeLabel.isHidden = model.timeText.isEmpty
        timeMaterialView.isHidden = timeLabel.isHidden
        timeLabel.textColor = adaptiveSecondary
        timeLabel.backgroundColor = .clear
        applyTimeMaterial(dark: clearGlass ? false : systemLight)

        nameLabel.text = model.showsSenderName ? model.senderName : ""
        nameLabel.isHidden = model.senderName.isEmpty || !model.showsSenderName
        nameLabel.textColor = usesBackdrop ? adaptivePrimary : adaptiveSecondary
        nameLabel.backgroundColor = usesBackdrop ? adaptiveBackdrop : .clear
        nameLabel.contentInsets = usesBackdrop
            ? UIEdgeInsets(top: 1, left: 6, bottom: 1, right: 6)
            : .zero
        nameLabel.layer.cornerRadius = 6
        nameLabel.layer.cornerCurve = .continuous
        nameLabel.clipsToBounds = usesBackdrop
        nameLabel.layer.shadowColor = UIColor.black.cgColor
        nameLabel.layer.shadowOpacity = 0
        nameLabel.layer.shadowRadius = 0
        nameLabel.layer.shadowOffset = .zero

        avatarView.configure(
            paths: [model.avatarPath],
            chatId: model.senderId,
            memberIds: [],
            group: false,
            online: false,
            listening: false,
            mood: "",
            name: model.senderName
        )
        avatarView.isAccessibilityElement = !model.senderName.isEmpty
        avatarView.accessibilityLabel = model.senderName
        avatarView.accessibilityTraits = .button
        let isPat = model.style == .pat
        systemLabel.layer.zPosition = isPat ? 2 : 0
        bubbleView.layer.zPosition = 0
        systemLabel.backgroundColor = .clear
        if usesBackdrop && model.style == .system && !layoutSpacer {
            systemLabel.backgroundColor = adaptiveBackdrop
        }
        systemLabel.contentInsets = usesBackdrop
            && model.style == .system
            && !layoutSpacer
            ? UIEdgeInsets(top: 5, left: 8, bottom: 5, right: 8)
            : .zero
        systemLabel.layer.cornerRadius = 10
        systemLabel.layer.cornerCurve = .continuous
        systemLabel.clipsToBounds = usesBackdrop
            && model.style == .system
            && !layoutSpacer
        systemLabel.isOpaque = false
        avatarView.isHidden = model.style == .system || isPat

        let systemCard = model.style == .file || model.style == .card
        let primary = systemCard
            ? (clearGlass ? UIColor(hex: 0x0A0B0C) : UIColor.label)
            : (clearGlass
                ? UIColor(hex: 0x0A0B0C)
                : (model.mine
                    ? UIColor(ChatTheme.mineInk)
                    : UIColor(ChatTheme.ink)))
        let secondary = systemCard
            ? (clearGlass
                ? UIColor(hex: 0x111315).withAlphaComponent(0.58)
                : UIColor(ChatTheme.secondary))
            : (clearGlass
                ? UIColor(hex: 0x111315).withAlphaComponent(0.58)
                : (model.mine
                    ? UIColor(ChatTheme.secondaryOnMine)
                    : UIColor(ChatTheme.secondary)))
        titleLabel.textColor = primary
        detailLabel.textColor = secondary
        systemLabel.textColor = usesBackdrop ? adaptivePrimary : adaptiveSecondary

        bubbleView.isHidden = model.style == .system || isPat
        applyBubbleGlass(
            clearGlass: clearGlass,
            style: model.style,
            sticker: model.sticker
        )
        systemLabel.isHidden = layoutSpacer
            || (model.style != .system && !isPat)
        systemLabel.isAccessibilityElement = !layoutSpacer
            && model.style == .system
        systemLabel.text = model.title
        if model.style == .system || isPat {
            systemLabel.attributedText = Self.nativeSystemText(
                model.title,
                pat: isPat,
                background: clearGlass ? .white : .clear,
                usesLightSystemInk: model.usesLightSystemInk,
                wallpaperBackdrop: usesBackdrop
            )
        }
        imageView.isHidden = true
        handwritingView.clear()
        handwritingView.isHidden = true
        handwritingBadge.isHidden = true
        imageView.layer.cornerRadius = 0
        imageView.layer.cornerCurve = .circular
        imageView.backgroundColor = .clear
        imageView.layer.borderWidth = 0
        galleryDeckBacks.forEach {
            $0.isHidden = true
            $0.transform = .identity
        }
        galleryViews.forEach {
            $0.isHidden = true
            $0.transform = .identity
        }
        quoteContainer.isHidden = true
        mediaShade.isHidden = true
        mediaMetaLabel.isHidden = true
        iconView.isHidden = true
        iconView.backgroundColor = .clear
        iconView.layer.cornerRadius = 0
        iconView.layer.borderWidth = 0
        iconView.layer.borderColor = UIColor.clear.cgColor
        groupInviteAvatarView.isHidden = true
        groupInviteAvatarView.invalidate()
        inviterAvatarToken = UUID()
        groupInviteInviterAvatarView.image = nil
        groupInviteInviterAvatarView.isHidden = true
        cardFooter.isHidden = true
        cardFooter.backgroundColor = UIColor.tertiarySystemFill
            .withAlphaComponent(0.34)
        cardFooterIcon.isHidden = true
        cardFooterSymbol.isHidden = true
        cardFooterChevron.isHidden = false
        cardFooterChevron.tintColor = .quaternaryLabel
        cardFooterSymbol.tintColor = model.groupInvite == nil
            ? UIColor(ChatTheme.link)
            : UIColor(GroupInviteVisual.accent)
        cardFooterAction.backgroundColor = .clear
        cardFooterAction.font = UIFontMetrics(forTextStyle: .caption1)
            .scaledFont(for: .systemFont(ofSize: 10.5, weight: .regular))
        cardFooterAction.layer.cornerRadius = 0
        cardFooterAction.clipsToBounds = false
        cardFooterAction.textAlignment = .right
        cardFooterAction.textColor = model.groupInvite == nil
            ? UIColor(ChatTheme.secondary)
            : UIColor(GroupInviteVisual.accentDeep)
        chatRecordMetaLabel.isHidden = true
        chatRecordMetaLabel.text = nil
        chatRecordMetaLabel.attributedText = nil
        chatRecordPreviewSurface.isHidden = true
        chatRecordPreviewSurface.backgroundColor = .clear
        chatRecordPreviewSurface.layer.borderColor = UIColor.clear.cgColor
        detailLabel.contentInsets = .zero
        detailLabel.backgroundColor = .clear
        detailLabel.layer.cornerRadius = 0
        detailLabel.layer.borderWidth = 0
        detailLabel.layer.borderColor = UIColor.clear.cgColor
        detailLabel.clipsToBounds = false
        liveBadge.isHidden = true
        titleLabel.isHidden = model.style == .system || isPat
        bodyLabel.isHidden = true
        bodyTextView.isHidden = true
        detailLabel.isHidden = true
        playView.isHidden = true
        progressView.isHidden = true
        selectionView.isHidden = !model.selectionMode
        selectionView.image = selectionImage(selected: model.selected)
        selectionView.transform = .identity
        selectionGlowView.transform = .identity
        selectionGlowView.backgroundColor = dark
            ? UIColor.systemBlue.withAlphaComponent(0.18)
            : UIColor.systemBlue.withAlphaComponent(0.10)
        selectionGlowView.layer.borderColor = dark
            ? UIColor.white.withAlphaComponent(0.10).cgColor
            : UIColor.systemBlue.withAlphaComponent(0.18).cgColor
        selectionGlowView.layer.shadowOpacity = dark ? 0.16 : 0.08
        selectionGlowView.alpha = model.selectionMode && model.selected
            ? 1
            : 0
        let selectionDim: CGFloat = model.selectionMode && !model.selected
            ? 0.84
            : 1
        bubbleView.alpha = selectionDim
        avatarView.alpha = selectionDim
        systemLabel.alpha = selectionDim
        nameLabel.alpha = selectionDim
        selectionHitView.isHidden = !model.selectionMode
        selectionHitView.isUserInteractionEnabled = model.selectionMode
        selectionHitView.accessibilityElementsHidden = !model.selectionMode
        swipeReply.isEnabled = model.canReply
            && !model.selectionMode
            && !isGallery
        gallerySwipeLeft.isEnabled = isGallery && !model.selectionMode
        gallerySwipeRight.isEnabled = isGallery && !model.selectionMode
        doubleTap.isEnabled = model.canReply && !model.selectionMode
            && model.style == .text
        bubbleView.transform = .identity
        replyHint.alpha = 0
        let hasReaction = !model.reaction.isEmpty
        reactionBack.isHidden = !hasReaction
        reactionBack.alpha = 1
        reactionPill.isHidden = !hasReaction
        reactionPill.alpha = 1
        reactionLabel.text = model.reaction
        reactionLabel.alpha = 1
        reactionLabel.transform = .identity
        reactionBurst.isHidden = true
        reactionBurst.opacity = 0
        applyReactionAppearance(dark: dark)
        statusLabel.text = model.failed
            ? (model.failureText.isEmpty ? Tr("发送失败 · 长按重试") : model.failureText)
            : model.deliveryText
        statusLabel.textColor = model.failed
            ? .systemRed
            : (usesBackdrop ? adaptivePrimary : adaptiveSecondary)
        let statusBackdrop = usesBackdrop && !model.failed
        statusLabel.backgroundColor = statusBackdrop ? adaptiveBackdrop : .clear
        statusLabel.contentInsets = statusBackdrop
            ? UIEdgeInsets(top: 0, left: 5, bottom: 0, right: 5)
            : .zero
        statusLabel.layer.cornerRadius = 5
        statusLabel.layer.cornerCurve = .continuous
        statusLabel.clipsToBounds = statusBackdrop
        statusLabel.isHidden = statusLabel.text?.isEmpty != false
        asrLabel.text = model.asrBusy
            ? Tr("正在识别…")
            : model.asrText
        asrLabel.textColor = clearGlass
            ? (model.asrBusy
                ? UIColor(hex: 0x111315).withAlphaComponent(0.58)
                : UIColor(hex: 0x0A0B0C))
            : (model.asrBusy ? adaptiveSecondary : adaptivePrimary)
        asrLabel.backgroundColor = clearGlass
            ? .secondarySystemGroupedBackground
            : (systemLight
                ? UIColor.black.withAlphaComponent(0.58)
                : UIColor.white.withAlphaComponent(0.84))
        asrLabel.isHidden = asrLabel.text?.isEmpty != false
        imageView.contentMode = model.sticker ? .scaleAspectFit : .scaleAspectFill
        imageView.layer.cornerRadius = model.sticker ? 0 : 12
        imageView.backgroundColor = model.sticker ? .clear : .tertiarySystemFill
        bubbleView.layer.shadowColor = UIColor.black.cgColor
        bubbleView.layer.shadowOpacity = 0
        bubbleView.layer.shadowRadius = 0
        bubbleView.layer.shadowOffset = .zero

        if model.style == .system {
            accessibilityLabel = model.title
            setNeedsLayout()
            return
        }

        titleLabel.text = model.title
        detailLabel.attributedText = nil
        detailLabel.text = model.detail
        titleLabel.font = ChatFeedMetrics.bodyFont
        titleLabel.numberOfLines = 0
        detailLabel.font = ChatFeedMetrics.detailFont
        detailLabel.numberOfLines = 2
        switch model.style {
        case .text:
            titleLabel.isHidden = true
            let bubbleColor = UIColor(
                model.mine ? ChatTheme.bubbleMine : ChatTheme.bubbleOther
            ).resolvedColor(with: traitCollection)
            let linkInk = ChatTheme.usesClearGlass
                ? UIColor(hex: 0x0A0B0C)
                : AdaptiveLinkColor.best(on: bubbleColor)
            let usesLinkTextView = Self.hasInlineLinkCandidate(model.title)
            bodyTextView.dataDetectorTypes = usesLinkTextView ? [.link] : []
            let bodyFont = ChatFeedMetrics.bodyFont
            let bodyCacheMatches = bodyTextCache != nil
                && bodyTextCacheID == model.id
                && bodyTextCacheTitle == model.title
                && bodyTextCacheDark == dark
                && bodyTextCacheMine == model.mine
                && bodyTextCacheMentions == model.mentionsCurrentUser
                && bodyTextCachePrimary?.isEqual(primary) == true
                && bodyTextCacheLink?.isEqual(linkInk) == true
                && bodyTextCacheFont?.isEqual(bodyFont) == true
            let attributed: NSAttributedString
            if bodyCacheMatches, let cached = bodyTextCache {
                attributed = cached
            } else {
                attributed = nativeBodyText(
                    model,
                    color: primary,
                    linkColor: linkInk
                )
                bodyTextCache = attributed
                bodyTextCacheID = model.id
                bodyTextCacheTitle = model.title
                bodyTextCacheDark = dark
                bodyTextCacheMine = model.mine
                bodyTextCacheMentions = model.mentionsCurrentUser
                bodyTextCachePrimary = primary
                bodyTextCacheLink = linkInk
                bodyTextCacheFont = bodyFont
            }
            bodyLabel.isHidden = usesLinkTextView
            bodyTextView.isHidden = !usesLinkTextView
            if !bodyCacheMatches {
                if usesLinkTextView {
                    bodyTextView.attributedText = attributed
                    bodyTextView.linkTextAttributes = [
                        .foregroundColor: linkInk,
                        .underlineStyle: NSUnderlineStyle.single.rawValue
                    ]
                } else {
                    bodyLabel.attributedText = attributed
                }
            }
            if let quote = model.quote {
                quoteContainer.isHidden = false
                quoteContainer.backgroundColor = ChatTheme.usesClearGlass
                    ? UIColor.label.withAlphaComponent(0.055)
                    : (model.mine
                        ? UIColor.white.withAlphaComponent(0.13)
                        : UIColor.tertiarySystemFill)
                quoteContainer.layer.borderColor = (
                    ChatTheme.usesClearGlass
                        ? UIColor.label.withAlphaComponent(0.07)
                        : (model.mine
                            ? UIColor.white.withAlphaComponent(0.16)
                            : UIColor.separator.withAlphaComponent(0.14))
                ).cgColor
                quoteAccent.backgroundColor = ChatTheme.usesClearGlass
                    ? UIColor.label.withAlphaComponent(0.30)
                    : (model.mentionsCurrentUser
                    ? UIColor(ChatTheme.mentionMeOnMine)
                    : (model.mine
                        ? UIColor.white.withAlphaComponent(0.60)
                        : UIColor(ChatTheme.link).withAlphaComponent(0.84)))
                quoteSenderLabel.text = quote.sender.isEmpty
                    ? Tr("引用")
                    : quote.sender
                quoteSenderLabel.textColor = ChatTheme.usesClearGlass
                    ? UIColor(hex: 0x0A0B0C)
                    : (model.mine
                        ? UIColor(ChatTheme.mineInk)
                        : UIColor(ChatTheme.link))
                quoteTextLabel.text = quote.summary.isEmpty
                    ? Tr("[引用]")
                    : quote.summary
                quoteTextLabel.textColor = ChatTheme.usesClearGlass
                    ? UIColor(hex: 0x111315).withAlphaComponent(0.58)
                    : (model.mine
                        ? UIColor(ChatTheme.secondaryOnMine)
                        : UIColor(ChatTheme.secondary))
                quoteImageView.isHidden = quote.thumbPath.isEmpty
                quoteImageView.layer.borderColor = (
                    ChatTheme.usesClearGlass
                        ? UIColor.label.withAlphaComponent(0.08)
                        : (model.mine
                            ? UIColor.white.withAlphaComponent(0.24)
                            : UIColor.separator.withAlphaComponent(0.16))
                ).cgColor
                quoteContainer.accessibilityLabel = [
                    quote.sender.isEmpty ? Tr("引用") : quote.sender,
                    quote.summary.isEmpty ? Tr("[引用]") : quote.summary
                ].joined(separator: "，")
                if !quote.thumbPath.isEmpty {
                    loadQuoteImage(quote.thumbPath)
                }
            }
        case .system:
            break
        case .pat:
            systemLabel.text = model.title
        case .media:
            let gallery = model.galleryPaths.count > 1
                && !model.sticker
            let hasHandwriting = model.handwriting != nil
            let visibleCount = ChatAlbumStackLayout.visibleCount(
                for: model.galleryPaths.count
            )
            imageView.isHidden = gallery || hasHandwriting
            galleryViews.enumerated().forEach { index, view in
                view.transform = .identity
                view.isHidden = !gallery || index >= visibleCount
                if !gallery || index >= visibleCount {
                    view.image = nil
                    galleryViewPaths[index] = ""
                }
            }
            galleryDeckBacks.enumerated().forEach { index, view in
                view.transform = .identity
                view.isHidden = !gallery || index >= visibleCount
            }
            galleryCountIcon.isHidden = !gallery
            mediaShade.isHidden = model.sticker
                || gallery
                || hasHandwriting
            mediaMetaLabel.isHidden = model.sticker
                || hasHandwriting
                || (!gallery && model.detail.isEmpty)
        mediaMetaLabel.text = gallery
            ? "\(model.galleryPaths.count)"
            : model.detail
        mediaMetaLabel.contentInsets = gallery
            ? UIEdgeInsets(top: 0, left: 23, bottom: 0, right: 7)
            : .zero
            if let handwriting = model.handwriting {
                handwritingView.isHidden = false
                handwritingBadge.isHidden = false
                handwritingView.configure(
                    handwriting,
                    animated: HandwritingPlaybackRegistry.shared
                        .claim(model.id)
                )
            } else if gallery {
                loadGalleryImages(activePage: galleryPageIndex)
                setNeedsLayout()
                bubbleView.bringSubviewToFront(galleryCountIcon)
                bubbleView.bringSubviewToFront(mediaMetaLabel)
                bubbleView.bringSubviewToFront(progressView)
            } else if let image = model.image {
                imageView.image = image
            } else if !model.imagePath.isEmpty {
                loadImage(model.imagePath)
            } else if !model.videoPreviewPath.isEmpty {
                loadVideoFrame(model.videoPreviewPath)
            } else {
                imageView.image = nil
            }
            playView.isHidden = model.symbol != "play.fill"
                && model.symbol != "livephoto.play"
            liveBadge.isHidden = !model.livePhoto
            if let progress = model.progress {
                progressView.isHidden = progress >= 0.999
                progressView.progress = Float(min(1, max(0, progress)))
                progressView.trackTintColor = UIColor.white.withAlphaComponent(0.28)
                progressView.progressTintColor = .white
            }
        case .audio:
            iconView.isHidden = false
            iconView.image = UIImage(
                systemName: model.voicePlaying
                    ? "speaker.wave.3.fill"
                    : "speaker.wave.2.fill"
            )
            if model.voicePlaying {
                let purple = UIColor(hex: 0xA98BFF)
                iconView.tintColor = purple
                iconView.layer.shadowColor = purple.cgColor
                iconView.layer.shadowOpacity = 0.72
                iconView.layer.shadowRadius = 6
                iconView.layer.shadowOffset = .zero
                iconView.backgroundColor = purple.withAlphaComponent(0.14)
                iconView.layer.cornerRadius = 11
            } else {
                iconView.tintColor = primary
                iconView.layer.shadowOpacity = 0
                iconView.layer.shadowColor = nil
                iconView.backgroundColor = .clear
                iconView.layer.cornerRadius = 0
            }
            detailLabel.isHidden = model.detail.isEmpty
        case .file:
            titleLabel.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(
                for: .systemFont(ofSize: 15, weight: .semibold)
            )
            titleLabel.numberOfLines = 1
            detailLabel.numberOfLines = 1
            iconView.isHidden = false
            iconView.image = UIImage(systemName: model.symbol.isEmpty
                                     ? "doc.fill" : model.symbol)
            let accent = fileAccent(model.title)
            iconView.tintColor = accent
            iconView.backgroundColor = accent.withAlphaComponent(0.12)
            iconView.layer.cornerRadius = 9
            iconView.layer.cornerCurve = .continuous
            if !model.imagePath.isEmpty {
                imageView.isHidden = false
                imageView.contentMode = .scaleAspectFill
                imageView.layer.cornerRadius = 9
                imageView.backgroundColor = accent.withAlphaComponent(0.10)
                loadFileThumbnail(model.imagePath, name: model.title)
            }
            detailLabel.isHidden = model.detail.isEmpty
            progressView.isHidden = true
        case .card:
            titleLabel.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(
                for: .systemFont(ofSize: 15.5, weight: .semibold)
            )
            detailLabel.isHidden = model.detail.isEmpty
            if model.isUserCard {
                let accent = UIColor.systemBlue
                titleLabel.font = UIFontMetrics(forTextStyle: .headline)
                    .scaledFont(
                        for: .systemFont(ofSize: 18, weight: .semibold)
                    )
                titleLabel.numberOfLines = 1
                titleLabel.lineBreakMode = .byTruncatingTail

                let handle = model.detail.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                detailLabel.isHidden = false
                detailLabel.font = UIFontMetrics(forTextStyle: .footnote)
                    .scaledFont(
                        for: .systemFont(ofSize: 13, weight: .regular)
                    )
                detailLabel.textColor = secondary
                detailLabel.text = handle.isEmpty
                    ? Tr("星言用户")
                    : Tr("星言号") + " · " + handle
                detailLabel.lineBreakMode = .byTruncatingMiddle

                chatRecordMetaLabel.isHidden = false
                chatRecordMetaLabel.attributedText = NSAttributedString(
                    string: Tr("星言身份"),
                    attributes: [
                        .font: UIFontMetrics(forTextStyle: .footnote)
                            .scaledFont(
                                for: .systemFont(
                                    ofSize: 11.5,
                                    weight: .semibold
                                )
                            ),
                        .foregroundColor: accent,
                        .kern: 0.1
                    ]
                )

                let avatarPath = model.cardAvatarPath.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                let rimColor = (
                    dark
                        ? UIColor.white.withAlphaComponent(0.26)
                        : UIColor.white.withAlphaComponent(0.92)
                ).cgColor
                if avatarPath.isEmpty {
                    iconView.isHidden = false
                    iconView.image = UIImage(systemName: "person.fill")
                    iconView.tintColor = accent
                    iconView.backgroundColor = accent.withAlphaComponent(
                        dark ? 0.16 : 0.10
                    )
                    iconView.layer.cornerRadius =
                        NativeUserCardMetrics.avatarRadius
                    iconView.layer.cornerCurve = .continuous
                    iconView.layer.borderWidth = 0.9
                    iconView.layer.borderColor = rimColor
                    imageView.isHidden = true
                } else {
                    imageView.isHidden = false
                    imageView.contentMode = .scaleAspectFill
                    imageView.layer.cornerRadius =
                        NativeUserCardMetrics.avatarSide / 2
                    imageView.layer.cornerCurve = .continuous
                    imageView.backgroundColor = .secondarySystemFill
                    imageView.layer.borderWidth = 0.9
                    imageView.layer.borderColor = rimColor
                    loadImage(avatarPath)
                }

                cardFooter.isHidden = false
                cardFooter.backgroundColor = .clear
                cardFooterSeparator.backgroundColor =
                    UIColor.separator.withAlphaComponent(0.55)
                cardFooterLabel.text = model.footerTitle.isEmpty
                    ? Tr("查看名片") : model.footerTitle
                cardFooterLabel.font = UIFontMetrics(forTextStyle: .footnote)
                    .scaledFont(
                        for: .systemFont(ofSize: 13.5, weight: .semibold)
                    )
                cardFooterLabel.textColor = accent
                cardFooterSymbol.isHidden = true
                cardFooterChevron.tintColor = accent
                cardFooterAction.isHidden = true
            }
            if model.chatRecord {
                let accent = UIColor(ChatTheme.link)
                let previewFill = dark
                    ? UIColor.white.withAlphaComponent(0.045)
                    : UIColor(hex: 0xF4F5F7)
                let previewEdge = dark
                    ? UIColor.white.withAlphaComponent(0.075)
                    : UIColor(hex: 0xE3E5E9)
                iconView.isHidden = false
                iconView.image = UIImage(
                    systemName: "rectangle.stack.fill"
                )
                iconView.tintColor = accent
                iconView.backgroundColor = accent.withAlphaComponent(
                    dark ? 0.18 : 0.10
                )
                iconView.layer.cornerRadius = 11.5
                iconView.layer.cornerCurve = .continuous
                iconView.layer.borderWidth = 0.55
                iconView.layer.borderColor = accent
                    .withAlphaComponent(dark ? 0.24 : 0.16).cgColor
                imageView.isHidden = true
                titleLabel.numberOfLines = 1
                titleLabel.font = UIFontMetrics(forTextStyle: .headline)
                    .scaledFont(
                        for: .systemFont(ofSize: 16, weight: .semibold)
                    )
                chatRecordMetaLabel.isHidden = false
                let source = model.chatRecordSource.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                chatRecordMetaLabel.text = source.isEmpty
                    ? Tr("聊天记录")
                    : Tr("来自") + " " + source
                chatRecordMetaLabel.font =
                    UIFontMetrics(forTextStyle: .caption1)
                    .scaledFont(
                        for: .systemFont(
                            ofSize: 11.5,
                            weight: .medium
                        )
                    )
                chatRecordMetaLabel.textColor = secondary
                detailLabel.numberOfLines = 3
                detailLabel.font = UIFontMetrics(forTextStyle: .footnote)
                    .scaledFont(
                        for: .systemFont(
                            ofSize: 12.5,
                            weight: .regular
                        )
                    )
                detailLabel.textColor = UIColor(ChatTheme.secondary)
                detailLabel.contentInsets = UIEdgeInsets(
                    top: 5,
                    left: 9,
                    bottom: 5,
                    right: 9
                )
                detailLabel.attributedText = Self.chatRecordPreviewText(
                    model.detail,
                    primary: primary,
                    secondary: secondary
                )
                chatRecordPreviewSurface.isHidden = false
                chatRecordPreviewSurface.backgroundColor = previewFill
                chatRecordPreviewSurface.layer.borderColor =
                    previewEdge.cgColor
                cardFooter.backgroundColor = .clear
                cardFooterSeparator.backgroundColor =
                    previewEdge
                cardFooterSymbol.tintColor = accent
                cardFooterAction.backgroundColor = .clear
                cardFooterAction.font = UIFontMetrics(forTextStyle: .caption1)
                    .scaledFont(
                        for: .systemFont(ofSize: 11.5, weight: .regular)
                    )
                cardFooterAction.layer.cornerRadius = 0
                cardFooterAction.clipsToBounds = false
                cardFooterAction.textColor = secondary
                cardFooterAction.textAlignment = .right
                cardFooterLabel.font = UIFontMetrics(forTextStyle: .caption1)
                    .scaledFont(
                        for: .systemFont(ofSize: 12, weight: .medium)
                    )
                cardFooterLabel.textColor = primary
                cardFooterChevron.tintColor =
                    secondary.withAlphaComponent(0.80)
            }
            if !model.footerTitle.isEmpty {
                cardFooter.isHidden = false
                cardFooterLabel.text = model.footerTitle
                cardFooterAction.text = model.footerTrailing
                cardFooterAction.isHidden = model.footerTrailing.isEmpty
                if !model.footerIconPath.isEmpty {
                    cardFooterIcon.isHidden = false
                    loadFooterIcon(model.footerIconPath)
                } else {
                    cardFooterSymbol.isHidden = false
                    cardFooterSymbol.image = UIImage(
                        systemName: model.footerSymbol.isEmpty
                            ? "square.grid.2x2.fill" : model.footerSymbol
                    )
                }
            }
            if let invite = model.groupInvite {
                let jade = UIColor(GroupInviteVisual.accent)
                let jadeDeep = UIColor(GroupInviteVisual.accentDeep)
                titleLabel.font = UIFontMetrics(forTextStyle: .subheadline)
                    .scaledFont(for: .systemFont(ofSize: 15.5, weight: .semibold))
                titleLabel.numberOfLines = 2
                detailLabel.numberOfLines = 1
                detailLabel.font = UIFontMetrics(forTextStyle: .footnote)
                    .scaledFont(for: .systemFont(ofSize: 12, weight: .regular))
                detailLabel.textColor = secondary
                detailLabel.text = invite.inviterLine

                chatRecordMetaLabel.isHidden = false
                chatRecordMetaLabel.attributedText = NSAttributedString(
                    string: Tr("群聊邀请"),
                    attributes: [
                        .font: UIFontMetrics(forTextStyle: .caption2)
                            .scaledFont(
                                for: .systemFont(ofSize: 9.5, weight: .semibold)
                            ),
                        .foregroundColor: jadeDeep,
                        .kern: 0.55
                    ]
                )

                cardFooterLabel.text = invite.memberLine.isEmpty
                    ? model.footerTitle : invite.memberLine
                cardFooterLabel.font = UIFontMetrics(forTextStyle: .caption1)
                    .scaledFont(for: .systemFont(ofSize: 12, weight: .medium))
                cardFooterLabel.textColor = secondary
                cardFooterSymbol.isHidden = false
                cardFooterSymbol.image = UIImage(systemName: "person.2.fill")
                cardFooterSymbol.tintColor = jade
                cardFooterAction.isHidden = false
                cardFooterAction.text = model.footerTrailing.isEmpty
                    ? Tr("加入群聊") : model.footerTrailing
                cardFooterAction.font = UIFontMetrics(forTextStyle: .caption1)
                    .scaledFont(for: .systemFont(ofSize: 11, weight: .semibold))
                cardFooterAction.textColor = jadeDeep
                cardFooterAction.backgroundColor = jade.withAlphaComponent(
                    dark ? 0.18 : 0.10
                )
                cardFooterAction.layer.cornerRadius = 11
                cardFooterAction.clipsToBounds = true
                cardFooterAction.textAlignment = .center
                cardFooterChevron.isHidden = true

                let memberIds = model.groupInviteMemberIds.isEmpty
                    ? invite.memberIds : model.groupInviteMemberIds
                let totalMembers = max(
                    1,
                    max(
                        model.groupInviteMemberCount,
                        max(invite.memberCount, memberIds.count)
                    )
                )
                groupInviteAvatarView.isHidden = false
                if !invite.displayAvatar.isEmpty {
                    groupInviteAvatarView.configure(
                        paths: [invite.displayAvatar],
                        chatId: invite.groupId,
                        memberIds: [],
                        totalGroupMembers: 1,
                        group: true,
                        online: false,
                        listening: false,
                        mood: ""
                    )
                } else {
                    let initialPaths = model.groupInviteMemberPaths.isEmpty
                        ? Array(repeating: "", count: memberIds.count)
                        : model.groupInviteMemberPaths
                    groupInviteAvatarView.configure(
                        paths: initialPaths,
                        chatId: invite.groupId,
                        memberIds: memberIds,
                        totalGroupMembers: totalMembers,
                        group: true,
                        online: false,
                        listening: false,
                        mood: ""
                    )
                }
                groupInviteAvatarView.accessibilityLabel = invite.groupName

                let inviterPath = model.groupInviteInviterAvatarPath
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                let inviterName = model.groupInviteInviterName
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                let hasInviter = !inviterPath.isEmpty
                    || !inviterName.isEmpty
                    || !invite.inviterId.isEmpty
                groupInviteInviterAvatarView.isHidden = !hasInviter
                if hasInviter {
                    groupInviteInviterAvatarView.backgroundColor = dark
                        ? UIColor(hex: 0x3B4A54)
                        : UIColor(hex: 0xD1D7DB)
                    if inviterPath.isEmpty {
                        groupInviteInviterAvatarView.image = UIImage(
                            systemName: "person.fill",
                            withConfiguration: UIImage.SymbolConfiguration(
                                pointSize: 9.5,
                                weight: .semibold
                            )
                        )
                        groupInviteInviterAvatarView.tintColor = dark
                            ? UIColor(hex: 0xAEBAC1)
                            : .white
                        groupInviteInviterAvatarView.contentMode = .center
                    } else {
                        groupInviteInviterAvatarView.contentMode = .scaleAspectFill
                        loadGroupInviteInviterAvatar(inviterPath)
                    }
                }
            } else if !model.imagePath.isEmpty {
                titleLabel.numberOfLines = 2
                detailLabel.numberOfLines = 1
                imageView.isHidden = false
                imageView.contentMode = .scaleAspectFill
                imageView.layer.cornerRadius = 9
                imageView.backgroundColor = UIColor.secondarySystemFill
                loadImage(model.imagePath)
            } else if let latitude = model.latitude,
                      let longitude = model.longitude {
                titleLabel.numberOfLines = 1
                detailLabel.numberOfLines = 1
                imageView.isHidden = false
                imageView.contentMode = .scaleAspectFill
                imageView.layer.cornerRadius = 9
                imageView.backgroundColor = UIColor.secondarySystemFill
                iconView.isHidden = false
                iconView.image = UIImage(systemName: "map.fill")
                loadMapSnapshot(latitude: latitude, longitude: longitude)
            } else if !model.linkURL.isEmpty, URL(string: model.linkURL) != nil {
                titleLabel.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(
                    for: .systemFont(ofSize: 15, weight: .semibold)
                )
                detailLabel.font = UIFontMetrics(forTextStyle: .caption1).scaledFont(
                    for: .systemFont(ofSize: 12, weight: .regular)
                )
                titleLabel.numberOfLines = 2
                detailLabel.numberOfLines = 2
                imageView.isHidden = false
                imageView.contentMode = .scaleAspectFill
                imageView.layer.cornerRadius = 11
                imageView.layer.cornerCurve = .continuous
                imageView.backgroundColor = UIColor.secondarySystemFill
                iconView.isHidden = false
                iconView.image = UIImage(systemName: "link")
                loadLinkPreview(model.linkURL)
            } else {
                titleLabel.numberOfLines = 1
                detailLabel.numberOfLines = 1
                iconView.isHidden = false
                iconView.image = UIImage(systemName: model.symbol.isEmpty
                                         ? "rectangle.fill" : model.symbol)
            }
        }
        if model.style != .file
            && !(model.style == .audio && model.voicePlaying)
            && model.groupInvite == nil
            && !model.chatRecord {
            iconView.tintColor = primary
        }
        if clearGlass {
            let ink = UIColor(hex: 0x0A0B0C)
            let secondaryInk = UIColor(hex: 0x111315)
                .withAlphaComponent(0.58)
            titleLabel.textColor = ink
            detailLabel.textColor = secondaryInk
            systemLabel.textColor = secondaryInk
            chatRecordMetaLabel.textColor = secondaryInk
            cardFooterLabel.textColor = secondaryInk
            cardFooterAction.textColor = ink
            cardFooterSymbol.tintColor = ink
            cardFooterIcon.tintColor = ink
            iconView.tintColor = ink
        }
        accessibilityLabel = [model.senderName, model.title, model.detail,
                              model.footerTitle]
            .filter { !$0.isEmpty }
            .joined(separator: "，")
        setNeedsLayout()
    }

    private func applyBubbleGlass(
        clearGlass: Bool,
        style: NativeChatBubbleStyle,
        sticker: Bool
    ) {
        let supported = clearGlass
            && style != .system
            && style != .pat
            && !sticker
        let alreadyConfigured = bubbleShowsGlass
            && bubbleGlassView.effect != nil
            && !UIAccessibility.isReduceTransparencyEnabled
        bubbleShowsGlass = supported
        bubbleGlassView.isHidden = !supported
        guard supported else {
            bubbleGlassView.effect = nil
            bubbleGlassView.backgroundColor = .clear
            return
        }

        bubbleGlassView.overrideUserInterfaceStyle = .light
        if alreadyConfigured { return }
        if UIAccessibility.isReduceTransparencyEnabled {
            bubbleGlassView.effect = nil
            bubbleGlassView.backgroundColor = UIColor.white
                .withAlphaComponent(0.72)
        } else {
            bubbleGlassView.effect = nativeSystemGlassEffect(
                interactive: false,
                dark: false,
                clear: true,
                tint: nil,
                liquid: true
            )
            bubbleGlassView.backgroundColor = .clear
        }
    }

    private func applyTimeMaterial(dark inputDark: Bool) {
        let clearGlass = ChatTheme.usesClearGlass
        let dark = clearGlass ? false : inputDark
        let reduced = UIAccessibility.isReduceTransparencyEnabled
        let hidden = timeMaterialView.isHidden
        let backdrop = !clearGlass
            && (model?.usesWallpaperBackdrop ?? false)
        timeLabel.textColor = clearGlass
            ? UIColor(hex: 0x0A0B0C).withAlphaComponent(0.52)
            : (dark
                ? UIColor.white.withAlphaComponent(0.94)
                : UIColor(hex: 0x24282E))
        if timeMaterialApplied,
           timeMaterialHidden == hidden,
           timeMaterialClear == clearGlass,
           timeMaterialDark == dark,
           timeMaterialReduced == reduced,
           timeMaterialBackdrop == backdrop {
            return
        }
        timeMaterialApplied = true
        timeMaterialHidden = hidden
        timeMaterialClear = clearGlass
        timeMaterialDark = dark
        timeMaterialReduced = reduced
        timeMaterialBackdrop = backdrop
        timeMaterialView.overrideUserInterfaceStyle = dark ? .dark : .light
        timeMaterialView.effect = (hidden || clearGlass || reduced)
            ? nil
            : UIBlurEffect(style: dark
                ? .systemUltraThinMaterialDark
                : .systemUltraThinMaterialLight)
        timeMaterialView.backgroundColor = clearGlass
            ? .clear
            : (reduced
                ? (dark
                    ? UIColor.black.withAlphaComponent(0.76)
                    : UIColor.white.withAlphaComponent(0.94))
                : (dark
                    ? UIColor.black.withAlphaComponent(backdrop ? 0.58 : 0)
                    : UIColor.white.withAlphaComponent(backdrop ? 0.82 : 0)))
        timeMaterialView.layer.borderWidth = clearGlass ? 0 : 0.5
        timeMaterialView.layer.borderColor = clearGlass
            ? UIColor.clear.cgColor
            : (dark
                ? UIColor.white.withAlphaComponent(0.10)
                : UIColor.black.withAlphaComponent(0.07)).cgColor
    }

    override func layoutSubviews() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        super.layoutSubviews()
        guard let model else { return }
        let layout = Self.layout(model, width: bounds.width)
        timeLabel.frame = layout.timeFrame
        timeLabel.layer.cornerRadius = timeLabel.bounds.height / 2
        timeMaterialView.frame = layout.timeFrame
        timeMaterialView.layer.cornerRadius = timeMaterialView.bounds.height / 2
        avatarView.frame = layout.avatarFrame
        nameLabel.frame = layout.nameFrame
        systemLabel.frame = layout.systemFrame
        bubbleView.frame = layout.bubbleFrame
        selectionView.frame = layout.selectionFrame.insetBy(dx: -1, dy: -1)
        selectionGlowView.frame = contentView.bounds.insetBy(
            dx: 6,
            dy: 4
        )
        selectionGlowView.layer.cornerRadius = 18
        selectionGlowView.layer.shadowPath = UIBezierPath(
            roundedRect: selectionGlowView.bounds,
            cornerRadius: selectionGlowView.layer.cornerRadius
        ).cgPath
        selectionHitView.frame = contentView.bounds
        let hintSide: CGFloat = 22
        replyHint.frame = CGRect(
            x: model.mine
                ? max(8, layout.bubbleFrame.minX - hintSide - 8)
                : layout.bubbleFrame.minX + 6,
            y: layout.bubbleFrame.midY - hintSide / 2,
            width: hintSide,
            height: hintSide
        )
        if !model.reaction.isEmpty {
            let pillSize = CGSize(width: 32, height: 32)
            let groupWidth: CGFloat = pillSize.width
            let attachmentWidth: CGFloat = 14
            let leadingPadding: CGFloat = model.mine
                ? 2
                : attachmentWidth + 2
            let trailingPadding: CGFloat = model.mine
                ? attachmentWidth + 2
                : 2
            let maxGroupX = max(
                leadingPadding,
                contentView.bounds.width
                    - groupWidth
                    - trailingPadding
            )
            let rawGroupX = model.mine
                ? layout.bubbleFrame.minX - 8
                : layout.bubbleFrame.maxX - groupWidth + 8
            let groupX = max(
                leadingPadding,
                min(maxGroupX, rawGroupX)
            )
            let groupY = max(1, layout.bubbleFrame.minY - 16)
            reactionPill.frame = CGRect(
                x: groupX,
                y: groupY,
                width: pillSize.width,
                height: pillSize.height
            )
            reactionBack.frame = CGRect(
                x: model.mine
                    ? groupX
                    : groupX - attachmentWidth,
                y: groupY,
                width: pillSize.width + attachmentWidth,
                height: pillSize.height + 12
            )
            let outerX: CGFloat = model.mine ? 21 : 11
            let innerX: CGFloat = model.mine ? 28 : 9
            reactionLobeOuter.path = UIBezierPath(
                ovalIn: CGRect(
                    x: outerX,
                    y: 27,
                    width: 14,
                    height: 14
                )
            ).cgPath
            reactionLobeInner.path = UIBezierPath(
                ovalIn: CGRect(
                    x: innerX,
                    y: 33,
                    width: 9,
                    height: 9
                )
            ).cgPath
            reactionBurst.bounds = CGRect(
                x: 0,
                y: 0,
                width: 48,
                height: 48
            )
            reactionBurst.position = CGPoint(
                x: reactionPill.frame.midX - reactionBack.frame.minX,
                y: reactionPill.frame.midY - reactionBack.frame.minY
            )
            reactionBurst.path = UIBezierPath(
                ovalIn: reactionBurst.bounds.insetBy(
                    dx: 5,
                    dy: 5
                )
            ).cgPath
            reactionLabel.frame = reactionPill.bounds.insetBy(
                dx: 1,
                dy: 1
            )
        } else {
            reactionBack.frame = .zero
            reactionPill.frame = .zero
            reactionBurst.isHidden = true
            reactionBurst.opacity = 0
        }
        statusLabel.frame = layout.statusFrame
        asrLabel.frame = layout.asrFrame

        bubbleLayer.frame = bubbleView.bounds
        let glassActive = ChatTheme.usesClearGlass && bubbleShowsGlass
        let dark = traitCollection.userInterfaceStyle == .dark
        bubbleGlassView.isHidden = !glassActive
        if glassActive {
            bubbleLayer.fillColor = UIColor.clear.cgColor
        } else if model.style == .media && model.galleryPaths.count > 1 {
            bubbleLayer.fillColor = UIColor.clear.cgColor
        } else if model.sticker {
            bubbleLayer.fillColor = UIColor.clear.cgColor
        } else if model.style == .pat {
            bubbleLayer.fillColor = UIColor.clear.cgColor
        } else if model.style == .file || model.style == .card {
            bubbleLayer.fillColor = model.style == .card
                ? UIColor(ChatMessageSurface.cardFill).cgColor
                : UIColor.secondarySystemGroupedBackground.cgColor
        } else {
            bubbleLayer.fillColor = UIColor(
                model.mine ? ChatTheme.bubbleMine : ChatTheme.bubbleOther
            ).cgColor
        }
        let subtleBubbleBorder: UIColor = glassActive
            ? UIColor.black.withAlphaComponent(0.05)
            : (model.mine
                ? UIColor.white.withAlphaComponent(dark ? 0.14 : 0.12)
                : .clear)
        bubbleLayer.strokeColor = model.style == .pat
            ? UIColor.clear.cgColor
            : (model.style == .card
                ? (glassActive
                    ? subtleBubbleBorder.cgColor
                    : UIColor(ChatMessageSurface.cardBorder)
                        .withAlphaComponent(0.82).cgColor)
                : ((model.style == .text
                    || model.style == .audio
                    || model.style == .file)
                    ? subtleBubbleBorder.cgColor
                    : (glassActive
                        ? subtleBubbleBorder.cgColor
                        : UIColor.clear.cgColor)))
        bubbleLayer.lineWidth = glassActive
            ? 0.55
            : (model.style == .pat
            ? 0
            : (model.style == .card
                ? (model.chatRecord || model.isUserCard ? 0.7 : 0.55)
                : ((model.style == .text
                    || model.style == .audio
                    || model.style == .file)
                    ? 0.5
                    : 0)))
        let radius: CGFloat = model.style == .audio || model.style == .pat
            ? bubbleView.bounds.height / 2
            : (model.style == .card
                ? (model.isUserCard
                    ? NativeUserCardMetrics.radius
                    : ChatMessageSurface.cardRadius)
                : (model.style == .text || model.style == .media
                    ? ChatFeedMetrics.bubbleRadius
                    : ChatFeedMetrics.compactBubbleRadius))
        let path = UIBezierPath(
            cgPath: RoundedRectangle(
                cornerRadius: min(
                    radius,
                    bubbleView.bounds.height / 2
                ),
                style: .continuous
            ).path(in: bubbleView.bounds).cgPath
        )
        bubbleLayer.path = path.cgPath
        let materialBubble = !glassActive
            && (model.style == .text
                || model.style == .audio
                || model.style == .file)
        bubbleView.layer.shadowPath = path.cgPath
        bubbleView.layer.shadowColor = UIColor.black.cgColor
        let elevatedRecordCard = model.chatRecord && !glassActive
        if elevatedRecordCard {
            bubbleView.layer.shadowOpacity = dark ? 0.18 : 0.065
            bubbleView.layer.shadowRadius = 5
            bubbleView.layer.shadowOffset = CGSize(width: 0, height: 2)
        } else {
            bubbleView.layer.shadowOpacity = materialBubble
                ? (model.mine ? (dark ? 0.20 : 0.10) : 0)
                : 0
            bubbleView.layer.shadowRadius = 2.2
            bubbleView.layer.shadowOffset = CGSize(width: 0, height: 1)
        }
        if glassActive {
            bubbleGlassView.frame = bubbleView.bounds
            bubbleGlassView.layer.cornerRadius = min(
                radius,
                bubbleView.bounds.height / 2
            )
            bubbleGlassView.layer.cornerCurve = .continuous
        }

        let inset = ChatFeedMetrics.bubbleContentInset
        let inner = bubbleView.bounds.insetBy(
            dx: inset,
            dy: ChatFeedMetrics.textVerticalPadding
        )
        switch model.style {
        case .text:
            let quoteHeight = Self.quoteHeight(
                model,
                width: bubbleView.bounds.width
            )
            if quoteHeight > 0 {
                quoteContainer.frame = CGRect(
                    x: inset,
                    y: ChatFeedMetrics.textVerticalPadding,
                    width: max(1, bubbleView.bounds.width - inset * 2),
                    height: quoteHeight
                )
                layoutQuote()
                bodyTextView.frame = CGRect(
                    x: inset,
                    y: ChatFeedMetrics.textVerticalPadding
                        + quoteHeight
                        + ChatFeedMetrics.quoteBodyGap,
                    width: max(1, bubbleView.bounds.width - inset * 2),
                    height: max(
                        1,
                        bubbleView.bounds.height
                            - ChatFeedMetrics.textVerticalPadding * 2
                            - quoteHeight
                            - ChatFeedMetrics.quoteBodyGap
                    )
                )
            } else {
                bodyTextView.frame = inner
            }
            bodyLabel.frame = bodyTextView.frame
        case .pat:
            break
        case .media:
            imageView.frame = bubbleView.bounds
            let bounds = bubbleView.bounds
            let hasHandwriting = model.handwriting != nil
            let gallery = model.galleryPaths.count > 1
                && !model.sticker
                && !hasHandwriting
            let layers = gallery
                ? ChatAlbumStackLayout.layers(
                    count: model.galleryPaths.count,
                    in: bounds
                )
                : []
            if hasHandwriting {
                imageView.frame = .zero
                handwritingView.frame = bounds
                handwritingView.layer.cornerRadius = 16
                handwritingView.layer.cornerCurve = .continuous
                galleryViews.forEach {
                    $0.isHidden = true
                    $0.transform = .identity
                    $0.frame = .zero
                }
                galleryDeckBacks.forEach {
                    $0.isHidden = true
                    $0.transform = .identity
                    $0.layer.shadowPath = nil
                }
            } else if gallery {
                for (index, layer) in layers.enumerated() {
                    let backing = galleryDeckBacks[index]
                    backing.transform = .identity
                    backing.frame = layer.frame
                    backing.transform = CGAffineTransform(
                        rotationAngle: layer.angle
                    )
                    backing.layer.shadowPath = UIBezierPath(
                        roundedRect: backing.bounds,
                        cornerRadius: ChatAlbumStackLayout.cornerRadius
                    ).cgPath
                }
                for index in layers.count..<galleryViews.count {
                    galleryViews[index].isHidden = true
                    galleryViews[index].image = nil
                    galleryViews[index].transform = .identity
                    galleryDeckBacks[index].isHidden = true
                    galleryDeckBacks[index].transform = .identity
                    galleryDeckBacks[index].layer.shadowPath = nil
                }
                layoutGalleryPhotos(layers: layers, animated: false)
                imageView.frame = .zero
            } else {
                imageView.frame = bubbleView.bounds
                imageView.layer.cornerRadius = 16
                imageView.layer.cornerCurve = .continuous
                imageView.layer.borderWidth = 0
                galleryViews.forEach {
                    $0.isHidden = true
                    $0.transform = .identity
                    $0.frame = .zero
                }
                galleryDeckBacks.forEach {
                    $0.isHidden = true
                    $0.transform = .identity
                    $0.layer.shadowPath = nil
                }
            }
            mediaShade.frame = bounds
            mediaShade.layer.cornerRadius = 18
            mediaGradient.frame = mediaShade.bounds
            if hasHandwriting {
                handwritingBadge.frame = CGRect(
                    x: max(4, bounds.width - 36),
                    y: max(4, bounds.height - 36),
                    width: 28,
                    height: 28
                )
            }
            if !liveBadge.isHidden {
                liveBadge.frame = CGRect(
                    x: 9,
                    y: 9,
                    width: 58,
                    height: 22
                )
                liveBadgeIcon.frame = CGRect(x: 6, y: 4, width: 15, height: 14)
                liveBadgeLabel.frame = CGRect(x: 23, y: 2, width: 31, height: 18)
            }
            playView.frame = CGRect(
                x: (bubbleView.bounds.width - 44) / 2,
                y: (bubbleView.bounds.height - 44) / 2,
                width: 44,
                height: 44
            )
            if !mediaMetaLabel.isHidden {
                let measured = ((mediaMetaLabel.text ?? "") as NSString).size(
                    withAttributes: [.font: mediaMetaLabel.font as Any]
                )
                if gallery {
                    let front = layers.first?.frame ?? bounds
                    let width = ceil(measured.width) + 34
                    mediaMetaLabel.frame = CGRect(
                        x: front.maxX - width - 8,
                        y: front.minY + 8,
                        width: width,
                        height: 22
                    )
                    galleryCountIcon.frame = CGRect(
                        x: mediaMetaLabel.frame.minX + 8,
                        y: mediaMetaLabel.frame.minY + 4,
                        width: 13,
                        height: 13
                    )
                } else {
                    let width = ceil(measured.width) + 14
                    mediaMetaLabel.frame = CGRect(
                        x: bubbleView.bounds.width - width - 8,
                        y: max(8, imageView.frame.maxY - 28),
                        width: width,
                        height: 20
                    )
                    galleryCountIcon.frame = .zero
                }
            }
            if !progressView.isHidden {
                let front = gallery
                    ? (layers.first?.frame ?? bounds)
                    : bounds
                progressView.frame = gallery
                    ? CGRect(
                        x: front.minX + 8,
                        y: front.maxY - 7,
                        width: max(1, front.width - 16),
                        height: 3
                    )
                    : CGRect(
                        x: 10,
                        y: bounds.height - 8,
                        width: max(1, bounds.width - 20),
                        height: 3
                    )
            }
        case .audio:
            iconView.frame = CGRect(
                x: bubbleView.bounds.width - 32,
                y: (bubbleView.bounds.height - 20) / 2,
                width: 20,
                height: 20
            )
            titleLabel.frame = CGRect(
                x: 14,
                y: 0,
                width: max(1, bubbleView.bounds.width - 56),
                height: bubbleView.bounds.height
            )
        case .file:
            let iconSide = NativeChatCardMetrics.fileIcon
            let iconFrame = CGRect(
                x: inset,
                y: (bubbleView.bounds.height - iconSide) / 2,
                width: iconSide,
                height: iconSide
            )
            iconView.frame = iconFrame
            imageView.frame = iconFrame
            let textX = iconView.frame.maxX + 10
            let textW = max(1, bubbleView.bounds.width - textX - inset)
            titleLabel.frame = CGRect(x: textX, y: 11, width: textW, height: 20)
            detailLabel.frame = CGRect(x: textX, y: 32, width: textW, height: 17)
            progressView.frame = .zero
        case .card:
            chatRecordMetaLabel.frame = .zero
            chatRecordPreviewSurface.frame = .zero
            if model.groupInvite == nil {
                groupInviteAvatarView.frame = .zero
                groupInviteInviterAvatarView.frame = .zero
            }
            if model.isUserCard {
                let footerHeight = NativeUserCardMetrics.footerHeight
                let contentHeight = max(
                    1,
                    bubbleView.bounds.height - footerHeight
                )
                let avatarSide = NativeUserCardMetrics.avatarSide
                let avatarFrame = CGRect(
                    x: 14,
                    y: max(8, (contentHeight - avatarSide) / 2),
                    width: avatarSide,
                    height: avatarSide
                )
                imageView.frame = avatarFrame
                iconView.frame = avatarFrame

                let textX = avatarFrame.maxX + 12
                let textWidth = max(
                    1,
                    bubbleView.bounds.width - textX - 16
                )
                chatRecordMetaLabel.frame = CGRect(
                    x: textX,
                    y: 11,
                    width: textWidth,
                    height: 14
                )
                titleLabel.frame = CGRect(
                    x: textX,
                    y: 28,
                    width: textWidth,
                    height: 22
                )
                detailLabel.frame = CGRect(
                    x: textX,
                    y: 52,
                    width: textWidth,
                    height: 16
                )

                cardFooter.frame = CGRect(
                    x: 0,
                    y: bubbleView.bounds.height - footerHeight,
                    width: bubbleView.bounds.width,
                    height: footerHeight
                )
                cardFooter.layer.cornerRadius =
                    NativeUserCardMetrics.radius
                cardFooter.layer.cornerCurve = .continuous
                cardFooter.layer.maskedCorners = [
                    .layerMinXMaxYCorner,
                    .layerMaxXMaxYCorner
                ]
                cardFooter.clipsToBounds = true
                cardFooterSeparator.frame = CGRect(
                    x: 14,
                    y: 0,
                    width: max(1, cardFooter.bounds.width - 28),
                    height: 0.5
                )
                cardFooterSymbol.frame = .zero
                cardFooterLabel.frame = CGRect(
                    x: 14,
                    y: 0,
                    width: max(1, cardFooter.bounds.width - 48),
                    height: footerHeight
                )
                cardFooterChevron.frame = CGRect(
                    x: cardFooter.bounds.width - 22,
                    y: 15,
                    width: 5,
                    height: 10
                )
                cardFooterAction.frame = .zero
                break
            }
            if model.groupInvite != nil {
                let footerHeight = NativeChatCardMetrics.richFooterHeight
                let contentHeight = max(
                    1,
                    bubbleView.bounds.height - footerHeight
                )
                let previewSide = NativeChatCardMetrics.groupInvitePreview
                let previewFrame = CGRect(
                    x: 12,
                    y: (contentHeight - previewSide) / 2,
                    width: previewSide,
                    height: previewSide
                )
                groupInviteAvatarView.frame = previewFrame
                let inviterSide: CGFloat = 20
                groupInviteInviterAvatarView.frame = CGRect(
                    x: previewFrame.maxX - 17,
                    y: previewFrame.maxY - 17,
                    width: inviterSide,
                    height: inviterSide
                )
                groupInviteInviterAvatarView.layer.cornerRadius =
                    inviterSide / 2
                groupInviteInviterAvatarView.layer.borderColor =
                    UIColor(ChatMessageSurface.cardFill)
                        .resolvedColor(with: traitCollection).cgColor

                let textX = previewFrame.maxX + 12
                let textWidth = max(
                    1,
                    bubbleView.bounds.width - textX - 12
                )
                chatRecordMetaLabel.frame = CGRect(
                    x: textX,
                    y: 4,
                    width: textWidth,
                    height: 12
                )
                titleLabel.frame = CGRect(
                    x: textX,
                    y: 15,
                    width: textWidth,
                    height: 37
                )
                detailLabel.frame = CGRect(
                    x: textX,
                    y: 53,
                    width: textWidth,
                    height: 15
                )

                cardFooter.frame = CGRect(
                    x: 0,
                    y: bubbleView.bounds.height - footerHeight,
                    width: bubbleView.bounds.width,
                    height: footerHeight
                )
                cardFooter.layer.cornerRadius = ChatMessageSurface.cardRadius
                cardFooter.layer.cornerCurve = .continuous
                cardFooter.layer.maskedCorners = [
                    .layerMinXMaxYCorner,
                    .layerMaxXMaxYCorner
                ]
                cardFooter.clipsToBounds = true
                cardFooterSeparator.frame = CGRect(
                    x: 0,
                    y: 0,
                    width: cardFooter.bounds.width,
                    height: 0.5
                )
                cardFooterIcon.frame = .zero
                cardFooterSymbol.frame = CGRect(
                    x: 12,
                    y: 8,
                    width: 16,
                    height: 16
                )
                let actionText = cardFooterAction.text
                    ?? Tr("加入群聊")
                let actionTextWidth = ceil(
                    (actionText as NSString).size(withAttributes: [
                        .font: cardFooterAction.font as Any
                    ]).width
                )
                let actionWidth = max(64, actionTextWidth + 20)
                let actionFrame = CGRect(
                    x: cardFooter.bounds.width - 12 - actionWidth,
                    y: (footerHeight - 22) / 2,
                    width: actionWidth,
                    height: 22
                )
                cardFooterAction.frame = actionFrame
                cardFooterLabel.frame = CGRect(
                    x: 34,
                    y: 0,
                    width: max(1, actionFrame.minX - 34 - 8),
                    height: footerHeight
                )
                cardFooterChevron.frame = .zero
                break
            }
            if !model.footerTitle.isEmpty {
                let footerHeight = NativeChatCardMetrics.richFooterHeight
                let contentHeight = max(1, bubbleView.bounds.height - footerHeight)
                if model.chatRecord {
                    let recordFooterHeight =
                        NativeChatCardMetrics.chatRecordFooterHeight
                    let recordContentHeight = max(
                        1,
                        bubbleView.bounds.height - recordFooterHeight
                    )
                    let contentInset: CGFloat = 14
                    let iconSide = NativeChatCardMetrics.chatRecordIcon
                    iconView.frame = CGRect(
                        x: contentInset,
                        y: 12,
                        width: iconSide,
                        height: iconSide
                    )
                    let textLeft = iconView.frame.maxX + 12
                    let headingWidth = max(
                        1,
                        bubbleView.bounds.width - textLeft - contentInset
                    )
                    titleLabel.frame = CGRect(
                        x: textLeft,
                        y: 10,
                        width: headingWidth,
                        height: 22
                    )
                    chatRecordMetaLabel.frame = CGRect(
                        x: textLeft,
                        y: 33,
                        width: headingWidth,
                        height: 16
                    )
                    let previewFrame = CGRect(
                        x: contentInset,
                        y: 60,
                        width: max(
                            1,
                            bubbleView.bounds.width - contentInset * 2
                        ),
                        height: max(42, recordContentHeight - 68)
                    )
                    chatRecordPreviewSurface.frame = previewFrame
                    detailLabel.frame = CGRect(
                        x: previewFrame.minX,
                        y: previewFrame.minY,
                        width: previewFrame.width,
                        height: previewFrame.height
                    )
                    cardFooter.frame = CGRect(
                        x: 0,
                        y: bubbleView.bounds.height - recordFooterHeight,
                        width: bubbleView.bounds.width,
                        height: recordFooterHeight
                    )
                    cardFooter.layer.cornerRadius =
                        ChatMessageSurface.cardRadius
                    cardFooter.layer.cornerCurve = .continuous
                    cardFooter.layer.maskedCorners = [
                        .layerMinXMaxYCorner,
                        .layerMaxXMaxYCorner
                    ]
                    cardFooter.clipsToBounds = true
                    cardFooterSeparator.frame = CGRect(
                        x: contentInset,
                        y: 0,
                        width: max(
                            1,
                            cardFooter.bounds.width - contentInset * 2
                        ),
                        height: 0.5
                    )
                    cardFooterIcon.frame = .zero
                    cardFooterSymbol.frame = CGRect(
                        x: contentInset,
                        y: 10,
                        width: 16,
                        height: 16
                    )
                    let chevronX = cardFooter.bounds.width - 20
                    cardFooterChevron.frame = CGRect(
                        x: chevronX,
                        y: 13,
                        width: 5,
                        height: 10
                    )
                    let actionText = cardFooterAction.text ?? ""
                    let actionTextWidth = ceil(
                        (actionText as NSString).size(withAttributes: [
                            .font: cardFooterAction.font as Any
                        ]).width
                    )
                    cardFooterAction.frame = actionText.isEmpty
                        ? .zero
                        : CGRect(
                            x: chevronX - 8 - actionTextWidth,
                            y: 0,
                            width: actionTextWidth,
                            height: recordFooterHeight
                        )
                    let labelWidth = !actionText.isEmpty
                        ? max(1, cardFooterAction.frame.minX - 44)
                        : max(1, chevronX - 42)
                    cardFooterLabel.frame = CGRect(
                        x: 40,
                        y: 0,
                        width: labelWidth,
                        height: recordFooterHeight
                    )
                    break
                }
                let previewSide = NativeChatCardMetrics.richPreview
                let previewFrame = CGRect(
                    x: inset,
                    y: max(8, (contentHeight - previewSide) / 2),
                    width: previewSide,
                    height: previewSide
                )
                imageView.frame = previewFrame
                iconView.frame = previewFrame
                let textX = previewFrame.maxX + 10
                let textWidth = max(1, bubbleView.bounds.width - textX - inset)
                titleLabel.frame = CGRect(
                    x: textX,
                    y: 8,
                    width: textWidth,
                    height: 38
                )
                detailLabel.frame = CGRect(
                    x: textX,
                    y: 47,
                    width: textWidth,
                    height: 17
                )
                cardFooter.frame = CGRect(
                    x: 0,
                    y: bubbleView.bounds.height - footerHeight,
                    width: bubbleView.bounds.width,
                    height: footerHeight
                )
                cardFooter.layer.cornerRadius = ChatMessageSurface.cardRadius
                cardFooter.layer.cornerCurve = .continuous
                cardFooter.layer.maskedCorners = [
                    .layerMinXMaxYCorner,
                    .layerMaxXMaxYCorner
                ]
                cardFooter.clipsToBounds = true
                cardFooterSeparator.frame = CGRect(
                    x: 0,
                    y: 0,
                    width: cardFooter.bounds.width,
                    height: 0.5
                )
                cardFooterIcon.frame = CGRect(x: 12, y: 8, width: 16, height: 16)
                cardFooterSymbol.frame = cardFooterIcon.frame
                cardFooterChevron.frame = CGRect(
                    x: cardFooter.bounds.width - 18,
                    y: 10,
                    width: 5,
                    height: 10
                )
                let actionWidth: CGFloat = model.footerTrailing.isEmpty ? 0 : 52
                if actionWidth > 0 {
                    cardFooterAction.frame = CGRect(
                        x: cardFooterChevron.frame.minX - actionWidth - 4,
                        y: 0,
                        width: actionWidth,
                        height: footerHeight
                    )
                }
                let labelX: CGFloat = 32
                cardFooterLabel.frame = CGRect(
                    x: labelX,
                    y: 0,
                    width: max(
                        1,
                        (actionWidth > 0
                         ? cardFooterAction.frame.minX
                         : cardFooterChevron.frame.minX) - labelX - 4
                    ),
                    height: footerHeight
                )
            } else if model.latitude != nil || !model.linkURL.isEmpty {
                let previewSide = NativeChatCardMetrics.linkPreview
                let previewFrame = CGRect(
                    x: bubbleView.bounds.width - 11 - previewSide,
                    y: 12,
                    width: previewSide,
                    height: previewSide
                )
                imageView.frame = previewFrame
                iconView.frame = previewFrame.insetBy(dx: 20, dy: 20)
                let textWidth = max(
                    1,
                    previewFrame.minX - 12 - 10
                )
                titleLabel.frame = CGRect(x: 12, y: 8,
                                          width: textWidth, height: 36)
                detailLabel.frame = CGRect(x: 12, y: 45,
                                           width: textWidth, height: 26)
            } else {
                let iconSide = NativeChatCardMetrics.simpleIcon
                iconView.frame = CGRect(
                    x: inset,
                    y: (bubbleView.bounds.height - iconSide) / 2,
                    width: iconSide,
                    height: iconSide
                )
                let textX = iconView.frame.maxX + 10
                let textW = max(1, bubbleView.bounds.width - textX - inset)
                titleLabel.frame = CGRect(
                    x: textX,
                    y: model.detail.isEmpty ? 19 : 9,
                    width: textW,
                    height: 20
                )
                detailLabel.frame = CGRect(
                    x: textX,
                    y: 30,
                    width: textW,
                    height: 16
                )
            }
        case .system:
            break
        }
    }

    private func layoutQuote() {
        let bounds = quoteContainer.bounds
        guard bounds.width > 0, bounds.height > 0 else { return }
        quoteAccent.frame = CGRect(
            x: 0,
            y: ChatFeedMetrics.quoteAccentInset,
            width: ChatFeedMetrics.quoteAccentWidth,
            height: max(
                1,
                bounds.height - ChatFeedMetrics.quoteAccentInset * 2
            )
        )
        let imageVisible = !quoteImageView.isHidden
        let imageWidth = ChatFeedMetrics.quoteImageWidth
        let imageHeight = ChatFeedMetrics.quoteImageHeight
        let trailingReserve = imageVisible
            ? imageWidth + ChatFeedMetrics.quoteImageTrailingGap
            : 0
        quoteImageView.frame = imageVisible
            ? CGRect(
                x: bounds.width - imageWidth
                    - ChatFeedMetrics.quoteImageInset,
                y: (bounds.height - imageHeight) / 2,
                width: imageWidth,
                height: imageHeight
            )
            : .zero
        quoteGlyph.frame = .zero
        let textX = ChatFeedMetrics.quoteHorizontalPadding
        let textWidth = max(
            1,
            bounds.width - textX
                - ChatFeedMetrics.quoteTrailingPadding
                - trailingReserve
        )
        let senderHeight = ceil(quoteSenderLabel.font.lineHeight)
        let textY = ChatFeedMetrics.quoteVerticalPadding
            + senderHeight
            + ChatFeedMetrics.quoteSenderGap
        quoteSenderLabel.frame = CGRect(
            x: textX,
            y: ChatFeedMetrics.quoteVerticalPadding,
            width: textWidth,
            height: senderHeight
        )
        quoteTextLabel.frame = CGRect(
            x: textX,
            y: textY,
            width: textWidth,
            height: max(
                1,
                bounds.height
                    - textY
                    - ChatFeedMetrics.quoteVerticalPadding
            )
        )
    }

    static func size(for model: NativeChatBubbleModel, width: CGFloat) -> CGSize {
        CGSize(width: max(1, width), height: layout(model, width: width).height)
    }

    private struct Layout {
        var height: CGFloat
        var timeFrame: CGRect
        var avatarFrame: CGRect
        var nameFrame: CGRect
        var systemFrame: CGRect
        var bubbleFrame: CGRect
        var selectionFrame: CGRect
        var statusFrame: CGRect
        var asrFrame: CGRect
    }

    private static var timeFont: UIFont {
        ChatFeedMetrics.timeFont
    }

    private static func quoteHeight(_ model: NativeChatBubbleModel,
                                    width: CGFloat) -> CGFloat {
        guard let quote = model.quote else { return 0 }
        let sender = ChatFeedMetrics.quoteSenderFont
        let body = ChatFeedMetrics.quoteBodyFont
        let imageReserve = quote.thumbPath.isEmpty
            ? 0
            : ChatFeedMetrics.quoteImageReserve
        let textWidth = max(
            80,
            width
                - ChatFeedMetrics.bubbleContentInset * 2
                - ChatFeedMetrics.quoteHorizontalPadding
                - ChatFeedMetrics.quoteTrailingPadding
                - imageReserve
        )
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byWordWrapping
        paragraph.alignment = .natural
        paragraph.hyphenationFactor = 0
        let summary = quote.summary.isEmpty ? Tr("[引用]") : quote.summary
        let rect = (summary as NSString).boundingRect(
            with: CGSize(
                width: textWidth,
                height: .greatestFiniteMagnitude
            ),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [
                .font: body,
                .paragraphStyle: paragraph
            ],
            context: nil
        )
        let content = ceil(
            sender.lineHeight
                + ChatFeedMetrics.quoteSenderGap
                + rect.height
                + ChatFeedMetrics.quoteVerticalPadding * 2
        )
        return max(
            quote.thumbPath.isEmpty
                ? ChatFeedMetrics.quoteMinimumHeight
                : ChatFeedMetrics.quoteThumbMinimumHeight,
            content
        )
    }

    private static func timeMetrics() -> (
        font: UIFont,
        bandHeight: CGFloat,
        horizontalPadding: CGFloat,
        topGap: CGFloat,
        bottomGap: CGFloat
    ) {
        let font = ChatFeedMetrics.timeFont
        return (
            font,
            ceil(font.lineHeight)
                + ChatFeedMetrics.timeVerticalPadding * 2,
            ChatFeedMetrics.timeHorizontalPadding,
            ChatFeedMetrics.timeGapTop,
            ChatFeedMetrics.timeGapBottom
        )
    }

    private static func layout(_ model: NativeChatBubbleModel,
                               width: CGFloat) -> Layout {
        let outer = ChatFeedMetrics.outerInset
        let avatarSide = ChatFeedMetrics.avatarSize
        let gap = ChatFeedMetrics.avatarGap
        var y: CGFloat = 0
        var timeFrame = CGRect.zero
        if !model.timeText.isEmpty {
            let time = timeMetrics()
            let measured = (model.timeText as NSString).size(
                withAttributes: [.font: time.font]
            )
            let bandWidth = min(
                max(1, width - outer * 2),
                ceil(measured.width) + time.horizontalPadding * 2
            )
            timeFrame = CGRect(
                x: (width - bandWidth) / 2,
                y: time.topGap,
                width: bandWidth,
                height: time.bandHeight
            )
            y = time.topGap + time.bandHeight + time.bottomGap
        }

        if model.style == .pat {
            let boxWidth = min(340, max(120, width - outer * 2 - 16))
            let rect = Self.nativeSystemText(
                model.title,
                pat: true,
                usesLightSystemInk: model.usesLightSystemInk,
                wallpaperBackdrop: model.usesWallpaperBackdrop
            )
                .boundingRect(
                    with: CGSize(
                        width: boxWidth - 8,
                        height: .greatestFiniteMagnitude
                    ),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    context: nil
                )
            let boxHeight = max(24, ceil(rect.height) + 6)
            let systemFrame = CGRect(
                x: (width - boxWidth) / 2 + 4,
                y: y,
                width: boxWidth - 8,
                height: boxHeight
            )
            return Layout(
                height: ceil(y + boxHeight + model.bottomGap),
                timeFrame: timeFrame,
                avatarFrame: .zero,
                nameFrame: .zero,
                systemFrame: systemFrame,
                bubbleFrame: .zero,
                selectionFrame: model.selectionMode
                    ? CGRect(
                        x: ChatFeedMetrics.selectionInsetX,
                        y: ChatFeedMetrics.selectionInsetY,
                        width: ChatFeedMetrics.selectionSide,
                        height: ChatFeedMetrics.selectionSide
                    )
                    : .zero,
                statusFrame: .zero,
                asrFrame: .zero
            )
        }

        if model.style == .system {
            let maxBoxWidth = min(320, max(100, width - outer * 2))
            let text = model.title as NSString
            let rect = text.boundingRect(
                with: CGSize(width: maxBoxWidth - 24,
                             height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: [.font: UIFont.systemFont(ofSize: 12, weight: .medium)],
                context: nil
            )
            let boxWidth = model.usesWallpaperBackdrop
                ? min(maxBoxWidth, max(80, ceil(rect.width) + 24))
                : maxBoxWidth
            let boxHeight = max(28, ceil(rect.height) + 16)
            let systemFrame = model.isLayoutSpacer
                ? .zero
                : CGRect(
                    x: (width - boxWidth) / 2,
                    y: y,
                    width: boxWidth,
                    height: boxHeight
                )
            return Layout(
                height: ceil(y + boxHeight + model.bottomGap),
                timeFrame: timeFrame,
                avatarFrame: .zero,
                nameFrame: .zero,
                systemFrame: systemFrame,
                bubbleFrame: .zero,
                selectionFrame: model.selectionMode
                    ? CGRect(
                        x: ChatFeedMetrics.selectionInsetX,
                        y: ChatFeedMetrics.selectionInsetY,
                        width: ChatFeedMetrics.selectionSide,
                        height: ChatFeedMetrics.selectionSide
                    )
                    : .zero,
                statusFrame: .zero,
                asrFrame: .zero
            )
        }

        let selectionGutter: CGFloat = model.selectionMode ? 28 : 0
        let contentOuter = outer + selectionGutter
        let availableBubbleWidth: CGFloat =
            width - contentOuter - outer - avatarSide - gap
        let maxBubble: CGFloat = min(
            ChatFeedMetrics.maxBubbleWidth,
            max(1, availableBubbleWidth)
        )
        let nameWidth = max(1, maxBubble)
        let nameHeight: CGFloat
        if model.senderName.isEmpty || !model.showsSenderName {
            nameHeight = 0
        } else {
            nameHeight = max(
                ChatFeedMetrics.senderHeight,
                ceil(ChatFeedMetrics.senderFont.lineHeight) + 3
            )
        }
        let measuredNameWidth = model.senderName.isEmpty
            ? 0
            : ceil((model.senderName as NSString).size(
                withAttributes: [.font: ChatFeedMetrics.senderFont]
            ).width)
        let resolvedNameWidth = model.usesWallpaperBackdrop
            && !model.senderName.isEmpty
            && model.showsSenderName
            ? min(maxBubble, max(44, measuredNameWidth + 12))
            : nameWidth
        let bubbleY = y + nameHeight
        let bubbleSize: CGSize
        switch model.style {
        case .text:
            let paragraph = Self.readableBodyParagraphStyle
            let rect = (model.title as NSString).boundingRect(
                with: CGSize(
                    width: maxBubble
                        - ChatFeedMetrics.textHorizontalPadding * 2,
                             height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: [
                    .font: ChatFeedMetrics.bodyFont,
                    .paragraphStyle: paragraph
                ],
                context: nil
            )
            let quoteBlock = quoteHeight(model, width: maxBubble)
            let textBubbleWidth = quoteBlock > 0
                ? maxBubble
                : min(
                    maxBubble,
                    max(
                        44,
                        ceil(rect.width)
                            + ChatFeedMetrics.textHorizontalPadding * 2
                    )
                )
            bubbleSize = CGSize(
                width: textBubbleWidth,
                height: max(
                    ChatFeedMetrics.minimumBubbleHeight,
                    ceil(rect.height)
                        + ChatFeedMetrics.textVerticalPadding * 2
                )
                    + (quoteBlock > 0 ? quoteBlock + 7 : 0)
            )
        case .media:
            let imageWidth = max(1, model.imageSize.width)
            let imageHeight = max(1, model.imageSize.height)
            let widthScale = maxBubble / imageWidth
            let heightScale =
                ChatMediaBubbleSizing.maximumHeight / imageHeight
            let scale = min(1, min(widthScale, heightScale))
            bubbleSize = CGSize(
                width: max(1, (model.imageSize.width * scale).rounded()),
                height: max(1, (model.imageSize.height * scale).rounded())
            )
        case .audio:
            bubbleSize = CGSize(width: min(180, maxBubble), height: 42)
        case .file:
            bubbleSize = CGSize(
                width: min(NativeChatCardMetrics.width, maxBubble),
                height: NativeChatCardMetrics.compactHeight
            )
        case .card:
            let cardWidth = min(NativeChatCardMetrics.width, maxBubble)
            if model.isUserCard {
                bubbleSize = CGSize(
                    width: cardWidth,
                    height: NativeUserCardMetrics.height
                )
            } else if model.chatRecord {
                bubbleSize = CGSize(
                    width: cardWidth,
                    height: NativeChatCardMetrics.chatRecordHeight
                )
            } else if !model.footerTitle.isEmpty {
                bubbleSize = CGSize(
                    width: cardWidth,
                    height: NativeChatCardMetrics.richHeight
                )
            } else if model.linkURL.isEmpty && model.latitude == nil {
                bubbleSize = CGSize(
                    width: cardWidth,
                    height: NativeChatCardMetrics.simpleHeight
                )
            } else {
                bubbleSize = CGSize(
                    width: cardWidth,
                    height: NativeChatCardMetrics.linkHeight
                )
            }
        case .pat:
            let attributed = nativeSystemText(
                model.title,
                pat: true,
                background: UIColor(ChatTheme.bubbleOther)
            )
            let rect = attributed.boundingRect(
                with: CGSize(
                    width: max(1, maxBubble - 24),
                    height: .greatestFiniteMagnitude
                ),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                context: nil
            )
            bubbleSize = CGSize(
                width: min(maxBubble, max(80, ceil(rect.width) + 24)),
                height: max(34, ceil(rect.height) + 20)
            )
        case .system:
            bubbleSize = .zero
        }
        let bubbleX: CGFloat = model.mine
            ? width - outer - avatarSide - gap - bubbleSize.width
            : contentOuter + avatarSide + gap
        let avatarX = model.mine
            ? width - outer - avatarSide
            : contentOuter
        let avatarFrame = CGRect(
            x: avatarX,
            y: y,
            width: avatarSide,
            height: avatarSide
        )
        let nameFrame = CGRect(
            x: bubbleX + ChatFeedMetrics.senderNameInset,
            y: y,
            width: max(1, resolvedNameWidth),
            height: nameHeight
        )
        let bubbleFrame = CGRect(
            x: bubbleX,
            y: bubbleY,
            width: bubbleSize.width,
            height: bubbleSize.height
        )
        let hasStatus = !model.deliveryText.isEmpty || model.failed
        let hasASR = !model.asrText.isEmpty || model.asrBusy
        let statusHeight: CGFloat = hasStatus
            ? (model.failed
                ? ChatFeedMetrics.failedStatusHeight
                : ChatFeedMetrics.statusHeight)
            : 0
        let asrHeight: CGFloat = hasASR ? ChatFeedMetrics.asrHeight : 0
        let statusGap = hasStatus ? ChatFeedMetrics.statusGap : 0
        let asrGap: CGFloat = hasASR ? ChatFeedMetrics.asrGap : 0
        let statusText = model.failed
            ? (model.failureText.isEmpty
                ? Tr("发送失败 · 长按重试")
                : model.failureText)
            : model.deliveryText
        let statusTextWidth = ceil(
            (statusText as NSString).size(
                withAttributes: [.font: ChatFeedMetrics.statusFont]
            ).width
        )
        let statusWidth = model.usesWallpaperBackdrop && !model.failed
            ? min(bubbleFrame.width, max(36, statusTextWidth + 12))
            : bubbleFrame.width
        let statusX = model.mine
            ? bubbleFrame.maxX - statusWidth
            : bubbleFrame.minX
        let statusFrame = hasStatus
            ? CGRect(
                x: statusX,
                y: bubbleFrame.maxY + statusGap,
                width: statusWidth,
                height: statusHeight
            )
            : .zero
        let asrFrame = hasASR
            ? CGRect(
                x: bubbleFrame.minX,
                y: bubbleFrame.maxY + statusGap
                    + statusHeight + asrGap,
                width: bubbleFrame.width,
                height: asrHeight
            )
            : .zero
        let contentHeight = nameHeight + bubbleSize.height
            + statusGap + statusHeight
            + (hasASR ? asrGap + asrHeight : 0)
        let height = max(avatarSide, contentHeight) + model.bottomGap
        let selectionFrame = model.selectionMode
            ? CGRect(
                x: ChatFeedMetrics.selectionInsetX,
                y: y + ChatFeedMetrics.selectionInsetY,
                width: ChatFeedMetrics.selectionSide,
                height: ChatFeedMetrics.selectionSide
            )
            : .zero
        return Layout(
            height: ceil(y + height),
            timeFrame: timeFrame,
            avatarFrame: avatarFrame,
            nameFrame: nameFrame,
            systemFrame: .zero,
            bubbleFrame: bubbleFrame,
            selectionFrame: selectionFrame,
            statusFrame: statusFrame,
            asrFrame: asrFrame
        )
    }

    private func nativeBodyText(_ model: NativeChatBubbleModel,
                                color: UIColor,
                                linkColor: UIColor) -> NSAttributedString {
        let baseFont = ChatFeedMetrics.bodyFont
        let mentionFont = ChatFeedMetrics.bodyEmphasisFont
        let monoFont = ChatFeedMetrics.monoBodyFont
        let paragraph = Self.readableBodyParagraphStyle
        let base: [NSAttributedString.Key: Any] = [
            .font: baseFont,
            .foregroundColor: color,
            .paragraphStyle: paragraph
        ]
        let raw = model.title
        let allowsInlineLinks = Self.hasInlineLinkCandidate(raw)
        if !raw.contains("@"),
           !allowsInlineLinks,
           !raw.contains("\n"),
           !RichText.looksLikeCode(raw) {
            return NSAttributedString(string: raw, attributes: base)
        }
        let mentionColor = model.mentionsCurrentUser
            ? UIColor(ChatTheme.mentionMeOnMine)
            : linkColor
        let output = NSMutableAttributedString()
        let lines = raw.split(separator: "\n",
                              omittingEmptySubsequences: false)
        let mentionRegex = Self.mentionRegex
        let detector: NSDataDetector? = allowsInlineLinks
            ? try? NSDataDetector(
                types: NSTextCheckingResult.CheckingType.link.rawValue
            )
            : nil
        for (index, sub) in lines.enumerated() {
            let line = String(sub)
            let attributed = NSMutableAttributedString(
                string: line,
                attributes: base
            )
            if RichText.looksLikeCode(line) {
                attributed.addAttribute(
                    .font,
                    value: monoFont,
                    range: NSRange(location: 0, length: attributed.length)
                )
            } else {
                let source = line as NSString
                let lineRange = NSRange(location: 0, length: source.length)
                if line.contains("@") {
                    mentionRegex?.enumerateMatches(
                        in: line,
                        options: [],
                        range: lineRange
                    ) { result, _, _ in
                        guard let range = result?.range else { return }
                        attributed.addAttributes([
                            .font: mentionFont,
                            .foregroundColor: mentionColor,
                            .backgroundColor: mentionColor
                                .withAlphaComponent(0.10)
                        ], range: range)
                    }
                }
                if allowsInlineLinks {
                    detector?.enumerateMatches(
                        in: line,
                        options: [],
                        range: lineRange
                    ) { result, _, _ in
                        guard let result,
                              let url = result.url,
                              ["http", "https"].contains(
                                url.scheme?.lowercased() ?? ""
                              ),
                              !RichText.looksBadLink(url) else { return }
                        attributed.addAttributes([
                            .link: url,
                            .foregroundColor: linkColor,
                            .underlineStyle: NSUnderlineStyle.single.rawValue
                        ], range: result.range)
                    }
                }
            }
            output.append(attributed)
            if index < lines.count - 1 {
                output.append(NSAttributedString(string: "\n", attributes: base))
            }
        }
        return output
    }

    private static func nativeSystemText(
        _ text: String,
        pat: Bool,
        background: UIColor = .clear,
        usesLightSystemInk: Bool? = nil,
        wallpaperBackdrop: Bool = false
    ) -> NSAttributedString {
        let baseFont = UIFontMetrics(forTextStyle: .footnote).scaledFont(
            for: .systemFont(ofSize: 12, weight: .medium)
        )
        let emphasisFont = UIFontMetrics(forTextStyle: .footnote).scaledFont(
            for: .systemFont(ofSize: 12, weight: .semibold)
        )
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineSpacing = 1.5
        let palette: (ink: UIColor, accent: UIColor)
        var baseColor: UIColor
        let friendAccepted = !pat
            && (text.contains("已成为朋友")
                || text.contains("已成为好友"))
        let friendAccent: UIColor
        if ChatTheme.usesClearGlass {
            palette = (
                ink: UIColor(hex: 0x0A0B0C),
                accent: UIColor(hex: 0x0A0B0C)
            )
            baseColor = pat
                ? UIColor(hex: 0x0A0B0C)
                : UIColor(hex: 0x111315).withAlphaComponent(0.58)
            friendAccent = UIColor(hex: 0x0A0B0C)
        } else {
            let light = usesLightSystemInk ?? false
            let patInk = light
                ? UIColor.white.withAlphaComponent(0.98)
                : UIColor(hex: 0x17191C)
            let patAccent = light
                ? UIColor(hex: 0xFFD98A)
                : UIColor(hex: 0x9B4A00)
            let primary = patInk
            let secondary = light
                ? UIColor.white.withAlphaComponent(0.78)
                : UIColor(hex: 0x60666D)
            palette = pat
                ? (patInk, patAccent)
                : (
                    wallpaperBackdrop ? primary : secondary,
                    patAccent
                )
            baseColor = pat
                ? patInk
                : (wallpaperBackdrop ? primary : secondary)
            friendAccent = light
                ? UIColor(hex: 0x72DFC0)
                : UIColor(hex: 0x177A64)
            if friendAccepted {
                baseColor = light
                    ? UIColor.white.withAlphaComponent(0.78)
                    : UIColor(hex: 0x365C52)
            }
        }
        let attributed = NSMutableAttributedString(
            string: text,
            attributes: [
                .font: baseFont,
                .foregroundColor: baseColor,
                .paragraphStyle: paragraph
            ]
        )
        if pat {
            attributed.insert(
                NSAttributedString(
                    string: "✦ ",
                    attributes: [
                        .font: emphasisFont,
                        .foregroundColor: palette.accent
                    ]
                ),
                at: 0
            )
            let source = text as NSString
            let range = source.range(of: "拍了拍")
            if range.location != NSNotFound {
                attributed.addAttributes(
                    [
                        .font: emphasisFont,
                        .foregroundColor: palette.accent
                    ],
                    range: NSRange(
                        location: range.location + 2,
                        length: range.length
                    )
                )
            }
        }
        let rules: [([String], UIColor)] = [
            (["邀请", "加入了群聊", "加入"], .systemGreen),
            (["已成为朋友", "已成为好友"], friendAccent),
            (["移出", "退出", "踢出", "撤回"], UIColor(hex: 0xFF3B30)),
            (["解散", "删除", "拉黑", "黑名单"], .systemRed),
            (["禁言", "全员禁言"], UIColor.systemOrange),
            (["通话", "语音通话", "视频通话"], .systemBlue),
            (["公告", "修改群名", "改名"], .systemGreen)
        ]
        let source = text as NSString
        let full = NSRange(location: 0, length: source.length)
        for (words, color) in rules {
            for word in words {
                var search = full
                while search.length > 0 {
                    let range = source.range(
                        of: word,
                        options: [],
                        range: search
                    )
                    guard range.location != NSNotFound else { break }
                    let friendWord = word == "已成为朋友"
                        || word == "已成为好友"
                    let highlightAlpha: CGFloat = friendWord
                        ? ((usesLightSystemInk ?? false) ? 0.18 : 0.11)
                        : 0.10
                    attributed.addAttributes([
                        .font: emphasisFont,
                        .foregroundColor: color,
                        .backgroundColor: color.withAlphaComponent(
                            highlightAlpha
                        )
                    ], range: range)
                    let next = NSMaxRange(range)
                    guard next < NSMaxRange(search) else { break }
                    search = NSRange(
                        location: next,
                        length: NSMaxRange(search) - next
                    )
                }
            }
        }
        return attributed
    }

    private static func chatRecordPreviewText(
        _ raw: String,
        primary: UIColor,
        secondary: UIColor
    ) -> NSAttributedString {
        let baseFont = UIFontMetrics(forTextStyle: .footnote).scaledFont(
            for: .systemFont(ofSize: 12.5, weight: .regular)
        )
        let nameFont = UIFontMetrics(forTextStyle: .footnote).scaledFont(
            for: .systemFont(ofSize: 12, weight: .semibold)
        )
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byTruncatingTail
        paragraph.lineSpacing = 1.6
        let output = NSMutableAttributedString()
        let lines = raw.split(
            separator: "\n",
            omittingEmptySubsequences: false
        ).filter { !String($0).trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty }.prefix(3)
        for (index, value) in lines.enumerated() {
            let line = String(value)
            if let colon = line.firstIndex(where: {
                $0 == ":" || $0 == "："
            }) {
                let name = String(line[..<colon])
                let content = String(line[line.index(after: colon)...])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                output.append(NSAttributedString(
                    string: name + "：",
                    attributes: [
                        .font: nameFont,
                        .foregroundColor: primary.withAlphaComponent(0.92),
                        .paragraphStyle: paragraph
                    ]
                ))
                output.append(NSAttributedString(
                    string: content,
                    attributes: [
                        .font: baseFont,
                        .foregroundColor: secondary.withAlphaComponent(0.96),
                        .paragraphStyle: paragraph
                    ]
                ))
            } else {
                output.append(NSAttributedString(
                    string: line,
                    attributes: [
                        .font: baseFont,
                        .foregroundColor: secondary.withAlphaComponent(0.96),
                        .paragraphStyle: paragraph
                    ]
                ))
            }
            if index < lines.count - 1 {
                output.append(NSAttributedString(
                    string: "\n",
                    attributes: [
                        .font: baseFont,
                        .paragraphStyle: paragraph
                    ]
                ))
            }
        }
        return output
    }

    private static func patPalette(on background: UIColor)
        -> (ink: UIColor, accent: UIColor) {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        guard background.getRed(
            &red,
            green: &green,
            blue: &blue,
            alpha: &alpha
        ) else {
            return (
                UIColor.label,
                UIColor(Color.dyn(0x9B4A00, 0xFFC56B))
            )
        }
        func linear(_ value: CGFloat) -> CGFloat {
            value <= 0.04045
                ? value / 12.92
                : pow((value + 0.055) / 1.055, 2.4)
        }
        let luminance = 0.2126 * linear(red)
            + 0.7152 * linear(green)
            + 0.0722 * linear(blue)
        if luminance < 0.42 {
            return (UIColor.white.withAlphaComponent(0.96),
                    UIColor(hex: 0xFFC56B))
        }
        return (UIColor(hex: 0x1C1D1F),
                UIColor(hex: 0x9B4A00))
    }

    func textView(
        _ textView: UITextView,
        shouldInteractWith URL: URL,
        in characterRange: NSRange,
        interaction: UITextItemInteraction
    ) -> Bool {
        onOpenURL?(URL)
        return false
    }

    private enum ChatImageSource {
        case shared
        case sticker(animated: Bool)
    }

    private func resetImageLoad(dropImage: Bool = false) {
        imageRetryTask?.cancel()
        imageRetryTask = nil
        imageRetryCount = 0
        imageLoadInFlight = false
        if dropImage {
            imageView.image = nil
        }
    }

    private func loadImage(_ path: String) {
        if model?.sticker == true {
            loadSticker(path)
            return
        }
        let key = ImageCacheKey.stablePath(path)
        guard !key.isEmpty else { return }
        if requestedImage != key {
            resetImageLoad()
            imageToken = UUID()
            imageView.image = cachedChatThumbnail(for: key)
            requestedImage = key
        }
        if let hit = ImageStore.shared.getBestAvailable(path) {
            resetImageLoad()
            imageToken = UUID()
            imageView.image = hit
            return
        }
        if imageView.image == nil {
            imageView.image = cachedChatThumbnail(for: key)
        }
        if imageLoadInFlight || imageRetryTask != nil { return }
        if imageRetryCount > 0 { imageRetryCount = 0 }
        startImageLoad(path: path, key: key, source: .shared)
    }

    private func startImageLoad(path: String,
                                key: String,
                                source: ChatImageSource) {
        let token = UUID()
        imageToken = token
        imageLoadInFlight = true
        Task { [weak self] in
            let image: UIImage?
            switch source {
            case .shared:
                image = await ImageStore.shared.loadImage(path, maxSide: 720)
            case .sticker(let animated):
                let cachedData = await Task.detached(priority: .utility) {
                    StickerDiskCache.shared.data(for: path)
                }.value
                var decoded: UIImage?
                if let cachedData {
                    decoded = await StickerImageCache.decodeAsync(
                        cachedData,
                        animated: animated
                    )
                    if decoded == nil {
                        await Task.detached(priority: .utility) {
                            StickerDiskCache.shared.remove(for: path)
                        }.value
                    }
                }
                if decoded == nil,
                   let url = API.shared.assetURL(path),
                   let remote = try? await API.shared.assetData(url),
                   let remoteImage = await StickerImageCache.decodeAsync(
                       remote,
                       animated: animated
                   ) {
                    decoded = remoteImage
                    if !url.isFileURL {
                        await Task.detached(priority: .utility) {
                            StickerDiskCache.shared.store(remote, for: path)
                        }.value
                    }
                }
                image = decoded
            }
            await MainActor.run {
                guard let self,
                      self.imageToken == token,
                      self.requestedImage == key else { return }
                self.imageLoadInFlight = false
                if let image {
                    self.imageRetryTask?.cancel()
                    self.imageRetryTask = nil
                    self.imageRetryCount = 0
                    if case .sticker(let animated) = source {
                        StickerImageCache.shared.put(
                            path,
                            image,
                            animated: animated
                        )
                    }
                    self.imageView.image = image
                } else {
                    self.scheduleImageRetry(
                        path: path,
                        key: key,
                        source: source,
                        token: token
                    )
                }
            }
        }
    }

    private func scheduleImageRetry(path: String,
                                    key: String,
                                    source: ChatImageSource,
                                    token: UUID) {
        guard imageRetryCount < 3 else { return }
        imageRetryCount += 1
        let delay = UInt64(1 << (imageRetryCount - 1)) * 900_000_000
        imageRetryTask?.cancel()
        imageRetryTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: delay)
            guard let self else { return }
            self.imageRetryTask = nil
            guard !Task.isCancelled,
                  self.imageToken == token,
                  self.requestedImage == key,
                  self.imageView.image == nil,
                  self.window != nil else { return }
            self.startImageLoad(path: path, key: key, source: source)
        }
    }

    /// Chat media gets a small durable thumbnail in addition to the full local
    /// copy. A visible legacy image can therefore paint before the async sharp
    /// decode finishes instead of showing an empty grey frame.
    private func cachedChatThumbnail(for key: String) -> UIImage? {
        guard !key.isEmpty else { return nil }
        let thumbKey = key + "#chat-thumb"
        if let hit = ImageStore.shared.get(thumbKey) { return hit }
        if let data = ImageStore.shared.diskRead(thumbKey),
           let image = UIImage(data: data) {
            ImageStore.shared.put(thumbKey, image)
            return image
        }
        if let data = ImageStore.shared.diskRead(key) ?? LocalStore.read(key),
           let image = RemoteImage.downsampled(data, maxSide: 360)
                ?? UIImage(data: data) {
            ImageStore.shared.put(thumbKey, image)
            return image
        }
        return nil
    }

    private func persistChatImage(_ image: UIImage, key: String) async {
        guard !key.isEmpty else { return }
        await Task.detached(priority: .utility) {
            guard let display = image.resizedJPEG(maxSide: 720, quality: 0.82)
            else { return }
            LocalStore.keep(key, data: display)
            ImageStore.shared.diskWrite(key, display)
            if let thumb = image.resizedJPEG(maxSide: 360, quality: 0.72) {
                ImageStore.shared.diskWrite(key + "#chat-thumb", thumb)
            }
        }.value
    }

    private func loadVideoFrame(_ path: String) {
        let url = URL(fileURLWithPath: path)
        guard url.isFileURL,
              FileManager.default.fileExists(atPath: url.path) else {
            imageView.image = nil
            return
        }
        let cacheKey = "video-frame:" + path
        if let cached = ImageStore.shared.get(cacheKey) {
            imageToken = UUID()
            requestedImage = path
            imageView.image = cached
            return
        }
        if requestedImage == path, imageView.image != nil { return }
        let token = UUID()
        imageToken = token
        if requestedImage != path {
            imageView.image = nil
        }
        requestedImage = path
        Task {
            guard let image = await MediaTool.firstFrame(url) else { return }
            await MainActor.run {
                guard self.imageToken == token,
                      self.requestedImage == path else { return }
                ImageStore.shared.put(cacheKey, image)
                self.imageView.image = image
            }
        }
    }

    private func loadQuoteImage(_ path: String) {
        let key = ImageCacheKey.stablePath(path)
        guard !key.isEmpty else { return }
        let token = UUID()
        quoteImageToken = token
        quoteImageView.image = cachedChatThumbnail(for: key)
        if let hit = ImageStore.shared.getBestAvailable(path) {
            quoteImageView.image = hit
            return
        }
        Task {
            var data = await Task.detached(priority: .userInitiated) {
                ImageStore.shared.diskRead(key)
            }.value
            if data == nil, let url = API.shared.assetURL(path) {
                data = try? await API.shared.imageData(url)
            }
            guard let data else { return }
            let image = await Task.detached(priority: .userInitiated) {
                RemoteImage.downsampled(data, maxSide: 240) ?? UIImage(data: data)
            }.value
            guard let image else { return }
            ImageStore.shared.put(key + "#quote", image)
            await MainActor.run {
                guard self.quoteImageToken == token else { return }
                self.quoteImageView.image = image
                self.layoutQuote()
            }
            await persistChatImage(image, key: key)
        }
    }

    private func loadGalleryImages(activePage: Int) {
        guard let model,
              model.galleryPaths.count > 1,
              model.style == .media,
              !model.sticker else { return }
        let total = model.galleryPaths.count
        let visibleCount = ChatAlbumStackLayout.visibleCount(for: total)
        let cellToken = galleryToken
        for offset in 0..<visibleCount {
            let pathIndex = (activePage + offset) % total
            let viewIndex = pathIndex % galleryViews.count
            let path = model.galleryPaths[pathIndex]
            guard galleryViewPaths[viewIndex] != path else { continue }

            let view = galleryViews[viewIndex]
            view.transform = .identity
            let token = UUID()
            galleryViewPaths[viewIndex] = path
            galleryViewTokens[viewIndex] = token
            let key = ImageCacheKey.stablePath(path)
            guard !key.isEmpty else {
                view.image = nil
                continue
            }
            view.image = cachedChatThumbnail(for: key)
            if let cached = ImageStore.shared.getBestAvailable(path) {
                view.image = cached
                continue
            }
            Task {
                guard let image = await ImageStore.shared.loadImage(
                    path,
                    maxSide: 720
                ) else { return }
                await MainActor.run {
                    guard self.galleryToken == cellToken,
                          self.galleryViewPaths[viewIndex] == path,
                          self.galleryViewTokens[viewIndex] == token
                    else { return }
                    self.galleryViews[viewIndex].image = image
                }
            }
        }
    }

    private func loadFooterIcon(_ path: String) {
        cardFooterIcon.image = nil
        let key = ImageCacheKey.stablePath(path)
        guard !key.isEmpty else { return }
        let token = UUID()
        footerIconToken = token
        if let image = ImageStore.shared.getBestAvailable(path) {
            cardFooterIcon.image = image
            return
        }
        Task {
            var data = await Task.detached(priority: .utility) {
                ImageStore.shared.diskRead(key)
            }.value
            if data == nil, let url = API.shared.assetURL(path) {
                data = try? await API.shared.imageData(url)
            }
            guard let data else { return }
            let image = await Task.detached(priority: .utility) {
                RemoteImage.downsampled(data, maxSide: 96) ?? UIImage(data: data)
            }.value
            guard let image else { return }
            ImageStore.shared.put(key + "#footer", image)
            await MainActor.run {
                guard self.footerIconToken == token else { return }
                self.cardFooterIcon.image = image
            }
        }
    }

    private func loadGroupInviteInviterAvatar(_ path: String) {
        let clean = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let token = UUID()
        inviterAvatarToken = token
        groupInviteInviterAvatarView.image = nil
        if let cached = ImageStore.shared.getBestAvailable(clean) {
            groupInviteInviterAvatarView.image = cached
            return
        }
        Task {
            let image = await ImageStore.shared.loadImage(clean, maxSide: 80)
            await MainActor.run {
                guard let image, self.inviterAvatarToken == token else {
                    return
                }
                self.groupInviteInviterAvatarView.image = image
            }
        }
    }

    private func loadSticker(_ path: String) {
        guard !path.isEmpty else { return }
        let animated = path.lowercased().hasSuffix(".gif")
        if animated, let cached = StickerImageCache.shared.getAnimated(path) {
            resetImageLoad()
            imageToken = UUID()
            requestedImage = path
            imageView.image = cached
            return
        }
        if !animated, let cached = StickerImageCache.shared.get(path) {
            resetImageLoad()
            imageToken = UUID()
            requestedImage = path
            imageView.image = cached
            return
        }
        if requestedImage != path {
            resetImageLoad(dropImage: true)
            imageToken = UUID()
            requestedImage = path
        }
        if imageLoadInFlight || imageRetryTask != nil { return }
        if imageRetryCount > 0 { imageRetryCount = 0 }
        startImageLoad(
            path: path,
            key: path,
            source: .sticker(animated: animated)
        )
    }

    private func loadLinkPreview(_ raw: String) {
        guard let url = URL(string: raw) else { return }
        let token = UUID()
        linkToken = token
        Task {
            let preview = await ChatWebLinkPreviewStore.shared.preview(for: url)
            guard linkToken == token else { return }
            if !preview.title.isEmpty {
                titleLabel.text = preview.title
            }
            if !preview.description.isEmpty {
                detailLabel.text = preview.description
            }
            if let image = preview.image {
                imageView.image = image
                imageView.contentMode = .scaleAspectFill
                iconView.isHidden = true
            }
        }
    }

    private func loadMapSnapshot(latitude: Double, longitude: Double) {
        let key = String(format: "%.4f,%.4f", latitude, longitude) as NSString
        if let hit = Self.mapCache.object(forKey: key) {
            imageView.image = hit
            iconView.isHidden = true
            return
        }
        let token = UUID()
        mapToken = token
        Task {
            let options = MKMapSnapshotter.Options()
            options.region = MKCoordinateRegion(
                center: CLLocationCoordinate2D(
                    latitude: latitude,
                    longitude: longitude
                ),
                span: MKCoordinateSpan(
                    latitudeDelta: 0.005,
                    longitudeDelta: 0.005
                )
            )
            options.size = CGSize(width: 120, height: 120)
            options.scale = UIScreen.main.scale
            options.mapType = .standard
            options.traitCollection = traitCollection
            guard let snapshot = try? await MKMapSnapshotter(options: options)
                .start(),
                mapToken == token else { return }
            let marked = Self.markedMapSnapshot(
                snapshot.image,
                size: CGSize(width: 120, height: 120)
            )
            Self.mapCache.setObject(marked, forKey: key)
            imageView.image = marked
            iconView.isHidden = true
        }
    }

    private static func markedMapSnapshot(_ image: UIImage,
                                          size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius: CGFloat = 8.5
            let pin = UIBezierPath()
            pin.move(to: CGPoint(x: center.x, y: center.y + 17))
            pin.addLine(to: CGPoint(x: center.x - radius, y: center.y + 1))
            pin.addArc(
                withCenter: CGPoint(x: center.x, y: center.y - 2),
                radius: radius,
                startAngle: .pi,
                endAngle: 0,
                clockwise: true
            )
            pin.close()
            UIColor(LocationVisual.accent).setFill()
            pin.fill()
            UIColor.white.setStroke()
            pin.lineWidth = 2.2
            pin.stroke()
            let dot = UIBezierPath(
                ovalIn: CGRect(
                    x: center.x - 2.7,
                    y: center.y - 5,
                    width: 5.4,
                    height: 5.4
                )
            )
            UIColor.white.setFill()
            dot.fill()
        }
    }

    private func loadFileThumbnail(_ remotePath: String, name: String) {
        let token = UUID()
        imageToken = token
        Task {
            let local: URL?
            if let direct = LocalStore.localURL(remotePath),
               FileManager.default.fileExists(atPath: direct.path) {
                local = direct
            } else {
                local = RemoteFileCache.localFile(
                    path: remotePath,
                    preferredName: name
                )?.local
            }
            guard let local,
                  FileManager.default.fileExists(atPath: local.path) else {
                return
            }
            let request = QLThumbnailGenerator.Request(
                fileAt: local,
                size: CGSize(width: 120, height: 120),
                scale: UIScreen.main.scale,
                representationTypes: .thumbnail
            )
            guard let representation = try? await QLThumbnailGenerator.shared
                .generateBestRepresentation(for: request),
                imageToken == token else { return }
            imageView.image = representation.uiImage
            iconView.isHidden = true
        }
    }

    private func fileAccent(_ name: String) -> UIColor {
        switch (name as NSString).pathExtension.lowercased() {
        case "pdf":
            return UIColor(hex: 0xE5483F)
        case "doc", "docx", "pages", "rtf", "txt", "md":
            return UIColor(hex: 0x3478F6)
        case "xls", "xlsx", "numbers", "csv":
            return UIColor(hex: 0x28A35A)
        case "ppt", "pptx", "key":
            return UIColor(hex: 0xF08A24)
        case "zip", "rar", "7z":
            return UIColor(hex: 0x8B5CF6)
        case "mp3", "wav", "m4a", "aac":
            return UIColor(hex: 0xF2557E)
        default:
            return .systemBlue
        }
    }

    private func applySelectionVisual(
        selected: Bool,
        animated: Bool
    ) {
        let inSelectionMode = model?.selectionMode == true
        let dimmed: CGFloat = inSelectionMode && !selected ? 0.84 : 1
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        selectionAnimator?.stopAnimation(true)
        selectionAnimator = nil
        selectionView.layer.removeAllAnimations()
        selectionGlowView.layer.removeAllAnimations()
        let apply = {
            self.selectionView.image = self.selectionImage(
                selected: selected
            )
            self.selectionView.transform = .identity
            self.selectionView.alpha = 1
            self.selectionGlowView.alpha = inSelectionMode && selected
                ? 1
                : 0
            self.selectionGlowView.transform = .identity
            self.bubbleView.alpha = dimmed
            self.avatarView.alpha = dimmed
            self.systemLabel.alpha = dimmed
            self.nameLabel.alpha = dimmed
        }
        guard animated, !reduceMotion else {
            UIView.performWithoutAnimation(apply)
            return
        }
        selectionView.alpha = 0.72
        selectionView.transform = CGAffineTransform(
            scaleX: selected ? 0.74 : 0.88,
            y: selected ? 0.74 : 0.88
        )
        let timing = UISpringTimingParameters(
            dampingRatio: selected ? 0.74 : 0.86,
            initialVelocity: CGVector(
                dx: 0,
                dy: selected ? 0.28 : 0.12
            )
        )
        let animator = UIViewPropertyAnimator(
            duration: selected ? 0.36 : 0.28,
            timingParameters: timing
        )
        animator.addAnimations(apply)
        animator.addCompletion { [weak self] _ in
            self?.selectionAnimator = nil
        }
        selectionAnimator = animator
        animator.startAnimation()
    }

    @objc private func handleTap() {
        guard let id = model?.id else { return }
        if model?.selectionMode == true {
            let next = !(model?.selected ?? false)
            model?.selected = next
            applySelectionVisual(selected: next, animated: true)
        }
        onTap?(id)
    }

    func updateSelection(_ selected: Bool) {
        guard model?.selected != selected else { return }
        model?.selected = selected
        applySelectionVisual(selected: selected, animated: true)
    }

    private func applyReactionAppearance(dark: Bool) {
        let surface = dark
            ? UIColor(hex: 0x2C2C2E)
            : UIColor(hex: 0xF7F7FA)
        let border = (
            dark
                ? UIColor.white.withAlphaComponent(0.18)
                : UIColor.black.withAlphaComponent(0.065)
        ).cgColor
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        reactionPill.backgroundColor = surface
        reactionPill.layer.borderColor = border
        reactionPill.layer.shadowOpacity = dark ? 0.28 : 0.12
        reactionLobeOuter.fillColor = surface.cgColor
        reactionLobeInner.fillColor = surface.cgColor
        reactionLobeOuter.strokeColor = border
        reactionLobeInner.strokeColor = border
        reactionBack.layer.shadowOpacity = dark ? 0.38 : 0.16
        reactionBurst.strokeColor = (
            dark
                ? UIColor.white.withAlphaComponent(0.54)
                : UIColor(hex: 0x0A84FF).withAlphaComponent(0.30)
        ).cgColor
        CATransaction.commit()
    }

    func updateReaction(_ reaction: String) {
        let previous = model?.reaction ?? ""
        let wasEmpty = previous.isEmpty
        let changed = previous != reaction
        let direction: CGFloat = model?.mine == true ? 1 : -1
        reactionAnimationGeneration &+= 1
        let generation = reactionAnimationGeneration
        model?.reaction = reaction
        reactionLabel.text = reaction
        reactionBack.layer.removeAllAnimations()
        reactionPill.layer.removeAllAnimations()
        reactionLabel.layer.removeAllAnimations()
        reactionBurst.removeAllAnimations()
        bubbleView.layer.removeAnimation(
            forKey: "xingyan.reaction.bubble-bounce"
        )

        guard !reaction.isEmpty else {
            guard changed, !UIAccessibility.isReduceMotionEnabled else {
                reactionBack.isHidden = true
                reactionBack.alpha = 1
                reactionBack.transform = .identity
                reactionPill.isHidden = true
                reactionPill.alpha = 1
                reactionPill.transform = .identity
                reactionLabel.alpha = 1
                reactionLabel.transform = .identity
                reactionBurst.isHidden = true
                reactionBurst.opacity = 0
                return
            }
            let collapse = CGAffineTransform(
                scaleX: 0.54,
                y: 0.54
            ).translatedBy(
                x: direction * 4,
                y: 4
            )
            UIView.animate(
                withDuration: 0.17,
                delay: 0,
                options: [
                    .allowUserInteraction,
                    .beginFromCurrentState,
                    .curveEaseIn
                ]
            ) {
                self.reactionBack.transform = collapse
                self.reactionBack.alpha = 0
                self.reactionPill.transform = collapse
                self.reactionPill.alpha = 0
                self.reactionLabel.transform = CGAffineTransform(
                    scaleX: 0.48,
                    y: 0.48
                )
                self.reactionLabel.alpha = 0
                self.reactionBurst.isHidden = true
                self.reactionBurst.opacity = 0
            } completion: { _ in
                guard generation == self.reactionAnimationGeneration,
                      self.model?.reaction.isEmpty == true else {
                    return
                }
                self.reactionBack.isHidden = true
                self.reactionBack.alpha = 1
                self.reactionBack.transform = .identity
                self.reactionPill.isHidden = true
                self.reactionPill.alpha = 1
                self.reactionPill.transform = .identity
                self.reactionLabel.alpha = 1
                self.reactionLabel.transform = .identity
            }
            return
        }

        reactionBack.isHidden = false
        reactionBack.alpha = 1
        reactionBack.transform = .identity
        reactionPill.isHidden = false
        reactionPill.alpha = 1
        reactionPill.transform = .identity
        reactionLabel.alpha = 1
        reactionLabel.transform = .identity
        reactionBurst.isHidden = true
        reactionBurst.opacity = 0
        setNeedsLayout()
        layoutIfNeeded()

        guard changed else { return }
        guard !UIAccessibility.isReduceMotionEnabled else {
            return
        }

        let pillowStart = CGAffineTransform(
            scaleX: 0.54,
            y: 0.54
        ).translatedBy(
            x: direction * 6,
            y: 5
        )
        reactionBack.transform = CGAffineTransform(
            scaleX: 0.64,
            y: 0.64
        ).translatedBy(
            x: direction * 3,
            y: 4
        )
        reactionPill.transform = pillowStart
        reactionBack.alpha = 0
        reactionPill.alpha = 0
        reactionLabel.alpha = 0.25
        reactionLabel.transform = CGAffineTransform(
            scaleX: 0.42,
            y: 0.42
        ).rotated(by: direction * -0.16)

        reactionBurst.isHidden = false
        let burstOpacity = CAKeyframeAnimation(keyPath: "opacity")
        burstOpacity.values = [0, 0.92, 0]
        burstOpacity.keyTimes = [0, 0.18, 1]
        burstOpacity.duration = 0.46
        burstOpacity.timingFunctions = [
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .easeOut)
        ]
        let burstScale = CAKeyframeAnimation(keyPath: "transform.scale")
        burstScale.values = [0.58, 1.20, 1.58]
        burstScale.keyTimes = [0, 0.34, 1]
        burstScale.duration = 0.46
        burstScale.timingFunctions = [
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .easeOut)
        ]
        let burstGroup = CAAnimationGroup()
        burstGroup.animations = [burstOpacity, burstScale]
        burstGroup.duration = 0.46
        burstGroup.isRemovedOnCompletion = true
        reactionBurst.add(burstGroup, forKey: "xingyan.reaction.burst")

        if wasEmpty || changed {
            let bubbleBounce = CAKeyframeAnimation(
                keyPath: "transform"
            )
            let press = CATransform3DMakeScale(0.988, 0.974, 1)
            let release = CATransform3DConcat(
                CATransform3DMakeScale(1.012, 1.018, 1),
                CATransform3DMakeTranslation(
                    direction * 1.1,
                    0.4,
                    0
                )
            )
            bubbleBounce.values = [
                NSValue(caTransform3D: CATransform3DIdentity),
                NSValue(caTransform3D: press),
                NSValue(caTransform3D: release),
                NSValue(caTransform3D: CATransform3DIdentity)
            ]
            bubbleBounce.keyTimes = [0, 0.20, 0.58, 1]
            bubbleBounce.duration = 0.44
            bubbleBounce.timingFunctions = [
                CAMediaTimingFunction(name: .easeInEaseOut),
                CAMediaTimingFunction(name: .easeOut),
                CAMediaTimingFunction(name: .easeInEaseOut)
            ]
            bubbleView.layer.add(
                bubbleBounce,
                forKey: "xingyan.reaction.bubble-bounce"
            )
        }

        UIView.animate(
            withDuration: 0.44,
            delay: 0,
            usingSpringWithDamping: 0.56,
            initialSpringVelocity: 0.72,
            options: [
                .allowUserInteraction,
                .beginFromCurrentState
            ]
        ) {
            self.reactionBack.transform = .identity
            self.reactionBack.alpha = 1
            self.reactionPill.transform = .identity
            self.reactionPill.alpha = 1
            self.reactionLabel.transform = .identity
            self.reactionLabel.alpha = 1
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.48) {
            guard generation == self.reactionAnimationGeneration else {
                return
            }
            self.reactionBurst.isHidden = true
            self.reactionBurst.opacity = 0
        }
    }

    func setSelectionMode(_ enabled: Bool) {
        model?.selectionMode = enabled
        if !enabled {
            model?.selected = false
        }
        selectionView.isHidden = !enabled
        selectionHitView.isHidden = !enabled
        selectionHitView.isUserInteractionEnabled = enabled
        selectionHitView.layer.removeAllAnimations()
        if !enabled {
            selectionView.image = nil
        }
        applySelectionVisual(
            selected: enabled && model?.selected == true,
            animated: enabled
        )
        let isGallery = model?.style == .media
            && (model?.galleryPaths.count ?? 0) > 1
            && model?.sticker != true
        swipeReply.isEnabled = !enabled
            && model?.canReply == true
            && !isGallery
        gallerySwipeLeft.isEnabled = !enabled && isGallery
        gallerySwipeRight.isEnabled = !enabled && isGallery
        doubleTap.isEnabled = !enabled && model?.canReply == true
            && model?.style == .text
    }

    @objc private func handleDoubleTap() {
        guard model?.selectionMode != true, let id = model?.id else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        onDoubleTap?(id)
    }

    @objc private func handleSwipeReply() {
        guard model?.selectionMode != true,
              model?.canReply == true,
              let id = model?.id else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        let shift: CGFloat = model?.mine == true ? 14 : 32
        bubbleView.layer.removeAllAnimations()
        bubbleView.transform = .identity
        replyHint.alpha = 0
        UIView.animate(
            withDuration: 0.16,
            delay: 0,
            options: [.allowUserInteraction, .beginFromCurrentState, .curveEaseOut]
        ) {
            self.bubbleView.transform = CGAffineTransform(
                translationX: shift,
                y: 0
            )
            self.replyHint.alpha = 1
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            guard let self,
                  self.model?.id == id,
                  self.model?.canReply == true else { return }
            self.onSwipeReply?(id)
            UIView.animate(
                withDuration: 0.32,
                delay: 0,
                usingSpringWithDamping: 0.68,
                initialSpringVelocity: 0.4,
                options: [.allowUserInteraction, .beginFromCurrentState]
            ) {
                self.bubbleView.transform = .identity
                self.replyHint.alpha = 0
            }
        }
    }

    @objc private func handleGallerySwipe(_ gesture: UISwipeGestureRecognizer) {
        guard let model,
              !model.selectionMode,
              model.style == .media,
              !model.sticker else { return }
        let count = model.galleryPaths.count
        guard count > 1 else { return }

        let step = gesture.direction == .left ? 1 : -1
        let next = galleryPageIndex + step
        guard next >= 0, next < count else {
            UIImpactFeedbackGenerator(style: .soft)
                .impactOccurred(intensity: 0.55)
            return
        }
        galleryPageIndex = next
        UISelectionFeedbackGenerator().selectionChanged()
        let layers = ChatAlbumStackLayout.layers(
            count: count,
            in: bubbleView.bounds
        )
        layoutGalleryPhotos(layers: layers, animated: true)
    }

    private func layoutGalleryPhotos(
        layers: [ChatAlbumStackLayer],
        animated: Bool
    ) {
        guard let model,
              model.style == .media,
              !model.sticker else { return }
        let total = model.galleryPaths.count
        let visibleCount = min(layers.count, galleryViews.count, total)
        guard visibleCount > 1 else { return }
        galleryPageIndex = min(max(0, galleryPageIndex), total - 1)
        let activePage = galleryPageIndex
        loadGalleryImages(activePage: activePage)

        let apply = { [weak self] in
            guard let self else { return }
            for offset in 0..<visibleCount {
                let layer = layers[offset]
                let pathIndex = (activePage + offset) % total
                let photoIndex = pathIndex % self.galleryViews.count
                let photo = self.galleryViews[photoIndex]
                photo.isHidden = false
                photo.transform = .identity
                photo.frame = layer.frame
                photo.transform = CGAffineTransform(
                    rotationAngle: layer.angle
                )
            }
            for index in visibleCount..<self.galleryViews.count {
                self.galleryViews[index].isHidden = true
                self.galleryViews[index].image = nil
                self.galleryViews[index].transform = .identity
                self.galleryViews[index].frame = .zero
            }
            for offset in stride(from: visibleCount - 1, through: 0, by: -1) {
                let pathIndex = (activePage + offset) % total
                let photoIndex = pathIndex % self.galleryViews.count
                self.bubbleView.bringSubviewToFront(
                    self.galleryViews[photoIndex]
                )
            }
            self.bubbleView.bringSubviewToFront(self.galleryCountIcon)
            self.bubbleView.bringSubviewToFront(self.mediaMetaLabel)
            self.bubbleView.bringSubviewToFront(self.progressView)
        }

        if animated && !UIAccessibility.isReduceMotionEnabled {
            UIView.animate(
                withDuration: 0.34,
                delay: 0,
                usingSpringWithDamping: 0.84,
                initialSpringVelocity: 0.55,
                options: [.allowUserInteraction, .beginFromCurrentState]
            ) {
                apply()
            }
        } else {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            apply()
            CATransaction.commit()
        }
    }

    func dragPreviewParameters() -> UIDragPreviewParameters {
        let parameters = UIDragPreviewParameters()
        parameters.backgroundColor = .clear
        let style = model?.style ?? .text
        var sourceRect: CGRect
        if style == .system {
            sourceRect = systemLabel.convert(systemLabel.bounds, to: contentView)
        } else if style == .pat {
            let bubbleRect = bubbleView.convert(bubbleView.bounds, to: contentView)
            let labelRect = systemLabel.convert(systemLabel.bounds, to: contentView)
            sourceRect = bubbleRect.union(labelRect)
        } else {
            sourceRect = bubbleView.convert(bubbleView.bounds, to: contentView)
        }
        guard sourceRect.width > 1, sourceRect.height > 1 else {
            return parameters
        }
        sourceRect = sourceRect.insetBy(dx: -2, dy: -2)
        if !contentView.bounds.isEmpty {
            sourceRect = sourceRect.intersection(contentView.bounds)
        }
        guard !sourceRect.isNull,
              sourceRect.width > 1,
              sourceRect.height > 1 else { return parameters }
        let radius = min(22, min(sourceRect.width, sourceRect.height) * 0.28)
        parameters.visiblePath = UIBezierPath(
            roundedRect: sourceRect,
            cornerRadius: radius
        )
        parameters.shadowPath = parameters.visiblePath
        return parameters
    }

    @objc private func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began, let id = model?.id else { return }
        SystemHaptics.medium()
        let source: UIView = model?.style == .system ? systemLabel : bubbleView
        let rect = source.convert(
            source.bounds,
            to: window ?? source
        )
        onLongPress?(id, rect, previewSnapshot(of: source))
    }

    private func previewSnapshot(of view: UIView) -> UIImage? {
        guard view.bounds.width > 1,
              view.bounds.height > 1,
              view.window != nil else { return nil }
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = min(3, max(1, traitCollection.displayScale))
        return UIGraphicsImageRenderer(
            bounds: view.bounds,
            format: format
        ).image { _ in
            view.drawHierarchy(
                in: view.bounds,
                afterScreenUpdates: false
            )
        }
    }

    @objc private func handleAvatarTap() {
        guard let model, !model.avatarPath.isEmpty else { return }
        onAvatarTap?(model.senderId.isEmpty ? model.id : model.senderId)
    }

    @objc private func handleAvatarDoubleTap() {
        guard let model else { return }
        onAvatarDoubleTap?(model.senderId.isEmpty ? model.id : model.senderId)
    }

    @objc private func handleQuoteTap() {
        guard let quote = model?.quote else { return }
        onOpenQuote?(quote)
    }
}
