import SwiftUI
import UIKit

enum NativeChatBubbleStyle {
    case text
    case media
    case audio
    case file
    case card
    case system
}

struct NativeChatBubbleModel {
    var id: String
    var senderId: String = ""
    var style: NativeChatBubbleStyle
    var mine: Bool
    var senderName: String = ""
    var avatarPath: String = ""
    var online = false
    var timeText = ""
    var title: String = ""
    var detail: String = ""
    var symbol = ""
    var imagePath = ""
    var image: UIImage?
    var imageSize = CGSize(width: 180, height: 180)
    var progress: Double?
    var bottomGap: CGFloat = 17
}

final class NativeChatBubbleCell: UICollectionViewCell {
    static let reuseIdentifier = "NativeChatBubbleCell"

    private let timeLabel = UILabel()
    private let avatarView = NativeChatAvatarView()
    private let nameLabel = UILabel()
    private let bubbleView = UIView()
    private let bubbleLayer = CAShapeLayer()
    private let imageView = UIImageView()
    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let detailLabel = UILabel()
    private let playView = UIImageView()
    private let systemLabel = UILabel()
    private let progressView = UIProgressView(progressViewStyle: .default)

    private var model: NativeChatBubbleModel?
    private var imageToken = UUID()
    private var requestedImage = ""
    private var onTap: ((String) -> Void)?
    private var onLongPress: ((String) -> Void)?
    private var onAvatarTap: ((String) -> Void)?
    private var onAvatarDoubleTap: ((String) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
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

        nameLabel.font = .systemFont(ofSize: 12, weight: .medium)
        nameLabel.lineBreakMode = .byTruncatingTail

        bubbleView.layer.addSublayer(bubbleLayer)
        bubbleView.clipsToBounds = false
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 12
        imageView.layer.cornerCurve = .continuous
        imageView.backgroundColor = .tertiarySystemFill

        iconView.contentMode = .scaleAspectFit
        iconView.tintColor = .white
        titleLabel.font = .systemFont(ofSize: 15, weight: .regular)
        titleLabel.numberOfLines = 0
        detailLabel.font = .systemFont(ofSize: 11.5, weight: .regular)
        detailLabel.numberOfLines = 2

        playView.image = UIImage(systemName: "play.fill")
        playView.tintColor = .white
        playView.contentMode = .scaleAspectFit
        playView.backgroundColor = UIColor.black.withAlphaComponent(0.42)
        playView.layer.cornerRadius = 16
        playView.clipsToBounds = true

        systemLabel.font = .systemFont(ofSize: 12, weight: .medium)
        systemLabel.textAlignment = .center
        systemLabel.numberOfLines = 0
        progressView.trackTintColor = UIColor.white.withAlphaComponent(0.22)

        contentView.addSubview(timeLabel)
        contentView.addSubview(avatarView)
        contentView.addSubview(nameLabel)
        contentView.addSubview(systemLabel)
        contentView.addSubview(bubbleView)
        bubbleView.addSubview(imageView)
        bubbleView.addSubview(iconView)
        bubbleView.addSubview(titleLabel)
        bubbleView.addSubview(detailLabel)
        bubbleView.addSubview(playView)
        bubbleView.addSubview(progressView)

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        bubbleView.addGestureRecognizer(tap)
        let hold = UILongPressGestureRecognizer(
            target: self,
            action: #selector(handleLongPress(_:))
        )
        hold.minimumPressDuration = 0.42
        bubbleView.addGestureRecognizer(hold)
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
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        model = nil
        imageToken = UUID()
        requestedImage = ""
        imageView.image = nil
        onTap = nil
        onLongPress = nil
        onAvatarTap = nil
        onAvatarDoubleTap = nil
        avatarView.invalidate()
    }

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.preferredContentSizeCategory
            != traitCollection.preferredContentSizeCategory {
            timeLabel.font = Self.timeFont
            setNeedsLayout()
        }
    }

    func configure(
        _ model: NativeChatBubbleModel,
        dark: Bool,
        onTap: @escaping (String) -> Void,
        onLongPress: @escaping (String) -> Void,
        onAvatarTap: @escaping (String) -> Void,
        onAvatarDoubleTap: @escaping (String) -> Void
    ) {
        self.model = model
        self.onTap = onTap
        self.onLongPress = onLongPress
        self.onAvatarTap = onAvatarTap
        self.onAvatarDoubleTap = onAvatarDoubleTap
        overrideUserInterfaceStyle = dark ? .dark : .light
        contentView.overrideUserInterfaceStyle = dark ? .dark : .light

        timeLabel.text = model.timeText
        timeLabel.isHidden = model.timeText.isEmpty
        timeLabel.textColor = .secondaryLabel
        timeLabel.backgroundColor = dark
            ? UIColor.white.withAlphaComponent(0.07)
            : UIColor.black.withAlphaComponent(0.045)

        nameLabel.text = model.senderName
        nameLabel.isHidden = model.senderName.isEmpty
        nameLabel.textColor = dark
            ? UIColor.white.withAlphaComponent(0.62)
            : UIColor(hex: 0x8A8A8E)

        avatarView.configure(
            paths: [model.avatarPath],
            chatId: "",
            memberIds: [],
            group: false,
            online: model.online,
            listening: false,
            mood: ""
        )
        avatarView.isHidden = model.style == .system

        let primary = model.mine
            ? UIColor.white.withAlphaComponent(0.98)
            : UIColor(ChatTheme.ink)
        let secondary = model.mine
            ? UIColor.white.withAlphaComponent(0.78)
            : UIColor.secondaryLabel
        titleLabel.textColor = primary
        detailLabel.textColor = secondary
        systemLabel.textColor = .secondaryLabel

        bubbleView.isHidden = model.style == .system
        systemLabel.isHidden = model.style != .system
        systemLabel.text = model.title
        imageView.isHidden = true
        iconView.isHidden = true
        titleLabel.isHidden = model.style == .system
        detailLabel.isHidden = true
        playView.isHidden = true
        progressView.isHidden = true

        if model.style == .system {
            accessibilityLabel = model.title
            setNeedsLayout()
            return
        }

        titleLabel.text = model.title
        detailLabel.text = model.detail
        switch model.style {
        case .text, .system:
            break
        case .media:
            imageView.isHidden = false
            if let image = model.image {
                imageView.image = image
            } else if !model.imagePath.isEmpty {
                loadImage(model.imagePath)
            }
            playView.isHidden = model.symbol != "play.fill"
        case .audio:
            iconView.isHidden = false
            iconView.image = UIImage(systemName: "speaker.wave.2.fill")
            detailLabel.isHidden = model.detail.isEmpty
        case .file:
            iconView.isHidden = false
            iconView.image = UIImage(systemName: model.symbol.isEmpty
                                     ? "doc.fill" : model.symbol)
            detailLabel.isHidden = model.detail.isEmpty
            if let progress = model.progress {
                progressView.isHidden = false
                progressView.progress = Float(min(1, max(0, progress)))
            }
        case .card:
            iconView.isHidden = false
            iconView.image = UIImage(systemName: model.symbol.isEmpty
                                     ? "rectangle.fill" : model.symbol)
            detailLabel.isHidden = model.detail.isEmpty
        }
        iconView.tintColor = primary
        accessibilityLabel = [model.senderName, model.title, model.detail]
            .filter { !$0.isEmpty }
            .joined(separator: "，")
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let model else { return }
        let layout = Self.layout(model, width: bounds.width)
        timeLabel.frame = layout.timeFrame
        timeLabel.layer.cornerRadius = timeLabel.bounds.height / 2
        avatarView.frame = layout.avatarFrame
        nameLabel.frame = layout.nameFrame
        systemLabel.frame = layout.systemFrame
        bubbleView.frame = layout.bubbleFrame

        bubbleLayer.frame = bubbleView.bounds
        bubbleLayer.fillColor = UIColor(
            model.mine ? ChatTheme.bubbleMine : ChatTheme.bubbleOther
        ).cgColor
        let path = UIBezierPath(
            roundedRect: bubbleView.bounds,
            cornerRadius: min(14, bubbleView.bounds.height / 2)
        )
        bubbleLayer.path = path.cgPath

        let inset: CGFloat = 12
        let inner = bubbleView.bounds.insetBy(dx: inset, dy: 10)
        switch model.style {
        case .text:
            titleLabel.frame = inner
        case .media:
            imageView.frame = bubbleView.bounds
            playView.frame = CGRect(
                x: (bubbleView.bounds.width - 32) / 2,
                y: (bubbleView.bounds.height - 32) / 2,
                width: 32,
                height: 32
            )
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
        case .file, .card:
            let iconSide: CGFloat = 36
            iconView.frame = CGRect(
                x: inset,
                y: (bubbleView.bounds.height - iconSide) / 2,
                width: iconSide,
                height: iconSide
            )
            let textX = iconView.frame.maxX + 10
            let textW = max(1, bubbleView.bounds.width - textX - inset)
            if model.progress != nil {
                titleLabel.frame = CGRect(x: textX, y: 10, width: textW, height: 21)
                detailLabel.frame = CGRect(x: textX, y: 32, width: textW, height: 18)
                progressView.frame = CGRect(
                    x: textX,
                    y: bubbleView.bounds.height - 14,
                    width: textW,
                    height: 3
                )
            } else {
                titleLabel.frame = CGRect(x: textX, y: 10, width: textW, height: 21)
                detailLabel.frame = CGRect(x: textX, y: 32, width: textW, height: 18)
            }
        case .system:
            break
        }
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
    }

    private static var timeFont: UIFont {
        UIFontMetrics(forTextStyle: .caption1).scaledFont(
            for: .systemFont(ofSize: 12, weight: .medium)
        )
    }

    private static func timeMetrics() -> (
        font: UIFont,
        bandHeight: CGFloat,
        horizontalPadding: CGFloat,
        topGap: CGFloat,
        bottomGap: CGFloat
    ) {
        let metrics = UIFontMetrics(forTextStyle: .caption1)
        let font = metrics.scaledFont(
            for: .systemFont(ofSize: 12, weight: .medium)
        )
        return (
            font,
            ceil(font.lineHeight) + metrics.scaledValue(for: 8),
            metrics.scaledValue(for: 10),
            metrics.scaledValue(for: 26),
            metrics.scaledValue(for: 20)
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

        if model.style == .system {
            let boxWidth = min(320, max(100, width - outer * 2))
            let text = model.title as NSString
            let rect = text.boundingRect(
                with: CGSize(width: boxWidth - 24,
                             height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: [.font: UIFont.systemFont(ofSize: 12, weight: .medium)],
                context: nil
            )
            let boxHeight = max(28, ceil(rect.height) + 16)
            let systemFrame = CGRect(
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
                bubbleFrame: .zero
            )
        }

        let availableBubbleWidth: CGFloat =
            width - outer * 2 - avatarSide - gap
        let maxBubble: CGFloat = min(
            ChatFeedMetrics.maxBubbleWidth,
            max(1, availableBubbleWidth)
        )
        let nameHeight: CGFloat = model.senderName.isEmpty ? 0 : 18
        let bubbleY = y + nameHeight
        let bubbleSize: CGSize
        switch model.style {
        case .text:
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = 2
            let rect = (model.title as NSString).boundingRect(
                with: CGSize(width: maxBubble - 24,
                             height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: [
                    .font: UIFont.systemFont(ofSize: 15),
                    .paragraphStyle: paragraph
                ],
                context: nil
            )
            bubbleSize = CGSize(
                width: min(maxBubble, max(44, ceil(rect.width) + 24)),
                height: max(40, ceil(rect.height) + 20)
            )
        case .media:
            let imageWidth = max(1, model.imageSize.width)
            let imageHeight = max(1, model.imageSize.height)
            let widthScale = maxBubble / imageWidth
            let heightScale: CGFloat = 200 / imageHeight
            let scale = min(1, min(widthScale, heightScale))
            bubbleSize = CGSize(
                width: max(80, (model.imageSize.width * scale).rounded()),
                height: max(80, (model.imageSize.height * scale).rounded())
            )
        case .audio:
            bubbleSize = CGSize(width: min(180, maxBubble), height: 42)
        case .file:
            bubbleSize = CGSize(width: min(230, maxBubble), height: 62)
        case .card:
            bubbleSize = CGSize(width: min(240, maxBubble), height: 64)
        case .system:
            bubbleSize = .zero
        }
        let bubbleX: CGFloat = model.mine
            ? width - outer - avatarSide - gap - bubbleSize.width
            : outer + avatarSide + gap
        let avatarX = model.mine ? width - outer - avatarSide : outer
        let avatarFrame = CGRect(
            x: avatarX,
            y: y,
            width: avatarSide,
            height: avatarSide
        )
        let nameFrame = CGRect(
            x: bubbleX + 2,
            y: y,
            width: max(1, bubbleSize.width),
            height: nameHeight
        )
        let bubbleFrame = CGRect(
            x: bubbleX,
            y: bubbleY,
            width: bubbleSize.width,
            height: bubbleSize.height
        )
        let contentHeight = nameHeight + bubbleSize.height
        let height = max(avatarSide, contentHeight) + model.bottomGap
        return Layout(
            height: ceil(y + height),
            timeFrame: timeFrame,
            avatarFrame: avatarFrame,
            nameFrame: nameFrame,
            systemFrame: .zero,
            bubbleFrame: bubbleFrame
        )
    }

    private func loadImage(_ path: String) {
        let key = ImageCacheKey.stablePath(path)
        guard !key.isEmpty else { return }
        let token = UUID()
        imageToken = token
        requestedImage = key
        if let hit = ImageStore.shared.getBestAvailable(path) {
            imageView.image = hit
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
                RemoteImage.downsampled(data, maxSide: 720) ?? UIImage(data: data)
            }.value
            guard let image else { return }
            ImageStore.shared.put(key, image)
            await MainActor.run {
                guard self.imageToken == token,
                      self.requestedImage == key else { return }
                self.imageView.image = image
            }
        }
    }

    @objc private func handleTap() {
        guard let id = model?.id else { return }
        onTap?(id)
    }

    @objc private func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began, let id = model?.id else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        onLongPress?(id)
    }

    @objc private func handleAvatarTap() {
        guard let model, !model.avatarPath.isEmpty else { return }
        onAvatarTap?(model.senderId.isEmpty ? model.id : model.senderId)
    }

    @objc private func handleAvatarDoubleTap() {
        guard let model else { return }
        onAvatarDoubleTap?(model.senderId.isEmpty ? model.id : model.senderId)
    }
}
