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

/// One conversation-row optical grid shared by every row. At the default
/// settings the iMessage type scale is 17 / 15 / 13pt inside a 74pt row
/// with a 50pt avatar, and app font size, Care Mode and Dynamic Type all
/// feed the exact same scaling path.
enum NativeChatRowMetrics {
    private static var cacheReady = false
    private static var cachedDynamicScale: CGFloat?
    private static var cachedCombinedScale: CGFloat?
    private static var cachedAppScale: CGFloat = -1
    private static var cachedCareScale: CGFloat = -1
    private static var cachedFamily = ""
    private static var cachedContentSizeCategory: UIContentSizeCategory?
    private static var cachedFonts: [String: UIFont] = [:]

    static let rowLeading: CGFloat = 28
    static let rowTrailing: CGFloat = 16
    static let avatarSize: CGFloat = 50
    static let avatarGap: CGFloat = 12
    static let dividerLeading: CGFloat = 90
    static let timeRailWidth: CGFloat = 52
    static let timeBaselineLift: CGFloat = 0
    static let titlePreviewSpacing: CGFloat = 3
    static let titleFontSize: CGFloat = 17
    static let previewFontSize: CGFloat = 15
    static let timeFontSize: CGFloat = 13
    static let baseRowHeight: CGFloat = 74
    static let rowVerticalPadding: CGFloat = 15
    static let dynamicTypeCap: CGFloat = 1.35

    static var titleRowHeight: CGFloat {
        max(22, ceil(titleEmphasisFont.lineHeight))
    }

    static var titleFont: UIFont {
        font(titleFontSize, weight: .regular, textStyle: .headline)
    }

    static var titleEmphasisFont: UIFont {
        font(titleFontSize, weight: .semibold, textStyle: .headline)
    }

    static var previewFont: UIFont {
        font(previewFontSize, weight: .regular, textStyle: .subheadline)
    }

    static var previewEmphasisFont: UIFont {
        font(previewFontSize, weight: .medium, textStyle: .subheadline)
    }

    static var timeFont: UIFont {
        font(timeFontSize, weight: .regular, textStyle: .footnote)
    }

    static var rowHeight: CGFloat {
        max(74, (74 + (combinedScale - 1) * 34).rounded())
    }

    static var dynamicScale: CGFloat {
        if let cachedDynamicScale { return cachedDynamicScale }
        let base: CGFloat = 17
        let scaled = UIFontMetrics(forTextStyle: .body).scaledValue(for: base)
        let resolved = min(dynamicTypeCap, max(1, scaled / base))
        cachedDynamicScale = resolved
        return resolved
    }

    static var combinedScale: CGFloat {
        if let cachedCombinedScale { return cachedCombinedScale }
        let resolved = dynamicScale * CareMode.scale
        cachedCombinedScale = resolved
        return resolved
    }

    static var titleBaseline: CGFloat {
        baselineConstants(
            titleFont: titleEmphasisFont,
            previewFont: previewFont
        ).title
    }

    static var previewBaseline: CGFloat {
        baselineConstants(
            titleFont: titleEmphasisFont,
            previewFont: previewFont
        ).preview
    }

    static func baselineConstants(
        titleFont: UIFont,
        previewFont: UIFont
    ) -> (title: CGFloat, preview: CGFloat) {
        let stackHeight = titleFont.lineHeight
            + titlePreviewSpacing
            + previewFont.lineHeight
        let top = max(0, (rowHeight - stackHeight) * 0.5)
        return (
            (top + titleFont.ascender).rounded(),
            (top + titleFont.lineHeight
                + titlePreviewSpacing
                + previewFont.ascender).rounded()
        )
    }

    static func font(_ size: CGFloat,
                     weight: UIFont.Weight,
                     textStyle: UIFont.TextStyle) -> UIFont {
        prepareFontCacheIfNeeded()
        let key = "\(size)|\(weight.rawValue)|\(textStyle.rawValue)"
        if let cached = cachedFonts[key] {
            return cached
        }
        let preferred = max(9, size * AppFontPrefs.scale * CareMode.scale)
        let metrics = UIFontMetrics(forTextStyle: textStyle)
        let scaled = metrics.scaledValue(for: preferred)
        let pointSize = max(
            9,
            min(scaled, preferred * dynamicTypeCap).rounded()
        )
        let swiftWeight = uiWeight(weight)
        if !AppFontPrefs.family.isEmpty,
           let name = appFontFaceName(in: AppFontPrefs.family, weight: swiftWeight),
           let base = UIFont(name: name, size: pointSize) {
            cachedFonts[key] = base
            return base
        }
        let resolved = UIFont.systemFont(ofSize: pointSize, weight: weight)
        cachedFonts[key] = resolved
        return resolved
    }

    static func invalidateScaleCache() {
        cacheReady = false
        cachedDynamicScale = nil
        cachedCombinedScale = nil
        cachedFonts.removeAll(keepingCapacity: true)
    }

    private static func prepareFontCacheIfNeeded() {
        let appScale = AppFontPrefs.scale
        let careScale = CareMode.scale
        let family = AppFontPrefs.family
        let category = UIApplication.shared.preferredContentSizeCategory
        guard cacheReady,
              cachedAppScale == appScale,
              cachedCareScale == careScale,
              cachedFamily == family,
              cachedContentSizeCategory == category else {
            cacheReady = true
            cachedAppScale = appScale
            cachedCareScale = careScale
            cachedFamily = family
            cachedContentSizeCategory = category
            cachedFonts.removeAll(keepingCapacity: true)
            return
        }
    }

    static func swiftFont(
        _ size: CGFloat,
        weight: UIFont.Weight,
        textStyle: UIFont.TextStyle
    ) -> Font {
        Font(font(size, weight: weight, textStyle: textStyle))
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
    var groupMemberCount: Int = 0
    var avatarIsGroup: Bool
    var showsGroupSenderPrefix: Bool = false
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
    var lastMessageIsMine: Bool = false
    var isSelected: Bool = false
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
    private static let previewAccentInk = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(hex: 0xFA5151)
            : .systemBlue
    }
    private static let previewFailureInk = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(hex: 0xFA5151)
            : .systemRed
    }
    private static let utilityInk = UIColor.secondaryLabel

    private let foreground = UIView()
    private let highlightBackdrop = UIView()
    private let selectionBackdrop = UIView()
    private let selectionGradient = CAGradientLayer()
    private let avatarView = NativeChatAvatarView()
    private let titleLabel = UILabel()
    private let groupCountLabel = UILabel()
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
    private let unreadDot = UIView()
    private let divider = UIView()
    private var configuration: NativeChatRowConfiguration?
    private var avatarSignature = ""
    private var accessibilitySignature = ""
    private var timeMinWidthConstraint: NSLayoutConstraint?
    private var previewTrailingConstraint: NSLayoutConstraint?
    private var timeTrailingConstraint: NSLayoutConstraint?
    private var avatarLeadingConstraint: NSLayoutConstraint?
    private var dividerLeadingConstraint: NSLayoutConstraint?
    private var previewLeadingConstraint: NSLayoutConstraint?
    private var previewStickerLeadingConstraint: NSLayoutConstraint?
    private var unreadWidthConstraint: NSLayoutConstraint?
    private var unreadHeightConstraint: NSLayoutConstraint?
    private var unreadCenterYConstraint: NSLayoutConstraint?
    private var unreadTrailingConstraint: NSLayoutConstraint?
    private var unreadBellTrailingConstraint: NSLayoutConstraint?
    private var titleToTimeConstraint: NSLayoutConstraint?
    private var titleToMutedConstraint: NSLayoutConstraint?
    private var titleBaselineConstraint: NSLayoutConstraint?
    private var previewBaselineConstraint: NSLayoutConstraint?
    private var titleRowHeightConstraint: NSLayoutConstraint?
    private var previewStickerToken = UUID()
    private var previewTrailingReserve: CGFloat = 0
    private var lastUnreadDotVisible = false
    private var lastUnreadCount = 0

    private let rowLeading = NativeChatRowMetrics.rowLeading
    private let avatarSize = NativeChatRowMetrics.avatarSize
    private let avatarGap = NativeChatRowMetrics.avatarGap
    private let rowTrailing = NativeChatRowMetrics.rowTrailing
    private let dividerLeading = NativeChatRowMetrics.dividerLeading
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupViews()
    }

    override func layoutSubviews() {
        avatarLeadingConstraint?.constant = rowLeading
        previewTrailingConstraint?.constant = -rowTrailing - previewTrailingReserve
        timeTrailingConstraint?.constant = -rowTrailing
        dividerLeadingConstraint?.constant = dividerLeading
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        selectionGradient.frame = selectionBackdrop.bounds
        selectionGradient.cornerRadius =
            selectionBackdrop.layer.cornerRadius
        unreadGradient.frame = unreadFill.bounds
        unreadGradient.cornerRadius = unreadFill.layer.cornerRadius
        unreadFill.layer.shadowPath = UIBezierPath(
            roundedRect: unreadFill.bounds,
            cornerRadius: unreadFill.layer.cornerRadius
        ).cgPath
        CATransaction.commit()
        super.layoutSubviews()
    }

    override func setHighlighted(_ highlighted: Bool, animated: Bool) {
        super.setHighlighted(highlighted, animated: animated)
        let active = highlighted && !UIAccessibility.isReduceMotionEnabled
        if UIAccessibility.isReduceMotionEnabled {
            highlightBackdrop.layer.removeAllAnimations()
            highlightBackdrop.alpha = active ? 1 : 0
            return
        }
        UIView.animate(
            withDuration: active ? 0.08 : 0.16,
            delay: 0,
            options: [
                .allowUserInteraction,
                .beginFromCurrentState,
                .curveEaseOut
            ]
        ) {
            self.highlightBackdrop.alpha = active ? 1 : 0
        }
    }

    /// Keeps the Messages scroll plane rigid. UIKit may keep a highlighted
    /// row alive while it leaves the viewport and later reuses it; every
    /// lifecycle transition clears row-level transforms before the next frame.
    func resetRowPresentation() {
        transform = .identity
        contentView.transform = .identity
        foreground.transform = .identity
        foreground.alpha = 1
        highlightBackdrop.layer.removeAllAnimations()
        highlightBackdrop.alpha = 0
        selectionBackdrop.transform = .identity
        selectionBackdrop.layer.removeAllAnimations()
        layer.removeAllAnimations()
        contentView.layer.removeAllAnimations()
        foreground.layer.removeAllAnimations()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        resetRowPresentation()
        selectionBackdrop.isHidden = true
        selectionBackdrop.alpha = 0
        configuration = nil
        titleLabel.text = nil
        titleLabel.attributedText = nil
        groupCountLabel.text = nil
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
        groupCountLabel.isHidden = true
        memberLabel.isHidden = true
        unreadLabel.isHidden = true
        unreadFill.isHidden = true
        unreadBell.isHidden = true
        unreadDot.isHidden = true
        unreadDot.alpha = 1
        unreadDot.transform = .identity
        lastUnreadDotVisible = false
        lastUnreadCount = 0
        unreadHeightConstraint?.constant = 18
        unreadWidthConstraint?.constant = 18
        unreadCenterYConstraint?.constant = 7
        previewTrailingReserve = 0
        previewTrailingConstraint?.constant = -rowTrailing
        titleBaselineConstraint?.constant = NativeChatRowMetrics.titleBaseline
        previewBaselineConstraint?.constant = NativeChatRowMetrics.previewBaseline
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
        highlightBackdrop.backgroundColor = configuration.isLight
            ? UIColor.black.withAlphaComponent(0.035)
            : UIColor.white.withAlphaComponent(0.055)
        let opaque = configuration.rowBackground.cgColor.alpha >= 0.999
        isOpaque = opaque
        foreground.isOpaque = opaque
        foreground.layer.isOpaque = opaque
        contentView.isOpaque = true
        applySelectionAppearance(
            selected: configuration.isSelected,
            animated: false
        )
        titleLabel.text = configuration.title
        titleLabel.textColor = configuration.titleColor
        groupCountLabel.text = nil
        groupCountLabel.isHidden = true
        groupCountLabel.font = NativeChatRowMetrics.font(
            12.5,
            weight: .regular,
            textStyle: .footnote
        )
        groupCountLabel.textColor = configuration.titleColor.withAlphaComponent(
            configuration.isLight ? 0.48 : 0.58
        )
        titleLabel.font = NativeChatRowMetrics.titleEmphasisFont
        titleLabel.allowsDefaultTighteningForTruncation = configuration.isLight
        previewLabel.allowsDefaultTighteningForTruncation = configuration.isLight
        titleLabel.layer.shadowColor = UIColor.black.cgColor
        titleLabel.layer.shadowOpacity = 0
        titleLabel.layer.shadowRadius = 0
        titleLabel.layer.shadowOffset = .zero
        titleLabel.layer.masksToBounds = false
        officialBadge.isHidden = true
        previewLabel.font = NativeChatRowMetrics.previewFont
        let baselines = NativeChatRowMetrics.baselineConstants(
            titleFont: NativeChatRowMetrics.titleEmphasisFont,
            previewFont: previewLabel.font
        )
        titleBaselineConstraint?.constant = baselines.title
        previewBaselineConstraint?.constant = baselines.preview
        titleRowHeightConstraint?.constant = NativeChatRowMetrics.titleRowHeight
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
        timeLabel.font = NativeChatRowMetrics.timeFont
        timeMinWidthConstraint?.constant = NativeChatRowMetrics.timeRailWidth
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
        unreadHeightConstraint?.constant = 18
        unreadCenterYConstraint?.constant = 7
        if !configuration.isManuallyUnread, configuration.unread > 0 {
            unreadFill.layer.shadowOpacity = 0
            unreadFill.layer.shadowRadius = 0
            unreadFill.layer.shadowOffset = .zero
            let unreadText = String(max(0, configuration.unread))
            let digits = unreadText.count
            let badgeFont = NativeChatRowMetrics.font(
                digits >= 4 ? 8 : (digits == 3 ? 9 : 10),
                weight: .semibold,
                textStyle: .caption2
            )
            unreadLabel.attributedText = nil
            unreadLabel.text = unreadText
            unreadLabel.font = badgeFont
            unreadLabel.textColor = .white
            unreadLabel.layer.cornerRadius = 9
            unreadFill.layer.cornerRadius = 9
            unreadFill.backgroundColor = ChatNotificationVisual.ui
            unreadFill.layer.shadowColor = UIColor.black.cgColor
            unreadFill.layer.shadowOpacity = 0
            unreadFill.layer.shadowRadius = 0
            unreadFill.layer.shadowOffset = .zero
            unreadGradient.colors = [
                ChatNotificationVisual.uiTop.cgColor,
                ChatNotificationVisual.ui.cgColor,
                ChatNotificationVisual.uiDepth.cgColor
            ]
            unreadGradient.locations = [0, 0.56, 1]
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
        let digits = String(max(0, unread)).count
        let numericWidth = ceil(12 + CGFloat(digits) * 5.5)
        let unreadWidth: CGFloat = configuration.isManuallyUnread
            ? 16
            : numericWidth * badgeScale
        unreadWidthConstraint?.constant = unread > 0 ? unreadWidth : 0
        let hasUnreadDot = configuration.isManuallyUnread || unread > 0
        previewTrailingReserve = 0
        previewTrailingConstraint?.constant = -rowTrailing - previewTrailingReserve
        unreadLabel.isHidden = true
        unreadFill.isHidden = true
        unreadBell.isHidden = true

        let becameVisible = hasUnreadDot && !lastUnreadDotVisible
        let becameHidden = !hasUnreadDot && lastUnreadDotVisible
        let grew = hasUnreadDot && lastUnreadCount > 0 && unread > lastUnreadCount
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        if hasUnreadDot {
            unreadDot.isHidden = false
            unreadDot.backgroundColor = ChatNotificationVisual.ui
            unreadDot.layer.cornerRadius = ChatBadgeMetrics.dot / 2
            unreadDot.layer.borderWidth = 0
            unreadDot.layer.borderColor = UIColor.clear.cgColor
            if !reduceMotion && becameVisible {
                unreadDot.transform = CGAffineTransform(scaleX: 0.58, y: 0.58)
                unreadDot.alpha = 0
                UIView.animate(
                    withDuration: 0.24,
                    delay: 0,
                    usingSpringWithDamping: 0.70,
                    initialSpringVelocity: 0.25,
                    options: [.allowUserInteraction, .beginFromCurrentState]
                ) {
                    self.unreadDot.transform = .identity
                    self.unreadDot.alpha = 1
                }
            } else if !reduceMotion && grew {
                unreadDot.transform = CGAffineTransform(scaleX: 1.22, y: 1.22)
                UIView.animate(
                    withDuration: 0.26,
                    delay: 0,
                    usingSpringWithDamping: 0.66,
                    initialSpringVelocity: 0.2,
                    options: [.allowUserInteraction, .beginFromCurrentState]
                ) {
                    self.unreadDot.transform = .identity
                }
            } else {
                unreadDot.transform = .identity
                unreadDot.alpha = 1
            }
        } else if becameHidden && !reduceMotion {
            UIView.animate(
                withDuration: 0.16,
                delay: 0,
                options: [.allowUserInteraction, .beginFromCurrentState]
            ) {
                self.unreadDot.transform = CGAffineTransform(
                    scaleX: 0.62,
                    y: 0.62
                )
                self.unreadDot.alpha = 0
            } completion: { _ in
                guard !self.lastUnreadDotVisible else { return }
                self.unreadDot.isHidden = true
                self.unreadDot.transform = .identity
                self.unreadDot.alpha = 1
            }
        } else {
            unreadDot.isHidden = true
            unreadDot.transform = .identity
            unreadDot.alpha = 1
        }
        lastUnreadDotVisible = hasUnreadDot
        lastUnreadCount = max(0, unread)

        /* One row gets one dominant state. Numeric unread/mention stays on the
           avatar and preview; low-priority growth/member marks return when
           the row is read instead of competing on every unread conversation. */
        let showsSecondaryBadges = configuration.unread == 0
            || configuration.unreadMuted
            || configuration.isManuallyUnread
        memberLabel.isHidden = configuration.memberText.isEmpty
            || !showsSecondaryBadges
        memberLabel.font = NativeChatRowMetrics.font(
            8.5,
            weight: .semibold,
            textStyle: .caption2
        )
        memberLabel.text = configuration.memberText
        memberLabel.backgroundColor = configuration.memberColor
            ?? UIColor(hex: 0xE0B44A)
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
            configuration.moodIcon,
            configuration.title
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
                                 mood: configuration.moodIcon,
                                 name: configuration.title)
        } else if !avatarView.hasVisibleImage,
                  configuration.avatarPaths.contains(where: {
                      !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                  }) {
            avatarView.configure(paths: configuration.avatarPaths,
                                 chatId: configuration.chatId,
                                 memberIds: configuration.groupMemberIds,
                                 totalGroupMembers: configuration.groupPreviewTotal,
                                 group: configuration.avatarIsGroup,
                                 online: configuration.showOnline,
                                 listening: configuration.musicListening,
                                 mood: configuration.moodIcon,
                                 name: configuration.title)
        }
        configureAccessibility(configuration)
        setNeedsLayout()
    }

    private func styledPreview(_ configuration: NativeChatRowConfiguration) -> NSAttributedString {
        let prefix = configuration.mentionPrefix
        let prefixLength = (configuration.mentionPrefix as NSString).length
        var body = configuration.preview
        if configuration.showsGroupSenderPrefix,
           let colon = body.firstIndex(where: { $0 == "：" || $0 == ":" }) {
            let head = String(body[..<colon])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let tailStart = body.index(after: colon)
            let tail = String(body[tailStart...]).trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            let invalidHead = head.isEmpty
                || head.count > 24
                || head.hasPrefix("[")
                || head.localizedCaseInsensitiveContains("http")
                || head.rangeOfCharacter(
                    from: CharacterSet(charactersIn: "/\\@")
                ) != nil
                || head.allSatisfy { $0.isNumber || $0.isWhitespace }
            if !invalidHead, !tail.isEmpty {
                let limit = Lang.isNonChinese ? 20 : 14
                let compactHead: String
                if head.count > limit {
                    compactHead = String(head.prefix(limit - 1))
                        .trimmingCharacters(in: .whitespacesAndNewlines) + "…"
                } else {
                    compactHead = head
                }
                let separator = Lang.isNonChinese
                    ? ": "
                    : "："
                body = compactHead + separator + tail
            }
        }
        let text = prefix + body
        let bodyLength = (body as NSString).length
        let result = NSMutableAttributedString(
            string: text,
            attributes: [
                .font: NativeChatRowMetrics.previewFont,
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
                .font: NativeChatRowMetrics.previewEmphasisFont,
                .foregroundColor: Self.previewAccentInk
            ], range: NSRange(location: 0, length: prefixLength))
        }

        let bodyRange = NSRange(location: prefixLength, length: bodyLength)
        guard bodyLength > 0 else { return result }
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
                value: Self.previewFailureInk,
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
                    .font: NativeChatRowMetrics.previewEmphasisFont,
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
                    .font: NativeChatRowMetrics.previewEmphasisFont,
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
        contentView.isUserInteractionEnabled = false
        contentView.addSubview(foreground)
        highlightBackdrop.alpha = 0
        highlightBackdrop.isUserInteractionEnabled = false
        highlightBackdrop.backgroundColor = .clear
        foreground.addSubview(highlightBackdrop)
        selectionBackdrop.isHidden = true
        selectionBackdrop.alpha = 0
        selectionBackdrop.isUserInteractionEnabled = false
        selectionBackdrop.backgroundColor = .clear
        selectionBackdrop.layer.cornerRadius = 18
        selectionBackdrop.layer.cornerCurve = .continuous
        selectionBackdrop.layer.masksToBounds = true
        selectionBackdrop.layer.borderWidth = 0.65
        selectionBackdrop.layer.insertSublayer(
            selectionGradient,
            at: 0
        )
        selectionGradient.startPoint = CGPoint(x: 0.12, y: 0)
        selectionGradient.endPoint = CGPoint(x: 0.88, y: 1)
        foreground.addSubview(selectionBackdrop)
        titleRow.axis = .horizontal
        titleRow.alignment = .center
        titleRow.spacing = 5
        titleRow.addArrangedSubview(titleLabel)
        titleRow.addArrangedSubview(groupCountLabel)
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
        foreground.addSubview(unreadDot)
        foreground.addSubview(divider)

        [
            foreground,
            highlightBackdrop,
            selectionBackdrop,
            avatarView,
            titleRow,
            titleLabel,
            groupCountLabel,
            mutedBell,
            officialBadge,
            memberLabel,
            previewStickerView,
            previewLabel,
            timeLabel,
            unreadFill,
            unreadLabel,
            unreadBell,
            unreadDot,
            divider
        ].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }

        let timeMinWidth = timeLabel.widthAnchor.constraint(
            greaterThanOrEqualToConstant: NativeChatRowMetrics.timeRailWidth
        )
        timeMinWidthConstraint = timeMinWidth
        let unreadWidth = unreadLabel.widthAnchor.constraint(equalToConstant: 18)
        unreadWidthConstraint = unreadWidth
        let unreadHeight = unreadLabel.heightAnchor.constraint(equalToConstant: 18)
        unreadHeightConstraint = unreadHeight
        let unreadCenterY = unreadLabel.centerYAnchor.constraint(equalTo: avatarView.topAnchor,
                                                                 constant: 7)
        unreadCenterYConstraint = unreadCenterY
        let unreadTrailing = unreadLabel.trailingAnchor.constraint(equalTo: avatarView.trailingAnchor,
                                                                   constant: 2)
        unreadTrailingConstraint = unreadTrailing
        let unreadBellTrailing = unreadBell.trailingAnchor.constraint(
            equalTo: avatarView.trailingAnchor,
            constant: 2
        )
        unreadBellTrailingConstraint = unreadBellTrailing
        let titleBaseline = titleLabel.firstBaselineAnchor.constraint(
            equalTo: foreground.topAnchor,
            constant: NativeChatRowMetrics.titleBaseline
        )
        titleBaselineConstraint = titleBaseline
        let titleHeight = titleRow.heightAnchor.constraint(
            greaterThanOrEqualToConstant: NativeChatRowMetrics.titleRowHeight
        )
        titleRowHeightConstraint = titleHeight
        let previewBaseline = previewLabel.firstBaselineAnchor.constraint(
            equalTo: foreground.topAnchor,
            constant: NativeChatRowMetrics.previewBaseline
        )
        previewBaselineConstraint = previewBaseline
        unreadFill.isUserInteractionEnabled = false
        unreadFill.isHidden = true
        unreadFill.layer.masksToBounds = false
        unreadFill.layer.insertSublayer(unreadGradient, at: 0)
        unreadGradient.startPoint = CGPoint(x: 0.5, y: 0)
        unreadGradient.endPoint = CGPoint(x: 0.5, y: 1)
        unreadGradient.masksToBounds = true
        unreadDot.isHidden = true
        unreadDot.isUserInteractionEnabled = false
        unreadDot.backgroundColor = ChatNotificationVisual.ui
        unreadDot.layer.cornerRadius = ChatBadgeMetrics.dot / 2
        unreadDot.layer.borderWidth = 0
        unreadDot.layer.masksToBounds = true
        let previewTrailing = previewLabel.trailingAnchor.constraint(
            equalTo: foreground.trailingAnchor,
            constant: -rowTrailing
        )
        previewTrailingConstraint = previewTrailing
        let timeTrailing = timeLabel.trailingAnchor.constraint(
            equalTo: foreground.trailingAnchor,
            constant: -rowTrailing
        )
        timeTrailingConstraint = timeTrailing
        let avatarLeading = avatarView.leadingAnchor.constraint(
            equalTo: foreground.leadingAnchor,
            constant: rowLeading
        )
        avatarLeadingConstraint = avatarLeading
        let dividerLeadingConstraintValue = divider.leadingAnchor.constraint(
            equalTo: foreground.leadingAnchor,
            constant: self.dividerLeading
        )
        dividerLeadingConstraint = dividerLeadingConstraintValue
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

            highlightBackdrop.leadingAnchor.constraint(
                equalTo: foreground.leadingAnchor
            ),
            highlightBackdrop.trailingAnchor.constraint(
                equalTo: foreground.trailingAnchor
            ),
            highlightBackdrop.topAnchor.constraint(
                equalTo: foreground.topAnchor
            ),
            highlightBackdrop.bottomAnchor.constraint(
                equalTo: foreground.bottomAnchor
            ),

            selectionBackdrop.leadingAnchor.constraint(
                equalTo: foreground.leadingAnchor,
                constant: 6
            ),
            selectionBackdrop.trailingAnchor.constraint(
                equalTo: foreground.trailingAnchor,
                constant: -6
            ),
            selectionBackdrop.topAnchor.constraint(
                equalTo: foreground.topAnchor,
                constant: 4
            ),
            selectionBackdrop.bottomAnchor.constraint(
                equalTo: foreground.bottomAnchor,
                constant: -4
            ),

            avatarLeading,
            avatarView.centerYAnchor.constraint(equalTo: foreground.centerYAnchor),
            avatarView.widthAnchor.constraint(equalToConstant: avatarSize),
            avatarView.heightAnchor.constraint(equalToConstant: avatarSize),

            titleRow.leadingAnchor.constraint(equalTo: avatarView.trailingAnchor,
                                              constant: avatarGap),
            titleToTime,
            titleBaseline,
            titleHeight,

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
            previewBaseline,
            previewLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 19),
            previewTrailing,

            timeTrailing,
            timeLabel.firstBaselineAnchor.constraint(
                equalTo: titleLabel.firstBaselineAnchor
            ),
            timeLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 18),
            timeMinWidth,

            unreadTrailing,
            unreadCenterY,
            unreadHeight,
            unreadWidth,

            unreadFill.trailingAnchor.constraint(equalTo: unreadLabel.trailingAnchor),
            unreadFill.centerYAnchor.constraint(equalTo: unreadLabel.centerYAnchor),
            unreadFill.widthAnchor.constraint(equalTo: unreadLabel.widthAnchor),
            unreadFill.heightAnchor.constraint(equalTo: unreadLabel.heightAnchor),

            unreadBellTrailing,
            unreadBell.centerYAnchor.constraint(
                equalTo: avatarView.topAnchor,
                constant: 7
            ),
            unreadBell.widthAnchor.constraint(equalToConstant: 16),
            unreadBell.heightAnchor.constraint(equalToConstant: 16),

            unreadDot.leadingAnchor.constraint(
                equalTo: foreground.leadingAnchor,
                constant: 8
            ),
            unreadDot.centerYAnchor.constraint(
                equalTo: avatarView.centerYAnchor
            ),
            unreadDot.widthAnchor.constraint(
                equalToConstant: ChatBadgeMetrics.dot
            ),
            unreadDot.heightAnchor.constraint(
                equalToConstant: ChatBadgeMetrics.dot
            ),

            dividerLeadingConstraintValue,
            divider.trailingAnchor.constraint(equalTo: foreground.trailingAnchor),
            divider.bottomAnchor.constraint(equalTo: foreground.bottomAnchor),
            divider.heightAnchor.constraint(equalToConstant: 0.5)
        ])

        titleLabel.font = NativeChatRowMetrics.titleFont
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.numberOfLines = 1
        titleLabel.allowsDefaultTighteningForTruncation = false
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        groupCountLabel.setContentCompressionResistancePriority(
            .required,
            for: .horizontal
        )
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
        previewLabel.font = NativeChatRowMetrics.previewFont
        previewLabel.lineBreakMode = .byTruncatingTail
        previewLabel.numberOfLines = 1
        previewLabel.allowsDefaultTighteningForTruncation = false
        previewLabel.clipsToBounds = true
        timeLabel.font = NativeChatRowMetrics.timeFont
        timeLabel.textAlignment = .right
        timeLabel.lineBreakMode = .byClipping
        timeLabel.adjustsFontSizeToFitWidth = true
        timeLabel.minimumScaleFactor = 0.86
        timeLabel.setContentHuggingPriority(.required, for: .horizontal)
        timeLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        unreadLabel.textAlignment = .center
        unreadBell.isHidden = true
        unreadLabel.font = .systemFont(ofSize: 10, weight: .bold)
        unreadLabel.adjustsFontSizeToFitWidth = true
        unreadLabel.minimumScaleFactor = 0.72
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

    func updateSelection(_ selected: Bool, animated: Bool) {
        guard configuration != nil else { return }
        configuration?.isSelected = selected
        applySelectionAppearance(
            selected: selected,
            animated: animated
        )
    }

    private func applySelectionAppearance(
        selected: Bool,
        animated: Bool
    ) {
        if selected {
            let isLight = configuration?.isLight ?? true
            let tint = UIColor.systemBlue
            selectionGradient.colors = isLight
                ? [
                    tint.withAlphaComponent(0.145).cgColor,
                    tint.withAlphaComponent(0.065).cgColor
                ]
                : [
                    tint.withAlphaComponent(0.255).cgColor,
                    tint.withAlphaComponent(0.145).cgColor
                ]
            selectionBackdrop.layer.borderColor = tint
                .withAlphaComponent(isLight ? 0.19 : 0.30)
                .cgColor
        }
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        guard animated, !reduceMotion else {
            selectionBackdrop.layer.removeAllAnimations()
            selectionBackdrop.isHidden = !selected
            selectionBackdrop.alpha = selected ? 1 : 0
            selectionBackdrop.transform = .identity
            return
        }
        selectionBackdrop.isHidden = false
        if selected {
            selectionBackdrop.transform = CGAffineTransform(
                scaleX: 0.94,
                y: 0.90
            )
            selectionBackdrop.alpha = 0
        }
        UIView.animate(
            withDuration: 0.30,
            delay: 0,
            usingSpringWithDamping: 0.80,
            initialSpringVelocity: 0.24,
            options: [
                .allowUserInteraction,
                .beginFromCurrentState
            ]
        ) {
            self.selectionBackdrop.alpha = selected ? 1 : 0
            self.selectionBackdrop.transform = .identity
        } completion: { finished in
            if finished, !selected {
                self.selectionBackdrop.isHidden = true
            }
        }
    }

    @discardableResult
    func openFromSelection() -> Bool {
        guard let configuration else { return false }
        configuration.onOpen()
        return true
    }

    /// Native lift preview for table drag-reordering. Keep the whole row,
    /// including avatar, text and badge, inside one continuous Messages-style
    /// rounded card while UIKit supplies the lift shadow and motion.
    func dragPreviewParameters() -> UIDragPreviewParameters {
        let parameters = UIDragPreviewParameters()
        parameters.backgroundColor = .clear
        let visible = bounds.insetBy(dx: 5, dy: 1)
        guard visible.width > 1, visible.height > 1 else {
            return parameters
        }
        parameters.visiblePath = UIBezierPath(
            roundedRect: visible,
            cornerRadius: 18
        )
        parameters.shadowPath = parameters.visiblePath
        return parameters
    }

    private func localized(_ zh: String, _ en: String, _ ru: String) -> String {
        if Lang.isRussian { return ru }
        if Lang.isEnglish { return en }
        if Lang.isJapanese { return Tr(zh) }
        return zh
    }

    private func configureAccessibility(_ configuration: NativeChatRowConfiguration) {
        let signature = [
            configuration.title,
            String(configuration.groupMemberCount),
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
            configuration.groupMemberCount > 0
                ? localized("\(configuration.groupMemberCount) 位成员",
                            "\(configuration.groupMemberCount) members",
                            "\(configuration.groupMemberCount) участников")
                : "",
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
    private let placeholderSurface = CAGradientLayer()
    private let sphereOverlay = NativeGroupSphereOverlayView()
    private let tileViews = (0..<GroupMosaicGeometry.previewMemberLimit).map {
        _ in UIImageView()
    }
    private let fallbackIcon = UIImageView()
    private let monogramLabel = UILabel()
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
    private var avatarIdentity = ""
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
        tileContainer.backgroundColor = .clear
        tileContainer.layer.borderWidth = 0
        tileContainer.layer.allowsEdgeAntialiasing = true
        placeholderSurface.type = .axial
        placeholderSurface.startPoint = CGPoint(x: 0.5, y: 0)
        placeholderSurface.endPoint = CGPoint(x: 0.5, y: 1)
        placeholderSurface.locations = [0, 0.56, 1]
        placeholderSurface.cornerCurve = .continuous
        placeholderSurface.masksToBounds = true
        tileContainer.layer.insertSublayer(placeholderSurface, at: 0)
        layer.allowsEdgeAntialiasing = true
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0
        layer.shadowRadius = 0
        layer.shadowOffset = .zero
        musicRing.fillColor = UIColor.clear.cgColor
        musicRing.strokeColor = UIColor(hex: 0x25D366).cgColor
        musicRing.lineWidth = 2
        musicRing.lineCap = .round
        musicRing.isHidden = true
        layer.addSublayer(musicRing)
        addSubview(tileContainer)
        addSubview(sphereOverlay)
        sphereOverlay.isHidden = true
        tileViews.forEach {
            $0.contentMode = .scaleAspectFill
            $0.clipsToBounds = true
            $0.backgroundColor = .clear
            $0.isHidden = true
            $0.layer.cornerCurve = .continuous
            $0.layer.allowsEdgeAntialiasing = true
            $0.layer.minificationFilter = .trilinear
            $0.layer.magnificationFilter = .trilinear
            tileContainer.addSubview($0)
        }
        fallbackIcon.contentMode = .scaleAspectFit
        fallbackIcon.tintColor = .secondaryLabel
        fallbackIcon.isUserInteractionEnabled = false
        tileContainer.addSubview(fallbackIcon)
        monogramLabel.isHidden = true
        monogramLabel.textAlignment = .center
        monogramLabel.adjustsFontSizeToFitWidth = true
        monogramLabel.minimumScaleFactor = 0.65
        monogramLabel.numberOfLines = 1
        monogramLabel.backgroundColor = .clear
        monogramLabel.isUserInteractionEnabled = false
        tileContainer.addSubview(monogramLabel)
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
        placeholderSurface.frame = tileContainer.bounds
        placeholderSurface.cornerRadius = tileContainer.layer.cornerRadius
        let avatarSide = min(bounds.width, bounds.height)
        sphereOverlay.frame = bounds
        sphereOverlay.isHidden = true
        fallbackIcon.frame = bounds.insetBy(dx: bounds.width * 0.27,
                                            dy: bounds.height * 0.27)
        monogramLabel.frame = bounds
        let gap = GroupMosaicGeometry.tileGap(for: avatarSide)
        let count = isGroupAvatar
            ? GroupMosaicGeometry.previewCount(memberCount)
            : 1
        let frames = GroupMosaicGeometry.frames(
            in: bounds,
            count: count,
            gap: gap
        )
        let showsMosaic = hasPlannedPhoto
        placeholderSurface.isHidden = showsMosaic
        let circularTiles = count == 1
            || GroupMosaicGeometry.usesDiagonalOverlap(count)
        for (index, imageView) in tileViews.enumerated() {
            guard index < frames.count else {
                imageView.frame = .zero
                imageView.isHidden = true
                continue
            }
            let frame = frames[index]
            imageView.frame = frame
            imageView.isHidden = !showsMosaic
            imageView.layer.cornerRadius = tileCornerRadius(
                for: frame,
                count: count,
                avatarSide: avatarSide
            )
            imageView.layer.cornerCurve = circularTiles
                ? .circular
                : .continuous
        }
        if showsMosaic {
            layoutOverflow(
                count: count,
                frames: frames,
                avatarSide: avatarSide
            )
        } else {
            overflowLabel.isHidden = true
        }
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
        applyAvatarTheme()
    }

    private var plannedTileCount: Int {
        isGroupAvatar
            ? GroupMosaicGeometry.previewCount(memberCount)
            : 1
    }

    private var hasPlannedPhoto: Bool {
        tilePaths.prefix(plannedTileCount).contains { !$0.isEmpty }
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
                   mood: String,
                   name: String = "") {
        fallbackIcon.image = UIImage(
            systemName: group ? "person.3.fill" : "person.fill",
            withConfiguration: UIImage.SymbolConfiguration(
                pointSize: 22,
                weight: .medium
            )
        )
        isGroupAvatar = group
        monogramLabel.text = group ? "" : monogramText(name)
        sphereOverlay.isHidden = true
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
        let identityChanged = avatarIdentity != chatId
        avatarIdentity = chatId
        if sourceChanged {
            sourceSignature = nextSourceSignature
            token = UUID()
            apply(paths: shown, clearChangedImages: identityChanged)
        } else if shown.indices.contains(where: { index in
            let path = shown[index].trimmingCharacters(in: .whitespacesAndNewlines)
            return !path.isEmpty
                && tileViews[index].image == nil
                && requestedPaths[index].isEmpty
        }) {
            apply(paths: shown, clearChangedImages: false)
        }
        let requestToken = token
        if sourceChanged,
           group,
           !chatId.hasPrefix("stress-chat-"),
           shown.filter({ !$0.isEmpty }).count
                < GroupMosaicGeometry.previewCount(memberCount) {
            NativeGroupAvatarCache.shared.paths(chatId: chatId, memberIds: memberIds) { [weak self] resolved in
                guard let self, self.token == requestToken else { return }
                self.apply(
                    paths: Array(
                        resolved.prefix(GroupMosaicGeometry.previewMemberLimit)
                    ),
                    clearChangedImages: false
                )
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
        sphereOverlay.isHidden = true
        tileContainer.layer.borderWidth = 0
        tileContainer.layer.borderColor = UIColor.clear.cgColor
        layer.shadowOpacity = 0
        layer.shadowRadius = 0
        layer.shadowOffset = .zero
        layer.shadowPath = nil
        let placeholder = placeholderColor(dark)
        let placeholderInk = dark
            ? UIColor(hex: 0xD6DEE6)
            : UIColor.white
        tileContainer.backgroundColor = .clear
        placeholderSurface.colors = dark
            ? [
                UIColor(hex: 0x3C4149).cgColor,
                UIColor(hex: 0x33373E).cgColor,
                UIColor(hex: 0x2A2D33).cgColor
            ]
            : [
                UIColor(hex: 0x98A2AE).cgColor,
                UIColor(hex: 0x8F99A5).cgColor,
                UIColor(hex: 0x838D99).cgColor
            ]
        fallbackIcon.tintColor = placeholderInk
        monogramLabel.textColor = placeholderInk
        let avatarSide = min(bounds.width, bounds.height)
        let monogramSize = max(9, min(23, avatarSide * 0.42))
        let baseFont = UIFont.systemFont(
            ofSize: monogramSize,
            weight: .semibold
        )
        if let rounded = baseFont.fontDescriptor.withDesign(.rounded) {
            monogramLabel.font = UIFont(
                descriptor: rounded,
                size: monogramSize
            )
        } else {
            monogramLabel.font = baseFont
        }
        onlineDot.layer.borderColor = (dark ? UIColor.black : UIColor.white).cgColor
        overflowLabel.backgroundColor = placeholder
        for imageView in tileViews {
            imageView.backgroundColor = imageView.image == nil
                ? placeholder
                : .clear
            applyPhotoFinish(
                to: imageView,
                dark: dark
            )
        }
        overflowLabel.textColor = placeholderInk
        overflowLabel.font = .systemFont(
            ofSize: GroupMosaicGeometry.overflowFontSize(
                for: min(bounds.width, bounds.height)
            ),
            weight: .semibold
        )
    }

    private func placeholderColor(_ dark: Bool) -> UIColor {
        dark
            ? UIColor(hex: 0x33373E)
            : UIColor(hex: 0x8F99A5)
    }

    private func applyPhotoFinish(
        to imageView: UIImageView,
        dark: Bool
    ) {
        guard imageView.image != nil else {
            imageView.layer.borderWidth = 0
            imageView.layer.borderColor = UIColor.clear.cgColor
            return
        }
        let count = plannedTileCount
        if isGroupAvatar,
           count > 1,
           GroupMosaicGeometry.usesDiagonalOverlap(count) {
            imageView.layer.borderWidth = 0.8
            imageView.layer.borderColor = (
                dark
                    ? UIColor.white.withAlphaComponent(0.20)
                    : UIColor.black.withAlphaComponent(0.12)
            ).cgColor
        } else if isGroupAvatar, count > 1 {
            imageView.layer.borderWidth = 0.32
            imageView.layer.borderColor = (
                dark
                    ? UIColor.white.withAlphaComponent(0.10)
                    : UIColor.black.withAlphaComponent(0.06)
            ).cgColor
        } else {
            imageView.layer.borderWidth = 0.4
            imageView.layer.borderColor = (
                dark
                    ? UIColor.white.withAlphaComponent(0.11)
                    : UIColor.black.withAlphaComponent(0.075)
            ).cgColor
        }
    }

    private func updateFallback() {
        let hasImage = tileViews.contains {
            !$0.isHidden && $0.image != nil
        }
        let hasMonogram = !isGroupAvatar
            && !(monogramLabel.text ?? "").isEmpty
        fallbackIcon.isHidden = hasImage
            || hasMonogram
            || (isGroupAvatar && hasPlannedPhoto)
        monogramLabel.isHidden = hasImage || !hasMonogram
    }

    private func monogramText(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let words = trimmed.split {
            $0.isWhitespace
        }
        guard let first = words.first?.first else { return "" }
        if words.count >= 2, let second = words[1].first {
            return (String(first) + String(second)).uppercased()
        }
        return String(first).uppercased()
    }

    private func tileCornerRadius(
        for frame: CGRect,
        count: Int,
        avatarSide: CGFloat
    ) -> CGFloat {
        GroupMosaicGeometry.tileCornerRadius(
            for: frame,
            avatarSide: avatarSide,
            count: count
        )
    }

    private func layoutOverflow(
        count: Int,
        frames: [CGRect],
        avatarSide: CGFloat
    ) {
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
            count: count,
            avatarSide: avatarSide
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

    private func apply(paths: [String], clearChangedImages: Bool) {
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
                if path.isEmpty {
                    imageView.image = nil
                    imageView.backgroundColor = placeholderColor(
                        traitCollection.userInterfaceStyle == .dark
                    )
                } else if clearChangedImages {
                    imageView.image = nil
                    imageView.backgroundColor = placeholderColor(
                        traitCollection.userInterfaceStyle == .dark
                    )
                }
            }
            if !hasPlannedPhoto {
                imageView.isHidden = true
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
                    imageView.backgroundColor = .clear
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
                    self.applyPhotoFinish(
                        to: imageView,
                        dark: self.traitCollection.userInterfaceStyle == .dark
                    )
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
        let publish: (UIImage) -> Void = { source in
            ImageStore.shared.putAvatar(thumbnailKey, source)
            ImageStore.shared.putAvatar(cacheKey, source)
            completion(source)
        }
        if let source = ImageStore.shared.get(thumbnailKey)
            ?? ImageStore.shared.get(cacheKey)
            ?? ImageStore.shared.get(path + "#150")
            ?? ImageStore.shared.get(path) {
            publish(source)
            return
        }
        Task {
            guard let source = await ImageStore.shared.loadImage(
                path,
                maxSide: 150
            ) else {
                await MainActor.run { completion(nil) }
                return
            }
            await MainActor.run { publish(source) }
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
