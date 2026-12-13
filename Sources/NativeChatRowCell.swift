import UIKit
import SwiftUI

private func inlineAvatarData(_ path: String) -> Data? {
    guard path.hasPrefix("data:"),
          let comma = path.firstIndex(of: ",") else { return nil }
    let payload = String(path[path.index(after: comma)...])
        .split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)
    return Data(
        base64Encoded: payload.isEmpty ? "" : String(payload[0]),
        options: .ignoreUnknownCharacters
    )
}

enum NativeChatRowMetrics {
    private static var cachedDynamicScale: CGFloat?
    private static var cachedCombinedScale: CGFloat?

    static let timeRailMinimumWidth: CGFloat = 52

    static func measuredTimeWidth(_ text: String, font: UIFont?) -> CGFloat {
        guard !text.isEmpty, let font else {
            return timeRailMinimumWidth
        }
        let measured = (text as NSString).size(
            withAttributes: [.font: font]
        ).width
        return max(timeRailMinimumWidth, ceil(measured) + 2)
    }

    static var dynamicScale: CGFloat {
        if let cachedDynamicScale { return cachedDynamicScale }
        let base: CGFloat = 17
        let scaled = UIFontMetrics(forTextStyle: .body).scaledValue(for: base)
        let resolved = min(1.35, max(1, scaled / base))
        cachedDynamicScale = resolved
        return resolved
    }

    static var combinedScale: CGFloat {
        if let cachedCombinedScale { return cachedCombinedScale }
        let resolved = dynamicScale * CareMode.scale
        cachedCombinedScale = resolved
        return resolved
    }

    static var rowHeight: CGFloat {
        max(72, (72 + (combinedScale - 1) * 34).rounded())
    }

    static var titleBaseline: CGFloat {
        (25 + (combinedScale - 1) * 18).rounded()
    }

    static var previewBaseline: CGFloat {
        (50 + (combinedScale - 1) * 23).rounded()
    }

    static func invalidateScaleCache() {
        cachedDynamicScale = nil
        cachedCombinedScale = nil
    }

    static func font(_ size: CGFloat,
                     weight: UIFont.Weight,
                     textStyle: UIFont.TextStyle) -> UIFont {
        let preferred = max(9, size * CareMode.scale)
        let maximum = preferred * 1.35
        let metrics = UIFontMetrics(forTextStyle: textStyle)
        let swiftWeight = uiWeight(weight)
        if !AppFontPrefs.family.isEmpty,
           let name = appFontFaceName(in: AppFontPrefs.family, weight: swiftWeight),
           let base = UIFont(name: name, size: preferred) {
            return metrics.scaledFont(for: base, maximumPointSize: maximum)
        }
        return metrics.scaledFont(
            for: .systemFont(ofSize: preferred, weight: weight),
            maximumPointSize: maximum
        )
    }

    private static func uiWeight(_ weight: UIFont.Weight) -> Font.Weight {
        if weight == .medium { return .medium }
        if weight == .semibold { return .semibold }
        if weight == .bold || weight == .heavy || weight == .black { return .bold }
        if weight == .light || weight == .thin || weight == .ultraLight { return .light }
        return .regular
    }
}

struct NativeChatRowConfiguration {
    var title: String
    var titleColor: UIColor
    var isLight: Bool
    var showsOfficialMark: Bool = false
    var preview: String
    var previewStickerPath: String = ""
    var mentionPrefix: String
    var previewKind: String
    var highlightMention: Bool
    var previewColor: UIColor
    var time: String
    var timeColor: UIColor
    var rowBackground: UIColor
    var dividerColor: UIColor
    var showsDivider: Bool = true
    var badgeRing: UIColor
    var chatId: String
    var avatarPaths: [String]
    var groupMemberIds: [String]
    var groupPreviewTotal: Int
    var avatarIsGroup: Bool
    var showOnline: Bool
    var musicListening: Bool
    var moodIcon: String
    var unread: Int
    var unreadMuted: Bool
    var isManuallyUnread: Bool
    var memberText: String
    var memberColor: UIColor?
    var onOpen: () -> Void
    var onAvatar: (() -> Void)?
    var onUnread: () -> Void
    var onRead: () -> Void = {}
    var onHide: () -> Void
    var onDelete: () -> Void
    var onPin: (Bool) -> Void
    var isPinned: Bool
}

private final class NativeChatAvatarPrefetchLoader {
    static let shared = NativeChatAvatarPrefetchLoader()

    private let lock = NSLock()
    private var inFlight = Set<String>()

    func prefetch(paths: [String]) {
        for raw in paths {
            let path = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !path.isEmpty else { continue }
            let key = ImageCacheKey.stablePath(path)
            guard ImageStore.shared.get(key + "#150") == nil,
                  ImageStore.shared.get(key) == nil else { continue }
            lock.lock()
            guard inFlight.count < 64 else {
                lock.unlock()
                break
            }
            guard inFlight.insert(key).inserted else {
                lock.unlock()
                continue
            }
            lock.unlock()

            Task(priority: .utility) {
                var data = inlineAvatarData(path)
                if data == nil {
                    data = await Task.detached(priority: .utility) {
                        ImageStore.shared.diskRead(key)
                            ?? ImageStore.shared.diskRead(path)
                    }.value
                }
                if data == nil, let url = API.shared.assetURL(path) {
                    data = try? await API.shared.imageData(url)
                }
                let image = await Task.detached(priority: .utility) {
                    data.flatMap {
                        RemoteImage.downsampled($0, maxSide: 150)
                            ?? UIImage(data: $0)
                    }
                }.value
                if let image {
                    ImageStore.shared.putAvatar(key + "#150", image)
                    ImageStore.shared.putAvatar(key, image)
                }
                self.lock.lock()
                self.inFlight.remove(key)
                self.lock.unlock()
            }
        }
    }
}

enum NativeChatAvatarPrefetcher {
    static func prefetch(_ configuration: NativeChatRowConfiguration) {
        NativeChatAvatarPrefetchLoader.shared.prefetch(paths: configuration.avatarPaths)
        let expectedGroupTiles = GroupMosaicGeometry.previewCount(
            configuration.groupPreviewTotal
        )
        if configuration.avatarIsGroup,
           configuration.avatarPaths.filter({ !$0.isEmpty }).count
                < expectedGroupTiles {
            let chatId = configuration.chatId
            let memberIds = configuration.groupMemberIds
            Task { @MainActor in
                NativeGroupAvatarCache.shared.paths(
                    chatId: chatId,
                    memberIds: memberIds
                ) { paths in
                    NativeChatAvatarPrefetchLoader.shared.prefetch(paths: paths)
                }
            }
        }
    }
}

final class NativeChatRowCell: UITableViewCell {
    private static let previewAccentInk = UIColor(hex: 0xFA5151)
    private static let utilityInk = UIColor.secondaryLabel

    private let foreground = UIView()
    private let surfaceDepth = CAGradientLayer()
    private let pressSurface = UIView()
    private let avatarView = NativeChatAvatarView()
    private let titleLabel = UILabel()
    private let officialBadge = NativeOfficialBadgeView()
    private let memberLabel = PaddingLabel(insets: UIEdgeInsets(top: 1, left: 4, bottom: 1, right: 4))
    private let titleRow = UIStackView()
    private let previewLabel = UILabel()
    private let previewStickerView = UIImageView()
    private let mutedBell = UIImageView()
    private let timeLabel = UILabel()
    private let unreadFill = UIView()
    private let unreadGradient = CAGradientLayer()
    private let unreadLabel = PaddingLabel(insets: .zero)
    private let unreadBell = UIImageView()
    private let divider = UIView()
    private var configuration: NativeChatRowConfiguration?
    private var avatarSignature = ""
    private var accessibilitySignature = ""
    private var timeMinWidthConstraint: NSLayoutConstraint?
    private var previewTrailingConstraint: NSLayoutConstraint?
    private var previewLeadingConstraint: NSLayoutConstraint?
    private var previewStickerLeadingConstraint: NSLayoutConstraint?
    private var unreadWidthConstraint: NSLayoutConstraint?
    private var titleToTimeConstraint: NSLayoutConstraint?
    private var titleToMutedConstraint: NSLayoutConstraint?
    private var previewStickerToken = UUID()

    private let rowLeading: CGFloat = 16
    private let avatarSize: CGFloat = 48
    private let avatarGap: CGFloat = 12
    private let rowTrailing: CGFloat = 16
    private let dividerLeading: CGFloat = 76
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupViews()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        transform = .identity
        contentView.transform = .identity
        foreground.transform = .identity
        avatarView.transform = .identity
        pressSurface.alpha = 0
        pressSurface.backgroundColor = .clear
        layer.removeAllAnimations()
        contentView.layer.removeAllAnimations()
        foreground.layer.removeAllAnimations()
        configuration = nil
        titleLabel.text = nil
        previewLabel.attributedText = nil
        previewStickerToken = UUID()
        previewStickerView.stopAnimating()
        previewStickerView.image = nil
        previewStickerView.isHidden = true
        mutedBell.isHidden = true
        applyTitleTrailingState(muted: false)
        previewLeadingConstraint?.isActive = true
        previewStickerLeadingConstraint?.isActive = false
        timeLabel.text = nil
        memberLabel.text = nil
        unreadLabel.text = nil
        memberLabel.isHidden = true
        unreadLabel.isHidden = true
        unreadFill.isHidden = true
        unreadBell.isHidden = true
        avatarView.invalidate()
        avatarSignature = ""
        accessibilitySignature = ""
    }

    func configure(_ configuration: NativeChatRowConfiguration) {
        let previousUnreadText = unreadLabel.text
        let previousUnreadVisible = !unreadLabel.isHidden
        self.configuration = configuration
        backgroundColor = configuration.rowBackground
        foreground.backgroundColor = configuration.rowBackground
        surfaceDepth.colors = configuration.isLight
            ? [
                UIColor.white.withAlphaComponent(0.14).cgColor,
                UIColor.clear.cgColor,
                UIColor.clear.cgColor,
                UIColor.black.withAlphaComponent(0.012).cgColor
            ]
            : [
                UIColor.white.withAlphaComponent(0.032).cgColor,
                UIColor.clear.cgColor,
                UIColor.clear.cgColor,
                UIColor.black.withAlphaComponent(0.10).cgColor
            ]
        pressSurface.backgroundColor = configuration.isLight
            ? UIColor.black.withAlphaComponent(0.045)
            : UIColor.white.withAlphaComponent(0.055)
        let opaque = configuration.rowBackground.cgColor.alpha >= 0.999
        isOpaque = opaque
        foreground.isOpaque = opaque
        foreground.layer.isOpaque = opaque
        contentView.isOpaque = true
        titleLabel.text = configuration.title
        titleLabel.textColor = configuration.titleColor
        titleLabel.font = NativeChatRowMetrics.font(
            17,
            weight: configuration.showsOfficialMark
                ? .semibold
                : (configuration.isLight ? .medium : .regular),
            textStyle: .headline
        )
        titleLabel.layer.shadowColor = UIColor.black.cgColor
        titleLabel.layer.shadowOpacity = configuration.isLight ? 0 : 0.22
        titleLabel.layer.shadowRadius = 0.45
        titleLabel.layer.shadowOffset = CGSize(width: 0, height: 0.5)
        titleLabel.layer.masksToBounds = false
        officialBadge.isHidden = !configuration.showsOfficialMark
        previewLabel.font = NativeChatRowMetrics.font(14,
                                                     weight: .regular,
                                                     textStyle: .body)
        let stickerPath = configuration.previewStickerPath
            .trimmingCharacters(in: .whitespacesAndNewlines)
        previewStickerView.isHidden = stickerPath.isEmpty
        previewLeadingConstraint?.isActive = stickerPath.isEmpty
        previewStickerLeadingConstraint?.isActive = !stickerPath.isEmpty
        if stickerPath.isEmpty {
            previewStickerToken = UUID()
            previewStickerView.stopAnimating()
            previewStickerView.image = nil
        } else {
            loadStickerPreview(stickerPath)
        }
        timeLabel.font = NativeChatRowMetrics.font(12,
                                                  weight: .regular,
                                                  textStyle: .footnote)
        timeMinWidthConstraint?.constant = NativeChatRowMetrics.measuredTimeWidth(
            configuration.time,
            font: timeLabel.font
        )
        previewLabel.attributedText = styledPreview(configuration)
        timeLabel.text = configuration.time
        timeLabel.textColor = configuration.timeColor
        divider.backgroundColor = configuration.dividerColor
        divider.isHidden = !configuration.showsDivider
        unreadBell.isHidden = !configuration.isManuallyUnread
        unreadBell.image = UIImage(systemName: "bell.fill")
        unreadBell.tintColor = Self.utilityInk
        unreadBell.contentMode = .scaleAspectFit
        unreadLabel.isHidden = configuration.isManuallyUnread || configuration.unread <= 0
        unreadFill.isHidden = unreadLabel.isHidden
        unreadLabel.backgroundColor = .clear
        if !configuration.isManuallyUnread, configuration.unread > 0 {
            unreadFill.layer.shadowOpacity = 0
            unreadFill.layer.shadowRadius = 0
            unreadFill.layer.shadowOffset = .zero
            if configuration.unreadMuted {
                unreadLabel.text = "●"
                unreadLabel.font = NativeChatRowMetrics.font(7, weight: .bold,
                                                             textStyle: .caption2)
                unreadLabel.textColor = Self.utilityInk
                unreadLabel.layer.cornerRadius = 4
                unreadFill.layer.cornerRadius = 4
                unreadFill.layer.shadowOpacity = 0
                unreadFill.layer.shadowRadius = 0
                unreadFill.layer.shadowOffset = .zero
                unreadFill.backgroundColor = Self.utilityInk
                unreadGradient.colors = [
                    Self.utilityInk.cgColor,
                    Self.utilityInk.cgColor
                ]
            } else {
                unreadLabel.text = UnreadBadgeText.value(configuration.unread)
                let overflow = UnreadBadgeText.isOverflow(configuration.unread)
                let badgeFont = NativeChatRowMetrics.font(
                    overflow ? 9 : 10,
                    weight: .semibold,
                    textStyle: .caption2
                )
                unreadLabel.font = badgeFont
                if overflow {
                    unreadLabel.attributedText = NSAttributedString(
                        string: unreadLabel.text ?? "•••",
                        attributes: [
                            .font: badgeFont,
                            .kern: -0.75
                        ]
                    )
                } else {
                    unreadLabel.attributedText = nil
                }
                unreadLabel.textColor = .white
                unreadLabel.layer.cornerRadius = 9
                unreadFill.layer.cornerRadius = 9
                unreadFill.backgroundColor = ChatNotificationVisual.ui
                unreadFill.layer.shadowColor = UIColor.black.cgColor
                unreadFill.layer.shadowOpacity = 0.13
                unreadFill.layer.shadowRadius = 1.8
                unreadFill.layer.shadowOffset = CGSize(width: 0, height: 1)
                unreadGradient.colors = [
                    ChatNotificationVisual.uiTop.cgColor,
                    ChatNotificationVisual.ui.cgColor,
                    ChatNotificationVisual.uiDepth.cgColor
                ]
                unreadGradient.locations = [0, 0.48, 1]
            }
            unreadLabel.layer.borderWidth = 1.25
            unreadLabel.layer.borderColor = configuration.badgeRing.cgColor
            unreadLabel.clipsToBounds = true
            unreadLabel.textAlignment = .center
            unreadFill.setNeedsLayout()

            if previousUnreadVisible,
               let previousUnreadText,
               previousUnreadText != unreadLabel.text,
               !UIAccessibility.isReduceMotionEnabled {
                let transition = CATransition()
                transition.type = .push
                transition.subtype = (
                    configuration.unread > (Int(previousUnreadText) ?? 0)
                ) ? .fromTop : .fromBottom
                transition.duration = 0.24
                transition.timingFunction = CAMediaTimingFunction(
                    name: .easeOut
                )
                unreadLabel.layer.add(transition, forKey: "unread.roll")
            }
        }
        let unread = configuration.unread
        let badgeScale = min(1.4, max(1, unreadLabel.font.pointSize / 10))
        let unreadWidth: CGFloat = configuration.isManuallyUnread
            ? 16
            : (configuration.unreadMuted
                ? 8
                : (unread > 99 ? 28 : (unread > 9 ? 23 : 18)) * badgeScale)
        unreadWidthConstraint?.constant = unread > 0 ? unreadWidth : 0
        previewTrailingConstraint?.constant = -rowTrailing

        /* One row gets one dominant state. Numeric unread/mention stays on the
           avatar and preview; low-priority growth/member marks return when the
           row is read instead of competing on every unread conversation. */
        let showsSecondaryBadges = configuration.unread == 0
            || configuration.unreadMuted
            || configuration.isManuallyUnread
        memberLabel.isHidden = configuration.memberText.isEmpty
            || !showsSecondaryBadges
        memberLabel.font = NativeChatRowMetrics.font(8.5, weight: .semibold,
                                                     textStyle: .caption2)
        memberLabel.text = configuration.memberText
        memberLabel.backgroundColor = configuration.memberColor
        mutedBell.isHidden = !configuration.unreadMuted
        applyTitleTrailingState(muted: configuration.unreadMuted)
        mutedBell.tintColor = configuration.isLight
            ? UIColor(hex: 0x8A8A8E)
            : UIColor.white.withAlphaComponent(0.62)
        let nextAvatarSignature = [
            configuration.avatarPaths.joined(separator: "\u{1F}"),
            configuration.groupMemberIds.prefix(
                GroupMosaicGeometry.previewMemberLimit
            ).joined(separator: "\u{1F}"),
            "\(configuration.groupPreviewTotal)",
            configuration.chatId,
            configuration.avatarIsGroup ? "1" : "0",
            configuration.showOnline ? "1" : "0",
            configuration.musicListening ? "1" : "0",
            configuration.moodIcon
        ].joined(separator: "\u{1E}")
        if avatarSignature != nextAvatarSignature {
            avatarSignature = nextAvatarSignature
            avatarView.configure(paths: configuration.avatarPaths,
                                 chatId: configuration.chatId,
                                 memberIds: configuration.groupMemberIds,
                                 totalGroupMembers: configuration.groupPreviewTotal,
                                 group: configuration.avatarIsGroup,
                                 online: configuration.showOnline,
                                 listening: configuration.musicListening,
                                 mood: configuration.moodIcon)
        }
        configureAccessibility(configuration)
        setNeedsLayout()
    }

    private func styledPreview(_ configuration: NativeChatRowConfiguration) -> NSAttributedString {
        let text = configuration.mentionPrefix + configuration.preview
        let prefixLength = (configuration.mentionPrefix as NSString).length
        let bodyLength = (configuration.preview as NSString).length
        let result = NSMutableAttributedString(
            string: text,
            attributes: [
                .font: previewLabel.font as Any,
                .foregroundColor: configuration.previewColor
            ]
        )
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .natural
        paragraph.lineBreakMode = .byTruncatingTail
        paragraph.lineBreakStrategy = []
        result.addAttribute(
            .paragraphStyle,
            value: paragraph,
            range: NSRange(location: 0, length: result.length)
        )
        if prefixLength > 0 {
            result.addAttributes([
                .font: NativeChatRowMetrics.font(14,
                                                weight: .medium,
                                                textStyle: .body),
                .foregroundColor: Self.previewAccentInk
            ], range: NSRange(location: 0, length: prefixLength))
        }

        let bodyRange = NSRange(location: prefixLength, length: bodyLength)
        guard bodyLength > 0 else { return result }
        let body = configuration.preview
        let bodyText = body as NSString
        let kind = configuration.previewKind

        let draftRegex = try! NSRegularExpression(
            pattern: "(\\[(?:草稿|Draft|Черновик)\\])|^(?:草稿[:：]|Draft:|Черновик:)"
        )
        if kind == "draft" || body.contains("草稿")
            || body.localizedCaseInsensitiveContains("draft") {
            if let match = draftRegex.firstMatch(
                in: body,
                range: NSRange(location: 0, length: bodyText.length)
            ) {
                result.addAttribute(
                    .foregroundColor,
                    value: Self.previewAccentInk,
                    range: NSRange(location: prefixLength + match.range.location,
                                   length: match.range.length)
                )
            }
            return result
        }

        if body.contains("发送失败")
            || body.contains("[失败]")
            || body.localizedCaseInsensitiveContains("failed to send") {
            result.addAttribute(
                .foregroundColor,
                value: Self.previewAccentInk,
                range: bodyRange
            )
            return result
        }

        if let tag = Self.tokenRegex.firstMatch(
               in: body,
               range: NSRange(location: 0, length: bodyText.length)
           ) {
            let token = bodyText.substring(with: tag.range)
            if let color = Self.previewTokenColor(token,
                                                  isLight: configuration.isLight) {
                result.addAttributes([
                    .font: NativeChatRowMetrics.font(14,
                                                    weight: .medium,
                                                    textStyle: .body),
                    .foregroundColor: color
                ], range: NSRange(location: prefixLength + tag.range.location,
                                  length: tag.range.length))
            }
        } else if let color = Self.previewKindColor(kind,
                                                    isLight: configuration.isLight) {
            result.addAttribute(.foregroundColor, value: color, range: bodyRange)
        }

        if configuration.highlightMention {
            let range = NSRange(location: 0, length: bodyText.length)
            for match in Self.mentionRegex.matches(in: body, range: range) {
                result.addAttributes([
                    .font: NativeChatRowMetrics.font(14,
                                                    weight: .medium,
                                                    textStyle: .body),
                    .foregroundColor: Self.previewAccentInk
                ], range: NSRange(location: prefixLength + match.range.location,
                                  length: match.range.length))
            }
        }
        return result
    }

    private static let mentionRegex = try! NSRegularExpression(
        pattern: "@[^\\s，。！？、；：:,!?;()\\[\\]{}<>]+"
    )

    private static let tokenRegex = try! NSRegularExpression(pattern: "\\[[^\\]]+\\]")

    private static func previewTokenColor(_ token: String, isLight: Bool) -> UIColor? {
        /* 微信会话列表中的图片、视频、文件等标签统一保持次级灰，
           只对“有人@我”、草稿和发送失败使用强调色。 */
        return nil
    }

    private static func previewKindColor(_ kind: String, isLight: Bool) -> UIColor? {
        return nil
    }

    private func loadStickerPreview(_ path: String) {
        let token = UUID()
        previewStickerToken = token
        previewStickerView.stopAnimating()
        let animated = path.lowercased().hasSuffix(".gif")
        if animated, let cached = StickerImageCache.shared.getAnimated(path) {
            previewStickerView.image = cached
            previewStickerView.startAnimating()
            return
        }
        if !animated, let cached = StickerImageCache.shared.get(path) {
            previewStickerView.image = cached
            return
        }
        Task {
            var data = await Task.detached(priority: .utility) {
                StickerDiskCache.shared.data(for: path)
            }.value
            if data == nil, let url = API.shared.assetURL(path) {
                data = try? await API.shared.assetData(url)
                if !url.isFileURL, let data {
                    StickerDiskCache.shared.store(data, for: path)
                }
            }
            guard let data,
                  let image = await StickerImageCache.decodeAsync(
                      data,
                      animated: animated
                  ) else { return }
            StickerImageCache.shared.put(path, image, animated: animated)
            await MainActor.run {
                guard self.previewStickerToken == token else { return }
                self.previewStickerView.image = image
                if animated {
                    self.previewStickerView.startAnimating()
                }
            }
        }
    }

    private func setupViews() {
        selectionStyle = .none
        backgroundConfiguration = .clear()
        contentView.clipsToBounds = true
        contentView.isOpaque = true
        backgroundColor = .clear

        foreground.clipsToBounds = true
        foreground.isOpaque = true
        surfaceDepth.type = .axial
        surfaceDepth.startPoint = CGPoint(x: 0.5, y: 0)
        surfaceDepth.endPoint = CGPoint(x: 0.5, y: 1)
        surfaceDepth.locations = [0, 0.09, 0.90, 1]
        foreground.layer.insertSublayer(surfaceDepth, at: 0)
        contentView.isUserInteractionEnabled = false
        contentView.addSubview(foreground)
        pressSurface.isUserInteractionEnabled = false
        pressSurface.isOpaque = false
        pressSurface.alpha = 0
        contentView.addSubview(pressSurface)
        titleRow.axis = .horizontal
        titleRow.alignment = .center
        titleRow.spacing = 5
        titleRow.addArrangedSubview(titleLabel)
        titleRow.addArrangedSubview(officialBadge)
        titleRow.addArrangedSubview(memberLabel)

        foreground.addSubview(avatarView)
        foreground.addSubview(titleRow)
        foreground.addSubview(mutedBell)
        foreground.addSubview(previewStickerView)
        foreground.addSubview(previewLabel)
        foreground.addSubview(timeLabel)
        foreground.addSubview(unreadFill)
        foreground.addSubview(unreadLabel)
        foreground.addSubview(unreadBell)
        foreground.addSubview(divider)

        [
            foreground,
            pressSurface,
            avatarView,
            titleRow,
            titleLabel,
            mutedBell,
            officialBadge,
            memberLabel,
            previewStickerView,
            previewLabel,
            timeLabel,
            unreadFill,
            unreadLabel,
            unreadBell,
            divider
        ].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }

        let timeMinWidth = timeLabel.widthAnchor.constraint(
            greaterThanOrEqualToConstant: NativeChatRowMetrics.timeRailMinimumWidth
        )
        timeMinWidthConstraint = timeMinWidth
        let unreadWidth = unreadLabel.widthAnchor.constraint(equalToConstant: 18)
        unreadWidthConstraint = unreadWidth
        unreadFill.layer.insertSublayer(unreadGradient, at: 0)
        unreadGradient.startPoint = CGPoint(x: 0.12, y: 0.05)
        unreadGradient.endPoint = CGPoint(x: 0.88, y: 1)
        unreadFill.isUserInteractionEnabled = false
        unreadFill.isHidden = true
        unreadFill.layer.masksToBounds = false
        unreadGradient.masksToBounds = true
        let previewTrailing = previewLabel.trailingAnchor.constraint(
            equalTo: foreground.trailingAnchor,
            constant: -rowTrailing
        )
        previewTrailingConstraint = previewTrailing
        let titleToTime = titleRow.trailingAnchor.constraint(
            equalTo: timeLabel.leadingAnchor,
            constant: -8
        )
        titleToTimeConstraint = titleToTime
        let titleToMuted = titleRow.trailingAnchor.constraint(
            equalTo: mutedBell.leadingAnchor,
            constant: -6
        )
        titleToMutedConstraint = titleToMuted
        let previewLeading = previewLabel.leadingAnchor.constraint(
            equalTo: titleRow.leadingAnchor
        )
        previewLeadingConstraint = previewLeading
        let stickerLeading = previewLabel.leadingAnchor.constraint(
            equalTo: previewStickerView.trailingAnchor,
            constant: 5
        )
        previewStickerLeadingConstraint = stickerLeading
        previewStickerView.contentMode = .scaleAspectFit
        previewStickerView.clipsToBounds = true
        previewStickerView.isHidden = true

        NSLayoutConstraint.activate([
            foreground.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            foreground.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            foreground.topAnchor.constraint(equalTo: contentView.topAnchor),
            foreground.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            pressSurface.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            pressSurface.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            pressSurface.topAnchor.constraint(equalTo: contentView.topAnchor),
            pressSurface.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),

            avatarView.leadingAnchor.constraint(equalTo: foreground.leadingAnchor,
                                               constant: rowLeading),
            avatarView.centerYAnchor.constraint(equalTo: foreground.centerYAnchor),
            avatarView.widthAnchor.constraint(equalToConstant: avatarSize),
            avatarView.heightAnchor.constraint(equalToConstant: avatarSize),

            titleRow.leadingAnchor.constraint(equalTo: avatarView.trailingAnchor,
                                              constant: avatarGap),
            titleToTime,
            titleLabel.firstBaselineAnchor.constraint(
                equalTo: foreground.topAnchor,
                constant: NativeChatRowMetrics.titleBaseline
            ),
            titleRow.heightAnchor.constraint(greaterThanOrEqualToConstant: 22),

            mutedBell.trailingAnchor.constraint(equalTo: timeLabel.leadingAnchor,
                                                constant: -5),
            mutedBell.centerYAnchor.constraint(equalTo: timeLabel.centerYAnchor),

            previewStickerView.leadingAnchor.constraint(
                equalTo: titleRow.leadingAnchor
            ),
            previewStickerView.centerYAnchor.constraint(
                equalTo: previewLabel.centerYAnchor
            ),
            previewStickerView.widthAnchor.constraint(equalToConstant: 18),
            previewStickerView.heightAnchor.constraint(equalToConstant: 18),
            previewLeading,
            previewLabel.firstBaselineAnchor.constraint(
                equalTo: foreground.topAnchor,
                constant: NativeChatRowMetrics.previewBaseline
            ),
            previewLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 19),
            previewTrailing,

            timeLabel.trailingAnchor.constraint(equalTo: foreground.trailingAnchor,
                                                constant: -rowTrailing),
            timeLabel.firstBaselineAnchor.constraint(
                equalTo: titleLabel.firstBaselineAnchor
            ),
            timeLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 18),
            timeMinWidth,

            unreadLabel.trailingAnchor.constraint(equalTo: avatarView.trailingAnchor,
                                                  constant: 2),
            unreadLabel.centerYAnchor.constraint(equalTo: avatarView.topAnchor,
                                                 constant: 7),
            unreadLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 18),
            unreadWidth,

            unreadFill.trailingAnchor.constraint(equalTo: unreadLabel.trailingAnchor),
            unreadFill.centerYAnchor.constraint(equalTo: unreadLabel.centerYAnchor),
            unreadFill.widthAnchor.constraint(equalTo: unreadLabel.widthAnchor),
            unreadFill.heightAnchor.constraint(equalTo: unreadLabel.heightAnchor),

            unreadBell.trailingAnchor.constraint(equalTo: avatarView.trailingAnchor,
                                                 constant: 2),
            unreadBell.centerYAnchor.constraint(equalTo: avatarView.topAnchor,
                                                constant: 7),
            unreadBell.widthAnchor.constraint(equalToConstant: 16),
            unreadBell.heightAnchor.constraint(equalToConstant: 16),

            divider.leadingAnchor.constraint(equalTo: foreground.leadingAnchor,
                                             constant: dividerLeading),
            divider.trailingAnchor.constraint(equalTo: foreground.trailingAnchor),
            divider.bottomAnchor.constraint(equalTo: foreground.bottomAnchor),
            divider.heightAnchor.constraint(equalToConstant: 0.5)
        ])

        titleLabel.font = .systemFont(ofSize: 17, weight: .medium)
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.numberOfLines = 1
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        mutedBell.image = UIImage(
            systemName: "bell.slash.fill",
            withConfiguration: UIImage.SymbolConfiguration(
                pointSize: 10.5,
                weight: .semibold
            )
        )
        mutedBell.contentMode = .scaleAspectFit
        mutedBell.isHidden = true
        mutedBell.setContentHuggingPriority(.required, for: .horizontal)
        mutedBell.setContentCompressionResistancePriority(
            .required,
            for: .horizontal
        )
        NSLayoutConstraint.activate([
            mutedBell.widthAnchor.constraint(equalToConstant: 12),
            mutedBell.heightAnchor.constraint(equalToConstant: 13)
        ])
        memberLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        previewLabel.font = .systemFont(ofSize: 14, weight: .regular)
        previewLabel.lineBreakMode = .byTruncatingTail
        previewLabel.numberOfLines = 1
        previewLabel.clipsToBounds = true
        timeLabel.font = .systemFont(ofSize: 13, weight: .regular)
        timeLabel.textAlignment = .right
        timeLabel.lineBreakMode = .byClipping
        timeLabel.numberOfLines = 1
        timeLabel.adjustsFontSizeToFitWidth = false
        timeLabel.setContentHuggingPriority(.required, for: .horizontal)
        timeLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        unreadLabel.textAlignment = .center
        unreadBell.isHidden = true
        unreadLabel.font = .systemFont(ofSize: 10, weight: .bold)
        unreadLabel.adjustsFontSizeToFitWidth = true
        unreadLabel.minimumScaleFactor = 0.9
        memberLabel.font = .systemFont(ofSize: 8.5, weight: .semibold)
        memberLabel.textColor = .white
        memberLabel.layer.cornerRadius = 4
        memberLabel.clipsToBounds = true
    }

    private func applyTitleTrailingState(muted: Bool) {
        if muted {
            titleToTimeConstraint?.isActive = false
            titleToMutedConstraint?.isActive = true
        } else {
            titleToMutedConstraint?.isActive = false
            titleToTimeConstraint?.isActive = true
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        surfaceDepth.frame = foreground.bounds
        unreadGradient.frame = unreadFill.bounds
        unreadGradient.cornerRadius = unreadFill.layer.cornerRadius
        unreadFill.layer.shadowPath = UIBezierPath(
            roundedRect: unreadFill.bounds,
            cornerRadius: unreadFill.layer.cornerRadius
        ).cgPath
        CATransaction.commit()
    }

    override func setHighlighted(_ highlighted: Bool, animated: Bool) {
        super.setHighlighted(highlighted, animated: animated)
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        UIView.animate(
            withDuration: highlighted ? 0.08 : 0.24,
            delay: 0,
            options: [
                .allowUserInteraction,
                .beginFromCurrentState,
                .curveEaseOut
            ]
        ) {
            self.pressSurface.alpha = highlighted ? 1 : 0
            self.foreground.transform = highlighted && !reduceMotion
                ? CGAffineTransform(scaleX: 0.997, y: 0.994)
                : .identity
            self.avatarView.transform = highlighted && !reduceMotion
                ? CGAffineTransform(scaleX: 0.975, y: 0.975)
                : .identity
        }
    }

    @discardableResult
    func openFromSelection() -> Bool {
        guard let configuration else { return false }
        configuration.onOpen()
        return true
    }

    private func localized(_ zh: String, _ en: String, _ ru: String) -> String {
        if Lang.isRussian { return ru }
        if Lang.isEnglish { return en }
        return zh
    }

    private func configureAccessibility(_ configuration: NativeChatRowConfiguration) {
        let signature = [
            configuration.title,
            configuration.preview,
            configuration.mentionPrefix,
            configuration.time,
            String(configuration.unread),
            configuration.isPinned ? "1" : "0",
            configuration.unreadMuted ? "muted" : "loud",
            Lang.code
        ].joined(separator: "\u{1E}")
        guard accessibilitySignature != signature else { return }
        accessibilitySignature = signature
        isAccessibilityElement = true
        accessibilityTraits = .button
        let unread = configuration.unread > 0
            ? localized("\(configuration.unread) 条未读",
                        "\(configuration.unread) unread",
                        "\(configuration.unread) непрочитанных")
            : ""
        accessibilityLabel = [
            configuration.title,
            unread,
            configuration.time,
            configuration.mentionPrefix + configuration.preview
        ]
        .filter { !$0.isEmpty }
        .joined(separator: "，")
        accessibilityHint = localized("打开聊天，向左滑动可查看更多操作",
                                      "Open chat. Swipe left for more actions",
                                      "Открыть чат. Смахните влево для дополнительных действий")

        let pinTitle = configuration.isPinned
            ? localized("取消置顶", "Unpin", "Открепить")
            : localized("置顶", "Pin", "Закрепить")
        let unreadTitle = localized("标为未读", "Mark unread", "Отметить непрочитанным")
        let hideTitle = localized("不显示", "Hide", "Скрыть")
        let deleteTitle = localized("删除", "Delete", "Удалить")

        accessibilityCustomActions = [
            UIAccessibilityCustomAction(name: pinTitle) { [weak self] _ in
                guard let self, let current = self.configuration else { return false }
                current.onPin(!current.isPinned)
                return true
            },
            UIAccessibilityCustomAction(name: unreadTitle) { [weak self] _ in
                guard let action = self?.configuration?.onUnread else { return false }
                action()
                return true
            },
            UIAccessibilityCustomAction(name: hideTitle) { [weak self] _ in
                guard let action = self?.configuration?.onHide else { return false }
                action()
                return true
            },
            UIAccessibilityCustomAction(name: deleteTitle) { [weak self] _ in
                guard let self, let action = self.configuration?.onDelete else { return false }
                action()
                return true
            }
        ]
    }

    override func accessibilityActivate() -> Bool {
        guard let configuration else { return false }
        configuration.onOpen()
        return true
    }

}

private final class PaddingLabel: UILabel {
    private let insets: UIEdgeInsets

    init(insets: UIEdgeInsets) {
        self.insets = insets
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + insets.left + insets.right,
                      height: size.height + insets.top + insets.bottom)
    }
}

private final class NativeGroupSphereOverlayView: UIView {
    private let depth = CAGradientLayer()
    private let highlight = CAGradientLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        clipsToBounds = true
        layer.cornerCurve = .continuous

        depth.type = .axial
        depth.startPoint = CGPoint(x: 0.08, y: 0.04)
        depth.endPoint = CGPoint(x: 0.92, y: 0.96)
        layer.addSublayer(depth)

        highlight.type = .radial
        highlight.startPoint = CGPoint(x: 0.31, y: 0.24)
        highlight.endPoint = CGPoint(x: 1.02, y: 1.02)
        highlight.locations = [0, 0.28, 0.62, 1]
        layer.addSublayer(highlight)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        depth.frame = bounds
        highlight.frame = bounds
        layer.cornerRadius = min(bounds.width, bounds.height) / 2
    }

    func setDark(_ dark: Bool) {
        depth.colors = [
            UIColor.white.withAlphaComponent(0.11).cgColor,
            UIColor.clear.cgColor,
            UIColor.black.withAlphaComponent(0.15).cgColor
        ]
        highlight.colors = [
            UIColor.white.withAlphaComponent(dark ? 0.22 : 0.30).cgColor,
            UIColor.white.withAlphaComponent(0.075).cgColor,
            UIColor.clear.cgColor,
            UIColor.black.withAlphaComponent(dark ? 0.24 : 0.17).cgColor
        ]
        layer.borderWidth = 0.7
        layer.borderColor = (
            dark
                ? UIColor.white.withAlphaComponent(0.28)
                : UIColor.white.withAlphaComponent(0.46)
        ).cgColor
    }
}

final class NativeChatAvatarView: UIView {
    private let tileContainer = UIView()
    private let sphereOverlay = NativeGroupSphereOverlayView()
    private let tileViews = (0..<GroupMosaicGeometry.previewMemberLimit).map {
        _ in UIImageView()
    }
    private let fallbackIcon = UIImageView()
    private let overflowLabel = UILabel()
    private var tilePaths = Array(
        repeating: "",
        count: GroupMosaicGeometry.previewMemberLimit
    )
    private var requestedPaths = Array(
        repeating: "",
        count: GroupMosaicGeometry.previewMemberLimit
    )
    private let moodLabel = UILabel()
    private let onlineDot = UIView()
    private let musicRing = CAShapeLayer()
    private let musicOrbit = UIView()
    private let musicNote = UIImageView()
    private var token = UUID()
    private var listening = false
    private var sourceSignature = ""
    private var memberCount = 1
    private var isGroupAvatar = false

    var hasVisibleImage: Bool {
        tileViews.contains { !$0.isHidden && $0.image != nil }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = false
        tileContainer.clipsToBounds = true
        tileContainer.layer.cornerRadius = 25
        tileContainer.layer.cornerCurve = .continuous
        tileContainer.backgroundColor = UIColor.secondarySystemFill
        tileContainer.layer.borderWidth = 0.5
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.13
        layer.shadowRadius = 1.8
        layer.shadowOffset = CGSize(width: 0, height: 0.9)
        musicRing.fillColor = UIColor.clear.cgColor
        musicRing.strokeColor = UIColor(hex: 0x25D366).cgColor
        musicRing.lineWidth = 2
        musicRing.lineCap = .round
        musicRing.isHidden = true
        layer.addSublayer(musicRing)
        addSubview(tileContainer)
        addSubview(sphereOverlay)
        tileViews.forEach {
            $0.contentMode = .scaleAspectFill
            $0.clipsToBounds = true
            $0.backgroundColor = UIColor.tertiarySystemFill
            $0.layer.cornerCurve = .continuous
            tileContainer.addSubview($0)
        }
        fallbackIcon.contentMode = .scaleAspectFit
        fallbackIcon.tintColor = .secondaryLabel
        fallbackIcon.isUserInteractionEnabled = false
        tileContainer.addSubview(fallbackIcon)
        overflowLabel.isHidden = true
        overflowLabel.textAlignment = .center
        overflowLabel.adjustsFontSizeToFitWidth = true
        overflowLabel.minimumScaleFactor = 0.72
        overflowLabel.numberOfLines = 1
        overflowLabel.layer.cornerCurve = .continuous
        overflowLabel.clipsToBounds = true
        tileContainer.addSubview(overflowLabel)
        moodLabel.font = .systemFont(ofSize: 9)
        moodLabel.textAlignment = .center
        moodLabel.backgroundColor = .clear
        moodLabel.layer.cornerRadius = 0
        moodLabel.clipsToBounds = false
        addSubview(moodLabel)
        onlineDot.backgroundColor = .systemGreen
        onlineDot.layer.cornerRadius = 5.5
        onlineDot.layer.borderWidth = 2
        addSubview(onlineDot)
        musicOrbit.isUserInteractionEnabled = false
        musicOrbit.isHidden = true
        addSubview(musicOrbit)
        musicNote.image = UIImage(systemName: "music.note")
        musicNote.tintColor = .white
        musicNote.contentMode = .scaleAspectFit
        musicNote.backgroundColor = UIColor(hex: 0x25D366)
        musicNote.layer.cornerRadius = 7.5
        musicNote.layer.borderWidth = 0
        musicOrbit.addSubview(musicNote)
        applyAvatarTheme()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        tileContainer.frame = bounds
        tileContainer.layer.cornerRadius = min(bounds.width, bounds.height) / 2
        sphereOverlay.frame = bounds
        sphereOverlay.isHidden = !isGroupAvatar
        layer.shadowPath = UIBezierPath(ovalIn: bounds).cgPath
        fallbackIcon.frame = bounds.insetBy(dx: bounds.width * 0.27,
                                            dy: bounds.height * 0.27)
        let gap: CGFloat = 1.2
        let count = GroupMosaicGeometry.previewCount(memberCount)
        let frames = GroupMosaicGeometry.frames(
            in: bounds,
            count: count,
            gap: gap
        )
        for (index, imageView) in tileViews.enumerated() {
            guard index < frames.count else {
                imageView.frame = .zero
                continue
            }
            let frame = frames[index]
            imageView.frame = frame
            imageView.layer.cornerRadius = tileCornerRadius(
                for: frame,
                count: count
            )
            imageView.layer.borderWidth =
                GroupMosaicGeometry.usesDiagonalOverlap(count) ? 1 : 0
        }
        layoutOverflow(count: count, frames: frames)
        moodLabel.frame = CGRect(x: bounds.width - 16, y: bounds.height - 16, width: 17, height: 17)
        onlineDot.frame = CGRect(x: bounds.width - 11, y: bounds.height - 11, width: 11, height: 11)
        onlineDot.layer.cornerRadius = 5.5
        let ringRect = bounds.insetBy(dx: -2.2, dy: -2.2)
        musicRing.frame = bounds
        musicRing.path = UIBezierPath(ovalIn: ringRect).cgPath
        musicRing.lineDashPattern = [
            NSNumber(value: Double(max(7, bounds.width * 0.18))),
            NSNumber(value: Double(max(5, bounds.width * 0.11)))
        ]
        musicOrbit.frame = bounds
        musicNote.frame = CGRect(
            x: (bounds.width - 15) / 2,
            y: -7,
            width: 15,
            height: 15
        )
        updateFallback()
    }

    func invalidate() {
        token = UUID()
        sourceSignature = ""
        requestedPaths = Array(
            repeating: "",
            count: GroupMosaicGeometry.previewMemberLimit
        )
        stopMusicOrbit()
    }

    func configure(paths: [String],
                   chatId: String,
                   memberIds: [String],
                   totalGroupMembers: Int = 1,
                   group: Bool,
                   online: Bool,
                   listening: Bool,
                   mood: String) {
        fallbackIcon.image = UIImage(
            systemName: group ? "person.3.fill" : "person.fill"
        )
        isGroupAvatar = group
        sphereOverlay.isHidden = !group
        memberCount = group ? max(1, totalGroupMembers) : 1
        let shown = group
            ? Array(paths.prefix(GroupMosaicGeometry.previewMemberLimit))
            : Array(paths.prefix(1))
        let stableShown = shown.map(ImageCacheKey.stablePath)
        let nextSourceSignature = [
            stableShown.joined(separator: "\u{1F}"),
            chatId,
            memberIds.prefix(
                GroupMosaicGeometry.previewMemberLimit
            ).joined(separator: "\u{1F}"),
            "\(memberCount)",
            group ? "1" : "0"
        ].joined(separator: "\u{1E}")
        let sourceChanged = nextSourceSignature != sourceSignature
        if sourceChanged {
            sourceSignature = nextSourceSignature
            token = UUID()
            apply(paths: shown)
        }
        let requestToken = token
        if sourceChanged,
           group,
           !chatId.hasPrefix("stress-chat-"),
           shown.filter({ !$0.isEmpty }).count
                < GroupMosaicGeometry.previewCount(memberCount) {
            NativeGroupAvatarCache.shared.paths(chatId: chatId, memberIds: memberIds) { [weak self] resolved in
                guard let self, self.token == requestToken else { return }
                self.apply(paths: Array(
                    resolved.prefix(GroupMosaicGeometry.previewMemberLimit)
                ))
                self.setNeedsLayout()
            }
        }
        onlineDot.isHidden = !online
        moodLabel.isHidden = online || mood.isEmpty
        moodLabel.text = mood
        self.listening = listening
        musicRing.isHidden = !listening
        musicOrbit.isHidden = !listening
        if listening {
            startMusicOrbit()
        } else {
            stopMusicOrbit()
        }
        applyAvatarTheme()
        setNeedsLayout()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.hasDifferentColorAppearance(comparedTo: traitCollection)
            == true {
            applyAvatarTheme()
        }
    }

    private func applyAvatarTheme() {
        let dark = traitCollection.userInterfaceStyle == .dark
        layer.shadowOpacity = dark ? 0.28 : 0.11
        layer.shadowRadius = dark ? 2.8 : 2.2
        layer.shadowOffset = CGSize(width: 0, height: dark ? 1.3 : 1.0)
        sphereOverlay.setDark(dark)
        tileContainer.layer.borderColor = (
            dark ? UIColor.white.withAlphaComponent(0.10)
                 : UIColor.white.withAlphaComponent(0.42)
        ).cgColor
        onlineDot.layer.borderColor = (dark ? UIColor.black : UIColor.white).cgColor
        overflowLabel.backgroundColor = dark
            ? UIColor(hex: 0x292D32)
            : UIColor(hex: 0xE9E9EC)
        let tileBorder = dark
            ? UIColor(hex: 0x222528)
            : UIColor(hex: 0xE8E8EC)
        tileViews.forEach {
            $0.layer.borderColor = tileBorder.cgColor
        }
        overflowLabel.textColor = .secondaryLabel
        overflowLabel.font = .systemFont(
            ofSize: max(9, bounds.width * 0.12),
            weight: .semibold
        )
    }

    private func updateFallback() {
        fallbackIcon.isHidden = tileViews.contains {
            !$0.isHidden && $0.image != nil
        }
    }

    private func tileCornerRadius(for frame: CGRect, count: Int) -> CGFloat {
        guard count > 1 else { return 0 }
        return min(bounds.width >= 60 ? 4.2 : 3.2,
                   max(1.2, min(frame.width, frame.height) * 0.14))
    }

    private func layoutOverflow(count: Int, frames: [CGRect]) {
        guard memberCount > GroupMosaicGeometry.previewMemberLimit,
              count == GroupMosaicGeometry.previewMemberLimit,
              let frame = frames.last else {
            overflowLabel.isHidden = true
            return
        }
        overflowLabel.isHidden = false
        overflowLabel.frame = frame
        overflowLabel.layer.cornerRadius = tileCornerRadius(
            for: frame,
            count: count
        )
        overflowLabel.text = GroupMosaicGeometry.overflowText(for: memberCount)
    }

    private func startMusicOrbit() {
        guard !UIAccessibility.isReduceMotionEnabled else {
            musicOrbit.layer.removeAnimation(forKey: "music-orbit")
            musicOrbit.transform = .identity
            return
        }
        guard musicOrbit.layer.animation(forKey: "music-orbit") == nil else { return }
        let spin = CABasicAnimation(keyPath: "transform.rotation.z")
        spin.fromValue = 0
        spin.toValue = Double.pi * 2
        spin.duration = 3.4
        spin.repeatCount = .infinity
        spin.timingFunction = CAMediaTimingFunction(name: .linear)
        musicOrbit.layer.add(spin, forKey: "music-orbit")
    }

    private func stopMusicOrbit() {
        musicOrbit.layer.removeAnimation(forKey: "music-orbit")
        musicOrbit.transform = .identity
    }

    private func apply(paths: [String]) {
        let requestToken = token
        let shown = Array(paths.prefix(GroupMosaicGeometry.previewMemberLimit))
        for (index, imageView) in tileViews.enumerated() {
            let path = index < shown.count ? shown[index] : ""
            let cacheKey = ImageCacheKey.stablePath(path)
            let visible = index < max(1, shown.count)
            let pathChanged = tilePaths[index] != cacheKey
            imageView.isHidden = !visible
            if pathChanged || path.isEmpty {
                tilePaths[index] = cacheKey
                requestedPaths[index] = ""
                imageView.image = nil
                imageView.backgroundColor = UIColor.tertiarySystemFill
            }
            guard visible, !path.isEmpty else { continue }
            if tilePaths[index] == cacheKey,
               imageView.image != nil || requestedPaths[index] == cacheKey {
                continue
            }
            requestedPaths[index] = cacheKey
            load(path: path, cacheKey: cacheKey) { [weak self, weak imageView] image in
                guard let self, self.token == requestToken, let imageView else { return }
                if self.requestedPaths[index] == cacheKey {
                    self.requestedPaths[index] = ""
                }
                if let image {
                    ImageStore.shared.putAvatar(cacheKey + "#150", image)
                    ImageStore.shared.putAvatar(cacheKey, image)
                    if imageView.image == nil {
                        imageView.image = image
                    } else {
                        UIView.transition(with: imageView,
                                          duration: 0.12,
                                          options: [.transitionCrossDissolve,
                                                    .beginFromCurrentState,
                                                    .allowUserInteraction]) {
                            imageView.image = image
                        }
                    }
                    self.updateFallback()
                }
            }
        }
        updateFallback()
    }

    private func load(path: String,
                      cacheKey: String,
                      completion: @escaping (UIImage?) -> Void) {
        let thumbnailKey = cacheKey + "#150-v2"
        let toneKey = thumbnailKey + "#wechat-tone-v2"
        if let hit = ImageStore.shared.get(toneKey) {
            completion(hit)
            return
        }
        if let source = ImageStore.shared.get(thumbnailKey)
            ?? ImageStore.shared.get(cacheKey)
            ?? ImageStore.shared.get(path + "#150")
            ?? ImageStore.shared.get(path) {
            Task {
                let hit = await Task.detached(priority: .userInitiated) {
                    AvatarImageTone.enhanced(source)
                }.value
                ImageStore.shared.put(toneKey, hit)
                await MainActor.run { completion(hit) }
            }
            return
        }
        Task {
            var data = inlineAvatarData(path)
            if data == nil {
                data = await Task.detached(priority: .userInitiated) {
                    ImageStore.shared.diskRead(cacheKey)
                        ?? ImageStore.shared.diskRead(path)
                }.value
            }
            if let url = API.shared.assetURL(path) {
                let diskImage = data.flatMap {
                    RemoteImage.downsampled($0, maxSide: 150)
                }
                if diskImage == nil {
                    data = try? await API.shared.imageData(url)
                }
            }
            guard let data else {
                await MainActor.run { completion(nil) }
                return
            }
            let rawImage = await Task.detached(priority: .userInitiated) {
                RemoteImage.downsampled(data, maxSide: 150)
                    ?? UIImage(data: data)
            }.value
            let image = await Task.detached(priority: .userInitiated) {
                rawImage.map(AvatarImageTone.enhanced)
            }.value
            if let rawImage {
                ImageStore.shared.put(thumbnailKey, rawImage)
            }
            if let image {
                ImageStore.shared.put(toneKey, image)
                Task.detached(priority: .background) {
                    ImageStore.shared.diskWrite(cacheKey, data)
                }
            }
            await MainActor.run { completion(image) }
        }
    }
}

@MainActor
private final class NativeGroupAvatarCache {
    static let shared = NativeGroupAvatarCache()
    private var cached: [String: [String]] = [:]
    private var cacheOrder: [String] = []
    private var running: [String: Task<[String], Never>] = [:]

    func paths(chatId: String,
               memberIds: [String],
               completion: @escaping @MainActor ([String]) -> Void) {
        if let hit = cached[chatId] {
            completion(hit)
            return
        }
        if let task = running[chatId] {
            Task {
                let paths = await task.value
                completion(paths)
            }
            return
        }
        let limit = GroupMosaicGeometry.previewMemberLimit
        let ids = Array(memberIds.prefix(limit))
        let task = Task { () -> [String] in
            guard let result = try? await API.shared.chatMembersPage(
                chatId: chatId,
                limit: limit,
                cursor: 0
            ) else {
                return ids.map { _ in "" }
            }
            let byId = Dictionary(
                result.members.prefix(limit).map { ($0.id, $0) },
                uniquingKeysWith: { _, latest in latest }
            )
            var ordered = ids.compactMap { byId[$0]?.id }
            for member in result.members.prefix(limit)
                where ordered.count < limit && !ordered.contains(member.id) {
                ordered.append(member.id)
            }
            return ordered.prefix(limit).map { byId[$0]?.avatarPath ?? "" }
        }
        running[chatId] = task
        Task {
            let paths = await task.value
            cached[chatId] = paths
            cacheOrder.append(chatId)
            running[chatId] = nil
            if cacheOrder.count > 1_500 {
                let dropped = cacheOrder.prefix(300)
                cacheOrder.removeFirst(dropped.count)
                for id in dropped {
                    cached.removeValue(forKey: id)
                }
            }
            completion(paths)
        }
    }
}
