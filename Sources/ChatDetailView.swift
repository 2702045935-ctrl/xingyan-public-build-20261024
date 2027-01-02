import SwiftUI
import UniformTypeIdentifiers
import Combine
import UIKit
import QuickLook
import QuickLookThumbnailing
import CoreImage
import ImageIO
import LinkPresentation
import Photos
import XingyanMusicFeature

private final class RecallTransitionGate {
    var active: Set<String> = []
}

private extension View {
    @ViewBuilder
    func appleSymbolReplaceTransition() -> some View {
        if #available(iOS 17.0, *) {
            self.contentTransition(.symbolEffect(.replace))
        } else {
            self
        }
    }

    @ViewBuilder
    func appleNumericTextTransition() -> some View {
        if #available(iOS 17.0, *) {
            self.contentTransition(.numericText())
        } else {
            self
        }
    }
}

private struct ChatTypingDots: View {
    let color: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if reduceMotion {
                dots(level: 0.72)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    HStack(spacing: 2.6) {
                        ForEach(0..<3, id: \.self) { index in
                            let phase = (sin(t * 4.6 - Double(index) * 0.88) + 1) / 2
                            Circle()
                                .fill(color)
                                .frame(width: 3.0, height: 3.0)
                                .opacity(0.30 + phase * 0.66)
                                .offset(y: -phase * 0.65)
                        }
                    }
                }
            }
        }
        .frame(width: 15, height: 10)
        .accessibilityHidden(true)
    }

    private func dots(level: Double) -> some View {
        HStack(spacing: 2.6) {
            ForEach(0..<3, id: \.self) { _ in
                Circle()
                    .fill(color)
                    .frame(width: 3.0, height: 3.0)
                    .opacity(level)
            }
        }
    }
}

private struct ReEditDraftBanner: View {
    let text: String
    let onEdit: () -> Void
    let onDismiss: () -> Void

    @Environment(\.colorScheme) private var scheme

    private var preview: String {
        let clean = normalizedConversationLine(text, limit: 72)
        return clean.isEmpty ? Tr("消息") : clean
    }

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: "arrow.uturn.backward")
                .font(.system(size: 14, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color(uiColor: .systemBlue))
                .frame(width: 34, height: 34)
                .background(
                    Circle()
                        .fill(
                            Color(uiColor: .systemBlue)
                                .opacity(scheme == .dark ? 0.18 : 0.10)
                        )
                )
                .overlay {
                    Circle()
                        .stroke(
                            Color(uiColor: .systemBlue)
                                .opacity(scheme == .dark ? 0.24 : 0.16),
                            lineWidth: 0.55
                        )
                }

            VStack(alignment: .leading, spacing: 1.5) {
                Text(Tr("撤回"))
                    .font(systemTextFont(
                        10.5,
                        .semibold,
                        relativeTo: .caption2
                    ))
                    .foregroundStyle(C.subLabel)
                    .tracking(0.2)
                Text(preview)
                    .font(systemTextFont(
                        13.5,
                        .medium,
                        relativeTo: .subheadline
                    ))
                    .foregroundStyle(C.label)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onEdit) {
                Text(Tr("重新编辑"))
                    .font(systemTextFont(
                        12.5,
                        .semibold,
                        relativeTo: .footnote
                    ))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .padding(.horizontal, 11)
                    .frame(height: 32)
                    .background {
                        Capsule(style: .continuous)
                            .fill(Color(uiColor: .systemBlue))
                            .overlay {
                                Capsule(style: .continuous)
                                    .stroke(
                                        Color.white.opacity(0.22),
                                        lineWidth: 0.55
                                    )
                            }
                    }
            }
            .buttonStyle(XDesignPressStyle())
            .accessibilityLabel(Tr("重新编辑"))

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(C.subLabel)
                    .frame(width: 30, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(XDesignPressStyle())
            .accessibilityLabel(Tr("关闭"))
        }
        .padding(.leading, 9)
        .padding(.trailing, 5)
        .padding(.vertical, 7)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(
                        cornerRadius: 21,
                        style: .continuous
                    )
                ),
                interactive: true,
                showsEdge: true,
                clear: false,
                tint: scheme == .dark
                    ? Color(hex: 0x2C2C2E).opacity(0.82)
                    : Color(hex: 0xFAFAFC).opacity(0.92),
                veilStrength: scheme == .dark ? 0.24 : 0.16
            )
        }
        .clipShape(
            RoundedRectangle(
                cornerRadius: 21,
                style: .continuous
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: 21,
                style: .continuous
            )
            .stroke(
                Color.white.opacity(scheme == .dark ? 0.14 : 0.66),
                lineWidth: 0.6
            )
        }
        .shadow(
            color: .black.opacity(scheme == .dark ? 0.28 : 0.12),
            radius: 16,
            y: 7
        )
        .accessibilityElement(children: .contain)
    }
}

private struct IMessageThinkingBubble: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var bubbleShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: 19,
            bottomLeadingRadius: 8,
            bottomTrailingRadius: 19,
            topTrailingRadius: 19,
            style: .continuous
        )
    }

    var body: some View {
        bubbleShape
            .fill(ChatTheme.bubbleOther)
            .frame(width: 62, height: 38)
            .overlay {
                TimelineView(
                    .animation(
                        minimumInterval: 1.0 / 30.0,
                        paused: reduceMotion
                    )
                ) { timeline in
                    let t = timeline.date
                        .timeIntervalSinceReferenceDate
                    HStack(spacing: 5) {
                        ForEach(0..<3, id: \.self) { index in
                            let wave = reduceMotion
                                ? 0.56
                                : (sin(
                                    t * 5.1 - Double(index) * 0.92
                                ) + 1) / 2
                            Circle()
                                .fill(ChatTheme.secondary)
                                .frame(width: 7, height: 7)
                                .scaleEffect(0.88 + wave * 0.14)
                                .opacity(0.38 + wave * 0.62)
                                .offset(y: -wave * 3.2)
                        }
                    }
                }
                .accessibilityHidden(true)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Tr("对方正在输入"))
    }
}

private struct VoiceRecorderMeterView: View {
    @ObservedObject var meter: VoiceRecorderMeter
    let active: Bool
    let tint: Color
    let waveWidth: CGFloat
    let waveHeight: CGFloat

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(tint)
                .frame(width: 8, height: 8)
                .scaleEffect(1 + min(0.22, meter.level * 0.22))
                .animation(
                    .easeOut(duration: 0.10),
                    value: meter.level
                )
            InlineVoiceWave(level: meter.level, active: active)
                .frame(width: waveWidth, height: waveHeight)
        }
    }
}

private final class ImageUploadProgress: @unchecked Sendable {
    private let lock = NSLock()
    private var values: [Double]
    private var completed = 0

    init(count: Int) {
        values = Array(repeating: 0, count: max(1, count))
    }

    func update(index: Int, value: Double) -> (progress: Double, completed: Int) {
        lock.lock()
        defer { lock.unlock() }
        if values.indices.contains(index) {
            if values[index] < 0.999, value >= 0.999 {
                completed += 1
            }
            values[index] = min(1, max(0, value))
        }
        return (values.reduce(0, +) / Double(values.count), completed)
    }
}

enum ChatTheme {
    static var preset: ChatAppearancePreset { ChatThemeStore.shared.selected() }
    static var usesClearGlass: Bool { false }
    static var page: Color { preset.canvas }
    static var panel: Color { preset.panel }
    static var bubbleMine: Color {
        preset.mine
    }
    static var bubbleOther: Color { preset.other }
    static var bubbleBorder: Color { preset.bubbleBorder }
    static var bubbleSheen: Color { preset.bubbleSheen }
    static var ink: Color {
        usesClearGlass
            ? Color(hex: 0x0A0B0C)
            : Color.dyn(0x000000, 0xF5F5F7)
    }
    static var mineInk: Color { preset.mineInk }
    static var secondary: Color {
        usesClearGlass
            ? Color(hex: 0x111315).opacity(0.68)
            : Color.dyn(0x8E8E93, 0xAEAEB2)
    }
    static let groupSenderNameOnLight = Color.dyn(0x17191C, 0x171A18)
    static let groupSenderNameOnDark = Color.dyn(0xEDF1EE, 0xEDF1EE)
    static var secondaryOnMine: Color { preset.mineSecondaryInk }
    static let timeInk = Color.dyn(0x62666D, 0xAEAEB2)
    static var composerBg: Color { preset.panel }
    static let separator = Color.dyn(0xE2E2E7, 0x38383A)
    static var link: Color {
        usesClearGlass
            ? Color(hex: 0x0A0B0C)
            : Color.dyn(0x0A60BE, 0x8FD3FF)
    }
    static var linkOnMine: Color {
        usesClearGlass
            ? Color(hex: 0x0A0B0C)
            : Color.dyn(0xEFFFFC, 0xD9FFF8)
    }
    static let readReceipt = Color(hex: 0x53BDEB)
    static var mentionMe: Color {
        usesClearGlass
            ? Color(hex: 0x0A0B0C)
            : Color.dyn(0xD84747, 0xFF9E91)
    }
    static var mentionMeOnMine: Color {
        usesClearGlass
            ? Color(hex: 0x0A0B0C)
            : Color.dyn(0x7A1717, 0xFFD2CA)
    }
}

enum ChatFeedMetrics {
    private struct MetricKey: Hashable {
        let category: String
        let bold: Bool
    }

    private struct FontKey: Hashable {
        let name: String
        let metric: MetricKey
    }

    private static let metricLock = NSLock()
    private static var fontCache: [FontKey: UIFont] = [:]
    private static var typeScaleCache: [MetricKey: CGFloat] = [:]

    private static func metricKey() -> MetricKey {
        MetricKey(
            category: UITraitCollection.current
                .preferredContentSizeCategory.rawValue,
            bold: UIAccessibility.isBoldTextEnabled
        )
    }

    private static func cachedFont(_ name: String,
                                   make: () -> UIFont) -> UIFont {
        let key = FontKey(name: name, metric: metricKey())
        metricLock.lock()
        if let hit = fontCache[key] {
            metricLock.unlock()
            return hit
        }
        metricLock.unlock()
        let font = make()
        metricLock.lock()
        fontCache[key] = font
        if fontCache.count > 256 {
            fontCache.removeAll(keepingCapacity: true)
        }
        metricLock.unlock()
        return font
    }

    private static func bodyTypeScale() -> CGFloat {
        let key = metricKey()
        metricLock.lock()
        if let hit = typeScaleCache[key] {
            metricLock.unlock()
            return hit
        }
        metricLock.unlock()
        let scale = UIFontMetrics(forTextStyle: .body)
            .scaledValue(for: 17) / 17
        metricLock.lock()
        typeScaleCache[key] = scale
        if typeScaleCache.count > 64 {
            typeScaleCache.removeAll(keepingCapacity: true)
        }
        metricLock.unlock()
        return scale
    }

    static var avatarSize: CGFloat { L.chatAvatar }
    static let avatarGap: CGFloat = 9
    static let outerInset: CGFloat = 16
    static var maxBubbleWidth: CGFloat {
        let typeScale = bodyTypeScale()
        let requestedScale = min(
            1.18,
            max(1, max(typeScale, max(AppFontPrefs.scale, CareMode.scale)))
        )
        let available = max(
            220,
            L.width - L.msgPad * 2 - avatarSize - avatarGap - 8
        )
        let wechatBaseline = min(292, max(220, L.width * 0.68))
        return min(available, max(220, wechatBaseline * requestedScale))
    }
    static let runGap: CGFloat = 17
    static let senderChangeGap: CGFloat = 18
    static let systemGap: CGFloat = 20
    static let terminalGap: CGFloat = 4
    static let metadataGap: CGFloat = 4
    static let statusGap: CGFloat = 3
    static let statusHeight: CGFloat = 14
    static let failedStatusHeight: CGFloat = 27
    static let asrGap: CGFloat = 6
    static let asrHeight: CGFloat = 48
    static let selectionSide: CGFloat = 24
    static let selectionInsetX: CGFloat = 5
    static let selectionInsetY: CGFloat = 8
    static let senderNameInset: CGFloat = 2
    static let senderHeight: CGFloat = 18
    static let timeGapTop: CGFloat = 26
    static let timeGapBottom: CGFloat = 20
    static let timeHorizontalPadding: CGFloat = 10
    static let timeVerticalPadding: CGFloat = 4
    static let textHorizontalPadding: CGFloat = 13
    static let textVerticalPadding: CGFloat = 10
    static let minimumBubbleHeight: CGFloat = 40
    static let bubbleRadius: CGFloat = 18
    static let compactBubbleRadius: CGFloat = 16
    static let bubbleContentInset: CGFloat = 13
    static let quoteHorizontalPadding: CGFloat = 12
    static let quoteTrailingPadding: CGFloat = 10
    static let quoteVerticalPadding: CGFloat = 9
    static let quoteSenderGap: CGFloat = 2
    static let quoteImageWidth: CGFloat = 44
    static let quoteImageHeight: CGFloat = 38
    static let quoteImageTrailingGap: CGFloat = 14
    static let quoteImageInset: CGFloat = 9
    static let quoteAccentWidth: CGFloat = 2.2
    static let quoteAccentInset: CGFloat = 9
    static let quoteBodyGap: CGFloat = 7
    static let quoteMinimumHeight: CGFloat = 58
    static let quoteThumbMinimumHeight: CGFloat = 62
    static let quoteImageReserve: CGFloat = 62
    /// Keep the system body face on an airy 115% leading rhythm. It lands on
    /// 22pt at the default 16pt size and scales with Dynamic Type instead of
    /// clipping taller text in accessibility sizes.
    static var paragraphLineHeight: CGFloat {
        max(22, ceil(bodyFont.lineHeight * 1.15))
    }

    /// SwiftUI Text has no min/max line-height API; feed it the exact residual
    /// leading so fallback and pending rows share the native attributed-text
    /// baseline instead of drifting by a point or two.
    static var bodyTextLineSpacing: CGFloat {
        max(0, paragraphLineHeight - bodyFont.lineHeight)
    }

    static var bodyFont: UIFont {
        cachedFont("body") {
            UIFontMetrics(forTextStyle: .body).scaledFont(
                for: .systemFont(ofSize: 16, weight: .regular)
            )
        }
    }

    static var bodyEmphasisFont: UIFont {
        cachedFont("body-emphasis") {
            UIFontMetrics(forTextStyle: .body).scaledFont(
                for: .systemFont(ofSize: 16, weight: .semibold)
            )
        }
    }

    static var monoBodyFont: UIFont {
        cachedFont("mono-body") {
            UIFontMetrics(forTextStyle: .body).scaledFont(
                for: .monospacedSystemFont(ofSize: 15, weight: .regular)
            )
        }
    }

    static var senderFont: UIFont {
        cachedFont("sender") {
            UIFontMetrics(forTextStyle: .caption1).scaledFont(
                for: .systemFont(ofSize: 12, weight: .medium)
            )
        }
    }

    static var timeFont: UIFont {
        cachedFont("time") {
            UIFontMetrics(forTextStyle: .caption1).scaledFont(
                for: .systemFont(ofSize: 12, weight: .medium)
            )
        }
    }

    static var quoteSenderFont: UIFont {
        cachedFont("quote-sender") {
            UIFontMetrics(forTextStyle: .caption1).scaledFont(
                for: .systemFont(ofSize: 12, weight: .semibold)
            )
        }
    }

    static var quoteBodyFont: UIFont {
        cachedFont("quote-body") {
            UIFontMetrics(forTextStyle: .footnote).scaledFont(
                for: .systemFont(ofSize: 12.5, weight: .regular)
            )
        }
    }

    static var detailFont: UIFont {
        cachedFont("detail") {
            UIFontMetrics(forTextStyle: .caption1).scaledFont(
                for: .systemFont(ofSize: 11.5, weight: .regular)
            )
        }
    }

    static var statusFont: UIFont {
        cachedFont("status") {
            UIFontMetrics(forTextStyle: .caption2).scaledFont(
                for: .systemFont(ofSize: 10.5, weight: .medium)
            )
        }
    }

    static var bodyParagraphStyle: NSParagraphStyle {
        let paragraph = NSMutableParagraphStyle()
        paragraph.minimumLineHeight = paragraphLineHeight
        paragraph.maximumLineHeight = paragraphLineHeight
        paragraph.lineSpacing = 0
        paragraph.paragraphSpacing = 0
        paragraph.paragraphSpacingBefore = 0
        paragraph.hyphenationFactor = 0
        paragraph.lineBreakMode = .byWordWrapping
        paragraph.lineBreakStrategy = [.pushOut]
        paragraph.alignment = .natural
        return paragraph
    }
}

/// 聊天页系统级控件尺度：4pt 微调、8pt 间距、16pt 页面边距，
/// 所有可点击控件的命中区域都不小于 44pt。
private enum ChatChromeMetrics {
    static let hitTarget: CGFloat = 44
    static let headerControl: CGFloat = 44
    static let headerHorizontalInset: CGFloat = 8
    static let headerCenterMaxWidth: CGFloat = 220
    static let headerAvatar: CGFloat = 58
    static let messagesHeaderMinHeight: CGFloat = 44
    static let floatingControl: CGFloat = 44
    static let floatingSegmentHeight: CGFloat = 44
    static let composerVisual: CGFloat = 42
    static let composerHitExpansion: CGFloat = 4
}

private enum ChatComposerMetrics {
    static let textFieldMinHeight: CGFloat = ChatChromeMetrics.composerVisual
    static let controlSide: CGFloat = 34
    static let plusControlSide: CGFloat = 34
    static let rowSpacing: CGFloat = 8
    static let controlSpacing: CGFloat = 6
    static let innerHorizontalPadding: CGFloat = 4
    static let innerVerticalPadding: CGFloat = 0
    static let outerHorizontalPadding: CGFloat = 16
    static let outerVerticalPadding: CGFloat = 8
}

private func normalizedChatParagraphs(_ raw: String) -> String {
    let normalized = raw
        .replacingOccurrences(of: "\r\n", with: "\n")
        .replacingOccurrences(of: "\r", with: "\n")
    let lines = normalized.split(
        separator: "\n",
        omittingEmptySubsequences: false
    )
    var output: [String] = []
    var previousBlank = false
    for line in lines {
        var value = String(line)
        while let last = value.last, last == " " || last == "\t" {
            value.removeLast()
        }
        let blank = value.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty
        if blank && previousBlank { continue }
        output.append(blank ? "" : value)
        previousBlank = blank
    }
    while output.last == "" { output.removeLast() }
    return output.joined(separator: "\n")
}

private struct NativeChatTextPresentation {
    let messageId: String
    let senderId: String
    let text: String
    let mine: Bool
    let senderName: String
    let senderNameUsesLightInk: Bool
    let avatarPath: String
    let online: Bool
    let maxBubbleWidth: CGFloat
    let bottomGap: CGFloat
}

private final class NativeChatTextCell: UICollectionViewCell {
    static let reuseIdentifier = "NativeChatTextCell"

    private let avatarView = NativeChatAvatarView()
    private let nameLabel = UILabel()
    private let bubbleView = UIView()
    private let bubbleLayer = CAShapeLayer()
    private let textLabel = UILabel()
    private var presentation: NativeChatTextPresentation?
    private var onLongPress: ((String) -> Void)?
    private var onAvatarTap: ((String) -> Void)?
    private var onAvatarDoubleTap: ((String) -> Void)?
    private var onCareSpeak: ((String) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        clipsToBounds = false
        contentView.clipsToBounds = false

        bubbleView.backgroundColor = .clear
        bubbleView.layer.addSublayer(bubbleLayer)
        contentView.addSubview(bubbleView)

        textLabel.numberOfLines = 0
        textLabel.lineBreakMode = .byWordWrapping
        bubbleView.addSubview(textLabel)

        nameLabel.font = pfUIFont(12, .medium)
        nameLabel.numberOfLines = 1
        nameLabel.lineBreakMode = .byTruncatingTail
        contentView.addSubview(nameLabel)
        contentView.addSubview(avatarView)

        let longPress = UILongPressGestureRecognizer(
            target: self,
            action: #selector(handleLongPress(_:))
        )
        longPress.minimumPressDuration = 0.42
        bubbleView.addGestureRecognizer(longPress)

        let avatarTap = UITapGestureRecognizer(
            target: self,
            action: #selector(handleAvatarTap(_:))
        )
        avatarView.addGestureRecognizer(avatarTap)

        let avatarDoubleTap = UITapGestureRecognizer(
            target: self,
            action: #selector(handleAvatarDoubleTap(_:))
        )
        avatarDoubleTap.numberOfTapsRequired = 2
        avatarView.addGestureRecognizer(avatarDoubleTap)
        avatarTap.require(toFail: avatarDoubleTap)

        let bubbleTap = UITapGestureRecognizer(
            target: self,
            action: #selector(handleBubbleTap(_:))
        )
        bubbleView.addGestureRecognizer(bubbleTap)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        presentation = nil
        onLongPress = nil
        onAvatarTap = nil
        onAvatarDoubleTap = nil
        onCareSpeak = nil
        avatarView.invalidate()
        textLabel.attributedText = nil
        nameLabel.text = nil
    }

    func configure(
        _ presentation: NativeChatTextPresentation,
        dark: Bool,
        onLongPress: @escaping (String) -> Void,
        onAvatarTap: @escaping (String) -> Void,
        onAvatarDoubleTap: @escaping (String) -> Void,
        onCareSpeak: @escaping (String) -> Void
    ) {
        self.presentation = presentation
        self.onLongPress = onLongPress
        self.onAvatarTap = onAvatarTap
        self.onAvatarDoubleTap = onAvatarDoubleTap
        self.onCareSpeak = onCareSpeak
        overrideUserInterfaceStyle = dark ? .dark : .light
        contentView.overrideUserInterfaceStyle = dark ? .dark : .light
        bubbleView.overrideUserInterfaceStyle = dark ? .dark : .light

        nameLabel.text = presentation.senderName
        nameLabel.isHidden = presentation.senderName.isEmpty
        nameLabel.textColor = UIColor(
            presentation.senderNameUsesLightInk
                ? ChatTheme.groupSenderNameOnDark
                : ChatTheme.groupSenderNameOnLight
        )

        let paragraph = ChatFeedMetrics.bodyParagraphStyle
        textLabel.attributedText = NSAttributedString(
            string: presentation.text,
            attributes: [
                .font: pfUIFont(L.chatFontSize),
                .foregroundColor: UIColor(
                    presentation.mine
                        ? ChatTheme.mineInk
                        : ChatTheme.ink
                ),
                .paragraphStyle: paragraph
            ]
        )
        bubbleLayer.fillColor = UIColor(
            presentation.mine ? ChatTheme.bubbleMine : ChatTheme.bubbleOther
        ).cgColor
        bubbleLayer.strokeColor = UIColor(
            presentation.mine
                ? ChatTheme.bubbleSheen.opacity(0.10)
                : .clear
        ).cgColor
        bubbleLayer.lineWidth = 0.5
        avatarView.configure(
            paths: [presentation.avatarPath],
            chatId: "",
            memberIds: [],
            group: false,
            online: presentation.online,
            listening: false,
            mood: ""
        )
        accessibilityLabel = presentation.text
        setNeedsLayout()
    }

    static func size(for presentation: NativeChatTextPresentation,
                     width: CGFloat) -> CGSize {
        let layout = layout(presentation, width: width)
        return CGSize(width: width, height: layout.totalHeight)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let presentation else { return }
        let layout = Self.layout(presentation, width: bounds.width)
        avatarView.frame = layout.avatarFrame
        nameLabel.frame = layout.nameFrame
        bubbleView.frame = layout.bubbleFrame
        textLabel.frame = CGRect(
            x: ChatFeedMetrics.textHorizontalPadding,
            y: ChatFeedMetrics.textVerticalPadding,
            width: max(1, layout.bubbleFrame.width
                - ChatFeedMetrics.textHorizontalPadding * 2),
            height: max(1, layout.bubbleFrame.height
                - ChatFeedMetrics.textVerticalPadding * 2)
        )
        bubbleLayer.frame = bubbleView.bounds
        bubbleLayer.path = BubbleShape(mine: presentation.mine, radius: 8,
                                       tail: true)
            .path(in: bubbleView.bounds)
            .cgPath
    }

    private struct Layout {
        let totalHeight: CGFloat
        let avatarFrame: CGRect
        let nameFrame: CGRect
        let bubbleFrame: CGRect
    }

    private static func layout(_ presentation: NativeChatTextPresentation,
                               width: CGFloat) -> Layout {
        let outer = ChatFeedMetrics.outerInset
        let avatarSize = ChatFeedMetrics.avatarSize
        let gap = ChatFeedMetrics.avatarGap
        let maxBubble = min(
            presentation.maxBubbleWidth,
            max(1, width - outer * 2 - avatarSize - gap)
        )
        let textWidth = max(1, maxBubble
            - ChatFeedMetrics.textHorizontalPadding * 2)
        let paragraph = ChatFeedMetrics.bodyParagraphStyle
        let textRect = (presentation.text as NSString).boundingRect(
            with: CGSize(width: textWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [
                .font: ChatFeedMetrics.bodyFont,
                .paragraphStyle: paragraph
            ],
            context: nil
        )
        let bubbleWidth = min(
            maxBubble,
            max(44, ceil(textRect.width)
                + ChatFeedMetrics.textHorizontalPadding * 2)
        )
        let bubbleHeight = max(
            ChatFeedMetrics.minimumBubbleHeight,
            ceil(textRect.height) + ChatFeedMetrics.textVerticalPadding * 2
        )
        let nameHeight: CGFloat = presentation.senderName.isEmpty
            ? 0
            : max(
                ChatFeedMetrics.senderHeight,
                ceil(ChatFeedMetrics.senderFont.lineHeight)
                    + ChatFeedMetrics.metadataGap
            )
        let contentHeight = nameHeight + bubbleHeight
        let totalHeight = max(avatarSize, contentHeight) + presentation.bottomGap
        let avatarX = presentation.mine
            ? width - outer - avatarSize
            : outer
        let bubbleX = presentation.mine
            ? avatarX - gap - bubbleWidth
            : avatarX + avatarSize + gap
        let bubbleY = nameHeight
        return Layout(
            totalHeight: ceil(totalHeight),
            avatarFrame: CGRect(
                x: avatarX,
                y: 0,
                width: avatarSize,
                height: avatarSize
            ),
            nameFrame: CGRect(
                x: bubbleX + ChatFeedMetrics.senderNameInset,
                y: 0,
                width: max(1, min(maxBubble, bubbleWidth + 90)),
                height: max(0, nameHeight - ChatFeedMetrics.metadataGap)
            ),
            bubbleFrame: CGRect(
                x: bubbleX,
                y: bubbleY,
                width: bubbleWidth,
                height: bubbleHeight
            )
        )
    }

    @objc private func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began, let id = presentation?.messageId else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        onLongPress?(id)
    }

    @objc private func handleAvatarTap(_ gesture: UITapGestureRecognizer) {
        guard let id = presentation?.senderId else { return }
        onAvatarTap?(id)
    }

    @objc private func handleAvatarDoubleTap(_ gesture: UITapGestureRecognizer) {
        guard let id = presentation?.senderId else { return }
        onAvatarDoubleTap?(id)
    }

    @objc private func handleBubbleTap(_ gesture: UITapGestureRecognizer) {
        guard CareMode.on, CareMode.speakText,
              let text = presentation?.text, !text.isEmpty else { return }
        onCareSpeak?(text)
    }
}

enum AlbumFold {
    private static let key = "chris.albumOpen"

    static func isOpen(_ id: String) -> Bool {
        guard !id.isEmpty else { return false }
        return Set(UserDefaults.standard.stringArray(forKey: key) ?? []).contains(id)
    }

    static func setOpen(_ id: String, _ open: Bool) {
        guard !id.isEmpty else { return }
        var list = Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
        if open { list.insert(id) } else { list.remove(id) }

        var arr = Array(list)
        if arr.count > 200 { arr = Array(arr.suffix(200)) }
        UserDefaults.standard.set(arr, forKey: key)
    }
}

struct PendingMsg: Identifiable, Hashable {
    var id: String
    var kind: String
    var content: String
    var mentions: [String] = []

    var quoteJSON: String?
    var sending = false
    var failed = false
    var failureReason: String? = nil
    var at = Date()

    var preview: String {
        MessagePreviewCatalog.preview(
            kind: kind,
            content: content,
            hasQuote: quoteJSON != nil
        )
    }
}

struct PendingMediaPayload: Hashable {
    let kind: String
    var paths: [String]
    var widths: [Int]
    var heights: [Int]
    var seconds: Int
    var coverPath: String?
    var original: Bool
    var fileName: String
    var mime: String
    var byteCount: Int
    var remotePath: String?
    var remoteCoverPath: String?

    static func placeholder(kind: String, original: Bool) -> PendingMediaPayload {
        PendingMediaPayload(kind: kind, paths: [], widths: [], heights: [],
                            seconds: 0, coverPath: nil, original: original,
                            fileName: "", mime: "", byteCount: 0)
    }

    init(kind: String, paths: [String], widths: [Int], heights: [Int],
         seconds: Int, coverPath: String?, original: Bool,
         fileName: String = "", mime: String = "", byteCount: Int = 0,
         remotePath: String? = nil, remoteCoverPath: String? = nil) {
        self.kind = kind
        self.paths = paths
        self.widths = widths
        self.heights = heights
        self.seconds = seconds
        self.coverPath = coverPath
        self.original = original
        self.fileName = fileName
        self.mime = mime
        self.byteCount = max(0, byteCount)
        self.remotePath = remotePath
        self.remoteCoverPath = remoteCoverPath
    }

    init?(json: String) {
        guard let data = json.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              object["xingyanOutboxMedia"] as? Bool == true,
              let kind = object["kind"] as? String else { return nil }
        func integers(_ key: String) -> [Int] {
            (object[key] as? [Any])?.compactMap {
                ($0 as? NSNumber)?.intValue
            } ?? []
        }
        self.kind = kind
        paths = object["paths"] as? [String] ?? []
        widths = integers("widths")
        heights = integers("heights")
        seconds = (object["seconds"] as? NSNumber)?.intValue ?? 0
        coverPath = object["coverPath"] as? String
        original = object["original"] as? Bool ?? false
        fileName = object["fileName"] as? String ?? ""
        mime = object["mime"] as? String ?? ""
        byteCount = (object["byteCount"] as? NSNumber)?.intValue ?? 0
        remotePath = (object["remotePath"] as? String).flatMap {
            $0.isEmpty ? nil : $0
        }
        remoteCoverPath = (object["remoteCoverPath"] as? String).flatMap {
            $0.isEmpty ? nil : $0
        }
    }

    var json: String {
        let object: [String: Any] = [
            "xingyanOutboxMedia": true,
            "kind": kind,
            "paths": paths,
            "widths": widths,
            "heights": heights,
            "seconds": seconds,
            "coverPath": coverPath ?? "",
            "original": original,
            "fileName": fileName,
            "mime": mime,
            "byteCount": byteCount,
            "remotePath": remotePath ?? "",
            "remoteCoverPath": remoteCoverPath ?? ""
        ]
        return (try? JSONSerialization.data(withJSONObject: object))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
    }

    func rebasedToCurrentOutbox() -> PendingMediaPayload? {
        guard !paths.isEmpty else { return nil }
        let primaryKind: String
        switch kind {
        case "image", "images": primaryKind = "image"
        case "video", "livephoto": primaryKind = "video"
        case "file": primaryKind = "file"
        default: return self
        }

        let primaryDirectory = LocalStore.outboxDirectory(primaryKind)
        let imageDirectory = LocalStore.outboxDirectory("image")
        func resolved(_ path: String, in directory: URL) -> String? {
            guard !path.isEmpty else { return nil }
            if FileManager.default.fileExists(atPath: path) { return path }
            let candidate = directory.appendingPathComponent(
                URL(fileURLWithPath: path).lastPathComponent
            )
            return FileManager.default.fileExists(atPath: candidate.path)
                ? candidate.path
                : nil
        }

        let resolvedPaths = paths.compactMap {
            resolved($0, in: primaryDirectory)
        }
        guard !(remotePath?.isEmpty ?? true)
                || resolvedPaths.count == paths.count else {
            return nil
        }
        let resolvedCover = coverPath.flatMap {
            resolved($0, in: primaryKind == "video" ? imageDirectory : primaryDirectory)
        }
        return PendingMediaPayload(
            kind: kind,
            paths: resolvedPaths.isEmpty ? paths : resolvedPaths,
            widths: widths,
            heights: heights,
            seconds: seconds,
            coverPath: resolvedCover,
            original: original,
            fileName: fileName,
            mime: mime,
            byteCount: byteCount,
            remotePath: remotePath,
            remoteCoverPath: remoteCoverPath
        )
    }
}

private enum DeliveryFailureAction {
    case retry
    case details
    case addFriend
}

private struct DeliveryFailureCopy {
    var title: String
    var detail: String
    var symbol: String
    var tint: Color
    var action: DeliveryFailureAction?
    var actionTitle: String = ""

    static func make(reason: String) -> DeliveryFailureCopy {
        func copy(_ zh: String, _ en: String, _ ru: String) -> String {
            if Lang.isRussian { return ru }
            if Lang.isEnglish { return en }
            if Lang.isJapanese { return Tr(zh) }
            return zh
        }

        if reason.contains("拒收") {
            return DeliveryFailureCopy(
                title: copy("消息已发出，但被对方拒收了",
                            "Message sent, but rejected by the recipient",
                            "Сообщение отправлено, но получатель его отклонил"),
                detail: copy(
                    "对方已将你加入黑名单。",
                    "They added you to their blocklist.",
                    "Контакт добавил вас в черный список."
                ),
                symbol: "hand.raised.fill",
                tint: .red,
                action: .details,
                actionTitle: copy("查看朋友资料", "View profile", "Профиль")
            )
        }
        if reason.contains("已将对方加入黑名单")
            || reason.contains("你已经把对方拉黑")
            || reason.contains("将对方拉黑")
            || reason.contains("屏蔽此联系人") {
            return DeliveryFailureCopy(
                title: copy("无法发送消息", "Can't send messages", "Не удалось отправить сообщение"),
                detail: copy(
                    "你已将对方加入黑名单。移出黑名单后可继续聊天。",
                    "You added them to your blocklist. Remove them to continue chatting.",
                    "Вы добавили контакт в черный список. Удалите его, чтобы продолжить."
                ),
                symbol: "hand.raised.slash.fill",
                tint: .red,
                action: .details,
                actionTitle: copy("移出黑名单", "Unblock", "Разблокировать")
            )
        }
        if reason.contains("禁言") {
            return DeliveryFailureCopy(
                title: copy("群聊已禁言", "Chat muted", "Чат ограничен"),
                detail: reason,
                symbol: "speaker.slash.fill",
                tint: C.green,
                action: nil
            )
        }
        if reason.contains("陌生人消息最多发送")
            || reason.contains("还不是朋友")
            || reason.contains("还不是他（她）朋友") {
            return DeliveryFailureCopy(
                title: copy("你们还不是朋友", "You're not friends yet", "Вы пока не друзья"),
                detail: copy(
                    "发送朋友验证申请，对方通过后可以继续聊天。",
                    "Send a friend request. You can continue chatting after it is accepted.",
                    "Отправьте заявку. После подтверждения вы сможете продолжить общение."
                ),
                symbol: "person.badge.plus",
                tint: Color(hex: 0x2C73C9),
                action: .addFriend,
                actionTitle: copy("发送朋友验证申请", "Send friend request", "Отправить заявку")
            )
        }
        if reason.contains("已解除好友关系")
            || reason.contains("你们已经不是好友")
            || reason.contains("重新添加好友") {
            return DeliveryFailureCopy(
                title: copy("你们已解除朋友关系", "You're no longer friends", "Вы больше не друзья"),
                detail: copy(
                    "添加对方为朋友并等待验证通过后，可继续聊天。",
                    "Add this person as a friend and wait for approval to continue chatting.",
                    "Добавьте этого человека в друзья и дождитесь подтверждения."
                ),
                symbol: "person.crop.circle.badge.plus",
                tint: Color(hex: 0x2C73C9),
                action: .addFriend,
                actionTitle: copy("发送朋友验证申请", "Send friend request", "Отправить заявку")
            )
        }
        if reason.contains("管理员禁用") || reason.contains("账号") {
            return DeliveryFailureCopy(
                title: copy("账号暂受限", "Account restricted", "Аккаунт ограничен"),
                detail: reason,
                symbol: "lock.shield.fill",
                tint: C.green,
                action: nil
            )
        }
        return DeliveryFailureCopy(
            title: copy("发送失败", "Failed to send", "Не удалось отправить"),
            detail: reason,
            symbol: "exclamationmark.circle.fill",
            tint: .red,
            action: .retry,
            actionTitle: copy("重试", "Retry", "Повторить")
        )
    }
}

private enum NativeGroupItemKind: Equatable {
    case message(Message)
    case outbox(PendingMsg)
    case sendingVideo
    case sendingFile
    case bottom
    case spacer
}

private struct NativeGroupItem: Identifiable, Equatable {
    let id: String
    let kind: NativeGroupItemKind
    let layoutRevision: String

    init(id: String,
         kind: NativeGroupItemKind,
         layoutRevision: String = "") {
        self.id = id
        self.kind = kind
        self.layoutRevision = layoutRevision
    }
}

private struct ChatContentHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct ChatHeaderOverlayHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct ChatComposerOverlayHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct ChatComposerOverlayFrameKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(
        value: inout CGRect,
        nextValue: () -> CGRect
    ) {
        let next = nextValue()
        if next.width > 1, next.height > 1 {
            value = next
        }
    }
}

private enum ChatPanePresentationStyle {
    case fullScreen
    case sheet
}

private struct ChatLandscapeGiftPane: View {
    let gifts: [Gift]
    let onPick: (Gift) -> Void

    var body: some View {
        ZStack {
            C.tabBg.ignoresSafeArea()
            GiftPanel(
                gifts: gifts,
                onTap: onPick
            )
            .frame(maxWidth: .infinity)
            .clipShape(
                RoundedRectangle(
                    cornerRadius: 22,
                    style: .continuous
                )
            )
            .padding(.horizontal, 12)
        }
    }
}

private struct ChatLandscapeEmojiPane: View {
    @Binding var draft: String
    let mine: StickerMine?
    let onSend: () -> Void
    let onDelete: () -> Void
    let onInsert: (String) -> Void
    let onSendSticker: (String) -> Void
    let onOpenStore: () -> Void
    let onCaptureSticker: () -> Void
    let onClose: () -> Void

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Text(Tr("表情"))
                        .font(systemTextFont(
                            15.5,
                            .semibold,
                            relativeTo: .headline
                        ))
                        .foregroundStyle(C.label)

                    Spacer(minLength: 0)

                    Button {
                        UISelectionFeedbackGenerator()
                            .selectionChanged()
                        onClose()
                    } label: {
                        Image(systemName: "keyboard")
                            .font(.system(
                                size: 15.5,
                                weight: .semibold
                            ))
                            .foregroundStyle(C.label)
                            .frame(width: 36, height: 36)
                            .background(
                                Color.primary.opacity(0.055),
                                in: Circle()
                            )
                            .contentShape(Circle())
                    }
                    .buttonStyle(XDesignPressStyle(scale: 0.92))
                    .accessibilityLabel(Tr("收起表情"))
                }
                .padding(.horizontal, 14)
                .frame(height: 44)

                EmojiPanel(
                    draft: $draft,
                    onSend: onSend,
                    onDelete: onDelete,
                    onInsert: onInsert,
                    onSendSticker: onSendSticker,
                    onOpenStore: onOpenStore,
                    onCaptureSticker: onCaptureSticker,
                    mine: mine,
                    availableHeight: max(1, proxy.size.height - 44)
                )
            }
            .frame(
                width: proxy.size.width,
                height: proxy.size.height
            )
            .background {
                ChatEmojiPanelMaterial(
                    shape: AnyShape(Rectangle())
                )
                .ignoresSafeArea()
            }
        }
    }
}

private struct ChatPanePresentationModifier<Presented: View>:
    ViewModifier {
    let contained: Bool
    @Binding var isPresented: Bool
    let style: ChatPanePresentationStyle
    let showsBackButton: Bool
    let router: ChatLandscapePresentationRouter?
    let onDismiss: (() -> Void)?
    let presented: () -> Presented
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var presentationID = UUID()

    @ViewBuilder
    func body(content: Content) -> some View {
        if contained {
            content
                .onAppear {
                    if isPresented { presentInLandscapePane() }
                }
                .onChange(of: isPresented) { visible in
                    if visible {
                        presentInLandscapePane()
                    } else {
                        router?.dismiss(id: presentationID)
                    }
                }
        } else {
            switch style {
            case .fullScreen:
                content.fullScreenCover(
                    isPresented: $isPresented,
                    onDismiss: onDismiss,
                    content: presented
                )
            case .sheet:
                content.sheet(
                    isPresented: $isPresented,
                    onDismiss: onDismiss,
                    content: presented
                )
            }
        }
    }

    private func presentInLandscapePane() {
        guard let router else { return }
        router.present(
            id: presentationID,
            content: AnyView(presented()),
            showsBackButton: showsBackButton
        ) {
            if isPresented {
                isPresented = false
            }
            onDismiss?()
        }
    }
}

private extension View {
    func chatPaneFullScreenCover<Presented: View>(
        contained: Bool,
        router: ChatLandscapePresentationRouter? = nil,
        isPresented: Binding<Bool>,
        showsBackButton: Bool = true,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Presented
    ) -> some View {
        modifier(
            ChatPanePresentationModifier(
                contained: contained,
                isPresented: isPresented,
                style: .fullScreen,
                showsBackButton: showsBackButton,
                router: router,
                onDismiss: onDismiss,
                presented: content
            )
        )
    }

    func chatPaneSheet<Presented: View>(
        contained: Bool,
        router: ChatLandscapePresentationRouter? = nil,
        isPresented: Binding<Bool>,
        showsBackButton: Bool = true,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Presented
    ) -> some View {
        modifier(
            ChatPanePresentationModifier(
                contained: contained,
                isPresented: isPresented,
                style: .sheet,
                showsBackButton: showsBackButton,
                router: router,
                onDismiss: onDismiss,
                presented: content
            )
        )
    }
}

func bubbleSeed(_ id: String) -> Double {
    var h = 5381
    for u in id.unicodeScalars { h = (h &* 33) &+ Int(u.value) }
    return Double(abs(h % 997)) / 997.0
}

struct BubbleShape: Shape {
    let mine: Bool
    var radius: CGFloat = 8
    var tail: Bool = true

    var pill: Bool = false

    func path(in rect: CGRect) -> Path {
        let r = min(pill ? min(rect.height / 2, 18) : radius, rect.height / 2, rect.width / 2)
        return RoundedRectangle(
            cornerRadius: r,
            style: .continuous
        ).path(in: rect)
    }
}

private struct BubbleUsesLightInkKey: EnvironmentKey {
    static let defaultValue: Bool? = nil
}

private struct BubbleWallpaperTintKey: EnvironmentKey {
    static let defaultValue: Color? = nil
}

extension EnvironmentValues {
    fileprivate var bubbleUsesLightInk: Bool? {
        get { self[BubbleUsesLightInkKey.self] }
        set { self[BubbleUsesLightInkKey.self] = newValue }
    }

    fileprivate var bubbleWallpaperTint: Color? {
        get { self[BubbleWallpaperTintKey.self] }
        set { self[BubbleWallpaperTintKey.self] = newValue }
    }
}

struct BubbleFill: View {
    var mine: Bool
    var tail: Bool = true

    var pill: Bool = false

    var seed: Double = 0

    var glass: Bool = true
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Group {
            if ChatTheme.usesClearGlass {
                NativeMediaGlassSurface(
                    shape: AnyShape(
                        BubbleShape(mine: mine, tail: tail, pill: pill)
                    ),
                    interactive: false,
                    showsEdge: true,
                    clear: true,
                    tint: nil,
                    veilStrength: 0,
                    liquid: true
                )
                .environment(\.colorScheme, .light)
            } else {
                let shape = BubbleShape(
                    mine: mine,
                    tail: false,
                    pill: pill
                )
                let dark = scheme == .dark
                if mine {
                    ZStack {
                        shape.fill(ChatTheme.bubbleMine)
                        shape.fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(dark ? 0.12 : 0.10),
                                    Color.white.opacity(0.018),
                                    Color.clear
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .blendMode(.softLight)
                        shape.stroke(
                            Color.white.opacity(dark ? 0.14 : 0.12),
                            lineWidth: 0.5
                        )
                    }
                    .compositingGroup()
                    .shadow(
                        color: Color(uiColor: .systemBlue)
                            .opacity(dark ? 0.22 : 0.14),
                        radius: 2.2,
                        y: 1
                    )
                } else {
                    shape.fill(ChatTheme.bubbleOther)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

enum PanelKind { case none, emoji, gift }

private enum PendingPlusDrawerAction {
    case item(PlusItem)
    case longPress(PlusItem)
    case pickPhoto(UIImage)
    case openLibrary
}

private struct FullScreenTextDocument: Identifiable {
    let id = UUID()
    let text: String
    let forceLight: Bool
}

private struct FullScreenTextReader: View {
    let document: FullScreenTextDocument

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var copied = false
    @State private var copyResetTask: Task<Void, Never>?

    private var canvas: Color {
        document.forceLight
            ? Color.white
            : Color.dyn(0xFFFFFF, 0x0A0A0C)
    }

    private var ink: Color {
        document.forceLight
            ? Color(hex: 0x111214)
            : Color.dyn(0x111214, 0xF7F7F5)
    }

    var body: some View {
        ZStack {
            canvas.ignoresSafeArea()

            GeometryReader { geo in
                ScrollView(.vertical, showsIndicators: false) {
                    Text(document.text)
                        .font(pfStyled(size: 21, weight: .regular))
                        .foregroundStyle(ink)
                        .multilineTextAlignment(.center)
                        .lineSpacing(9)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: min(680, max(1, geo.size.width - 56)))
                        .frame(
                            maxWidth: .infinity,
                            minHeight: max(0, geo.size.height - 134),
                            alignment: .center
                        )
                        .padding(.horizontal, 28)
                        .padding(.top, 76)
                        .padding(.bottom, 58)
                        .textSelection(.enabled)
                }
            }

            VStack {
                HStack {
                    readerButton(
                        symbol: "chevron.left",
                        label: Tr("返回")
                    ) {
                        dismiss()
                    }
                    Spacer(minLength: 0)
                    readerButton(
                        symbol: copied ? "checkmark" : "doc.on.doc",
                        label: copied ? Tr("已复制") : Tr("复制")
                    ) {
                        copyText()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, max(8, L.safeTop + 4))
                Spacer(minLength: 0)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .preferredColorScheme(document.forceLight ? .light : nil)
        .onDisappear {
            copyResetTask?.cancel()
            copyResetTask = nil
        }
    }

    private func readerButton(
        symbol: String,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(ink)
                .frame(
                    width: ChatChromeMetrics.headerControl,
                    height: ChatChromeMetrics.headerControl
                )
                .background {
                    NativeMediaGlassSurface(
                        shape: AnyShape(Circle()),
                        interactive: true,
                        showsEdge: true,
                        clear: true,
                        tint: nil,
                        liquid: true
                    )
                    .environment(
                        \.colorScheme,
                        document.forceLight ? .light : scheme
                    )
                }
                .contentShape(Circle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.94))
        .accessibilityLabel(label)
    }

    private func copyText() {
        UIPasteboard.general.string = document.text
        UISelectionFeedbackGenerator().selectionChanged()
        copied = true
        copyResetTask?.cancel()
        copyResetTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            guard !Task.isCancelled else { return }
            copied = false
        }
    }
}

private struct TypingPeer {
    let userId: String
    var nickname: String
    var updatedAt: Date
}

private struct QuickIconButtonStyle: ButtonStyle {
    let ink: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(configuration.isPressed ? ink.opacity(0.10) : Color.clear)
            }
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.93,
                opacity: 0.90
            )
    }
}

private struct ComposerIconButtonStyle: ButtonStyle {
    let ink: Color
    let active: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                Circle()
                    .fill(
                        configuration.isPressed
                            ? ink.opacity(0.09)
                            : (active ? ink.opacity(0.11) : Color.clear)
                    )
            }
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.96,
                opacity: 0.76
            )
            .animation(
                .interactiveSpring(
                    response: 0.30,
                    dampingFraction: 0.78,
                    blendDuration: 0.04
                ),
                value: active
            )
    }
}

private struct ComposerStandaloneGlassButtonStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? 0.075 : 0)
            .scaleEffect(
                configuration.isPressed && !reduceMotion ? 0.94 : 1
            )
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(
                configuration.isPressed
                    ? .easeOut(duration: 0.07)
                    : .interactiveSpring(
                        response: 0.32,
                        dampingFraction: 0.58,
                        blendDuration: 0.04
                    ),
                value: configuration.isPressed
            )
    }
}

/// Keeps the floating composer attached to the native drawer's visible top
/// edge. Only this modifier observes high-frequency height changes, so the
/// conversation canvas does not rebuild while the drawer moves.
private struct ComposerPlusDrawerLiftModifier: ViewModifier {
    @ObservedObject var motion: PlusDrawerMotionModel
    let safeBottom: CGFloat
    let bottomPadding: CGFloat
    var enabled = true

    private var lift: CGFloat {
        enabled
            ? max(0, motion.height - safeBottom - bottomPadding)
            : 0
    }

    func body(content: Content) -> some View {
        content.offset(y: -lift)
    }
}

private struct ChatHeaderButtonStyle: ButtonStyle {
    let ink: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(
                        configuration.isPressed
                            ? ink.opacity(0.09)
                            : Color.clear
                    )
            }
            .scaleEffect(
                configuration.isPressed && !reduceMotion ? 0.95 : 1
            )
            .opacity(configuration.isPressed ? 0.72 : 1)
            .brightness(configuration.isPressed ? 0.16 : 0)
            .animation(
                configuration.isPressed
                    ? .easeOut(duration: 0.07)
                    : .interactiveSpring(
                        response: 0.28,
                        dampingFraction: 0.72,
                        blendDuration: 0.04
                    ),
                value: configuration.isPressed
            )
    }
}

private struct ComposerSendButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? 0.08 : 0)
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.91,
                opacity: 0.96
            )
            .animation(
                configuration.isPressed
                    ? .easeOut(duration: XDesign.Motion.press)
                    : .spring(
                        response: XDesign.Motion.release,
                        dampingFraction: 0.82
                    ),
                value: configuration.isPressed
            )
    }
}

private struct FiveBarVoiceGlyph: View {
    let ink: Color

    var body: some View {
        HStack(alignment: .center, spacing: 2) {
            ForEach(Array([8.0, 15.0, 22.0, 13.0, 7.0].enumerated()),
                    id: \.offset) { _, height in
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                ink.opacity(0.76),
                                ink
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 2.2, height: height)
            }
        }
        .frame(width: 19, height: 22)
        .compositingGroup()
        .accessibilityHidden(true)
    }
}

private struct StarWhisperLine: View {
    let text: String
    let ink: Color
    let accent: Color
    let active: Bool
    var wechatGroup: Bool = false

    @State private var arrived = false

    var body: some View {
        HStack(spacing: wechatGroup ? 0 : 5) {
            if !wechatGroup {
                Image(systemName: "sparkles")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(accent)
            }
            Text(text)
                .font(wechatGroup ? pf(12, .regular) : .footnote)
                .foregroundStyle(ink)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 2)
        .padding(.vertical, 2)
        .scaleEffect(arrived ? 1 : 0.92)
        .opacity(arrived ? 1 : 0)
        .onAppear {
            if active {
                play()
            } else {
                arrived = true
            }
        }
        .onChange(of: active) { isActive in
            if isActive { play() }
        }
    }

    private func play() {
        arrived = false
        withAnimation(.spring(response: 0.34, dampingFraction: 0.72)) {
            arrived = true
        }
    }
}

private struct MultiSelectionSummary: Equatable {
    var forwardableCount = 0
    var canSave = false
    var canReport = false
}

private struct iMessageReactionTapStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.80 : 1)
            .brightness(configuration.isPressed ? 0.12 : 0)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(
                .spring(
                    response: 0.20,
                    dampingFraction: 0.64
                ),
                value: configuration.isPressed
            )
    }
}

private enum ChatRelationshipComposerState: Equatable {
    case open
    case blocked
    case removed
    case requested
    case verification
    case banned

    var isLocked: Bool { self != .open }
}

struct ChatDetailView: View {
    @ObservedObject private var lang = LangStore.shared

    @ObservedObject private var chatBg = ChatBgStore.shared
    @ObservedObject private var chatTheme = ChatThemeStore.shared
    @ObservedObject private var drafts = ChatDraftStore.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.deviceNavigationTab) private var deviceNavigationTab
    let chat: Chat
    let containedInLandscapePane: Bool
    let landscapePresentationRouter: ChatLandscapePresentationRouter?
    let onFloatingBack: (() -> Void)?

    init(chat: Chat,
         initialMessages: [Message] = [],
         containedInLandscapePane: Bool = false,
         landscapePresentationRouter: ChatLandscapePresentationRouter? = nil,
         onFloatingBack: (() -> Void)? = nil,
         initialUnreadCount: Int? = nil) {
        self.chat = chat
        self.containedInLandscapePane = containedInLandscapePane
        self.landscapePresentationRouter = landscapePresentationRouter
        self.onFloatingBack = onFloatingBack
        let hidden = Set(
            UserDefaults.standard.stringArray(forKey: "chris.deleted." + chat.id) ?? []
        )
        let recalled = Set(
            UserDefaults.standard.stringArray(forKey: "chris.recalled." + chat.id) ?? []
        )
        func normalizedSeed(_ source: [Message]) -> [Message] {
            guard !source.isEmpty else { return [] }
            func before(_ a: Message, _ b: Message) -> Bool {
                let ca = a.createdAt ?? "", cb = b.createdAt ?? ""
                if ca != cb { return ca < cb }
                let sa = a.seq ?? 0, sb = b.seq ?? 0
                if sa != sb { return sa < sb }
                return a.id < b.id
            }
            let needsSort = source.indices.dropLast().contains { index in
                before(source[index + 1], source[index])
            }
            let ordered = needsSort ? source.sorted(by: before) : source
            let capped = ordered.count > 200
                ? Array(ordered.suffix(200))
                : ordered
            if hidden.isEmpty && recalled.isEmpty {
                return capped
            }
            return capped
                .filter { !hidden.contains($0.id) }
                .map { row in
                    guard recalled.contains(row.id) else { return row }
                    var next = row
                    next.recalled = true
                    return next
                }
        }
        let seed = normalizedSeed(initialMessages)
        let draft = ChatDraftStore.shared.text(for: chat.id)
        _messages = State(initialValue: seed)
        _loading = State(initialValue: seed.isEmpty)
        _initialCacheReady = State(initialValue: !seed.isEmpty)
        _hiddenMessageIds = State(initialValue: hidden)
        _recalledMessageIds = State(initialValue: recalled)
        if let data = UserDefaults.standard.data(
            forKey: "chris.reactions." + chat.id
        ), let decoded = try? JSONDecoder().decode(
            [String: String].self,
            from: data
        ) {
            _messageReactions = State(initialValue: decoded)
        }
        // Never touch SQLite from view initialization. The first task loads
        // the outbox off-main; view construction only consumes supplied
        // in-memory prefetch data.
        _outbox = State(initialValue: [])
        _input = State(initialValue: draft)
        _lastInputSnapshot = State(initialValue: draft)
        _plusItems = State(initialValue: Self.localPlusItems)
        let entryUnread = max(0, initialUnreadCount ?? chat.unreadCount)
        _unreadPresentation = State(
            initialValue: ChatUnreadPresentation(
                entryUnread: entryUnread
            )
        )
    }

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var systemScheme
    private var resolvedSystemScheme: ColorScheme {
        AppCanvas.isDark(appearance: app.appearance, scheme: systemScheme)
            ? .dark
            : .light
    }
    private var scheme: ColorScheme {
        wallpaperAppearanceScheme ?? resolvedSystemScheme
    }
    @State private var chatTypographyRevision = 0

    @State private var messages: [Message] = []
    @State private var chatUnavailable = false
    @State private var receiptCursors: [String: ChatReceiptCursor] = [:]
    @State private var receiptDeliveredSeq = 0
    @State private var receiptReadSeq = 0
    @State private var senderAvatarCache: [String: String] = [:]
    @State private var groupSenderProfilesLoaded = false
    @State private var backgroundLuminancePath = ""
    @State private var backgroundLuminance: Double? = nil
    @State private var backgroundTopLuminance: Double? = nil
    @State private var backgroundBottomLuminance: Double? = nil
    @State private var wallpaperTopTint: Color? = nil
    @State private var wallpaperBottomTint: Color? = nil
    @State private var historySyncTask: Task<Void, Never>?

    @State private var hiddenMessageIds: Set<String> = []
    @State private var recalledMessageIds: Set<String> = []
    @State private var recallTransitionGate = RecallTransitionGate()
    @State private var deleteTransitionGate = RecallTransitionGate()
    @State private var messageReactions: [String: String] = [:]

    @State private var persistTask: Task<Void, Never>?
    @State private var draftSaveTask: Task<Void, Never>?
    @State private var input = ""
    @State private var inputBoxHeight: CGFloat = 39
    @State private var composerTapBounce = ComposerTapBounceController()
    @State private var dismissDragActive = false
    @State private var loading = true
    @State private var initialCacheReady = false
    @State private var initialRetryTask: Task<Void, Never>?
    @State private var initialScrollReady = false
    @State private var initialOpenSettling = false
    @State private var initialOpenQuietUntil = Date.distantPast
    @State private var initialScrollTask: Task<Void, Never>?
    @State private var deferredAutomaticTailPin = false
    @State private var panel: PanelKind = .none
    @State private var emojiPanelExpanded = false
    @State private var plusItems: [PlusItem] = []
    @State private var showPlusDrawer = false
    @State private var pendingPlusDrawerAction: PendingPlusDrawerAction?
    @State private var plusDrawerMotion = PlusDrawerMotionModel()
    @State private var plusDrawerPresentationID = UUID()
    @State private var giftPresentationID = UUID()
    @State private var emojiPresentationID = UUID()
    @State private var callChoicePresentationID = UUID()
    @State private var plusButtonDragging = false
    @State private var plusControlPressed = false
    @State private var plusPullThresholdReached = false
    @State private var plusButtonDragGuardUntil = Date.distantPast

    @State private var showPickCard = false
    @State private var gifts: [Gift] = []
    @State private var showStarTargets = false

    @State private var web: WebURL?

    @State private var runningMiniApp: MiniApp?

    @State private var autoOpened: Set<String> = []

    @State private var actionMessage: Message?
    @State private var actionPreviewImage: UIImage?
    @State private var translationRequest:
        NativeMessageTranslationRequest?
    @State private var forwardItems: [ForwardItem] = []
    @State private var showForward = false
    @State private var forwardBuilding = false
    @State private var forwardPreservesDuplicates = false
    @State private var chatRecordPreview: ChatRecordSnapshot?
    @State private var groupInviteCard: GroupInviteCardInfo?
    @State private var selectMode = false
    @State private var selected: Set<String> = []
    @State private var messageDragActive = false
    @State private var messageDropTargeted = false
    @State private var photoDropTargeted = false
    @State private var multiSummary = MultiSelectionSummary()
    @State private var multiBusy = false
    @State private var showMultiForwardChoice = false
    @State private var quote: Message?
    @State private var quoteInspect: QuoteInspectItem?

    @State private var reEditDraft: String?

    @State private var lastBurnSweep = Date.distantPast
    @State private var burnedIds: Set<String> = []

    @State private var frameBox = MsgFrameBox()
    @State private var frameCaptureTick = 0

    @State private var msgIndex: [String: Int] = [:]

    @State private var showPhoto = false
    @State private var showCamera = false
    @State private var showHandwriting = false
    @State private var handwritingMode: MessageHandwritingMode = .handwriting
    @State private var handwritingReplayItem: HandwritingReplayItem?

    @State private var showCameraVideo = false
    @State private var showLocation = false

    @State private var showLocationMenu = false
    @State private var showLiveLocation = false

    @State private var showSendLocation = false
    @State private var showTransfer = false

    @State private var showSendRedPacket = false

    @State private var rainOn = false
    @State private var openRedPacket: RedPacketInfo? = nil
    @State private var redPacketDetail: String? = nil
    @State private var showGroupInfo = false
    @State private var showSearch = false
    @State private var showChatInfo = false
    @State private var sysToolsPage: SysPage?
    @State private var showFile = false

    @State private var showMyFiles = false

    @State private var showStickerStore = false

    @State private var myStickers = StickerMine()

    @State private var showCaptureSticker = false

    @State private var showPickMusic = false

    @State private var showApply = false
    @State private var applyNote = ""
    @State private var peerRelationChecked = false
    @State private var serverPeerRelation: String?
    @State private var peerBanned = false
    @State private var peerBanReason = ""
    @State private var unblockConfirmationPending = false
    @State private var unblockConfirmationArmed = false
    @State private var unblockRequestBusy = false
    @State private var unblockConfirmationToken = 0

    @State private var announcePage = ""
    @State private var showAnnouncePage = false
    @State private var announceCollapsed = false
    @State private var dismissedAnnouncementSignature = ""
    @State private var announcementArrivalPulse = false
    @State private var announcementPulseTask: Task<Void, Never>?
    @State private var lastLiveAnnouncementMessageID = ""
    @State private var showChatFavorites = false
    @State private var showCall = false

    @State private var redialAsk: Message? = nil
    @State private var patAnimatingId: String?
    @State private var patAnimationTask: Task<Void, Never>?

    @State private var showCallChoice = false
    @State private var billInfo: TransferInfo?
    @State private var uploading = false

    @State private var viewer: PhotoPager.Item?
    @State private var livePhotoViewer: LivePhotoViewerItem?
    @State private var fullTextDocument: FullScreenTextDocument?

    @State private var asrCache: [String: String] = [:]
    @State private var voiceTextMisses: Set<String> = []
    @State private var asrBusy: Set<String> = []

    @State private var outbox: [PendingMsg] = []
    @State private var flushing = false
    private static let outboxPersistenceQueue = DispatchQueue(
        label: "com.chris.outbox.persistence",
        qos: .utility
    )

    @State private var filePreview: FilePreviewData?
    @State private var remoteFilePreview: RemoteFilePreviewData?

    @State private var shareFile: FilePreviewData?

    @State private var oaArticleId = ""
    @State private var showOaArticle = false

    @State private var lastContentHeight: CGFloat = 0
    @State private var followOwnSendUntil = Date.distantPast

    @State private var cardUser: User?

    @State private var openLocation: LocationPoint?

    @State private var botCard = false

    @State private var newsMode = true

    private var isStarWorld: Bool { chat.bot == "qqnews" }

    private var redPacketDetailPresented: Binding<Bool> {
        Binding(
            get: { redPacketDetail != nil },
            set: { if !$0 { redPacketDetail = nil } }
        )
    }

    private func openActions(
        _ m: Message,
        previewImage: UIImage? = nil
    ) {
        if selectMode { toggleSelect(m); return }
        translationRequest = nil
        withAnimation(
            reduceMotion
                ? nil
                : .spring(
                    response: 0.34,
                    dampingFraction: 0.86,
                    blendDuration: 0.04
                )
        ) {
            actionPreviewImage = previewImage
            actionMessage = m
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func dismissActionMessage() {
        withAnimation(
            reduceMotion
                ? nil
                : .easeOut(duration: 0.18)
        ) {
            actionMessage = nil
            actionPreviewImage = nil
        }
    }

    @ViewBuilder
    private func messageLargePreview(_ m: Message) -> some View {
        let object: [String: Any] = {
            guard let data = m.body.data(using: .utf8),
                  let raw = try? JSONSerialization.jsonObject(with: data),
                  let value = raw as? [String: Any] else {
                return [:]
            }
            return value
        }()
        let kind = m.kindName.lowercased()
        let summary = MessagePreviewCatalog.preview(
            kind: m.kindName,
            content: m.body,
            limit: 260
        )
        let summarySize: CGFloat = kind == "text" ? 20 : 15.5
        let summaryWeight: Font.Weight = kind == "text"
            ? .regular
            : .medium
        let summaryStyle: UIFont.TextStyle = kind == "text"
            ? .title3
            : .body
        if kind == "card", let info = UserCardInfo(json: m.body) {
            XingyanIdentityCompactCard(
                name: info.name,
                username: info.username,
                avatar: info.avatar,
                footer: Tr("松开发送选项"),
                showsFooter: false
            )
            .scaleEffect(1.10)
            .padding(.vertical, 6)
        } else {
            let mediaPath = (
                (object["paths"] as? [String])?.first
                    ?? (object["cover"] as? String)
                    ?? (object["url"] as? String)
                    ?? ""
            ).trimmingCharacters(in: .whitespacesAndNewlines)
            let isMedia = ["image", "images", "video", "livephoto"]
                .contains(kind)
            let fileName = (object["name"] as? String) ?? ""
            let symbol: String = {
                if kind == "file" { return "doc.fill" }
                if kind == "video" { return "play.rectangle.fill" }
                if kind == "image" || kind == "images" {
                    return "photo.fill"
                }
                if kind == "audio" { return "waveform" }
                if kind == "location" { return "location.fill" }
                if kind == "transfer" { return "arrow.left.arrow.right" }
                return "text.quote"
            }()

            VStack(alignment: .leading, spacing: 12) {
                if isMedia, !mediaPath.isEmpty {
                    RemoteImage(
                        path: mediaPath,
                        icon: symbol,
                        mode: .fill,
                        maxSide: 1024
                    )
                    .frame(width: 282, height: 190)
                    .clipShape(RoundedRectangle(
                        cornerRadius: 19,
                        style: .continuous
                    ))
                } else {
                    HStack(spacing: 11) {
                        ZStack {
                            RoundedRectangle(
                                cornerRadius: 10,
                                style: .continuous
                            )
                            .fill(
                                Color(uiColor: .systemBlue)
                                    .opacity(0.12)
                            )
                            Image(systemName: symbol)
                                .font(.system(
                                    size: 17,
                                    weight: .semibold
                                ))
                                .foregroundStyle(
                                    Color(uiColor: .systemBlue)
                                )
                        }
                        .frame(width: 38, height: 38)

                        if !fileName.isEmpty {
                            Text(fileName)
                                .font(systemTextFont(
                                    17,
                                    .semibold,
                                    relativeTo: .headline
                                ))
                                .foregroundStyle(C.label)
                                .lineLimit(2)
                                .truncationMode(.middle)
                        }
                    }
                }

                if !summary.isEmpty {
                    Text(summary)
                        .font(systemTextFont(
                            summarySize,
                            summaryWeight,
                            relativeTo: summaryStyle
                        ))
                        .foregroundStyle(
                            kind == "text"
                                ? C.label
                                : C.subLabel
                        )
                        .lineSpacing(4)
                        .lineLimit(kind == "text" ? 12 : 5)
                        .fixedSize(
                            horizontal: false,
                            vertical: true
                        )
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                C.cardBg,
                in: RoundedRectangle(
                    cornerRadius: 24,
                    style: .continuous
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: 24,
                    style: .continuous
                )
                .stroke(
                    Color.white.opacity(scheme == .dark ? 0.12 : 0.44),
                    lineWidth: 0.7
                )
            }
            .shadow(
                color: Color.black.opacity(
                    scheme == .dark ? 0.38 : 0.16
                ),
                radius: 22,
                y: 12
            )
        }
    }

    private func iMessageReactionBar(
        _ message: Message
    ) -> some View {
        let current = messageReactions[message.id] ?? ""
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 2) {
                ForEach(Self.imessageReactionChoices, id: \.self) { emoji in
                    Button {
                        let feedback = UIImpactFeedbackGenerator(
                            style: .light
                        )
                        feedback.prepare()
                        feedback.impactOccurred(intensity: 0.82)
                        setReaction(emoji, on: message)
                        dismissActionMessage()
                    } label: {
                        Text(emoji)
                            .font(.system(size: 21.5))
                            .frame(width: 40, height: 44)
                            .background {
                                ZStack {
                                    if current == emoji {
                                        Circle()
                                            .fill(
                                                Color.primary.opacity(
                                                    scheme == .dark
                                                        ? 0.22
                                                        : 0.09
                                                )
                                            )
                                            .frame(
                                                width: 35,
                                                height: 35
                                            )
                                    }
                                }
                            }
                            .overlay {
                                if current == emoji {
                                    Circle()
                                        .strokeBorder(
                                            Color.primary
                                                .opacity(0.32),
                                            lineWidth: 1
                                        )
                                        .frame(
                                            width: 35,
                                            height: 35
                                        )
                                }
                            }
                            .scaleEffect(current == emoji ? 1.08 : 1)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(iMessageReactionTapStyle())
                    .accessibilityLabel(Tr("回应") + " " + emoji)
                }
            }
            .padding(.horizontal, 7)
        }
        .frame(
            width: min(360, max(270, L.width - 36)),
            height: 54
        )
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Capsule()),
                interactive: true,
                showsEdge: true,
                clear: false,
                tint: scheme == .dark
                    ? Color(hex: 0x2C2C2E).opacity(0.76)
                    : Color.white.opacity(0.72)
            )
        }
        .clipShape(Capsule())
        .overlay {
            Capsule()
                .strokeBorder(
                    Color.white.opacity(
                        scheme == .dark ? 0.16 : 0.78
                    ),
                    lineWidth: 0.7
                )
        }
        .shadow(
            color: Color.black.opacity(
                scheme == .dark ? 0.34 : 0.16
            ),
            radius: 20,
            y: 10
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Tr("回应"))
    }

    private var deletedMessageKey: String { "chris.deleted." + chat.id }

    private func loadDeletedMessageIds() {
        hiddenMessageIds = Set(UserDefaults.standard.stringArray(forKey: deletedMessageKey) ?? [])
    }

    private func persistDeletedMessageIds(_ newIds: [String]) {
        let valid = newIds.filter { !$0.isEmpty }
        guard !valid.isEmpty else { return }
        hiddenMessageIds.formUnion(valid)
        UserDefaults.standard.set(Array(hiddenMessageIds).sorted(), forKey: deletedMessageKey)
    }

    private func visibleMessages(_ rows: [Message]) -> [Message] {
        let sorted = rows
            .filter { !hiddenMessageIds.contains($0.id) }
            .map { row -> Message in
                guard recalledMessageIds.contains(row.id) else { return row }
                var recalled = row
                recalled.recalled = true
                return recalled
            }
            .sorted(by: messageSortsBefore)
        var seenClientIds = Set<String>()
        var recentProductCards: [String: Message] = [:]
        var out: [Message] = []
        out.reserveCapacity(sorted.count)

        for message in sorted {
            let cid = normalizedClientId(message)
            if !cid.isEmpty {
                let senderKey = mineFor(message)
                    ? "me:" + myId
                    : "sender:" + (message.senderId ?? "")
                let dedupeKey = senderKey + "\u{1F}" + cid
                if !seenClientIds.insert(dedupeKey).inserted { continue }
            }

            if message.kindName == "mall" {
                let key = (message.senderId ?? "") + "\u{1F}" + message.body
                if let previous = recentProductCards[key],
                   duplicateProductCard(previous, message) {
                    continue
                }
                recentProductCards[key] = message
            }
            out.append(message)
        }
        return out
    }

    private func duplicateProductCard(_ first: Message, _ second: Message) -> Bool {
        guard first.senderId == second.senderId,
              first.body == second.body else { return false }
        if let a = TimeFmt.date(first.createdAt),
           let b = TimeFmt.date(second.createdAt) {
            return abs(b.timeIntervalSince(a)) <= 30
        }
        if let a = first.seq, let b = second.seq {
            return abs(b - a) <= 3
        }
        return false
    }

    private func messageSortsBefore(_ a: Message, _ b: Message) -> Bool {
        let ca = a.createdAt ?? "", cb = b.createdAt ?? ""
        if ca != cb { return ca < cb }
        let sa = a.seq ?? 0, sb = b.seq ?? 0
        if sa != sb { return sa < sb }
        return a.id < b.id
    }

    private func appendVisibleMessage(_ rawMessage: Message) {
        var message = rawMessage
        if recalledMessageIds.contains(message.id) {
            message.recalled = true
        }
        guard !hiddenMessageIds.contains(message.id) else { return }
        app.rememberChatPageMessages(chat.id, [message])
        let clientId = normalizedClientId(message)
        let isOwnMessage = mineFor(message)
        if isOwnMessage, !clientId.isEmpty {
            outbox.removeAll { $0.id == clientId }
            pendingMediaPreviews.removeValue(forKey: clientId)
            pendingMediaProgress.removeValue(forKey: clientId)
        }
        if let index = messages.firstIndex(where: { $0.id == message.id }) {
            let existing = messages[index]
            if existing.kindName == "transfer",
               message.kindName == "transfer",
               let old = TransferInfo(json: existing.body),
               let incoming = TransferInfo(json: message.body),
               shouldKeepTransferState(old, incoming) {
                // A shard replay or an out-of-order relay must never move a
                // received/refunded card back to pending.
                return
            }
            if existing.kindName == "redpacket",
               message.kindName == "redpacket",
               let old = RedPacketInfo(json: existing.body),
               let incoming = RedPacketInfo(json: message.body),
               shouldKeepRedPacketState(old, incoming) {
                return
            }
            messages.remove(at: index)
        }
        if isOwnMessage, !clientId.isEmpty,
           messages.contains(where: {
               mineFor($0) && normalizedClientId($0) == clientId
           }) {
            return
        }
        if message.kindName == "mall",
           messages.contains(where: {
               $0.kindName == "mall" && duplicateProductCard($0, message)
           }) {
            return
        }
        var low = 0, high = messages.count
        while low < high {
            let middle = (low + high) / 2
            if messageSortsBefore(message, messages[middle]) {
                high = middle
            } else {
                low = middle + 1
            }
        }
        messages.insert(message, at: low)
        if messages.count > maxMessageWindow {
            messages.removeFirst(messages.count - maxMessageWindow)
            hasOlder = true
        }
        if !hasNewer, let seq = message.seq, seq > 0 {
            if newerHistoryCursor == 0 || seq == newerHistoryCursor + 1 {
                newerHistoryCursor = seq
            } else if seq > newerHistoryCursor + 1 {
                hasNewer = true
            }
        }
        rebuildIndex()
    }

    /// Local stress profile only. It writes directly into the bounded visible
    /// window, never the backend or the normal local message cache.
    private func runMessageTurbulenceIfNeeded() async {
        guard MessageTurbulenceFixture.isActive,
              chat.id == MessageTurbulenceFixture.chatID() else { return }

        while loading && !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 80_000_000)
        }
        guard !Task.isCancelled else { return }

        unreadPresentation.raiseTo(
            atLeast: MessageTurbulenceFixture.initialUnread
        )
        try? await Task.sleep(nanoseconds: 450_000_000)

        for burst in 0..<MessageTurbulenceFixture.burstCount {
            if Task.isCancelled { return }
            let rows = MessageTurbulenceFixture.burst(
                index: burst,
                myId: myId
            )
            for row in rows {
                if Task.isCancelled { return }
                upsertVisibleMessage(row)
                if row.senderId != myId, row.kindName != "system" {
                    if !atBottomNow ||
                        (burst % 4 == 0 && (row.seq ?? 0) % 17 == 0) {
                        unreadPresentation.receive(
                            messageID: row.id
                        )
                    }
                }
                let delay = 1_800_000
                    + UInt64(abs((row.seq ?? 0) % 7)) * 900_000
                try? await Task.sleep(nanoseconds: delay)
            }
            if atBottomNow {
                pinToBottomSoon()
            }
            try? await Task.sleep(
                nanoseconds: UInt64(40_000_000 + (burst % 5) * 12_000_000)
            )
        }
    }

    private func transferLifecycleRank(_ info: TransferInfo) -> Int {
        switch info.lifecycle() {
        case .pending, .claiming: return 0
        case .received: return 1
        case .expired, .refunding, .refunded: return 2
        case .failed: return -1
        }
    }

    private func shouldKeepTransferState(_ old: TransferInfo,
                                         _ incoming: TransferInfo) -> Bool {
        let oldRank = transferLifecycleRank(old)
        let incomingRank = transferLifecycleRank(incoming)
        if oldRank != incomingRank { return oldRank > incomingRank }
        guard !old.updatedAt.isEmpty, !incoming.updatedAt.isEmpty else { return false }
        return old.updatedAt > incoming.updatedAt
    }

    private func shouldKeepRedPacketState(_ old: RedPacketInfo,
                                          _ incoming: RedPacketInfo) -> Bool {
        func rank(_ info: RedPacketInfo) -> Int {
            switch info.lifecycle(for: "") {
            case .pending: return 0
            case .claimed: return 1
            case .exhausted, .expired: return 2
            case .failed: return -1
            }
        }
        let oldRank = rank(old), incomingRank = rank(incoming)
        if oldRank != incomingRank { return oldRank > incomingRank }
        if old.claimedCount != incoming.claimedCount {
            return old.claimedCount > incoming.claimedCount
        }
        guard !old.updatedAt.isEmpty, !incoming.updatedAt.isEmpty else { return false }
        return old.updatedAt > incoming.updatedAt
    }

    private func upsertVisibleMessage(_ message: Message) {
        appendVisibleMessage(message)
    }

    private func actionTitle(_ m: Message) -> String {
        let t = m.kindName == "text" ? m.body : "[" + ((m.kindName == "image" || m.kindName == "images") ? "图片" : m.kindName) + "]"
        return String(t.prefix(40))
    }

    private func replayableSendEffect(
        for message: Message
    ) -> MessageSendEffectSelection? {
        guard !message.isRecalled else { return nil }
        let identifiers = [message.clientId ?? "", message.id]
        for identifier in identifiers where !identifier.isEmpty {
            if let selection = MessageSendEffectStore.selection(
                chatId: chat.id,
                messageId: identifier
            ), !selection.isNone {
                return selection
            }
        }
        return nil
    }

    private func actions(for m: Message) -> [MsgAction] {
        if m.isRecalled {
            var recalledActions: [MsgAction] = []
            if m.senderId == myId,
               m.kindName == "text",
               !m.body.isEmpty {
                recalledActions.append(MsgAction(
                    key: "reedit",
                    label: "重新编辑",
                    icon: "square.and.pencil"
                ))
            }
            recalledActions.append(MsgAction(
                key: "multi",
                label: "多选",
                icon: "checkmark.circle"
            ))
            recalledActions.append(MsgAction(
                key: "del",
                label: "删除",
                icon: "trash",
                danger: true
            ))
            return recalledActions
        }
        var list: [MsgAction] = [
            MsgAction(key: "copy", label: "复制", icon: "doc.on.doc"),
            MsgAction(key: "forward", label: "转发", icon: "arrowshape.turn.up.right")
        ]
        if replayableSendEffect(for: m) != nil {
            list.insert(
                MsgAction(
                    key: "replay",
                    label: "重播",
                    icon: "play.circle"
                ),
                at: 0
            )
        }
        if fullScreenTextBody(m) != nil {
            list.insert(
                MsgAction(
                    key: "fulltext",
                    label: "全屏阅读",
                    icon: "textformat.size"
                ),
                at: 1
            )
        }
        if m.kindName == "file", !m.isRecalled {
            list.append(MsgAction(key: "share", label: "分享", icon: "square.and.arrow.up"))
        }

        if !translatableText(m).isEmpty {
            list.append(MsgAction(
                key: "translate",
                label: "翻译",
                icon: "translate"
            ))
        }

        if readableText(m).isEmpty == false {
            list.append(MsgAction(key: "speak", label: "朗读", icon: "speaker.wave.2"))
        }

        if m.kindName == "audio", !m.isRecalled {
            list.insert(MsgAction(key: "asr", label: "转文字", icon: "text.bubble"), at: 0)
        }
        list.append(MsgAction(key: "fav", label: "收藏", icon: "star"))
        list.append(MsgAction(key: "quote", label: "引用", icon: "text.quote"))
        if canRecall(m) {
            list.append(MsgAction(key: "recall", label: "撤回", icon: "arrow.uturn.backward", danger: true))
        }
        list.append(MsgAction(key: "multi", label: "多选", icon: "checkmark.circle"))
        list.append(MsgAction(key: "del", label: "删除", icon: "trash", danger: true))
        if m.senderId != myId {
            list.append(MsgAction(key: "report", label: "举报", icon: "exclamationmark.bubble"))
        }
        return list
    }

    private func readableText(_ m: Message) -> String {
        if m.isCallRecord { return m.callText }
        switch m.kindName {
        case "text", "link": return m.body
        default: return ""
        }
    }

    private func translatableText(_ m: Message) -> String {
        guard !m.isRecalled else { return "" }
        let direct = readableText(m).trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        if !direct.isEmpty { return direct }
        if m.kindName == "audio" {
            return (asrCache[m.id] ?? "").trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        }
        return ""
    }

    private func startMessageTranslation(_ m: Message) {
        let text = translatableText(m)
        guard !text.isEmpty else {
            app.show(Tr("这条消息没有可翻译的文字"))
            return
        }
        panel = .none
        focused = false
        SystemHaptics.light()
        let next = NativeMessageTranslationRequest(
            messageID: m.id,
            text: text
        )
        withAnimation(
            reduceMotion
                ? nil
                : .spring(
                    response: 0.38,
                    dampingFraction: 0.86,
                    blendDuration: 0.04
                )
        ) {
            translationRequest = next
        }
    }

    private func dismissMessageTranslation() {
        withAnimation(
            reduceMotion
                ? nil
                : .easeOut(duration: 0.20)
        ) {
            translationRequest = nil
        }
    }

    private func fullScreenTextBody(_ message: Message) -> String? {
        guard !message.isRecalled else { return nil }
        switch message.kindName {
        case "text", "link":
            let body = message.body.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            return body.isEmpty ? nil : body
        default:
            return nil
        }
    }

    @discardableResult
    private func openFullScreenText(_ message: Message) -> Bool {
        guard let body = fullScreenTextBody(message) else { return false }
        presentFullScreenText(body)
        return true
    }

    private func presentFullScreenText(_ text: String) {
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        fullTextDocument = FullScreenTextDocument(
            text: body,
            forceLight: ChatTheme.usesClearGlass
        )
    }

    private func run(_ a: MsgAction, on m: Message) {
        switch a.key {
        case "replay":
            guard let selection = replayableSendEffect(for: m) else {
                return
            }
            SystemHaptics.soft()
            playSelectedSendEffect(
                selection,
                content: m.body,
                itemID: nativeMessageItemID(m)
            )
        case "asr":
            transcribeMessage(m)
        case "speak":
            Speaker.shared.speakAutomatically(readableText(m))
            app.show(Tr("正在朗读…"))
        case "copy":
            UIPasteboard.general.string = m.kindName == "text" ? m.body : "[" + m.kindName + "]"
            app.show(Tr("已复制"))
        case "fulltext":
            _ = openFullScreenText(m)
        case "translate":
            startMessageTranslation(m)
        case "forward":
            guard let item = forwardItem(for: m) else {
                app.show(Tr("这条消息无法转发"))
                return
            }
            forwardPreservesDuplicates = false
            forwardItems = [item]
            showForward = true
        case "share":
            prepareFileShare(m)
        case "fav":
            Task {
                let fav = favoritePayload(m)
                let ok = await API.shared.addFavorite(kind: fav.kind,
                                                      content: fav.content,
                                                      title: liveChat.name,
                                                      from: displayName(m))
                if ok { app.show(Tr("已收藏")) }
            }
        case "quote":
            quote = m
        case "react":
            toggleReaction(m)
        case "recall":
            recall(m)
        case "reedit":
            UISelectionFeedbackGenerator().selectionChanged()
            input = m.body
            reEditDraft = nil
            panel = .none
            focused = true
        case "multi":
            UISelectionFeedbackGenerator().selectionChanged()
            nativeMessageController.setSelectionMode(true)
            nativeMessageController.updateSelection(id: m.id, selected: true)
            let summary = summarizeMultiSelection([m])
            var multiTransaction = Transaction(animation: nil)
            multiTransaction.disablesAnimations = true
            withTransaction(multiTransaction) {
                selectMode = true
                selected = [m.id]
                multiSummary = summary
                multiBusy = false
            }
        case "del":
            deleteMessages([m.id])
        case "report":
            report(m)
        default:
            break
        }
    }

    private func toggleSelect(_ m: Message) {
        var next = selected
        let isSelected = !next.contains(m.id)
        if isSelected { next.insert(m.id) } else { next.remove(m.id) }
        let summary = summarizeMultiSelection(
            messages.filter { next.contains($0.id) }
        )
        nativeMessageController.updateSelection(id: m.id, selected: isSelected)
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            selected = next
            multiSummary = summary
        }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func exitSelectMode() {
        nativeMessageController.setSelectionMode(false)
        selectMode = false
        selected = []
        messageDragActive = false
        messageDropTargeted = false
        multiSummary = MultiSelectionSummary()
        multiBusy = false
        showMultiForwardChoice = false
        actionMessage = nil
        actionPreviewImage = nil
        translationRequest = nil
        DispatchQueue.main.async {
            nativeMessageController.setSelectionMode(false)
        }
    }

    private func forwardedKind(_ m: Message) -> String {
        switch m.kindName {

        case "images", "image", "file", "video", "livephoto", "location", "link":
            return m.kindName

        case "handwriting":
            return "handwriting"

        case "chat_record":
            return "chat_record"

        case "mall":
            return "mall"
        default:
            return "text"
        }
    }

    private func favoritePayload(_ m: Message) -> (kind: String, content: String) {
        let k = forwardedKind(m)
        if ["text", "image", "images", "transfer", "file", "handwriting"]
            .contains(k) {
            return (k, m.body)
        }
        var title = ""
        if let data = m.body.data(using: .utf8),
           let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            title = (o["name"] as? String) ?? (o["title"] as? String) ?? (o["text"] as? String) ?? ""
        }
        let label: String
        switch k {
        case "file": label = Tr("文件")
        case "video": label = Tr("视频")
        case "livephoto": label = Tr("实况")
        case "location": label = Tr("位置")
        case "link": label = Tr("链接")
        default: label = k
        }
        return ("text", "[" + label + "]" + (title.isEmpty ? "" : " " + title))
    }

    private func multiSelectedMessages() -> [Message] {
        messages.filter { selected.contains($0.id) }
    }

    private func forwardItem(for message: Message) -> ForwardItem? {
        guard !message.isRecalled else { return nil }
        let body = message.body.trimmingCharacters(in: .whitespacesAndNewlines)
        let kind = message.kindName
        switch kind {
        case "text", "image", "images", "video", "livephoto", "audio", "file",
             "location", "link", "mall", "card", "music", "miniapp",
             "sticker", "handwriting", "note", "announce", "sysnotice":
            if !body.isEmpty {
                return ForwardItem(kind: kind, content: message.body)
            }
        case "chat_record":
            guard !body.isEmpty else { return nil }
            let count = ChatRecordSnapshot(json: message.body)?.records.count
            return ForwardItem(kind: "chat_record",
                               content: message.body,
                               recordCount: count)
        default:
            break
        }
        /* 微信式单条转发必须有一个安全结果：原生卡片能转就保留类型；
           转账、红包、通话、拍一拍等不可复制的状态消息则转成可读文本，
           绝不因为类型不在白名单里就整条失败。 */
        let readable = MessagePreviewCatalog.preview(
            kind: kind,
            content: message.body,
            amount: message.moneyCardAmount,
            hasQuote: message.quote != nil,
            limit: 4000
        ).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !readable.isEmpty else { return nil }
        return ForwardItem(kind: "text", content: readable)
    }

    private func multiCopyText(_ message: Message) -> String {
        switch message.kindName {
        case "text", "link":
            return message.body.trimmingCharacters(in: .whitespacesAndNewlines)
        default:
            return MessagePreviewCatalog.preview(
                kind: message.kindName,
                content: message.body,
                amount: message.moneyCardAmount,
                hasQuote: message.quote != nil
            )
        }
    }

    private func mediaSavePaths(
        for message: Message
    ) -> (images: [String], videos: [String]) {
        let object = nativePayload(message.body)
        switch message.kindName {
        case "image":
            let path = message.imagePath.trimmingCharacters(in: .whitespacesAndNewlines)
            return path.isEmpty ? ([], []) : ([path], [])
        case "images":
            let paths = (object["paths"] as? [String]) ?? []
            let clean = paths.map {
                $0.trimmingCharacters(in: .whitespacesAndNewlines)
            }.filter { !$0.isEmpty }
            return (clean, [])
        case "livephoto":
            let image = (object["image"] as? String)
                ?? (object["cover"] as? String)
                ?? message.imagePath
            let video = (object["video"] as? String)
                ?? (object["url"] as? String)
                ?? ""
            let cleanImage = image.trimmingCharacters(in: .whitespacesAndNewlines)
            let cleanVideo = video.trimmingCharacters(in: .whitespacesAndNewlines)
            return (
                cleanImage.isEmpty ? [] : [cleanImage],
                cleanVideo.isEmpty ? [] : [cleanVideo]
            )
        case "video":
            let raw = (object["url"] as? String)
                ?? ((message.body.hasPrefix("http://")
                     || message.body.hasPrefix("https://")
                     || message.body.hasPrefix("/"))
                    ? message.body : "")
            let path = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            return path.isEmpty ? ([], []) : ([], [path])
        case "sticker":
            let path = message.body.trimmingCharacters(in: .whitespacesAndNewlines)
            return path.isEmpty ? ([], []) : ([path], [])
        default:
            return ([], [])
        }
    }

    private func summarizeMultiSelection(
        _ picked: [Message]
    ) -> MultiSelectionSummary {
        var summary = MultiSelectionSummary()
        for message in picked {
            guard !message.isRecalled else { continue }
            if forwardItem(for: message) != nil {
                summary.forwardableCount += 1
            }
            if let sender = message.senderId,
               !sender.isEmpty,
               sender != myId {
                summary.canReport = true
            }
            let media = mediaSavePaths(for: message)
            if !media.images.isEmpty || !media.videos.isEmpty {
                summary.canSave = true
            }
        }
        return summary
    }

    private func handleMultiForwardButton() {
        guard !multiBusy, !forwardBuilding else { return }
        let picked = multiSelectedMessages().filter { !$0.isRecalled }
        guard !picked.isEmpty else { return }
        if picked.count == 1 || multiSummary.forwardableCount <= 1 {
            forwardSelectedMessages(individually: true)
        } else {
            showMultiForwardChoice = true
        }
    }

    private func forwardSelectedMessages(individually: Bool) {
        guard !forwardBuilding, !multiBusy else { return }
        let picked = multiSelectedMessages().filter { !$0.isRecalled }
        guard !picked.isEmpty else { return }
        if individually {
            let items = picked.compactMap { forwardItem(for: $0) }
            guard !items.isEmpty else {
                app.show(Tr("所选消息无法转发"))
                return
            }
            forwardPreservesDuplicates = true
            forwardItems = items
            showForward = true
            return
        }
        forwardSelectedMerged(picked)
    }

    private func forwardSelectedMerged(_ picked: [Message]) {
        let visible = picked.filter { !$0.isRecalled }
        guard !forwardBuilding, !visible.isEmpty else { return }
        let records = visible.map { message in
            let normalized = ChatRecordSnapshot.normalizedRecord(
                kind: message.kindName,
                content: message.body
            )
            return ChatRecordEntry(
                id: message.id,
                senderId: message.senderId ?? "",
                senderName: mineFor(message)
                    ? (app.me?.name ?? Tr("我"))
                    : displayName(message),
                senderAvatar: senderAvatarFor(message),
                kind: normalized.0,
                content: normalized.1,
                createdAt: message.createdAt ?? ""
            )
        }
        let snapshot = ChatRecordSnapshot(
            title: isGroup ? Tr("群聊的聊天记录") : Tr("聊天记录"),
            sourceName: liveChat.name,
            records: records
        )
        forwardBuilding = true
        Task {
            let content = await Task.detached(priority: .userInitiated) {
                snapshot.jsonString
            }.value
            await MainActor.run {
                forwardBuilding = false
                guard let content else {
                    app.show(Tr("聊天记录无法生成"))
                    return
                }
                forwardPreservesDuplicates = false
                forwardItems = [
                    ForwardItem(
                        kind: "chat_record",
                        content: content,
                        recordCount: snapshot.records.count
                    )
                ]
                showForward = true
            }
            if let content {
                Task.detached(priority: .utility) {
                    _ = LocalStore.writeOutboxData(
                        Data(content.utf8),
                        kind: "chat_record",
                        name: snapshot.id + ".json"
                    )
                }
            }
        }
    }

    private func multiFavorite() {
        guard !multiBusy else { return }
        let picked = multiSelectedMessages().filter { !$0.isRecalled }
        guard !picked.isEmpty else { return }
        multiBusy = true
        Task { @MainActor in
            var n = 0
            for m in picked {
                let fav = favoritePayload(m)
                if await API.shared.addFavorite(kind: fav.kind,
                                                content: fav.content, title: liveChat.name, from: displayName(m)) { n += 1 }
            }
            multiBusy = false
            if n > 0 { SystemHaptics.success() } else { SystemHaptics.warning() }
            app.show(Tr("已收藏") + " \(n) " + Tr("条"))
            exitSelectMode()
        }
    }

    private func multiCopy() {
        guard !multiBusy else { return }
        let picked = multiSelectedMessages().filter { !$0.isRecalled }
        guard !picked.isEmpty else { return }
        let text = picked.map { multiCopyText($0) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
        guard !text.isEmpty else { return }
        UIPasteboard.general.string = text
        SystemHaptics.success()
        app.show(Tr("已复制") + " \(picked.count) " + Tr("条消息"))
        exitSelectMode()
    }

    private func multiReport() {
        guard !multiBusy else { return }
        let picked = multiSelectedMessages().filter {
            guard !$0.isRecalled else { return false }
            guard let sender = $0.senderId, !sender.isEmpty else { return false }
            return sender != myId
        }
        guard !picked.isEmpty else { return }
        let grouped = Dictionary(grouping: picked) { $0.senderId ?? "" }
        multiBusy = true
        Task { @MainActor in
            for (target, rows) in grouped where !target.isEmpty {
                let content = rows.map {
                    String($0.body.prefix(160))
                }.joined(separator: "\n")
                _ = await API.shared.report(
                    userId: target,
                    chatId: chat.id,
                    reason: "聊天内容举报",
                    content: String(content.prefix(500))
                )
            }
            multiBusy = false
            SystemHaptics.success()
            app.show(Tr("已举报，管理员会处理"))
            exitSelectMode()
        }
    }

    private func multiSaveMedia() {
        guard !multiBusy else { return }
        let picked = multiSelectedMessages().filter { !$0.isRecalled }
        var imagePaths: [String] = []
        var videoPaths: [String] = []
        for message in picked {
            let media = mediaSavePaths(for: message)
            imagePaths.append(contentsOf: media.images)
            videoPaths.append(contentsOf: media.videos)
        }
        imagePaths = uniqueSavePaths(imagePaths)
        videoPaths = uniqueSavePaths(videoPaths)
        guard !imagePaths.isEmpty || !videoPaths.isEmpty else {
            app.show(Tr("没有可保存的图片或视频"))
            return
        }
        multiBusy = true
        Task { @MainActor in
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            guard status == .authorized || status == .limited else {
                multiBusy = false
                app.show(Tr("没有相册保存权限"))
                return
            }
            var saved = 0
            for path in imagePaths {
                guard let image = await imageForSaving(path) else { continue }
                do {
                    try await PHPhotoLibrary.shared().performChanges {
                        PHAssetChangeRequest.creationRequestForAsset(from: image)
                    }
                    saved += 1
                } catch {
                }
            }
            for path in videoPaths {
                guard let media = await videoFileForSaving(path) else { continue }
                do {
                    try await PHPhotoLibrary.shared().performChanges {
                        PHAssetChangeRequest.creationRequestForAssetFromVideo(
                            atFileURL: media.url
                        )
                    }
                    saved += 1
                } catch {
                }
                if media.temporary {
                    try? FileManager.default.removeItem(at: media.url)
                }
            }
            multiBusy = false
            if saved > 0 {
                SystemHaptics.success()
                app.show(Tr("已保存到相册") + " \(saved) " + Tr("项"))
                exitSelectMode()
            } else {
                SystemHaptics.warning()
                app.show(Tr("保存失败"))
            }
        }
    }

    private func uniqueSavePaths(_ paths: [String]) -> [String] {
        var seen = Set<String>()
        return paths.compactMap { path in
            let clean = path.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !clean.isEmpty, seen.insert(clean).inserted else { return nil }
            return clean
        }
    }

    private func imageForSaving(_ path: String) async -> UIImage? {
        let clean = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return nil }
        if let local = LocalStore.localURL(clean),
           FileManager.default.fileExists(atPath: local.path),
           let image = UIImage(contentsOfFile: local.path) {
            return image
        }
        if let data = LocalStore.read(clean),
           let image = UIImage(data: data) {
            return image
        }
        if let cached = ImageStore.shared.getBestAvailable(clean) {
            return cached
        }
        if let url = URL(string: clean),
           url.isFileURL,
           let image = UIImage(contentsOfFile: url.path) {
            return image
        }
        guard let url = API.shared.assetURL(clean) else { return nil }
        guard let data = try? await API.shared.imageData(url) else { return nil }
        return UIImage(data: data)
    }

    private func videoFileForSaving(
        _ path: String
    ) async -> (url: URL, temporary: Bool)? {
        let clean = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return nil }
        if let local = LocalStore.localURL(clean),
           FileManager.default.fileExists(atPath: local.path) {
            return (local, false)
        }
        if let url = URL(string: clean),
           url.isFileURL,
           FileManager.default.fileExists(atPath: url.path) {
            return (url, false)
        }
        guard let remote = API.shared.assetURL(clean) else { return nil }
        let ext = remote.pathExtension.isEmpty ? "mp4" : remote.pathExtension
        let temp = FileManager.default.temporaryDirectory
            .appendingPathComponent("multi-save-\(UUID().uuidString).\(ext)")
        do {
            try await API.shared.downloadAssetToDisk(remote, destination: temp)
            return (temp, true)
        } catch {
            return nil
        }
    }

    private func multiDelete() {
        guard !multiBusy, !selected.isEmpty else { return }
        let ids = Array(selected)
        guard !ids.isEmpty else { return }
        multiBusy = true
        deleteMessages(ids, exitSelectionAfter: true)
    }

    private func deleteMessages(
        _ ids: [String],
        exitSelectionAfter: Bool = false
    ) {
        let clean = Array(Set(ids.filter { !$0.isEmpty }))
        guard !clean.isEmpty else {
            if exitSelectionAfter { exitSelectMode() }
            return
        }
        let pending = clean.filter {
            deleteTransitionGate.active.insert($0).inserted
        }
        guard !pending.isEmpty else {
            if exitSelectionAfter { exitSelectMode() }
            return
        }

        var animated = false
        if !reduceMotion {
            for id in pending {
                if playDeleteAnimationIfVisible(id) {
                    animated = true
                }
            }
        }

        if animated {
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 320_000_000)
                persistDeletedMessageIds(pending)
                messages.removeAll { pending.contains($0.id) }
                rebuildIndex()
                for id in pending {
                    deleteTransitionGate.active.remove(id)
                }
                if exitSelectionAfter {
                    SystemHaptics.success()
                    exitSelectMode()
                } else {
                    SystemHaptics.light()
                }
            }
        } else {
            persistDeletedMessageIds(pending)
            messages.removeAll { pending.contains($0.id) }
            rebuildIndex()
            for id in pending {
                deleteTransitionGate.active.remove(id)
            }
            if exitSelectionAfter {
                SystemHaptics.success()
                exitSelectMode()
            } else {
                SystemHaptics.light()
            }
        }
    }

    private func dropSelectedMessages(_ ids: [String]) {
        guard !multiBusy, !ids.isEmpty else { return }
        let knownIDs = Set(messages.map(\.id))
        let dropped = Set(ids).intersection(knownIDs)
        guard !dropped.isEmpty else { return }
        selected = dropped
        multiSummary = summarizeMultiSelection(
            messages.filter { dropped.contains($0.id) }
        )
        messageDropTargeted = false
        multiDelete()
    }

    @State private var focused = false
    @State private var showFullComposer = false
    @Namespace private var composerMorph
    @State private var sendAfterFullComposer = false
    @StateObject private var composerBridge = ChatComposerBridge()
    @StateObject private var festival = FestivalCenter.shared
    private let recentPhotos = RecentPhotoStore.shared
    @ObservedObject private var realtime = RealtimeLinkState.shared
    @State private var lastRealtimeEventTick = 0
    @State private var stickerEffectPlayback: StickerEffectPlayback?
    @State private var fireworkAtmospherePulse:
        FireworkAtmospherePulse?
    @State private var fireworkAtmosphereActive = false
    @State private var effectAtmosphereDuration =
        StickerFullscreenEffect.firework.duration
    @State private var fullscreenTextEffectPlayback: FullscreenTextEffectPlayback?
    @State private var bubbleSendEffectPlayback: BubbleSendEffectPlayback?
    @State private var bubbleSendEffectSourceID: String?
    @State private var showSendEffectPicker = false
    @State private var sendEffectTab: MessageSendEffectTab = .screen
    @State private var sendEffectSelection: MessageSendEffectSelection = .none
    @State private var patStarlightPlayback: PatStarlightPlayback?
    @State private var stickerEffectSeenIDs: Set<String> = []
    @State private var stickerEffectSeenOrder: [String] = []
    @State private var stickerEffectSequence = 0
    @ObservedObject private var recorder = VoiceRecorder.shared

    @State private var pressStart: Date?
    @State private var voiceStarting = false
    @State private var voiceHoldActive = false
    @State private var voiceHoldToken = UUID()
    @State private var pushTask: Task<Void, Never>?

    @State private var unreadPresentation = ChatUnreadPresentation()
    @State private var chatJumpCapsuleVisible = false
    @State private var chatJumpTargetIsAbove = false
    @State private var chatJumpScrollHintShown = false
    @State private var chatJumpHideTask: Task<Void, Never>?
    @State private var exitConsumed = false

    @State private var scrollTick = 0

    @State private var pinTick = 0

    @State private var pinTask: Task<Void, Never>? = nil

    @State private var settleTask: Task<Void, Never>? = nil
    @State private var hasOlder = false
    @State private var loadingOlder = false
    @State private var hasNewer = false
    @State private var loadingNewer = false
    /* 旧→新补页必须沿活动窗口尾部的连续游标逐页推进。
       实时新消息可以先落在窗尾，但不能把尚未补回的中间页跳过。 */
    @State private var newerHistoryCursor = 0

    @State private var loadingAllGroupHistory = false
    @State private var holdScroll = false
    @State private var isJumpingToSearchResult = false
    @State private var allowSettledBottom = false
    @State private var atBottom = true

    @State private var wasAtBottom = true

    @State private var nativeMessageController = NativeChatTimelineController()

    @State private var lastOlderLoad = Date.distantPast

    @State private var lastReadSyncAt = Date.distantPast

    @State private var pendingMedia: MediaSendSheet.Payload?

    @State private var draftImages: [UIImage] = []

    @State private var videoToPlay: URL?

    @State private var videoPayload = ""

    @State private var typingPeers: [String: TypingPeer] = [:]
    @State private var typingClear: Task<Void, Never>?

    @State private var lastTypingSent = Date.distantPast

    @State private var sendingMedia = ""

    @State private var sendingPreview: UIImage?
    @State private var sendingPreviews: [UIImage] = []
    @State private var sendingIsLivePhoto = false
    @State private var sendingVideoURL: URL?
    @State private var pendingMediaPreviews: [String: [UIImage]] = [:]
    @State private var chatHeaderOverlayHeight: CGFloat =
        ChatChromeMetrics.messagesHeaderMinHeight
    @State private var chatHeaderBlurProgress: Double = 0
    @State private var chatListScrolling = false
    @State private var landscapeRequesterID = UUID().uuidString
    @State private var chatComposerOverlayHeight: CGFloat = 74
    @State private var chatComposerOverlayFrame: CGRect = .zero
    @State private var chatKeyboardFrame: CGRect?
    @State private var chatComposerKeyboardLift: CGFloat = 0
    @State private var pendingMediaProgress: [String: Double] = [:]
    @State private var filePreviewTransferStates: [String: FileTransferState] = [:]
    @State private var pendingTransferTasks: [String: Task<Void, Never>] = [:]
    @State private var sendProgress: Double = 0
    @State private var sendingFileName = ""
    @State private var sendingFileBytes = 0
    @State private var sendingFileProgress: Double? = nil
    @State private var sendingFileRetryURL: URL?
    @State private var sendingFileClientId = ""
    @State private var sendingFileTransfer = FileTransferState()
    @State private var voiceMode = false
    @State private var showVoiceSend = false
    @State private var pendingVoiceEditText: String?
    private let voicePlayer = VoicePlayer.shared
    @State private var voicePlayingID = ""
    @State private var pendingVoiceURL: URL?
    @State private var pendingVoiceSeconds = 0
    @State private var pendingVoiceWaveform: [CGFloat] = []

    @State private var mentionMembers: [User] = []
    @State private var mentionHomeMembers: [User] = []
    @State private var mentionQuery = ""
    @State private var showMentionDrawer = false
    @State private var mentionMembersLoading = false
    @State private var mentionMembersHasMore = false
    @State private var mentionMemberCursor = 0
    @State private var mentionHomeCursor = 0
    @State private var mentionHomeHasMore = false
    @State private var mentionMembersLoaded = false
    @State private var mentionSearchTask: Task<Void, Never>?
    @State private var mentionSearchGeneration = 0

    @State private var mentionIds: [String] = []

    @State private var lastInputSnapshot = ""

    private var myId: String { app.me?.id ?? "" }
    private var myAvatarPath: String {
        let current = (app.me?.avatarPath ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return current.isEmpty ? app.lastAvatar : current
    }
    private var isGroup: Bool {

        if chat.type == "group" { return true }
        if (chat.memberIds ?? []).count >= 3 { return true }
        return false
    }

    private var peerIsBlockedByMe: Bool {
        !peerId.isEmpty && app.isFriendBlocked(peerId)
    }

    private var usesShortConversationSurface: Bool {
        messages.count + outbox.count <= 12
    }

    /// 群历史按需分页，不在进群时一次性合并最多 5000 条。
    private var shouldLoadCompleteGroupHistory: Bool { false }

    private let chatHistoryPageSize = 120
    private let initialMessageWindow = 120
    private static let imessageReactionChoices = [
        "❤️",
        "👍",
        "👎",
        "😂",
        "‼️",
        "❓",
        "🔥",
        "🎉",
        "👏",
        "🙏",
        "🥰",
        "😮",
        "😢",
        "😡",
        "🤔",
        "🌹",
        "💯",
        "👀"
    ]
    /* 上翻和下翻每次只消费一页；普通会话保留五页，压力会话保留十页，
       避免一次插页就把当前位置裁出窗口。 */
    private var maxMessageWindow: Int {
        MessageStressFixture.isStressChat(chat.id) ? 1_200 : 600
    }

    private var activeInitialMessageWindow: Int {
        initialMessageWindow
    }

    /// 群聊顶部可能先出现没有 seq 的系统提示。分页游标必须跳过这些行，
    /// 否则滚到系统提示处会静默停止预取，表现为几千条以后“上不去”。
    private var oldestHistorySeq: Int {
        messages.lazy.compactMap(\.seq).first(where: { $0 > 0 }) ?? 0
    }

    private var newestHistorySeq: Int {
        messages.lazy.compactMap(\.seq).max() ?? 0
    }

    private var navTitle: String {
        guard isGroup else {
            if let peer = peerUserId, let user = app.contact(for: peer) {
                let remark = (user.remark ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                return remark.isEmpty ? user.name : remark
            }
            return liveChat.name
        }
        return liveChat.name
    }

    private var liveGroupMemberCount: Int {
        max(liveChat.memberCount ?? 0, liveChat.memberIds?.count ?? 0)
    }

    private var navTitleShown: String {
        if selectMode { return Tr("已选择") + " \(selected.count) " + Tr("项") }
        if loadingAllGroupHistory { return Tr("正在同步全部消息…") }
        guard isPeerTyping else { return navTitle }
        return isGroup ? typingIndicatorText : "对方正在输入…"
    }

    private var chatNavigationStatus: String {
        guard !selectMode else { return "" }
        if chatOffline {
            return Tr("离线 · 本机消息")
        }
        if isPeerTyping {
            return isGroup ? typingIndicatorText : "对方正在输入…"
        }
        if MessageTurbulenceFixture.isActive,
           chat.id == MessageTurbulenceFixture.chatID(),
           let first = messages.first?.seq,
           let last = messages.last?.seq {
            return "消息乱流 · 乱序重放 · 红点与卡片 · \(first)–\(last)"
        }
        if MessageStressFixture.isStressChat(chat.id),
           let first = messages.first?.seq, let last = messages.last?.seq {
            let page = max(
                1,
                ((MessageStressFixture.count - last) / chatHistoryPageSize) + 1
            )
            return "第 \(page) 页 · 窗口 \(messages.count) · \(first)–\(last) / \(MessageStressFixture.count)"
        }
        if isGroup {
            return ""
        }
        if let peer = peerUserId, let user = app.contact(for: peer) {
            return user.online == true ? "在线" : "离线"
        }
        return ""
    }

    private var chatOffline: Bool {
        app.offline || !realtime.networkAvailable
    }

    private func groupMemberCountCopy(_ count: Int) -> String {
        if Lang.isEnglish {
            return count == 1 ? "1 member" : "\(count) members"
        }
        if Lang.isJapanese {
            return "\(count) 人のメンバー"
        }
        if Lang.isRussian {
            let mod10 = count % 10
            let mod100 = count % 100
            if mod10 == 1, mod100 != 11 {
                return "\(count) участник"
            }
            if (2...4).contains(mod10), !(12...14).contains(mod100) {
                return "\(count) участника"
            }
            return "\(count) участников"
        }
        return "\(count) 位成员"
    }

    private var isPeerTyping: Bool {
        !typingPeers.isEmpty
    }

    private var sortedTypingPeers: [TypingPeer] {
        typingPeers.values.sorted {
            let left = $0.nickname.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            let right = $1.nickname.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            if left != right {
                return left.localizedStandardCompare(right) == .orderedAscending
            }
            return $0.userId < $1.userId
        }
    }

    private var typingIndicatorText: String {
        let peers = sortedTypingPeers
        guard !peers.isEmpty else { return "" }
        if peers.count == 1 {
            let name = peers[0].nickname.trimmingCharacters(in: .whitespacesAndNewlines)
            return String(
                format: Tr("%@ 正在输入…"),
                name.isEmpty ? Tr("对方") : name
            )
        }
        if peers.count == 2 {
            let first = peers[0].nickname.trimmingCharacters(in: .whitespacesAndNewlines)
            let second = peers[1].nickname.trimmingCharacters(in: .whitespacesAndNewlines)
            if !first.isEmpty, !second.isEmpty {
                return String(
                    format: Tr("%@、%@ 正在输入…"),
                    first,
                    second
                )
            }
        }
        return "\(peers.count)" + Tr("人正在输入") + "…"
    }

    private var typingAccessibilityText: Text {
        Text(typingIndicatorText)
    }

    private var chatTypingIndicator: some View {
        HStack(spacing: 4.5) {
            ChatTypingDots(color: adaptiveTopInk.opacity(0.82))
            Text(typingIndicatorText)
                .font(pf(11, .medium))
                .foregroundStyle(adaptiveTopInk.opacity(0.88))
                .lineLimit(1)
                .truncationMode(.tail)
                .minimumScaleFactor(0.88)
                .contentTransition(.opacity)
                .animation(
                    .easeOut(duration: 0.18),
                    value: typingIndicatorText
                )
        }
        .frame(height: 18)
        .frame(maxWidth: 174, alignment: .leading)
        .accessibilityLabel(typingAccessibilityText)
    }

    private var navAvatarPath: String {
        let raw = (liveChat.avatar ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !raw.isEmpty { return raw }
        guard let peer = peerUserId, let user = app.contact(for: peer) else { return "" }
        return (user.avatarPath ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var messagesChatAvatar: some View {
        messagesChatAvatar(
            size: ChatChromeMetrics.headerAvatar
        )
    }

    private func messagesChatAvatar(size: CGFloat) -> some View {
        Group {
            if isGroup,
               navAvatarPath.isEmpty || navAvatarPath.contains("/uploads/group-") {
                GroupAvatarMosaic(chatId: liveChat.id,
                                  memberIds: liveChat.memberIds ?? [],
                                  size: size,
                                  radius: size / 2,
                                  sphereIntensity: 0)
            } else {
                Avatar(path: navAvatarPath,
                       size: size,
                       radius: size / 2,
                       circle: true, group: isGroup,
                       fallbackName: liveChat.title ?? "")
            }
        }
        .frame(
            width: size,
            height: size
        )
    }

    private var messagesChatHeader: some View {
        let cleanedTitle = navTitle.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let title = cleanedTitle.isEmpty ? Tr("会话") : cleanedTitle
        let groupCount = isGroup && liveGroupMemberCount > 0
            && !loadingAllGroupHistory ? liveGroupMemberCount : 0
        let displayTitle = groupCount > 0
            ? title + "，" + groupMemberCountCopy(groupCount)
            : title

        return ZStack(alignment: .top) {
            HStack(spacing: 0) {
                if let back = navBackAction {
                    messagesBackUnreadControl(action: back)
                } else {
                    Color.clear.frame(
                        width: ChatChromeMetrics.headerControl,
                        height: ChatChromeMetrics.headerControl
                    )
                }

                Spacer(minLength: 0)

                Button {
                    startHeaderVideoCall()
                } label: {
                    Image(systemName: "video")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(adaptiveTopAccent)
                        .frame(
                            width: ChatChromeMetrics.headerControl,
                            height: ChatChromeMetrics.headerControl
                        )
                        .background {
                            NativeUltraThinFrostedSurface(
                                shape: AnyShape(Circle()),
                                showsEdge: true
                            )
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(
                    ChatHeaderButtonStyle(ink: adaptiveTopAccent)
                )
                .clipShape(Circle())
                .accessibilityLabel(Tr("视频通话"))
                .contextMenu {
                    if !peerIsBlockedByMe {
                        Button {
                            startRealCall(video: false)
                        } label: {
                            Label(Tr("语音通话"), systemImage: "phone")
                        }
                    }
                    Button {
                        if isGroup { showGroupInfo = true } else { showChatInfo = true }
                    } label: {
                        Label(Tr("会话信息"), systemImage: "info.circle")
                    }
                    if isGroup && !groupAnnouncement.isEmpty {
                        Button {
                            announcePage = groupAnnouncementDocument
                            showAnnouncePage = true
                        } label: {
                            Label(Tr("群公告"), systemImage: "megaphone")
                        }
                    }
                    Button {
                        showChatFavorites = true
                    } label: {
                        Label(Tr("收藏"), systemImage: "bookmark")
                    }
                    if isStarWorld {
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                newsMode.toggle()
                            }
                        } label: {
                            Label(
                                Tr("世界"),
                                systemImage: "globe.asia.australia"
                            )
                        }
                    }
                }
                .zIndex(3)
            }
            .padding(.horizontal, ChatChromeMetrics.headerHorizontalInset)
            .frame(height: ChatChromeMetrics.headerControl)

            Button {
                if isGroup { showGroupInfo = true } else { showChatInfo = true }
            } label: {
                VStack(spacing: 4) {
                    messagesChatAvatar
                        .frame(
                            width: ChatChromeMetrics.headerAvatar,
                            height: ChatChromeMetrics.headerAvatar
                        )
                        .overlay {
                            Circle()
                                .stroke(
                                    Color.white.opacity(
                                        scheme == .dark ? 0.18 : 0.62
                                    ),
                                    lineWidth: 0.7
                                )
                        }
                        .shadow(
                            color: Color.black.opacity(
                                scheme == .dark ? 0.26 : 0.12
                            ),
                            radius: 8,
                            y: 3
                        )

                    HStack(spacing: 5) {
                        Text(title)
                            .font(systemTextFont(
                                15,
                                .semibold,
                                relativeTo: .subheadline
                            ))
                            .foregroundStyle(adaptiveTopInk)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .minimumScaleFactor(0.86)

                        if isPeerTyping {
                            Circle()
                                .fill(
                                    adaptiveTopAccent.opacity(0.88)
                                )
                                .frame(width: 6, height: 6)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 29)
                    .background {
                        messagesIdentityGlass(
                            shape: AnyShape(
                                Capsule(style: .continuous)
                            )
                        )
                    }
                    .contentShape(
                        Capsule(style: .continuous)
                    )
                }
                .padding(.top, 2)
                .padding(.bottom, 3)
                .frame(
                    maxWidth: min(
                        ChatChromeMetrics.headerCenterMaxWidth,
                        max(132, L.width - 112)
                    )
                )
            }
            .buttonStyle(XDesignPressStyle(scale: 0.94))
            .accessibilityLabel(displayTitle)
            .accessibilityValue(
                isPeerTyping
                    ? Text(typingIndicatorText)
                    : Text(chatNavigationStatus)
            )
            .zIndex(1)
        }
        .frame(maxWidth: .infinity)
        .frame(
            minHeight: ChatChromeMetrics.messagesHeaderMinHeight,
            alignment: .center
        )
        .environment(
            \.colorScheme,
            ChatTheme.usesClearGlass ? .light : scheme
        )
    }

    private var chatTopNavigation: AnyView {
        if selectMode {
            return AnyView(messagesSelectionHeader)
        }
        if L.width > L.height {
            return AnyView(landscapeMessagesChatHeader)
        }
        return AnyView(messagesChatHeader)
    }

    private var messagesSelectionHeader: some View {
        let allIDs = Set(messages.map(\.id))
        let allSelected = !allIDs.isEmpty && selected == allIDs
        return HStack(spacing: 10) {
            selectionHeaderButton(
                Tr("取消"),
                symbol: nil,
                action: exitSelectMode
            )

            Spacer(minLength: 4)

            HStack(spacing: 7) {
                Image(systemName: selected.isEmpty
                    ? "checkmark.circle"
                    : "checkmark.circle.fill")
                    .font(.system(
                        size: 15,
                        weight: .semibold
                    ))
                    .symbolRenderingMode(.hierarchical)
                    .appleSymbolReplaceTransition()
                Text(selected.isEmpty
                    ? Tr("选择消息")
                    : "\(selected.count)")
                    .font(systemTextFont(
                        17,
                        .semibold,
                        relativeTo: .headline
                    ))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
                    .appleNumericTextTransition()
                if !selected.isEmpty {
                    Text(Tr("项已选择"))
                        .font(systemTextFont(
                            15,
                            .medium,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(adaptiveTopInk.opacity(0.72))
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                        .transition(.opacity)
                }
            }
            .foregroundStyle(adaptiveTopInk)
            .padding(.horizontal, 15)
            .frame(height: 38)
            .background {
                messagesIdentityGlass(
                    shape: AnyShape(
                        Capsule(style: .continuous)
                    )
                )
            }
            .animation(
                reduceMotion
                    ? nil
                    : .spring(
                        response: 0.30,
                        dampingFraction: 0.78
                    ),
                value: selected.count
            )
            .accessibilityElement(children: .combine)

            Spacer(minLength: 4)

            selectionHeaderButton(
                allSelected
                    ? Tr("取消全选")
                    : Tr("全选"),
                symbol: nil,
                action: toggleSelectAllMessages
            )
            .disabled(allIDs.isEmpty)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity)
        .frame(height: ChatChromeMetrics.headerControl + 8)
    }

    private func selectionHeaderButton(
        _ title: String,
        symbol: String?,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.system(
                            size: 13,
                            weight: .semibold
                        ))
                }
                Text(title)
                    .font(systemTextFont(
                        15,
                        .semibold,
                        relativeTo: .subheadline
                    ))
                    .lineLimit(1)
            }
            .foregroundStyle(adaptiveTopInk)
            .padding(.horizontal, 13)
            .frame(height: 36)
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(
                        Capsule(style: .continuous)
                    ),
                    interactive: true,
                    showsEdge: true,
                    clear: true
                )
            }
            .contentShape(
                Capsule(style: .continuous)
            )
        }
        .buttonStyle(XDesignPressStyle(scale: 0.92))
        .accessibilityLabel(title)
    }

    private func toggleSelectAllMessages() {
        let all = Set(messages.map(\.id))
        guard !all.isEmpty else { return }
        let next = selected == all ? Set<String>() : all
        let rows = messages.filter { next.contains($0.id) }
        nativeMessageController.setSelectionMode(true)
        for id in all {
            nativeMessageController.updateSelection(
                id: id,
                selected: next.contains(id)
            )
        }
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            selected = next
            multiSummary = summarizeMultiSelection(rows)
            multiBusy = false
        }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private var landscapeMessagesChatHeader: some View {
        let cleanedTitle = navTitle.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let title = cleanedTitle.isEmpty ? Tr("会话") : cleanedTitle
        let groupCount = isGroup && liveGroupMemberCount > 0
            && !loadingAllGroupHistory ? liveGroupMemberCount : 0
        let displayTitle = groupCount > 0
            ? title + "，" + groupMemberCountCopy(groupCount)
            : title

        return ZStack(alignment: .center) {
            HStack(spacing: 0) {
                if let back = navBackAction,
                   !landscapeUsesSideReturn {
                    messagesBackUnreadControl(action: back)
                } else {
                    Color.clear.frame(
                        width: ChatChromeMetrics.headerControl,
                        height: ChatChromeMetrics.headerControl
                    )
                }

                Spacer(minLength: 0)

                Button {
                    startHeaderVideoCall()
                } label: {
                    Image(systemName: "video")
                        .font(.system(size: 17.5, weight: .semibold))
                        .foregroundStyle(adaptiveTopAccent)
                        .frame(
                            width: ChatChromeMetrics.headerControl,
                            height: ChatChromeMetrics.headerControl
                        )
                        .background {
                            messagesIdentityGlass(
                                shape: AnyShape(Circle())
                            )
                        }
                        .contentShape(Circle())
                }
                .buttonStyle(XDesignPressStyle(scale: 0.94))
                .accessibilityLabel(Tr("视频通话"))
                .contextMenu {
                    if !peerIsBlockedByMe {
                        Button {
                            startRealCall(video: false)
                        } label: {
                            Label(Tr("语音通话"), systemImage: "phone")
                        }
                    }
                    Button {
                        if isGroup {
                            showGroupInfo = true
                        } else {
                            showChatInfo = true
                        }
                    } label: {
                        Label(Tr("会话信息"), systemImage: "info.circle")
                    }
                    if isGroup && !groupAnnouncement.isEmpty {
                        Button {
                            announcePage = groupAnnouncementDocument
                            showAnnouncePage = true
                        } label: {
                            Label(Tr("群公告"), systemImage: "megaphone")
                        }
                    }
                    Button {
                        showChatFavorites = true
                    } label: {
                        Label(Tr("收藏"), systemImage: "bookmark")
                    }
                    if isStarWorld {
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                newsMode.toggle()
                            }
                        } label: {
                            Label(
                                Tr("世界"),
                                systemImage: "globe.asia.australia"
                            )
                        }
                    }
                }
                .zIndex(3)
            }
            .padding(.horizontal, 6)
            .frame(height: ChatChromeMetrics.headerControl)

            Button {
                if isGroup {
                    showGroupInfo = true
                } else {
                    showChatInfo = true
                }
            } label: {
                VStack(spacing: 4) {
                    messagesChatAvatar(
                        size: ChatChromeMetrics.headerAvatar
                    )
                        .overlay {
                            Circle()
                                .stroke(
                                    Color.white.opacity(
                                        scheme == .dark ? 0.18 : 0.62
                                    ),
                                    lineWidth: 0.7
                                )
                        }
                        .shadow(
                            color: Color.black.opacity(
                                scheme == .dark ? 0.26 : 0.12
                            ),
                            radius: 8,
                            y: 3
                        )

                    HStack(spacing: 5) {
                        Text(title)
                            .font(systemTextFont(
                                15,
                                .semibold,
                                relativeTo: .subheadline
                            ))
                            .foregroundStyle(adaptiveTopInk)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .minimumScaleFactor(0.86)

                        if isPeerTyping {
                            Circle()
                                .fill(
                                    adaptiveTopAccent.opacity(0.88)
                                )
                                .frame(width: 6, height: 6)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 27)
                    .background {
                        messagesIdentityGlass(
                            shape: AnyShape(
                                Capsule(style: .continuous)
                            )
                        )
                    }
                    .contentShape(
                        Capsule(style: .continuous)
                    )
                }
                .padding(.top, 2)
                .padding(.bottom, 3)
                .frame(
                    maxWidth: min(
                        ChatChromeMetrics.headerCenterMaxWidth,
                        max(132, L.width * 0.28)
                    )
                )
            }
            .buttonStyle(XDesignPressStyle(scale: 0.94))
            .accessibilityLabel(displayTitle)
            .zIndex(1)
        }
        .frame(maxWidth: .infinity)
        .frame(
            minHeight: ChatChromeMetrics.messagesHeaderMinHeight,
            alignment: .center
        )
        .environment(
            \.colorScheme,
            ChatTheme.usesClearGlass ? .light : scheme
        )
    }

    private func messagesIdentityGlass(
        shape: AnyShape
    ) -> some View {
        NativeMediaGlassSurface(
            shape: shape,
            interactive: true,
            showsEdge: true,
            clear: true,
            tint: nil
        )
    }

    private var chatNavigationTitle: AnyView {
        if selectMode {
            return AnyView(
                HStack(spacing: 7) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(hex: 0x6FDBFF),
                                        Color(hex: 0x0A84FF),
                                        Color(hex: 0x0059D8)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        Circle()
                            .strokeBorder(
                                Color.white.opacity(0.30),
                                lineWidth: 0.7
                            )
                        Text("\(selected.count)")
                            .font(.system(
                                size: 11.5,
                                weight: .bold
                            ))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.62)
                            .contentTransition(.opacity)
                            .padding(.horizontal, 3)
                    }
                    .frame(width: 24, height: 24)
                    .shadow(
                        color: Color(hex: 0x0A84FF).opacity(0.32),
                        radius: 5,
                        y: 2
                    )

                    Text(Tr("已选择"))
                        .font(systemTextFont(
                            15,
                            .semibold,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(adaptiveTopInk)
                }
                .padding(.horizontal, 4)
                .animation(
                    .spring(response: 0.28, dampingFraction: 0.72),
                    value: selected.count
                )
            )
        }
        let text = (selectMode || loadingAllGroupHistory) ? navTitleShown : navTitle
        return AnyView(
            VStack(spacing: 1) {
                HStack(spacing: 5) {
                    Text(text)
                        .font(pf(17, .semibold))
                        .foregroundStyle(chat.showsOfficialMark
                                         ? AnyShapeStyle(OfficialAccountVisual.name)
                                         : AnyShapeStyle(adaptiveTopInk))
                        .shadow(color: chat.showsOfficialMark
                                ? OfficialAccountVisual.glow : adaptiveTopGlyphShadow,
                                radius: chat.showsOfficialMark ? 3 : 0.9)
                        .lineLimit(1)
                }
                if !chatNavigationStatus.isEmpty {
                    Text(chatNavigationStatus)
                        .font(pf(10.5, .medium))
                        .foregroundColor(adaptiveTopInk.opacity(topBarUsesLightInk ? 0.84 : 0.78))
                        .lineLimit(1)
                }
            }
        )
    }

    private var chatSectionBar: some View {
        HStack(spacing: 0) {
            chatSectionButton("聊天", active: !(isStarWorld && newsMode), enabled: true) {
                if isStarWorld && newsMode {
                    withAnimation(.easeInOut(duration: 0.18)) { newsMode = false }
                }
            }
            chatSectionButton("世界", active: isStarWorld && newsMode, enabled: isStarWorld) {
                guard isStarWorld else {
                    app.show(Tr("当前会话暂无世界内容"))
                    return
                }
                withAnimation(.easeInOut(duration: 0.18)) { newsMode = true }
            }
            chatSectionButton("公告",
                              active: false,
                              enabled: isGroup && !groupAnnouncement.isEmpty) {
                announcePage = groupAnnouncementDocument
                showAnnouncePage = true
            }
            chatSectionButton("置顶", active: false, enabled: true) {
                app.show(Tr("暂无置顶消息"))
            }
            chatSectionButton("收藏", active: false, enabled: true) {
                showChatFavorites = true
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 36)
    }

    private func chatSectionButton(_ title: String,
                                   active: Bool,
                                   enabled: Bool,
                                   action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(Tr(title))
                .font(pf(13, active ? .semibold : .medium))
                .foregroundColor(adaptiveTopInk.opacity(active ? 1 : (enabled ? 0.72 : 0.32)))
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle())
        .disabled(!enabled)
    }

    private var navBackAction: (() -> Void)? {
        guard !selectMode else { return nil }
        return consumeExit
    }

    private var landscapeUsesSideReturn: Bool {
        guard L.width > L.height,
              DeviceAdaptiveCapabilities.isPad || L.width >= 600 else {
            return false
        }
        if containedInLandscapePane { return true }
        return deviceNavigationTab != nil
            && DeviceAdaptiveCapabilities.isLandscapeRailReturnAvailable
    }

    private var landscapeTopChromeHidden: Bool {
        L.width > L.height
            && chatListScrolling
            && !selectMode
    }

    private func consumeExit() {
        guard !exitConsumed else { return }
        exitConsumed = true
        if let onFloatingBack {
            onFloatingBack()
        } else {
            dismiss()
        }
    }

    private func exitChatNow() {
        guard !exitConsumed else { return }
        exitConsumed = true
        showGroupInfo = false
        showChatInfo = false
        app.returnToChatsList()
        dismiss()
    }

    private func reportTyping() {
        guard Date().timeIntervalSince(lastTypingSent) > 2.0 else { return }
        lastTypingSent = Date()
        Realtime.shared.sendJSON(["type": "typing", "chatId": chat.id])
    }

    private var peerUserId: String? {
        let me = myId
        guard !me.isEmpty else { return nil }
        guard let ids = chat.memberIds, ids.count == 2, ids.contains(me) else { return nil }
        guard let other = ids.first(where: { $0 != me }), !other.isEmpty else { return nil }
        return other
    }

    private var callActiveHere: Bool {
        let c = CallCenter.shared
        guard c.phase.isBusy, let peer = peerUserId else { return false }
        return c.peerId == peer
    }

    private var callBarText: String {
        let c = CallCenter.shared
        switch c.phase {
        case .incoming:   return c.isVideo ? "邀请你视频通话" : "邀请你语音通话"
        case .outgoing:   return c.isVideo ? "正在等待对方接受视频通话" : "正在等待对方接受语音通话"
        case .connecting: return "正在接通…"
        case .active:     return c.isVideo ? "正在视频通话中" : "正在语音通话中"
        case .idle:       return ""
        }
    }

    private func startHeaderVideoCall() {
        guard !peerIsBlockedByMe else {
            app.show(Tr("你已屏蔽对方，无法发起视频通话"))
            return
        }
        startRealCall(video: true)
    }

    private func startRealCall(video: Bool) {

        if !isGroup && peerBanned {
            app.show(Tr("对方账号已被管理员封禁，暂时无法通话"))
            return
        }
        if isGroup {
            if CallCenter.shared.phase != .idle { app.show(Tr("正在通话中")); return }
            CallCenter.shared.resetIfStale()
            CallCenter.shared.startGroupCall(chatId: chat.id, title: liveChat.name, video: video)
            return
        }
        guard let peer = peerUserId else { app.show(Tr("找不到对方账号，先刷新一下会话")); return }
       if CallCenter.shared.phase != .idle { app.show(Tr("正在通话中")); return }

        CallCenter.shared.resetIfStale()
        if CallCenter.shared.phase != .idle { app.show(Tr("正在通话中")); return }

        let peerName = app.contact(for: peer)?.name ?? liveChat.name
        CallCenter.shared.start(peerId: peer, name: peerName, avatar: chat.avatar ?? "", video: video)
    }

    private func displayName(_ message: Message) -> String {
        if let n = message.senderName, !n.isEmpty { return n }
        return app.contact(for: message.senderId ?? "")?.name ?? ""
    }

    private var burnOn: Bool { (app.chats.first { $0.id == chat.id }?.burn ?? chat.burn) ?? false }

    private var hasBurnMsg: Bool { messages.contains { $0.burn == true } }
    private var needBurnSweep: Bool { burnOn || hasBurnMsg }

    private var backgroundPath: String {
        if ChatThemeStore.shared.prefersBundledBackground(
            chatId: chat.id
        ) {
            return ""
        }
        let local = ChatBgStore.shared.get(chat.id)
        if !local.isEmpty, local != "auto" {
            return normalizedChatBackground(local)
        }
        let synced = normalizedChatBackground(
            app.me?.chatBackgrounds?[chat.id] ?? ""
        )
        if !synced.isEmpty, synced != "auto" {
            return synced
        }
        let global = effectiveGlobalChatBackground(app.me?.chatBackground)
        return global == "auto" ? "" : normalizedChatBackground(global)
    }

    private var usesPlainDefaultChatChrome: Bool {
        backgroundPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var backgroundEffect: ChatBackgroundEffect {
        chatBg.effect(chatId: chat.id)
    }

    private var festivalOccasion: FestivalOccasion? {
        guard !(isStarWorld && newsMode) else { return nil }
        return festival.current
    }

    /// Automatic backgrounds always follow the app's light/dark selection.
    /// Custom photographs choose their system light/dark hierarchy from
    /// sampled luminance so timestamps, sender names, receipts and composer
    /// ink never lose contrast on a mismatched wallpaper. Default and solid
    /// canvases continue to follow the app appearance.
    private var wallpaperAppearanceScheme: ColorScheme? {
        if ChatTheme.usesClearGlass { return .light }
        let path = normalizedChatBackground(backgroundPath)
        /* 默认基础背景永远跟随 App 当前深浅；自定义照片按自身亮度决定
           系统前景层级，纯色仍跟随 App。 */
        guard !path.isEmpty else { return nil }
        if path.hasPrefix("solid:#"),
           let solid = chatBackgroundSolidColor(path) {
            let color = UIColor(solid)
            var red: CGFloat = 1
            var green: CGFloat = 1
            var blue: CGFloat = 1
            var alpha: CGFloat = 1
            color.getRed(
                &red,
                green: &green,
                blue: &blue,
                alpha: &alpha
            )
            let luminance =
                red * 0.2126 + green * 0.7152 + blue * 0.0722
            return luminance < 0.46 ? .dark : .light
        }
        switch path {
        case "solid:black", "solid:white":
            return nil
        default:
            break
        }
        guard !path.isEmpty else { return nil }
        let sampled = backgroundLuminancePath == path
            ? backgroundLuminance
            : nil
        if let luminance = sampled
            ?? ChatWallpaperMemoryCache.shared.luminance(for: path) {
            return Self.prefersLightInk(for: luminance) ? .dark : .light
        }
        return nil
    }

    private var senderNameUsesLightInk: Bool {
        scheme == .dark
    }

    private var adaptiveSystemInk: Color {
        senderNameUsesLightInk
            ? Color.white.opacity(0.98)
            : Color(hex: 0x17191C)
    }

    private var composerUsesLightInk: Bool {
        scheme == .dark
    }

    private var topBarUsesLightInk: Bool {
        scheme == .dark
    }

    private static func prefersLightInk(for luminance: Double) -> Bool {
        ChatWallpaperTone.prefersDark(for: luminance)
    }

    private var adaptiveTopInk: Color {
        topBarUsesLightInk ? .white : .black
    }

    private var adaptiveTopAccent: Color {
        adaptiveTopInk
    }

    private var adaptiveTopOutline: Color {
        topBarUsesLightInk
            ? Color.black.opacity(0.82)
            : Color.white.opacity(0.86)
    }

    private var adaptiveTopGlyphShadow: Color {
        topBarUsesLightInk
            ? Color.black.opacity(0.52)
            : Color.white.opacity(0.62)
    }

    private var adaptiveSystemSecondaryInk: Color {
        senderNameUsesLightInk
            ? Color.white.opacity(0.90)
            : Color(hex: 0x363C43)
    }

    private var adaptiveSystemSurface: Color {
        senderNameUsesLightInk
            ? Color.black.opacity(0.58)
            : Color.white.opacity(0.82)
    }

    private var adaptiveSystemBorder: Color {
        senderNameUsesLightInk
            ? Color.white.opacity(0.16)
            : Color.black.opacity(0.07)
    }

    private var adaptiveMicInk: Color {
        composerUtilityInk.opacity(0.92)
    }

    private var adaptiveEmojiInk: Color {
        composerUtilityInk.opacity(0.92)
    }

    private var adaptivePlusInk: Color {
        composerUtilityInk
    }

    private var composerUtilityInk: Color {
        composerUsesLightInk
            ? Color.white.opacity(0.88)
            : Color(uiColor: .secondaryLabel)
    }

    private var composerFloatingShadow: Color {
        composerUsesLightInk
            ? Color.black.opacity(0.32)
            : Color.black.opacity(0.14)
    }

    private var composerPlaceholderInk: Color {
        composerUsesLightInk
            ? composerUtilityInk.opacity(0.58)
            : Color(uiColor: .secondaryLabel)
    }

    private var adaptiveComposerSurface: Color {
        composerUsesLightInk
            ? Color.black.opacity(0.34)
            : Color.white.opacity(0.82)
    }

    private var composerTextInk: Color {
        composerUsesLightInk ? .white : Color(uiColor: .label)
    }

    private var composerCaretColor: UIColor {
        UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(hex: 0x0A84FF)
                : UIColor(hex: 0x007AFF)
        }
    }

    private var adaptiveComposerStroke: Color {
        composerUsesLightInk
            ? Color.white.opacity(0.16)
            : Color.black.opacity(0.07)
    }

    private func refreshBackgroundLuminance() async {
        let path = normalizedChatBackground(backgroundPath)
        guard !path.isEmpty else {
            backgroundLuminancePath = ""
            backgroundLuminance = nil
            backgroundTopLuminance = nil
            backgroundBottomLuminance = nil
            wallpaperTopTint = nil
            wallpaperBottomTint = nil
            return
        }
        if backgroundLuminancePath != path {
            backgroundLuminancePath = path
            backgroundLuminance = nil
            backgroundTopLuminance = nil
            backgroundBottomLuminance = nil
        }
        switch path {
        case "solid:white":
            backgroundLuminancePath = path
            backgroundLuminance = 1
            backgroundTopLuminance = 1
            backgroundBottomLuminance = 1
            wallpaperTopTint = .white
            wallpaperBottomTint = .white
            return
        case "solid:black":
            backgroundLuminancePath = path
            backgroundLuminance = 0
            backgroundTopLuminance = 0
            backgroundBottomLuminance = 0
            wallpaperTopTint = .black
            wallpaperBottomTint = .black
            return
        default:
            break
        }

        if let cached = ChatWallpaperMemoryCache.shared.get(path)
            ?? ImageStore.shared.getBestAvailable(path) {
            await applyBackgroundLuminance(from: cached, path: path)
            return
        }

        // Never download the full wallpaper a second time just to sample
        // contrast. RemoteImage owns that request and hands us its decoded
        // image as soon as it is ready. This task only warms disk/memory hits.
        let stable = ImageCacheKey.stablePath(path)
        let cachedPreview = await Task.detached(priority: .utility) {
            () -> UIImage? in
            guard let data = ImageStore.shared.diskRead(stable)
                ?? LocalStore.read(stable) else { return nil }
            return RemoteImage.downsampled(data, maxSide: 64)
        }.value
        guard !Task.isCancelled, let cachedPreview else { return }
        await applyBackgroundLuminance(from: cachedPreview, path: path)
    }

    private func backgroundImageDidLoad(_ image: UIImage) {
        let path = normalizedChatBackground(backgroundPath)
        guard !path.isEmpty else { return }
        Task {
            await applyBackgroundLuminance(from: image, path: path)
        }
    }

    private func applyBackgroundLuminance(from image: UIImage,
                                          path: String) async {
        guard let cgImage = image.cgImage else { return }
        let samples = await Task.detached(priority: .utility) {
            ChatWallpaperTone.samples(cgImage)
        }.value
        guard !Task.isCancelled,
              path == normalizedChatBackground(backgroundPath),
              let samples else { return }
        backgroundLuminancePath = path
        backgroundLuminance = samples.full[0]
        ChatWallpaperMemoryCache.shared.putLuminance(
            samples.full[0],
            for: path
        )
        backgroundTopLuminance = samples.top[0]
        backgroundBottomLuminance = samples.bottom[0]
        wallpaperTopTint = Color(
            red: samples.top[1],
            green: samples.top[2],
            blue: samples.top[3]
        )
        wallpaperBottomTint = Color(
            red: samples.bottom[1],
            green: samples.bottom[2],
            blue: samples.bottom[3]
        )
    }

    private var groupAnnouncementDocument: String {
        guard isGroup else { return "" }
        return app.effectiveGroupAnnouncement(
            chatId: chat.id,
            fallback: chat.announce
        )
    }

    private var groupAnnouncement: String {
        groupAnnouncementDocument
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var groupAnnouncementSignature: String {
        var hash: UInt64 = 1_469_598_103_934_665_603
        for byte in groupAnnouncementDocument.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1_099_511_628_211
        }
        return String(hash, radix: 16)
            + ":" + String(groupAnnouncementDocument.utf8.count)
    }

    private var groupAnnouncementDismissKey: String {
        "chris.groupAnnouncement.dismissed." + chat.id
    }

    private func dismissGroupAnnouncementBanner() {
        let signature = groupAnnouncementSignature
        UserDefaults.standard.set(signature, forKey: groupAnnouncementDismissKey)
        withAnimation(.easeOut(duration: 0.18)) {
            dismissedAnnouncementSignature = signature
        }
        SystemHaptics.selection()
    }

    private func receiveLiveAnnouncement(_ message: Message) {
        guard message.id != lastLiveAnnouncementMessageID else { return }
        lastLiveAnnouncementMessageID = message.id
        let text = liveAnnouncementText(message.body)
        guard !text.isEmpty else { return }
        app.applyChatAnnouncementLocally(chatId: chat.id, announce: text)
        UserDefaults.standard.removeObject(forKey: groupAnnouncementDismissKey)
        withAnimation(.spring(response: 0.40, dampingFraction: 0.86)) {
            dismissedAnnouncementSignature = ""
            announceCollapsed = false
        }
        pulseGroupAnnouncement()
    }

    private func liveAnnouncementText(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard trimmed.hasPrefix("{"),
              let data = trimmed.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(
                  with: data
              ) as? [String: Any] else {
            return trimmed
        }
        for key in ["text", "title", "body"] {
            if let value = object[key] as? String {
                let clean = value.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                if !clean.isEmpty { return clean }
            }
        }
        return trimmed
    }

    private func pulseGroupAnnouncement() {
        announcementPulseTask?.cancel()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
            announcementArrivalPulse = true
        }
        announcementPulseTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 780_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.28)) {
                announcementArrivalPulse = false
            }
        }
    }

    private var groupAnnouncementHistory: [String] {
        guard !groupAnnouncementDocument.isEmpty else { return [] }
        var seen = Set<String>()
        var result: [String] = []
        let current = groupAnnouncementDocument.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        if !current.isEmpty {
            seen.insert(current)
            result.append(current)
        }
        let records = (app.chats.first(where: {
            $0.id == chat.id
        })?.announces ?? []).sorted {
            ($0.createdAt ?? "") > ($1.createdAt ?? "")
        }
        for record in records {
            let value = record.text.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            if !value.isEmpty, seen.insert(value).inserted {
                result.append(value)
            }
        }
        for message in messages.reversed()
            where message.kindName == "announce" {
            let value = message.body.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            if !value.isEmpty, seen.insert(value).inserted {
                result.append(value)
            }
        }
        return result
    }

    private var chatDetailMain: some View {
        ZStack {
            chatBackdrop
                .ignoresSafeArea()
                .transaction { $0.animation = nil }
                .zIndex(0)

            if !(isStarWorld && newsMode) {
                conversationSurface
                    .contentShape(Rectangle())
                    .simultaneousGesture(
                        TapGesture().onEnded { dismissTyping() }
                    )
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 8)
                            .onChanged { _ in
                                guard focused || panel != .none else { return }
                                guard !dismissDragActive else { return }
                                dismissDragActive = true
                                dismissTyping()
                                ScrollGate.shared.setScrolling(true)
                            }
                            .onEnded { _ in
                                guard dismissDragActive else { return }
                                dismissDragActive = false
                                ScrollGate.shared.setScrolling(false)
                            },
                        including: (
                        focused || panel != .none
                    ) ? .all : .none
                    )
                    .zIndex(1)
            }

            if isStarWorld && newsMode {
                NewsFeedView(compact: true, transparentChrome: true)
                    .padding(.top, chatHeaderOverlayHeight)
                    .padding(.bottom, chatComposerOverlayHeight)
                    .zIndex(12)
            }

            if UIConfig.num("chatScrollDiag", 0) > 0 {
                VStack(spacing: 0) {
                    ChatScrollDiagView()
                    Spacer(minLength: 0)
                }
                .zIndex(60)
            }

            if !atBottomNow
                && chatJumpCapsuleVisible
                && !(isStarWorld && newsMode)
                && !showPlusDrawer {
                VStack {
                    Spacer(minLength: 0)
                    HStack {
                        Spacer(minLength: 0)
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            hideChatJumpCapsule()
                            unreadPresentation.beginReading()
                            if chatUnreadJumpCount > 0 {
                                jumpToFirstUnread()
                            } else {
                                scrollToLatestConversation()
                            }
                        } label: {
                            VStack(spacing: 2) {
                                Image(systemName: "chevron.down")
                                    .font(.system(
                                    size: 13,
                                    weight: .bold
                                ))
                                .rotationEffect(
                                    .degrees(
                                        chatUnreadJumpCount > 0
                                            && chatJumpTargetIsAbove
                                            ? 180 : 0
                                    )
                                )
                                .symbolRenderingMode(.hierarchical)
                                .animation(
                                    reduceMotion
                                        ? nil
                                        : .interactiveSpring(
                                            response: 0.28,
                                            dampingFraction: 0.78
                                        ),
                                    value: chatJumpTargetIsAbove
                                )

                                Text(
                                    chatUnreadJumpCount > 0
                                        ? "\(Tr("未读消息")) \(UnreadBadgeText.value(chatUnreadJumpCount))"
                                        : Tr("回到最新消息")
                                )
                                .font(systemTextFont(
                                    chatUnreadJumpCount > 0
                                        ? 11.5
                                        : 11,
                                    .semibold,
                                    relativeTo: .caption1
                                ))
                                .monospacedDigit()
                                .lineLimit(1)
                                .minimumScaleFactor(0.76)
                                .contentTransition(.opacity)
                            }
                            .foregroundStyle(
                                chatUnreadJumpCount > 0
                                    ? Color.white
                                    : C.label
                            )
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .frame(
                                minWidth: 66,
                                minHeight: chatJumpPillHeight
                            )
                            .background {
                                ZStack {
                                    Capsule(style: .continuous)
                                        .fill(
                                            chatUnreadJumpCount > 0
                                                ? Color(
                                                    uiColor: .systemBlue
                                                )
                                                : Color.dyn(
                                                    0xFFFFFF,
                                                    0x1B1D22
                                                ).opacity(0.78)
                                        )
                                    NativeMediaGlassSurface(
                                        shape: AnyShape(
                                            Capsule(
                                                style: .continuous
                                            )
                                        ),
                                        interactive: true,
                                        showsEdge: true,
                                        clear: true,
                                        tint: chatUnreadJumpCount > 0
                                            ? Color(
                                                uiColor: .systemBlue
                                            )
                                            : nil,
                                        liquid: true
                                    )
                                }
                            }
                            .clipShape(
                                Capsule(style: .continuous)
                            )
                            .shadow(
                                color: chatUnreadJumpCount > 0
                                    ? Color(uiColor: .systemBlue)
                                        .opacity(0.30)
                                    : Color.black.opacity(0.18),
                                radius: 9,
                                y: 4
                            )
                            .contentShape(
                                Capsule(style: .continuous)
                            )
                        }
                        .buttonStyle(XDesignPressStyle())
                        .accessibilityLabel(
                            chatUnreadJumpCount > 0
                                ? "\(Tr("未读消息")) \(UnreadBadgeText.value(chatUnreadJumpCount))，\(Tr("跳到最早未读消息"))"
                                : Tr("回到最新消息")
                        )
                        .animation(
                            reduceMotion
                                ? nil
                                : .interactiveSpring(
                                    response: 0.34,
                                    dampingFraction: 0.78
                                ),
                            value: chatUnreadJumpCount
                        )
                        .padding(.trailing, chatJumpTrailingInset)
                    }
                    Spacer(minLength: 0)
                }
                .zIndex(55)
            }

            if festivalOccasion?.kind == .winter {
                FestivalSnowOverlay(
                    dark: scheme == .dark,
                    count: 8
                )
                .ignoresSafeArea()
                .zIndex(54)
            }
        }

        .onChange(of: recorder.seconds) { s in
            if recorder.recording, s >= recorder.maxSeconds { finishVoice() }
        }

        .onAppear {
            if recorder.stale {
                CrashCatcher.note("录音", "进聊天页发现孤儿录音，已清掉")
                recorder.forceStop()
            }
            if input.isEmpty {
                let savedDraft = drafts.text(for: chat.id)
                if !savedDraft.isEmpty {
                    input = savedDraft
                    lastInputSnapshot = savedDraft
                }
            }
            if applyNote.isEmpty { applyNote = "我是" + (app.me?.nickname ?? "") }
        }

        .alert(Tr("发送朋友验证申请"), isPresented: $showApply) {
            TextField(Tr("验证消息"), text: $applyNote)
            Button(Tr("发送")) { sendApply() }
            Button(Tr("取消"), role: .cancel) { }
        } message: {
            Text(Tr("你需要发送朋友验证申请，对方通过后才能聊天。"))
        }

        .onChange(of: focused) { value in
            if !value {
                animateComposerFocus(false)
            }
            if !value { pinToBottomSoon() }
        }
        .onChange(of: composerInputLocked) { locked in
            if locked {
                if focused { focused = false }
                if panel != .none { panel = .none }
            }
            resetUnblockConfirmation()
        }
        .onChange(of: peerIsBlockedByMe) { _ in
            resetUnblockConfirmation()
        }
        .onChange(of: peerId) { _ in
            resetUnblockConfirmation()
        }
        .onChange(of: panel) { _ in pinToBottomSoon() }
        .onReceive(voicePlayer.$playingID) { id in
            if voicePlayingID != id {
                voicePlayingID = id
            }
        }

        .overlay(alignment: .top) {
            AnyView(VStack(spacing: 0) {
            VStack(spacing: 0) {
                chatTopNavigation
            }
            .background {
                if L.width <= L.height {
                    NativeTopBlurMask(
                        active: selectMode
                            || chatHeaderBlurProgress > 0.001,
                        progress: selectMode
                            ? 1
                            : CGFloat(chatHeaderBlurProgress),
                        sameBaseVeil: false
                    )
                        .ignoresSafeArea(edges: .top)
                }
            }
            if isGroup && !selectMode && !groupAnnouncement.isEmpty
                && dismissedAnnouncementSignature != groupAnnouncementSignature {
                HStack(spacing: 2) {
                    Button {
                        announcePage = groupAnnouncementDocument
                        showAnnouncePage = true
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "megaphone.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                                .background {
                                    RoundedRectangle(
                                        cornerRadius: 10,
                                        style: .continuous
                                    )
                                    .fill(LinearGradient(
                                        colors: [C.red, C.red.opacity(0.72)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ))
                                }
                                .overlay {
                                    RoundedRectangle(
                                        cornerRadius: 10,
                                        style: .continuous
                                    )
                                    .stroke(Color.white.opacity(0.22),
                                            lineWidth: 0.6)
                                }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(Tr("群公告"))
                                    .font(pf(11, .semibold))
                                    .foregroundStyle(C.red.opacity(0.82))
                                if !announceCollapsed {
                                    Text(groupAnnouncement)
                                        .font(pf(12, .medium))
                                        .foregroundStyle(adaptiveSystemInk)
                                        .lineLimit(2)
                                        .truncationMode(.tail)
                                        .multilineTextAlignment(.leading)
                                }
                            }
                            Spacer(minLength: 2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(MenuPressStyle())
                    .accessibilityLabel(
                        Text(Tr("群公告"))
                            + Text("，")
                            + Text(groupAnnouncement)
                    )

                    Button {
                        withAnimation(.easeOut(duration: 0.18)) {
                            announceCollapsed.toggle()
                        }
                        SystemHaptics.selection()
                    } label: {
                        Image(systemName: announceCollapsed
                              ? "chevron.down" : "chevron.up")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(
                                adaptiveSystemSecondaryInk.opacity(0.68)
                            )
                            .frame(width: 28, height: 34)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(XDesignPressStyle())
                    .accessibilityLabel(
                        Tr(announceCollapsed ? "展开群公告" : "收起群公告")
                    )

                    Button {
                        dismissGroupAnnouncementBanner()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(
                                adaptiveSystemSecondaryInk.opacity(0.68)
                            )
                            .frame(width: 26, height: 34)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(XDesignPressStyle())
                    .accessibilityLabel(Tr("关闭群公告"))
                }
                    .padding(.leading, 10)
                    .padding(.trailing, 3)
                    .padding(.vertical, 7)
                    .frame(minHeight: announceCollapsed ? 52 : 62)
                    .background {
                        NativeMediaGlassSurface(
                            shape: AnyShape(RoundedRectangle(
                                cornerRadius: 22,
                                style: .continuous
                            )),
                            interactive: true,
                            showsEdge: true,
                            clear: false,
                            tint: scheme == .dark
                                ? Color.black.opacity(0.32)
                                : nil,
                            veilStrength: scheme == .dark ? 0.24 : 0.16
                        )
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(
                                Color.white.opacity(
                                    announcementArrivalPulse
                                        ? (scheme == .dark ? 0.38 : 0.78)
                                        : 0
                                ),
                                lineWidth: 0.75
                            )
                            .allowsHitTesting(false)
                    }
                    .scaleEffect(
                        announcementArrivalPulse ? 1.008 : 1,
                        anchor: .top
                    )
                    .shadow(
                        color: Color.black.opacity(
                            scheme == .dark ? 0.26 : 0.10
                        ),
                        radius: 12,
                        x: 0,
                        y: 5
                    )
                    .animation(
                        .spring(response: 0.34, dampingFraction: 0.82),
                        value: announcementArrivalPulse
                    )
                .padding(.horizontal, 12)
                .padding(.bottom, 6)
                .transition(
                    .asymmetric(
                        insertion: .offset(y: -10).combined(with: .opacity),
                        removal: .opacity
                    )
                )
            }
            if !isGroup && peerBanned {
                HStack(spacing: 11) {
                    Image(systemName: "exclamationmark.shield.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(C.red)
                        .frame(width: 34, height: 34)
                        .background(C.red.opacity(0.10), in: Circle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text(Tr("该账号已被管理员封禁"))
                            .font(pf(13.5, .semibold))
                            .foregroundColor(C.label)
                        if !peerBanReason.isEmpty {
                            Text(Tr("原因：") + peerBanReason)
                                .font(pf(12))
                                .foregroundColor(C.subLabel)
                                .lineLimit(1)
                        } else {
                            Text(Tr("暂时无法发送消息或发起通话"))
                                .font(pf(12))
                                .foregroundColor(C.subLabel)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background {
                    ZStack {
                        Rectangle().fill(C.floatingSurface)
                        Color.red.opacity(0.055)
                    }
                }
                .overlay(alignment: .bottom) {
                    Rectangle().fill(C.red.opacity(0.16)).frame(height: 0.5)
                }
            }

            if callActiveHere {
                Button {
                    CallCenter.shared.restore()
                } label: {
                    HStack(spacing: 8) {
                        Circle().fill(C.green).frame(width: 7, height: 7)
                        Text(callBarText)
                            .font(pf(13.5))
                            .foregroundColor(C.green)
                        Spacer(minLength: 0)
                        Text(Tr("回到通话 ›"))
                            .font(pf(13.5))
                            .foregroundColor(C.green.opacity(0.9))
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 34)
                    .background(C.floatingSurface)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(C.green.opacity(0.18)).frame(height: 0.5)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(XDesignPressStyle())
            }
            })
            .opacity(landscapeTopChromeHidden ? 0 : 1)
            .scaleEffect(
                landscapeTopChromeHidden ? 0.985 : 1,
                anchor: .top
            )
            .offset(y: landscapeTopChromeHidden ? -4 : 0)
            .allowsHitTesting(!landscapeTopChromeHidden)
            .animation(
                reduceMotion
                    ? nil
                    : .easeOut(duration: 0.16),
                value: landscapeTopChromeHidden
            )
            .background {
                GeometryReader { proxy in
                    Color.clear.preference(
                        key: ChatHeaderOverlayHeightKey.self,
                        value: proxy.size.height
                    )
                }
            }
            .onPreferenceChange(ChatHeaderOverlayHeightKey.self) { height in
                guard height > 1,
                      abs(chatHeaderOverlayHeight - height) > 0.5 else {
                    return
                }
                chatHeaderOverlayHeight = height
            }
            .zIndex(40)
        }
        .overlay(alignment: .bottomLeading) {
            if isPeerTyping && !selectMode {
                IMessageThinkingBubble()
                    .padding(.leading, 18)
                    .padding(
                        .bottom,
                        chatComposerOverlayHeight + 10
                    )
                    .transition(
                        .asymmetric(
                            insertion: .scale(
                                scale: 0.72,
                                anchor: .bottomLeading
                            )
                            .combined(with: .opacity)
                            .combined(with: .offset(y: 8)),
                            removal: .scale(
                                scale: 0.86,
                                anchor: .bottomLeading
                            )
                            .combined(with: .opacity)
                        )
                    )
                    .allowsHitTesting(false)
                    .zIndex(39)
            }
        }
        .animation(
            reduceMotion
                ? nil
                : .interactiveSpring(
                    response: 0.36,
                    dampingFraction: 0.80,
                    blendDuration: 0.04
                ),
            value: isPeerTyping
        )
        .overlay(alignment: .bottom) {
            ZStack(alignment: .bottom) {
                if showPlusDrawer, !containedInLandscapePane {
                    plusDrawerOverlay
                    .zIndex(0)
                    .allowsHitTesting(!plusButtonDragging)
                }

                Group {
                    if selectMode {
                        ZStack(alignment: .bottom) {
                            MultiSelectBar(
                                count: selected.count,
                                busy: multiBusy,
                                canForward: multiSummary.forwardableCount > 0,
                                canSave: multiSummary.canSave,
                                canReport: multiSummary.canReport,
                                onForward: { handleMultiForwardButton() },
                                onForwardSeparately: {
                                    forwardSelectedMessages(individually: true)
                                },
                                onForwardMerged: {
                                    forwardSelectedMessages(individually: false)
                                },
                                onFavorite: { multiFavorite() },
                                onDelete: { multiDelete() },
                                onCopy: { multiCopy() },
                                onSave: { multiSaveMedia() },
                                onReport: { multiReport() }
                            )
                            .transition(
                                .asymmetric(
                                    insertion: .move(edge: .bottom)
                                        .combined(with: .opacity)
                                        .combined(with: .scale(
                                            scale: 0.94,
                                            anchor: .bottom
                                        )),
                                    removal: .move(edge: .bottom)
                                        .combined(with: .opacity)
                                        .combined(with: .scale(
                                            scale: 0.96,
                                            anchor: .bottom
                                        ))
                                )
                            )

                            if !selected.isEmpty
                                && (messageDragActive
                                    || messageDropTargeted) {
                                NativeMessageDropTarget(
                                    count: selected.count,
                                    active: messageDragActive,
                                    targeted: messageDropTargeted,
                                    onTargetedChange: { targeted in
                                        if messageDropTargeted != targeted {
                                            messageDropTargeted = targeted
                                        }
                                    },
                                    onDrop: { ids in
                                        dropSelectedMessages(ids)
                                    }
                                )
                                .frame(width: 96, height: 96)
                                .scaleEffect(
                                    messageDragActive ? 1 : 0.90,
                                    anchor: .bottom
                                )
                                .opacity(1)
                                .padding(
                                    .bottom,
                                    max(14, L.safeBottom + 8) + 56 + 2
                                )
                                .transition(
                                    .asymmetric(
                                        insertion: .scale(
                                            scale: 0.72,
                                            anchor: .bottom
                                        )
                                        .combined(with: .opacity)
                                        .combined(with: .offset(y: 16)),
                                        removal: .scale(
                                            scale: 0.82,
                                            anchor: .bottom
                                        )
                                        .combined(with: .opacity)
                                    )
                                )
                                .zIndex(2)
                            }
                        }
                        .animation(
                            reduceMotion
                                ? nil
                                : .spring(
                                    response: 0.34,
                                    dampingFraction: 0.72
                                ),
                            value: messageDragActive
                        )
                    } else {
                        VStack(spacing: 0) {
                            if chat.sysTeam == true,
                               !focused,
                               panel == .none {
                                sysTeamToolsBar
                            }
                            composer
                        }
                    }
                }
                .animation(
                    reduceMotion
                        ? nil
                        : .spring(
                            response: 0.38,
                            dampingFraction: 0.84,
                            blendDuration: 0.04
                        ),
                    value: selectMode
                )
                .modifier(
                    ComposerPlusDrawerLiftModifier(
                        motion: plusDrawerMotion,
                        safeBottom: L.safeBottom,
                        bottomPadding: ChatComposerMetrics.outerVerticalPadding,
                        enabled: !containedInLandscapePane
                    )
                )
                .background {
                    GeometryReader { proxy in
                        Color.clear
                            .preference(
                                key: ChatComposerOverlayHeightKey.self,
                                value: proxy.size.height
                            )
                            .preference(
                                key: ChatComposerOverlayFrameKey.self,
                                value: proxy.frame(in: .global)
                            )
                    }
                }
                .onPreferenceChange(
                    ChatComposerOverlayHeightKey.self
                ) { height in
                    guard height > 1,
                          abs(chatComposerOverlayHeight - height) > 0.5 else {
                        return
                    }
                    chatComposerOverlayHeight = height
                }
                .onPreferenceChange(
                    ChatComposerOverlayFrameKey.self
                ) { frame in
                    chatComposerOverlayFrame = frame
                    updateChatComposerKeyboardLift()
                }
                .zIndex(1)
            }
            .offset(y: -chatComposerKeyboardLift)
            .zIndex(41)
        }
        .onChange(of: panel) { next in
            if next != .emoji { emojiPanelExpanded = false }
            if containedInLandscapePane,
               next != .emoji,
               landscapePresentationRouter?.presentation?.id
                    == emojiPresentationID {
                landscapePresentationRouter?.dismiss(
                    id: emojiPresentationID
                )
            }
        }

        .overlay {
            GeometryReader { geo in
                if let m = actionMessage {
                    ZStack {
                        NativeMediaGlassSurface(
                            shape: AnyShape(Rectangle()),
                            interactive: false,
                            showsEdge: false,
                            tint: scheme == .dark
                                ? Color.black.opacity(0.34)
                                : Color.black.opacity(0.10)
                        )
                        .ignoresSafeArea()

                        Color.black.opacity(
                            scheme == .dark ? 0.28 : 0.12
                        )
                        .ignoresSafeArea()
                        .allowsHitTesting(false)

                        Color.clear
                            .contentShape(Rectangle())
                            .ignoresSafeArea()
                            .onTapGesture {
                                dismissActionMessage()
                            }

                        VStack(spacing: 14) {
                            Spacer(minLength: 10)

                            Group {
                                if let actionPreviewImage {
                                    Image(uiImage: actionPreviewImage)
                                        .resizable()
                                        .interpolation(.high)
                                        .antialiased(true)
                                        .scaledToFit()
                                        .frame(
                                            maxWidth: min(
                                                geo.size.width - 36,
                                                360
                                            ),
                                            maxHeight: min(
                                                geo.size.height * 0.46,
                                                430
                                            )
                                        )
                                        .shadow(
                                            color: Color.black.opacity(
                                                scheme == .dark
                                                    ? 0.36
                                                    : 0.16
                                            ),
                                            radius: 18,
                                            y: 12
                                        )
                                } else {
                                    messageLargePreview(m)
                                        .frame(
                                            maxWidth: min(
                                                geo.size.width - 40,
                                                340
                                            )
                                        )
                                }
                            }
                            .transition(
                                .scale(scale: 0.86)
                                    .combined(with: .opacity)
                            )

                            if !m.isRecalled {
                                iMessageReactionBar(m)
                                    .transition(
                                        .scale(
                                            scale: 0.88,
                                            anchor: .bottom
                                        )
                                        .combined(with: .opacity)
                                    )
                            }

                            MsgMenuBox(
                                actions: actions(for: m),
                                maximumHeight: max(
                                    176,
                                    geo.size.height * 0.42
                                )
                            ) { a in
                                dismissActionMessage()
                                run(a, on: m)
                            }
                            .transition(
                                .move(edge: .bottom)
                                    .combined(with: .opacity)
                            )

                            Spacer(minLength: max(
                                18,
                                L.safeBottom
                            ))
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, L.safeTop + 8)
                        .frame(
                            width: geo.size.width,
                            height: geo.size.height
                        )
                    }
                    .transition(.opacity)
                }
            }
            .zIndex(30)
        }
        .overlay {
            if let translationRequest {
                NativeMessageTranslationOverlay(
                    request: translationRequest,
                    onClose: dismissMessageTranslation
                )
                .transition(.opacity)
                .zIndex(35)
            }
        }
    }

    private var chatDetailPanels: some View {
        AnyView(chatDetailMain)
        .overlay {
            if onFloatingBack == nil,
               let floating = app.floatingChat,
               floating.id != chat.id {
                FloatingChatPiP(isEnabled: true)
                    .environmentObject(app)
                    .zIndex(180)
            }
        }
        .overlay(alignment: .top) {
            if onFloatingBack == nil {
                InAppGroupNotificationHost(topInset: L.safeTop)
                    .environmentObject(app)
                    .zIndex(190)
            }
        }
        .sheet(isPresented: $showForward) {
            ForwardPickerView(
                items: forwardItems,
                preserveDuplicates: forwardPreservesDuplicates
            ) {
                if selectMode { exitSelectMode() }
            }
                .environmentObject(app)
        }
        .fullScreenCover(item: $chatRecordPreview) { snapshot in
            ChatRecordDetailView(snapshot: snapshot) {
                chatRecordPreview = nil
            }
            .environmentObject(app)
        }
        .fullScreenCover(item: $groupInviteCard) { info in
            GroupInviteLandingView(info: info) { joined in
                groupInviteCard = nil
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 220_000_000)
                    app.presentChatAfterCardDismissal(joined)
                }
            }
            .environmentObject(app)
        }
        .fullScreenCover(item: $quoteInspect) { item in
            QuoteInspectView(
                quote: item.quote,
                onOpenImage: { path in
                    quoteInspect = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
                        openImage(path)
                    }
                },
                onJump: { id in
                    quoteInspect = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
                        jumpToMessage(id)
                    }
                }
            )
        }
        .sheet(isPresented: $showStarTargets) {
            StarTargetPicker(
                members: mentionMembers.filter { $0.id != myId },
                onPick: { member in
                    showStarTargets = false
                    pat(member.id)
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }

        .confirmationDialog(Tr("音视频通话"), isPresented: $showCallChoice, titleVisibility: .hidden) {
            Button(Tr("语音通话")) { startRealCall(video: false) }
            Button(Tr("视频通话")) { startRealCall(video: true) }
            Button(Tr("取消"), role: .cancel) { }
        }

        .confirmationDialog(redialTitle, isPresented: Binding(
            get: { redialAsk != nil },
            set: { if !$0 { redialAsk = nil } }
        ), titleVisibility: .visible) {
            if redialAsk?.isVideoCall == true {
                Button(Tr("视频通话")) { startRedial(true) }
                Button(Tr("语音通话")) { startRedial(false) }
            } else {
                Button(Tr("语音通话")) { startRedial(false) }
                Button(Tr("视频通话")) { startRedial(true) }
            }
            Button(Tr("取消"), role: .cancel) { redialAsk = nil }
        }
        .confirmationDialog(
            Tr("转发所选消息"),
            isPresented: $showMultiForwardChoice,
            titleVisibility: .visible
        ) {
            Button(Tr("逐条转发")) {
                forwardSelectedMessages(individually: true)
            }
            Button(Tr("合并转发")) {
                forwardSelectedMessages(individually: false)
            }
            Button(Tr("取消"), role: .cancel) { }
        }

        .fullScreenCover(isPresented: $showChatInfo, onDismiss: {
            chatTheme.refresh(chat.id)
            Task { await refreshPeerRelation() }
        }) {
            NavigationStack {
                DirectChatInfoView(chat: liveChat, onExitChat: exitChatNow)
                    .environmentObject(app)
            }
        }
        .sheet(item: $sysToolsPage) { page in
            sysToolsPageView(page)
                .environmentObject(app)
        }
        .background(NativeInteractivePopEnabler().frame(width: 0, height: 0))
        .hidesTabBar()
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .chatPaneFullScreenCover(
            contained: containedInLandscapePane,
            router: landscapePresentationRouter,
            isPresented: $showPhoto,
            showsBackButton: false
        ) {

            NativeMediaPicker(onImage: { image in
                                  showPhoto = false
                                  pendingMedia = .image(image, nativeCamera: false)
                              },
                              onVideo: { url in
                                  showPhoto = false
                                  Task {
                                      let cover = await MediaTool.firstFrame(url)
                                      pendingMedia = .video(url, cover)
                                  }
                              },
                              onLive: { image, url in
                                  showPhoto = false
                                  pendingMedia = .live(image, url)
                              },
                              maxImages: 9,
                              onImages: {
                                  showPhoto = false
                                  stageDraftImages($0)
                              },
                              onNotice: { msg in app.show(msg) },
                              onClose: { showPhoto = false })
        }
        .chatPaneFullScreenCover(
            contained: containedInLandscapePane,
            router: landscapePresentationRouter,
            isPresented: $showCamera,
            showsBackButton: false
        ) {
            NativeCameraView(
                initialMode: .photo,
                onPick: { image, data in
                    sendNativeCameraPhoto(image, data: data)
                },
                onVideo: { url in
                    sendRecordedVideo(url)
                },
                onClose: { showCamera = false }
            )
        }

        .chatPaneFullScreenCover(
            contained: containedInLandscapePane,
            router: landscapePresentationRouter,
            isPresented: $showCameraVideo,
            showsBackButton: false
        ) {
            NativeCameraView(
                initialMode: .video,
                onPick: { image, data in
                    sendNativeCameraPhoto(image, data: data)
                },
                onVideo: { url in
                    sendRecordedVideo(url)
                },
                onClose: { showCameraVideo = false }
            )
        }

        .chatPaneSheet(
            contained: containedInLandscapePane,
            router: landscapePresentationRouter,
            isPresented: $showPickCard,
            showsBackButton: false
        ) {
            PickContactView(
                onPick: { u in
                    showPickCard = false
                    sendCard(u)
                },
                onCancel: { showPickCard = false }
            )
                .environmentObject(app)
        }
        .chatPaneSheet(
            contained: containedInLandscapePane,
            router: landscapePresentationRouter,
            isPresented: $showLocation
        ) {
            LocationSheet {
                showLocation = false
                send(kind: "location", content: $0)
            }
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }

        .chatPaneSheet(
            contained: containedInLandscapePane,
            router: landscapePresentationRouter,
            isPresented: $showLocationMenu
        ) {
            BottomChoiceSheet(
                title: Tr("位置"),
                headerSymbol: "location.fill",
                items: [
                    BottomChoiceItem(
                        id: "send",
                        title: Tr("发送位置"),
                        detail: Tr("选择地图上的地点"),
                        symbol: "mappin.and.ellipse"
                    ),
                    BottomChoiceItem(
                        id: "live",
                        title: Tr("共享实时位置"),
                        detail: Tr("和聊天成员一起看位置"),
                        symbol: "location.circle.fill"
                    )
                ]
            ) { selected in
                showLocationMenu = false
                if selected == "send" {
                    showSendLocation = true
                } else {
                    showLiveLocation = true
                }
            }
            .presentationDetents([
                .height(BottomChoiceSheet.preferredHeight(itemCount: 2))
            ])
            .presentationDragIndicator(.hidden)
        }
        .chatPaneSheet(
            contained: containedInLandscapePane,
            router: landscapePresentationRouter,
            isPresented: $showSendLocation
        ) {
            SendLocationView {
                showSendLocation = false
                send(kind: "location", content: $0)
            }
                .presentationDetents([.fraction(0.72), .large])
                .presentationDragIndicator(.visible)
        }
        .chatPaneSheet(
            contained: containedInLandscapePane,
            router: landscapePresentationRouter,
            isPresented: $showLiveLocation
        ) {
            LiveLocationView(chat: liveChat) { sessionId, lat, lng in
                showLiveLocation = false
                sendLiveLocationCard(sessionId: sessionId, lat: lat, lng: lng)
            }
            .environmentObject(app)
            .presentationDetents([.fraction(0.78), .large])
            .presentationDragIndicator(.visible)
        }
        .chatPaneSheet(
            contained: containedInLandscapePane,
            router: landscapePresentationRouter,
            isPresented: $showTransfer,
            onDismiss: {

            Task { await load(initial: false); await app.loadChats() }
            }
        ) {

            TransferView(chat: liveChat, onPaid: { message, transfer in
                showTransfer = false
                let fallback = message ?? transfer.flatMap(makeTransferMessage)
                if let fallback {
                    appendVisibleMessage(fallback)
                    app.ensureChatVisible(chat, latest: fallback)
                }
                Task {
                    await load(initial: false)
                    if let transfer,
                       !messages.contains(where: {
                           $0.kindName == "transfer"
                               && TransferInfo(json: $0.body)?.id == transfer.id
                       }),
                       let fallback {
                        upsertVisibleMessage(fallback)
                        app.ensureChatVisible(chat, latest: fallback)
                        pinToBottomSoon(force: true)
                    }
                    await app.loadChats()
                }
            })
        }

        .chatPaneSheet(
            contained: containedInLandscapePane,
            router: landscapePresentationRouter,
            isPresented: $showSendRedPacket
        ) {
            RedPacketSendView(chat: liveChat) { _ in
                showSendRedPacket = false

                if UIConfig.num("redPacketRain", 1) > 0 { rainOn = true }
                Task { await load(initial: false); await app.loadChats() }
            }
            .environmentObject(app)
        }
        .overlay {
            if rainOn {
                RedPacketRain(duration: UIConfig.num("redPacketRainSec", 3.2)) { rainOn = false }
                    .zIndex(30)
            }
        }
    }

    private var chatDetailCovers: some View {
        AnyView(chatDetailPanels)
        .fullScreenCover(item: $openRedPacket) { info in
            RedPacketOpenView(info: info, myId: myId) { id in
                redPacketDetail = id
            }
            .environmentObject(app)
        }
        .sheet(isPresented: redPacketDetailPresented) {
            if let id = redPacketDetail {
                RedPacketDetailView(id: id, myId: myId).environmentObject(app)
            }
        }
        .chatPaneFullScreenCover(
            contained: containedInLandscapePane,
            router: landscapePresentationRouter,
            isPresented: $showCall,
            showsBackButton: false
        ) {
            AICallView(
                chat: liveChat,
                onClose: { showCall = false }
            )
        }
        .fullScreenCover(item: $viewer) { item in

            IOS27PhotoPager(
                paths: item.paths,
                startIndex: item.index,
                showActions: true,
                startsWithChromeVisible: true,
                autoHideChrome: true
            ) {
                viewer = nil
            }
        }
        .fullScreenCover(item: $livePhotoViewer) { item in
            IOS27LivePhotoViewer(item: item) {
                livePhotoViewer = nil
            }
        }
        .fullScreenCover(isPresented: $showHandwriting) {
            MessageHandwritingPadView(
                dark: scheme == .dark,
                mode: handwritingMode,
                onCancel: {
                    showHandwriting = false
                },
                onSend: { image in
                    showHandwriting = false
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + 0.14
                    ) {
                        sendMedia(
                            .image(
                                image,
                                nativeCamera: false
                            ),
                            live: false,
                            original: false
                        )
                    }
                },
                onSendPayload: { payload in
                    guard let content = payload.encodedJSON else {
                        return
                    }
                    showHandwriting = false
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + 0.14
                    ) {
                        send(
                            kind: "handwriting",
                            content: content
                        )
                    }
                }
            )
        }
        .fullScreenCover(
            isPresented: $showVoiceSend,
            onDismiss: applyPendingVoiceEdit
        ) {
            VoiceSendSheet(
                chat: liveChat,
                onSend: { text in
                    sendVoiceTranscript(text)
                },
                onEdit: { text in
                    editVoiceTranscript(text)
                }
            )
        }
        .fullScreenCover(item: $handwritingReplayItem) { item in
            HandwritingReplayView(item: item)
        }
        .fullScreenCover(item: $fullTextDocument) { document in
            FullScreenTextReader(document: document)
        }
        .modifier(TapAvatarCard(cardUser: $cardUser))
        .sheet(isPresented: $botCard) {
            BotCardView(chat: liveChat).environmentObject(app)
        }
        .fullScreenCover(item: $web) { SafariSheet(url: $0.url).ignoresSafeArea() }
        .environment(\.openURL, OpenURLAction { url in
            if url.scheme == "http" || url.scheme == "https" {
                ExternalLinkRouter.openWithFallback(url) { fallback in
                    web = WebURL(url: fallback)
                }
                return .handled
            }
            return .systemAction
        })

        .sheet(item: $openLocation) { p in
            Group {
                if let sessionId = p.liveSessionId, !sessionId.isEmpty {
                    LiveLocationView(chat: liveChat,
                                     joiningSessionId: sessionId)
                        .environmentObject(app)
                } else {
                    LocationDetailView(point: p)
                        .environmentObject(app)
                }
            }
            .presentationDetents([.fraction(0.86), .large])
            .presentationDragIndicator(.visible)
        }
        .onChange(of: messages.count) { _ in autoOpenShopCard() }

        .fullScreenCover(isPresented: $showGroupInfo, onDismiss: {
            chatTheme.refresh(chat.id)
            Task { await refreshPeerRelation() }
        }) {
            NavigationStack {
                GroupInfoView(chat: liveChat, onExitChat: exitChatNow)
                    .environmentObject(app)
            }
        }
        .fullScreenCover(isPresented: $showSearch) {
            ChatSearchView(chat: liveChat)
        }
        .onReceive(NotificationCenter.default.publisher(for: ChatSearchJump.didRequest)) { note in
            guard let target = ChatSearchJump.destination(from: note),
                  target.chatId == chat.id else { return }
            handleSearchJump(target)
        }
        .onReceive(NotificationCenter.default.publisher(for: .chrisChatCleared)) { note in
            guard let chatId = note.object as? String, chatId == chat.id else { return }
            persistTask?.cancel()
            persistTask = nil
            messages.removeAll()
            outbox.removeAll()
            unreadPresentation.reset()
            selected.removeAll()
            selectMode = false
            messageDragActive = false
            messageDropTargeted = false
            multiSummary = MultiSelectionSummary()
            multiBusy = false
            showMultiForwardChoice = false
            hasOlder = false
            hasNewer = false
            newerHistoryCursor = 0
            hiddenMessageIds.removeAll()
            recalledMessageIds.removeAll()
            messageReactions.removeAll()
            UserDefaults.standard.removeObject(
                forKey: "chris.recalled." + chat.id
            )
            UserDefaults.standard.removeObject(
                forKey: "chris.reactions." + chat.id
            )
            UserDefaults.standard.removeObject(forKey: deletedMessageKey)
            rebuildIndex()
            DispatchQueue.main.async {
                nativeMessageController.scrollToBottom(animated: false)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .chrisChatUnavailable)) { note in
            guard let id = note.object as? String, id == chat.id else { return }
            chatUnavailable = true
            if note.userInfo?["clearPending"] as? Bool == true {
                outbox.removeAll()
                persistOutboxAfterFrame()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .chrisChatAvailable)) { note in
            guard let id = note.object as? String, id == chat.id else { return }
            chatUnavailable = false
            Task { await flushOutbox() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .chrisChatRecall)) { note in
            guard let info = note.userInfo,
                  (info["chatId"] as? String) == chat.id,
                  let messageId = info["messageId"] as? String,
                  !messageId.isEmpty else { return }
            applyRecallTransition(messageId, updateSummary: false)
            app.applyRecallSummaryLocally(chat.id, messageId: messageId)
        }

        .sheet(isPresented: $showStickerStore, onDismiss: { Task { await loadMyStickers() } }) {
            StickerView().environmentObject(app)
        }

        .fullScreenCover(isPresented: $showCaptureSticker) {
            StickerCamera { image in captureSticker(image) }
        }

        .chatPaneSheet(
            contained: containedInLandscapePane,
            router: landscapePresentationRouter,
            isPresented: $showPickMusic
        ) {
            ListenView(sendMode: true) { t in
                showPickMusic = false
                sendMusic(t)
            }
                .environmentObject(app)
        }

        .fullScreenCover(isPresented: $showAnnouncePage) {
            GroupAnnounceView(
                text: $announcePage,
                announcements: groupAnnouncementHistory,
                groupName: isGroup ? liveChat.name : ""
            )
        }
        .sheet(isPresented: $showChatFavorites) {
            NavigationStack {
                FavoritesView()
                    .environmentObject(app)
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .hidesTabBar()
        .sheet(isPresented: Binding(
            get: { billInfo != nil },
            set: { if !$0 { billInfo = nil } }
        )) {
            if let info = billInfo {
                BillDetailView(chat: liveChat, info: info)
            }
        }

        .fullScreenCover(isPresented: Binding(get: { pendingMedia != nil },
                                    set: { if !$0 { pendingMedia = nil } })) {
            if let p = pendingMedia {
                MediaSendSheet(payload: p) { live, original, edited in
                    let nativeCamera: Bool
                    if case .image(_, let isNativeCamera) = p {
                        nativeCamera = isNativeCamera
                    } else {
                        nativeCamera = false
                    }
                    let payload = edited.map {
                        MediaSendSheet.Payload.image($0, nativeCamera: nativeCamera)
                    } ?? p
                    pendingMedia = nil
                    sendMedia(payload, live: live, original: original)
                }
            }
        }

        .fullScreenCover(isPresented: Binding(get: { videoToPlay != nil },
                                    set: { if !$0 { videoToPlay = nil } })) {

            if let u = videoToPlay {
                VideoPlayerSheet(url: u, forwardContent: videoPayload)
                    .environmentObject(app)
            }
        }

        .fullScreenCover(item: $filePreview) { f in
            FilePreviewSheet(name: f.name, local: f.local,
                             favoriteTitle: f.favoriteTitle,
                             favoriteFrom: f.favoriteFrom,
                             transfer: f.transfer)
                .environmentObject(app)
        }
        .fullScreenCover(item: $remoteFilePreview) { f in
            RemoteFilePreviewSheet(item: f)
                .environmentObject(app)
        }
        .sheet(item: $shareFile) { f in
            ShareSheet(items: [f.local])
        }

        .sheet(isPresented: $showOaArticle) {
            NavigationStack { ArticleView(articleId: oaArticleId).environmentObject(app) }
        }

        .chatPaneSheet(
            contained: containedInLandscapePane,
            router: landscapePresentationRouter,
            isPresented: $showFile
        ) {
            AnyFilePicker(
                onPick: { urls in
                    showFile = false
                    sendFiles(urls)
                },
                onCancel: { showFile = false }
            )
        }

        .chatPaneSheet(
            contained: containedInLandscapePane,
            router: landscapePresentationRouter,
            isPresented: $showMyFiles
        ) {
            MyFilesPickerView(onPick: { f in
                                  showMyFiles = false
                                  sendExistingFile(f)
                              },
                              onSystemPicker: {
                                  showMyFiles = false
                                  DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                                      showFile = true
                                  }
                              })
                .environmentObject(app)
        }
        .sheet(
            isPresented: $showMentionDrawer,
            onDismiss: {
                mentionQuery = ""
                scheduleMentionSearch("")
            }
        ) {
            MentionDrawerSheet(
                members: mentionMembers,
                query: $mentionQuery,
                canAtAll: chat.ownerId == myId,
                loading: mentionMembersLoading,
                hasMore: mentionMembersHasMore,
                title: { mentionName($0) },
                onQueryChange: { scheduleMentionSearch($0) },
                onLoadMore: { loadMoreMentionMembers() },
                onPick: { pickMention($0) },
                onPickAll: { pickMentionAll() }
            )
        }
    }

    var body: some View {
        AnyView(chatDetailCovers)
        .overlay {
            if fireworkAtmosphereActive {
                FireworkAtmosphereOverlay(
                    pulse: fireworkAtmospherePulse,
                    active: fireworkAtmosphereActive,
                    duration: effectAtmosphereDuration
                )
                .transition(.opacity)
            }
        }
        .overlay {
            ZStack {
                if let playback = patStarlightPlayback {
                    PatStarlightOverlay(playback: playback) { finished in
                        guard patStarlightPlayback?.id == finished else { return }
                        patStarlightPlayback = nil
                    }
                    .transition(.opacity)
                }
                if let playback = stickerEffectPlayback {
                    StickerEffectOverlay(
                        playback: playback,
                        onAtmosphere: { pulse in
                            guard stickerEffectPlayback?.id
                                == playback.id else {
                                return
                            }
                            fireworkAtmospherePulse = pulse
                        }
                    ) { finished in
                        guard stickerEffectPlayback?.id == finished else { return }
                        if stickerEffectPlayback?.bubbleFrame != nil {
                            restoreBubbleSendEffectSource()
                        }
                        stickerEffectPlayback = nil
                        withAnimation(
                            reduceMotion
                                ? nil
                                : .easeOut(duration: 0.62)
                        ) {
                            fireworkAtmosphereActive = false
                        }
                        DispatchQueue.main.asyncAfter(
                            deadline: .now() + 0.68
                        ) {
                            if !fireworkAtmosphereActive {
                                fireworkAtmospherePulse = nil
                            }
                        }
                    }
                    .allowsHitTesting(false)
                }
                sendEffectPlaybackLayer
                if showFullComposer {
                    FullScreenComposerView(
                        text: $input,
                        bridge: composerBridge,
                        tint: Color(hex: 0x2F7FD8),
                        morphNamespace: composerMorph,
                        onClose: { finishFullComposer(sendAfter: false) },
                        onSend: { finishFullComposer(sendAfter: true) }
                    )
                    .zIndex(3)
                }
                sendEffectPickerLayer
            }
        }
        .task(id: chat.id) {
            HitchWatch.shared.start("聊天页")
            ChatThemeStore.shared.activate(chat.id)
            app.markChatReadLocally(chat.id)
            loadDeletedMessageIds()
            await loadOutbox()
            reconcileFileTransferOutbox()
            quietOfflineOutboxFailures()
            await load(initial: true)
            await refreshReceipts()
            historySyncTask?.cancel()
            if shouldLoadCompleteGroupHistory {
                historySyncTask = Task { @MainActor in
                    await loadAllGroupHistory()
                }
            }
            await loadGroupSenderProfilesIfNeeded()
            await refreshPeerRelation()
            await flushOutbox()
            await API.shared.markRead(chatId: chat.id)
            app.markChatReadLocally(chat.id)

            LocalNotify.clearChat(chat.id)
            await app.loadChats()
            await loadMyStickers()

            await StickerCatalog.shared.loadIfNeeded()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 60_000_000_000)
                if Task.isCancelled { break }
                if !Realtime.shared.connected {
                    await load(initial: false)
                    await flushOutbox()
                }

                if needBurnSweep {
                    let gone = await API.shared.burnSweep(chatId: chat.id)
                    if !gone.isEmpty { burnAway(gone) }
                }
            }
        }
        .task(id: "plus-panel-\(chat.id)") {
            await refreshPlusPanelConfig()
        }
        .task(id: "message-turbulence-\(chat.id)") {
            await runMessageTurbulenceIfNeeded()
        }
        .onDisappear {
            if onFloatingBack == nil {
                PushCenter.setChatDetailLandscape(
                    landscapeRequesterID,
                    enabled: false
                )
            }
            if pendingVoiceURL != nil { discardPendingVoice() }
        }

        .task(id: backgroundPath) {
            await refreshBackgroundLuminance()
        }

        .task(id: chat.id) {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                if Task.isCancelled { break }
                guard hasBurnMsg else { continue }
                let gone = await API.shared.burnSweep(chatId: chat.id)
                if !gone.isEmpty { burnAway(gone) }
            }
        }

        .onChange(of: chatOffline) { off in
            if off {
                quietOfflineOutboxFailures()
            } else {
                Task { await flushOutbox() }
            }
        }
        .onReceive(Realtime.shared.$event) { ev in
            guard ev.tick > 0, ev.chatId == chat.id else { return }
            handleRealtimeEvent(ev)
        }

        .onChange(of: messages) { _ in
            rememberSenderAvatars(messages)
            schedulePersist()
        }
        .onChange(of: chatTheme.version) { _ in
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                frameCaptureTick &+= 1
            }
        }
        .onAppear {
            InteractionKernel.shared.complete(page: "chat", id: chat.id)
            dismissedAnnouncementSignature = UserDefaults.standard.string(
                forKey: groupAnnouncementDismissKey
            ) ?? ""
            Realtime.shared.setChatDetailEventHandler(chatId: chat.id) { event in
                handleRealtimeEvent(event)
            }
        }
        .onChange(of: groupAnnouncementDocument) { document in
            if document.isEmpty {
                UserDefaults.standard.removeObject(
                    forKey: groupAnnouncementDismissKey
                )
                dismissedAnnouncementSignature = ""
                announceCollapsed = false
            } else if groupAnnouncementSignature
                        != dismissedAnnouncementSignature {
                announceCollapsed = false
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .chrisStickersChanged)) { _ in
            Task { await loadMyStickers() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .chrisUIPrefsChanged)) { _ in
            chatTypographyRevision &+= 1
        }
        .onChange(of: pendingMediaProgress) { progressMap in
            let center = FileTransferCenter.shared
            for (id, value) in progressMap {
                center.updateProgress(id, value: value)
                syncFilePreviewTransfer(id: id, progress: value)
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .chrisFileTransferCommand)
        ) { note in
            handleFileTransferCommand(note)
        }
        .onChange(of: realtime.connected) { connected in
            if connected {
                Task {
                    await load(initial: false)
                    await refreshReceipts()
                }
            }
        }

        .onDisappear {
            Realtime.shared.clearChatDetailEventHandler(chatId: chat.id)
            if dismissDragActive {
                dismissDragActive = false
                ScrollGate.shared.setScrolling(false)
            }
            historySyncTask?.cancel()
            historySyncTask = nil
            persistTask?.cancel()
            persistTask = nil
            draftSaveTask?.cancel()
            draftSaveTask = nil
            ChatDraftStore.shared.set(input, for: chat.id)
            settleTask?.cancel()
            settleTask = nil
            chatJumpHideTask?.cancel()
            chatJumpHideTask = nil
            initialScrollTask?.cancel()
            initialScrollTask = nil
            pinTask?.cancel()
            pinTask = nil
            patAnimationTask?.cancel()
            patAnimationTask = nil
            announcementPulseTask?.cancel()
            announcementPulseTask = nil
            let snapshot = messages
            app.rememberChatPageMessages(chat.id, snapshot)
            let outboxSnapshot = outbox
            let outboxChatId = chat.id
            Self.outboxPersistenceQueue.async {
                LocalPersistence.saveOutbox(
                    outboxChatId,
                    outboxSnapshot
                )
            }
            let clearVersion = LocalStore.clearVersion(chat.id)
            Task.detached(priority: .utility) {
                LocalStore.saveChat(
                    chat.id,
                    snapshot,
                    expectedClearVersion: clearVersion
                )
            }
            let latest = messages.last
            Task { @MainActor in
                await app.loadChats()
                app.ensureChatVisible(chat, latest: latest)
            }
        }
        .environment(\.colorScheme, scheme)
        .deviceLandscapeBackDock(
            tab: deviceNavigationTab,
            enabled: !containedInLandscapePane
                && landscapeUsesSideReturn
                && navBackAction != nil,
            signature: navBackAction == nil ? "none" : "ready",
            action: { navBackAction?() }
        )
    }

    @ViewBuilder
    private var conversationSurface: some View {
        nativeMessageList
    }

    private func updateChatHeaderBlurProgress(
        _ offset: CGFloat
    ) {
        let inset = max(
            0,
            ChatScrollHandle.shared.scroll?
                .adjustedContentInset.top ?? 0
        )
        let distance = max(0, offset + inset)
        let fadeDistance = max(
            56,
            min(96, chatHeaderOverlayHeight)
        )
        let linear = min(1, max(0, distance / fadeDistance))
        let eased = linear * linear * (3 - 2 * linear)
        if abs(chatHeaderBlurProgress - eased) > 0.004 {
            chatHeaderBlurProgress = eased
        }
    }

    /* Small conversations do not need the history prefetch/pinning kernel. On
       content that is only slightly taller (or shorter) than the viewport, the
       bottom offset can clamp repeatedly while content-size observers try to
       pin it again. A light ScrollView keeps the same message rows without that
       feedback path. */
    private var nativeMessageList: some View {
        NativeChatTimeline(
            items: nativeGroupItems,
            controller: nativeMessageController,
            dark: scheme == .dark,
            reservedTopInset: chatHeaderOverlayHeight,
            reservedBottomInset: chatComposerOverlayHeight,
            onScrollViewReady: { scrollView in
                ChatScrollHandle.shared.scroll = scrollView
            },
            onScrollStateChange: { scrolling in
                if chatListScrolling != scrolling {
                    chatListScrolling = scrolling
                }
                if scrolling {
                    unreadPresentation.beginReading()
                    if actionMessage != nil {
                        actionMessage = nil
                        actionPreviewImage = nil
                    }
                    if translationRequest != nil {
                        translationRequest = nil
                    }
                    deferredAutomaticTailPin = false
                    if atBottom { atBottom = false }
                    if wasAtBottom { wasAtBottom = false }
                    if initialOpenSettling { initialOpenSettling = false }
                    if !initialScrollReady {
                        initialScrollTask?.cancel()
                        initialScrollTask = nil
                        initialScrollReady = true
                        allowSettledBottom = false
                    }
                    ScrollGate.shared.setScrolling(true)
                    if followOwnSendUntil != .distantPast {
                        followOwnSendUntil = .distantPast
                    }
                } else {
                    if let gap = ChatScrollHandle.shared.gap {
                        let next = gap <= 4 && !hasNewer
                        if atBottom != next { atBottom = next }
                        if wasAtBottom != next { wasAtBottom = next }
                        if next, unreadPresentation.hasUserScrolled {
                            clearVisibleUnreadProgress()
                        }
                    }
                    ScrollGate.shared.setScrolling(false)
                    if atBottomNow && !hasNewer {
                        hideChatJumpCapsule()
                        chatJumpScrollHintShown = false
                    } else if unreadPresentation.hasUserScrolled,
                              !chatJumpScrollHintShown {
                        chatJumpScrollHintShown = true
                        revealChatJumpCapsule(
                            hideAfter: 2_200_000_000
                        )
                    }
                    frameCaptureTick &+= 1
                }
            },
            onScrollOffset: { offset in
                updateChatHeaderBlurProgress(offset)
            },
            onVisibleRange: { firstID, lastID in
                trackVisibleUnreadProgress(firstID: firstID, lastID: lastID)
                preheatChatRows(firstID: firstID, lastID: lastID)
            },
            onApproachingStart: { autoLoadOlder() },
            onApproachingEnd: { autoLoadNewer() },
            onSizeChange: {
                if let scroll = ChatScrollHandle.shared.scroll {
                    updateChatHeaderBlurProgress(
                        scroll.contentOffset.y
                    )
                }
                let compensated = ChatScrollHandle.shared.compensatePendingPrepend()
                if initialOpenSettling {
                    return
                }
                if !initialScrollReady {
                    // NativeStaticList performs its first bottom placement in
                    // the same layout transaction before pixels are presented.
                    return
                }
                guard atBottomNow, !holdScroll else { return }
                if ChatScrollHandle.shared.moving { return }
                if Date() < followOwnSendUntil { return }
                deferredAutomaticTailPin = false
                ChatScrollDiag.shared.note("内容变高 → 原生消息列表贴底")
                nativeMessageController.scrollToBottom(
                    animated: shouldAnimateAutomaticBottomScroll
                )
            },
            hasNewer: hasNewer,
            initiallyPinnedToBottom: true,
            desiredPageSize: chatHistoryPageSize,
            prefetchRows: 40,
            signature: nativeGroupSignature,
            prependDetector: { oldItems, nextItems in
                let oldMessageIDs = Set(oldItems.compactMap { item -> String? in
                    guard case .message(let message) = item.kind else { return nil }
                    return message.id
                })
                guard let firstKept = nextItems.first(where: {
                    oldMessageIDs.contains($0.id)
                }) else { return false }
                return nextItems.prefix(while: { $0.id != firstKept.id }).contains {
                    guard case .message(let message) = $0.kind else { return false }
                    return !oldMessageIDs.contains(message.id)
                }
            },
            nativeCellRegistration: { collection in
                collection.register(
                    NativeChatBubbleCell.self,
                    forCellWithReuseIdentifier: NativeChatBubbleCell.reuseIdentifier
                )
            },
            nativeCell: { [self] collection, indexPath, item in
                self.nativeChatCell(collection, indexPath: indexPath, item: item)
            },
            nativeSize: { [self] item, width in
                let model = self.nativeDisplayBubbleModel(item)
                return NativeChatBubbleCell.size(for: model, width: width)
            },
            dragInteractionEnabled: selectMode,
            dragSelectionItemIDs: { [self] id in
                guard selectMode else { return [] }
                guard let hit = messages.first(where: {
                    nativeMessageItemID($0) == id || $0.id == id
                }) else { return [] }
                var ids = messages
                    .filter { selected.contains($0.id) }
                    .map(\.id)
                if !ids.contains(hit.id) { ids.append(hit.id) }
                return ids
            },
            onDragStateChange: { active in
                if messageDragActive != active {
                    messageDragActive = active
                }
                if !active, messageDropTargeted {
                    messageDropTargeted = false
                }
            }
        )
        .onChange(of: messageTailRevision) { _ in
            if isJumpingToSearchResult { return }
            seedUnreadMessageIDsIfNeeded()
            backfillVoiceText()
            prefetchRecentChatMedia()
            if initialOpenSettling {
                if atBottomNow { deferredAutomaticTailPin = true }
                return
            }
            if !initialScrollReady {
                if !loading { settleInitialNativeScroll() }
                if atBottomNow { deferredAutomaticTailPin = true }
                return
            }
            guard !holdScroll else { return }
            if Date() < followOwnSendUntil { return }
            guard atBottomNow else { return }
            deferredAutomaticTailPin = false
            nativeMessageController.scrollToBottom(
                animated: shouldAnimateAutomaticBottomScroll
            )
            scheduleSettledBottom()
            markConversationReadSoon()
        }
        .onChange(of: loading) { value in
            if value {
                allowSettledBottom = false
            } else {
                if !initialScrollReady {
                    initialOpenSettling = true
                    settleInitialNativeScroll()
                }
                allowSettledBottom = true
            }
        }
        .onChange(of: hasNewer) { newer in
            guard newer else { return }
            atBottom = false
            wasAtBottom = false
        }
        .onChange(of: scrollTick) { _ in
            atBottom = true
            wasAtBottom = true
            nativeMessageController.scrollToBottom(animated: true)
            markConversationReadSoon()
        }
        .onChange(of: pinTick) { _ in
            nativeMessageController.scrollToBottom(animated: false)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notice in
            ChatScrollDiag.shared.note("键盘位置变了")
            updateChatKeyboardFrame(notice)
            followKeyboardBottom(notice)
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: UIResponder.keyboardWillHideNotification
            )
        ) { _ in
            chatKeyboardFrame = nil
            updateChatComposerKeyboardLift()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            if atBottomNow { nativeMessageController.scrollToBottom(animated: false) }
        }
        .onAppear {
            if onFloatingBack == nil {
                PushCenter.setChatDetailLandscape(
                    landscapeRequesterID,
                    enabled: true
                )
            }
            seedUnreadMessageIDsIfNeeded()
            if let target = ChatSearchJump.consume(chatId: chat.id) {
                handleSearchJump(target)
            }
            backfillVoiceText()
            wasAtBottom = true
            atBottom = true
            if initialCacheReady || !loading {
                initialOpenSettling = true
                settleInitialNativeScroll()
            } else {
                initialScrollReady = false
            }
        }
        .onChange(of: initialCacheReady) { ready in
            if ready {
                seedUnreadMessageIDsIfNeeded()
                initialOpenSettling = true
                settleInitialNativeScroll()
                allowSettledBottom = true
            }
        }
        .onDrop(
            of: [UTType.image],
            isTargeted: $photoDropTargeted
        ) { providers in
            guard containedInLandscapePane else { return false }
            acceptDroppedPhotos(providers)
            return true
        }
        .overlay {
            if photoDropTargeted {
                photoDropTargetPreview
                    .transition(
                        .scale(scale: 0.94)
                            .combined(with: .opacity)
                    )
            }
        }
        .animation(
            reduceMotion
                ? nil
                : .interactiveSpring(
                    response: 0.30,
                    dampingFraction: 0.84,
                    blendDuration: 0.04
                ),
            value: photoDropTargeted
        )
    }

    private var photoDropTargetPreview: some View {
        VStack(spacing: 10) {
            Image(systemName: "photo.stack.fill")
                .font(.system(size: 29, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color(uiColor: .systemBlue))

            Text(Tr("松开照片，加入输入框"))
                .font(systemTextFont(
                    15.5,
                    .semibold,
                    relativeTo: .headline
                ))
                .foregroundStyle(C.label)

            Text(Tr("可一次拖入多张，最多 9 张"))
                .font(systemTextFont(
                    12.5,
                    .regular,
                    relativeTo: .footnote
                ))
                .foregroundStyle(C.subLabel)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 22)
        .background {
            NativeUltraThinFrostedSurface(
                shape: AnyShape(
                    RoundedRectangle(
                        cornerRadius: 26,
                        style: .continuous
                    )
                ),
                showsEdge: true
            )
        }
        .overlay {
            RoundedRectangle(
                cornerRadius: 26,
                style: .continuous
            )
            .stroke(
                Color(uiColor: .systemBlue).opacity(0.34),
                lineWidth: 1
            )
        }
        .shadow(
            color: Color.black.opacity(0.14),
            radius: 22,
            y: 10
        )
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
    }

    private func acceptDroppedPhotos(
        _ providers: [NSItemProvider]
    ) {
        let imageProviders = providers.filter {
            $0.canLoadObject(ofClass: UIImage.self)
                || $0.hasItemConformingToTypeIdentifier(
                    UTType.image.identifier
                )
        }
        guard !imageProviders.isEmpty else {
            app.show(Tr("没有读到可拖入的照片"))
            return
        }
        let group = DispatchGroup()
        let lock = NSLock()
        var loaded: [(Int, UIImage)] = []
        for (index, provider) in imageProviders.enumerated() {
            group.enter()
            let finish: (UIImage?) -> Void = { image in
                if let image {
                    lock.lock()
                    loaded.append((index, image))
                    lock.unlock()
                }
                group.leave()
            }
            if provider.canLoadObject(ofClass: UIImage.self) {
                provider.loadObject(ofClass: UIImage.self) {
                    object, _ in
                    finish(object as? UIImage)
                }
            } else {
                provider.loadDataRepresentation(
                    forTypeIdentifier: UTType.image.identifier
                ) { data, _ in
                    finish(data.flatMap(UIImage.init(data:)))
                }
            }
        }
        group.notify(queue: .main) {
            lock.lock()
            let ordered = loaded
                .sorted { $0.0 < $1.0 }
                .map { $0.1 }
            lock.unlock()
            guard !ordered.isEmpty else {
                SystemHaptics.error()
                app.show(Tr("这些照片没有读取成功，请再试一次"))
                return
            }
            SystemHaptics.medium()
            stageDraftImages(ordered)
        }
    }

    private var nativeGroupItems: [NativeGroupItem] {
        var items: [NativeGroupItem] = []
        for message in messages {
            items.append(NativeGroupItem(id: nativeMessageItemID(message),
                                         kind: .message(message),
                                         layoutRevision: nativeMessageLayoutRevision(
                                            message
                                         )))
        }
        let confirmedClientIds = Set(
            messages.compactMap { localOutgoingClientId(for: $0) }
        )
        for pending in outbox where !confirmedClientIds.contains(pending.id) {
            items.append(NativeGroupItem(id: nativePendingItemID(pending.id),
                                         kind: .outbox(pending),
                                         layoutRevision: "gap:\(pendingGapAfter(pending))"))
        }
        if !sendingMedia.isEmpty {
            items.append(NativeGroupItem(id: "native-sending-video", kind: .sendingVideo))
        }
        if sendingFileProgress != nil && !sendingFileName.isEmpty {
            items.append(NativeGroupItem(id: "native-sending-file", kind: .sendingFile))
        }
        let hasOptimisticTail = !outbox.isEmpty
            || !sendingMedia.isEmpty
            || (sendingFileProgress != nil && !sendingFileName.isEmpty)
        if !hasNewer || hasOptimisticTail {
            items.append(NativeGroupItem(id: "__bottom", kind: .bottom))
            items.append(NativeGroupItem(id: "native-spacer", kind: .spacer))
        }
        return items
    }

    /// A bounded history reconciliation can replace the last row without
    /// changing the total row count. Observe the tail identity as well so a
    /// same-sized sliding window still follows the new message.
    private var messageTailRevision: String {
        "\(messages.count)|\(messages.last?.id ?? "")"
    }

    /// Row height includes the gap to the following message, while a group
    /// sender label depends on the previous message. Carry both derivations
    /// into item equality so a neighbour merge cannot leave a stale row
    /// signature until the next full screen entry.
    private func nativeMessageLayoutRevision(_ message: Message) -> String {
        "gap:\(gapAfter(message))|runStart:\(isRunStart(message) ? 1 : 0)"
    }

    private func nativePendingItemID(_ clientId: String) -> String {
        "native-outgoing:" + clientId
    }

    private func nativeMessageItemID(_ message: Message) -> String {
        if let clientId = localOutgoingClientId(for: message) {
            return nativePendingItemID(clientId)
        }
        return message.id
    }

    private func normalizedClientId(_ message: Message) -> String {
        (message.clientId ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// A persisted `clientId` belongs to a send attempt, not to an author.
    /// Only local outbox rows and confirmed messages authored by this account
    /// may use it to keep the pending-to-confirmed row identity stable.
    private func localOutgoingClientId(for message: Message) -> String? {
        guard mineFor(message) else { return nil }
        let clientId = normalizedClientId(message)
        return clientId.isEmpty ? nil : clientId
    }

    private func nativeGroupSignature(_ item: NativeGroupItem) -> String {
        switch item.kind {
        case .message(let message):
            let runStart = isRunStart(message)
            let senderName = isGroup && message.senderId != myId
                ? (runStart ? displayName(message) : "")
                : ""
            return [
                "message",
                nativeMessageSignature(message),
                asrCache[message.id] ?? "",
                "reaction:\(messageReactions[message.id] ?? "")",
                selectMode ? "selection-mode" : "",
                senderName,
                senderAvatarFor(message),
                deliveryState(for: message).accessibilityText,
                voicePlayingID == message.id ? "voice-playing" : "",
                backgroundPath,
                ChatTheme.preset.rawValue,
                Lang.code,
                "gap:\(gapAfter(message))",
                runStart ? "run-start" : "run-continued",
                "font:\(AppFontPrefs.family):\(Int((AppFontPrefs.scale * 100).rounded())):\(chatTypographyRevision)",
                senderNameUsesLightInk ? "system-light" : "system-dark",
                usesPlainDefaultChatChrome ? "plain" : "styled"
            ].joined(separator: "|")
        case .outbox(let pending):
            // `sending` flips from false to true immediately after the bubble
            // is inserted. It is not a visual state, so it must not invalidate
            // or remeasure the row during the send animation.
            return [
                "outbox",
                pending.id,
                pending.kind,
                pending.content,
                pending.failed ? "failed" : "ok",
                pending.failureReason ?? "",
                "gap:\(pendingGapAfter(pending))",
                chatOffline ? "offline" : "online",
                ChatTheme.preset.rawValue,
                senderNameUsesLightInk ? "system-light" : "system-dark",
                "font:\(AppFontPrefs.family):\(Int((AppFontPrefs.scale * 100).rounded())):\(chatTypographyRevision)"
            ].joined(separator: "|")
        case .sendingVideo:
            return "sending-video:\(sendProgress):\(sendingPreviews.count):\(sendingPreview != nil):\(sendingIsLivePhoto):\(sendingVideoURL?.lastPathComponent ?? "")"
        case .sendingFile:
            return "sending-file:\(sendingFileName):\(sendingFileBytes)"
        case .bottom:
            return "bottom"
        case .spacer:
            return "spacer:\(chatComposerOverlayHeight)"
        }
    }

    /// Avoid Mirror/reflection while still covering every persisted message
    /// field that can affect the rendered row. This runs for every visible
    /// row during list reconciliation, so it must stay allocation-light.
    private func nativeMessageSignature(_ message: Message) -> String {
        let quote = message.quote
        let call = message.call
        let mentions = message.mentions ?? []
        var quoteParts: [String] = []
        quoteParts.reserveCapacity(9)
        quoteParts.append(quote?.id ?? "")
        quoteParts.append(quote?.who ?? "")
        quoteParts.append(quote?.text ?? "")
        quoteParts.append(quote?.kind ?? "")
        quoteParts.append(quote?.thumb ?? "")
        quoteParts.append(quote?.image ?? "")
        quoteParts.append(quote?.cover ?? "")
        quoteParts.append(quote?.content ?? "")
        quoteParts.append(quote?.preview ?? "")
        let quoteSignature = quoteParts.joined(separator: "\u{1E}")

        var callParts: [String] = []
        callParts.reserveCapacity(5)
        callParts.append(call?.media ?? "")
        callParts.append(call?.state ?? "")
        callParts.append(String(call?.secs ?? 0))
        callParts.append(call?.from ?? "")
        callParts.append(call?.to ?? "")
        let callSignature = callParts.joined(separator: "\u{1E}")

        var parts: [String] = []
        parts.reserveCapacity(21)
        parts.append(message.id)
        parts.append(message.clientId ?? "")
        parts.append(message.chatId ?? "")
        parts.append(String(message.seq ?? 0))
        parts.append(message.senderId ?? "")
        parts.append(message.kind ?? "")
        parts.append(message.content ?? "")
        parts.append(message.createdAt ?? "")
        parts.append(message.recalled == true ? "1" : "0")
        parts.append(quoteSignature)
        parts.append(message.burn == true ? "1" : "0")
        parts.append(message.burnAt ?? "")
        parts.append(message.senderName ?? "")
        parts.append(message.senderAvatar ?? "")
        parts.append(callSignature)
        parts.append(String(mentions.count))
        parts.append(mentions.joined(separator: "\u{1E}"))
        parts.append(message.mentionAll == true ? "1" : "0")
        parts.append(String(message.imgW ?? 0))
        parts.append(String(message.imgH ?? 0))
        return parts.joined(separator: "\u{1F}")
    }

    private func nativeDisplayBubbleModel(
        _ item: NativeGroupItem
    ) -> NativeChatBubbleModel {
        var model = nativeBubbleModel(item)
        model.usesLightSystemInk = senderNameUsesLightInk
        model.usesWallpaperBackdrop = !usesPlainDefaultChatChrome
        return model
    }

    private func nativeChatCell(
        _ collectionView: UICollectionView,
        indexPath: IndexPath,
        item: NativeGroupItem
    ) -> UICollectionViewCell? {
        guard let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: NativeChatBubbleCell.reuseIdentifier,
            for: indexPath
        ) as? NativeChatBubbleCell else { return nil }
        let model = nativeDisplayBubbleModel(item)
        cell.configure(
            model,
            dark: scheme == .dark,
            onTap: { [self] id in
                if let message = messages.first(where: { $0.id == id }) {
                    handleNativeMessageTap(message)
                } else if let pending = outbox.first(where: {
                    $0.id == id
                }) {
                    if pending.failed {
                        Task { await flushOutbox() }
                    } else if pending.kind == "handwriting",
                              let payload = HandwritingMessagePayload(
                                  json: pending.content
                              ) {
                        handwritingReplayItem = HandwritingReplayItem(
                            id: pending.id,
                            payload: payload
                        )
                    } else if let media = PendingMediaPayload(
                        json: pending.content
                    ), media.kind == "file", let path = media.paths.first,
                       FileManager.default.fileExists(atPath: path) {
                        let name = media.fileName.isEmpty
                            ? URL(fileURLWithPath: path).lastPathComponent
                            : media.fileName
                        filePreview = FilePreviewData(
                            name: name,
                            local: URL(fileURLWithPath: path),
                            favoriteTitle: liveChat.name,
                            favoriteFrom: "聊天文件",
                            transfer: previewTransferState(
                                id: pending.id,
                                name: name,
                                bytes: media.byteCount,
                                progress: pendingMediaProgress[pending.id]
                                    ?? 0.02
                            )
                        )
                    } else if let media = PendingMediaPayload(
                        json: pending.content
                    ), media.kind == "image" || media.kind == "images" {
                        let paths = media.paths.filter { !$0.isEmpty }
                        if !paths.isEmpty {
                            openAlbum(paths, startIndex: 0)
                        }
                    }
                }
            },
            onLongPress: { [self] id, _, preview in
                if let message = messages.first(where: { $0.id == id }) {
                    if message.kindName == "livephoto",
                       let item = livePhotoViewerItem(
                           for: message,
                           autoPlay: true
                       ) {
                        UIImpactFeedbackGenerator(
                            style: .medium
                        ).impactOccurred(intensity: 0.72)
                        livePhotoViewer = item
                        return
                    }
                    openActions(
                        message,
                        previewImage: preview
                    )
                } else if let pending = outbox.first(where: { $0.id == id }),
                          pending.failed {
                    discardFailedPending(pending)
                }
            },
            onAvatarTap: { [self] id in
                openAvatar(id)
            },
            onAvatarDoubleTap: { [self] id in
                pat(id, anchorMessageID: item.id)
            },
            onOpenURL: { [self] url in
                web = WebURL(url: url)
            },
            onOpenQuote: { [self] quote in
                quoteInspect = quoteInspectItem(for: quote)
            },
            onSwipeReply: { [self] id in
                if let message = messages.first(where: { $0.id == id }) {
                    quote = message
                }
            },
            onDoubleTap: { [self] id in
                if let message = messages.first(where: { $0.id == id }) {
                    if !openFullScreenText(message) {
                        toggleReaction(message)
                    }
                } else if let pending = outbox.first(where: {
                    $0.id == id
                }), pending.kind == "text" {
                    presentFullScreenText(pending.content)
                }
            }
        )
        return cell
    }

    private func handleNativeMessageTap(_ message: Message) {
        if selectMode {
            toggleSelect(message)
            return
        }
        if message.isCallRecord {
            redialAsk = message
            return
        }
        if let snapshot = ChatRecordSnapshot.compatible(
            kind: message.kindName,
            content: message.body
        ) {
            chatRecordPreview = snapshot
            return
        }
        let object = nativePayload(message.body)
        switch message.kindName {
        case "image":
            openImage(message.imagePath)
        case "handwriting":
            if let payload = HandwritingMessagePayload(
                json: message.body
            ) {
                handwritingReplayItem = HandwritingReplayItem(
                    id: message.id,
                    payload: payload
                )
            }
        case "images":
            let paths = (object["paths"] as? [String]) ?? []
            if !paths.isEmpty {
                openAlbum(paths, startIndex: 0)
            } else if !message.imagePath.isEmpty {
                openAlbum([message.imagePath], startIndex: 0)
            }
        case "video":
            let raw = (object["url"] as? String) ?? ""
            if let url = nativePlayableVideoURL(raw) {
                videoToPlay = url
            }
            videoPayload = message.body
        case "livephoto":
            if let item = livePhotoViewerItem(
                for: message,
                autoPlay: false
            ) {
                livePhotoViewer = item
            }
        case "file":
            openFile(message.body)
        case "audio":
            let sources = VoiceAssetResolver.playbackURLs(for: message.body)
            if sources.isEmpty {
                app.show(Tr("这条语音找不到了"))
            } else {
                VoicePlayer.shared.toggle(id: message.id, urls: sources)
            }
        case "link":
            if let url = linkMessageURL(message) {
                web = WebURL(url: url)
            }
        case "location":
            if let point = LocationPoint.parse(message.body) {
                openLocation = point
            }
        case "transfer":
            if let info = TransferInfo(json: message.body) {
                billInfo = info
            }
        case "redpacket":
            if let info = RedPacketInfo(json: message.body) {
                tapRedPacket(info)
            }
        case "card":
            if let invite = GroupInviteCardInfo(json: message.body) {
                groupInviteCard = invite
            } else if let info = UserCardInfo(json: message.body) {
                openCardUser(info.userId)
            }
        case "music":
            if let info = MusicCardInfo(json: message.body) {
                MusicPlayer.shared.play(info.asTrack)
                MusicSheet.shared.open(info.asTrack)
            }
        case "mall":
            if let info = MallCardInfo(json: message.body) {
                MallSheet.shared.open(info.asProduct)
            }
        case "miniapp":
            if let info = MiniAppShare(json: message.body) {
                app.launchMiniApp(info.asApp, returningTo: chat)
            }
        case "announce":
            announcePage = message.body
            showAnnouncePage = true
        case "oa":
            if let id = object["articleId"] as? String, !id.isEmpty {
                oaArticleId = id
                showOaArticle = true
            }
        case "sysnotice":
            if let info = SysNoticeInfo(json: message.body) {
                announcePage = info.fullText
                showAnnouncePage = true
            }
        default:
            if let url = linkMessageURL(message) {
                web = WebURL(url: url)
            } else {
                openActions(message)
            }
        }
    }

    private func nativePlayableVideoURL(_ raw: String) -> URL? {
        let clean = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return nil }
        let path = URL(string: clean)?.path ?? clean
        if let local = LocalStore.localURL(path),
           FileManager.default.fileExists(atPath: local.path) {
            return local
        }
        let full = clean.hasPrefix("http")
            ? clean
            : API.shared.base + clean
        return URL(string: full)
    }

    private func livePhotoViewerItem(
        for message: Message,
        autoPlay: Bool
    ) -> LivePhotoViewerItem? {
        let object = nativePayload(message.body)
        let cover = (
            (object["image"] as? String)
                ?? (object["cover"] as? String)
                ?? message.imagePath
        ).trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let video = (
            (object["video"] as? String)
                ?? (object["url"] as? String)
                ?? ""
        ).trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !cover.isEmpty || !video.isEmpty else { return nil }
        return LivePhotoViewerItem(
            coverPath: cover,
            videoPath: video,
            autoPlay: autoPlay
        )
    }

    private func nativeBubbleModel(_ item: NativeGroupItem) -> NativeChatBubbleModel {
        switch item.kind {
        case .message(let message):
            return nativeBubbleModel(message)
        case .outbox(let pending):
            return nativeOutboxModel(pending)
        case .sendingVideo:
            var model = NativeChatBubbleModel(
                id: "native-sending-video",
                senderId: myId,
                style: .media,
                mine: true,
                avatarPath: myAvatarPath,
                title: "",
                bottomGap: 12
            )
            model.image = sendingPreview
            model.imageSize = ChatMediaBubbleSizing.size(
                for: sendingPreview?.size,
                fallback: ChatMediaBubbleSizing.portraitBounds
            )
            model.livePhoto = sendingIsLivePhoto
            model.symbol = sendingIsLivePhoto
                ? "livephoto.play" : "play.fill"
            model.detail = sendingIsLivePhoto ? Tr("实况") : ""
            model.progress = sendProgress
            return model
        case .sendingFile:
            return NativeChatBubbleModel(
                id: "native-sending-file",
                senderId: myId,
                style: .file,
                mine: true,
                avatarPath: myAvatarPath,
                title: sendingFileName,
                detail: nativeByteText(sendingFileBytes),
                symbol: FileKind.look(sendingFileName).symbol,
                progress: sendingFileTransfer.progress,
                bottomGap: 12
            )
        case .bottom:
            return NativeChatBubbleModel(
                id: "__bottom",
                style: .system,
                mine: false,
                title: "",
                bottomGap: 1
            )
        case .spacer:
            return NativeChatBubbleModel(
                id: "native-spacer",
                style: .system,
                mine: false,
                title: "",
                bottomGap: chatFloatingComposerClearance
            )
        }
    }

    private static let payloadMessageKinds: Set<String> = [
        "images", "video", "audio", "file", "location", "transfer",
        "redpacket", "gift", "card", "music", "mall", "announce",
        "note", "oa", "sysnotice", "miniapp"
    ]

    private func nativeBubbleModel(_ message: Message) -> NativeChatBubbleModel {
        let mine = mineFor(message)
        let kind = message.kindName
        let sender = (isGroup && !mine) ? senderNameFor(message) : ""
        let senderLevel = mine
            ? GrowthStore.shared.shownLevel
            : (app.contact(for: message.senderId ?? "")?.qqLevel ?? 0)
        var model = NativeChatBubbleModel(
            id: message.id,
            senderId: message.senderId ?? "",
            style: .text,
            mine: mine,
            senderName: sender,
            showsSenderName: !sender.isEmpty,
            senderLevel: senderLevel,
            avatarPath: senderAvatarFor(message),
            online: senderIsOnline(message),
            timeText: showTime(for: message)
                ? nativeMessageTime(message.createdAt) : "",
            title: "",
            detail: "",
            bottomGap: gapAfter(message)
        )
        model.selected = selected.contains(message.id)
        model.selectionMode = selectMode
        model.canReply = !message.isRecalled
        model.reaction = messageReactions[message.id] ?? ""
        model.deliveryText = mine
            ? deliveryState(for: message).accessibilityText
            : ""
        model.asrBusy = asrBusy.contains(message.id)
        model.asrText = asrCache[message.id] ?? ""
        model.voicePlaying = voicePlayingID == message.id
        model.mentionedNames = message.mentions?.compactMap { id in
            app.contact(for: id)?.nickname
                ?? app.contact(for: id)?.username
                ?? (id == myId ? app.me?.nickname : nil)
        } ?? []
        model.mentionsCurrentUser = message.mentionsUser(myId)
        if let quote = message.quote {
            model.quote = nativeQuoteModel(quote)
        }

        if message.isRecalled {
            model.style = .system
            model.title = recallText(message)
            return model
        }
        if message.isCallRecord {
            model.style = .card
            model.symbol = message.isVideoCall
                ? "video.fill" : "phone.fill"
            model.title = message.callText
            model.detail = message.isBadCallRecord
                ? Tr("未接通 · 点按回拨")
                : Tr("点按回拨")
            return model
        }
        if kind == "pat" {
            model.style = .pat
            model.title = message.patText(myId: myId)
            return model
        }
        if kind == "system" {
            model.style = .system
            model.title = nativeReadableText(message.body,
                                             fallback: Tr("系统消息"))
            return model
        }

        if let snapshot = ChatRecordSnapshot.compatible(
            kind: kind,
            content: message.body
        ) {
            model.style = .card
            model.chatRecord = true
            model.chatRecordSource = snapshot.sourceName
            model.symbol = "text.bubble.fill"
            model.title = snapshot.title
            model.detail = snapshot.previewLines.joined(separator: "\n")
            model.footerTitle = Tr("聊天记录")
            model.footerSymbol = "bubble.left.and.bubble.right.fill"
            model.footerTrailing =
                "\(snapshot.records.count) " + Tr("条消息")
            return model
        }

        let trimmedBody = message.body.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        if kind == "text",
           message.quote == nil,
           XingyanEmojiArtwork.isClassic(trimmedBody) {
            model.style = .media
            model.image = XingyanEmojiArtwork.image(
                for: trimmedBody,
                size: 76
            )
            model.imagePath = ""
            model.sticker = true
            model.imageSize = CGSize(width: 76, height: 76)
            return model
        }

        let object: [String: Any] = Self.payloadMessageKinds.contains(kind)
            ? nativePayload(message.body) : [:]
        switch kind {
        case "sticker":
            model.style = .media
            model.imagePath = message.body.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            model.sticker = true
            model.imageSize = CGSize(width: 112, height: 112)
        case "handwriting":
            guard let payload = HandwritingMessagePayload(
                json: message.body
            ) else {
                model.style = .card
                model.symbol = "scribble.variable"
                model.title = Tr("手写消息")
                model.detail = Tr("笔迹暂时无法显示")
                return model
            }
            model.style = .media
            model.handwriting = payload
            model.imageSize = ChatMediaBubbleSizing.size(
                for: payload.bubbleSourceSize,
                fallback: CGSize(width: 220, height: 164)
            )
        case "image":
            model.style = .media
            let path = message.imagePath
            let pixel = message.imagePixelSize ?? ImageSizeCache.get(path)
            model.imagePath = path
            model.sticker = nativeLooksLikeSticker(path: path, pixel: pixel)
            model.imageSize = nativeMediaSize(pixel, sticker: model.sticker)
        case "images":
            let listed = (object["paths"] as? [String]) ?? []
            let fallbackPath = message.imagePath
            let paths = listed.isEmpty && !fallbackPath.isEmpty
                ? [fallbackPath] : listed
            model.style = .media
            model.imagePath = paths.first ?? ""
            model.galleryPaths = paths
            model.imageSize = paths.count > 1
                ? ChatMediaBubbleSizing.albumSize(
                    for: paths.first.flatMap { ImageSizeCache.get($0) }
                )
                : nativeMediaSize(
                    paths.isEmpty ? nil : ImageSizeCache.get(paths[0]),
                    sticker: false
                )
            model.detail = paths.count > 1 ? "\(paths.count) 张" : ""
        case "video":
            model.style = .media
            model.imagePath = (object["cover"] as? String)
                ?? (object["url"] as? String) ?? ""
            model.symbol = "play.fill"
            model.imageSize = nativeMediaSize(
                nativeSizeValue(object["w"], object["h"]),
                sticker: false
            )
            model.detail = nativeDurationText(object["seconds"])
        case "livephoto":
            model.style = .media
            model.livePhoto = true
            model.imagePath = (object["cover"] as? String)
                ?? message.imagePath
            model.symbol = "livephoto.play"
            model.imageSize = nativeMediaSize(message.imagePixelSize,
                                              sticker: false)
            model.detail = Tr("实况")
        case "audio":
            model.style = .audio
            let seconds = max(1, (object["seconds"] as? NSNumber)?.intValue ?? 1)
            model.title = "\(seconds)″"
            model.detail = asrCache[message.id] ?? ""
        case "file":
            model.style = .file
            let name = (object["name"] as? String) ?? Tr("文件")
            let bytes = (object["bytes"] as? NSNumber)?.intValue ?? 0
            model.title = name
            model.detail = nativeFileSubtitle(name: name, bytes: bytes)
            model.symbol = FileKind.look(name).symbol
            model.imagePath = (object["url"] as? String) ?? ""
        case "location":
            model.style = .card
            model.symbol = "location.fill"
            model.title = (object["name"] as? String) ?? Tr("位置")
            model.detail = (object["address"] as? String) ?? ""
            if let point = LocationPoint.parse(message.body) {
                model.latitude = point.lat
                model.longitude = point.lng
                model.title = point.title
                model.detail = point.addr
            }
        case "transfer":
            model.style = .card
            model.symbol = "arrow.left.arrow.right"
            model.title = Tr("转账")
            model.detail = nativeMoneyText(object["amount"])
        case "redpacket":
            model.style = .card
            model.symbol = "gift.fill"
            model.title = (object["title"] as? String) ?? Tr("红包")
            model.detail = (object["note"] as? String) ?? ""
        case "gift":
            model.style = .card
            model.symbol = "gift"
            model.title = (object["name"] as? String) ?? Tr("礼物")
            model.detail = (object["text"] as? String) ?? ""
        case "link":
            model.style = .card
            model.symbol = "link"
            model.title = nativeReadableText(
                message.body,
                fallback: Tr("链接")
            )
            if let url = linkMessageURL(message) {
                model.title = nativeWebTitle(url)
                model.detail = url.host ?? url.absoluteString
                model.linkURL = url.absoluteString
            }
        case "card":
            model.style = .card
            if let invite = GroupInviteCardInfo(json: message.body) {
                let inviteMembers = invite.memberIds.isEmpty
                    ? (chat.memberIds ?? []) : invite.memberIds
                let previewMembers = Array(
                    inviteMembers.prefix(
                        GroupMosaicGeometry.previewMemberLimit
                    )
                )
                let inviter = app.contact(for: invite.inviterId)
                model.groupInvite = invite
                model.groupInviteId = invite.groupId
                model.groupInviteAvatarPath = invite.displayAvatar
                model.groupInviteMemberIds = previewMembers
                model.groupInviteMemberPaths = previewMembers.map {
                    app.contact(for: $0)?.avatarPath ?? ""
                }
                model.groupInviteMemberCount = max(
                    invite.memberCount,
                    inviteMembers.count
                )
                model.groupInviteInviterAvatarPath =
                    inviter?.avatarPath ?? ""
                let explicitInviter = invite.inviterName
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                model.groupInviteInviterName = explicitInviter.isEmpty
                    ? (inviter?.name ?? "")
                    : explicitInviter
                model.symbol = "person.3.fill"
                model.title = invite.groupName
                model.detail = invite.inviterLine
                model.footerTitle = Tr("群聊邀请")
                model.footerSymbol = "person.2.fill"
                model.footerTrailing = Tr("加入群聊")
            } else {
                let info = UserCardInfo(json: message.body)
                let userId = info?.userId
                    ?? (object["userId"] as? String)
                    ?? (object["id"] as? String)
                    ?? ""
                let contact = app.contact(for: userId)
                let name = (info?.name ?? "").trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                let username = (info?.username ?? "").trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                let rawAvatar = (info?.avatar ?? "").trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                model.isUserCard = true
                model.cardAvatarPath = rawAvatar.isEmpty
                    ? (contact?.avatarPath ?? "")
                    : rawAvatar
                model.symbol = "person.text.rectangle"
                model.title = name.isEmpty
                    ? (contact?.name ?? Tr("名片"))
                    : name
                model.detail = username.isEmpty ? userId : username
                model.footerTitle = Tr("查看名片")
                model.footerSymbol = "person.text.rectangle"
            }
        case "music":
            model.style = .card
            model.symbol = "music.note"
            model.title = (object["title"] as? String) ?? Tr("音乐")
            model.detail = (object["artist"] as? String) ?? ""
        case "mall":
            model.style = .card
            model.symbol = "bag.fill"
            model.title = (object["title"] as? String)
                ?? (object["name"] as? String) ?? Tr("商品")
            let price = nativeMoneyText(object["price"])
            let shop = (object["shop"] as? String) ?? ""
            model.detail = [price, shop].filter { !$0.isEmpty }.joined(separator: " · ")
            model.imagePath = (object["img"] as? String)
                ?? (object["cover"] as? String) ?? ""
            model.footerTitle = DDStore.shared.mallName
            model.footerSymbol = "bag.fill"
            model.footerTrailing = Tr("打开")
        case "chat_record":
            model.style = .card
            model.chatRecord = true
            model.symbol = "text.bubble.fill"
            if let snapshot = ChatRecordSnapshot(json: message.body) {
                model.chatRecordSource = snapshot.sourceName
                model.title = snapshot.title
                model.detail = snapshot.previewLines.joined(separator: "\n")
                model.footerTitle = Tr("聊天记录")
                model.footerSymbol = "bubble.left.and.bubble.right.fill"
                model.footerTrailing =
                    "\(snapshot.records.count) " + Tr("条消息")
            } else {
                model.title = ChatRecordSnapshot.recoverTitle(message.body)
                    ?? Tr("聊天记录")
                model.detail = Tr("记录内容暂时无法解析")
                model.footerTitle = Tr("聊天记录")
                model.footerSymbol = "bubble.left.and.bubble.right.fill"
            }
        case "announce", "note", "oa", "sysnotice":
            model.style = .card
            model.symbol = kind == "oa"
                ? "newspaper.fill" : "megaphone.fill"
            model.title = (object["title"] as? String)
                ?? (object["name"] as? String) ?? Tr("消息")
            model.detail = (object["text"] as? String)
                ?? (object["content"] as? String)
                ?? (object["summary"] as? String) ?? ""
        case "miniapp":
            model.style = .card
            model.symbol = "square.grid.2x2.fill"
            model.title = (object["name"] as? String) ?? Tr("小程序")
            model.detail = (object["desc"] as? String) ?? ""
            let cover = (object["cover"] as? String) ?? ""
            model.imagePath = cover
            let icon = (object["icon"] as? String) ?? ""
            model.footerIconPath = icon.hasPrefix("/uploads/")
                || icon.hasPrefix("http") ? icon : cover
            model.footerTitle = (object["kind"] as? String) == "game"
                ? Tr("小游戏") : Tr("小程序")
            model.footerSymbol = (object["kind"] as? String) == "game"
                ? "gamecontroller.fill" : "square.grid.2x2.fill"
            model.footerTrailing = Tr("打开")
        default:
            let urls = nativeAllWebURLs(message.body)
            if urls.count == 1,
               let url = urls.first,
               RichText.allowsInlineLinkification(message.body) {
                model.style = .card
                model.symbol = "link"
                model.title = nativeWebTitle(url)
                model.detail = nativeReadableText(
                    message.body,
                    fallback: url.absoluteString
                )
                model.linkURL = url.absoluteString
            } else {
                model.style = .text
                let expanded = ClassicEmojiSet.expand(message.body)
                model.title = normalizedChatParagraphs(expanded)
                if model.title.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty {
                    model.title = Tr("[消息]")
                }
            }
        }
        return model
    }

    private func nativeOutboxModel(_ pending: PendingMsg) -> NativeChatBubbleModel {
        var model = NativeChatBubbleModel(
            id: pending.id,
            senderId: myId,
            style: .text,
            mine: true,
            avatarPath: myAvatarPath,
            title: "",
            bottomGap: pendingGapAfter(pending)
        )
        model.failed = pending.failed
        model.failureText = pending.failureReason ?? ""
        model.progress = pendingMediaProgress[pending.id]
        if chatOffline && !pending.failed {
            model.deliveryText = Tr("等待网络")
        }
        if let progress = model.progress, progress >= 0.999 {
            model.deliveryText = Tr("已上传 · 正在确认")
        }
        guard let media = PendingMediaPayload(json: pending.content) else {
            var message = Message(
                id: pending.id,
                clientId: pending.id,
                chatId: chat.id,
                senderId: myId,
                kind: pending.kind,
                content: pending.content,
                createdAt: TimeFmt.isoFrac.string(from: pending.at),
                senderName: app.me?.name,
                mentions: pending.mentions
            )
            if let rawQuote = pending.quoteJSON,
               let data = rawQuote.data(using: .utf8) {
                message.quote = try? JSONDecoder().decode(
                    QuoteRef.self,
                    from: data
                )
            }
            model = nativeBubbleModel(message)
            model.timeText = ""
            model.bottomGap = pendingGapAfter(pending)
            model.failed = pending.failed
            model.failureText = pending.failureReason ?? ""
            model.progress = pendingMediaProgress[pending.id]
            model.deliveryText = chatOffline && !pending.failed
                ? Tr("等待网络")
                : ""
            if let progress = model.progress, progress >= 0.999 {
                model.deliveryText = Tr("已上传 · 正在确认")
            }
            if chatOffline && !pending.failed {
                model.deliveryText = Tr("等待网络")
            }
            return model
        }
        switch media.kind {
        case "file":
            model.style = .file
            model.title = media.fileName.isEmpty ? Tr("文件") : media.fileName
            model.detail = nativeFileSubtitle(
                name: model.title,
                bytes: media.byteCount
            )
            model.symbol = FileKind.look(model.title).symbol
            model.imagePath = media.coverPath ?? media.paths.first ?? ""
            model.progress = pendingMediaProgress[pending.id] ?? 0.02
        case "audio":
            model.style = .audio
            model.title = "\(max(1, media.seconds))″"
        default:
            model.style = .media
            model.image = pendingMediaPreviews[pending.id]?.first
            if media.kind == "video" {
                model.imagePath = media.coverPath ?? ""
                model.videoPreviewPath = media.paths.first ?? ""
            } else {
                model.imagePath = media.coverPath ?? media.paths.first ?? ""
                model.galleryPaths = media.kind == "images" ? media.paths : []
            }
            let width = media.widths.first ?? Int(model.image?.size.width ?? 0)
            let height = media.heights.first ?? Int(model.image?.size.height ?? 0)
            model.imageSize = ChatMediaBubbleSizing.size(
                for: CGSize(width: width, height: height),
                fallback: ChatMediaBubbleSizing.size(
                    for: model.image?.size,
                    fallback: CGSize(width: 160, height: 200)
                )
            )
            model.symbol = media.kind == "video" ? "play.fill" : ""
            model.progress = pendingMediaProgress[pending.id]
        }
        if chatOffline && !pending.failed {
            model.deliveryText = Tr("等待网络")
        }
        return model
    }

    private func nativePayload(_ raw: String) -> [String: Any] {
        guard let data = raw.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data)
                as? [String: Any] else { return [:] }
        return object
    }

    private func nativeQuoteModel(_ quote: QuoteRef) -> NativeChatQuoteModel {
        let source = messages.first { $0.id == quote.refId }
        let kind = (quote.kind?.isEmpty == false ? quote.kind : source?.kindName) ?? ""
        let sourceThumb: String
        switch kind {
        case "image":
            sourceThumb = source?.imagePath ?? ""
        case "images":
            sourceThumb = source.flatMap { Self.firstImagePath($0.body) } ?? ""
        case "video":
            sourceThumb = source.flatMap {
                Self.firstJSONString($0.body, key: "cover")
            } ?? ""
        case "livephoto":
            sourceThumb = source.flatMap {
                Self.firstJSONString($0.body, key: "image")
                    ?? Self.firstJSONString($0.body, key: "cover")
            } ?? ""
        default:
            sourceThumb = ""
        }
        let thumb = quote.thumbPath.isEmpty ? sourceThumb : quote.thumbPath
        let inlineSummary = normalizedQuoteSummary(
            quote.summary,
            kind: kind,
            hasThumbnail: !thumb.isEmpty
        )
        let summary: String
        if inlineSummary == Tr("[引用]"), let source {
            summary = normalizedQuoteSummary(
                quoteSourceSummary(source, kind: kind),
                kind: kind,
                hasThumbnail: !thumb.isEmpty
            )
        } else {
            summary = inlineSummary
        }
        return NativeChatQuoteModel(
            refId: quote.refId,
            sender: quote.sender,
            summary: summary,
            thumbPath: thumb,
            kind: kind
        )
    }

    private func quoteInspectItem(for quote: QuoteRef) -> QuoteInspectItem {
        let source = messages.first { $0.id == quote.refId }
        let kind = (quote.kind?.isEmpty == false ? quote.kind : source?.kindName) ?? ""
        let thumb: String
        if !quote.thumbPath.isEmpty {
            thumb = quote.thumbPath
        } else {
            thumb = nativeQuoteModel(quote).thumbPath
        }
        var expanded = quote
        if expanded.kind?.isEmpty != false {
            expanded.kind = kind
        }
        if expanded.thumb?.isEmpty != false, !thumb.isEmpty {
            expanded.thumb = thumb
        }
        if let source {
            let fullText: String
            switch kind {
            case "text":
                fullText = source.body
            case "link":
                fullText = nativeReadableText(
                    source.body,
                    fallback: quote.summary
                )
            case "file", "location", "music", "mall", "miniapp",
                 "oa", "announce", "sysnotice", "chat_record":
                fullText = nativeReadableText(
                    source.body,
                    fallback: quote.summary
                )
            case "image", "images":
                fullText = Tr("图片")
            case "handwriting":
                fullText = HandwritingMessagePayload(
                    json: source.body
                )?.mode == .doodle
                    ? Tr("涂鸦")
                    : Tr("手写消息")
            case "video":
                fullText = Tr("视频")
            case "livephoto":
                fullText = Tr("实况")
            case "audio":
                fullText = Tr("语音")
            default:
                fullText = quote.summary.isEmpty
                    ? nativeReadableText(source.body, fallback: "")
                    : quote.summary
            }
            if !fullText.trimmingCharacters(
                in: .whitespacesAndNewlines
            ).isEmpty {
                expanded.text = fullText
                expanded.content = nil
                expanded.preview = nil
            }
        }
        return QuoteInspectItem(quote: expanded)
    }

    private func quoteInspectItem(
        for quote: NativeChatQuoteModel
    ) -> QuoteInspectItem {
        quoteInspectItem(
            for: QuoteRef(
                id: quote.refId,
                who: quote.sender,
                text: quote.summary,
                kind: quote.kind,
                thumb: quote.thumbPath
            )
        )
    }

    private func quoteSourceSummary(_ source: Message, kind: String) -> String {
        switch kind {
        case "text":
            return String(source.body.prefix(90))
        case "link":
            return nativeReadableText(source.body, fallback: Tr("链接"))
        case "file":
            return nativeReadableText(source.body, fallback: Tr("文件"))
        case "location":
            return nativeReadableText(source.body, fallback: Tr("位置"))
        case "image", "images":
            return Tr("图片")
        case "handwriting":
            return HandwritingMessagePayload(
                json: source.body
            )?.mode == .doodle
                ? Tr("涂鸦")
                : Tr("手写消息")
        case "video":
            return Tr("视频")
        case "livephoto":
            return Tr("实况")
        case "audio":
            return Tr("语音")
        default:
            return nativeReadableText(source.body, fallback: "")
        }
    }

    private func normalizedQuoteSummary(_ raw: String,
                                        kind: String,
                                        hasThumbnail: Bool) -> String {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = value.lowercased()
        if value.isEmpty || value == Tr("[引用]") || value == "[引用]"
            || lower == kind.lowercased()
            || ["image", "images", "img", "photo", "picture"].contains(lower) {
            switch kind {
            case "image", "images": return Tr("图片")
            case "handwriting":
                return HandwritingMessagePayload(
                    json: raw
                )?.mode == .doodle
                    ? Tr("涂鸦")
                    : Tr("手写消息")
            case "video": return Tr("视频")
            case "livephoto": return Tr("实况")
            case "audio": return Tr("语音")
            case "file": return Tr("文件")
            case "location": return Tr("位置")
            case "link": return Tr("链接")
            default: return hasThumbnail ? Tr("图片") : Tr("[引用]")
            }
        }
        return value
    }

    private func nativeReadableText(_ raw: String, fallback: String) -> String {
        let object = nativePayload(raw)
        for key in ["title", "name", "text", "content", "summary",
                    "description", "desc", "url"] {
            if let value = object[key] as? String {
                let clean = value.trimmingCharacters(in: .whitespacesAndNewlines)
                if !clean.isEmpty { return clean }
            }
        }
        let clean = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.isEmpty || clean.hasPrefix("{") ? fallback : clean
    }

    private func nativeMediaSize(_ size: CGSize?, sticker: Bool) -> CGSize {
        guard let size, size.width > 1, size.height > 1 else {
            return sticker
                ? CGSize(width: 112, height: 112)
                : CGSize(width: 160, height: 200)
        }
        return sticker
            ? ImageBubble.stickerSize(size)
            : ChatMediaBubbleSizing.size(for: size)
    }

    private func nativeLooksLikeSticker(path: String,
                                        pixel: CGSize?) -> Bool {
        if path.hasPrefix("/emoji/") || path.contains("/emj") {
            return true
        }
        guard let pixel, pixel.width > 1, pixel.height > 1 else {
            return false
        }
        return ImageBubble.looksLikeSticker(pixel)
    }

    private func nativeSizeValue(_ width: Any?, _ height: Any?) -> CGSize? {
        let w = (width as? NSNumber)?.doubleValue ?? 0
        let h = (height as? NSNumber)?.doubleValue ?? 0
        guard w > 1, h > 1 else { return nil }
        return CGSize(width: w, height: h)
    }

    private func nativeByteText(_ bytes: Int) -> String {
        if bytes >= 1024 * 1024 {
            return String(format: "%.1f MB", Double(bytes) / 1024 / 1024)
        }
        if bytes >= 1024 {
            return "\(bytes / 1024) KB"
        }
        return bytes > 0 ? "\(bytes) B" : ""
    }

    private func nativeFileSubtitle(name: String, bytes: Int) -> String {
        let ext = (name as NSString).pathExtension.uppercased()
        let size = nativeByteText(bytes)
        return [ext, size].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func nativeDurationText(_ raw: Any?) -> String {
        let seconds = max(0, (raw as? NSNumber)?.intValue ?? 0)
        guard seconds > 0 else { return "" }
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    private func nativeMoneyText(_ value: Any?) -> String {
        guard let n = (value as? NSNumber)?.doubleValue else { return "" }
        return String(format: "¥%.2f", n)
    }

    private func nativeWebTitle(_ url: URL) -> String {
        let host = url.host?.replacingOccurrences(of: "www.", with: "") ?? ""
        return host.isEmpty ? Tr("链接") : host
    }

    private func linkMessageURL(_ message: Message) -> URL? {
        let object = nativePayload(message.body)
        let raw = (object["url"] as? String)
            ?? (object["link"] as? String)
            ?? (object["href"] as? String)
            ?? message.body
        let clean = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if !clean.isEmpty, !clean.contains(where: { $0.isWhitespace }),
           let url = URL(string: clean),
           url.scheme?.lowercased().hasPrefix("http") == true {
            return url
        }
        guard let detector = try? NSDataDetector(
            types: NSTextCheckingResult.CheckingType.link.rawValue
        ) else { return nil }
        let source = clean as NSString
        guard let match = detector.firstMatch(
            in: clean,
            options: [],
            range: NSRange(location: 0, length: source.length)
        ), let found = match.url else { return nil }
        if found.scheme == nil, clean.lowercased().hasPrefix("www.") {
            return URL(string: "https://" + clean)
        }
        return found
    }

    private func nativeAllWebURLs(_ raw: String) -> [URL] {
        let lower = raw.lowercased()
        guard lower.contains("http://")
                || lower.contains("https://")
                || lower.contains("www.")
                || lower.contains(".")
                || lower.contains("\"url\"")
                || lower.contains("\"link\"")
                || lower.contains("\"href\"") else { return [] }
        let object = nativePayload(raw)
        let direct = ["url", "link", "href"].compactMap { key -> URL? in
            guard let value = object[key] as? String else { return nil }
            return URL(string: value)
        }
        let detector = try? NSDataDetector(
            types: NSTextCheckingResult.CheckingType.link.rawValue
        )
        let source = raw as NSString
        let detected = detector?.matches(
            in: raw,
            options: [],
            range: NSRange(location: 0, length: source.length)
        ).compactMap(\.url) ?? []
        var seen = Set<String>()
        return (direct + detected).filter {
            guard let scheme = $0.scheme?.lowercased(),
                  scheme == "http" || scheme == "https" else { return false }
            return seen.insert($0.absoluteString).inserted
        }
    }

    private func messageContainsWebLink(_ raw: String) -> Bool {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return false }
        if value.range(of: "http://", options: .caseInsensitive) != nil
            || value.range(of: "https://", options: .caseInsensitive) != nil
            || value.range(of: "www.", options: .caseInsensitive) != nil {
            return true
        }
        guard let detector = try? NSDataDetector(
            types: NSTextCheckingResult.CheckingType.link.rawValue
        ) else {
            return false
        }
        let source = value as NSString
        return detector.matches(
            in: value,
            options: [],
            range: NSRange(location: 0, length: source.length)
        ).contains { result in
            guard let url = result.url else { return false }
            return ["http", "https"].contains(
                url.scheme?.lowercased() ?? ""
            )
        }
    }

    private func settleInitialNativeScroll() {
        guard !initialScrollReady else { return }
        initialScrollTask?.cancel()
        ChatScrollHandle.shared.allowAutomaticPinning()
        initialScrollTask = Task { @MainActor in
            atBottom = true
            wasAtBottom = true
            await Task.yield()
            if Task.isCancelled { return }
            initialOpenQuietUntil = Date().addingTimeInterval(0.55)
            initialScrollReady = true
            initialOpenSettling = false
            allowSettledBottom = true
            flushDeferredAutomaticTailPin()
        }
    }

    private func autoLoadOlder() {
        guard hasOlder, !loadingOlder, !loadingAllGroupHistory, !loading,
              oldestHistorySeq > 0 else {
            nativeMessageController.finishOlderPageRequest()
            return
        }
        guard Date().timeIntervalSince(lastOlderLoad) > 0.08 else {
            nativeMessageController.finishOlderPageRequest()
            return
        }
        lastOlderLoad = Date()
        Task { await loadOlder() }
    }

    private func autoLoadNewer() {
        guard hasNewer, !loadingNewer, !loading, newerHistoryCursor > 0 else {
            nativeMessageController.finishNewerPageRequest()
            return
        }
        Task { await loadNewer() }
    }

    private func handleSearchJump(_ target: ChatSearchJump.Target) {
        showSearch = false
        Task { @MainActor in
            await Task.yield()
            guard !Task.isCancelled else { return }
            jumpToMessage(target.messageId, seq: target.seq)
        }
    }

    private func handleRealtimeEvent(_ ev: PushEvent) {
        if ev.tick > 0 {
            guard ev.tick > lastRealtimeEventTick else { return }
            lastRealtimeEventTick = ev.tick
        }

        if !isGroup, let user = ev.user, user.id == peerId {
            peerBanned = user.banned == true
            peerBanReason = user.banReason?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        }

        if ev.type == "typing", ev.chatId == chat.id {
            markPeerTyping(userId: ev.userId, nickname: ev.nickname)
        }

        if ev.type == "message", ev.chatId == chat.id {
            clearTyping(ev.userId.isEmpty ? nil : ev.userId)
        }

        if ev.type == "pat", ev.chatId == chat.id {
            UIImpactFeedbackGenerator(
                style: ev.patTo == myId ? .medium : .light
            ).impactOccurred()
            if ev.patFrom != myId {
                patStarlightPlayback = PatStarlightPlayback(
                    from: avatarAnchor(for: ev.patFrom),
                    to: avatarAnchor(for: ev.patTo),
                    incoming: ev.patTo == myId
                )
            }
        }

        if ev.type == "burn", ev.chatId == chat.id, !ev.burnIds.isEmpty {
            burnAway(ev.burnIds)
        }

        if ev.type == "recall", ev.chatId == chat.id, !ev.messageId.isEmpty {
            let animated = applyRecallTransition(
                ev.messageId,
                updateSummary: false
            )
            pushTask?.cancel()
            pushTask = Task { @MainActor in
                try? await Task.sleep(
                    nanoseconds: animated ? 460_000_000 : 180_000_000
                )
                if !Task.isCancelled { await load(initial: true) }
            }
        }

        if ev.type == "sync", ev.action == "read", ev.chatId == chat.id {
            clearVisibleUnreadProgress()
        }

        if ev.type == "group-alias",
           ev.chatId == chat.id {
            mentionMembers.removeAll(keepingCapacity: true)
            mentionHomeMembers.removeAll(keepingCapacity: true)
            mentionMembersLoaded = false
            pushTask?.cancel()
            pushTask = Task {
                try? await Task.sleep(nanoseconds: 180_000_000)
                if !Task.isCancelled {
                    await load(initial: false)
                }
            }
        }

        if (ev.type == "receipt" || ev.type == "read"),
           ev.chatId == chat.id,
           !ev.userId.isEmpty,
           ev.userId != myId {
            var row = receiptCursors[ev.userId]
                ?? ChatReceiptCursor(userId: ev.userId, deliveredSeq: 0, readSeq: 0)
            row.deliveredSeq = max(row.deliveredSeq, max(ev.deliveredSeq, ev.seq))
            row.readSeq = max(row.readSeq, ev.readSeq)
            receiptCursors[ev.userId] = row
            receiptDeliveredSeq = max(receiptDeliveredSeq, row.deliveredSeq)
            receiptReadSeq = max(receiptReadSeq, row.readSeq)
        }

        if ev.type == "message", ev.chatId == chat.id, let message = ev.message {
            let incomingMessage = message.senderId != myId
                && message.kindName != "system"
            if incomingMessage {
                // An incoming message must never stay hidden behind the
                // outgoing-tail quiet window. Own sends still settle through
                // prepareForOutgoingTailAppend's one-shot animation.
                followOwnSendUntil = .distantPast
            }
            upsertVisibleMessage(message)
            playIncomingStickerEffectIfNeeded(message)
            if message.kindName == "announce" {
                receiveLiveAnnouncement(message)
            }
            if message.kindName == "pat" {
                animateStarWhisper(message.id)
            }
            if let seq = message.seq {
                Realtime.shared.ackDelivery(chatId: chat.id, seq: seq)
            }
            if incomingMessage && !atBottomNow {
                unreadPresentation.receive(
                    messageID: message.id
                )
                chatJumpScrollHintShown = true
                revealChatJumpCapsule(
                    hideAfter: 4_500_000_000
                )
            } else if incomingMessage {
                hideChatJumpCapsule()
                chatJumpScrollHintShown = false
                markConversationReadSoon()
            }
        } else if (ev.type == "message" || ev.type == "chat"),
                  ev.chatId == chat.id {
            pushTask?.cancel()
            pushTask = Task {
                try? await Task.sleep(nanoseconds: 250_000_000)
                if Task.isCancelled { return }
                await load(initial: false)
            }
        }
    }

    private func markPeerTyping(userId: String, nickname: String) {
        let id = userId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty, id != myId else { return }
        let fallback = app.contact(for: id)?.name ?? ""
        let name = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        typingPeers[id] = TypingPeer(
            userId: id,
            nickname: name.isEmpty ? fallback : name,
            updatedAt: Date()
        )
        scheduleTypingExpiry()
    }

    private func clearTyping(_ userId: String? = nil) {
        if let userId, !userId.isEmpty {
            typingPeers.removeValue(forKey: userId)
        } else {
            typingPeers.removeAll()
        }
        if typingPeers.isEmpty {
            typingClear?.cancel()
            typingClear = nil
        }
    }

    private func scheduleTypingExpiry() {
        guard typingClear == nil else { return }
        typingClear = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                let cutoff = Date().addingTimeInterval(-5)
                let expired = typingPeers.filter {
                    $0.value.updatedAt < cutoff
                }.keys
                for id in expired {
                    typingPeers.removeValue(forKey: id)
                }
                if typingPeers.isEmpty {
                    typingClear = nil
                    return
                }
            }
        }
    }

    private func pinToBottomSoon(force: Bool = false) {

        var stick = force || atBottomNow

        if !force, let g = ChatScrollHandle.shared.gap, g > 200 { stick = false }
        ChatScrollDiag.shared.note("pinToBottomSoon force=\(force ? 1 : 0) stick=\(stick ? 1 : 0)")
        guard stick else { return }
        if force { ChatScrollHandle.shared.allowAutomaticPinning() }
        pinTask?.cancel()
        pinTask = Task { @MainActor in
            await Task.yield()
            if Task.isCancelled { return }
            guard force || (atBottomNow &&
                            !holdScroll &&
                            !ChatScrollHandle.shared.moving) else { return }
            atBottom = true
            wasAtBottom = true
            if force {
                ChatScrollHandle.shared.allowAutomaticPinning()
                nativeMessageController.scrollToBottom(animated: false)
                return
            }
            pinTick += 1
        }
    }

    private func pinToBottomImmediately(force: Bool = false) {
        guard force || atBottomNow else { return }
        pinTask?.cancel()
        ChatScrollHandle.shared.allowAutomaticPinning()
        atBottom = true
        wasAtBottom = true
        nativeMessageController.scrollToBottom(animated: false)
        pinTick += 1
    }

    private func followKeyboardBottom(_ notice: Notification) {
        guard atBottomNow else { return }
        let duration = notice.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey]
            as? Double ?? 0.25
        pinTask?.cancel()
        pinTask = Task { @MainActor in
            // Let SwiftUI finish the safe-area transaction, then move the
            // native collection on the same curve as the keyboard. This avoids
            // a late snap and avoids repinning several times during one lift.
            await Task.yield()
            if Task.isCancelled { return }
            guard atBottomNow, !holdScroll else { return }
            ChatScrollHandle.shared.allowAutomaticPinning()
            atBottom = true
            wasAtBottom = true
            UIView.animate(
                withDuration: duration,
                delay: 0,
                options: [.beginFromCurrentState, .allowUserInteraction, .curveEaseOut]
            ) {
                nativeMessageController.scrollToBottom(animated: false)
            }
        }
    }

    private func updateChatKeyboardFrame(
        _ notice: Notification
    ) {
        guard let frame = notice.userInfo?[
            UIResponder.keyboardFrameEndUserInfoKey
        ] as? CGRect else {
            return
        }
        let keyWindow = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        let screen = keyWindow?.bounds ?? UIScreen.main.bounds
        if frame.minY >= screen.maxY - 1
            || frame.maxY <= screen.minY + 1 {
            chatKeyboardFrame = nil
        } else {
            chatKeyboardFrame = frame
        }
        updateChatComposerKeyboardLift()
    }

    private func updateChatComposerKeyboardLift() {
        guard chatComposerOverlayFrame.width > 1,
              chatComposerOverlayFrame.height > 1 else {
            if chatComposerKeyboardLift != 0 {
                chatComposerKeyboardLift = 0
            }
            return
        }
        guard let keyboard = chatKeyboardFrame else {
            if chatComposerKeyboardLift != 0 {
                chatComposerKeyboardLift = 0
            }
            return
        }
        // `chatComposerOverlayFrame` includes the current correction.
        // Recover the unshifted bottom so frame updates cannot feed the
        // correction back into itself.
        let unshiftedBottom = chatComposerOverlayFrame.maxY
            + chatComposerKeyboardLift
        let unshiftedTop = unshiftedBottom
            - chatComposerOverlayFrame.height
        let overlapsKeyboard = unshiftedBottom > keyboard.minY
            && unshiftedTop < keyboard.maxY
        let next = overlapsKeyboard
            ? max(0, unshiftedBottom - keyboard.minY + 6)
            : 0
        if abs(next - chatComposerKeyboardLift) > 0.5 {
            chatComposerKeyboardLift = next
        }
    }

    private func repinIfAtBottom() {
        ChatScrollDiag.shared.note("repinIfAtBottom atBottom=\(atBottomNow ? 1 : 0)")
        guard atBottomNow else { return }

        if let g = ChatScrollHandle.shared.gap, g > 200 { return }
        pinTick += 1
    }

    private func markConversationReadSoon() {
        guard atBottomNow else { return }
        let now = Date()
        guard now.timeIntervalSince(lastReadSyncAt) > 1.5 else { return }
        lastReadSyncAt = now
        app.markChatReadLocally(chat.id)
        Task {
            await API.shared.markRead(chatId: chat.id)
            app.markChatReadLocally(chat.id)
        }
    }

    private func seedUnreadMessageIDsIfNeeded() {
        guard unreadPresentation.messageIDs.isEmpty,
              unreadPresentation.count > 0 else { return }
        let incoming = messages.filter {
            $0.senderId != myId && $0.kindName != "system"
        }
        guard !incoming.isEmpty else { return }
        unreadPresentation.seed(messageIDs: incoming.map(\.id))
    }

    private func visibleMessageIndex(for itemID: String) -> Int? {
        if itemID == "__bottom" || itemID == "native-spacer" {
            return messages.count
        }
        if let index = msgIndex[itemID],
           index < messages.count,
           messages[index].id == itemID {
            return index
        }
        return messages.lastIndex {
            nativeMessageItemID($0) == itemID
        }
    }

    private func trackVisibleUnreadProgress(firstID: String,
                                            lastID: String) {
        seedUnreadMessageIDsIfNeeded()

        let currentTop = visibleMessageIndex(for: firstID)
        let currentBottom = visibleMessageIndex(for: lastID)
        let firstUnread = unreadPresentation.messageIDs.compactMap {
            msgIndex[$0]
        }.min()
        let targetIsAbove: Bool
        if let firstUnread, let currentTop {
            targetIsAbove = firstUnread < currentTop
        } else {
            targetIsAbove = false
        }
        if chatJumpTargetIsAbove != targetIsAbove {
            chatJumpTargetIsAbove = targetIsAbove
        }

        if unreadPresentation.hasUserScrolled,
           let currentBottom,
           !unreadPresentation.messageIDs.isEmpty {
            let consumed = unreadPresentation.messageIDs.filter { id in
                guard let index = msgIndex[id] else { return false }
                return index <= currentBottom
            }
            if !consumed.isEmpty {
                unreadPresentation.consume(
                    messageIDs: consumed
                )
                UISelectionFeedbackGenerator().selectionChanged()
            }
        }

    }

    private func jumpToFirstUnread() {
        unreadPresentation.beginReading()
        seedUnreadMessageIDsIfNeeded()
        let first = unreadPresentation.messageIDs.compactMap {
            id -> (Int, String)? in
            guard let index = msgIndex[id] else { return nil }
            return (index, id)
        }
        .min { $0.0 < $1.0 }

        if let first,
           messages.indices.contains(first.0) {
            let moved = nativeMessageController.scrollToID(
                nativeMessageItemID(messages[first.0]),
                at: .centeredVertically,
                animated: true
            )
            if moved { return }
        }

        guard let scroll = ChatScrollHandle.shared.scroll else { return }
        let minimumY = -scroll.adjustedContentInset.top
        let target = max(
            minimumY,
            scroll.contentOffset.y - max(220, scroll.bounds.height * 0.78)
        )
        scroll.setContentOffset(
            CGPoint(x: scroll.contentOffset.x, y: target),
            animated: true
        )
    }

    private func scrollToLatestConversation() {
        unreadPresentation.beginReading()
        if nativeMessageController.scrollToBottom(animated: true) {
            return
        }
        guard let scroll = ChatScrollHandle.shared.scroll else { return }
        let minimumY = -scroll.adjustedContentInset.top
        let maximumY = max(
            minimumY,
            scroll.contentSize.height - scroll.bounds.height
                + scroll.adjustedContentInset.bottom
        )
        scroll.setContentOffset(
            CGPoint(x: scroll.contentOffset.x, y: maximumY),
            animated: true
        )
    }

    private func clearVisibleUnreadProgress() {
        unreadPresentation.markRead()
        if atBottomNow && !hasNewer {
            hideChatJumpCapsule()
            chatJumpScrollHintShown = false
        }
    }

    private func scheduleSettledBottom() {
        guard allowSettledBottom else { return }
        guard atBottomNow, !holdScroll, !ChatScrollHandle.shared.moving else { return }
        guard Date() >= followOwnSendUntil else { return }
        settleTask?.cancel()
        settleTask = Task { @MainActor in
            await Task.yield()
            if Task.isCancelled { return }
            guard atBottomNow, !holdScroll, !ChatScrollHandle.shared.moving else { return }
            if let gap = ChatScrollHandle.shared.gap, gap > 24 { return }
            pinTick += 1
        }
    }

    private func flushDeferredAutomaticTailPin() {
        guard deferredAutomaticTailPin else { return }
        deferredAutomaticTailPin = false
        guard atBottomNow, !holdScroll, !ChatScrollHandle.shared.moving,
              Date() >= followOwnSendUntil else { return }
        nativeMessageController.scrollToBottom(animated: false)
        scheduleSettledBottom()
    }

    private var shouldAnimateAutomaticBottomScroll: Bool {
        // Incoming messages are already visible by the time SwiftUI reports
        // the count change. Snap to the new tail in the same frame instead of
        // spending another quarter second sliding it into view. Outgoing rows
        // keep their own native arrival animation and initial-open quiet grace.
        if let latest = messages.last,
           latest.senderId != myId {
            return false
        }
        return Date() >= max(followOwnSendUntil, initialOpenQuietUntil)
    }

    private var atBottomNow: Bool {
        !hasNewer && (wasAtBottom || atBottom)
    }

    private func pendingIsRunStart(_ p: PendingMsg) -> Bool {
        if let index = outbox.firstIndex(where: { $0.id == p.id }), index > 0 {
            return false
        }
        guard let last = messages.last else { return true }
        if last.senderId != myId { return true }
        return TimeFmt.minutesBetween(
            last.createdAt,
            TimeFmt.isoFrac.string(from: p.at)
        ) >= 5
    }

    private func pendingGapAfter(_ p: PendingMsg) -> CGFloat {
        guard outbox.contains(where: { $0.id == p.id }) else {
            return ChatFeedMetrics.runGap
        }
        return ChatFeedMetrics.runGap
    }

    private func pendingTextLineSpacing(_ raw: String) -> CGFloat {
        ChatFeedMetrics.bodyTextLineSpacing
    }

    private func pendingDisplayText(_ raw: String) -> String {
        normalizedChatParagraphs(
            ClassicEmojiSet.expand(raw)
                .trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    private func pendingBubble(_ p: PendingMsg) -> some View {
        let isRunStart = pendingIsRunStart(p)
        let showsAvatar = true
        let pendingText = p.kind == "text"
            ? pendingDisplayText(p.preview)
            : p.preview
        return HStack(alignment: .top, spacing: 0) {
            Spacer(minLength: 0)

            VStack(alignment: .trailing,
                   spacing: ChatFeedMetrics.metadataGap) {
                HStack(alignment: .center, spacing: 7) {
                    Spacer(minLength: 0)
                    if p.failed {
                        Button {
                            Task { await flushOutbox() }
                        } label: {
                            Image(systemName: "exclamationmark.circle.fill")
                                .font(.system(size: 18))
                                .foregroundColor(C.red)
                        }
                        .buttonStyle(XDesignPressStyle())
                        Button {
                            discardFailedPending(p)
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 18))
                                .foregroundColor(C.subLabel)
                        }
                        .buttonStyle(XDesignPressStyle())
                        .accessibilityLabel(Tr("删除这条失败消息"))
                    }
                    if p.kind == "audio" {
                        pendingAudioBubble(p, tail: isRunStart)
                    } else if let media = PendingMediaPayload(json: p.content) {
                        pendingMediaBubble(p, media: media)
                    } else {
                        Text(pendingText)
                            .font(pf(L.chatFontSize))
                            .foregroundColor(ChatTheme.mineInk)
                            .lineLimit(6)
                            .lineSpacing(pendingTextLineSpacing(pendingText))
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal,
                                     ChatFeedMetrics.textHorizontalPadding)
                            .padding(.vertical,
                                     ChatFeedMetrics.textVerticalPadding)
                            .background(BubbleFill(mine: true,
                                                   tail: isRunStart,
                                                   glass: false))
                            .opacity(p.failed ? 0.9 : 1)
                    }
                }

                if p.failed, let reason = p.failureReason, !reason.isEmpty {
                    deliveryFailureCard(DeliveryFailureCopy.make(reason: reason))
                }
            }
            .frame(maxWidth: ChatFeedMetrics.maxBubbleWidth,
                   alignment: .trailing)

            Spacer().frame(width: ChatFeedMetrics.avatarGap)
            if showsAvatar {
                Avatar(path: myAvatarPath,
                       size: ChatFeedMetrics.avatarSize,
                       radius: ChatFeedMetrics.avatarSize / 2,
                       fallbackName: app.me?.name ?? "")
            } else {
                Color.clear.frame(
                    width: ChatFeedMetrics.avatarSize,
                    height: ChatFeedMetrics.avatarSize
                )
            }
        }
        .padding(.bottom, pendingGapAfter(p))
        .id(p.id)
    }

    private func discardFailedPending(_ pending: PendingMsg) {
        guard pending.failed, !pending.sending else { return }
        if let media = PendingMediaPayload(json: pending.content) {
            cleanupOptimisticMedia(media)
        }
        outbox.removeAll { $0.id == pending.id }
        pendingMediaPreviews.removeValue(forKey: pending.id)
        pendingMediaProgress.removeValue(forKey: pending.id)
        persistOutboxAfterFrame()
        rebuildIndex()
        SystemHaptics.success()
    }

    private func pendingMediaBubble(_ pending: PendingMsg,
                                    media: PendingMediaPayload) -> AnyView {
        if media.kind == "file" {
            return AnyView(
                PendingFileBubble(
                    name: media.fileName.isEmpty ? "文件" : media.fileName,
                    bytes: media.byteCount,
                    progress: pendingMediaProgress[pending.id] ?? 0.02
                )
                .onTapGesture {
                    guard let path = media.paths.first, !path.isEmpty else { return }
                    let local = URL(fileURLWithPath: path)
                    guard FileManager.default.fileExists(atPath: local.path) else { return }
                    let name = media.fileName.isEmpty
                        ? local.lastPathComponent
                        : media.fileName
                    filePreview = FilePreviewData(
                        name: name,
                        local: local,
                        favoriteTitle: liveChat.name,
                        favoriteFrom: "聊天文件",
                        transfer: previewTransferState(
                            id: pending.id,
                            name: name,
                            bytes: media.byteCount,
                            progress: pendingMediaProgress[pending.id]
                                ?? 0.02
                        )
                    )
                }
            )
        }
        let restoredImages: [UIImage]
        if media.kind == "video" {
            restoredImages = media.coverPath
                .flatMap { UIImage(contentsOfFile: $0) }
                .map { [$0] } ?? []
        } else {
            restoredImages = media.paths.compactMap {
                UIImage(contentsOfFile: $0)
            }
        }
        let images = pendingMediaPreviews[pending.id] ?? restoredImages
        let progress = pendingMediaProgress[pending.id] ?? 0.02
        let videoURL = media.kind == "video"
            ? media.paths.first.flatMap { URL(fileURLWithPath: $0) }
            : nil
        return AnyView(
            SendingVideoBubble(
                cover: images.first,
                previews: images,
                progress: progress,
                localURL: videoURL
            ) { url in
                videoToPlay = url
                videoPayload = ""
            }
        )
    }

    private func pendingAudioBubble(_ pending: PendingMsg, tail: Bool) -> some View {
        let fields = pendingAudioFields(pending.content)
        let seconds = max(1, fields.seconds)
        let previewID = "pending-" + pending.id
        let playing = voicePlayingID == previewID
        let width = min(
            ChatFeedMetrics.maxBubbleWidth,
            min(220, 82 + min(CGFloat(seconds), 60) * 2.1)
        )
        return HStack(spacing: 8) {
            Text("\(seconds)″")
            Spacer(minLength: 6)
            Image(systemName: playing ? "speaker.wave.3.fill" : "speaker.wave.2.fill")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(playing ? Color(hex: 0xB69CFF) : ChatTheme.mineInk)
                .shadow(
                    color: playing ? Color(hex: 0xB69CFF).opacity(0.58) : .clear,
                    radius: playing ? 5 : 0
                )
        }
        .font(pfStyled(size: 15, weight: .medium, design: .rounded))
        .foregroundStyle(ChatTheme.mineInk)
        .padding(.horizontal, 13)
        .frame(width: width, height: 42, alignment: .leading)
        .background(BubbleFill(mine: true, tail: tail, glass: false))
        .contentShape(Rectangle())
        .onTapGesture {
            guard let local = LocalStore.localURL(fields.url),
                  FileManager.default.fileExists(atPath: local.path) else { return }
            voicePlayer.toggle(id: previewID, url: local)
        }
        .accessibilityLabel(Tr("语音") + "，\(seconds)″")
    }

    private func pendingAudioFields(_ raw: String) -> (seconds: Int, url: String) {
        guard let data = raw.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return (1, "")
        }
        return (
            max(1, (object["seconds"] as? Int) ?? 1),
            (object["url"] as? String) ?? ""
        )
    }

    private func deliveryFailureCard(_ failure: DeliveryFailureCopy) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: failure.symbol)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(failure.tint)
                .frame(width: 25, height: 25)
                .background(Circle().fill(failure.tint.opacity(0.12)))

            VStack(alignment: .leading, spacing: 3) {
                Text(failure.title)
                    .font(pf(12.5, .semibold))
                    .foregroundStyle(failure.tint)
                Text(failure.detail)
                    .font(pf(11))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 4)

            if let action = failure.action {
                Button {
                    switch action {
                    case .retry:
                        Task { await flushOutbox() }
                    case .details:
                        showChatInfo = true
                    case .addFriend:
                        showApply = true
                    }
                } label: {
                    Text(failure.actionTitle)
                        .font(pf(11.5, .semibold))
                        .foregroundStyle(failure.tint)
                        .padding(.horizontal, 8)
                        .frame(height: 26)
                        .background(Capsule().fill(failure.tint.opacity(0.10)))
                        .overlay(Capsule().stroke(failure.tint.opacity(0.22), lineWidth: 0.6))
                }
                .buttonStyle(XDesignPressStyle())
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .frame(maxWidth: min(ChatMessageSurface.cardWidth,
                             ChatFeedMetrics.maxBubbleWidth),
               alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(C.cardBg.opacity(0.96))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(failure.tint.opacity(0.16), lineWidth: 0.7)
                }
        }
    }

    private func persistOutboxAfterFrame() {
        let chatId = chat.id
        let snapshot = outbox
        Self.outboxPersistenceQueue.async {
            LocalPersistence.saveOutbox(chatId, snapshot)
        }
    }

    @MainActor
    private func loadOutbox() async {
        let chatId = chat.id
        let loaded: (messages: [PendingMsg], changed: Bool) = await Task.detached(
            priority: .userInitiated
        ) {
            ChatDetailView.outboxPersistenceQueue.sync {}
            return ChatDetailView.sanitizedOutbox(
                LocalPersistence.loadOutbox(chatId)
            )
        }.value
        guard !Task.isCancelled, chat.id == chatId else { return }
        // A send can land while the off-main read is in flight. Merge the
        // live tail over the disk snapshot instead of dropping that send.
        var merged = loaded.messages
        for pending in outbox {
            if let index = merged.firstIndex(where: { $0.id == pending.id }) {
                merged[index] = pending
            } else {
                merged.append(pending)
            }
        }
        outbox = merged
        if loaded.changed { persistOutboxAfterFrame() }
    }

    private static func sanitizedOutbox(
        _ loaded: [PendingMsg]
    ) -> (messages: [PendingMsg], changed: Bool) {
        var changed = false
        let messages = loaded.compactMap { pending in
            guard var media = PendingMediaPayload(json: pending.content) else {
                return pending
            }
            guard let resolved = media.rebasedToCurrentOutbox() else {
                changed = true
                return nil
            }
            guard resolved != media else { return pending }
            media = resolved
            var repaired = pending
            repaired.content = media.json
            repaired.failed = false
            repaired.failureReason = nil
            changed = true
            return repaired
        }
        return (messages, changed)
    }

    private func quietOfflineOutboxFailures() {
        guard chatOffline, !outbox.isEmpty else { return }
        var changed = false
        for index in outbox.indices where outbox[index].failed {
            let reason = outbox[index].failureReason ?? ""
            guard reason.contains("连不上服务器")
                    || reason.contains("自动换线路") else { continue }
            outbox[index].failed = false
            outbox[index].failureReason = nil
            changed = true
        }
        if changed { persistOutboxAfterFrame() }
    }

    private func registerTransferJob(
        _ pending: PendingMsg,
        payload: PendingMediaPayload
    ) {
        guard payload.kind == "file"
                || payload.kind == "image"
                || payload.kind == "images"
                || payload.kind == "video" else { return }

        let fallbackName: String
        switch payload.kind {
        case "image", "images":
            fallbackName = Tr("图片")
        case "video":
            fallbackName = Tr("视频")
        default:
            fallbackName = Tr("文件")
        }
        let pathName = payload.paths.first.map {
            URL(fileURLWithPath: $0).lastPathComponent
        } ?? ""
        let name = payload.fileName.isEmpty
            ? (pathName.isEmpty ? fallbackName : pathName)
            : payload.fileName
        var bytes = payload.byteCount
        if bytes <= 0 {
            bytes = payload.paths.prefix(12).reduce(0) { sum, path in
                let values = try? URL(fileURLWithPath: path)
                    .resourceValues(forKeys: [.fileSizeKey])
                return sum + (values?.fileSize ?? 0)
            }
        }
        FileTransferCenter.shared.register(
            id: pending.id,
            chatId: chat.id,
            chatName: liveChat.name,
            fileName: name,
            mediaKind: payload.kind,
            byteCount: bytes,
            localPath: payload.paths.first ?? "",
            remotePath: payload.remotePath ?? "",
            phase: .preparing
        )
    }

    private func reconcileFileTransferOutbox() {
        let center = FileTransferCenter.shared
        var changed = false
        for pending in outbox where center.isCancelled(pending.id) {
            pendingTransferTasks.removeValue(forKey: pending.id)?.cancel()
            if let payload = PendingMediaPayload(json: pending.content) {
                cleanupOptimisticMedia(payload)
            }
            pendingMediaProgress.removeValue(forKey: pending.id)
            pendingMediaPreviews.removeValue(forKey: pending.id)
            changed = true
        }
        if changed {
            let held = center.heldIDs()
            outbox.removeAll {
                held.contains($0.id) && center.isCancelled($0.id)
            }
            persistOutboxAfterFrame()
        }
        for index in outbox.indices {
            let pending = outbox[index]
            if let payload = PendingMediaPayload(json: pending.content) {
                registerTransferJob(pending, payload: payload)
            }
            if let phase = center.job(pending.id)?.phase,
               !phase.isActive,
               pending.sending {
                outbox[index].sending = false
                changed = true
            }
        }
        if changed { persistOutboxAfterFrame() }
        for id in center.takePendingResumeIDs(for: chat.id) {
            resumePendingTransfer(id)
        }
    }

    private func handleFileTransferCommand(_ note: Notification) {
        guard let jobID = note.userInfo?["jobId"] as? String,
              let action = note.userInfo?["action"] as? String,
              let job = FileTransferCenter.shared.job(jobID),
              job.chatId == chat.id else { return }
        switch action {
        case "pause":
            pendingTransferTasks[jobID]?.cancel()
            if let index = outbox.firstIndex(where: { $0.id == jobID }) {
                outbox[index].sending = false
                persistOutboxAfterFrame()
            }
        case "resume":
            FileTransferCenter.shared.acknowledgeResume(jobID)
            resumePendingTransfer(jobID)
        case "cancel":
            cancelPendingTransfer(jobID)
        default:
            break
        }
    }

    private func previewTransferState(
        id: String,
        name: String,
        bytes: Int,
        progress: Double
    ) -> FileTransferState {
        let state: FileTransferState
        if let existing = filePreviewTransferStates[id] {
            state = existing
        } else {
            state = FileTransferState()
            filePreviewTransferStates[id] = state
        }
        state.prepare(name: name, bytes: max(0, bytes))
        syncFilePreviewTransfer(id: id, progress: progress)
        return state
    }

    private func syncFilePreviewTransfer(
        id: String,
        progress: Double
    ) {
        guard let state = filePreviewTransferStates[id] else { return }
        let value = FileUploadUX.progress(progress)
        if value >= 0.97 {
            state.processing()
        } else {
            state.upload(progress: value)
        }
    }

    private func resumePendingTransfer(_ id: String) {
        let center = FileTransferCenter.shared
        var pending: PendingMsg?
        if let existing = outbox.first(where: { $0.id == id }) {
            pending = existing
        } else if let job = center.job(id), !job.localPath.isEmpty {
            let media = PendingMediaPayload(
                kind: job.mediaKind.isEmpty ? "file" : job.mediaKind,
                paths: [job.localPath],
                widths: [],
                heights: [],
                seconds: 0,
                coverPath: job.localPath,
                original: true,
                fileName: job.fileName,
                mime: UTType(filenameExtension:
                    URL(fileURLWithPath: job.fileName).pathExtension
                )?.preferredMIMEType ?? "application/octet-stream",
                byteCount: job.byteCount,
                remotePath: job.remotePath.isEmpty ? nil : job.remotePath
            )
            pending = PendingMsg(
                id: id,
                kind: media.kind,
                content: media.json,
                sending: true
            )
        }
        guard let pending,
              let payload = PendingMediaPayload(json: pending.content) else {
            center.fail(id, reason: Tr("本地文件已失效"))
            return
        }
        if let index = outbox.firstIndex(where: { $0.id == id }) {
            outbox[index].sending = true
            outbox[index].failed = false
            outbox[index].failureReason = nil
        } else {
            outbox.append(pending)
        }
        pendingMediaProgress[id] = 0.02
        if let state = filePreviewTransferStates[id] {
            state.prepare(
                name: payload.fileName,
                bytes: payload.byteCount
            )
            state.upload(progress: 0.02)
        }
        persistOutboxAfterFrame()
        startPendingMediaSend(pending, payload: payload)
    }

    private func cancelPendingTransfer(_ id: String) {
        pendingTransferTasks.removeValue(forKey: id)?.cancel()
        if let index = outbox.firstIndex(where: { $0.id == id }),
           let payload = PendingMediaPayload(json: outbox[index].content) {
            cleanupOptimisticMedia(payload)
        }
        outbox.removeAll { $0.id == id }
        pendingMediaProgress.removeValue(forKey: id)
        pendingMediaPreviews.removeValue(forKey: id)
        if let state = filePreviewTransferStates.removeValue(forKey: id) {
            state.failed(Tr("已取消"))
        }
        persistOutboxAfterFrame()
        rebuildIndex()
    }

    private static func quoteDict(_ json: String?) -> [String: Any]? {
        guard let json = json, let d = json.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return nil }
        return o
    }

    private var chatBackdrop: some View {
        ZStack {
            if backgroundPath.isEmpty {
                if let occasion = festivalOccasion {
                    FestivalAtmosphereBackdrop(
                        theme: occasion.theme,
                        mode: .conversation,
                        dark: scheme == .dark
                    )
                    .opacity(
                        occasion.kind == .winter
                            ? (scheme == .dark ? 0.82 : 0.78)
                            : (scheme == .dark ? 0.96 : 0.92)
                    )
                } else {
                    ChatDefaultWallpaper(preset: ChatTheme.preset)
                }
            } else {
                ChatTheme.page
                if let solid = renderedChatBackgroundSolidColor(
                    backgroundPath,
                    dark: scheme == .dark
                ) {
                    solid
                } else {
                    RemoteImage(path: backgroundPath,
                                mode: .fill,
                                maxSide: chatWallpaperDecodeSide(),
                                usesWallpaperCache: true,
                                onLoaded: backgroundImageDidLoad)
                        .id(backgroundPath)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipped()
                }
                if let occasion = festivalOccasion {
                    FestivalAtmosphereBackdrop(
                        theme: occasion.theme,
                        mode: .conversation,
                        dark: scheme == .dark
                    )
                    .opacity(
                        occasion.kind == .winter
                            ? (scheme == .dark ? 0.10 : 0.12)
                            : (scheme == .dark ? 0.15 : 0.18)
                    )
                    .blendMode(.softLight)
                }
            }
        }
    }

    private var wallpaperAtmosphere: Color {
        if scheme == .dark {
            let bright = (backgroundLuminance ?? 0.35) > 0.66
            return Color.black.opacity(bright ? 0.18 : 0.11)
        }
        let darkImage = (backgroundLuminance ?? 0.62) < 0.38
        return Color.white.opacity(darkImage ? 0.055 : 0.018)
    }

    private func backfillVoiceText() {
        for m in messages where m.kindName == "audio"
            && asrCache[m.id] == nil
            && !voiceTextMisses.contains(m.id) {
            if let t = VoiceText.get(m.id) {
                asrCache[m.id] = t
            } else {
                voiceTextMisses.insert(m.id)
            }
        }
    }

    @ViewBuilder
    private func messageBlock(_ message: Message) -> some View {
        VStack(spacing: 0) {
            if showTime(for: message) { timeLine(message) }
            if message.kindName == "pat" {

                StarWhisperLine(
                    text: message.patText(myId: myId),
                    ink: adaptiveSystemInk.opacity(0.92),
                    accent: senderNameUsesLightInk
                        ? Color(hex: 0xFFD98A)
                        : Color(hex: 0x9B4A00),
                    active: patAnimatingId == message.id,
                    wechatGroup: isGroup
                )
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, ChatFeedMetrics.timeGapTop)
                    .padding(.bottom, gapAfter(message))
            } else if message.kindName == "system" {

                if message.isCallRecord && !message.callFrom.isEmpty {
                    callRow(message)
                } else {
                        SystemLine(message: message,
                                   usesLightInk: senderNameUsesLightInk,
                                   plain: usesPlainDefaultChatChrome,
                                   wechatGroup: isGroup)
                            .padding(.bottom, gapAfter(message))

                            .contentShape(Rectangle())
                            .onTapGesture { redialAsk = message }
                }
            } else if message.isRecalled {
                recallLine(message)
                    .padding(.bottom, gapAfter(message))
            } else {
                messageRow(message)

                    .overlay(alignment: (message.senderId == myId) ? .leading : .trailing) {
                        if message.burn == true {

                            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                                HStack(spacing: 3) {
                                    Image(systemName: "flame.fill")
                                        .font(.system(size: 11))
                                    if let d = TimeFmt.date(message.burnAt) {
                                        Text(burnCountText(d, now: ctx.date))
                                            .font(pfStyled(size: 10, weight: .medium))
                                            .monospacedDigit()
                                    }
                                }
                                .foregroundColor(Color(hex: 0xFF9A2E))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background {
                                    if !usesPlainDefaultChatChrome {
                                        Capsule().fill(C.controlSurface)
                                    }
                                }
                                .overlay {
                                    if !usesPlainDefaultChatChrome {
                                        Capsule().stroke(
                                            Color(hex: 0xFF9A2E).opacity(0.28),
                                            lineWidth: 0.6
                                        )
                                    }
                                }
                                .offset(x: (message.senderId == myId) ? -26 : 26)
                            }
                        }
                    }
            }
        }
        .padding(.leading, selectMode ? 34 : 0)
        .overlay(alignment: .leading) {
            if selectMode {
                SelectionCheck(
                    selected: selected.contains(message.id),
                    size: 22,
                    idleInk: adaptiveSystemSecondaryInk
                )
                    .padding(.leading, 10)
            }
        }
        .overlay {
            if selectMode {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { toggleSelect(message) }
            }
        }
    }

    @ViewBuilder
    private func timeLine(_ message: Message) -> some View {
        Text(nativeMessageTime(message.createdAt))
            .font(.system(.caption, design: .default, weight: .medium).monospacedDigit())
            .foregroundColor(adaptiveSystemSecondaryInk)
            .lineLimit(1)
            .padding(.horizontal, L.o("chatTimePadX", 9))
            .padding(.vertical, L.o("chatTimePadY", 4))
            .background {
                if !usesPlainDefaultChatChrome {
                    ZStack {
                        NativeGlassControlMaterial()
                        Capsule(style: .continuous)
                            .fill(adaptiveSystemSurface)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, ChatFeedMetrics.timeGapTop)
            .padding(.bottom, ChatFeedMetrics.timeGapBottom)
    }

    private func nativeMessageTime(_ raw: String?) -> String {
        guard let date = TimeFmt.date(raw) else {
            return raw ?? ""
        }
        return TimeFmt.messageTimestamp(date)
    }

    @ViewBuilder
    private func recallLine(_ message: Message) -> some View {
        if isGroup || usesPlainDefaultChatChrome {
            Text(recallText(message))
                .font(pf(12.5))
                .foregroundColor(C.red.opacity(0.94))
                .multilineTextAlignment(.center)
                .padding(.horizontal, usesPlainDefaultChatChrome ? 0 : 10)
                .padding(.vertical, usesPlainDefaultChatChrome ? 0 : 4)
                .background {
                    if !usesPlainDefaultChatChrome {
                        Capsule(style: .continuous)
                            .fill(adaptiveSystemSurface)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, ChatFeedMetrics.timeGapTop)
        } else {
            Text(recallText(message))
                .font(pf(13))
                .foregroundColor(C.red.opacity(0.94))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(C.floatingSurface)
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(adaptiveSystemSurface)
                    }
                )
                .frame(maxWidth: .infinity)
                .padding(.horizontal, ChatFeedMetrics.timeGapTop)
        }
    }

    private func recallText(_ message: Message) -> String {
        if message.senderId == myId { return Tr("你撤回了一条消息") }
        if isGroup { return displayName(message) + " " + Tr("撤回了一条消息") }
        return Tr("对方撤回了一条消息")
    }

    @ViewBuilder
    private func messageRow(_ message: Message) -> some View {
        EquatableView(content: MessageRow(message: message,
                   mine: mineFor(message),
                   deliveryState: deliveryState(for: message),
                   myId: myId,
                   senderName: senderNameFor(message),
                   senderNameUsesLightInk: senderNameUsesLightInk,
                   senderNameColor: groupSenderNameColor(message),
                   wallpaperTint: wallpaperBottomTint,
                   usesWallpaperBackdrop: !usesPlainDefaultChatChrome,
                   senderAvatarPath: senderAvatarFor(message),
                   senderQQLevel: app.contact(for: message.senderId ?? "")?.qqLevel ?? 0,
                   senderOnline: senderIsOnline(message),
                   avatarSize: L.chatAvatar,
                   maxBubbleWidth: ChatFeedMetrics.maxBubbleWidth,
                   showsAvatar: true,
                   reservesAvatarSpace: true,
                   currentNickname: app.me?.nickname ?? "",
                   currentUsername: app.me?.username ?? "",
                   themePreset: ChatTheme.preset,
                   showTail: isRunStart(message),
                   onTapTransfer: { info in billInfo = info },
                   onOpenImage: { path in openImage(path) },
                   onOpenAvatar: { id in openAvatar(id) },
                   onOpenWeb: { url in web = WebURL(url: url) },
                   onOpenLocation: { p in openLocation = p },
                   onOpenUserCard: { uid in openCardUser(uid) },
                   onOpenGroupInvite: { invite in groupInviteCard = invite },
                   onOpenAnnounce: { text in announcePage = text; showAnnouncePage = true },

                   onOpenMiniApp: { g in app.launchMiniApp(g, returningTo: chat) },
                   onOpenVideo: { u in videoToPlay = u; videoPayload = message.body },
                   onPat: { uid in pat(uid, anchorMessageID: message.id) },
                   onTapRedPacket: { info in tapRedPacket(info) },
                   asrText: asrCache[message.id] ?? "",
                   asrBusy: asrBusy.contains(message.id),
                   onOpenFile: { body in openFile(body) },
                   onOpenArticle: { id in oaArticleId = id; showOaArticle = true },
                   onLayoutChanged: {
                       nativeMessageController.invalidateSize(
                           for: nativeMessageItemID(message)
                       )
                       scheduleSettledBottom()
                   },

                   onOpenQuote: { ref in quoteInspect = quoteInspectItem(for: ref) },
                   onShowToast: { text in app.show(text) }))
            .padding(.bottom, gapAfter(message))

            .simultaneousGesture(
                LongPressGesture(minimumDuration: 0.42).onEnded { _ in openActions(message) }
            )

            .simultaneousGesture(
                TapGesture().onEnded {
                    guard CareMode.on, CareMode.speakText else { return }
                    let t = readableText(message)
                    if !t.isEmpty { Speaker.shared.speak(t) }
                }
            )
            .background(GeometryReader { g in

                let contentFrame = g.frame(in: .global)
                Color.clear
                    .onAppear { frameBox.frames[message.id] = contentFrame }
                    .onChange(of: contentFrame) { f in
                        if !ChatScrollHandle.shared.moving {
                            frameBox.frames[message.id] = f
                        }
                    }
                    .onChange(of: frameCaptureTick) { _ in
                        frameBox.frames[message.id] = contentFrame
                    }
            })
    }

    private func mineFor(_ message: Message) -> Bool {
        if message.isCallRecord && !message.callFrom.isEmpty { return message.callFrom == myId }
        let senderId = (message.senderId ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !senderId.isEmpty {
            return !myId.isEmpty && senderId == myId
        }
        // History persists the sender's clientId on the message itself, so a
        // non-empty clientId can never decide bubble ownership. It is only a
        // fallback while an identified local outbox row is still pending.
        let clientId = normalizedClientId(message)
        guard !clientId.isEmpty else { return false }
        return outbox.contains { $0.id == clientId }
    }

    private var receiptRecipientIds: [String] {
        var ids = (chat.memberIds ?? []).filter {
            !$0.isEmpty && $0 != myId && $0 != "system"
        }
        if ids.isEmpty, let peer = peerUserId, !peer.isEmpty, peer != myId {
            ids = [peer]
        }
        return ids
    }

    private func deliveryState(for message: Message) -> MessageDeliveryState {
        guard mineFor(message), !message.isRecalled, let seq = message.seq, seq > 0 else {
            return .sent
        }
        let recipients = receiptRecipientIds
        let recipientDelivered = recipients.isEmpty ? 0 : recipients.map {
            let cursor = receiptCursors[$0]
            return max(cursor?.deliveredSeq ?? 0, cursor?.readSeq ?? 0)
        }.min() ?? 0
        guard max(receiptDeliveredSeq, recipientDelivered) >= seq else { return .sent }
        let recipientRead = recipients.isEmpty ? 0 : recipients.map {
            receiptCursors[$0]?.readSeq ?? 0
        }.min() ?? 0
        return max(receiptReadSeq, recipientRead) >= seq ? .read : .delivered
    }

    private func refreshReceipts() async {
        guard !MessageStressFixture.isStressChat(chat.id),
              let snapshot = try? await API.shared.chatReceipts(chatId: chat.id) else { return }
        var next: [String: ChatReceiptCursor] = [:]
        for row in snapshot.recipients where row.userId != myId {
            next[row.userId] = row
        }
        receiptCursors = next
        receiptDeliveredSeq = max(receiptDeliveredSeq, snapshot.deliveredSeq)
        receiptReadSeq = max(receiptReadSeq, snapshot.readSeq)
    }

    @ViewBuilder
    private func callRow(_ message: Message) -> some View {
        let mine = mineFor(message)
        let callerAvatar = app.contact(for: message.callFrom)?.avatarPath ?? ""
        HStack(alignment: .top, spacing: 0) {
            if mine { Spacer(minLength: 0) }
            if !mine {
                Avatar(path: callerAvatar, size: L.chatAvatar, radius: L.chatAvatar / 2)
                Spacer().frame(width: ChatFeedMetrics.avatarGap)
            }
            Button {
                redialAsk = message
            } label: {
                CallRecordBubble(message: message, mine: mine)
            }
            .buttonStyle(XDesignPressStyle())
            if mine {
                Spacer().frame(width: ChatFeedMetrics.avatarGap)
                Avatar(path: callerAvatar, size: L.chatAvatar, radius: L.chatAvatar / 2)
            }
            if !mine { Spacer(minLength: 0) }
        }
        .padding(.bottom, gapAfter(message))

        .onLongPressGesture { openActions(message) }
        .background(GeometryReader { g in
            let contentFrame = g.frame(in: .global)
            Color.clear
                .onAppear { frameBox.frames[message.id] = contentFrame }
                .onChange(of: contentFrame) { f in
                    if !ChatScrollHandle.shared.moving {
                        frameBox.frames[message.id] = f
                    }
                }
                .onChange(of: frameCaptureTick) { _ in
                    frameBox.frames[message.id] = contentFrame
                }
        })
    }

    private func pat(_ userId: String, anchorMessageID: String? = nil) {
        guard !userId.isEmpty else { return }
        Realtime.shared.sendJSON(["type": "pat", "chatId": chat.id, "targetId": userId])
        UIImpactFeedbackGenerator(style: .medium)
            .impactOccurred(intensity: 0.78)
        let target = anchorMessageID.flatMap(avatarPoint(for:))
            ?? avatarAnchor(for: userId)
        patStarlightPlayback = PatStarlightPlayback(
            from: avatarAnchor(for: myId),
            to: target,
            incoming: false
        )
    }

    private func avatarPoint(for itemID: String) -> CGPoint? {
        guard let frame = nativeMessageController.avatarFrameInWindow(
            for: itemID
        ), frame.width > 1, frame.height > 1 else { return nil }
        return CGPoint(x: frame.midX, y: frame.midY)
    }

    private func avatarAnchor(for userId: String) -> CGPoint? {
        guard !userId.isEmpty else { return nil }
        for message in messages.suffix(90).reversed() {
            guard message.senderId == userId,
                  !message.isRecalled,
                  message.kindName != "pat",
                  message.kindName != "system" else { continue }
            let itemID = nativeMessageItemID(message)
            if let point = avatarPoint(for: itemID) {
                return point
            }
        }
        return nil
    }

    private func startStarlight() {
        panel = .none
        focused = false
        if !isGroup {
            guard !peerId.isEmpty else {
                app.show(Tr("找不到对方账号，先刷新一下会话"))
                return
            }
            pat(peerId)
            return
        }
        Task {
            if mentionMembers.isEmpty,
               let result = try? await API.shared.chatMembersPage(
                   chatId: chat.id,
                   limit: 100,
                   cursor: 0
               ) {
                mentionMembers = result.members.filter { $0.id != myId }
            }
            guard mentionMembers.contains(where: { $0.id != myId }) else {
                app.show(Tr("暂时没有可发送星光的成员"))
                return
            }
            showStarTargets = true
        }
    }

    private func redialPeerId(_ message: Message) -> String {
        var peer = (message.callFrom == myId) ? (message.call?.to ?? "") : message.callFrom
        if peer.isEmpty || peer == myId {
            if let other = message.call?.to, !other.isEmpty, other != myId { peer = other }
            else if let other = message.call?.from, !other.isEmpty, other != myId { peer = other }
            else if let other = peerUserId { peer = other }
        }
        return peer == myId ? "" : peer
    }

    private func redialName(_ message: Message) -> String {
        let peer = redialPeerId(message)
        if peer.isEmpty { return liveChat.name }
        return app.contact(for: peer)?.name ?? liveChat.name
    }

    private var redialTitle: String {
        guard let m = redialAsk else { return "" }
        return Tr("给「") + redialName(m) + Tr("」打电话？")
    }

    private func startRedial(_ video: Bool) {
        guard let message = redialAsk else { return }
        redialAsk = nil
        let peer = redialPeerId(message)
        guard !peer.isEmpty else { app.show(Tr("这条记录里找不到对方账号")); return }
        if CallCenter.shared.phase != .idle { app.show(Tr("正在通话中")); return }
        CallCenter.shared.resetIfStale()
        if CallCenter.shared.phase != .idle { app.show(Tr("正在通话中")); return }
        CallCenter.shared.start(peerId: peer,
                                name: app.contact(for: peer)?.name ?? liveChat.name,
                                avatar: app.contact(for: peer)?.avatarPath ?? (chat.avatar ?? ""),
                                video: video)
    }

    private func indexOf(_ message: Message) -> Int? {

        if let i = msgIndex[message.id], i < messages.count, messages[i].id == message.id {
            return i
        }
        return messages.firstIndex(where: { $0.id == message.id })
    }

    private func rebuildIndex() {
        var m = [String: Int](minimumCapacity: messages.count)
        for (i, x) in messages.enumerated() { m[x.id] = i }
        msgIndex = m
    }

    private func isRunStart(_ message: Message) -> Bool {
        guard let i = indexOf(message), i > 0 else { return true }
        let prev = messages[i - 1]
        if prev.kindName == "system" || prev.kindName == "pat" || prev.isRecalled { return true }
        if (prev.senderId ?? "") != (message.senderId ?? "") { return true }
        return TimeFmt.minutesBetween(prev.createdAt, message.createdAt) >= 5
    }

    private func senderNameFor(_ message: Message) -> String {
        guard isGroup, message.senderId != myId else { return "" }
        return isRunStart(message) ? displayName(message) : ""
    }

    private func groupSenderNameColor(_ message: Message) -> Color {
        senderNameUsesLightInk
            ? Color.white.opacity(0.82)
            : Color(hex: 0x4E545B)
    }

    private func senderAvatarFor(_ message: Message) -> String {
        let senderId = message.senderId ?? ""
        /* Outgoing identity is local-authoritative. A delayed shard echo may
           still carry another group member's avatar; it must never paint that
           face on my bubble for the first frame. */
        if mineFor(message) {
            let mine = myAvatarPath
            if !mine.isEmpty { return mine }
            if let path = message.senderAvatar, !path.isEmpty { return path }
        }
        if let path = message.senderAvatar, !path.isEmpty { return path }
        if let path = app.contact(for: senderId)?.avatarPath, !path.isEmpty { return path }
        return senderAvatarCache[senderId] ?? ""
    }

    private func senderIsOnline(_ message: Message) -> Bool {
        guard !mineFor(message) else { return false }
        let senderId = message.senderId ?? ""
        guard !senderId.isEmpty else { return false }
        if isGroup {
            return liveChat.onlineMemberIds?.contains(senderId) == true
        }
        return app.contact(for: senderId)?.online == true
    }

    private func rememberSenderAvatars(_ rows: [Message]) {
        guard isGroup else { return }
        for message in rows {
            guard let senderId = message.senderId, !senderId.isEmpty,
                  let path = message.senderAvatar, !path.isEmpty,
                  senderAvatarCache[senderId] != path else { continue }
            senderAvatarCache[senderId] = path
        }
    }

    private func loadGroupSenderProfilesIfNeeded() async {
        guard isGroup, !groupSenderProfilesLoaded else { return }
        groupSenderProfilesLoaded = true
        rememberSenderAvatars(messages)
        let unresolved = Set(messages.compactMap { message -> String? in
            guard message.kindName != "system",
                  let senderId = message.senderId,
                  !senderId.isEmpty,
                  senderAvatarCache[senderId] == nil else { return nil }
            return senderId
        })
        guard !unresolved.isEmpty else { return }
        guard let result = try? await API.shared.chatMembers(chatId: chat.id) else {
            groupSenderProfilesLoaded = false
            return
        }
        var resolved: [String: String] = [:]
        for member in result.members where !member.id.isEmpty && !member.avatarPath.isEmpty {
            resolved[member.id] = member.avatarPath
        }
        senderAvatarCache.merge(resolved) { _, newer in newer }
        rememberSenderAvatars(messages)
    }

    private func gapAfter(_ message: Message) -> CGFloat {
        guard let i = indexOf(message) else { return ChatFeedMetrics.senderChangeGap }
        guard i + 1 < messages.count else {
            return outbox.isEmpty
                ? ChatFeedMetrics.terminalGap
                : ChatFeedMetrics.runGap
        }
        let next = messages[i + 1]
        if showTime(for: next) { return 0 }
        if next.kindName == "system" || next.kindName == "pat" || next.isRecalled {
            return ChatFeedMetrics.systemGap
        }
        if message.kindName == "system" || message.kindName == "pat" || message.isRecalled {
            return ChatFeedMetrics.systemGap
        }
        let same = (next.senderId ?? "") == (message.senderId ?? "")

        return same ? ChatFeedMetrics.runGap : ChatFeedMetrics.senderChangeGap
    }

    private func messagesBackUnreadControl(
        action: @escaping () -> Void
    ) -> some View {
        let count = unreadPresentation.count
        return HStack(spacing: 0) {
            messagesBackButton(action: action)

            if count > 0 {
                messagesBackUnreadDivider
                messagesBackUnreadButton(count: count)
            }
        }
        .frame(height: ChatChromeMetrics.headerControl)
        .background {
            messagesIdentityGlass(
                shape: AnyShape(
                    Capsule(style: .continuous)
                )
            )
        }
        .clipShape(Capsule(style: .continuous))
        .shadow(
            color: Color.black.opacity(
                scheme == .dark ? 0.22 : 0.10
            ),
            radius: 10,
            y: 4
        )
        .animation(
            reduceMotion
                ? nil
                : .spring(
                    response: 0.34,
                    dampingFraction: 0.78,
                    blendDuration: 0.04
                ),
            value: count
        )
        .accessibilityElement(children: .contain)
    }

    private func messagesBackButton(
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(
                    size: 18,
                    weight: .semibold
                ))
                .foregroundStyle(adaptiveTopInk)
                .frame(
                    width: ChatChromeMetrics.headerControl,
                    height: ChatChromeMetrics.headerControl
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(
            ChatHeaderButtonStyle(ink: adaptiveTopInk)
        )
        .accessibilityLabel(Tr("返回"))
    }

    private var messagesBackUnreadDivider: some View {
        Rectangle()
            .fill(adaptiveTopInk.opacity(0.14))
            .frame(width: 0.7, height: 18)
            .transition(
                .scale(scale: 0.45)
                    .combined(with: .opacity)
            )
            .accessibilityHidden(true)
    }

    private func messagesBackUnreadButton(count: Int) -> some View {
        Button {
            unreadPresentation.beginReading()
            clearVisibleUnreadProgress()
            scrollTick += 1
        } label: {
            messagesBackUnreadLabel(count: count)
        }
        .buttonStyle(
            ChatHeaderButtonStyle(ink: adaptiveTopInk)
        )
        .accessibilityLabel(
            Tr("未读消息") + " "
                + UnreadBadgeText.value(count)
        )
        .transition(
            .asymmetric(
                insertion: .move(edge: .leading)
                    .combined(with: .opacity)
                    .combined(with: .scale(
                        scale: 0.82,
                        anchor: .leading
                    )),
                removal: .opacity
                    .combined(with: .scale(
                        scale: 0.86,
                        anchor: .leading
                    ))
            )
        )
    }

    private func messagesBackUnreadLabel(count: Int) -> some View {
        Text(UnreadBadgeText.value(count))
            .font(systemTextFont(
                17,
                .semibold,
                relativeTo: .body
            ))
            .monospacedDigit()
            .foregroundStyle(adaptiveTopInk)
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .appleNumericTextTransition()
            .padding(.horizontal, 11)
            .frame(minWidth: 32)
            .frame(height: ChatChromeMetrics.headerControl)
            .contentShape(Rectangle())
    }

    private func showTime(for message: Message) -> Bool {

        guard let index = indexOf(message) else { return false }
        if index == 0 { return true }
        return TimeFmt.minutesBetween(messages[index - 1].createdAt, message.createdAt) >= 5
    }

    private func animateStarWhisper(_ messageId: String) {
        guard !messageId.isEmpty else { return }
        patAnimationTask?.cancel()
        patAnimatingId = messageId
        patAnimationTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_100_000_000)
            guard !Task.isCancelled, patAnimatingId == messageId else { return }
            patAnimatingId = nil
        }
    }

    private var quickBar: some View {
        let chips = quickChips
        return Group {
            if chips.count <= 7 {
                HStack(spacing: 0) {
                    ForEach(chips) { c in quickChip(c) }
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(chips) { c in
                            quickChip(c)
                                .frame(width: 56)
                        }
                    }
                    .padding(.horizontal, 8)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity)
    }

    private var quickChips: [QuickChip] {
        let list = app.quickChips.filter { $0.enabled }
        return list.isEmpty ? QuickChip.defaults : list
    }

    private var plusIcon: some View {
        Image(systemName: "plus")
            .font(.system(size: 18.5, weight: .medium))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(
                ChatTheme.usesClearGlass
                    ? Color(hex: 0x0A0B0C)
                    : (showPlusDrawer ? adaptiveTopAccent : adaptivePlusInk)
            )
            .frame(width: 28, height: 28)
            .rotationEffect(.degrees(showPlusDrawer ? 45 : 0))
            .scaleEffect(
                plusControlPressed && !reduceMotion
                    ? 0.88
                    : (showPlusDrawer ? 1.025 : 1)
            )
            .offset(y: plusControlPressed ? 0.3 : 0)
            .opacity(plusControlPressed ? 0.78 : 1)
            .animation(
                reduceMotion
                    ? nil
                    : .interactiveSpring(
                        response: 0.30,
                        dampingFraction: 0.68,
                        blendDuration: 0.04
                    ),
                value: showPlusDrawer
            )
            .animation(
                reduceMotion
                    ? nil
                    : (plusControlPressed
                        ? .easeOut(duration: 0.07)
                        : .interactiveSpring(
                            response: 0.32,
                            dampingFraction: 0.58,
                            blendDuration: 0.04
                        )),
                value: plusControlPressed
            )
            .contentShape(Circle())
    }

    private func quickChip(_ c: QuickChip) -> some View {
        let symbol = quickChipSymbol(c.action)
        let title = chatEntryLabel(c.label, action: c.action)
        return Button {
            switch c.action {
            case "photo": showPhoto = true
            case "camera": showCamera = true
            case "location": showSendLocation = true
            case "file": openFilePicker()
            case "transfer": showTransfer = true
            case "redpacket": showSendRedPacket = true
            case "card": showPickCard = true

            default:
                handlePlus(PlusItem(id: c.id, label: c.label, icon: c.action,
                                    action: c.action, enabled: true))
            }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 24, weight: .medium))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(quickChipInk)
                .shadow(color: composerUsesLightInk
                        ? Color.black.opacity(0.40)
                        : Color.clear,
                        radius: 1.2, x: 0, y: 0.8)
                .frame(maxWidth: .infinity)
                .frame(height: ChatChromeMetrics.hitTarget)
                .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .frame(maxWidth: .infinity)
        .buttonStyle(QuickIconButtonStyle(ink: quickChipInk))
        .accessibilityLabel(Text(title))
        .help(title)
    }

    private var quickChipInk: Color {
        composerUsesLightInk ? Color.white : Color(hex: 0x161616)
    }

    private func quickChipSymbol(_ action: String) -> String {
        switch action {
        case "photo":
            return "photo.fill"
        case "camera":
            return "camera.fill"
        case "handwriting":
            return "scribble.variable"
        case "doodle":
            return "paintbrush.pointed.fill"
        case "location":
            return "location.fill"
        case "file":
            return "doc.fill"
        case "transfer":
            return "banknote.fill"
        case "redpacket":
            return "gift.fill"
        case "card":
            return "person.crop.rectangle.fill"
        case "gift":
            return "gift.fill"
        case "music":
            return "music.note.list"
        case "videocall":
            return "video.fill"
        case "voice":
            return "waveform.circle.fill"
        case "favorite":
            return "star.fill"
        default:
            return "plus.circle.fill"
        }
    }

    private var sysTeamToolsBar: some View {
        Button {
            focused = false
            sysToolsPage = .tools
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "wrench.and.screwdriver.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(C.green)
                    .frame(width: 30, height: 30)
                    .background(C.green.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(Tr("自助工具"))
                        .font(pf(13.5, .semibold))
                        .foregroundColor(C.label)
                    Text(Tr("改密码 · 登录设备 · 找回 · 安全"))
                        .font(pf(10))
                        .foregroundColor(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Chevron(size: 8, line: 1.5, color: C.subLabel)
            }
            .padding(.horizontal, 12)
            .frame(height: 46)
            .background(C.cardBg.opacity(0.96))
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous)
                .stroke(ChatTheme.separator, lineWidth: 0.6))
            .padding(.horizontal, 12)
            .padding(.bottom, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle())
    }

    @ViewBuilder
    private func sysToolsPageView(_ page: SysPage) -> some View {
        switch page {
        case .tools:
            SysToolsView { key in
                sysToolsPage = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    sysToolsPage = chatSysDestination(for: key)
                }
            }
        case .support:
            SupportView()
        case .kefu:
            KefuPage()
        case .security:
            AccountSecurityView()
        case .devices:
            LoginDevicesView()
        case .safety:
            AccountSafetyCenterView()
        case .feedback:
            FeedbackView()
        case .delete:
            DeleteAccountView()
        }
    }

    private func chatSysDestination(for key: String) -> SysPage {
        switch key {
        case "pwd": return .security
        case "devices": return .devices
        case "support": return .support
        case "safety": return .safety
        case "feedback": return .feedback
        case "delete": return .delete
        default: return .kefu
        }
    }

    @ViewBuilder
    private var composer: some View {
        switch relationshipComposerState {
        case .blocked, .removed, .requested, .verification, .banned:
            relationshipLockedComposer(relationshipComposerState)
        case .open:
            if mutedForMe {
                mutedComposer
            } else {
                activeComposer
            }
        }
    }

    private var peerId: String {
        (chat.memberIds ?? []).first(where: { $0 != myId }) ?? ""
    }

    private var composerInputLocked: Bool {
        relationshipComposerState.isLocked
    }

    private var lockedDangerInk: Color {
        scheme == .dark ? Color(hex: 0xFF6B73) : AppSemanticColor.danger
    }

    private var lockedWarningInk: Color {
        scheme == .dark ? Color(hex: 0xE3B464) : Color(hex: 0xB7791F)
    }

    private var relationshipComposerState: ChatRelationshipComposerState {
        guard !isGroup, !peerId.isEmpty else { return .open }
        if peerIsBlockedByMe { return .blocked }
        if peerBanned { return .banned }
        if app.isFriendRemoved(peerId)
            || localRelationshipEnded
            || serverPeerRelation == "deleted" {
            return serverPeerRelation == "requested" ? .requested : .removed
        }
        if !isFriendPeer { return .verification }
        return .open
    }

    @discardableResult
    private func relationshipAllowsSending() -> Bool {
        guard !composerInputLocked else {
            if panel != .none { panel = .none }
            if showFullComposer { showFullComposer = false }
            if sendAfterFullComposer { sendAfterFullComposer = false }
            return false
        }
        return true
    }

    private var isFriendPeer: Bool {
        guard !isGroup, !peerId.isEmpty else { return true }
        if (chat.bot ?? "").isEmpty == false || (chat.oaId ?? "").isEmpty == false { return true }
        if app.isFriendRemoved(peerId) { return false }
        if serverPeerRelation == "deleted" { return false }
        if localRelationshipEnded { return false }
        if app.contacts.contains(where: { $0.id == peerId }) { return true }
        if serverPeerRelation == "friend" || serverPeerRelation == "self" { return true }
        /* 关系没核对完之前不能先放输入框，否则删除或拉黑后的首帧会绕过。
           核对完成后再保留服务端限定的陌生人消息额度（默认 5 条）。 */
        guard peerRelationChecked else { return false }
        return serverPeerRelation == "none"
            || serverPeerRelation == "requested"
            || serverPeerRelation == "incoming"
    }

    private var localRelationshipEnded: Bool {
        for message in messages.reversed() {
            let body = message.body
            if body.contains("你们已成为朋友")
                || body.contains("已成为好友") {
                return false
            }
            if body.contains("你们已解除好友关系")
                || body.contains("解除朋友关系") {
                return true
            }
        }
        return false
    }

    private func refreshPeerRelation() async {
        guard !isGroup,
              !peerId.isEmpty,
              (chat.bot ?? "").isEmpty,
              (chat.oaId ?? "").isEmpty else {
            peerRelationChecked = true
            return
        }
        let requestedPeer = peerId
        guard let user = try? await API.shared.user(id: requestedPeer) else {
            if requestedPeer == peerId {
                peerRelationChecked = true
            }
            return
        }
        guard requestedPeer == peerId else { return }
        serverPeerRelation = user.relation
        peerBanned = user.banned == true
        peerBanReason = user.banReason?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if user.relation == "deleted" {
            if !app.isFriendRemoved(requestedPeer) {
                app.applyFriendRemoved(userId: requestedPeer)
            }
        } else if user.relation == "friend" {
            app.applyFriendAccepted(user)
        }
        if !unblockRequestBusy,
           let meta = try? await API.shared.friendMeta(userId: requestedPeer),
           requestedPeer == peerId,
           let blocked = meta.block,
           blocked || !app.isFriendBlocked(requestedPeer) {
            app.applyFriendBlocked(
                userId: requestedPeer,
                blocked: blocked
            )
        }
        if requestedPeer == peerId {
            peerRelationChecked = true
        }
    }

    @ViewBuilder
    private func relationshipLockedComposer(
        _ state: ChatRelationshipComposerState
    ) -> some View {
        switch state {
        case .blocked:
            if unblockConfirmationPending {
                lockedComposerShell(
                    title: Tr("移出黑名单？"),
                    detail: Tr("移出后对方可以继续给你发消息。"),
                    semantic: lockedDangerInk
                ) {
                    unblockConfirmationControls(
                        semantic: lockedDangerInk
                    )
                }
            } else {
                lockedComposerShell(
                    title: Tr("你已将对方加入黑名单"),
                    detail: Tr("对方无法给你发消息。移出黑名单后才能继续聊天。"),
                    semantic: lockedDangerInk
                ) {
                    compactLockedAction(
                        Tr("移出黑名单"),
                        semantic: lockedDangerInk
                    ) {
                        beginUnblockConfirmation()
                    }
                }
            }
        case .removed:
            lockedComposerShell(
                title: Tr("你们已解除朋友关系"),
                detail: Tr("输入框已锁定。发送朋友验证申请，对方通过后才能继续聊天。"),
                semantic: lockedWarningInk
            ) {
                compactLockedAction(
                    Tr("发送验证"),
                    semantic: lockedWarningInk
                ) {
                    showApply = true
                }
            }
        case .requested:
            lockedComposerShell(
                title: Tr("已发送朋友验证"),
                detail: Tr("等待对方通过验证后即可继续聊天。"),
                semantic: lockedWarningInk
            ) {
                EmptyView()
            }
        case .verification:
            lockedComposerShell(
                title: Tr("你们还不是朋友"),
                detail: Tr("输入框已锁定。发送朋友验证申请，对方通过后才能继续聊天。"),
                semantic: lockedWarningInk
            ) {
                compactLockedAction(
                    Tr("发送验证"),
                    semantic: lockedWarningInk
                ) {
                    showApply = true
                }
            }
        case .banned:
            lockedComposerShell(
                title: Tr("对方账号已被管理员封禁"),
                detail: peerBanReason.isEmpty
                    ? Tr("暂时无法发送消息")
                    : Tr("原因：") + peerBanReason,
                semantic: lockedDangerInk
            ) {
                EmptyView()
            }
        case .open:
            EmptyView()
        }
    }

    private func lockedComposerShell<Accessory: View>(
        title: String,
        detail: String,
        semantic: Color,
        @ViewBuilder accessory: () -> Accessory
    ) -> some View {
        let titleInk = ChatTheme.preset.panelInk
        let detailInk = ChatTheme.preset.panelSecondaryInk
        return HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .center, spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(semantic)
                        .accessibilityHidden(true)
                    Text(title)
                        .font(pf(14, .semibold))
                        .foregroundColor(titleInk)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(detail)
                    .font(pf(12))
                    .foregroundColor(detailInk)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .layoutPriority(1)
            Spacer(minLength: 4)
            accessory()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 56)
        .background {
            ZStack {
                ChatTheme.composerBg
                LinearGradient(
                    colors: [
                        semantic.opacity(scheme == .dark ? 0.11 : 0.075),
                        Color.clear
                    ],
                    startPoint: .bottom,
                    endPoint: .top
                )
            }
            .contentShape(Rectangle())
            .onTapGesture { }
        }
        .overlay(alignment: .top) { HairLine() }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(semantic.opacity(scheme == .dark ? 0.86 : 0.72))
                .frame(height: 2)
        }
        .accessibilityElement(children: .contain)
    }

    private func compactLockedAction(
        _ title: String,
        semantic: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(pf(12.5, .semibold))
                .foregroundColor(semantic)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .padding(.horizontal, 10)
                .frame(height: 32)
                .background(
                    semantic.opacity(scheme == .dark ? 0.16 : 0.10),
                    in: Capsule(style: .continuous)
                )
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(semantic.opacity(0.26), lineWidth: 0.6)
                }
        }
        .buttonStyle(XDesignPressStyle(scale: 0.96))
        .accessibilityLabel(title)
    }

    private func unblockConfirmationControls(
        semantic: Color
    ) -> some View {
        HStack(spacing: 6) {
            Button {
                resetUnblockConfirmation()
            } label: {
                Text(Tr("取消"))
                    .font(pf(12.5, .medium))
                    .foregroundColor(ChatTheme.preset.panelInk)
                    .lineLimit(1)
                    .padding(.horizontal, 9)
                    .frame(height: 32)
                    .background(
                        (scheme == .dark
                         ? Color.white
                         : Color.black).opacity(0.08),
                        in: Capsule(style: .continuous)
                    )
            }
            .buttonStyle(XDesignPressStyle(scale: 0.96))
            .disabled(unblockRequestBusy)

            Button {
                confirmUnblock()
            } label: {
                Group {
                    if unblockRequestBusy {
                        ProgressView()
                            .scaleEffect(0.66)
                            .frame(width: 24, height: 20)
                    } else {
                        Text(Tr("确认移出"))
                            .font(pf(12.5, .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                }
                .foregroundColor(semantic)
                .padding(.horizontal, 10)
                .frame(height: 32)
                .background(
                    semantic.opacity(unblockConfirmationArmed ? 0.18 : 0.08),
                    in: Capsule(style: .continuous)
                )
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(
                            semantic.opacity(unblockConfirmationArmed ? 0.36 : 0.15),
                            lineWidth: 0.6
                        )
                }
            }
            .buttonStyle(XDesignPressStyle(scale: 0.96))
            .disabled(!unblockConfirmationArmed || unblockRequestBusy)
            .opacity(unblockConfirmationArmed || unblockRequestBusy ? 1 : 0.56)
            .accessibilityLabel(Tr("确认移出黑名单"))
        }
    }

    private func beginUnblockConfirmation() {
        guard !unblockRequestBusy else { return }
        SystemHaptics.selection()
        unblockConfirmationPending = true
        unblockConfirmationArmed = false
        unblockConfirmationToken &+= 1
        let token = unblockConfirmationToken
        let targetPeer = peerId
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 420_000_000)
            guard !Task.isCancelled,
                  unblockConfirmationToken == token,
                  unblockConfirmationPending,
                  peerId == targetPeer,
                  app.isFriendBlocked(targetPeer) else { return }
            unblockConfirmationArmed = true
        }
    }

    private func resetUnblockConfirmation() {
        unblockConfirmationToken &+= 1
        unblockConfirmationPending = false
        unblockConfirmationArmed = false
        unblockRequestBusy = false
    }

    private func confirmUnblock() {
        guard unblockConfirmationPending,
              unblockConfirmationArmed,
              !unblockRequestBusy else { return }
        let targetPeer = peerId
        guard !targetPeer.isEmpty else { return }
        SystemHaptics.selection()
        unblockRequestBusy = true
        Task { @MainActor in
            let saved = await API.shared.setFriendMeta(
                userId: targetPeer,
                block: false
            )
            guard targetPeer == peerId else { return }
            guard saved else {
                resetUnblockConfirmation()
                app.show(Tr("没保存上，再试一次"))
                return
            }
            app.applyFriendBlocked(userId: targetPeer, blocked: false)
            resetUnblockConfirmation()
            await app.loadContacts()
            await app.loadChats()
            app.show(Tr("已移出黑名单"), tone: .success)
        }
    }

    private func sendApply() {
        let note = applyNote.trimmingCharacters(in: .whitespaces)
        Task {
            do {
                let result = try await API.shared.addFriend(
                    userId: peerId,
                    note: note.isEmpty ? ("我是" + (app.me?.nickname ?? "")) : note)
                if result.accepted {
                    if let user = result.friend ?? app.contact(for: peerId) {
                        app.applyFriendAccepted(user)
                    }
                    serverPeerRelation = "friend"
                    await app.loadChats()
                    app.show(Tr("你们已经是朋友了"))
                } else {
                    serverPeerRelation = "requested"
                    peerRelationChecked = true
                    app.show(Tr("已发送朋友验证"))
                }
            } catch {
                app.show((error as? APIError)?.errorDescription ?? Tr("发送失败"))
            }
        }
    }

    private var mutedForMe: Bool {
        let c = liveChat
        guard c.type == "group" else { return false }
        if c.meMuted == true { return true }

        return c.muteAll == true && c.ownerId != myId
    }

    private var liveChat: Chat { app.chats.first(where: { $0.id == chat.id }) ?? chat }

    private var mutedComposerInk: Color {
        scheme == .dark ? C.subLabel : Color(hex: 0x191919)
    }

    private var mutedComposer: some View {
        HStack(spacing: 8) {
            Image(systemName: "speaker.slash.fill")
                .font(.system(size: 15))
                .foregroundColor(mutedComposerInk)
            Text(liveChat.meMuted == true
                 ? Tr("你已被群主禁言，暂时不能发言")
                 : Tr("全员禁言中，只有群主可以发言"))
                .font(pf(14))
                .foregroundColor(mutedComposerInk)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity)
        .frame(height: ChatComposerMetrics.textFieldMinHeight)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Rectangle()),
                showsEdge: false,
                tint: scheme == .dark
                    ? Color.black.opacity(0.30)
                    : nil
            )
            .ignoresSafeArea(edges: .bottom)
        }
    }

    private var composerMaxHeight: CGFloat {
        if L.width > L.height {
            return min(92, max(64, L.height * 0.22))
        }
        return min(156, max(112, L.height * 0.20))
    }

    private var chatFloatingComposerClearance: CGFloat {
        let ceiling = max(180, L.height - max(64, L.safeTop) - 72)
        return min(ceiling, max(72, chatComposerOverlayHeight + 8))
    }

    private var chatUnreadJumpCount: Int {
        unreadPresentation.count
    }

    private func revealChatJumpCapsule(
        hideAfter: UInt64
    ) {
        chatJumpHideTask?.cancel()
        if !chatJumpCapsuleVisible {
            withAnimation(
                reduceMotion
                    ? nil
                    : .easeOut(duration: 0.16)
            ) {
                chatJumpCapsuleVisible = true
            }
        }
        chatJumpHideTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: hideAfter)
            guard !Task.isCancelled else { return }
            hideChatJumpCapsule()
        }
    }

    private func hideChatJumpCapsule() {
        chatJumpHideTask?.cancel()
        chatJumpHideTask = nil
        guard chatJumpCapsuleVisible else { return }
        withAnimation(
            reduceMotion
                ? nil
                : .easeOut(duration: 0.18)
        ) {
            chatJumpCapsuleVisible = false
        }
    }

    private var chatJumpPillHeight: CGFloat {
        L.width > L.height ? 38 : 44
    }

    private var chatJumpTrailingInset: CGFloat {
        if L.width > L.height {
            return max(8, L.safeRight - 28)
        }
        return L.safeRight
    }

    private var composerInputHeight: CGFloat {
        (voiceMode || recorder.recording)
            ? ChatComposerMetrics.textFieldMinHeight
            : max(ChatComposerMetrics.textFieldMinHeight, inputBoxHeight)
    }

    private var composerIsEmpty: Bool {
        input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && draftImages.isEmpty
    }

    private var composerCanExpand: Bool {
        guard !voiceMode, !recorder.recording else { return false }
        let trimmed = input.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        return trimmed.contains("\n")
            || trimmed.count >= 64
            || inputBoxHeight
                > ChatComposerMetrics.textFieldMinHeight + 0.5
    }

    private var composerDockShape: RoundedRectangle {
        let singleLineDockHeight = ChatComposerMetrics.textFieldMinHeight
            + ChatComposerMetrics.innerVerticalPadding * 2
        let singleLine = composerInputHeight
            <= ChatComposerMetrics.textFieldMinHeight + 0.5
        let radius = singleLine
            ? singleLineDockHeight / 2
            : min(22, max(18, composerInputHeight * 0.42))
        return RoundedRectangle(cornerRadius: radius, style: .continuous)
    }

    private var draftImagesBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(draftImages.indices, id: \.self) { index in
                    ZStack(alignment: .topLeading) {
                        Image(uiImage: draftImages[index])
                            .resizable()
                            .scaledToFill()
                            .frame(width: 68, height: 68)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                        Text("\(index + 1)")
                            .font(.system(size: 9.5, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(width: 18, height: 18)
                            .background(Circle().fill(Color.black.opacity(0.54)))
                            .padding(4)
                    }
                    .overlay(alignment: .topTrailing) {
                        Button {
                            guard draftImages.indices.contains(index) else { return }
                            withAnimation(.spring(response: 0.26, dampingFraction: 0.82)) {
                                draftImages.remove(at: index)
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 18, height: 18)
                                .background(Circle().fill(Color.black.opacity(0.62)))
                        }
                        .buttonStyle(XDesignPressStyle())
                        .xHitExpansion(13)
                        .padding(3)
                        .accessibilityLabel(Tr("移除这张照片"))
                    }
                }

                Button { showPhoto = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 21, weight: .medium))
                        .foregroundColor(composerUsesLightInk ? .white : C.label)
                        .frame(width: 46, height: 68)
                        .contentShape(Rectangle())
                }
                .buttonStyle(XDesignPressStyle())
                .accessibilityLabel(Tr("继续添加照片"))
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 6)
        .animation(.spring(response: 0.26, dampingFraction: 0.82), value: draftImages.count)
    }

    private func animateComposerFocus(_ focused: Bool) {
        composerTapBounce.pulseFocus(
            focused,
            reduceMotion: reduceMotion
        )
    }

    private func animateComposerTapBounce() {
        composerTapBounce.pulse(reduceMotion: reduceMotion)
    }

    private func finishFullComposer(sendAfter: Bool) {
        sendAfterFullComposer = sendAfter
        withAnimation(
            reduceMotion
                ? nil
                : .interactiveSpring(
                    response: 0.46,
                    dampingFraction: 0.86,
                    blendDuration: 0.08
                )
        ) {
            showFullComposer = false
        }
        guard sendAfter else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
            guard sendAfterFullComposer else { return }
            sendAfterFullComposer = false
            if draftImages.isEmpty {
                sendText()
            } else {
                sendDraftImages()
            }
        }
    }

    private func animateVoiceHold(_ pressed: Bool) {
        composerTapBounce.setVoiceHold(
            pressed,
            reduceMotion: reduceMotion
        )
    }

    private func animateComposerSend() {
        composerTapBounce.pulseSend(reduceMotion: reduceMotion)
    }

    private var plusDrawerOverlay: PlusDrawerOverlay {
        PlusDrawerOverlay(
            motion: plusDrawerMotion,
            restingHeight: plusDrawerRestingHeight,
            expandedHeight: plusDrawerExpandedHeight,
            bottomInset: L.safeBottom,
            items: plusItems,
            store: recentPhotos,
            onTap: { item in
                pendingPlusDrawerAction = .item(item)
                closeComposerPlusDrawer(runPending: true)
            },
            onLongPress: { item in
                guard (item.action ?? "").lowercased()
                    == "camera" else { return false }
                pendingPlusDrawerAction = .longPress(item)
                closeComposerPlusDrawer(runPending: true)
                return true
            },
            onPickPhoto: { image in
                pendingPlusDrawerAction = .pickPhoto(image)
                closeComposerPlusDrawer(runPending: true)
            },
            onOpenLibrary: {
                pendingPlusDrawerAction = .openLibrary
                closeComposerPlusDrawer(runPending: true)
            },
            onDismiss: {
                closeComposerPlusDrawer(runPending: false)
            }
        )
    }

    private func presentLandscapeGiftPane() {
        guard containedInLandscapePane,
              let landscapePresentationRouter
        else {
            panel = .gift
            return
        }
        landscapePresentationRouter.present(
            id: giftPresentationID,
            content: AnyView(
                ChatLandscapeGiftPane(
                    gifts: gifts
                ) { gift in
                    let payload =
                        "{\"id\":\"\(gift.id)\",\"name\":\"\(gift.name ?? "礼物")\",\"icon\":\"\(gift.icon ?? "🎁")\",\"price\":\(Int(gift.price ?? 0))}"
                    send(kind: "gift", content: payload)
                    landscapePresentationRouter.dismiss(
                        id: giftPresentationID
                    )
                }
            ),
            showsBackButton: true
        ) {
            panel = .none
        }
    }

    private func presentLandscapeEmojiPane() {
        guard containedInLandscapePane,
              let landscapePresentationRouter
        else {
            panel = .emoji
            return
        }
        focused = false
        panel = .emoji
        landscapePresentationRouter.present(
            id: emojiPresentationID,
            content: AnyView(
                ChatLandscapeEmojiPane(
                    draft: $input,
                    mine: myStickers,
                    onSend: {
                        sendText()
                        closeLandscapeEmojiPane()
                    },
                    onDelete: {
                        composerBridge.deleteBackward()
                    },
                    onInsert: {
                        composerBridge.insert($0)
                    },
                    onSendSticker: { path in
                        sendSticker(path)
                        closeLandscapeEmojiPane()
                    },
                    onOpenStore: {
                        closeLandscapeEmojiPane()
                        showStickerStore = true
                    },
                    onCaptureSticker: {
                        closeLandscapeEmojiPane()
                        showCaptureSticker = true
                    },
                    onClose: {
                        closeLandscapeEmojiPane()
                    }
                )
            ),
            showsBackButton: false
        ) {
            panel = .none
            emojiPanelExpanded = false
        }
    }

    private func closeLandscapeEmojiPane() {
        panel = .none
        emojiPanelExpanded = false
        landscapePresentationRouter?.dismiss(
            id: emojiPresentationID
        )
    }

    private func presentLandscapeCallChoice() {
        guard let landscapePresentationRouter else {
            showCallChoice = true
            return
        }
        let choice = BottomChoiceSheet(
            title: Tr("音视频通话"),
            headerSymbol: "phone.and.video",
            items: [
                BottomChoiceItem(
                    id: "voice",
                    title: Tr("语音通话"),
                    detail: Tr("只使用声音与小星通话"),
                    symbol: "phone.fill"
                ),
                BottomChoiceItem(
                    id: "video",
                    title: Tr("视频通话"),
                    detail: Tr("使用摄像头与小星通话"),
                    symbol: "video.fill"
                )
            ]
        ) { selected in
            landscapePresentationRouter.dismiss(
                id: callChoicePresentationID
            )
            startRealCall(video: selected == "video")
        }
        landscapePresentationRouter.present(
            id: callChoicePresentationID,
            content: AnyView(choice),
            showsBackButton: true
        ) {}
    }

    private func toggleComposerPlus() {
        if showPlusDrawer {
            UISelectionFeedbackGenerator().selectionChanged()
            pendingPlusDrawerAction = nil
            closeComposerPlusDrawer(runPending: false)
            return
        }
        openComposerPlusDrawer()
    }

    private func openComposerPlusDrawer() {
        guard !showPlusDrawer, !composerInputLocked else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        pendingPlusDrawerAction = nil
        panel = .none
        plusButtonDragging = false
        if focused {
            focused = false
            DispatchQueue.main.async {
                if !composerInputLocked {
                    presentComposerPlusDrawer()
                }
            }
        } else {
            presentComposerPlusDrawer()
        }
    }

    private var plusDrawerRestingHeight: CGFloat {
        let available = max(300, L.height - L.safeTop - 72)
        return min(available, max(246, L.height * 0.30))
    }

    private var plusDrawerCommitThreshold: CGFloat {
        plusDrawerRestingHeight * 0.38
    }

    private var plusDrawerExpandedHeight: CGFloat {
        if L.width > L.height {
            return max(plusDrawerRestingHeight, L.height)
        }
        let chrome = L.safeTop
            + max(44, chatHeaderOverlayHeight)
            + ChatComposerMetrics.textFieldMinHeight
            + ChatComposerMetrics.outerVerticalPadding * 2
            + 8
        let available = max(plusDrawerRestingHeight, L.height - chrome)
        let ceiling = max(plusDrawerRestingHeight, L.height * 0.86)
        return min(available, ceiling)
    }

    private func presentComposerPlusDrawer() {
        plusPullThresholdReached = false
        showPlusDrawer = true
        plusDrawerMotion.prepareToPresent()
        if containedInLandscapePane,
           let landscapePresentationRouter {
            landscapePresentationRouter.present(
                id: plusDrawerPresentationID,
                content: AnyView(plusDrawerOverlay),
                showsBackButton: true
            ) {
                showPlusDrawer = false
                plusButtonDragging = false
                plusPullThresholdReached = false
            }
        }
    }

    private func closeComposerPlusDrawer(runPending: Bool) {
        plusButtonDragging = false
        plusPullThresholdReached = false
        plusDrawerMotion.requestDismiss {
            showPlusDrawer = false
            if containedInLandscapePane {
                landscapePresentationRouter?.dismiss(
                    id: plusDrawerPresentationID
                )
            }
            if runPending {
                runPendingPlusDrawerAction()
            }
        }
    }

    private func runPendingPlusDrawerAction() {
        guard let action = pendingPlusDrawerAction else { return }
        pendingPlusDrawerAction = nil
        switch action {
        case .item(let item):
            handlePlus(item)
        case .longPress(let item):
            if !handlePlusLong(item) {
                handlePlus(item)
            }
        case .pickPhoto(let image):
            stageDraftImages([image])
        case .openLibrary:
            showPhoto = true
        }
    }

    private func toggleEmojiPanel() {
        UISelectionFeedbackGenerator().selectionChanged()
        if containedInLandscapePane {
            if panel == .emoji {
                focused = true
                closeLandscapeEmojiPane()
            } else {
                presentLandscapeEmojiPane()
            }
            return
        }
        withAnimation(
            reduceMotion
                ? nil
                : .interactiveSpring(
                    response: 0.34,
                    dampingFraction: 0.78,
                    blendDuration: 0.04
                )
        ) {
            if panel == .emoji {
                panel = .none
                focused = true
            } else {
                focused = false
                panel = .emoji
            }
        }
    }

    private var composerPlusControl: some View {
        composerPlusButton
            .frame(
                height: ChatComposerMetrics.textFieldMinHeight,
                alignment: .center
            )
    }

    private var composerPlusButton: some View {
        Button {
            guard Date() >= plusButtonDragGuardUntil else { return }
            toggleComposerPlus()
        } label: {
            plusIcon
                .frame(
                    width: ChatComposerMetrics.plusControlSide,
                    height: ChatComposerMetrics.plusControlSide
                )
                .background {
                    ChatEmojiPanelMaterial(
                        shape: AnyShape(Circle()),
                        interactive: true
                    )
                }
                .clipShape(Circle())
                .shadow(
                    color: composerFloatingShadow,
                    radius: 12,
                    x: 0,
                    y: 5
                )
                .contentShape(Circle())
        }
        .buttonStyle(
            ComposerStandaloneGlassButtonStyle(reduceMotion: reduceMotion)
        )
        .frame(
            width: ChatComposerMetrics.plusControlSide,
            height: ChatComposerMetrics.plusControlSide
        )
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .overlay {
            NativePlusPullGestureSurface(
                accessibilityLabel: Tr("更多功能"),
                accessibilityHint: Tr("向上拖动打开附件抽屉"),
                onTap: {
                    guard Date() >= plusButtonDragGuardUntil else { return }
                    toggleComposerPlus()
                },
                onPressedChange: { pressed in
                    plusControlPressed = pressed
                },
                onPullBegan: beginComposerPlusPull,
                onPullChanged: updateComposerPlusPull,
                onPullEnded: endComposerPlusPull
            )
        }
        .scaleEffect(
            plusControlPressed && !reduceMotion ? 0.94 : 1
        )
        .brightness(plusControlPressed ? 0.045 : 0)
        .opacity(plusControlPressed ? 0.90 : 1)
        .animation(
            plusControlPressed
                ? .easeOut(duration: 0.07)
                : .interactiveSpring(
                    response: 0.32,
                    dampingFraction: 0.58,
                    blendDuration: 0.04
                ),
            value: plusControlPressed
        )
        .xHitExpansion()
    }

    private func beginComposerPlusPull() {
        guard !composerInputLocked, !showPlusDrawer else { return }
        plusButtonDragging = true
        plusPullThresholdReached = false
        pendingPlusDrawerAction = nil
        panel = .none
        focused = false
        showPlusDrawer = true
        plusDrawerMotion.height = 0
        plusDrawerMotion.beginExternalPull()
    }

    private func updateComposerPlusPull(
        pull: CGFloat,
        velocity: CGFloat
    ) {
        guard plusButtonDragging else { return }
        let nextHeight = min(
            plusDrawerRestingHeight,
            max(0, pull * 1.15)
        )
        plusDrawerMotion.setExternalPullHeight(nextHeight)
        let progress = nextHeight / max(1, plusDrawerCommitThreshold)
        if progress >= 1, !plusPullThresholdReached {
            plusPullThresholdReached = true
            UIImpactFeedbackGenerator(style: .light)
                .impactOccurred(intensity: 0.72)
        } else if progress < 0.72, plusPullThresholdReached {
            plusPullThresholdReached = false
        }
    }

    private func endComposerPlusPull(
        pull: CGFloat,
        velocity: CGFloat,
        cancelled: Bool
    ) {
        guard plusButtonDragging else { return }
        plusButtonDragGuardUntil = Date().addingTimeInterval(0.42)
        plusPullThresholdReached = false
        let projected = plusDrawerMotion.height
            + max(0, velocity) * 0.17
        if !cancelled, projected > plusDrawerCommitThreshold {
            plusButtonDragging = false
            plusDrawerMotion.settleExternalPull(
                to: plusDrawerRestingHeight,
                heightVelocity: velocity
            )
        } else {
            plusDrawerMotion.cancelExternalPull()
            closeComposerPlusDrawer(runPending: false)
        }
    }

    private var activeComposer: some View {
        VStack(spacing: 0) {

            if let draft = reEditDraft {
                ReEditDraftBanner(
                    text: draft,
                    onEdit: {
                        UISelectionFeedbackGenerator()
                            .selectionChanged()
                        input = draft
                        quote = nil
                        panel = .none
                        withAnimation(
                            reduceMotion
                                ? nil
                                : .interactiveSpring(
                                    response: 0.34,
                                    dampingFraction: 0.82
                                )
                        ) {
                            reEditDraft = nil
                        }
                        focused = true
                    },
                    onDismiss: {
                        UISelectionFeedbackGenerator()
                            .selectionChanged()
                        withAnimation(
                            reduceMotion
                                ? nil
                                : .easeOut(duration: 0.18)
                        ) {
                            reEditDraft = nil
                        }
                    }
                )
                .padding(
                    .horizontal,
                    ChatComposerMetrics.outerHorizontalPadding + 2
                )
                .padding(.top, 8)
                .padding(.bottom, 6)
                .transition(
                    .move(edge: .bottom)
                        .combined(with: .opacity)
                )
            }

            if !draftImages.isEmpty {
                draftImagesBar
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if let q = quote {
                inlineQuotePreview(q)
                    .padding(.horizontal,
                             ChatComposerMetrics.outerHorizontalPadding + 2)
                    .padding(.bottom, 6)
                    .transition(
                        .opacity.combined(with: .move(edge: .bottom))
                    )
            }

            HStack(alignment: .bottom,
                   spacing: ChatComposerMetrics.rowSpacing) {

                composerPlusControl

                HStack(alignment: .bottom, spacing: 0) {
                    HStack(alignment: .bottom, spacing: 0) {
                        if voiceMode {

                        Group {
                            if let url = pendingVoiceURL {
                                let previewID = "pending-\(url.lastPathComponent)"
                                HStack(spacing: 8) {
                                    Button {
                                        voicePlayer.toggle(id: previewID, url: url)
                                    } label: {
                                        Image(systemName: voicePlayingID == previewID
                                              ? "stop.fill" : "play.fill")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundStyle(OrbitTheme.jadeDeep)
                                            .frame(width: 30, height: 30)
                                            .background(Circle().fill(OrbitTheme.jadeDeep.opacity(0.11)))
                                    }
                                    .buttonStyle(ComposerIconButtonStyle(
                                        ink: OrbitTheme.jadeDeep,
                                        active: voicePlayingID == previewID
                                    ))
                                    .xHitExpansion()

                                    PendingVoiceWaveform(
                                        samples: pendingVoiceWaveform,
                                        active: voicePlayingID == previewID
                                    )
                                    .frame(width: 116, height: 24)

                                    Text(String(format: "%d:%02d",
                                                pendingVoiceSeconds / 60,
                                                pendingVoiceSeconds % 60))
                                        .font(.system(size: 12.5, weight: .semibold,
                                                     design: .monospaced))
                                        .foregroundStyle(composerUtilityInk)
                                        .monospacedDigit()

                                    Spacer(minLength: 0)

                                    Button {
                                        discardPendingVoice()
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(composerUtilityInk)
                                            .frame(width: 30, height: 30)
                                    }
                                    .buttonStyle(ComposerIconButtonStyle(
                                        ink: composerUtilityInk,
                                        active: false
                                    ))
                                    .xHitExpansion()
                                    .accessibilityLabel(Tr("取消"))

                                    Button {
                                        sendPendingVoice()
                                    } label: {
                                        XingyanSendButtonSurface(
                                            side: 32,
                                            clearGlass:
                                                ChatTheme.usesClearGlass,
                                            imessage: true
                                        )
                                    }
                                    .buttonStyle(ComposerSendButtonStyle())
                                    .xHitExpansion()
                                    .accessibilityLabel(Tr("发送"))
                                }
                            } else if recorder.recording {
                                HStack(spacing: 8) {
                                    VoiceRecorderMeterView(
                                        meter: recorder.meter,
                                        active: !recorder.willCancel,
                                        tint: recorder.willCancel
                                            ? C.red
                                            : OrbitTheme.jadeDeep,
                                        waveWidth: 92,
                                        waveHeight: 24
                                    )

                                    Text(String(format: "%d:%02d",
                                                recorder.seconds / 60,
                                                recorder.seconds % 60))
                                        .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(composerTextInk)
                                        .monospacedDigit()

                                    Spacer(minLength: 0)

                                    Text(recorder.willCancel
                                         ? Tr("上滑取消")
                                         : (recorder.willTranscribe ? Tr("松手转文字") : Tr("松手发送")))
                                        .font(pf(12.5, .semibold))
                                        .foregroundStyle(recorder.willCancel ? C.red : OrbitTheme.jadeDeep)
                                        .padding(.horizontal, 9)
                                        .frame(height: 26)
                                        .background(
                                            Capsule().fill(
                                                (recorder.willCancel ? C.red : OrbitTheme.jadeDeep).opacity(0.10)
                                            )
                                        )
                                }
                            } else {
                                HStack(spacing: 8) {
                                    ZStack {
                                        Circle()
                                            .fill(OrbitTheme.jadeDeep.opacity(0.11))
                                        if voiceStarting {
                                            Image(systemName: "waveform")
                                                .font(.system(size: 12.5,
                                                              weight: .semibold))
                                                .foregroundStyle(OrbitTheme.jadeDeep)
                                        } else {
                                            FiveBarVoiceGlyph(
                                                ink: OrbitTheme.jadeDeep
                                            )
                                            .scaleEffect(0.70)
                                        }
                                    }
                                    .frame(width: 26, height: 26)

                                    Text(voiceStarting
                                         ? Tr("正在开始录音…")
                                         : Tr("轻点说话 · 长按语音"))
                                        .font(.system(size: 15.5, weight: .medium))
                                        .foregroundColor(composerTextInk)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.horizontal,
                                 (recorder.recording || pendingVoiceURL != nil) ? 11 : 0)
                        .frame(height: composerInputHeight)
                        .background(
                            pendingVoiceURL != nil
                            ? Color.primary.opacity(0.035)
                            : (recorder.recording
                               ? (recorder.willCancel
                                  ? C.red.opacity(0.08)
                                  : Color.primary.opacity(0.035))
                               : Color.clear),
                            in: Capsule()
                        )
                        .animation(.spring(response: 0.28, dampingFraction: 0.90),
                                   value: voiceMode)
                        .contentShape(Rectangle())
                        .accessibilityLabel(
                            Tr("轻点说话发送")
                        )
                        .accessibilityHint(
                            Tr("长按可发送语音消息")
                        )

                        .scaleEffect(pressStart != nil ? 0.965 : 1)
                        .opacity(pressStart != nil ? 0.86 : 1)
                        .animation(.spring(response: 0.20, dampingFraction: 0.68), value: pressStart)
                        .simultaneousGesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { v in
                                    guard pendingVoiceURL == nil else { return }
                                    if recorder.recording {
                                        recorder.drag(v.translation.height)
                                        return
                                    }

                                    guard pressStart == nil else { return }
                                    voiceHoldActive = true
                                    let holdToken = UUID()
                                    voiceHoldToken = holdToken
                                    pressStart = Date()
                                    animateVoiceHold(true)
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                                        guard voiceHoldToken == holdToken,
                                              voiceHoldActive,
                                              !recorder.recording else { return }
                                        voiceStarting = true
                                        focused = false
                                        panel = .none
                                        Task { @MainActor in
                                            let started = await recorder.begin()
                                            voiceStarting = false
                                            guard started else { return }
                                            if voiceHoldToken != holdToken || !voiceHoldActive {
                                                // The finger was released while AVAudioSession
                                                // was still starting. Finish the recorder as
                                                // soon as it becomes real, instead of leaving it
                                                // running with no finger on screen.
                                                finishVoice()
                                            } else {
                                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                            }
                                        }
                                    }
                                }
                                .onEnded { _ in
                                    guard pendingVoiceURL == nil else { return }
                                    let holdDuration = pressStart.map {
                                        Date().timeIntervalSince($0)
                                    } ?? 1
                                    let wasStarting = voiceStarting
                                    voiceHoldActive = false
                                    voiceHoldToken = UUID()
                                    pressStart = nil
                                    animateVoiceHold(false)
                                    voiceStarting = false
                                    guard recorder.recording else {
                                        if holdDuration < 0.22, !wasStarting {
                                            SystemHaptics.selection()
                                            showVoiceSend = true
                                        }
                                        return
                                    }

                                    if recorder.willCancel { recorder.cancel(); return }
                                    if recorder.willTranscribe {
                                        guard let got = recorder.end() else { return }
                                        transcribeToInput(got.url)
                                        return
                                    }
                                    finishVoice()
                                }
                        )
                    } else if recorder.recording {
                        HStack(spacing: 9) {
                            VoiceRecorderMeterView(
                                meter: recorder.meter,
                                active: !recorder.willCancel,
                                tint: recorder.willCancel
                                    ? C.red
                                    : OrbitTheme.jadeDeep,
                                waveWidth: 76,
                                waveHeight: 22
                            )
                            Text(String(format: "%d:%02d",
                                        recorder.seconds / 60,
                                        recorder.seconds % 60))
                                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                .foregroundStyle(composerTextInk)
                                .monospacedDigit()
                            Spacer(minLength: 0)
                            Text(recorder.willCancel ? Tr("松手取消") : Tr("松手发送"))
                                .font(pf(12.5, .medium))
                                .foregroundStyle(recorder.willCancel ? C.red : OrbitTheme.jadeDeep)
                        }
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity, minHeight: composerInputHeight)
                        .background(
                            recorder.willCancel ? C.red.opacity(0.09)
                                                : Color.primary.opacity(0.035),
                            in: RoundedRectangle(cornerRadius: 19, style: .continuous)
                        )
                    } else {
                        ChatComposerTextField(text: $input,
                                              focused: $focused,
                                              bridge: composerBridge,
                                              font: chatComposerUIFont(),
                                              tintColor: composerCaretColor,
                                              textColor: UIColor(composerTextInk),
                                              minHeight: ChatComposerMetrics.textFieldMinHeight,
                                              maxHeight: composerMaxHeight,
                                              onHeightChange: { height in
                                                  guard abs(inputBoxHeight - height) > 0.5 else { return }
                                                  withAnimation(.interactiveSpring(
                                                      response: 0.32,
                                                      dampingFraction: 0.72,
                                                      blendDuration: 0.04
                                                  )) {
                                                      inputBoxHeight = height
                                                  }
                                              },
                                              onBeginEditing: {
                                                  panel = .none
                                                  if showPlusDrawer {
                                                      pendingPlusDrawerAction = nil
                                                      closeComposerPlusDrawer(
                                                          runPending: false
                                                      )
                                                  }
                                              },
                                              onTapBounce: {
                                                  animateComposerTapBounce()
                                              })
                        .overlay(alignment: .leading) {
                            if input.isEmpty && !voiceMode && !recorder.recording {
                                Text(Tr("输入消息"))
                                    .font(Font(chatComposerUIFont()))
                                    .foregroundStyle(composerPlaceholderInk)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                                    .allowsHitTesting(false)
                            }
                        }
                        .onChange(of: input) { v in
                            reportTyping()
                            scheduleDraftSave(v)

                            if isGroup, justTypedAtSign(from: lastInputSnapshot, to: v) { openMentionPicker() }
                            lastInputSnapshot = v
                        }
                    }
                }
                .frame(height: composerInputHeight)
                .frame(maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)
                .padding(.trailing, composerCanExpand ? 28 : 0)
                .overlay(alignment: .trailing) {
                    if composerCanExpand {
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            focused = false
                            panel = .none
                            withAnimation(
                                reduceMotion
                                    ? nil
                                    : .interactiveSpring(
                                        response: 0.46,
                                        dampingFraction: 0.86,
                                        blendDuration: 0.08
                                    )
                            ) {
                                showFullComposer = true
                            }
                        } label: {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(composerUtilityInk.opacity(0.78))
                                .frame(width: 30, height: 32)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(XDesignPressStyle())
                        .xHitExpansion()
                        .padding(.trailing, 2)
                        .accessibilityLabel(Tr("展开编辑"))
                    }
                }
                composerTrailingControls
            }
                .padding(.leading, 12)
                .padding(.trailing, ChatComposerMetrics.innerHorizontalPadding)
                .padding(.vertical, ChatComposerMetrics.innerVerticalPadding)
                .background {
                    ChatEmojiPanelMaterial(
                        shape: AnyShape(composerDockShape),
                        interactive: true
                    )
                    .matchedGeometryEffect(
                        id: "composer-expanded-surface",
                        in: composerMorph,
                        isSource: !showFullComposer
                    )
                    .modifier(
                        ComposerTapBounceModifier(
                            controller: composerTapBounce,
                            baseScale: 1,
                            reduceMotion: reduceMotion
                        )
                    )
                }
                .clipShape(composerDockShape)
                .shadow(
                    color: composerFloatingShadow,
                    radius: 14,
                    x: 0,
                    y: 6
                )
            }
            .padding(.horizontal, ChatComposerMetrics.outerHorizontalPadding)
            .padding(.trailing, composerPlusDrawerInset)
            .padding(.top, ChatComposerMetrics.outerVerticalPadding)
            .padding(.bottom, ChatComposerMetrics.outerVerticalPadding)
            .animation(
                reduceMotion
                    ? nil
                    : .interactiveSpring(
                        response: 0.32,
                        dampingFraction: 0.76,
                        blendDuration: 0.04
                    ),
                value: composerIsEmpty
            )
            .animation(
                reduceMotion
                    ? nil
                    : .interactiveSpring(
                        response: 0.40,
                        dampingFraction: 0.82,
                        blendDuration: 0.04
                    ),
                value: showPlusDrawer
            )

            composerPanelSurface
        }
        .environment(
            \.colorScheme,
            ChatTheme.usesClearGlass ? .light : scheme
        )
    }

    private var composerEmojiControl: some View {
        let ink = ChatTheme.usesClearGlass
            ? Color(hex: 0x0A0B0C)
            : adaptiveEmojiInk
        return Button {
            toggleEmojiPanel()
        } label: {
            ZStack {
                if panel == .emoji {
                    Image(systemName: "keyboard")
                        .font(.system(size: 17.5, weight: .semibold))
                        .foregroundStyle(ink)
                } else {
                    ComposerQSmileGlyph(color: ink)
                }
            }
            .id(panel == .emoji)
            .transition(
                .scale(scale: 0.76, anchor: .center)
                    .combined(with: .opacity)
            )
                .frame(
                    width: ChatComposerMetrics.controlSide,
                    height: ChatComposerMetrics.controlSide
                )
                .background {
                    ChatEmojiPanelMaterial(
                        shape: AnyShape(Circle()),
                        interactive: true
                    )
                }
                .clipShape(Circle())
                .contentShape(Circle())
        }
        .buttonStyle(
            ComposerStandaloneGlassButtonStyle(
                reduceMotion: reduceMotion
            )
        )
        .xHitExpansion()
        .accessibilityLabel(Tr("表情"))
    }

    private var composerVoiceControl: some View {
        TapOrHoldButton(
            minimumHold: 0.34,
            onTap: {
                guard !recorder.recording else { return }
                UISelectionFeedbackGenerator().selectionChanged()
                withAnimation(
                    .spring(response: 0.30, dampingFraction: 0.90)
                ) {
                    focused = false
                    panel = .none
                    voiceMode = false
                    showVoiceSend = true
                }
            },
            onHold: {
                guard !recorder.recording else { return }
                withAnimation(
                    .spring(response: 0.30, dampingFraction: 0.90)
                ) {
                    focused = false
                    panel = .none
                    voiceMode = true
                }
            }
        ) {
            ComposerFiveBarMicGlyph(color: adaptiveMicInk)
                .frame(
                    width: ChatComposerMetrics.controlSide,
                    height: ChatComposerMetrics.controlSide
                )
                .background {
                    ChatEmojiPanelMaterial(
                        shape: AnyShape(Circle()),
                        interactive: true
                    )
                }
                .clipShape(Circle())
                .contentShape(Circle())
        }
        .xHitExpansion()
        .accessibilityLabel(Tr("说话发送"))
        .accessibilityHint(Tr("轻点说话发送，按住切换到语音消息"))
    }

    private var composerKeyboardControl: some View {
        Button {
            guard !recorder.recording else { return }
            UISelectionFeedbackGenerator().selectionChanged()
            if pendingVoiceURL != nil { discardPendingVoice() }
            withAnimation(
                .spring(response: 0.28, dampingFraction: 0.90)
            ) {
                voiceMode = false
                focused = true
            }
        } label: {
            Image(systemName: "keyboard")
                .font(.system(size: 17.5, weight: .semibold))
                .foregroundStyle(composerUtilityInk)
                .frame(
                    width: ChatComposerMetrics.controlSide,
                    height: ChatComposerMetrics.controlSide
                )
                .contentShape(Circle())
        }
        .buttonStyle(
            ComposerIconButtonStyle(
                ink: composerUtilityInk,
                active: voiceMode
            )
        )
        .xHitExpansion()
        .accessibilityLabel(Tr("切换到键盘"))
    }

    private var composerSendControl: some View {
        SendEffectButton(
            side: ChatComposerMetrics.controlSide,
            clearGlass: ChatTheme.usesClearGlass,
            onTap: {
                if draftImages.isEmpty {
                    sendText()
                } else {
                    sendDraftImages()
                }
            },
            onLongPress: {
                presentSendEffectPicker()
            }
        )
        .transition(.scale(scale: 0.72).combined(with: .opacity))
    }

    private var composerPlusDrawerInset: CGFloat {
        guard showPlusDrawer else { return 0 }
        return min(112, max(48, L.width * 0.14))
    }

    @ViewBuilder
    private var composerTrailingControls: some View {
        HStack(spacing: ChatComposerMetrics.controlSpacing) {
            if voiceMode {
                if pendingVoiceURL == nil && !recorder.recording {
                    composerKeyboardControl
                }
            } else if !recorder.recording {
                HStack(spacing: 4) {
                    composerEmojiControl
                    composerVoiceControl
                }
                if !composerIsEmpty {
                    composerSendControl
                }
            }
        }
        .frame(height: ChatComposerMetrics.textFieldMinHeight)
        .animation(
            reduceMotion
                ? nil
                : .interactiveSpring(
                    response: 0.34,
                    dampingFraction: 0.76,
                    blendDuration: 0.04
                ),
            value: voiceMode
        )
        .animation(
            reduceMotion
                ? nil
                : .interactiveSpring(
                    response: 0.30,
                    dampingFraction: 0.72,
                    blendDuration: 0.03
                ),
            value: composerIsEmpty
        )
    }

    @ViewBuilder
    private var composerPanelSurface: some View {
        if panel == .emoji {
            if !containedInLandscapePane {
                let shape = RoundedRectangle(
                    cornerRadius: XDesign.Radius.sheet + 2,
                    style: .continuous
                )
                panelView
                    .background {
                        ChatEmojiPanelMaterial(shape: AnyShape(shape))
                    }
                    .clipShape(shape)
                    .shadow(
                        color: Color.black.opacity(
                            composerUsesLightInk ? 0.20 : 0.10
                        ),
                        radius: 18,
                        x: 0,
                        y: 7
                    )
                    .padding(.horizontal, XDesign.Space.sm)
                    .padding(.bottom, XDesign.Space.xs)
            }
        } else {
            panelView
                .background {
                    Group {
                        if panel != .none {
                            ChatPanelNativeGlassMaterial()
                        } else {
                            Color.clear
                        }
                    }
                    .ignoresSafeArea(edges: .bottom)
                }
        }
    }

    @ViewBuilder
    private var panelView: some View {
        ZStack(alignment: .top) {
            switch panel {
        case .emoji:
            if !containedInLandscapePane {
                EmojiPanel(draft: $input,
                           onSend: { sendText(); panel = .none },
                           onDelete: { composerBridge.deleteBackward() },
                           onInsert: { composerBridge.insert($0) },
                           onSendSticker: { url in
                               sendSticker(url)
                               panel = .none
                           },

                           onOpenStore: { panel = .none; showStickerStore = true },

                           onCaptureSticker: { panel = .none; showCaptureSticker = true },
                           mine: myStickers,
                           onExpandedChange: { emojiPanelExpanded = $0 })
            }
        case .gift:
            GiftPanel(gifts: gifts) { gift in
                let payload = "{\"id\":\"\(gift.id)\",\"name\":\"\(gift.name ?? "礼物")\",\"icon\":\"\(gift.icon ?? "🎁")\",\"price\":\(Int(gift.price ?? 0))}"
                send(kind: "gift", content: payload)
                panel = .none
            }
        case .none:
            EmptyView()
            }
        }
    }

    private func handlePlus(_ item: PlusItem) {
        switch item.action ?? "none" {
        case "photo":
            panel = .none
            showPhoto = true
        case "camera":
            panel = .none
            showCamera = true
        case "handwriting":
            panel = .none
            focused = false
            handwritingMode = .handwriting
            showHandwriting = true
        case "doodle":
            panel = .none
            focused = false
            handwritingMode = .doodle
            showHandwriting = true
        case "screenshare":
            panel = .none
            if isGroup {
                CallCenter.shared.requestGroupScreenShare(chatId: chat.id,
                                                          title: liveChat.name)
            } else if let peer = peerUserId {
                let peerName = app.contact(for: peer)?.name ?? liveChat.name
                CallCenter.shared.requestScreenShare(peerId: peer,
                                                     name: peerName,
                                                     avatar: chat.avatar ?? "")
            } else {
                app.show(Tr("找不到对方账号，先刷新一下会话"))
            }
        case "location":
            panel = .none
            showLocationMenu = true
        case "liveshare":
            panel = .none
            showLiveLocation = true
        case "gift":
            if containedInLandscapePane {
                panel = .none
                if gifts.isEmpty {
                    Task { @MainActor in
                        gifts = (try? await API.shared.gifts()) ?? []
                        presentLandscapeGiftPane()
                    }
                } else {
                    presentLandscapeGiftPane()
                }
            } else {
                panel = .gift
                if gifts.isEmpty {
                    Task {
                        gifts = (try? await API.shared.gifts()) ?? []
                    }
                }
            }
        case "starlight":
            startStarlight()
        case "transfer":
            panel = .none
            showTransfer = true
        case "file":
            panel = .none
            openFilePicker()
        case "videocall":
            panel = .none
            if (chat.botRank ?? 9) < 9 {
                showCall = true
            } else if containedInLandscapePane {
                presentLandscapeCallChoice()
            } else {
                showCallChoice = true
            }
        case "voice":
            panel = .none
            focused = false
            voiceMode = false
            showVoiceSend = true
        case "redpacket":
            panel = .none
            showSendRedPacket = true
        case "favorite":
            panel = .none
            app.show(Tr("收藏夹还是空的"))
        case "card":
            panel = .none
            showPickCard = true
        case "music":

            panel = .none
            showPickMusic = true
        default:
            let title = chatEntryLabel(item.label, action: item.action)
            app.show(Lang.isJapanese
                     ? "\(title)は次のバッチで送信されます"
                     : "\(title)排在下一批")
        }
    }

    private func dismissTyping() {
        if panel != .none { panel = .none }
        if focused { focused = false }
    }

    private func loadMyStickers() async {
        if let r = try? await API.shared.stickerShop() { myStickers = r.mine }
    }

    private func captureSticker(_ image: UIImage) {
        app.show(Tr("正在添加表情…"))
        Task {
            guard let url = try? await API.shared.upload(image: image) else {
                app.show(Tr("表情上传失败，再试一次"))
                return
            }
            await API.shared.addSingleSticker(url)
            await loadMyStickers()
            app.show(Tr("已添加到我的表情"))
        }
    }

    private func sendSticker(_ raw: String) {
        guard relationshipAllowsSending() else { return }
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        let path = (value.hasPrefix("http") || value.hasPrefix("/"))
            ? value
            : "/" + value
        send(kind: "sticker", content: path)
        Task {
            await API.shared.markStickerUsed(path)
        }
    }

    private func sendMusic(_ t: MusicTrack) {
        let body: [String: Any] = [
            "id": t.id,
            "title": t.title,
            "artist": t.artist ?? "",
            "cover": t.cover ?? "",
            "url": t.url
        ]
        guard let d = try? JSONSerialization.data(withJSONObject: body),
              let json = String(data: d, encoding: .utf8) else { return }
        send(kind: "music", content: json)
    }

    @ViewBuilder
    private var sendEffectPlaybackLayer: some View {
        if let playback = fullscreenTextEffectPlayback {
            FullscreenTextEffectOverlay(playback: playback) { finished in
                guard fullscreenTextEffectPlayback?.id == finished else { return }
                fullscreenTextEffectPlayback = nil
            }
            .allowsHitTesting(false)
        }
        if let playback = bubbleSendEffectPlayback {
            BubbleSendEffectOverlay(playback: playback) { finished in
                guard bubbleSendEffectPlayback?.id == finished else { return }
                restoreBubbleSendEffectSource()
                bubbleSendEffectPlayback = nil
            }
            .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var sendEffectPickerLayer: some View {
        if showSendEffectPicker {
            MessageSendEffectPicker(
                tab: $sendEffectTab,
                selection: $sendEffectSelection,
                previewText: input.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ),
                onCancel: {
                    withAnimation(.easeOut(duration: 0.18)) {
                        showSendEffectPicker = false
                    }
                },
                onSend: {
                    let choice = sendEffectSelection
                    withAnimation(.easeOut(duration: 0.18)) {
                        showSendEffectPicker = false
                    }
                    sendText(effect: choice)
                }
            )
            .zIndex(8)
        }
    }

    private func presentSendEffectPicker() {
        guard !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }
        focused = false
        panel = .none
        sendEffectTab = .screen
        sendEffectSelection = .screen(.echo)
        if reduceMotion {
            showSendEffectPicker = true
        } else {
            withAnimation(
                .interactiveSpring(
                    response: 0.34,
                    dampingFraction: 0.86,
                    blendDuration: 0.04
                )
            ) {
                showSendEffectPicker = true
            }
        }
    }

    private func sendText(effect: MessageSendEffectSelection = .none) {
        guard relationshipAllowsSending() else { return }
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return }
        animateComposerSend()

        if isStarWorld, newsMode { withAnimation(.easeInOut(duration: 0.18)) { newsMode = false } }

        let quotePayload = quoteFields(quote)
        draftSaveTask?.cancel()
        ChatDraftStore.shared.clear(chat.id)
        input = ""
        quote = nil
        reEditDraft = nil

        let ids = mentionIds.filter { id in
            guard let u = mentionMembers.first(where: { $0.id == id }) else { return true }
            return text.contains("@" + mentionName(u))
        }
        mentionIds = []

        send(
            kind: "text",
            content: ClassicEmojiSet.expand(text),
            mentions: ids,
            quote: quotePayload,
            sendEffect: effect
        )
    }

    private func sendVoiceTranscript(_ raw: String) {
        guard relationshipAllowsSending() else { return }
        let text = raw.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !text.isEmpty else { return }
        if isStarWorld, newsMode {
            withAnimation(.easeInOut(duration: 0.18)) {
                newsMode = false
            }
        }
        send(
            kind: "text",
            content: ClassicEmojiSet.expand(text)
        )
    }

    private func editVoiceTranscript(_ raw: String) {
        let text = raw.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !text.isEmpty else { return }
        pendingVoiceEditText = text
        showVoiceSend = false
    }

    private func applyPendingVoiceEdit() {
        guard let text = pendingVoiceEditText else { return }
        pendingVoiceEditText = nil
        guard !chatUnavailable else { return }
        input = text
        voiceMode = false
        panel = .none
        focused = true
    }

    private func scheduleDraftSave(_ value: String) {
        draftSaveTask?.cancel()
        draftSaveTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 260_000_000)
            guard !Task.isCancelled else { return }
            ChatDraftStore.shared.set(value, for: chat.id)
        }
    }

    private func inlineQuotePreview(_ q: Message) -> some View {
        let accent = Color(uiColor: .systemBlue)
        let secondary = composerUsesLightInk
            ? Color.white.opacity(0.68)
            : composerTextInk.opacity(0.58)
        let thumb = quotePreviewThumb(q)
        return HStack(spacing: 9) {
            RoundedRectangle(cornerRadius: 1.2, style: .continuous)
                .fill(accent)
                .frame(width: 2.4, height: 30)

            Image(systemName: "arrowshape.turn.up.left.fill")
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(accent)

            VStack(alignment: .leading, spacing: 1.5) {
                HStack(spacing: 4) {
                    Text(q.senderId == myId ? Tr("我") : displayName(q))
                        .font(pf(12, .semibold))
                        .lineLimit(1)
                    Text("·")
                        .font(pf(10, .medium))
                        .opacity(0.65)
                    Text(Tr("引用"))
                        .font(pf(10, .medium))
                        .foregroundStyle(secondary)
                        .lineLimit(1)
                }
                .foregroundStyle(accent)

                Text(quoteComposerSummary(q))
                    .font(pf(12.5, .regular))
                    .foregroundStyle(secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if !thumb.isEmpty {
                RemoteImage(path: thumb, mode: .fill, maxSide: 240)
                    .frame(width: 42, height: 34)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(
                                composerUsesLightInk
                                    ? Color.white.opacity(0.18)
                                    : Color.black.opacity(0.08),
                                lineWidth: 0.5
                            )
                    }
            }

            Button {
                quote = nil
                UISelectionFeedbackGenerator().selectionChanged()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(secondary)
                    .frame(width: 26, height: 26)
                    .background(
                        composerUsesLightInk
                            ? Color.white.opacity(0.10)
                            : Color.primary.opacity(0.055),
                        in: Circle()
                    )
            }
            .buttonStyle(XDesignPressStyle())
            .xHitExpansion(10)
            .accessibilityLabel(Tr("取消引用"))
        }
        .padding(.leading, 10)
        .padding(.trailing, 6)
        .frame(height: 50)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    composerUsesLightInk
                        ? Color.white.opacity(0.10)
                        : Color(uiColor: .secondarySystemGroupedBackground).opacity(0.88)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(
                            composerUsesLightInk
                                ? Color.white.opacity(0.14)
                                : Color.black.opacity(0.055),
                            lineWidth: 0.5
                        )
                }
        }
    }

    private func quoteFields(_ q: Message?) -> [String: Any]? {
        guard let q = q, !q.id.isEmpty else { return nil }
        let who = q.senderId == myId ? Tr("我") : displayName(q)
        var d: [String: Any] = ["id": q.id, "who": who, "kind": q.kindName]
        let thumb = quotePreviewThumb(q)
        if !thumb.isEmpty { d["thumb"] = thumb }
        d["text"] = MessagePreviewCatalog.preview(
            kind: q.kindName,
            content: q.body,
            amount: q.moneyCardAmount,
            hasQuote: q.quote != nil,
            limit: 90
        )
        return d
    }

    private func quoteComposerSummary(_ q: Message) -> String {
        MessagePreviewCatalog.preview(
            kind: q.kindName,
            content: q.body,
            amount: q.moneyCardAmount,
            hasQuote: q.quote != nil,
            limit: 40
        )
    }

    private func quotePreviewThumb(_ q: Message) -> String {
        switch q.kindName {
        case "image":
            return q.imagePath
        case "images":
            return Self.firstImagePath(q.body) ?? ""
        case "video":
            return Self.firstJSONString(q.body, key: "cover") ?? ""
        case "livephoto":
            return Self.firstJSONString(q.body, key: "image") ?? ""
        default:
            return ""
        }
    }

    private static func firstJSONString(_ body: String, key: String) -> String? {
        guard let d = body.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let value = o[key] as? String, !value.isEmpty else { return nil }
        return value
    }

    private static func firstImagePath(_ body: String) -> String? {
        guard let d = body.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let paths = o["paths"] as? [String], let first = paths.first, !first.isEmpty else { return nil }
        return first
    }

    private func justTypedAtSign(from old: String, to new: String) -> Bool {
        let a = Array(old), b = Array(new)
        guard b.count == a.count + 1 else { return false }
        for i in 0..<b.count {
            if i >= a.count { return b[i] == "@" }
            if b[i] != a[i] { return b[i] == "@" }
        }
        return false
    }

    private func openMentionPicker() {
        guard !showMentionDrawer else { return }
        mentionQuery = ""
        panel = .none
        seedMentionMembersFromLocalGroup()
        scheduleMentionSearch("")
        if focused {
            focused = false
            DispatchQueue.main.async {
                showMentionDrawer = true
            }
        } else {
            showMentionDrawer = true
        }
        if !mentionMembersLoaded {
            Task {
                await loadMentionMembersPage(reset: true, query: "")
            }
        }
    }

    private func seedMentionMembersFromLocalGroup() {
        guard mentionMembers.isEmpty else { return }
        let ids = Set(chat.memberIds ?? [])
        guard !ids.isEmpty else { return }
        let local = app.contacts.filter {
            $0.id != myId && ids.contains($0.id)
        }
        if !local.isEmpty {
            mentionMembers = local
            mentionHomeMembers = local
        }
    }

    private func scheduleMentionSearch(_ raw: String) {
        mentionSearchTask?.cancel()
        mentionSearchGeneration &+= 1
        let generation = mentionSearchGeneration
        let query = raw.trimmingCharacters(in: .whitespacesAndNewlines)

        if query.isEmpty {
            mentionMembersLoading = false
            mentionMembers = mentionHomeMembers
            mentionMemberCursor = mentionHomeCursor
            mentionMembersHasMore = mentionHomeHasMore
            return
        }

        mentionMembersLoading = true
        mentionSearchTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 140_000_000)
            guard !Task.isCancelled,
                  generation == mentionSearchGeneration else { return }
            await loadMentionMembersPage(
                reset: true,
                query: query,
                generation: generation
            )
        }
    }

    private func loadMoreMentionMembers() {
        guard !mentionMembersLoading, mentionMembersHasMore else { return }
        let query = mentionQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        mentionMembersLoading = true
        let generation = mentionSearchGeneration
        Task {
            await loadMentionMembersPage(
                reset: false,
                query: query,
                generation: generation
            )
        }
    }

    private func loadMentionMembersPage(
        reset: Bool,
        query: String,
        generation: Int? = nil
    ) async {
        if reset { mentionMembersLoading = true }
        defer {
            if generation == nil || generation == mentionSearchGeneration {
                mentionMembersLoading = false
            }
        }
        let cursor = reset ? 0 : mentionMemberCursor
        guard let result = try? await API.shared.chatMembersPage(
            chatId: chat.id,
            limit: 200,
            cursor: cursor,
            query: query
        ) else {
            mentionMembersHasMore = false
            return
        }
        guard generation == nil || generation == mentionSearchGeneration else {
            return
        }
        let rows = result.members.filter { $0.id != myId }
        let nextMembers: [User]
        if reset {
            nextMembers = rows
        } else {
            var seen = Set(mentionMembers.map(\.id))
            var merged = mentionMembers
            for row in rows where seen.insert(row.id).inserted {
                merged.append(row)
            }
            nextMembers = merged
        }
        mentionMembers = nextMembers
        mentionMemberCursor = result.nextCursor
        mentionMembersHasMore = result.hasMore
        if query.isEmpty {
            mentionHomeMembers = nextMembers
            mentionHomeCursor = result.nextCursor
            mentionHomeHasMore = result.hasMore
            mentionMembersLoaded = true
        }
    }

    private func mentionName(_ u: User) -> String {

        if let a = u.alias, !a.isEmpty { return a }
        if let r = app.contact(for: u.id)?.remark, !r.trimmingCharacters(in: .whitespaces).isEmpty { return r }
        if let n = u.nickname, !n.isEmpty { return n }
        return u.username ?? Tr("成员")
    }

    private func pickMention(_ u: User) {
        insertMention(mentionName(u))
        if !mentionIds.contains(u.id) { mentionIds.append(u.id) }
    }

    private func pickMentionAll() {
        insertMention(Tr("所有人"))
    }

    private func insertMention(_ name: String) {
        if input.hasSuffix("@") { input.removeLast() }
        if !input.isEmpty, !input.hasSuffix(" ") { input += " " }
        input += "@" + name + " "
        mentionQuery = ""
        panel = .none
        let wasDrawer = showMentionDrawer
        showMentionDrawer = false
        if wasDrawer {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                focused = true
            }
        } else {
            focused = true
        }
    }

    private func openImage(_ path: String) {

        var all: [String] = []
        for m in messages where !m.isRecalled {
            if m.kindName == "image" {
                all.append(m.imagePath)
            } else if m.kindName == "images" {
                if let data = m.body.data(using: .utf8),
                   let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let paths = obj["paths"] as? [String] {
                    all.append(contentsOf: paths)
                }
            }
        }
        if !path.isEmpty, !all.contains(path) { all.insert(path, at: 0) }
        guard !all.isEmpty else { return }
        viewer = PhotoPager.Item(paths: all, index: all.firstIndex(of: path) ?? 0)
    }

    private func openAlbum(_ paths: [String], startIndex: Int) {
        let clean = paths.filter {
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        guard !clean.isEmpty else { return }
        viewer = PhotoPager.Item(
            paths: clean,
            index: min(max(0, startIndex), clean.count - 1)
        )
    }

    private func openAvatar(_ senderId: String) {
        let id = senderId.isEmpty ? myId : senderId
        if id.isEmpty { return }

        if (chat.botRank ?? 9) < 9, senderId.isEmpty || senderId == peerUserId {
            botCard = true
            return
        }
        if id == myId, let me = app.me { cardUser = me; return }
        if let u = app.contact(for: id) { cardUser = u; return }
        Task {
            if let u = try? await API.shared.user(id: id) { cardUser = u }
            else { app.show(Tr("打不开这个人的名片")) }
        }
    }

    private func openCardUser(_ id: String) {
        guard !id.isEmpty else { return }
        if let u = app.contact(for: id) { cardUser = u; return }
        Task {
            if let u = try? await API.shared.user(id: id) { cardUser = u }
            else { app.show(Tr("打不开这个人的名片")) }
        }
    }

    private func handlePlusLong(_ item: PlusItem) -> Bool {
        guard (item.action ?? "").lowercased() == "camera" else { return false }
        panel = .none
        showCameraVideo = true
        return true
    }

    private func sendRecordedVideo(_ url: URL) {
        sendMedia(.video(url, nil), live: false, original: true)
    }

    private func sendNativeCameraPhoto(_ image: UIImage, data: Data) {
        guard !data.isEmpty else {
            app.show(Tr("照片保存失败"))
            return
        }
        let id = UUID().uuidString
        let dir = LocalStore.outboxDirectory("image")
        let file = dir.appendingPathComponent("outbox-\(id)-original.jpg")
        let px = image.sendPixelSize
        seedLocalImageMemory(file.path, image)
        _ = enqueueOptimisticMedia(
            id: id,
            kind: "image",
            images: [image],
            initialPayload: PendingMediaPayload(
                kind: "image",
                paths: [file.path],
                widths: [px.w],
                heights: [px.h],
                seconds: 0,
                coverPath: file.path,
                original: true
            )
        )
        Task {
            let payload: PendingMediaPayload? = await Task.detached(
                priority: .userInitiated
            ) {
                guard (try? data.write(to: file, options: .atomic)) != nil else {
                    return nil
                }
                return PendingMediaPayload(
                    kind: "image",
                    paths: [file.path],
                    widths: [px.w],
                    heights: [px.h],
                    seconds: 0,
                    coverPath: file.path,
                    original: true
                )
            }.value

            await MainActor.run {
                if let payload {
                    commitOptimisticMedia(id, payload: payload)
                } else {
                    outbox.removeAll { $0.id == id }
                    pendingMediaPreviews.removeValue(forKey: id)
                    pendingMediaProgress.removeValue(forKey: id)
                    rebuildIndex()
                    app.show(Tr("照片保存失败"))
                }
            }
        }
    }

    private func sendCard(_ u: User) {
        Task {

            var name = u.name
            var username = u.username ?? ""
            var avatar = u.avatarPath
            if username.isEmpty || avatar.isEmpty {
                if let full = try? await API.shared.user(id: u.id) {
                    name = full.name.isEmpty ? name : full.name
                    username = (full.username ?? "").isEmpty ? username : (full.username ?? "")
                    avatar = full.avatarPath.isEmpty ? avatar : full.avatarPath
                }
            }
            let body: [String: Any] = [
                "userId": u.id,
                "name": name,
                "avatar": avatar,
                "username": username
            ]
            let json = (try? JSONSerialization.data(withJSONObject: body))
                .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
            send(kind: "card", content: json)
        }
    }

    private func confirmedSentMessage(_ message: Message?, kind: String) throws -> Message {
        guard let message, !message.id.isEmpty else {
            throw APIError.message(Tr("服务器没有确认这条") + kind + Tr("消息，请重试"))
        }
        return message
    }

    private func makeTransferMessage(_ transfer: API.TransferPayment) -> Message {
        let object: [String: Any] = [
            "id": transfer.id,
            "chatId": transfer.chatId ?? chat.id,
            "fromId": transfer.fromId ?? myId,
            "toId": transfer.toId ?? "",
            "amount": transfer.amount ?? 0,
            "note": transfer.note ?? "",
            "method": transfer.method ?? "balance",
            "status": transfer.status ?? "pending",
            "createdAt": transfer.createdAt ?? TimeFmt.isoFrac.string(from: Date()),
            "expiresAt": transfer.expiresAt ?? 0,
            "receivedAt": transfer.receivedAt ?? "",
            "refundedAt": transfer.refundedAt ?? ""
        ]
        let body = (try? JSONSerialization.data(withJSONObject: object))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        return Message(
            id: transfer.messageId ?? ("local-transfer-" + transfer.id),
            chatId: chat.id,
            senderId: myId,
            kind: "transfer",
            content: body,
            createdAt: transfer.createdAt ?? TimeFmt.isoFrac.string(from: Date()),
            senderName: app.me?.name
        )
    }

    private func sendLiveLocationCard(sessionId: String,
                                      lat: Double,
                                      lng: Double) {
        let payload: [String: Any] = [
            "lat": lat,
            "lng": lng,
            "name": Tr("共享实时位置"),
            "addr": Tr("点击加入"),
            "liveSessionId": sessionId
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let content = String(data: data, encoding: .utf8) else { return }
        send(kind: "location", content: content)
    }

    private func send(kind: String, content: String, mentions: [String] = [],
                      quote: [String: Any]? = nil,
                      sendEffect: MessageSendEffectSelection = .none) {
        guard relationshipAllowsSending() else { return }
        guard !chatUnavailable else {
            app.show(Tr("你已经不在这个群里"))
            return
        }
        if kind == "text", reEditDraft != nil {
            withAnimation(
                reduceMotion
                    ? nil
                    : .easeOut(duration: 0.18)
            ) {
                reEditDraft = nil
            }
        }

        if isStarWorld, newsMode { withAnimation(.easeInOut(duration: 0.18)) { newsMode = false } }

        var qJSON: String?
        if let q = quote, !q.isEmpty,
           let d = try? JSONSerialization.data(withJSONObject: q) {
            qJSON = String(data: d, encoding: .utf8)
        }
        let pending = PendingMsg(id: UUID().uuidString, kind: kind, content: content,
                                 mentions: mentions, quoteJSON: qJSON)
        MessageSendEffectStore.remember(
            sendEffect,
            chatId: chat.id,
            messageId: pending.id
        )
        nativeMessageController.prepareForOutgoingTailAppend(
            following: nativePendingItemID(pending.id)
        )
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            outbox.append(pending)
            app.previewOutgoingMessage(
                chat,
                clientId: pending.id,
                kind: pending.kind,
                content: pending.content,
                mentions: pending.mentions
            )
        }
        followOwnSendUntil = Date().addingTimeInterval(5)
        persistOutboxAfterFrame()

        SystemHaptics.soft()
        MessageSendSound.play(isMuted: liveChat.muted == true)
        if !sendEffect.isNone {
            playSelectedSendEffect(
                sendEffect,
                content: content,
                itemID: nativePendingItemID(pending.id)
            )
        } else if kind == "text" || kind == "sticker" {
            playStickerFullscreenEffect(
                raw: content,
                stickerPath: kind == "sticker",
                itemID: nativePendingItemID(pending.id)
            )
        }
        Task { await flushOutbox() }
    }

    private func playStickerFullscreenEffect(
        raw: String,
        stickerPath: Bool,
        itemID: String? = nil
    ) {
        guard !reduceMotion else { return }
        if let effect = StickerFullscreenEffect.detect(
            in: raw,
            stickerPath: stickerPath
        ) {
            deliverStickerEffect(
                effect: effect,
                micro: nil,
                itemID: itemID
            )
            return
        }
        guard let micro = StickerEmojiEffect.detect(
            in: raw,
            stickerPath: stickerPath
        ) else { return }
        deliverStickerEffect(
            effect: nil,
            micro: micro,
            itemID: itemID
        )
    }

    private func playSelectedSendEffect(
        _ selection: MessageSendEffectSelection,
        content: String,
        itemID: String
    ) {
        switch selection {
        case .none:
            return
        case .screen(let effect):
            if effect == .confetti {
                stickerEffectSequence &+= 1
                let sequence = stickerEffectSequence
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.075) {
                    presentConfettiSendEffect(
                        effect,
                        content: content,
                        itemID: itemID,
                        sequence: sequence
                    )
                }
            } else {
                deliverStickerEffect(
                    effect: effect,
                    micro: nil,
                    itemID: itemID,
                    text: content
                )
            }
        case .fullscreenText:
            stickerEffectSequence &+= 1
            let sequence = stickerEffectSequence
            let show = {
                guard stickerEffectSequence == sequence else { return }
                fullscreenTextEffectPlayback = FullscreenTextEffectPlayback(
                    id: UUID(),
                    text: String(content.prefix(48)),
                    origin: bubbleAnchor(for: itemID)
                )
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.075, execute: show)
        case .bubble(let effect):
            stickerEffectSequence &+= 1
            let sequence = stickerEffectSequence
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.075) {
                presentBubbleSendEffect(
                    effect,
                    content: content,
                    itemID: itemID,
                    sequence: sequence
                )
            }
        }
    }

    private func deliverStickerEffect(
        effect: StickerFullscreenEffect?,
        micro: StickerEmojiEffect?,
        itemID: String?,
        text: String = ""
    ) {
        stickerEffectSequence &+= 1
        let sequence = stickerEffectSequence
        let show = {
            guard stickerEffectSequence == sequence else { return }
            let origin = itemID.flatMap { bubbleAnchor(for: $0) }
            if let effect {
                let drivesAtmosphere = effect == .firework
                    || effect == .bomb
                    || effect == .fire
                if drivesAtmosphere {
                    effectAtmosphereDuration = effect.duration
                    fireworkAtmospherePulse = nil
                    withAnimation(
                        reduceMotion
                            ? nil
                            : .easeInOut(duration: 0.34)
                    ) {
                        fireworkAtmosphereActive = true
                    }
                } else if fireworkAtmosphereActive {
                    withAnimation(
                        reduceMotion
                            ? nil
                            : .easeOut(duration: 0.42)
                    ) {
                        fireworkAtmosphereActive = false
                    }
                    fireworkAtmospherePulse = nil
                }
                var playback = StickerEffectPlayback(
                    effect: effect,
                    origin: origin
                )
                playback.text = text
                stickerEffectPlayback = playback
            } else if let micro {
                let drivesAtmosphere = micro.motion == .lightning
                    || micro.motion == .cold
                if drivesAtmosphere {
                    effectAtmosphereDuration = micro.duration
                    fireworkAtmospherePulse = nil
                    withAnimation(
                        reduceMotion
                            ? nil
                            : .easeInOut(duration: 0.32)
                    ) {
                        fireworkAtmosphereActive = true
                    }
                } else if fireworkAtmosphereActive {
                    withAnimation(
                        reduceMotion
                            ? nil
                            : .easeOut(duration: 0.42)
                    ) {
                        fireworkAtmosphereActive = false
                    }
                    fireworkAtmospherePulse = nil
                }
                stickerEffectPlayback = StickerEffectPlayback(
                    micro: micro,
                    origin: origin
                )
            }
        }
        if itemID == nil {
            show()
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.075, execute: show)
        }
    }

    private func presentBubbleSendEffect(
        _ effect: BubbleSendEffect,
        content: String,
        itemID: String,
        sequence: Int,
        attempt: Int = 0
    ) {
        guard stickerEffectSequence == sequence else { return }
        if let frame = nativeMessageController.bubbleFrameInWindow(for: itemID),
           frame.width > 1,
           frame.height > 1 {
            restoreBubbleSendEffectSource()
            nativeMessageController.setBubbleSendEffectVisibility(
                for: itemID,
                visible: false
            )
            bubbleSendEffectSourceID = itemID
            bubbleSendEffectPlayback = BubbleSendEffectPlayback(
                id: UUID(),
                effect: effect,
                frame: frame,
                text: content
            )
            return
        }
        if attempt < 9 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                presentBubbleSendEffect(
                    effect,
                    content: content,
                    itemID: itemID,
                    sequence: sequence,
                    attempt: attempt + 1
                )
            }
            return
        }
        restoreBubbleSendEffectSource()
        bubbleSendEffectPlayback = BubbleSendEffectPlayback(
            id: UUID(),
            effect: effect,
            frame: nil,
            text: content
        )
    }

    private func presentConfettiSendEffect(
        _ effect: StickerFullscreenEffect,
        content: String,
        itemID: String,
        sequence: Int,
        attempt: Int = 0
    ) {
        guard stickerEffectSequence == sequence else { return }
        if let frame = nativeMessageController.bubbleFrameInWindow(for: itemID),
           frame.width > 1,
           frame.height > 1 {
            restoreBubbleSendEffectSource()
            nativeMessageController.setBubbleSendEffectVisibility(
                for: itemID,
                visible: false
            )
            bubbleSendEffectSourceID = itemID
            var playback = StickerEffectPlayback(
                effect: effect,
                origin: CGPoint(x: frame.midX, y: frame.midY),
                bubbleFrame: frame
            )
            playback.text = content
            stickerEffectPlayback = playback
            return
        }
        if attempt < 9 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                presentConfettiSendEffect(
                    effect,
                    content: content,
                    itemID: itemID,
                    sequence: sequence,
                    attempt: attempt + 1
                )
            }
            return
        }
        restoreBubbleSendEffectSource()
        var playback = StickerEffectPlayback(
            effect: effect,
            origin: nil,
            bubbleFrame: nil
        )
        playback.text = content
        stickerEffectPlayback = playback
    }

    private func restoreBubbleSendEffectSource() {
        guard let id = bubbleSendEffectSourceID else { return }
        nativeMessageController.setBubbleSendEffectVisibility(
            for: id,
            visible: true
        )
        bubbleSendEffectSourceID = nil
    }

    private func bubbleAnchor(for itemID: String) -> CGPoint? {
        let bubble = nativeMessageController.bubbleFrameInWindow(for: itemID)
        let cell = nativeMessageController.frameInWindow(for: itemID)
        guard let frame = bubble ?? cell,
              frame.width > 1,
              frame.height > 1 else { return nil }
        return CGPoint(x: frame.midX, y: frame.midY)
    }

    private func playIncomingStickerEffectIfNeeded(_ message: Message) {
        guard !reduceMotion,
              !message.isRecalled,
              message.senderId != myId,
              message.kindName == "text" || message.kindName == "sticker"
        else { return }
        let stickerPath = message.kindName == "sticker"
        let effect = StickerFullscreenEffect.detect(
            in: message.body,
            stickerPath: stickerPath
        )
        let micro = effect == nil
            ? StickerEmojiEffect.detect(
                in: message.body,
                stickerPath: stickerPath
            )
            : nil
        guard effect != nil || micro != nil else { return }

        let key = message.id.isEmpty
            ? "\(message.senderId ?? "")-\(message.seq ?? 0)-\(message.body)"
            : message.id
        guard stickerEffectSeenIDs.insert(key).inserted else { return }
        stickerEffectSeenOrder.append(key)
        if stickerEffectSeenOrder.count > 256 {
            let overflow = stickerEffectSeenOrder.count - 256
            let expired = stickerEffectSeenOrder.prefix(overflow)
            stickerEffectSeenOrder.removeFirst(overflow)
            for old in expired {
                stickerEffectSeenIDs.remove(old)
            }
        }
        deliverStickerEffect(
            effect: effect,
            micro: micro,
            itemID: nativeMessageItemID(message)
        )
    }

    @MainActor
    private func flushOutbox() async {
        guard !chatUnavailable, !flushing, !outbox.isEmpty,
              !chatOffline else { return }
        flushing = true
        defer { flushing = false }
        var attempted = Set<String>()
        while !Task.isCancelled {
            // A new message may be appended while the previous request is in
            // flight. Re-read the queue after every acknowledgement so rapid
            // sends drain immediately instead of waiting for another event.
            guard let p = outbox.first(where: {
                !$0.sending
                    && !attempted.contains($0.id)
                    && !FileTransferCenter.shared.shouldHold($0.id)
            }) else { break }
            attempted.insert(p.id)
            guard let idx = outbox.firstIndex(where: { $0.id == p.id }) else { continue }
            outbox[idx].sending = true
            outbox[idx].failed = false
            outbox[idx].failureReason = nil
            if let media = PendingMediaPayload(json: p.content) {
                startPendingMediaSend(p, payload: media)
                continue
            }
            do {
                if let message = try await sendPendingMessageWithRetry(p) {
                    carryForwardSendEffect(
                        from: p.id,
                        to: message
                    )
                    /* 先把本地发送占位撤掉，再落入服务端确认气泡。
                       两步在同一个 MainActor 事务里完成，避免同一条消息短暂出现两张气泡。 */
                    var commit = Transaction(animation: nil)
                    commit.disablesAnimations = true
                    withTransaction(commit) {
                        outbox.removeAll { $0.id == p.id }
                        appendVisibleMessage(message)
                        app.ensureChatVisible(chat, latest: message)
                    }
                } else if let i2 = outbox.firstIndex(where: { $0.id == p.id }) {
                    outbox[i2].sending = false
                    outbox[i2].failed = !(chatOffline || API.shared.offline)
                    outbox[i2].failureReason = outbox[i2].failed
                        ? "还没有发出去，点重试"
                        : nil
                    if outbox[i2].failed { continue }
                    break
                }
            } catch {
                let reason = (error as? APIError)?.errorDescription ?? "发送失败"
                if chatOffline || API.shared.offline {
                    if let current = outbox.firstIndex(where: { $0.id == p.id }) {
                        outbox[current].sending = false
                        outbox[current].failed = false
                        outbox[current].failureReason = nil
                    }
                    break
                } else if reason.contains("群聊已解散")
                    || reason.contains("你不在这个会话里") {
                    outbox.removeAll { $0.id == p.id }
                    chatUnavailable = true
                    persistOutboxAfterFrame()
                    app.show(reason)
                    break
                } else if p.kind == "text", reason.contains("敏感词") || reason.contains("稍后再试") {

                    outbox.removeAll { $0.id == p.id }
                    if input.isEmpty { input = p.content }
                    app.show(reason)
                } else if let i2 = outbox.firstIndex(where: { $0.id == p.id }) {
                    outbox[i2].sending = false
                    outbox[i2].failed = true
                    outbox[i2].failureReason = reason
                    continue
                }
            }
        }
        persistOutboxAfterFrame()
        await app.loadChats()
    }

    private func sendPendingMessageWithRetry(
        _ pending: PendingMsg
    ) async throws -> Message? {
        let content = pending.kind == "audio"
            ? try await prepareAudioContentForSend(pending.content)
            : pending.content
        var lastError: Error?
        for attempt in 0..<3 {
            do {
                if let message = try await API.shared.send(
                    chatId: chat.id,
                    kind: pending.kind,
                    content: content,
                    mentions: pending.mentions,
                    clientId: pending.id,
                    quote: Self.quoteDict(pending.quoteJSON)
                ) {
                    return message
                }
            } catch {
                lastError = error
                if Task.isCancelled { throw error }
            }
            guard attempt < 2, !chatOffline, !API.shared.offline else {
                break
            }
            try? await Task.sleep(
                nanoseconds: UInt64(260_000_000 * (attempt + 1))
            )
        }
        if let lastError { throw lastError }
        return nil
    }

    private func carryForwardSendEffect(
        from pendingID: String,
        to message: Message
    ) {
        guard let selection = MessageSendEffectStore.selection(
            chatId: chat.id,
            messageId: pendingID
        ), !selection.isNone else { return }
        MessageSendEffectStore.remember(
            selection,
            chatId: chat.id,
            messageId: message.id
        )
        if let clientId = message.clientId, !clientId.isEmpty {
            MessageSendEffectStore.remember(
                selection,
                chatId: chat.id,
                messageId: clientId
            )
        }
    }

    private func startPendingMediaSend(_ pending: PendingMsg,
                                       payload: PendingMediaPayload) {
        let center = FileTransferCenter.shared
        registerTransferJob(pending, payload: payload)
        guard !center.isCancelled(pending.id) else { return }
        center.begin(pending.id)
        pendingMediaProgress[pending.id] = 0.02
        if let state = filePreviewTransferStates[pending.id] {
            state.prepare(
                name: payload.fileName,
                bytes: payload.byteCount
            )
            state.upload(progress: 0.02)
        }
        pendingTransferTasks[pending.id]?.cancel()
        let task = Task { @MainActor in
            var succeeded = false
            do {
                let message = try await sendPendingMedia(
                    pending,
                    payload: payload
                )
                try Task.checkCancellation()
                guard let message else {
                    throw APIError.message(Tr("服务器没有确认这条媒体消息"))
                }
                var commit = Transaction(animation: nil)
                commit.disablesAnimations = true
                withTransaction(commit) {
                    outbox.removeAll { $0.id == pending.id }
                    appendVisibleMessage(message)
                    app.ensureChatVisible(chat, latest: message)
                }
                cleanupOptimisticMedia(payload)
                pendingMediaPreviews.removeValue(forKey: pending.id)
                let previewTransfer = filePreviewTransferStates
                    .removeValue(forKey: pending.id)
                previewTransfer?.sent()
                pendingMediaProgress.removeValue(forKey: pending.id)
                center.complete(pending.id)
                succeeded = true
            } catch {
                if Task.isCancelled || center.shouldHold(pending.id) {
                    if let index = outbox.firstIndex(where: {
                        $0.id == pending.id
                    }) {
                        outbox[index].sending = false
                    }
                    pendingTransferTasks.removeValue(forKey: pending.id)
                    persistOutboxAfterFrame()
                    return
                }
                let networkError = error as NSError
                let diagnostic = "\(networkError.domain)#\(networkError.code) "
                    + networkError.localizedDescription
                CrashCatcher.note("媒体发送", diagnostic)
                let reason = (error as? APIError)?.errorDescription
                    ?? Tr("媒体没有发出去")
                if let index = outbox.firstIndex(where: { $0.id == pending.id }) {
                    outbox[index].sending = false
                    let offline = chatOffline || API.shared.offline
                    outbox[index].failed = !offline
                    outbox[index].failureReason = offline ? nil : reason
                    let checkpoint = PendingMediaPayload(
                        json: outbox[index].content
                    )
                    pendingMediaProgress[pending.id] =
                        checkpoint?.remotePath?.isEmpty == false ? 0.97 : 0.02
                } else {
                    pendingMediaProgress[pending.id] = 0.02
                }
                filePreviewTransferStates[pending.id]?.failed(reason)
                center.fail(pending.id, reason: reason)
            }
            pendingTransferTasks.removeValue(forKey: pending.id)
            persistOutboxAfterFrame()
            await app.loadChats()
            if succeeded {
                await flushOutbox()
            }
        }
        pendingTransferTasks[pending.id] = task
    }

    private func sendPendingMedia(_ pending: PendingMsg,
                                  payload: PendingMediaPayload) async throws -> Message? {
        guard !payload.paths.isEmpty else {
            throw APIError.message(Tr("本地文件还没有准备好"))
        }

        if payload.kind == "image" || payload.kind == "images" {
            let total = max(1, payload.paths.count)
            let datasets = try await withThrowingTaskGroup(of: (Int, Data).self) { group in
                for (index, path) in payload.paths.enumerated() {
                    group.addTask(priority: .userInitiated) {
                        let data = try Data(contentsOf: URL(fileURLWithPath: path))
                        guard UIImage(data: data) != nil else {
                            throw APIError.message(Tr("图片读取失败"))
                        }
                        return (index, data)
                    }
                }
                var values = Array<Data?>(repeating: nil, count: total)
                for try await (index, data) in group {
                    values[index] = data
                }
                return values.map { $0 ?? Data() }
            }

            let progress = ImageUploadProgress(count: total)
            var uploaded = Array(repeating: "", count: total)
            try await withThrowingTaskGroup(of: (Int, String).self) { group in
                // Benchmarks on the production owner put four uploads within
                // 0.2s of six while leaving capacity for video covers and
                // other clients. Busy responses still retry with backoff.
                let maxParallel = 4
                var next = 0
                while next < min(maxParallel, total) {
                    let index = next
                    let data = datasets[index]
                    let groupId = payload.kind == "images" ? pending.id : nil
                    group.addTask(priority: .userInitiated) {
                        let url = try await API.shared.uploadPreparedImageForSend(
                            data,
                            uploadGroup: groupId,
                            onProgress: { value in
                                let snapshot = progress.update(index: index, value: value)
                                DispatchQueue.main.async {
                                    pendingMediaProgress[pending.id] =
                                        min(0.97, max(0.03, snapshot.progress))
                                }
                            }
                        )
                        return (index, url)
                    }
                    next += 1
                }
                while let (index, url) = try await group.next() {
                    uploaded[index] = url
                    if next < total {
                        let index = next
                        let data = datasets[index]
                        let groupId = payload.kind == "images" ? pending.id : nil
                        group.addTask(priority: .userInitiated) {
                            let url = try await API.shared.uploadPreparedImageForSend(
                                data,
                                uploadGroup: groupId,
                                onProgress: { value in
                                    let snapshot = progress.update(index: index, value: value)
                                    DispatchQueue.main.async {
                                        pendingMediaProgress[pending.id] =
                                            min(0.97, max(0.03, snapshot.progress))
                                    }
                                }
                            )
                            return (index, url)
                        }
                        next += 1
                    }
                }
            }

            for (index, path) in payload.paths.enumerated() {
                if let image = UIImage(data: datasets[index]) {
                    seedLocalImage(uploaded[index], image, data: datasets[index])
                } else {
                    LocalStore.keep(uploaded[index], data: datasets[index])
                    if !path.isEmpty {
                        LocalStore.keep(path, data: datasets[index])
                    }
                }
            }
            await MainActor.run {
                pendingMediaProgress[pending.id] = 1
            }
            if uploaded.count >= 2 {
                let body = "{\"paths\":" + Self.jsonStringArray(uploaded) + "}"
                return try await sendPendingMediaMessage(
                    kind: "images",
                    content: body,
                    pending: pending
                )
            }
            guard let url = uploaded.first else {
                throw APIError.message(Tr("图片上传失败"))
            }
            let width = payload.widths.first ?? 0
            let height = payload.heights.first ?? 0
            return try await sendPendingMediaMessage(
                kind: "image",
                content: url,
                pending: pending,
                imgW: width,
                imgH: height
            )
        }

        if payload.kind == "video" {
            let cachedRemote = payload.remotePath?.trimmingCharacters(
                in: .whitespacesAndNewlines
            ) ?? ""
            let source = payload.paths.first.map {
                URL(fileURLWithPath: $0)
            }
            guard !cachedRemote.isEmpty
                    || source.map({ FileManager.default.fileExists(atPath: $0.path) }) == true else {
                throw APIError.message(Tr("视频文件还没准备好"))
            }
            let seconds = max(1, payload.seconds)
            let width = payload.widths.first ?? 0
            let height = payload.heights.first ?? 0
            let coverTask = Task { () -> (url: String, data: Data, image: UIImage)? in
                guard payload.remoteCoverPath?.isEmpty != false,
                      let path = payload.coverPath,
                      let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
                      let image = UIImage(data: data),
                      let uploaded = try? await API.shared.uploadImageForSend(
                          image,
                          original: false
                      ) else {
                    return nil
                }
                return (uploaded.url, uploaded.data, image)
            }

            var remote = cachedRemote
            if remote.isEmpty {
                guard var file = source else {
                    throw APIError.message(Tr("视频文件还没准备好"))
                }
                var uploadFrom = 0.03
                if !payload.original, await MediaTool.needsCompress(file) {
                    uploadFrom = 0.42
                    file = (await MediaTool.compress(file) { value in
                        DispatchQueue.main.async {
                            pendingMediaProgress[pending.id] =
                                min(0.42, 0.03 + value * 0.39)
                        }
                    }) ?? file
                }
                let fileExtension = file.pathExtension.lowercased()
                let mime = fileExtension == "mov"
                    ? "video/quicktime"
                    : "video/mp4"
                let from = uploadFrom
                remote = try await API.shared.uploadBinaryFile(
                    file,
                    mime: mime,
                    skipTranscode: true,
                    onProgress: { value in
                        DispatchQueue.main.async {
                            pendingMediaProgress[pending.id] =
                                min(0.97, from + value * (0.97 - from))
                        }
                    }
                )
                LocalStore.keepOriginal(remote, from: file)

                var checkpoint = payload
                checkpoint.remotePath = remote
                if let index = outbox.firstIndex(where: { $0.id == pending.id }) {
                    outbox[index].content = checkpoint.json
                    persistOutboxAfterFrame()
                }
            }

            var coverURL = payload.remoteCoverPath
            if let cover = await coverTask.value {
                seedLocalImage(cover.url, cover.image, data: cover.data)
                coverURL = cover.url
            }
            var readyPayload = payload
            readyPayload.remotePath = remote
            readyPayload.remoteCoverPath = coverURL
            if let index = outbox.firstIndex(where: { $0.id == pending.id }) {
                outbox[index].content = readyPayload.json
                persistOutboxAfterFrame()
            }
            pendingMediaProgress[pending.id] = 0.97

            var body: [String: Any] = ["url": remote, "seconds": seconds]
            if width > 1, height > 1 {
                body["w"] = width
                body["h"] = height
            }
            if let coverURL { body["cover"] = coverURL }
            let json = (try? JSONSerialization.data(withJSONObject: body))
                .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
            return try await sendPendingMediaMessage(
                kind: "video",
                content: json,
                pending: pending
            )
        }

        if payload.kind == "file" {
            guard let path = payload.paths.first,
                  FileManager.default.fileExists(atPath: path) else {
                throw APIError.message(Tr("本地文件还没有准备好"))
            }
            let file = URL(fileURLWithPath: path)
            let mime = payload.mime.isEmpty
                ? "application/octet-stream"
                : payload.mime
            let remote = try await API.shared.uploadBinaryFile(
                file,
                mime: mime,
                skipTranscode: true,
                onProgress: { value in
                    DispatchQueue.main.async {
                        let current = pendingMediaProgress[pending.id] ?? 0.02
                        pendingMediaProgress[pending.id] =
                            min(0.97, max(current, value * 0.97))
                    }
                }
            )
            LocalStore.keepOriginal(remote, from: file)
            await MainActor.run {
                pendingMediaProgress[pending.id] = 1
            }
            let body: [String: Any] = [
                "url": remote,
                "name": payload.fileName.isEmpty
                    ? file.lastPathComponent
                    : payload.fileName,
                "bytes": max(
                    payload.byteCount,
                    (try? file.resourceValues(forKeys: [.fileSizeKey])
                        .fileSize) ?? 0
                ),
                "mime": mime
            ]
            let json = (try? JSONSerialization.data(withJSONObject: body))
                .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
            return try await sendPendingMediaMessage(
                kind: "file",
                content: json,
                pending: pending
            )
        }

        throw APIError.message(Tr("不支持的本地媒体类型"))
    }

    private func sendPendingMediaMessage(kind: String,
                                         content: String,
                                         pending: PendingMsg,
                                         imgW: Int = 0,
                                         imgH: Int = 0) async throws -> Message? {
        // The binary already landed on the media origin. The dual-cell TLS
        // gateway routes this small envelope to the chat shard that owns it.
        return try await API.shared.send(
            chatId: chat.id,
            kind: kind,
            content: content,
            mentions: pending.mentions,
            clientId: pending.id,
            imgW: imgW,
            imgH: imgH,
            quote: Self.quoteDict(pending.quoteJSON)
        )
    }

    private func cleanupOptimisticMedia(_ payload: PendingMediaPayload) {
        let rootPath = LocalStore.root.standardizedFileURL.path
        var files = Set(payload.paths)
        if let coverPath = payload.coverPath { files.insert(coverPath) }
        for path in files {
            let url = URL(fileURLWithPath: path).standardizedFileURL
            guard url.path.hasPrefix(rootPath + "/") else { continue }
            try? FileManager.default.removeItem(at: url)
        }
    }

    private func tapRedPacket(_ info: RedPacketInfo) {
        if info.fromId != myId && info.stillOpen && !info.claimed(by: myId) {
            openRedPacket = info
        } else {
            redPacketDetail = info.id
        }
    }

    private func dataURLToImage(_ s: String) -> UIImage? {
        guard let comma = s.firstIndex(of: ","),
              let data = Data(base64Encoded: String(s[s.index(after: comma)...])) else { return nil }
        return UIImage(data: data)
    }

    private static func jsonStringArray(_ items: [String]) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: items),
              let s = String(data: data, encoding: .utf8) else { return "[]" }
        return s
    }

    private func stageDraftImages(_ images: [UIImage]) {
        guard !images.isEmpty else { return }
        let room = max(0, 9 - draftImages.count)
        guard room > 0 else {
            app.show(Tr("一次最多发送 9 张照片"))
            return
        }
        if images.count > room {
            app.show(Tr("一次最多发送 9 张照片，多出的已忽略"))
        }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
            draftImages.append(contentsOf: images.prefix(room))
        }
        focused = false
        panel = .none
    }

    private func sendDraftImages() {
        guard relationshipAllowsSending() else { return }
        let images = draftImages
        guard !images.isEmpty else { return }
        animateComposerSend()
        withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
            draftImages.removeAll()
        }
        sendMedia(.images(images), live: false, original: false)
    }

    @discardableResult
    private func enqueueOptimisticMedia(
        id: String = UUID().uuidString,
        kind: String,
        images: [UIImage],
        initialPayload: PendingMediaPayload? = nil
    ) -> String {
        let payload = initialPayload ?? PendingMediaPayload.placeholder(
            kind: kind,
            original: false
        )
        let pending = PendingMsg(
            id: id,
            kind: kind,
            content: payload.json,
            sending: true
        )
        pendingMediaPreviews[id] = images
        pendingMediaProgress[id] = 0.02
        nativeMessageController.prepareForOutgoingTailAppend(
            following: nativePendingItemID(id)
        )
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            outbox.append(pending)
            app.previewOutgoingMessage(
                chat,
                clientId: id,
                kind: kind,
                content: payload.json
            )
        }
        followOwnSendUntil = Date().addingTimeInterval(5)
        persistOutboxAfterFrame()
        pinToBottomSoon(force: true)
        SystemHaptics.soft()
        return id
    }

    private func commitOptimisticMedia(_ id: String,
                                       payload: PendingMediaPayload) {
        guard let index = outbox.firstIndex(where: { $0.id == id }) else {
            // A replaced chat view can finish staging after another view has
            // loaded the queue. Preserve the staged bytes in that race.
            return
        }
        outbox[index].content = payload.json
        outbox[index].sending = false
        pendingMediaProgress[id] = 0.03
        persistOutboxAfterFrame()
        pinToBottomSoon()
        Task { await flushOutbox() }
    }

    private func enqueueOptimisticImages(_ images: [UIImage],
                                         original: Bool,
                                         preserveResolution: Bool) {
        guard !images.isEmpty else { return }
        let kind = images.count > 1 ? "images" : "image"
        let id = UUID().uuidString
        let directory = LocalStore.outboxDirectory("image")
        var previewPaths: [String] = []
        var previewWidths: [Int] = []
        var previewHeights: [Int] = []
        for (index, image) in images.enumerated() {
            let path = directory.appendingPathComponent(
                "outbox-\(id)-\(index).jpg"
            ).path
            previewPaths.append(path)
            let px = image.sendPixelSize
            previewWidths.append(px.w)
            previewHeights.append(px.h)
            seedLocalImageMemory(path, image)
        }
        _ = enqueueOptimisticMedia(
            id: id,
            kind: kind,
            images: images,
            initialPayload: PendingMediaPayload(
                kind: kind,
                paths: previewPaths,
                widths: previewWidths,
                heights: previewHeights,
                seconds: 0,
                coverPath: previewPaths.first,
                original: original
            )
        )
        Task {
            let payload = await Task.detached(priority: .userInitiated) {
                () -> PendingMediaPayload in
                var paths: [String] = []
                var widths: [Int] = []
                var heights: [Int] = []
                for (index, image) in images.enumerated() {
                    let side: CGFloat = original ? 1920 : 1280
                    let quality: CGFloat = preserveResolution
                        ? 1.0
                        : (original ? 0.88 : 0.75)
                    let data = preserveResolution
                        ? image.jpegData(compressionQuality: quality)
                        : image.resizedJPEG(maxSide: side, quality: quality)
                    guard let data, !data.isEmpty else { continue }
                    let file = directory.appendingPathComponent(
                        "outbox-\(id)-\(index).jpg"
                    )
                    guard (try? data.write(to: file, options: .atomic)) != nil else {
                        continue
                    }
                    let px = image.sendPixelSize
                    paths.append(file.path)
                    widths.append(px.w)
                    heights.append(px.h)
                }
                return PendingMediaPayload(
                    kind: kind,
                    paths: paths,
                    widths: widths,
                    heights: heights,
                    seconds: 0,
                    coverPath: paths.first,
                    original: original
                )
            }.value
            await MainActor.run {
                commitOptimisticMedia(id, payload: payload)
            }
        }
    }

    private func enqueueOptimisticVideo(_ url: URL,
                                        cover: UIImage?,
                                        original: Bool) {
        let images = [cover].compactMap { $0 }
        let id = UUID().uuidString
        _ = enqueueOptimisticMedia(
            id: id,
            kind: "video",
            images: images,
            initialPayload: PendingMediaPayload(
                kind: "video",
                paths: [url.path],
                widths: [],
                heights: [],
                seconds: 0,
                coverPath: nil,
                original: original
            )
        )
        Task {
            let payload = await Task.detached(priority: .userInitiated) {
                () -> PendingMediaPayload? in
                let ext = url.pathExtension.isEmpty ? "mov" : url.pathExtension
                guard let file = LocalStore.stageOutboxFile(
                    from: url,
                    kind: "video",
                    name: "outbox-\(id).\(ext)"
                ) else {
                    return nil
                }

                let detectedCover = await MediaTool.firstFrame(file)
                let resolvedCover = cover ?? detectedCover
                var coverPath: String?
                if let resolvedCover,
                   let data = resolvedCover.jpegData(compressionQuality: 0.82) {
                    coverPath = LocalStore.writeOutboxData(
                        data,
                        kind: "image",
                        name: "outbox-\(id)-cover.jpg"
                    )?.path
                }

                let wh = await MediaTool.aspect(file)
                let seconds = await MediaTool.seconds(file)
                return PendingMediaPayload(
                    kind: "video",
                    paths: [file.path],
                    widths: [wh?.w ?? Int(resolvedCover?.size.width ?? 0)],
                    heights: [wh?.h ?? Int(resolvedCover?.size.height ?? 0)],
                    seconds: seconds,
                    coverPath: coverPath,
                    original: original
                )
            }.value
            await MainActor.run {
                if let payload, !payload.paths.isEmpty {
                    pendingMediaPreviews[id] = payload.coverPath
                        .flatMap { UIImage(contentsOfFile: $0) }
                        .map { [$0] } ?? images
                    commitOptimisticMedia(id, payload: payload)
                } else {
                    outbox.removeAll { $0.id == id }
                    pendingMediaPreviews.removeValue(forKey: id)
                    pendingMediaProgress.removeValue(forKey: id)
                    rebuildIndex()
                    app.show(Tr("视频没有保存到本地，请重新选择"))
                }
            }
        }
    }

    private func sendMedia(_ p: MediaSendSheet.Payload, live: Bool, original: Bool) {
        guard relationshipAllowsSending() else { return }
        switch p {
        case .image(let img, let nativeCamera):
            enqueueOptimisticImages(
                [img],
                original: original,
                preserveResolution: nativeCamera
            )

        case .images(let list):
            guard !list.isEmpty else { return }
            enqueueOptimisticImages(
                list,
                original: original,
                preserveResolution: false
            )

        case .video(let url, let preview):
            enqueueOptimisticVideo(url, cover: preview, original: original)

        case .live(let img, let url):

            if !live { sendImage(img); return }
            uploading = true
            sendingIsLivePhoto = true
            sendProgress = 0.02
            sendingPreview = img
            sendingPreviews = [img]
            sendingMedia = Tr("实况发送中…")
            scrollTick += 1
            Task {
                do {
                    let upstream = try await API.shared.uploadImageForSend(
                        img,
                        original: original
                    )
                    let iurl = upstream.url
                    seedLocalImage(iurl, img, data: upstream.data)
                    DispatchQueue.main.async { sendProgress = 0.25 }
                    var file = url
                    var uploadFrom = 0.25
                    if !original, await MediaTool.needsCompress(url) {
                        sendingMedia = Tr("实况压缩中…")
                        file = (await MediaTool.compress(url) { p in
                            DispatchQueue.main.async { sendProgress = 0.25 + p * 0.15 }
                        }) ?? url
                        uploadFrom = 0.4
                        sendingMedia = Tr("实况发送中…")
                    }
                    let from = uploadFrom
                    guard let vurl = await MediaTool.upload(file, onProgress: { p in
                        DispatchQueue.main.async { sendProgress = from + p * (1 - from) }
                    }, skipServerTranscode: true) else { throw APIError.message("实况上传失败") }

                    LocalStore.keepOriginal(vurl, from: file)
                    let body: [String: Any] = ["image": iurl, "video": vurl]
                    let json = (try? JSONSerialization.data(withJSONObject: body)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
                    let sent = try await API.shared.send(
                        chatId: chat.id,
                        kind: "livephoto",
                        content: json
                    )
                    appendVisibleMessage(try confirmedSentMessage(sent, kind: Tr("实况")))
                } catch { app.show((error as? APIError)?.errorDescription ?? Tr("实况发送失败")) }
                uploading = false
                sendingIsLivePhoto = false
                sendingMedia = ""
                sendingPreview = nil
                sendingPreviews = []
                await app.loadChats()
            }
        }
    }

    private func seedLocalImage(_ path: String, _ image: UIImage, data: Data) {
        guard !path.isEmpty else { return }
        seedLocalImageMemory(path, image)
        guard !data.isEmpty else { return }
        let stable = ImageCacheKey.stablePath(path)
        Task.detached(priority: .utility) {
            ImageStore.shared.diskWrite(path, data)
            if stable != path {
                ImageStore.shared.diskWrite(stable, data)
            }
            LocalStore.keep(path, data: data)
            if stable != path {
                LocalStore.keep(stable, data: data)
            }
        }
    }

    private func seedLocalImageMemory(_ path: String, _ image: UIImage) {
        guard !path.isEmpty else { return }
        let stable = ImageCacheKey.stablePath(path)
        ImageStore.shared.put(path, image)
        if stable != path {
            ImageStore.shared.put(stable, image)
        }
        ImageSizeCache.put(path, ImageBubble.thumb(image.size))
        ImageSizeCache.put(stable, ImageBubble.thumb(image.size))
    }

    private func sendImage(_ image: UIImage) {
        guard relationshipAllowsSending() else { return }
        uploading = true
        sendingPreview = image
        sendingPreviews = [image]
        sendingMedia = Tr("图片上传中…")
        let px = image.sendPixelSize
        Task {
            let t0 = Date()
            do {
                let upstream = try await API.shared.uploadImageForSend(
                    image,
                    original: false,
                    onProgress: { p in
                        DispatchQueue.main.async {
                            sendProgress = min(0.82, 0.02 + p * 0.80)
                        }
                    }
                )
                let url = upstream.url
                seedLocalImage(url, image, data: upstream.data)
                let tUp = Date()
                let sent = try await API.shared.send(
                    chatId: chat.id,
                    kind: "image",
                    content: url,
                    imgW: px.w,
                    imgH: px.h
                )
                appendVisibleMessage(try confirmedSentMessage(sent, kind: Tr("图片")))
                let tSend = Date()

                Task { await API.shared.callDiag("发图 压+传=\(Int(tUp.timeIntervalSince(t0) * 1000))ms"
                    + " 发送=\(Int(tSend.timeIntervalSince(tUp) * 1000))ms"
                    + " 原始=\(Int(image.size.width))x\(Int(image.size.height))") }
            } catch {
                app.show((error as? APIError)?.errorDescription ?? Tr("图片发送失败"))
            }
            uploading = false
            sendingMedia = ""
            sendingPreview = nil
            sendingPreviews = []
            await app.loadChats()
        }
    }

    private func finishVoice() {
        guard let got = recorder.end() else { return }
        voiceMode = true
        focused = false
        panel = .none
        guard got.seconds >= 1 else {
            try? FileManager.default.removeItem(at: got.url)
            return
        }
        // Keep the local recording as a preview. The user can listen, cancel,
        // or explicitly send without uploading a second copy.
        discardPendingVoice()
        pendingVoiceURL = stagePendingVoice(got.url)
        pendingVoiceSeconds = got.seconds
        pendingVoiceWaveform = got.waveform
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func stagePendingVoice(_ temporary: URL) -> URL {
        let ext = temporary.pathExtension.isEmpty ? "m4a" : temporary.pathExtension
        let path = "local-voice-\(UUID().uuidString).\(ext)"
        LocalStore.keepOriginal(path, from: temporary)
        if let local = LocalStore.localURL(path),
           FileManager.default.fileExists(atPath: local.path) {
            try? FileManager.default.removeItem(at: temporary)
            return local
        }
        return temporary
    }

    private func discardPendingVoice() {
        if let url = pendingVoiceURL {
            let id = "pending-\(url.lastPathComponent)"
            if voicePlayingID == id { voicePlayer.stop() }
            try? FileManager.default.removeItem(at: url)
        }
        pendingVoiceURL = nil
        pendingVoiceSeconds = 0
        pendingVoiceWaveform = []
    }

    private func sendPendingVoice() {
        guard relationshipAllowsSending() else { return }
        guard let url = pendingVoiceURL else { return }
        let seconds = pendingVoiceSeconds
        let waveform = pendingVoiceWaveform
        pendingVoiceURL = nil
        pendingVoiceSeconds = 0
        pendingVoiceWaveform = []
        sendVoice(url: url, seconds: seconds, waveform: waveform)
    }

    private func transcribeMessage(_ m: Message) {
        guard let data = m.body.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let path = o["url"] as? String, !path.isEmpty else {
            app.show(Tr("这条语音找不到了"))
            return
        }
        let local = LocalStore.localURL(path)
        let localExists = local.map {
            FileManager.default.fileExists(atPath: $0.path)
        } ?? false
        let remote = API.shared.assetURL(path)
        guard localExists || remote != nil else {
            app.show(Tr("这条语音找不到了"))
            return
        }
        asrCache.removeValue(forKey: m.id)
        asrBusy.insert(m.id)
        Task {
            defer { asrBusy.remove(m.id) }
            guard await FileSpeech.authorize() else {
                app.show(Tr("请先在 设置 → 星言 → 语音识别 里允许，才能转文字"))
                return
            }
            var text = ""
            let audioData: Data?
            if localExists, let local {
                audioData = try? Data(contentsOf: local)
            } else if let remote {
                audioData = try? await API.shared.assetData(remote)
            } else {
                audioData = nil
            }
            if let d = audioData, !d.isEmpty {
                let ext = path.isEmpty ? "m4a" : (path as NSString).pathExtension
                let suffix = ext.isEmpty ? "m4a" : ext
                let tmp = FileManager.default.temporaryDirectory
                    .appendingPathComponent("asr-\(m.id).\(suffix)")
                try? d.write(to: tmp)
                text = await FileSpeech.recognize(url: tmp)
                try? FileManager.default.removeItem(at: tmp)
            }
            if text.isEmpty {
                app.show(Tr("没听清，再说一次或者直接发语音"))
            } else {

                VoiceText.set(m.id, text)
                withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                    asrCache[m.id] = text
                }
            }
        }
    }

    private func transcribeToInput(_ url: URL) {
        Task {
            guard await FileSpeech.authorize() else {
                app.show(Tr("请先在 设置 → 星言 → 语音识别 里允许，才能转文字"))
                return
            }
            let text = await FileSpeech.recognize(url: url)
            if text.isEmpty {
                app.show(Tr("没听清，再说一次或者直接发语音"))
            } else {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.90)) {
                    input = text
                    voiceMode = false
                }
            }
        }
    }

    private func sendVoice(url: URL, seconds: Int, waveform: [CGFloat]) {
        guard relationshipAllowsSending() else { return }
        Task { @MainActor in
            let effect = VoiceChangerStore.shared.current
            var file = url
            if effect.id != "origin" {
                file = await Task.detached(priority: .userInitiated) {
                    VoiceChanger.process(url, preset: effect)
                }.value
            }
            guard let data = try? Data(contentsOf: file), !data.isEmpty else {
                app.show(Tr("录音读不到，再录一次"))
                return
            }
            let ext = file.pathExtension.isEmpty ? "m4a" : file.pathExtension
            let stagedPath = "local-voice-\(UUID().uuidString).\(ext)"
            let staged = await Task.detached(priority: .utility) {
                LocalStore.keepOriginal(stagedPath, from: file)
                return LocalStore.has(stagedPath)
            }.value
            guard staged else {
                app.show(Tr("语音保存失败，再录一次"))
                return
            }

            var info: [String: Any] = [
                "url": stagedPath,
                "seconds": seconds,
                "bytes": data.count
            ]
            if !waveform.isEmpty {
                info["wave"] = waveform.map { Double(($0 * 1000).rounded() / 1000) }
            }
            let body = (try? JSONSerialization.data(withJSONObject: info))
                .flatMap { String(data: $0, encoding: .utf8) }
                ?? "{\"url\":\"\(stagedPath)\",\"seconds\":\(seconds)}"

            // Insert the playable local voice row before any network work.
            send(kind: "audio", content: body)
            try? FileManager.default.removeItem(at: url)
            if file != url { try? FileManager.default.removeItem(at: file) }
        }
    }

    private func prepareAudioContentForSend(_ raw: String) async throws -> String {
        guard let data = raw.data(using: .utf8),
              var object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let path = object["url"] as? String,
              path.hasPrefix("local-voice-"),
              let local = LocalStore.localURL(path),
              FileManager.default.fileExists(atPath: local.path) else {
            return raw
        }
        let remote = try await API.shared.uploadBinaryFile(
            local,
            mime: "audio/mp4",
            skipTranscode: true
        ) { _ in }
        LocalStore.keepOriginal(remote, from: local)
        object["url"] = remote
        let encoded = try JSONSerialization.data(withJSONObject: object)
        return String(data: encoded, encoding: .utf8) ?? raw
    }

    private func sendFile(_ url: URL) {
        sendFiles([url])
    }

    private func sendFiles(_ urls: [URL]) {
        guard relationshipAllowsSending() else { return }
        guard !urls.isEmpty else { return }
        Task {
            for u in urls {
                let accessing = u.startAccessingSecurityScopedResource()
                await uploadAndSendFile(u)
                if accessing { u.stopAccessingSecurityScopedResource() }
            }
        }
    }

    private func openFilePicker() {
        showFile = true
    }

    private func normalizedPlusItems(_ raw: [PlusItem]) -> [PlusItem] {
        var items = raw.filter { $0.enabled != false }
        if !items.contains(where: { ($0.action ?? "").lowercased() == "camera" }) {
            let camera = PlusItem(id: "camera-fallback", label: Tr("拍摄"),
                                  icon: "camera", action: "camera", enabled: true)
            items.insert(camera, at: 0)
        }
        if !items.contains(where: { ($0.action ?? "").lowercased() == "starlight" }) {
            let starlight = PlusItem(
                id: "starlight-fallback",
                label: Tr("星光"),
                icon: "star.fill",
                action: "starlight",
                enabled: true
            )
            items.insert(starlight, at: min(2, items.count))
        }
        if let index = items.firstIndex(where: {
            ($0.action ?? "").lowercased() == "handwriting"
        }) {
            items[index].label = Tr("手写")
            items[index].icon = "handwriting"
        } else {
            let handwriting = PlusItem(
                id: "handwriting-fallback",
                label: Tr("手写"),
                icon: "handwriting",
                action: "handwriting",
                enabled: true
            )
            items.insert(handwriting, at: min(2, items.count))
        }
        if !items.contains(where: {
            ($0.action ?? "").lowercased() == "doodle"
        }) {
            let doodle = PlusItem(
                id: "doodle-fallback",
                label: Tr("涂鸦"),
                icon: "paintbrush.pointed.fill",
                action: "doodle",
                enabled: true
            )
            items.insert(doodle, at: min(3, items.count))
        }
        if let i = items.firstIndex(where: { $0.action == "file" }) {
            if i >= 8 {
                let file = items.remove(at: i)
                items.insert(file, at: min(7, items.count))
            }
        } else {
            let file = PlusItem(id: "file-fallback", label: Tr("文件"),
                                icon: "file", action: "file", enabled: true)
            items.insert(file, at: min(7, items.count))
        }
        return items
    }

    private static var localPlusItems: [PlusItem] {
        [
            PlusItem(id: "p01", label: "照片", icon: "photo", action: "photo", enabled: true),
            PlusItem(id: "p02", label: "拍摄", icon: "camera", action: "camera", enabled: true),
            PlusItem(id: "p-hand", label: "手写", icon: "handwriting",
                     action: "handwriting", enabled: true),
            PlusItem(id: "p-doodle", label: "涂鸦", icon: "paintbrush.pointed.fill",
                     action: "doodle", enabled: true),
            PlusItem(id: "p-star", label: "星光", icon: "star.fill",
                     action: "starlight", enabled: true),
            PlusItem(id: "p03", label: "视频通话", icon: "video", action: "videocall", enabled: true),
            PlusItem(id: "p04", label: "位置", icon: "location", action: "location", enabled: true),
            PlusItem(id: "p05", label: "红包", icon: "redpacket", action: "redpacket", enabled: true),
            PlusItem(id: "p06", label: "礼物", icon: "gift", action: "gift", enabled: true),
            PlusItem(id: "p07", label: "转账", icon: "transfer", action: "transfer", enabled: true),
        PlusItem(id: "p08", label: "说话发送", icon: "voice", action: "voice", enabled: true),
            PlusItem(id: "p09", label: "收藏", icon: "favorite", action: "favorite", enabled: true),
            PlusItem(id: "p10", label: "名片", icon: "card", action: "card", enabled: true),
            PlusItem(id: "p11", label: "文件", icon: "file", action: "file", enabled: true),
            PlusItem(id: "p12", label: "音乐", icon: "music", action: "music", enabled: true),
            PlusItem(id: "p13", label: "卡券", icon: "coupon", action: "coupon", enabled: true),
            PlusItem(id: "p16", label: "共享屏幕", icon: "screen",
                     action: "screenshare", enabled: true)
        ]
    }

    private func refreshPlusPanelConfig() async {
        guard let items = try? await API.shared.plusPanel(), !items.isEmpty else { return }
        let next = normalizedPlusItems(items)
        guard next != plusItems else { return }
        plusItems = next
    }

    private func sendExistingFile(_ f: API.MyFileItem) {
        guard relationshipAllowsSending() else { return }
        let url = f.url ?? ""
        guard !url.isEmpty else { app.show(Tr("这个文件找不到了")); return }
        let name = f.fileName.replacingOccurrences(of: "\"", with: "")
                      .replacingOccurrences(of: "\\", with: "")
        let content = "{\"url\":\"\(url)\",\"name\":\"\(name)\",\"bytes\":\(f.bytes ?? 0)}"
        send(kind: "file", content: content)
    }

    private func uploadAndSendFile(_ url: URL,
                                   transfer: FileTransferState? = nil,
                                   clientId suppliedClientId: String = "") async {
        let ok = url.startAccessingSecurityScopedResource()
        defer { if ok { url.stopAccessingSecurityScopedResource() } }

        let values = try? url.resourceValues(
            forKeys: [.fileSizeKey, .nameKey, .isRegularFileKey]
        )
        let sizeBytes = values?.fileSize ?? 0
        let name = values?.name ?? url.lastPathComponent
        if FileUploadUX.exceedsLimit(sizeBytes) {
            app.show(FileUploadUX.limitMessage)
            return
        }
        guard sizeBytes > 0 else {
            app.show(Tr("读不到这个文件"))
            return
        }
        let sourceMime = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType
            ?? "application/octet-stream"
        let clientId = suppliedClientId.isEmpty
            ? UUID().uuidString
            : suppliedClientId
        if let transfer {
            filePreviewTransferStates[clientId] = transfer
        }
        let optimistic = PendingMediaPayload(
            kind: "file",
            paths: [url.path],
            widths: [],
            heights: [],
            seconds: 0,
            coverPath: url.path,
            original: true,
            fileName: name,
            mime: sourceMime,
            byteCount: sizeBytes
        )
        let pending = PendingMsg(
            id: clientId,
            kind: "file",
            content: optimistic.json,
            sending: true
        )
        nativeMessageController.prepareForOutgoingTailAppend(
            following: nativePendingItemID(clientId)
        )
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            outbox.append(pending)
            pendingMediaProgress[clientId] = 0.02
            app.previewOutgoingMessage(
                chat,
                clientId: clientId,
                kind: "file",
                content: optimistic.json
            )
        }
        registerTransferJob(pending, payload: optimistic)
        followOwnSendUntil = Date().addingTimeInterval(5)
        persistOutboxAfterFrame()
        pinToBottomSoon(force: true)
        SystemHaptics.soft()

        do {
            guard let stagedPath = await stageFileForSend(
                url,
                clientId: clientId,
                name: name
            ) else {
                throw APIError.message(Tr("文件保存失败"))
            }
            var ready = optimistic
            ready.paths = [stagedPath]
            ready.coverPath = stagedPath
            commitOptimisticMedia(clientId, payload: ready)
            registerTransferJob(pending, payload: ready)
            transfer?.prepare(name: name, bytes: sizeBytes)
            transfer?.upload(progress: 0.04)
        } catch {
            let reason = (error as? APIError)?.errorDescription
                ?? Tr("文件保存失败")
            if let index = outbox.firstIndex(where: { $0.id == clientId }) {
                outbox[index].sending = false
                outbox[index].failed = true
                outbox[index].failureReason = reason
            }
            pendingMediaProgress[clientId] = 0.02
            persistOutboxAfterFrame()
            transfer?.failed(reason)
            FileTransferCenter.shared.fail(clientId, reason: reason)
            app.show(reason)
        }
    }

    private func stageFileForSend(_ source: URL,
                                  clientId: String,
                                  name: String) async -> String? {
        await Task.detached(priority: .userInitiated) { () -> String? in
            let fm = FileManager.default
            let directory = LocalStore.outboxDirectory("file")
            let safeBase = name
                .replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: "\\", with: "_")
                .replacingOccurrences(of: ":", with: "_")
            let fallback = safeBase.isEmpty ? "file" : String(safeBase.prefix(140))
            let destination = directory.appendingPathComponent(
                "outbox-\(clientId)-\(fallback)"
            )
            let temporary = directory.appendingPathComponent(
                ".stage-\(clientId)-\(UUID().uuidString)"
            )
            var copied = false
            var coordinationError: NSError?
            NSFileCoordinator().coordinate(
                readingItemAt: source,
                options: .withoutChanges,
                error: &coordinationError
            ) { readable in
                do {
                    try? fm.removeItem(at: temporary)
                    try fm.copyItem(at: readable, to: temporary)
                    if fm.fileExists(atPath: destination.path) {
                        try fm.removeItem(at: destination)
                    }
                    try fm.moveItem(at: temporary, to: destination)
                    try? (destination as NSURL).setResourceValue(
                        URLFileProtection.complete,
                        forKey: .fileProtectionKey
                    )
                    copied = true
                } catch {
                    copied = false
                }
            }
            try? fm.removeItem(at: temporary)
            return copied ? destination.path : nil
        }.value
    }

    private func openFile(_ body: String) {
        guard let data = body.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let path = o["url"] as? String,
              !path.isEmpty else {
            app.show(Tr("这个文件找不到了"))
            return
        }
        let raw = (o["name"] as? String) ?? "文件"

        let name = MyFilesPickerView.previewName(raw, path: path)
        if let local = RemoteFileCache.localFile(path: path, preferredName: name) {
            filePreview = FilePreviewData(name: local.name, local: local.local,
                                          favoriteTitle: liveChat.name,
                                          favoriteFrom: "聊天文件")
            return
        }
        let bytes = (o["bytes"] as? NSNumber)?.intValue
            ?? (o["byteCount"] as? NSNumber)?.intValue
            ?? 0
        remoteFilePreview = RemoteFilePreviewData(
            name: name,
            path: path,
            bytes: bytes,
            favoriteTitle: liveChat.name,
            favoriteFrom: "聊天文件"
        )
    }

    private func prepareFileShare(_ m: Message) {
        guard let data = m.body.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let path = o["url"] as? String,
              !path.isEmpty else {
            app.show(Tr("这个文件找不到了"))
            return
        }
        let raw = (o["name"] as? String) ?? "文件"
        let name = MyFilesPickerView.previewName(raw, path: path)
        app.show(Tr("正在准备分享…"))
        Task {
            do {
                let file = try await RemoteFileCache.shared.file(path: path,
                                                                 preferredName: name)
                shareFile = FilePreviewData(name: file.name, local: file.local)
            } catch {
                app.show(Tr("文件下载失败，检查一下网络"))
            }
        }
    }

    private func doTransfer(amount: Double, note: String, method: String, password: String) {
        Task {
            do {
                try await API.shared.transfer(chatId: chat.id, amount: amount, note: note,
                                              method: method, password: password)
                await load(initial: true)
                await app.loadChats()
                app.show(Lang.isJapanese
                         ? "¥\(moneyFmt(amount)) を送金しました"
                         : "已转账 ¥\(moneyFmt(amount))")
            } catch {
                app.show((error as? APIError)?.errorDescription ?? Tr("转账失败"))
            }
        }
    }

    private func recall(_ message: Message) {
        let draft = message.senderId == myId && message.kindName == "text"
            ? message.body : ""
        Task {
            if let error = await API.shared.recall(chatId: chat.id, messageId: message.id) {
                app.show(error)
                return
            }
            let animated = applyRecallTransition(
                message.id,
                updateSummary: false
            )
            if animated {
                try? await Task.sleep(nanoseconds: 430_000_000)
            }
            markMessageRecalledLocally(message.id)
            app.applyRecallSummaryLocally(chat.id, messageId: message.id)
            await load(initial: true)
            await app.loadChats()
            guard !draft.isEmpty else { return }
            withAnimation(
                reduceMotion
                    ? nil
                    : .interactiveSpring(
                        response: 0.40,
                        dampingFraction: 0.84
                    )
            ) {
                reEditDraft = draft
            }
        }
    }

    private func canRecall(_ message: Message) -> Bool {
        guard !message.isRecalled,
              !message.id.isEmpty,
              message.senderId == myId,
              let createdAt = TimeFmt.date(message.createdAt) else { return false }
        let minutes = Int(UIConfig.num("chatRecallMinutes", 2).rounded())
        guard minutes > 0 else { return false }
        return Date().timeIntervalSince(createdAt) <= Double(minutes) * 60
    }

    private func toggleReaction(_ message: Message) {
        setReaction("❤️", on: message)
    }

    private func setReaction(
        _ reaction: String,
        on message: Message
    ) {
        guard !message.isRecalled, !message.id.isEmpty else { return }
        var next = messageReactions
        if next[message.id] == reaction {
            next.removeValue(forKey: message.id)
        } else {
            next[message.id] = reaction
        }
        messageReactions = next
        if let data = try? JSONEncoder().encode(next) {
            UserDefaults.standard.set(
                data,
                forKey: "chris.reactions." + chat.id
            )
        }
        nativeMessageController.updateReaction(
            id: message.id,
            reaction: next[message.id] ?? ""
        )
    }

    private func visibleMessageCell(
        _ messageId: String
    ) -> NativeChatBubbleCell? {
        guard let collection = ChatScrollHandle.shared.scroll
                as? UICollectionView else { return nil }
        return collection.visibleCells
            .compactMap { $0 as? NativeChatBubbleCell }
            .first { $0.selectionID == messageId }
    }

    @discardableResult
    private func playRecallAnimationIfVisible(
        _ messageId: String
    ) -> Bool {
        visibleMessageCell(messageId)?.playRecallAnimation() ?? false
    }

    @discardableResult
    private func playDeleteAnimationIfVisible(
        _ messageId: String
    ) -> Bool {
        visibleMessageCell(messageId)?.playDeleteAnimation() ?? false
    }

    @discardableResult
    private func applyRecallTransition(
        _ messageId: String,
        updateSummary: Bool
    ) -> Bool {
        guard !messageId.isEmpty,
              !recalledMessageIds.contains(messageId),
              recallTransitionGate.active.insert(messageId).inserted else {
            return false
        }
        let animated = playRecallAnimationIfVisible(messageId)
        let chatId = chat.id
        if animated {
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 420_000_000)
                markMessageRecalledLocally(messageId)
                recallTransitionGate.active.remove(messageId)
                if updateSummary {
                    app.applyRecallSummaryLocally(
                        chatId,
                        messageId: messageId
                    )
                }
            }
        } else {
            markMessageRecalledLocally(messageId)
            recallTransitionGate.active.remove(messageId)
            if updateSummary {
                app.applyRecallSummaryLocally(
                    chatId,
                    messageId: messageId
                )
            }
        }
        return animated
    }

    private func markMessageRecalledLocally(_ messageId: String) {
        let inserted = recalledMessageIds.insert(messageId).inserted
        if inserted {
            UserDefaults.standard.set(
                Array(recalledMessageIds.suffix(3000)),
                forKey: "chris.recalled." + chat.id
            )
        }
        guard let index = messages.firstIndex(where: { $0.id == messageId }),
              messages[index].isRecalled != true else { return }
        messages[index].recalled = true
        rebuildIndex()
        schedulePersist()
    }

    private func jumpToMessage(_ id: String, seq targetSeq: Int? = nil) {
        guard !id.isEmpty else { return }
        if messages.contains(where: { $0.id == id }) {
            nativeMessageController.scrollToID(id, at: .centeredVertically, animated: true)
            return
        }
        Task { @MainActor in
            if let targetSeq, targetSeq > 0,
               targetSeq < (messages.first?.seq ?? Int.max) {
                await loadAroundSearchResult(id: id, targetSeq: targetSeq)
            } else {
                var tries = 0
                while hasOlder, tries < 12, !messages.contains(where: { $0.id == id }) {
                    await loadOlder()
                    tries += 1
                }
            }
            guard messages.contains(where: { $0.id == id }) else {
                app.show(Tr("这条聊天记录暂时无法定位，请重试"))
                return
            }
            try? await Task.sleep(nanoseconds: 80_000_000)
            nativeMessageController.scrollToID(id, at: .centeredVertically, animated: true)
        }
    }

    /// 搜索结果自带 seq，直接取目标前后各一页。不能从最新消息一页页倒着
    /// 翻到目标，否则深层历史会碰到 2 万条保护上限，点了结果也落不到原气泡。
    private func loadAroundSearchResult(id: String, targetSeq: Int) async {
        guard !loadingOlder, targetSeq > 0 else { return }
        isJumpingToSearchResult = true
        loadingOlder = true
        holdScroll = true
        defer {
            loadingOlder = false
            isJumpingToSearchResult = false
        }
        do {
            async let olderResult = API.shared.messages(
                chatId: chat.id,
                limit: chatHistoryPageSize,
                before: targetSeq + 1
            )
            async let newerResult = API.shared.messagesSince(
                chatId: chat.id,
                since: max(0, targetSeq - 1),
                limit: chatHistoryPageSize
            )
            let older = try await olderResult
            let newer = try await newerResult
            var merged: [String: Message] = [:]
            for message in older.messages { merged[message.id] = message }
            for message in newer.messages { merged[message.id] = message }
            let rows = visibleMessages(
                merged.values.sorted(by: messageSortsBefore)
            )
            guard rows.contains(where: { $0.id == id }) else {
                holdScroll = false
                app.show(Tr("这条聊天记录暂时无法定位，请重试"))
                return
            }
            messages = rows
            hasOlder = older.hasMore
            hasNewer = newer.hasMore
            newerHistoryCursor = newer.hasMore
                ? (newer.messages.lazy.compactMap(\.seq).max() ?? 0)
                : newestHistorySeq
            rebuildIndex()
            await Task.yield()

            var located = false
            for _ in 0..<5 where !located {
                try? await Task.sleep(nanoseconds: 70_000_000)
                located = nativeMessageController.scrollToID(
                    id,
                    at: .centeredVertically,
                    animated: false
                )
            }
            holdScroll = false
            atBottom = false
            wasAtBottom = false
            if located {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } else {
                app.show(Tr("这条聊天记录暂时无法定位，请重试"))
            }
        } catch {
            holdScroll = false
            lastOlderLoad = Date.distantPast
            app.show(Tr("聊天记录加载失败，请重试"))
        }
    }

    private func loadHistory(to targetId: String, targetSeq: Int) async {
        let firstSeq = oldestHistorySeq
        guard !loadingOlder, firstSeq > targetSeq else { return }
        loadingOlder = true
        lastOlderLoad = Date()
        defer { loadingOlder = false }

        var cursor = firstSeq
        var pageHasMore = true
        var older: [Message] = []

        while pageHasMore, cursor > targetSeq, older.count < 20_000, !Task.isCancelled {
            do {
                let page = try await API.shared.messages(chatId: chat.id, limit: 100, before: cursor)
                if page.messages.isEmpty {
                    pageHasMore = false
                    break
                }
                older.append(contentsOf: page.messages)
                pageHasMore = page.hasMore
                if page.messages.contains(where: { $0.id == targetId }) { break }
                let next = page.messages.compactMap(\.seq).min() ?? 0
                if next <= 0 || next >= cursor { break }
                cursor = next
            } catch {
                lastOlderLoad = Date.distantPast
                ChatScrollDiag.shared.note("聊天记录加载失败，保留当前内容并等待重试")
                return
            }
        }

        guard !older.isEmpty else { return }
        let keep = messages.first?.id
        holdScroll = true
        var mergedById = Dictionary(
            messages.map { ($0.id, $0) },
            uniquingKeysWith: { _, latest in latest }
        )
        for message in older { mergedById[message.id] = message }
        let merged = mergedById.values.sorted(by: messageSortsBefore)
        messages = visibleMessages(merged)
        hasOlder = pageHasMore
        rebuildIndex()

        if let keep {
            DispatchQueue.main.async {
                nativeMessageController.scrollToID(keep, at: .top, animated: false)
                holdScroll = false
            }
        }
        if keep == nil { holdScroll = false }
    }

    private func report(_ message: Message) {
        let target = message.senderId ?? ""
        guard !target.isEmpty else { return }
        Task {
            await API.shared.report(userId: target, chatId: chat.id,
                                    reason: "聊天内容举报",
                                    content: String(message.body.prefix(200)))
            app.show(Tr("已举报，管理员会处理"))
        }
    }

    private func schedulePersist() {
        persistTask?.cancel()
        let clearVersion = LocalStore.clearVersion(chat.id)

        persistTask = Task { @MainActor [messages, chatId = chat.id] in
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            if Task.isCancelled { return }
            let list = messages
            Task.detached(priority: .utility) {
                LocalStore.saveChat(
                    chatId,
                    list,
                    expectedClearVersion: clearVersion
                )
            }
        }
    }

    private func load(initial: Bool) async {
        if initial, messages.isEmpty, let cached = app.prefetched[chat.id], !cached.isEmpty {
            let rows = visibleMessages(cached)
            if !rows.isEmpty {
                messages = Array(rows.suffix(activeInitialMessageWindow))
                hasOlder = rows.count > messages.count
                hasNewer = false
                newerHistoryCursor = newestHistorySeq
            }
        }
        if initial {
            let chatId = chat.id
            let local = await Task.detached(priority: .userInitiated) {
                LocalStore.cachedMessages(
                    chatId,
                    before: nil,
                    limit: activeInitialMessageWindow
                )
            }.value
            if !local.messages.isEmpty {
                let rows = visibleMessages(local.messages)
                if !rows.isEmpty {
                    var mergedById = Dictionary(
                        messages.map { ($0.id, $0) },
                        uniquingKeysWith: { _, latest in latest }
                    )
                    for message in rows {
                        mergedById[message.id] = message
                    }
                    let mergedRows = visibleMessages(
                        Array(mergedById.values)
                    )
                    messages = Array(
                        mergedRows.suffix(activeInitialMessageWindow)
                    )
                    hasOlder = local.hasMore
                        || mergedRows.count > messages.count
                    hasNewer = false
                    newerHistoryCursor = newestHistorySeq
                    app.rememberChatPageMessages(chat.id, messages)
                    prefetchRecentFiles()
                }
            }
        }

        if initial {
            // 缓存用于立即放开聊天页；网络首屏继续在后台补齐最新消息。
            initialCacheReady = true
        }
        do {

            let cachedLastSeq = messages.compactMap { $0.seq }.max() ?? 0
            let incrementalSince = !initial && cachedLastSeq > 0
            let pageCursor = incrementalSince
                && hasNewer
                && newerHistoryCursor > 0
                ? newerHistoryCursor
                : cachedLastSeq
            let result: (chat: Chat?, messages: [Message], hasMore: Bool)
            if initial {
                result = try await initialMessageBatch()
            } else if incrementalSince {
                result = try await API.shared.messagesSince(
                    chatId: chat.id,
                    since: pageCursor,
                    limit: chatHistoryPageSize
                )
            } else {
                result = try await initialMessageBatch()
            }

            var mergedById: [String: Message] = [:]
            for m in messages { mergedById[m.id] = m }
            for m in result.messages { mergedById[m.id] = m }
            let merged = mergedById.values.sorted(by: messageSortsBefore)
            let visible = visibleMessages(merged)

            let nextMessages = initial
                ? Array(visible.suffix(activeInitialMessageWindow))
                : Array(visible.suffix(maxMessageWindow))
            app.rememberChatPageMessages(
                chat.id,
                nextMessages
            )
            let same = !initial && nextMessages.count == messages.count
                && zip(nextMessages, messages).allSatisfy { $0.id == $1.id && $0.body == $1.body }
            if initial || !same {

                if initial {
                    unreadPresentation.raiseTo(
                        atLeast: chat.unreadCount
                    )
                } else if !messages.isEmpty {

                    let oldLastSeq = messages.last?.seq ?? 0
                    let incomingRows = result.messages.filter {
                        ($0.seq ?? 0) > oldLastSeq && $0.senderId != myId && $0.kindName != "system"
                    }
                    if !incomingRows.isEmpty {
                        unreadPresentation.add(
                            messageIDs: incomingRows.map(\.id),
                            increment: incomingRows.count
                        )
                    }
                }
                messages = nextMessages
                if let last = result.messages.last, let sq = last.seq {
                    Realtime.shared.ackDelivery(chatId: chat.id, seq: sq)
                }
            }
            if initial {
                hasOlder = result.hasMore
                    || nextMessages.count > result.messages.count
                    || (nextMessages.first?.seq ?? 0) < (result.messages.first?.seq ?? 0)
                hasNewer = false
                newerHistoryCursor = result.messages.lazy.compactMap(\.seq).max()
                    ?? newestHistorySeq
            } else if incrementalSince {
                let rawMax = result.messages.lazy.compactMap(\.seq).max()
                    ?? pageCursor
                hasNewer = result.hasMore
                newerHistoryCursor = result.hasMore
                    ? rawMax
                    : max(rawMax, newestHistorySeq)
            } else {
                hasNewer = false
                newerHistoryCursor = max(
                    result.messages.lazy.compactMap(\.seq).max() ?? 0,
                    newestHistorySeq
                )
                hasOlder = result.hasMore
                    || nextMessages.count > result.messages.count
            }
        } catch {
            ChatScrollDiag.shared.note("聊天记录加载失败，静默重试")
            if initial, messages.isEmpty {
                initialRetryTask?.cancel()
                initialRetryTask = Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 2_000_000_000)
                    guard !Task.isCancelled, messages.isEmpty else { return }
                    await load(initial: true)
                }
            }
        }
        if initial, !messages.isEmpty {
        initialRetryTask?.cancel()
        initialRetryTask = nil
        }
        rebuildIndex()
        seedUnreadMessageIDsIfNeeded()
        prefetchRecentFiles()
        loading = false
        autoOpenShopCard()

        if needBurnSweep {

            if Date().timeIntervalSince(lastBurnSweep) > 5 {
                lastBurnSweep = Date()
                let gone = await API.shared.burnSweep(chatId: chat.id)
                if !gone.isEmpty { burnAway(gone) }
            }
        }
    }

    private func cachedTailCoversConversation(_ chat: Chat,
                                              messages rows: [Message]) -> Bool {
        Self.cachedTailCoversConversation(chat, messages: rows)
    }

    private static func cachedTailCoversConversation(_ chat: Chat,
                                                     messages rows: [Message]) -> Bool {
        guard !rows.isEmpty else { return true }
        guard let expected = chat.lastMessage else { return true }
        if !(expected.id ?? "").isEmpty,
           rows.contains(where: { $0.id == expected.id }) {
            return true
        }
        guard let expectedAt = TimeFmt.date(expected.createdAt),
              let cachedAt = rows.compactMap({
                  TimeFmt.date($0.createdAt)
              }).max() else {
            return false
        }
        return cachedAt >= expectedAt
    }

    private func prefetchRecentFiles() {
        prefetchRecentChatMedia()
        let recent = Array(messages.suffix(80))
        Task.detached(priority: .utility) {
            var jobs: [(path: String, name: String, bytes: Int)] = []
            for message in recent.reversed()
            where message.kindName == "file" && jobs.count < 3 {
                guard let data = message.body.data(using: .utf8),
                      let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let path = object["url"] as? String, !path.isEmpty else { continue }
                let name = (object["name"] as? String) ?? "文件"
                let bytes = (object["bytes"] as? Int) ?? 0
                guard bytes > 0, bytes <= 30 * 1024 * 1024 else { continue }
                jobs.append((path, name, bytes))
            }
            for job in jobs {
                await RemoteFileCache.shared.prefetch(path: job.path,
                                                      preferredName: job.name,
                                                      bytes: job.bytes)
            }
        }
    }

    private func prefetchRecentChatMedia() {
        let recent = Array(messages.suffix(80))
        Task.detached(priority: .utility) {
            var paths: [String] = []
            var seen = Set<String>()

            func add(_ raw: String) {
                let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                let key = ImageCacheKey.stablePath(value)
                guard !value.isEmpty, !key.isEmpty,
                      seen.insert(key).inserted else { return }
                paths.append(value)
            }

            for message in recent.reversed() {
                switch message.kindName {
                case "image", "livephoto":
                    add(message.imagePath)
                case "images":
                    if let data = message.body.data(using: .utf8),
                       let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                       let list = object["paths"] as? [String] {
                        for path in list.prefix(6) { add(path) }
                    } else { add(message.imagePath) }
                case "video":
                    if let data = message.body.data(using: .utf8),
                       let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                       let cover = object["cover"] as? String {
                        add(cover)
                    }
                default:
                    break
                }
                if paths.count >= 24 { break }
            }

            for path in paths.prefix(24) {
                ImageStore.shared.prefetchImage(path, maxSide: 720)
            }
        }
    }

    /// Warm only the rows immediately outside the viewport. This is a cache
    /// hint, not a history trigger: paging, cursors and scroll anchors remain
    /// owned by NativeChatTimeline.
    private func preheatChatRows(firstID: String, lastID: String) {
        guard !messages.isEmpty else { return }
        let rawFirst = visibleMessageIndex(for: firstID) ?? 0
        let rawLast = visibleMessageIndex(for: lastID) ?? messages.count - 1
        let first = min(max(0, rawFirst), messages.count - 1)
        let last = min(max(first, rawLast), messages.count - 1)
        let lower = max(0, first - 20)
        let upper = min(messages.count - 1, last + 20)

        var paths: [String] = []
        var seen = Set<String>()
        func add(_ raw: String) {
            let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            let key = ImageCacheKey.stablePath(value)
            guard !value.isEmpty, !key.isEmpty,
                  seen.insert(key).inserted else { return }
            paths.append(value)
        }

        for message in messages[lower...upper] {
            let senderId = message.senderId ?? ""
            if let avatar = message.senderAvatar, !avatar.isEmpty {
                add(avatar)
            } else if let avatar = app.contact(for: senderId)?.avatarPath,
                      !avatar.isEmpty {
                add(avatar)
            }
            switch message.kindName {
            case "image", "livephoto":
                add(message.imagePath)
            case "images":
                if let data = message.body.data(using: .utf8),
                   let object = try? JSONSerialization.jsonObject(
                       with: data
                   ) as? [String: Any],
                   let list = object["paths"] as? [String] {
                    for path in list.prefix(9) { add(path) }
                } else { add(message.imagePath) }
            case "video":
                if let cover = Self.firstJSONString(message.body, key: "cover") {
                    add(cover)
                }
            default:
                break
            }
            if paths.count >= 48 { break }
        }
        guard !paths.isEmpty else { return }
        Task.detached(priority: .utility) {
            for path in paths.prefix(48) {
                ImageStore.shared.prefetchImage(path, maxSide: 520)
            }
        }
    }

    /// 首屏只拿一页。更早历史由接近上边缘时的自动消费链路补入。
    private func initialMessageBatch() async throws
        -> (chat: Chat?, messages: [Message], hasMore: Bool) {
        try await API.shared.messages(
            chatId: chat.id,
            limit: activeInitialMessageWindow,
            all: false
        )
    }

    private func burnCountText(_ deadline: Date, now: Date) -> String {
        let left = Int(deadline.timeIntervalSince(now).rounded(.up))
        if left > 0 { return "\(left)s" }
        return Tr("焚毁…")
    }

    private func burnAway(_ ids: [String]) {

        let fresh = ids.filter { !burnedIds.contains($0) }
        guard !fresh.isEmpty else { return }
        burnedIds.formUnion(fresh)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        BurnFX.shared.fire()
        app.show(Tr("🔥 消息已焚毁"))
        withAnimation(.easeOut(duration: 0.5)) {
            messages.removeAll { fresh.contains($0.id) }
        }
        rebuildIndex()
    }

    private func loadOlder() async {
        guard !loadingOlder, !loadingAllGroupHistory,
              oldestHistorySeq > 0 else {
            nativeMessageController.finishOlderPageRequest()
            return
        }
        let seq = oldestHistorySeq
        loadingOlder = true
        lastOlderLoad = Date()
        var consumedOlderCount = 0
        defer {
            loadingOlder = false
            nativeMessageController.finishOlderPageRequest(
                consumed: consumedOlderCount
            )
        }
        do {
            let chatId = chat.id
            let cached = await Task.detached(priority: .userInitiated) {
                LocalStore.cachedMessages(
                    chatId,
                    before: seq,
                    limit: chatHistoryPageSize
                )
            }.value
            let page: (chat: Chat?, messages: [Message], hasMore: Bool)
            if cached.messages.count >= chatHistoryPageSize {
                page = (nil, cached.messages, cached.hasMore)
            } else {
                let roam = try await API.shared.roamMessages(
                    chatId: chat.id,
                    anchorSeq: seq,
                    direction: "older",
                    limit: chatHistoryPageSize
                )
                page = (
                    chat: roam.chat,
                    messages: roam.messages,
                    hasMore: roam.hasMore
                )
            }
            var olderIds = Set<String>()
            var older: [Message] = []
            for message in page.messages where olderIds.insert(message.id).inserted {
                older.append(message)
            }
            let more = page.messages.isEmpty ? false : page.hasMore
            hasOlder = more

            guard !older.isEmpty else { hasOlder = more; return }
            consumedOlderCount = older.count
            LocalStore.saveChat(chat.id, older)
            holdScroll = true
            let merged = visibleMessages(older + messages)
            let overflow = max(0, merged.count - maxMessageWindow)
            let bounded = overflow > 0
                ? Array(merged.prefix(maxMessageWindow))
                : merged
            if overflow > 0 {
                hasNewer = true
                newerHistoryCursor = bounded.lazy.compactMap(\.seq).max() ?? 0
            }
            /* 插入旧页和裁掉尾部窗口必须合成同一次快照。
               分两次 apply 会在后段触发第二次全列表 diff，形成顿挫。 */
            ChatScrollHandle.shared.prepareForPrepend()
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                messages = bounded
            }
            if merged.count > maxMessageWindow || more { hasOlder = true }
            rebuildIndex()
            DispatchQueue.main.async {
                _ = ChatScrollHandle.shared.compensatePendingPrepend()
                holdScroll = false
            }

            ChatScrollDiag.shared.note("上翻加载完 → 原子补偿当前位置")
        } catch {
            // Continuous scroll events must not turn one failed prefetch into a
            // request storm. Hold the next automatic retry for a short, silent
            // backoff; explicit jump-to-message can still retry independently.
            lastOlderLoad = Date().addingTimeInterval(1.2)
            ChatScrollDiag.shared.note("上翻历史加载失败，保留当前位置")
        }
    }

    private func loadNewer() async {
        guard hasNewer, !loadingNewer, newerHistoryCursor > 0 else {
            nativeMessageController.finishNewerPageRequest()
            return
        }
        let cursor = newerHistoryCursor
        loadingNewer = true
        var consumedNewerCount = 0
        defer {
            loadingNewer = false
            nativeMessageController.finishNewerPageRequest(
                consumed: consumedNewerCount
            )
        }
        do {
            let roam = try await API.shared.roamMessages(
                chatId: chat.id,
                anchorSeq: cursor,
                direction: "newer",
                limit: chatHistoryPageSize
            )
            let page = (
                chat: roam.chat,
                messages: roam.messages,
                hasMore: roam.hasMore
            )
            let more = page.hasMore
            let rawMax = page.messages.lazy.compactMap(\.seq).max() ?? cursor
            let newer = visibleMessages(page.messages)
            hasNewer = more
            newerHistoryCursor = more ? rawMax : max(rawMax, newestHistorySeq)
            guard !newer.isEmpty else {
                // A whole page can be locally hidden. Release the latch as a
                // consumed page so the next page still advances if needed.
                consumedNewerCount = page.messages.isEmpty ? 0 : 1
                return
            }
            consumedNewerCount = newer.count
            LocalStore.saveChat(chat.id, newer)

            let merged = visibleMessages(messages + newer)
            let overflow = max(0, merged.count - maxMessageWindow)
            let bounded = overflow > 0
                ? Array(merged.suffix(maxMessageWindow))
                : merged
            if overflow > 0 {
                hasOlder = true
            }
            var transaction = Transaction(animation: nil)
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                messages = bounded
            }
            if !more {
                newerHistoryCursor = max(
                    rawMax,
                    bounded.lazy.compactMap(\.seq).max() ?? 0
                )
            }
            rebuildIndex()
        } catch {
            ChatScrollDiag.shared.note("向下补页失败，保留当前位置")
        }
    }

    private func autoOpenShopCard() {
        guard let last = messages.last, last.kindName == "link",
              last.senderId != myId, !autoOpened.contains(last.id),
              let link = ShopLink(json: last.body) else { return }
        autoOpened.insert(last.id)
        ShopOpener.open(link) { url in web = WebURL(url: url) }
    }

    private var peerAccount: String {
        if let peer = peerUserId, let u = app.contact(for: peer) {
            return u.username ?? ""
        }
        if let t = liveChat.title, let u = app.contacts.first(where: { ($0.nickname ?? "") == t || ($0.name ?? "") == t }) {
            return u.username ?? ""
        }
        return ""
    }

    private func loadAllGroupHistory() async {
        guard shouldLoadCompleteGroupHistory, hasOlder, !loadingAllGroupHistory else { return }
        loadingAllGroupHistory = true
        defer { loadingAllGroupHistory = false }

        var olderById: [String: Message] = [:]
        var reachedStart = false
        var before = oldestHistorySeq
        var pages = 0
        var consecutiveFailures = 0
        /* Compatibility path only. It follows the same one-page contract and
           never asks the server for an unbounded history batch. */
        let pageSize = chatHistoryPageSize
        while hasOlder, pages < 64, !Task.isCancelled, before > 0,
              messages.count < maxMessageWindow,
              consecutiveFailures < 5 {
            do {
                let page = try await API.shared.messages(
                    chatId: chat.id,
                    limit: pageSize,
                    before: before,
                    all: false
                )
                consecutiveFailures = 0
                if page.messages.isEmpty {
                    reachedStart = true
                    break
                }
                for message in page.messages { olderById[message.id] = message }
                /* 每拿到一页就先并入当前会话，用户能马上看到新增的
                   更早消息，而不是等所有页拉完才一次性“跳出来”。 */
                let followBottom = atBottomNow
                let keepAnchor = messages.first?.id
                var mergedById = Dictionary(
                    messages.map { ($0.id, $0) },
                    uniquingKeysWith: { _, latest in latest }
                )
                for (id, message) in olderById { mergedById[id] = message }
                let merged = mergedById.values.sorted(by: messageSortsBefore)
                messages = Array(visibleMessages(merged).suffix(maxMessageWindow))
                hasOlder = true
                rebuildIndex()
                if followBottom {
                    ChatScrollHandle.shared.allowAutomaticPinning()
                    DispatchQueue.main.async {
                        nativeMessageController.scrollToBottom(animated: false)
                    }
                } else if let keepAnchor {
                    holdScroll = true
                    DispatchQueue.main.async {
                        nativeMessageController.scrollToID(keepAnchor, at: .top, animated: false)
                        holdScroll = false
                    }
                }
                let next = page.messages.compactMap(\.seq).min() ?? 0
                if !page.hasMore {
                    reachedStart = true
                    break
                }
                if next <= 0 || next >= before { break }
                before = next
                pages += 1
                await Task.yield()
            } catch {
                consecutiveFailures += 1
                if consecutiveFailures >= 5 { break }
                try? await Task.sleep(nanoseconds: 700_000_000)
            }
        }

        guard !olderById.isEmpty, !Task.isCancelled else {
            if reachedStart { hasOlder = false }
            return
        }

        let followBottom = atBottomNow
        let keepAnchor = messages.first?.id
        var mergedById = Dictionary(
            messages.map { ($0.id, $0) },
            uniquingKeysWith: { _, latest in latest }
        )
        for (id, message) in olderById { mergedById[id] = message }
        let merged = mergedById.values.sorted(by: messageSortsBefore)
        let visible = visibleMessages(merged)
        messages = Array(visible.suffix(maxMessageWindow))
        hasOlder = !reachedStart
        rebuildIndex()

        if !followBottom, let keepAnchor {
            holdScroll = true
            DispatchQueue.main.async {
                nativeMessageController.scrollToID(keepAnchor, at: .top, animated: false)
                holdScroll = false
            }
        }
    }
}

struct SystemLine: View {
    let message: Message
    var usesLightInk: Bool = false
    var plain: Bool = false
    var wechatGroup: Bool = false

    var body: some View {
        if wechatGroup {
            groupEventNotice
        } else {
            cardBody
        }
    }

    private var groupEventNotice: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: promptSymbol)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(promptTint)
                .frame(width: 29, height: 29)
                .background(Circle().fill(promptTint.opacity(0.11)))
                .overlay(Circle().stroke(promptTint.opacity(0.12), lineWidth: 0.6))

            VStack(alignment: .leading, spacing: 3) {
                Text(promptTitle)
                    .font(pf(11.5, .semibold))
                    .foregroundStyle(promptTint.opacity(usesLightInk ? 0.90 : 0.94))
                displayText
                    .font(pf(12.5))
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, ChatMessageSurface.cardPadding)
        .padding(.vertical, 8)
        .frame(maxWidth: min(ChatMessageSurface.cardWidth,
                             L.width * 0.76),
               alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    usesLightInk
                        ? Color.black.opacity(0.58)
                        : Color(uiColor: .secondarySystemGroupedBackground)
                            .opacity(0.94)
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(promptTint.opacity(0.12), lineWidth: 0.6)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, ChatFeedMetrics.senderChangeGap)
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private var cardBody: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: promptSymbol)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(promptTint)
                .frame(width: 25, height: 25)
                .background(
                    Circle().fill(
                        promptTint.opacity(
                            isFriendAcceptedPrompt
                                ? (usesLightInk ? 0.18 : 0.10)
                                : 0.12
                        )
                    )
                )
                .overlay {
                    if isFriendAcceptedPrompt {
                        Circle().stroke(
                            friendPromptBorder,
                            lineWidth: 0.6
                        )
                    }
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(promptTitle)
                    .font(pf(12.5, .semibold))
                    .foregroundStyle(promptTint)
                displayText
                    .font(pf(12.5))
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, plain ? 8 : ChatMessageSurface.cardPadding)
        .padding(.vertical, plain ? 7 : 9)
        .background(
            Group {
                if !plain {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(C.floatingSurface)
                        if isFriendAcceptedPrompt {
                            RoundedRectangle(
                                cornerRadius: 12,
                                style: .continuous
                            )
                            .fill(friendPromptSurface)
                            RoundedRectangle(
                                cornerRadius: 12,
                                style: .continuous
                            )
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(
                                            usesLightInk ? 0.045 : 0.26
                                        ),
                                        Color.clear
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                        } else {
                            RoundedRectangle(
                                cornerRadius: 12,
                                style: .continuous
                            )
                            .fill(
                                usesLightInk
                                    ? Color.black.opacity(0.58)
                                    : Color.white.opacity(0.82)
                            )
                        }
                    }
                }
            }
        )
        .overlay {
            if !plain {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(
                        isFriendAcceptedPrompt
                            ? friendPromptBorder
                            : promptTint.opacity(0.14),
                        lineWidth: isFriendAcceptedPrompt ? 0.75 : 0.6
                    )
            }
        }
        .frame(maxWidth: min(ChatMessageSurface.cardWidth,
                             L.width * 0.76),
               alignment: .leading)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, ChatFeedMetrics.senderChangeGap)
    }

    private var promptTitle: String {
        let raw = message.body
        if raw.contains("已成为朋友") || raw.contains("已成为好友") {
            return Tr("你们已成为朋友")
        }
        if raw.contains("解除好友关系") || raw.contains("删除好友") {
            return Tr("你们已解除朋友关系")
        }
        if raw.contains("拉黑") || raw.contains("黑名单") || raw.contains("屏蔽") {
            return Tr("屏蔽状态已更新")
        }
        if raw.contains("封禁") || raw.contains("冻结") || raw.contains("账号") {
            return Tr("账号状态提醒")
        }
        if raw.contains("解散") {
            return Tr("群聊状态提醒")
        }
        if raw.contains("禁言") {
            return Tr("群聊权限提醒")
        }
        if raw.contains("邀请"), raw.contains("加入了群聊") {
            return Tr("群邀请")
        }
        if raw.contains("加入了群聊") {
            return Tr("群成员变化")
        }
        if raw.contains("退出了群聊") || raw.contains("移出群聊") {
            return Tr("群成员变化")
        }
        return Tr("系统提示")
    }

    private var isFriendAcceptedPrompt: Bool {
        message.body.contains("已成为朋友")
            || message.body.contains("已成为好友")
    }

    private var friendPromptAccent: Color {
        usesLightInk
            ? Color(hex: 0x72DFC0)
            : Color(hex: 0x177A64)
    }

    private var friendPromptSurface: LinearGradient {
        LinearGradient(
            colors: usesLightInk
                ? [
                    Color(hex: 0x1B372F),
                    Color(hex: 0x12251F)
                ]
                : [
                    Color(hex: 0xF8FDFB),
                    Color(hex: 0xEDF8F4)
                ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var friendPromptBorder: Color {
        usesLightInk
            ? Color(hex: 0x66D7B9).opacity(0.26)
            : Color(hex: 0x67BFA8).opacity(0.32)
    }

    private var friendPromptDetailInk: Color {
        usesLightInk
            ? Color.white.opacity(0.74)
            : Color(hex: 0x365C52)
    }

    private var promptSymbol: String {
        let raw = message.body
        if raw.contains("已成为朋友") || raw.contains("已成为好友") {
            return "person.crop.circle.badge.checkmark"
        }
        if raw.contains("解除好友关系") || raw.contains("删除好友") {
            return "person.crop.circle.badge.xmark"
        }
        if raw.contains("拉黑") || raw.contains("黑名单") || raw.contains("屏蔽") {
            return "hand.raised.fill"
        }
        if raw.contains("封禁") || raw.contains("冻结") || raw.contains("账号") {
            return "lock.shield.fill"
        }
        if raw.contains("解散") { return "person.3.fill" }
        if raw.contains("禁言") { return "speaker.slash.fill" }
        return "info.circle.fill"
    }

    private var promptTint: Color {
        let raw = message.body
        if raw.contains("已成为朋友") || raw.contains("已成为好友") {
            return friendPromptAccent
        }
        if raw.contains("解除好友关系") || raw.contains("删除好友")
            || raw.contains("拉黑") || raw.contains("黑名单") || raw.contains("屏蔽")
            || raw.contains("解散") {
            return .red
        }
        if raw.contains("禁言") || raw.contains("封禁")
            || raw.contains("冻结") || raw.contains("账号") {
            return C.green
        }
        if raw.contains("邀请") || raw.contains("加入") {
            return OrbitTheme.jade
        }
        if raw.contains("退出") || raw.contains("移出") {
            return C.red
        }
        return usesLightInk ? Color.white.opacity(0.72) : Color(hex: 0x667781)
    }

    @ViewBuilder
    private func callIcon(size: CGFloat) -> some View {
        CallIcon(key: callIconKey,
                 symbol: message.isVideoCall ? "video.fill" : "phone.fill",
                 builtin: callIconMarkup,
                 size: size,
                 color: ink)
    }

    private var callIconKey: String {
        if message.isBadCallRecord {
            return message.isVideoCall ? "ui.callRecordVideoMissed" : "ui.callRecordMissed"
        }
        return message.isVideoCall ? "ui.callRecordVideo" : "ui.callRecord"
    }

    private var callIconMarkup: String {
        if message.isBadCallRecord {
            return message.isVideoCall ? I.callRecordVideoMissed : I.callRecordMissed
        }
        return message.isVideoCall ? I.callRecordVideo : I.callRecord
    }

    private var displayText: Text {
        let raw = message.body
        if isFriendAcceptedPrompt {
            let detail: String
            if let comma = raw.range(of: "，") {
                detail = String(raw[comma.upperBound...])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            } else {
                detail = ""
            }
            return Text(
                detail.isEmpty
                    ? Tr("现在可以开始聊天了")
                    : detail
            )
            .foregroundColor(friendPromptDetailInk)
        }
        guard let invite = raw.range(of: " 邀请 "),
              let joined = raw.range(of: " 加入了群聊", options: .backwards),
              invite.upperBound <= joined.lowerBound else {
            return Text(raw).foregroundColor(ink)
        }
        let inviter = String(raw[..<invite.lowerBound])
        let invitees = String(raw[invite.upperBound..<joined.lowerBound])
        guard !inviter.isEmpty, !invitees.isEmpty else {
            return Text(raw).foregroundColor(ink)
        }
        let highlight = usesLightInk ? Color(hex: 0x82E5BC) : OrbitTheme.jadeDeep
        return Text(inviter).foregroundColor(highlight)
            + Text(Tr(" 邀请 ")).foregroundColor(ink)
            + Text(invitees).foregroundColor(highlight)
            + Text(Tr(" 加入了群聊")).foregroundColor(ink)
    }

    private var ink: Color {

        let normal = usesLightInk
            ? Color.white.opacity(0.92)
            : Color(hex: 0x3F4247)
        guard message.isCallRecord else { return normal }
        return message.isBadCallRecord
            ? (usesLightInk ? Color(hex: 0xFFAAA0) : Color(hex: 0xC7352F))
            : normal
    }
}

struct CallRecordBubble: View {
    let message: Message
    let mine: Bool

    @Environment(\.colorScheme) private var scheme

    private var accent: Color {
        message.isBadCallRecord
            ? Color(hex: scheme == .dark ? 0xFF8F88 : 0xD95650)
            : OrbitTheme.jade
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                accent.opacity(scheme == .dark ? 0.30 : 0.20),
                                accent.opacity(0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                CallIcon(key: callIconKey,
                         symbol: message.isVideoCall ? "video.fill" : "phone.fill",
                         builtin: callIconMarkup,
                         size: 21,
                         color: accent)
            }
            .frame(width: 46, height: 46)
            .overlay {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(accent.opacity(0.18), lineWidth: 0.7)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(message.isVideoCall ? Tr("视频通话") : Tr("语音通话"))
                        .font(pf(15.5, .semibold))
                        .foregroundColor(primaryInk)
                        .lineLimit(1)

                    HStack(spacing: 3) {
                        Image(systemName: directionSymbol)
                            .font(.system(size: 8.5, weight: .bold))
                        Text(mine ? Tr("呼出") : Tr("呼入"))
                            .font(pf(9.5, .semibold))
                    }
                    .foregroundColor(secondaryInk)
                    .padding(.horizontal, 6)
                    .frame(height: 18)
                    .background(
                        Capsule(style: .continuous)
                            .fill(C.controlSurface.opacity(0.72))
                    )
                }

                Text(resultText)
                    .font(pf(12.5, .medium))
                    .foregroundColor(
                        message.isBadCallRecord ? accent : secondaryInk
                    )
                    .lineLimit(1)

                if let durationText {
                    HStack(spacing: 4) {
                        Image(systemName: "timer")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text(durationText)
                            .font(pfStyled(size: 11.5,
                                           weight: .medium,
                                           design: .monospaced))
                    }
                    .foregroundColor(secondaryInk)
                }
            }

            Spacer(minLength: 8)

            VStack(spacing: 5) {
                Image(systemName: message.isVideoCall
                      ? "video.fill" : "phone.arrow.up.right.fill")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(accent)
                    .frame(width: 34, height: 34)
                    .background(
                        Circle().fill(accent.opacity(scheme == .dark ? 0.16 : 0.10))
                    )
                    .overlay {
                        Circle().strokeBorder(accent.opacity(0.16), lineWidth: 0.6)
                    }
                Text(Tr("回拨"))
                    .font(pf(9.5, .semibold))
                    .foregroundColor(secondaryInk)
            }
        }
        .padding(.horizontal, ChatMessageSurface.cardPadding)
        .padding(.vertical, 13)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                                 style: .continuous)
                    .fill(C.cardBg)
                RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                                 style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                accent.opacity(scheme == .dark ? 0.075 : 0.045),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                                 style: .continuous)
                    .strokeBorder(ChatMessageSurface.cardBorder.opacity(0.82),
                                  lineWidth: 0.6)
                RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                                 style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(scheme == .dark ? 0.08 : 0.34),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .center
                        ),
                        lineWidth: 0.6
                    )
                }
        }
        .frame(width: min(ChatFeedMetrics.maxBubbleWidth,
                          ChatMessageSurface.cardWidth),
               alignment: mine ? .trailing : .leading)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Tr("点按回拨"))
        .accessibilityValue(
            durationText.map { Tr("通话时长 ") + $0 } ?? resultText
        )
    }

    private var resultText: String {
        let raw = message.callText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else {
            return message.isBadCallRecord ? Tr("未接通") : Tr("通话已结束")
        }
        if raw.contains("通话时长") {
            return message.isBadCallRecord ? Tr("未接通") : Tr("通话已结束")
        }
        if raw.contains("已取消") || raw.localizedCaseInsensitiveContains("cancel") {
            return mine ? Tr("你已取消") : Tr("对方已取消")
        }
        if raw.contains("已拒绝") || raw.localizedCaseInsensitiveContains("reject") {
            return mine ? Tr("已拒绝") : Tr("对方已拒绝")
        }
        if raw.contains("未接听") || raw.contains("无人接听")
            || raw.localizedCaseInsensitiveContains("missed") {
            return mine ? Tr("未接通") : Tr("未接听")
        }
        if raw.contains("忙线") || raw.localizedCaseInsensitiveContains("busy") {
            return Tr("对方忙线")
        }
        if raw.contains("不在线") || raw.localizedCaseInsensitiveContains("offline") {
            return Tr("对方不在线")
        }
        if raw.contains("无应答") || raw.localizedCaseInsensitiveContains("timeout") {
            return Tr("无人接听")
        }
        return raw
    }

    private var durationText: String? {
        guard !message.isBadCallRecord else { return nil }
        if let seconds = message.call?.secs, seconds > 0 {
            if seconds >= 3_600 {
                return String(
                    format: "%d:%02d:%02d",
                    seconds / 3_600,
                    (seconds % 3_600) / 60,
                    seconds % 60
                )
            }
            return String(format: "%02d:%02d", seconds / 60, seconds % 60)
        }
        let raw = message.callText
        if let range = raw.range(
            of: #"\d{1,2}:\d{2}(?::\d{2})?"#,
            options: .regularExpression
        ) {
            return String(raw[range])
        }
        return nil
    }

    private var callIconKey: String {
        if message.isBadCallRecord {
            return message.isVideoCall ? "ui.callRecordVideoMissed" : "ui.callRecordMissed"
        }
        return message.isVideoCall ? "ui.callRecordVideo" : "ui.callRecord"
    }

    private var statusSymbol: String {
        let raw = message.callText
        if raw.contains("取消") || raw.localizedCaseInsensitiveContains("cancel") {
            return "xmark.circle.fill"
        }
        if raw.contains("拒绝") || raw.localizedCaseInsensitiveContains("reject") {
            return "phone.down.fill"
        }
        if message.isBadCallRecord {
            return "phone.down.fill"
        }
        return "clock.fill"
    }

    private var callIconMarkup: String {
        if message.isBadCallRecord {
            return message.isVideoCall ? I.callRecordVideoMissed : I.callRecordMissed
        }
        return message.isVideoCall ? I.callRecordVideo : I.callRecord
    }

    private var primaryInk: Color { ChatTheme.ink }

    private var secondaryInk: Color {
        return message.isBadCallRecord
            ? accent.opacity(0.86)
            : ChatTheme.secondary
    }

    private var directionSymbol: String {
        mine ? "arrow.up.right" : "arrow.down.left"
    }
}

private struct QuoteInspectItem: Identifiable {
    let id = UUID()
    let quote: QuoteRef
}

struct QuoteInspectView: View {
    let quote: QuoteRef
    let onOpenImage: (String) -> Void
    let onJump: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var systemScheme
    private var scheme: ColorScheme {
        ChatTheme.usesClearGlass ? .light : systemScheme
    }

    var body: some View {
        GeometryReader { proxy in
            let landscape = proxy.size.width > proxy.size.height
            ZStack {
                backdrop

                ScrollView(.vertical, showsIndicators: false) {
                    if landscape {
                        landscapeLayout(proxy)
                    } else {
                        portraitLayout(proxy)
                    }
                }

                VStack(spacing: 0) {
                    topBar
                    Spacer(minLength: 0)
                    actions
                        .frame(
                            maxWidth: landscape
                                ? min(720, max(520, proxy.size.width - 120))
                                : 620
                        )
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, landscape ? 24 : 16)
                        .padding(.bottom, max(14, L.safeBottom))
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .accessibilityAction(.escape) {
            dismiss()
        }
    }

    private var backdrop: some View {
        ZStack {
            Color(
                uiColor: scheme == .dark
                    ? .systemBackground
                    : .secondarySystemBackground
            )
            LinearGradient(
                colors: scheme == .dark
                    ? [
                        Color(hex: 0x2C2C2E).opacity(0.42),
                        Color.clear
                    ]
                    : [
                        Color.white.opacity(0.88),
                        Color.clear
                    ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }

    private var topBar: some View {
        ZStack {
            HStack {
                glassControl(
                    symbol: "chevron.left",
                    label: Tr("返回")
                ) {
                    dismiss()
                }

                Spacer(minLength: 0)

                Text(quoteKindTitle)
                    .font(systemTextFont(
                        11.5,
                        .semibold,
                        relativeTo: .caption1
                    ))
                    .foregroundStyle(C.subLabel)
                    .padding(.horizontal, 10)
                    .frame(height: 30)
                    .background {
                        NativeMediaGlassSurface(
                            shape: AnyShape(Capsule()),
                            interactive: false,
                            showsEdge: true,
                            clear: true,
                            tint: nil
                        )
                    }
                    .accessibilityHidden(true)
            }

            VStack(spacing: 1) {
                Text(Tr("引用内容"))
                    .font(systemTextFont(
                        16.5,
                        .semibold,
                        relativeTo: .headline
                    ))
                    .foregroundStyle(C.label)
                Text(quote.sender.isEmpty
                     ? Tr("原消息")
                     : quote.sender)
                    .font(systemTextFont(
                        11.5,
                        .medium,
                        relativeTo: .caption1
                    ))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(1)
                    .frame(maxWidth: 210)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, max(8, L.safeTop + 4))
        .padding(.bottom, 8)
    }

    private func glassControl(
        symbol: String,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(C.label)
                .frame(
                    width: ChatChromeMetrics.headerControl,
                    height: ChatChromeMetrics.headerControl
                )
                .background {
                    NativeMediaGlassSurface(
                        shape: AnyShape(Circle()),
                        interactive: true,
                        showsEdge: true,
                        clear: true,
                        tint: nil
                    )
                }
                .contentShape(Circle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.94))
        .accessibilityLabel(label)
    }

    private func portraitLayout(_ proxy: GeometryProxy) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if !quote.thumbPath.isEmpty {
                quoteImage(
                    height: min(
                        430,
                        max(250, proxy.size.width * 0.64)
                    )
                )
                .frame(maxWidth: .infinity)
            }

            quoteCopy
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(
            maxWidth: .infinity,
            minHeight: max(0, proxy.size.height - 176),
            alignment: .top
        )
        .padding(.top, max(72, L.safeTop + 52))
        .padding(.bottom, 104)
    }

    private func landscapeLayout(_ proxy: GeometryProxy) -> some View {
        HStack(alignment: .center, spacing: 18) {
            if !quote.thumbPath.isEmpty {
                quoteImage(
                    height: min(
                        300,
                        max(184, proxy.size.height - 196)
                    )
                )
                .frame(
                    width: min(
                        380,
                        max(250, proxy.size.width * 0.38)
                    )
                )
            }

            quoteTextCard
                .frame(maxWidth: 430)
        }
        .frame(maxWidth: 820)
        .frame(
            maxWidth: .infinity,
            minHeight: max(0, proxy.size.height - 126),
            alignment: .center
        )
        .padding(.horizontal, max(28, proxy.size.width * 0.07))
        .padding(.top, max(58, L.safeTop + 38))
        .padding(.bottom, 94)
    }

    private func quoteImage(height: CGFloat) -> some View {
        ZStack(alignment: .bottomLeading) {
            RemoteImage(path: quote.thumbPath, mode: .fill, maxSide: 1200)
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .clipped()

            LinearGradient(
                colors: [
                    .clear,
                    .clear,
                    Color.black.opacity(0.54)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            HStack(spacing: 6) {
                Image(systemName: quoteIcon)
                Text(quoteKindTitle)
            }
            .font(systemTextFont(11, .semibold,
                                  relativeTo: .caption1))
            .foregroundStyle(.white)
            .padding(.horizontal, 9)
            .frame(height: 26)
            .background(Color.black.opacity(0.34), in: Capsule())
            .padding(10)
        }
        .contentShape(Rectangle())
        .onTapGesture { onOpenImage(quote.thumbPath) }
        .accessibilityAddTraits(.isButton)
    }

    private var quoteTextCard: some View {
        quoteCopy
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
    }

    private var quoteCopy: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: quoteIcon)
                    .font(.system(size: 10.5, weight: .semibold))
                Text(quote.sender.isEmpty ? Tr("原消息") : quote.sender)
                    .font(systemTextFont(
                        12.5,
                        .semibold,
                        relativeTo: .caption1
                    ))
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(quoteKindTitle)
                    .font(systemTextFont(
                        10.5,
                        .medium,
                        relativeTo: .caption2
                    ))
                    .foregroundStyle(C.subLabel)
                    .padding(.horizontal, 7)
                    .frame(height: 20)
                    .background(
                        Color.primary.opacity(
                            scheme == .dark ? 0.075 : 0.045
                        ),
                        in: Capsule()
                    )
            }
            .foregroundStyle(
                Color(uiColor: .systemBlue)
            )

            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 1.4,
                                 style: .continuous)
                    .fill(Color(uiColor: .systemBlue))
                    .frame(width: 2.2, height: 40)

                Text(quote.summary.isEmpty ? Tr("[引用]") : quote.summary)
                    .font(systemTextFont(
                        16.5,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(C.label)
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    @ViewBuilder
    private var actions: some View {
        HStack(spacing: 10) {
            if !quote.thumbPath.isEmpty {
                Button {
                    onOpenImage(quote.thumbPath)
                } label: {
                    Label(quoteOpenTitle, systemImage: quoteOpenIcon)
                        .font(systemTextFont(14, .semibold,
                                              relativeTo: .body))
                        .foregroundStyle(C.label)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(
                            NativeMediaGlassSurface(
                                shape: AnyShape(Capsule()),
                                interactive: true,
                                showsEdge: true,
                                clear: true,
                                tint: nil
                            )
                        )
                }
                .buttonStyle(XDesignPressStyle())
            }

            if !quote.refId.isEmpty {
                Button {
                    onJump(quote.refId)
                } label: {
                    Label(Tr("定位到原消息"),
                          systemImage: "arrow.down.message")
                        .font(systemTextFont(
                            14,
                            .semibold,
                            relativeTo: .body
                        ))
                        .frame(maxWidth: quote.thumbPath.isEmpty
                               ? .infinity : nil)
                        .padding(.horizontal, quote.thumbPath.isEmpty
                                 ? 0 : 16)
                        .frame(height: 48)
                        .background(
                            Color(uiColor: .systemBlue),
                            in: RoundedRectangle(
                                cornerRadius: 24,
                                style: .continuous
                            )
                        )
                        .foregroundStyle(.white)
                }
                .buttonStyle(XDesignPressStyle())
            }
        }
    }

    private var quoteIcon: String {
        switch (quote.kind ?? "").lowercased() {
        case "video": return "play.rectangle.fill"
        case "livephoto": return "livephoto"
        case "audio": return "waveform"
        default: return quote.thumbPath.isEmpty
            ? "arrowshape.turn.up.left.fill" : "photo.fill"
        }
    }

    private var quoteOpenTitle: String {
        switch (quote.kind ?? "").lowercased() {
        case "video": return Tr("播放视频")
        case "livephoto": return Tr("播放实况")
        default: return Tr("查看图片")
        }
    }

    private var quoteOpenIcon: String {
        switch (quote.kind ?? "").lowercased() {
        case "video": return "play.rectangle.fill"
        case "livephoto": return "livephoto"
        default: return "photo"
        }
    }

    private var quoteKindTitle: String {
        switch (quote.kind ?? "").lowercased() {
        case "image", "images": return Tr("图片")
        case "video": return Tr("视频")
        case "livephoto": return Tr("实况")
        case "audio": return Tr("语音")
        case "file": return Tr("文件")
        default: return Tr("引用内容")
        }
    }
}

enum MessageDeliveryState: Equatable {
    case sent
    case delivered
    case read

    var accessibilityText: String {
        switch self {
        case .sent: return Tr("已发送")
        case .delivered: return Tr("已送达")
        case .read: return Tr("已读")
        }
    }
}

struct MessageRow: View {
    @Environment(\.colorScheme) private var scheme

    let message: Message
    let mine: Bool
    var deliveryState: MessageDeliveryState = .sent

    var myId: String = ""
    var senderName: String = ""
    var senderNameUsesLightInk: Bool = false
    var senderNameColor: Color? = nil
    var wallpaperTint: Color? = nil
    var usesWallpaperBackdrop: Bool = false

    var senderAvatarPath: String = ""
    var senderQQLevel: Int = 0
    var senderOnline: Bool = false
    var avatarSize: CGFloat = L.chatAvatar
    var maxBubbleWidth: CGFloat = ChatFeedMetrics.maxBubbleWidth
    var showsAvatar: Bool = true
    var reservesAvatarSpace: Bool = true
    var currentNickname: String = ""
    var currentUsername: String = ""
    var themePreset: ChatAppearancePreset = .whatsapp

    var showTail: Bool = true

    var onTapTransfer: ((TransferInfo) -> Void)? = nil

    var onOpenImage: ((String) -> Void)? = nil

    var onOpenAvatar: ((String) -> Void)? = nil

    var onOpenWeb: ((URL) -> Void)? = nil

    var onOpenLocation: ((LocationPoint) -> Void)? = nil

    var onOpenUserCard: ((String) -> Void)? = nil

    var onOpenGroupInvite: ((GroupInviteCardInfo) -> Void)? = nil

    var onOpenAnnounce: ((String) -> Void)? = nil

    var onOpenMiniApp: ((MiniApp) -> Void)? = nil

    var onOpenVideo: ((URL) -> Void)? = nil

    var onPat: ((String) -> Void)? = nil

    var onTapRedPacket: ((RedPacketInfo) -> Void)? = nil

    var asrText: String = ""

    var asrBusy: Bool = false

    var onOpenFile: ((String) -> Void)? = nil

    var onOpenArticle: ((String) -> Void)? = nil

    var onLayoutChanged: (() -> Void)? = nil

    var onOpenQuote: ((QuoteRef) -> Void)? = nil
    var onShowToast: ((String) -> Void)? = nil

    @ObservedObject private var voicePlayer = VoicePlayer.shared

    @State private var playedVoice: Set<String> = []

    @State private var voiceScrub: Double = -1

    private var avatarPath: String {
        if let p = message.senderAvatar, !p.isEmpty { return p }
        return senderAvatarPath
    }

    private var systemUsesLightInk: Bool {
        !ChatTheme.usesClearGlass && senderNameUsesLightInk
    }

    private var systemPrimaryInk: Color {
        if ChatTheme.usesClearGlass { return Color(hex: 0x0A0B0C) }
        return systemUsesLightInk
            ? Color.white.opacity(0.98)
            : Color(hex: 0x17191C)
    }

    private var systemSecondaryInk: Color {
        if ChatTheme.usesClearGlass {
            return Color(hex: 0x111315).opacity(0.58)
        }
        return systemUsesLightInk
            ? Color.white.opacity(0.90)
            : Color(hex: 0x363C43)
    }

    private var systemTertiaryInk: Color {
        if ChatTheme.usesClearGlass {
            return Color(hex: 0x111315).opacity(0.52)
        }
        return systemUsesLightInk
            ? Color.white.opacity(0.80)
            : Color(hex: 0x4B5158)
    }

    private var systemSurface: Color {
        systemUsesLightInk
            ? Color.black.opacity(0.58)
            : Color.white.opacity(0.82)
    }

    private var systemBorder: Color {
        systemUsesLightInk
            ? Color.white.opacity(0.16)
            : Color.black.opacity(0.07)
    }

    private var systemAccent: Color {
        systemUsesLightInk
            ? Color(hex: 0x62E6A2)
            : Color(hex: 0x117A50)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            if mine { Spacer(minLength: 0) }

            if !mine {
                if showsAvatar {
                    avatarView
                        .fixedSize()
                        .layoutPriority(2)
                } else if reservesAvatarSpace {
                    Color.clear.frame(width: avatarSize, height: avatarSize)
                }
                Spacer().frame(width: ChatFeedMetrics.avatarGap)
            }

            bubbleColumn
                .layoutPriority(1)

            if mine {
                Spacer().frame(width: ChatFeedMetrics.avatarGap)
                if showsAvatar {
                    avatarView
                        .fixedSize()
                        .layoutPriority(2)
                } else if reservesAvatarSpace {
                    Color.clear.frame(
                        width: ChatFeedMetrics.avatarSize,
                        height: ChatFeedMetrics.avatarSize
                    )
                }
            }

            if !mine { Spacer(minLength: 0) }
        }
        .frame(minHeight: avatarSize, alignment: .top)

        .environment(\.bubbleUsesLightInk, senderNameUsesLightInk)
        .environment(\.bubbleWallpaperTint, wallpaperTint)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var avatarView: some View {
        Avatar(path: avatarPath, size: avatarSize,
               radius: avatarSize / 2,
               fallbackName: senderName,
               level: 0)
            .contentShape(Rectangle())
            .onTapGesture(count: 2) {
                onPat?(message.senderId ?? "")
            }
            .onTapGesture { onOpenAvatar?(message.senderId ?? "") }
    }

    private var bubbleColumn: some View {
        VStack(alignment: mine ? .trailing : .leading,
               spacing: ChatFeedMetrics.metadataGap) {
            if !senderName.isEmpty {

                Text(senderName)
                    .font(pf(12, .medium))
                    .foregroundColor(senderNameColor ?? (senderNameUsesLightInk
                                     ? ChatTheme.groupSenderNameOnDark
                                     : ChatTheme.groupSenderNameOnLight))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .padding(.leading, usesWallpaperBackdrop ? 6 : 3)
                    .padding(.trailing, usesWallpaperBackdrop ? 6 : 0)
                    .padding(.vertical, usesWallpaperBackdrop ? 2 : 0)
                    .background {
                        if usesWallpaperBackdrop {
                            Capsule(style: .continuous)
                                .fill(systemUsesLightInk
                                      ? Color.black.opacity(0.58)
                                      : Color.white.opacity(0.82))
                        }
                    }
            }
            content

            if asrBusy || !asrText.isEmpty {
                asrLine
            }
        }
        .frame(maxWidth: maxBubbleWidth, alignment: mine ? .trailing : .leading)
    }

    private var asrLine: some View {
        VStack(alignment: .leading, spacing: 7) {

            HStack(spacing: 5) {
                Image(systemName: "sparkles")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(systemAccent)
                Text(Tr("语音转文字"))
                    .font(pf(11.5, .medium))
                    .foregroundColor(systemAccent)
                Spacer(minLength: 8)
                if !asrBusy {
                    Text(Tr("点按复制"))
                        .font(pf(10.5, .medium))
                        .foregroundColor(systemTertiaryInk)
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 10.5))
                        .foregroundColor(systemTertiaryInk)
                }
            }
            if asrBusy {
                HStack(spacing: 7) {
                    ProgressView().scaleEffect(0.65)
                    Text(Tr("正在识别…"))
                        .font(pf(13))
                        .foregroundColor(systemSecondaryInk)
                }
            } else {
                Text(asrText)
                    .font(pf(13.5, .regular))
                    .foregroundColor(systemPrimaryInk)
                    .lineSpacing(2.5)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .background(systemSurface,
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(systemBorder, lineWidth: 0.8)
        )
        .shadow(color: Color.black.opacity(0.08), radius: 6, x: 0, y: 2)
        .frame(maxWidth: 240, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture {
            guard !asrText.isEmpty else { return }
            UIPasteboard.general.string = asrText
            onShowToast?(Tr("已复制"))
        }
        .transition(.asymmetric(insertion: .opacity.combined(with: .move(edge: .top)),
                                removal: .opacity))
        .animation(.spring(response: 0.34, dampingFraction: 0.86), value: asrText)
    }

    @ViewBuilder
    private var content: some View {
        if message.isRecalled {
            Text(mine ? Tr("你撤回了一条消息") : Tr("对方撤回了一条消息"))
                .font(pf(12.5, .regular))
                .foregroundColor(systemPrimaryInk.opacity(0.92))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(C.floatingSurface)
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(systemSurface)
                    }
                )
        } else {
            bubble
        }
    }

    private var bubbleFill: Color { mine ? ChatTheme.bubbleMine : ChatTheme.bubbleOther }

    private var bubblePrimaryInk: Color {
        mine ? ChatTheme.mineInk : ChatTheme.ink
    }

    private var bubbleSecondaryInk: Color {
        mine ? ChatTheme.secondaryOnMine : ChatTheme.secondary
    }

    private var bubbleMentionInk: Color {
        if ChatTheme.usesClearGlass {
            return Color(hex: 0x0A0B0C)
        }
        return mine
            ? ChatTheme.mineInk
            : Color.dyn(0x0F8B65, 0x36CA95)
    }

    private var bubbleLinkInk: Color {
        if ChatTheme.usesClearGlass {
            return Color(hex: 0x0A0B0C)
        }
        let style: UIUserInterfaceStyle = scheme == .dark ? .dark : .light
        let resolved = UIColor(bubbleFill).resolvedColor(
            with: UITraitCollection(userInterfaceStyle: style)
        )
        return Color(uiColor: AdaptiveLinkColor.best(on: resolved))
    }

    private var quoteSurface: Color {
        if ChatTheme.usesClearGlass {
            return Color.primary.opacity(0.055)
        }
        return mine
            ? Color.white.opacity(0.13)
            : Color.dyn(0xEFF1F3, 0x2C2C2E).opacity(0.94)
    }

    private var quoteBorder: Color {
        if ChatTheme.usesClearGlass {
            return Color.primary.opacity(0.07)
        }
        return mine
            ? Color.white.opacity(0.16)
            : Color.dyn(0xD5D8DC, 0x3E3F42).opacity(0.75)
    }

    private var quoteAccentInk: Color {
        if ChatTheme.usesClearGlass {
            return Color.black.opacity(0.30)
        }
        return mine
            ? Color.white.opacity(0.62)
            : Color(uiColor: .systemBlue)
    }

    private var quoteSecondaryInk: Color {
        if ChatTheme.usesClearGlass {
            return Color(hex: 0x111315).opacity(0.62)
        }
        return mine
            ? ChatTheme.secondaryOnMine
            : Color.dyn(0x5F6368, 0xBCBEC3)
    }

    @ViewBuilder
    private var bubble: some View {
        switch message.kindName {
        case "sticker":
            StickerBubble(path: message.body)
        case "image":

            ImageBubble(path: message.imagePath, pixel: message.imagePixelSize,
                        onSized: { onLayoutChanged?() }) { onOpenImage?(message.imagePath) }

        case "images":

            imagesGridBubble

        case "location":

            locationBubble
                .onTapGesture {
                    if let p = LocationPoint.parse(message.body) { onOpenLocation?(p) }
                }

        case "transfer":
            transferBubble
                .onTapGesture {
                    if let info = TransferInfo(json: message.body) { onTapTransfer?(info) }
                }

        case "redpacket":
            redPacketBubble
                .onTapGesture {
                    if let info = RedPacketInfo(json: message.body) { onTapRedPacket?(info) }
                }

        case "gift":
            giftBubble

        case "link":
            if let link = ShopLink(json: message.body) {
                ShopLinkCard(link: link) {
                    ShopOpener.open(link) { url in onOpenWeb?(url) }
                }
            } else if let url = linkMessageURL {
                tappableLinkCard(url)
            } else {

                Text(linkFallbackText(message.body))
                    .font(pf(L.chatFontSize))
                    .foregroundColor(bubblePrimaryInk)
                    .padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)
                    .padding(.vertical, ChatFeedMetrics.textVerticalPadding)
                .background(BubbleFill(mine: mine, tail: showTail, seed: bubbleSeed(message.id)))
            }

        case "file":
            fileBubble

        case "oa":

            OAArticleCard(json: message.body) {
                if let d = message.body.data(using: .utf8),
                   let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                   let aid = o["articleId"] as? String, !aid.isEmpty {
                    onOpenArticle?(aid)
                }
            }

        case "card":

            if let invite = GroupInviteCardInfo(json: message.body) {
                GroupInviteCardBubble(info: invite)
                    .onTapGesture { onOpenGroupInvite?(invite) }
            } else if let info = UserCardInfo(json: message.body) {
                UserCardBubble(info: info)
                    .onTapGesture { onOpenUserCard?(info.userId) }
            } else {

                Text(UIConfig.num("cardDiag", 0) > 0
                     ? "[名片] 原文：" + String(message.body.prefix(80))
                     : Tr("[名片]"))
                    .font(pf(L.chatFontSize))
                    .foregroundColor(bubblePrimaryInk)
                    .padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)
                    .padding(.vertical, ChatFeedMetrics.textVerticalPadding)
                    .background(BubbleFill(mine: mine, tail: showTail, seed: bubbleSeed(message.id)))
            }

        case "music":

            if let m = MusicCardInfo(json: message.body) {
                MusicBubble(info: m) {
                    let t = m.asTrack
                    MusicPlayer.shared.play(t)
                    MusicSheet.shared.open(t)
                }
            } else {
                Text(Tr("[音乐]"))
                    .font(pf(L.chatFontSize))
                    .foregroundColor(bubblePrimaryInk)
                    .padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)
                    .padding(.vertical, ChatFeedMetrics.textVerticalPadding)
                    .background(BubbleFill(mine: mine, tail: showTail, seed: bubbleSeed(message.id)))
            }

        case "mall":

            if let m = MallCardInfo(json: message.body) {
                MallCardBubble(info: m) {
                    MallSheet.shared.open(m.asProduct)
                }
            } else {
                Text(Tr("[商品]"))
                    .font(pf(L.chatFontSize))
                    .foregroundColor(bubblePrimaryInk)
                    .padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)
                    .padding(.vertical, ChatFeedMetrics.textVerticalPadding)
                    .background(BubbleFill(mine: mine, tail: showTail, seed: bubbleSeed(message.id)))
            }

        case "announce":

            AnnounceBubble(text: message.body) {
                onOpenAnnounce?(message.body)
            }

        case "note":

            NoteCardBubble(text: message.body, mine: mine,
                           showTail: showTail, seed: bubbleSeed(message.id))

        case "miniapp":

            if let m = MiniAppShare(json: message.body) {
                MiniAppCardBubble(info: m) { onOpenMiniApp?(m.asApp) }
            } else {
                Text(Tr("[小游戏]"))
                    .font(pf(L.chatFontSize))
                    .foregroundColor(bubblePrimaryInk)
                    .padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)
                    .padding(.vertical, ChatFeedMetrics.textVerticalPadding)
                    .background(BubbleFill(mine: mine, tail: showTail, seed: bubbleSeed(message.id)))
            }

        case "sysnotice":

            if let n = SysNoticeInfo(json: message.body) {
                SysNoticeBubble(info: n) { onOpenAnnounce?(n.fullText) }
            } else {
                Text(Tr("[通知]"))
                    .font(pf(L.chatFontSize))
                    .foregroundColor(bubblePrimaryInk)
                    .padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)
                    .padding(.vertical, ChatFeedMetrics.textVerticalPadding)
                    .background(BubbleFill(mine: mine, tail: showTail, seed: bubbleSeed(message.id)))
            }

        case "audio":
            audioBubble

        case "video":
            VideoBubble(message: message, mine: mine) { url, _ in onOpenVideo?(url) }

        case "livephoto":
            LivePhotoBubble(message: message) { url in onOpenVideo?(url) }

        default:

            if let link = linkMessageURL {
                sharedLinkBubble(link)
            } else if message.body.hasPrefix("{") {
                Text(unknownCardText(message.body))
                    .font(pf(L.chatFontSize))
                    .foregroundColor(bubblePrimaryInk)
                    .padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)
                    .padding(.vertical, ChatFeedMetrics.textVerticalPadding)
                    .background(BubbleFill(mine: mine, tail: showTail, seed: bubbleSeed(message.id)))
                } else if let q = message.quote {

            quotedTextBubble(q, raw: message.body)
                } else {

            if XingyanEmojiArtwork.isClassic(
                message.body.trimmingCharacters(in: .whitespacesAndNewlines)
            ) {
                Image(
                    uiImage: XingyanEmojiArtwork.image(
                        for: message.body.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ),
                        size: 76
                    )
                )
                .interpolation(.high)
                .resizable()
                .scaledToFit()
                .frame(width: 76, height: 76)
            } else {
                Text(richBody(message.body))
                    .font(pf(L.chatFontSize))
                    .foregroundColor(bubblePrimaryInk)
                    .lineSpacing(textLineSpacing(message.body))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)
                    .padding(.vertical, ChatFeedMetrics.textVerticalPadding)
                    .background(
                        BubbleFill(mine: mine, tail: showTail, glass: false)
                    )
            }
                }
        }
    }

    private func tappableLinkCard(_ link: URL) -> some View {
        Button {
            onOpenWeb?(link)
        } label: {
            messageLinkCard(link)
        }
        .buttonStyle(ChatLinkCardPressStyle())
        .accessibilityLabel(
            Text(Tr("网页链接"))
                + Text("，")
                + Text(link.host ?? link.absoluteString)
        )
    }

    @ViewBuilder
    private func sharedLinkBubble(_ link: URL) -> some View {
        let summary = linkShareSummary(link)
        if summary.isEmpty {
            tappableLinkCard(link)
        } else {
            VStack(alignment: mine ? .trailing : .leading, spacing: 7) {
                Text(richBody(summary))
                    .font(pf(L.chatFontSize))
                    .foregroundColor(bubblePrimaryInk)
                    .lineSpacing(textLineSpacing(summary))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)
                    .padding(.vertical, ChatFeedMetrics.textVerticalPadding)
                    .background(BubbleFill(mine: mine,
                                           tail: showTail,
                                           glass: false))

                tappableLinkCard(link)
            }
            .frame(maxWidth: maxBubbleWidth,
                   alignment: mine ? .trailing : .leading)
        }
    }

    private func linkShareSummary(_ link: URL) -> String {
        let raw = message.body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty, !raw.hasPrefix("{") else { return "" }
        var value = raw
        if let range = value.range(of: link.absoluteString,
                                   options: .caseInsensitive) {
            value.removeSubrange(range)
        } else if let detector = try? NSDataDetector(
            types: NSTextCheckingResult.CheckingType.link.rawValue
        ) {
            let source = value as NSString
            let matches = detector.matches(
                in: value,
                options: [],
                range: NSRange(location: 0, length: source.length)
            )
            if let match = matches.first(where: { result in
                guard let url = result.url else { return false }
                return ["http", "https"].contains(
                    url.scheme?.lowercased() ?? ""
                )
            }) {
                let mutable = NSMutableString(string: value)
                mutable.replaceCharacters(in: match.range, with: "")
                value = mutable as String
            }
        }
        return value.trimmingCharacters(
            in: CharacterSet.whitespacesAndNewlines
                .union(CharacterSet(charactersIn: "，。；：、!?,;:"))
        )
    }

    private var linkMessageURL: URL? {
        let raw = message.body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return nil }
        if let data = raw.data(using: .utf8),
           let object = try? JSONSerialization.jsonObject(with: data)
                as? [String: Any] {
            for key in ["url", "link", "href"] {
                if let value = object[key] as? String,
                   let url = validatedWebURL(value) {
                    return url
                }
            }
        }
        guard let detector = try? NSDataDetector(
            types: NSTextCheckingResult.CheckingType.link.rawValue
        ) else { return standaloneWebURL }
        let range = NSRange(raw.startIndex..<raw.endIndex, in: raw)
        for match in detector.matches(in: raw, options: [], range: range) {
            guard let candidate = match.url,
                  let url = validatedWebURL(candidate.absoluteString) else {
                continue
            }
            return url
        }
        return standaloneWebURL
    }

    private func validatedWebURL(_ raw: String) -> URL? {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, value.count <= 2048,
              value.lowercased().hasPrefix("http://")
                || value.lowercased().hasPrefix("https://") else { return nil }
        guard let url = URL(string: value),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host, !host.isEmpty,
              !RichText.looksBadLink(url) else { return nil }
        return url
    }

    private var standaloneWebURL: URL? {
        let raw = message.body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty,
              raw.count <= 2048,
              !raw.contains("\n"),
              !raw.contains(where: { $0.isWhitespace }) else { return nil }
        let candidate: String
        if raw.lowercased().hasPrefix("http://")
            || raw.lowercased().hasPrefix("https://") {
            candidate = raw
        } else if raw.contains(".") {
            candidate = "https://" + raw
        } else {
            return nil
        }
        return validatedWebURL(candidate)
    }

    private func messageLinkCard(_ url: URL) -> some View {
        ChatWebLinkCard(
            url: url,
            mine: mine,
            showTail: showTail,
            maxWidth: maxBubbleWidth,
            primaryInk: ChatTheme.ink,
            secondaryInk: ChatTheme.secondary,
            linkInk: ChatTheme.link,
            onLayoutChanged: {
                onLayoutChanged?()
            }
        )
    }

    private func quotedTextBubble(_ q: QuoteRef, raw: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                onOpenQuote?(q)
            } label: {
                HStack(alignment: .center, spacing: 8) {
                    RoundedRectangle(cornerRadius: 1.4, style: .continuous)
                        .fill(quoteAccentInk)
                        .frame(width: 2.2, height: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrowshape.turn.up.left.fill")
                                .font(.system(size: 9.5, weight: .bold))
                            Text(q.sender.isEmpty ? Tr("引用") : q.sender)
                                .font(pf(12, .semibold))
                                .lineLimit(1)
                        }
                        .foregroundColor(quoteAccentInk)

                        Text(q.summary.isEmpty ? Tr("[引用]") : q.summary)
                            .font(pf(12.5, .regular))
                            .foregroundColor(quoteSecondaryInk)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())

                    if !q.thumbPath.isEmpty {
                        quoteThumbnail(q)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .background {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(quoteSurface)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(quoteBorder, lineWidth: 0.55)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(XDesignPressStyle())
            .padding(.horizontal, 7)
            .padding(.top, 7)

            Text(richBody(raw))
                .font(pf(L.chatFontSize))
                .foregroundColor(bubblePrimaryInk)
                .lineSpacing(textLineSpacing(raw))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)
                .padding(.top, 8)
                .padding(.bottom, ChatFeedMetrics.textVerticalPadding)
        }
        .background(BubbleFill(mine: mine, tail: showTail, glass: false))
        .frame(maxWidth: min(maxBubbleWidth, ChatMessageSurface.cardWidth),
               alignment: mine ? .trailing : .leading)
    }

    private func quoteThumbnail(_ q: QuoteRef) -> some View {
        ZStack {
            RemoteImage(path: q.thumbPath, mode: .fill, maxSide: 420)
            if q.kind == "video" || q.kind == "livephoto" {
                Circle()
                    .fill(Color.black.opacity(0.46))
                    .frame(width: 25, height: 25)
                Image(systemName: "play.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
                    .offset(x: 1)
            }
        }
        .frame(width: 44, height: 38)
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous)
            .stroke(Color.white.opacity(0.22), lineWidth: 0.6))
        .accessibilityHidden(true)
    }

    private func dict(_ json: String) -> [String: Any] {
        guard let data = json.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [:] }
        return obj
    }

    private func linkText(_ s: String,
                          allowsLinks: Bool = true) -> AttributedString {
        guard allowsLinks else {
            var plain = AttributedString(s)
            plain.font = pfStyled(size: richBaseFontSize)
            plain.foregroundColor = bubblePrimaryInk
            return plain
        }
        var linked = RichText.linkified(s)
        let linkRanges = linked.runs.compactMap { $0.link == nil ? nil : $0.range }
        for range in linkRanges {
            linked[range].foregroundColor = bubbleLinkInk
            linked[range].font = pfStyled(size: richBaseFontSize, weight: .medium)
            linked[range].underlineStyle = .single
        }
        return linked
    }

    private var richBaseFontSize: CGFloat {
        let preferredSize = L.chatFontSize * fontScale * CareMode.scale
        return max(12, UIFontMetrics(forTextStyle: .body)
            .scaledValue(for: preferredSize)
            .rounded())
    }

    private func linkFallbackText(_ raw: String) -> String {
        if let r = raw.range(of: "\"title\":\""),
           let e = raw.range(of: "\"", range: r.upperBound..<raw.endIndex) {
            let t = String(raw[r.upperBound..<e.lowerBound])
            if !t.isEmpty { return t }
        }
        return Tr("链接")
    }

    private func unknownCardText(_ raw: String) -> String {
        guard let d = raw.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else {
            return Tr("[卡片消息]")
        }
        for key in ["name", "title", "text", "content", "preview", "desc", "label"] {
            if let v = o[key] as? String, !v.isEmpty { return v }
        }

        if let uid = o["userId"] as? String, !uid.isEmpty { return Tr("[名片]") }
        return Tr("[卡片消息]")
    }

    private func textLineSpacing(_ raw: String) -> CGFloat {
        ChatFeedMetrics.bodyTextLineSpacing
    }

    private func richBody(_ raw: String) -> AttributedString {

        let cacheKey = [
            message.id,
            raw,
            mine ? "mine" : "other",
            senderNameUsesLightInk ? "light" : "adaptive",
            ChatTheme.preset.rawValue,
            String(format: "%.2f", fontScale),
            String(format: "%.2f", CareMode.scale),
            AppFontPrefs.family,
            currentNickname,
            currentUsername
        ].joined(separator: "|")
        if let hit = RichBodyCache.get(cacheKey) { return hit }

        let s = normalizedChatParagraphs(
            ClassicEmojiSet.expand(raw)
                .trimmingCharacters(in: .whitespacesAndNewlines)
        )
        let atMe = message.mentionsUser(myId)
        let mineNames = atMe ? myMentionNames : []
        let allowsInlineLinks = RichText.allowsInlineLinkDetection(s)

        let baseSize = richBaseFontSize
        let mono = Font.system(size: baseSize, weight: .regular, design: .monospaced)
        let base = pfStyled(baseSize)
        var out = AttributedString()
        let lines = s.split(separator: "\n", omittingEmptySubsequences: false)
        for (idx, sub) in lines.enumerated() {
            let line = String(sub)
            if RichText.looksLikeCode(line) {
                var seg = AttributedString(line)
                seg.font = mono
                seg.foregroundColor = bubblePrimaryInk
                out += seg
            } else if line.contains("@") || line.contains("http") {
                let seg = decorateLine(
                    line,
                    atMe: atMe,
                    mineNames: mineNames,
                    allowsLinks: allowsInlineLinks
                )
                out += seg
            } else {
                var seg = AttributedString(line)
                seg.font = base
                out += seg
            }
            if idx < lines.count - 1 { out += AttributedString("\n") }
        }
        RichBodyCache.put(cacheKey, out)
        return out
    }

    private func decorateLine(_ s: String,
                              atMe: Bool,
                              mineNames: [String],
                              allowsLinks: Bool) -> AttributedString {
        var out = AttributedString()
        var i = s.startIndex
        while i < s.endIndex {
            if s[i] == "@" {
                var j = s.index(after: i)
                while j < s.endIndex, !isMentionStop(s[j]) { j = s.index(after: j) }
                let token = String(s[i..<j])
                var seg = AttributedString(token)
                seg.font = pfStyled(size: richBaseFontSize, weight: .medium)
                let name = String(token.dropFirst())
                if atMe && mineNames.contains(name) {
                    seg.foregroundColor = bubbleMentionInk
                } else {
                    seg.foregroundColor = bubbleLinkInk
                }
                out += seg
                i = j
                continue
            }

            var j = i
            while j < s.endIndex, s[j] != "@" { j = s.index(after: j) }
            out += linkText(
                String(s[i..<j]),
                allowsLinks: allowsLinks
            )
            i = j
        }
        return out
    }

    private func isMentionStop(_ c: Character) -> Bool {
        if c.isWhitespace || c.isNewline { return true }
        return "，。！？；：、（）()[]【】{}<>《》\"'!?,;:".contains(c)
    }

    private var myMentionNames: [String] {
        var names: [String] = []
        if !currentNickname.isEmpty { names.append(currentNickname) }
        if !currentUsername.isEmpty { names.append(currentUsername) }
        return names
    }

    private var locationBubble: some View {
        let o = dict(message.body)
        let lat = (o["lat"] as? Double) ?? 0
        let lng = (o["lng"] as? Double) ?? 0
        let name = (o["name"] as? String) ?? "位置"
        let addr = (o["addr"] as? String) ?? ""
        let liveSessionId = (o["liveSessionId"] as? String) ?? ""
        let pt = LocationPoint(lat: lat, lng: lng, name: name, addr: addr,
                               liveSessionId: liveSessionId.isEmpty
                                   ? nil : liveSessionId)
        let isLive = !liveSessionId.isEmpty
        return VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                MapSnapshotView(
                    point: pt,
                    width: ChatMessageSurface.cardWidth,
                    height: 128
                )
                Label(isLive ? Tr("实时") : Tr("地图"),
                      systemImage: isLive
                          ? "location.circle.fill" : "map.fill")
                    .font(pf(10.5, .semibold))
                    .foregroundStyle(Color.black.opacity(0.72))
                    .padding(.horizontal, 8)
                    .frame(height: 24)
                    .background(Color.white.opacity(0.86), in: Capsule())
                    .padding(9)
            }

            HStack(spacing: 10) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(mine
                                     ? ChatTheme.mineInk
                                     : LocationVisual.accent)
                    .frame(width: ChatMessageSurface.iconSide,
                           height: ChatMessageSurface.iconSide)
                    .background(
                        mine
                            ? Color.black.opacity(0.08)
                            : LocationVisual.accentSoft.opacity(0.88),
                        in: RoundedRectangle(cornerRadius: 10,
                                             style: .continuous)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(pf(15, .semibold))
                        .foregroundColor(bubblePrimaryInk)
                        .lineLimit(1)
                    Text(isLive
                         ? Tr("点击加入")
                         : (addr.isEmpty ? Tr("点击查看地图") : addr))
                        .font(pf(11.5))
                        .foregroundColor(bubbleSecondaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Image(systemName: "chevron.right")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(bubbleSecondaryInk.opacity(0.82))
            }
            .padding(.horizontal, ChatMessageSurface.cardPadding)
            .frame(height: 56)
            .background(bubbleFill)
        }
        .frame(width: ChatMessageSurface.cardWidth)
        .clipShape(RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                                    style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                             style: .continuous)
                .stroke(ChatMessageSurface.cardBorder.opacity(0.82),
                        lineWidth: 0.6)
        }
    }

    private var transferBubble: some View {
        let o = dict(message.body)
        let parsed = TransferInfo(json: message.body)
        let amount = parsed?.amount ?? ((o["amount"] as? NSNumber)?.doubleValue ?? 0)
        let note = parsed?.note ?? ((o["note"] as? String) ?? "")
        let lifecycle = parsed?.lifecycle() ?? .pending
        let state = parsed?.statusText(mine: mine, life: lifecycle)
            ?? (mine ? "等待对方确认收款" : "等待你确认收款")

        let card: Color
        if lifecycle == .refunded || lifecycle == .expired {
            card = Color(hex: 0xC2C2C2)
        } else if lifecycle == .received {
            card = Color(hex: 0xF0C69A)
        } else if lifecycle == .failed {
            card = Color(hex: 0xD46B62)
        } else {
            card = Color(hex: 0xFA9D3C)
        }

        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 9) {
                ZStack {
                    Circle().fill(Color.white.opacity(0.22)).frame(width: 34, height: 34)
                    Image(systemName: "yensign")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("¥\(moneyFmt(amount))")
                        .font(pfMoney(19, .medium))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(note.isEmpty ? Tr("转账") : note)
                        .font(pf(11))
                        .foregroundColor(Color.white.opacity(0.85))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, ChatMessageSurface.cardPadding)
            .padding(.top, ChatMessageSurface.cardPadding)
            .padding(.bottom, 12)

            Rectangle()
                .fill(Color.white.opacity(0.22))
                .frame(height: 0.5)

            HStack(spacing: 5) {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.85))
                Text(Tr("转账"))
                    .font(pf(11))
                    .foregroundColor(Color.white.opacity(0.85))
                Spacer(minLength: 4)
                Text(state)
                    .font(pf(11.5))
                    .foregroundColor(.white)
                    .lineLimit(1)
            }
            .padding(.horizontal, ChatMessageSurface.cardPadding)
            .frame(height: 32)
        }

        .frame(width: min(maxBubbleWidth, ChatMessageSurface.cardWidth),
               alignment: .leading)
        .background(card)
        .clipShape(RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                                    style: .continuous))
    }

    @ViewBuilder
    private var redPacketBubble: some View {
        if let info = RedPacketInfo(json: message.body) {
            RedPacketCard(info: info, mine: mine, myId: myId)
        } else {

            Text(Tr("[红包] 这条记录是旧版本的，已经失效"))
                .font(pf(14))
                .foregroundColor(ChatTheme.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(ChatTheme.separator))
        }
    }

    @ViewBuilder
    private var audioBubble: some View {
        if mine {
            sentVoiceBubble
        } else {
            receivedVoiceBubble
        }
    }

    private var sentVoiceBubble: some View {
        let o = dict(message.body)
        let secs = max(1, (o["seconds"] as? Int) ?? 1)
        let playing = voicePlayer.playingID == message.id
        let total = playing && voicePlayer.total > 0 ? voicePlayer.total : Double(secs)
        let progress = playing ? voicePlayer.progress : 0
        let elapsed = playing
            ? max(0, min(total, voicePlayer.elapsed))
            : total
        let levels = voiceLevels(o, count: 28)
        let width = starVoiceWidth(seconds: secs)

        return HStack(spacing: 10) {
            Spacer(minLength: 0)

            HStack(spacing: 11) {
                voicePlayGlyph(mine: true, playing: playing)

                VStack(alignment: .leading, spacing: 5) {
                    voiceProgressTrack(
                        levels: levels,
                        progress: progress,
                        live: playing
                    )
                    .frame(height: 25)

                    HStack(spacing: 4) {
                        Text(playing ? voiceClock(elapsed) : voiceClock(total))
                            .foregroundStyle(
                                playing
                                    ? bubblePrimaryInk.opacity(0.96)
                                    : bubbleSecondaryInk
                            )
                        if playing {
                            Text("·")
                                .foregroundStyle(bubbleSecondaryInk.opacity(0.34))
                            Text(voiceClock(total))
                                .foregroundStyle(bubbleSecondaryInk.opacity(0.80))
                        }
                        Spacer(minLength: 0)
                        if playing { speedChip }
                    }
                    .font(pfStyled(size: 9.8,
                                   weight: .medium,
                                   design: .monospaced))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 11)
            .frame(width: width, height: 58, alignment: .leading)
            .background(BubbleFill(mine: true,
                                   tail: showTail,
                                   seed: bubbleSeed(message.id)))
            .contentShape(Rectangle())
            .onTapGesture {
                playedVoice.insert(message.id)
                VoicePlayed.markPlayed(message.id)
                let urls = voiceURLs
                guard !urls.isEmpty else {
                    onShowToast?(Tr("这条语音找不到了"))
                    return
                }
                voicePlayer.toggle(id: message.id, urls: urls)
            }
            .animation(.easeOut(duration: 0.16), value: playing)
        }
    }

    private func weChatVoiceClock(_ seconds: Double) -> String {
        let value = max(0, Int(seconds.rounded()))
        if value < 60 { return "\(value)″" }
        return "\(value / 60)′\(String(format: "%02d″", value % 60))"
    }

    private func starVoiceWidth(seconds: Int) -> CGFloat {
        min(maxBubbleWidth,
            min(252, 178 + CGFloat(min(seconds, 60)) * 1.25))
    }

    private func voicePlayGlyph(mine: Bool, playing: Bool) -> some View {
        let playingAccent = Color(hex: 0xA98BFF)
        let accent = playing
            ? playingAccent
            : (mine ? ChatTheme.mineInk : C.green)
        return ZStack {
            Circle()
                .fill(
                    playing
                        ? playingAccent.opacity(0.20)
                        : (mine ? Color.black.opacity(0.08) : C.green.opacity(0.095))
                )
            Circle()
                .stroke(
                    playing
                        ? playingAccent.opacity(0.42)
                        : (mine ? Color.black.opacity(0.16) : C.green.opacity(0.18)),
                    lineWidth: 0.7
                )
            if playing {
                Circle()
                    .stroke(playingAccent.opacity(0.34), lineWidth: 1.1)
                    .scaleEffect(1.14)
            }
            Image(systemName: playing ? "speaker.wave.3.fill" : "speaker.wave.2.fill")
                .font(.system(size: playing ? 13 : 12.5, weight: .semibold))
                .foregroundStyle(accent)
                .shadow(
                    color: playing ? playingAccent.opacity(0.62) : .clear,
                    radius: playing ? 5 : 0
                )
                .scaleEffect(playing ? 1.04 : 1)
        }
        .frame(width: 34, height: 34)
        .animation(.easeOut(duration: 0.16), value: playing)
    }

    private var receivedVoiceBubble: some View {
        let o = dict(message.body)
        let secs = max(1, (o["seconds"] as? Int) ?? 1)
        let playing = voicePlayer.playingID == message.id
        let scrubbing = voiceScrub >= 0

        let dot: Double = scrubbing ? voiceScrub : (playing ? voicePlayer.progress : 0)
        let total = playing && voicePlayer.total > 0 ? voicePlayer.total : Double(secs)
        let elapsed: Double = {
            if scrubbing { return max(0, total * dot) }
            if playing { return max(0, min(total, voicePlayer.elapsed)) }
            return 0
        }()
        let levels = voiceLevels(o, count: 36)
        let width = starVoiceWidth(seconds: secs)
        let live = playing || scrubbing

        return HStack(spacing: 10) {
            if mine { Spacer(minLength: 0) }

            HStack(spacing: 11) {
                voicePlayGlyph(mine: false, playing: playing)

                VStack(alignment: .leading, spacing: 4) {
                    voiceProgressTrack(levels: levels, progress: dot, live: live)
                        .frame(height: 25)

                    HStack(spacing: 5) {
                        Text(live ? voiceClock(elapsed) : voiceClock(total))
                            .foregroundStyle(
                                playing ? Color(hex: 0xA98BFF)
                                        : (live ? C.green : bubbleSecondaryInk)
                            )
                        if live {
                            Text("/")
                                .foregroundStyle(bubbleSecondaryInk.opacity(0.38))
                            Text(voiceClock(total))
                                .foregroundStyle(bubbleSecondaryInk)
                        }
                        Spacer(minLength: 0)
                        if live { speedChip }
                    }
                    .font(pfStyled(size: 10, weight: .medium, design: .monospaced))
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 11)
            .frame(width: width, height: 58, alignment: .leading)
            .background(BubbleFill(mine: mine,
                                   tail: showTail,
                                   seed: bubbleSeed(message.id)))
            .overlay(alignment: .topTrailing) {
                if !mine, !playedVoice.contains(message.id),
                   !VoicePlayed.isPlayed(message.id) {
                    Circle().fill(ChatNotificationVisual.color)
                        .frame(
                            width: ChatBadgeMetrics.dot,
                            height: ChatBadgeMetrics.dot
                        )
                        .offset(x: -5, y: 5)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                playedVoice.insert(message.id)
                VoicePlayed.markPlayed(message.id)
                let urls = voiceURLs
                guard !urls.isEmpty else {
                    onShowToast?(Tr("这条语音找不到了"))
                    return
                }
                voicePlayer.toggle(id: message.id, urls: urls)
            }
            .animation(.easeOut(duration: 0.16), value: playing)

            if !mine { Spacer(minLength: 0) }
        }
    }

    private func voiceClock(_ seconds: Double) -> String {
        let value = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", value / 60, value % 60)
    }

    private func voiceLevels(_ info: [String: Any], count: Int) -> [CGFloat] {
        if let raw = info["wave"] as? [Double], raw.count >= 4 {
            let values = raw.prefix(count).map { CGFloat(max(0.08, min(1, $0))) }
            return values.isEmpty ? waveHeights(message.id, count) : values
        }
        if let raw = info["wave"] as? [NSNumber], raw.count >= 4 {
            return raw.prefix(count).map { CGFloat(max(0.08, min(1, $0.doubleValue))) }
        }
        return waveHeights(message.id, count)
    }

    private func voiceProgressTrack(levels: [CGFloat], progress: Double, live: Bool) -> some View {
        GeometryReader { geo in
            let width = max(24, geo.size.width)
            let height = max(12, geo.size.height)
            let count = max(4, levels.count)
            let inset: CGFloat = 1
            let trackWidth = max(18, width - inset * 2)
            let gap: CGFloat = count > 28 ? 1.25 : 1.8
            let barWidth = max(1.3,
                               (trackWidth - gap * CGFloat(count - 1))
                                   / CGFloat(count))
            let clamped = min(1, max(0, progress))

            ZStack(alignment: .leading) {
                Canvas { context, size in
                    let railY = size.height / 2
                    var rail = Path()
                    rail.move(to: CGPoint(x: inset, y: railY))
                    rail.addCurve(
                        to: CGPoint(x: size.width - inset, y: railY),
                        control1: CGPoint(x: size.width * 0.30, y: railY - 1.2),
                        control2: CGPoint(x: size.width * 0.72, y: railY + 1.2)
                    )
                    context.stroke(
                        rail,
                        with: .color(bubblePrimaryInk.opacity(0.075)),
                        lineWidth: 0.55
                    )

                    for i in 0..<count {
                        let at = (Double(i) + 0.5) / Double(count)
                        let level = levels[min(i, levels.count - 1)]
                        let shimmer = 0.92 + 0.08 * sin(Double(i) * 0.72)
                        let barHeight = max(
                            3.5,
                            level * (size.height - 4) * CGFloat(shimmer)
                        )
                        let rect = CGRect(
                            x: inset + CGFloat(i) * (barWidth + gap),
                            y: (size.height - barHeight) / 2,
                            width: barWidth,
                            height: barHeight
                        )
                        let path = Path(roundedRect: rect, cornerRadius: barWidth / 2)
                        let color = at <= clamped && live
                            ? (mine ? ChatTheme.mineInk : C.green)
                            : bubblePrimaryInk.opacity(live ? 0.15 : 0.23)
                        context.fill(path, with: .color(color))
                    }
                }

                if live {
                    ZStack {
                        Capsule(style: .continuous)
                            .fill((mine ? ChatTheme.mineInk : C.green).opacity(0.12))
                            .frame(width: 11, height: 19)
                        Circle()
                            .fill(mine ? ChatTheme.mineInk : C.green)
                            .frame(width: 5, height: 5)
                            .overlay {
                                Circle().stroke(
                                    Color.white.opacity(mine ? 0.32 : 0.48),
                                    lineWidth: 0.6
                                )
                            }
                            .shadow(color: C.green.opacity(mine ? 0.16 : 0.42),
                                    radius: 4, y: 0)
                    }
                    .position(x: min(width - inset - 5,
                                     max(inset + 5,
                                         inset + trackWidth * clamped)),
                              y: height / 2)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let fraction = min(1, max(0, Double(value.location.x / width)))
                        voiceScrub = fraction
                        playedVoice.insert(message.id)
                        VoicePlayed.markPlayed(message.id)
                        let urls = voiceURLs
                        if voicePlayer.playingID != message.id, !urls.isEmpty {
                            voicePlayer.toggle(id: message.id, urls: urls)
                        }
                        voicePlayer.seek(to: fraction)
                    }
                    .onEnded { _ in voiceScrub = -1 }
            )
        }
    }

    private var speedChip: some View {
        Button {
            voicePlayer.toggleRate()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            Text(voicePlayer.rate > 1.5 ? "2x" : "1x")
                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                .foregroundColor(mine ? ChatTheme.mineInk : C.green)
                .frame(width: 28, height: 19)
                .background(Capsule().fill(
                    (mine ? Color.black : C.green).opacity(0.08)
                ))
                .overlay(Capsule().stroke(
                    (mine ? Color.black : C.green).opacity(0.12),
                    lineWidth: 0.6
                ))
        }
        .buttonStyle(XDesignPressStyle())
    }

    private var voiceURLs: [URL] {
        VoiceAssetResolver.playbackURLs(for: message.body)
    }

    private func waveHeights(_ id: String, _ n: Int) -> [CGFloat] {

        var seed: UInt64 = 0x9E3779B97F4A7C15
        for u in id.unicodeScalars {
            seed = (seed ^ UInt64(u.value)) &* 1099511628211
        }
        seed |= 1
        var out: [CGFloat] = []
        out.reserveCapacity(n)
        for _ in 0..<n {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let v = Double((seed >> 33) & 0xFFFF) / 65535.0
            out.append(CGFloat(0.30 + v * 0.70))
        }
        return out
    }

    private var imagesGridBubble: some View {
        let o = dict(message.body)
        let paths = (o["paths"] as? [String]) ?? []
        return albumGridBubble(paths)
    }

    @ViewBuilder
    private func albumGridBubble(_ paths: [String]) -> some View {
        let total = paths.count
        let width = ChatMediaCardMetrics.albumWidth

        if total == 0 {
            EmptyView()
        } else if total == 1 {
            albumContainer {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onOpenImage?(paths[0])
                } label: {
                    RemoteImage(path: paths[0], maxSide: 700)
                        .frame(width: width, height: floor(width * 0.82))
                        .clipped()
                        .contentShape(Rectangle())
                }
                .buttonStyle(XDesignPressStyle())
                .accessibilityLabel(Tr("预览图片") + " 1")
            }
        } else {
            albumStack(paths)
        }
    }

    private func albumStack(_ paths: [String]) -> some View {
        let size = ChatAlbumStackLayout.containerSize(
            for: paths.count,
            width: ChatMediaCardMetrics.albumWidth
        )
        let layers = ChatAlbumStackLayout.layers(
            count: paths.count,
            in: CGRect(origin: .zero, size: size)
        )
        return ZStack(alignment: .topTrailing) {
            ZStack(alignment: .topLeading) {
                ForEach(Array(layers.indices.reversed()), id: \.self) { index in
                    let layer = layers[index]
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        onOpenImage?(paths[index])
                    } label: {
                        RemoteImage(path: paths[index],
                                    mode: .fill,
                                    maxSide: 720)
                            .frame(width: layer.frame.width,
                                   height: layer.frame.height)
                            .clipped()
                            .clipShape(RoundedRectangle(
                                cornerRadius: ChatAlbumStackLayout.cornerRadius,
                                style: .continuous
                            ))
                            .overlay {
                                RoundedRectangle(
                                    cornerRadius: ChatAlbumStackLayout.cornerRadius,
                                    style: .continuous
                                )
                                .stroke(
                                    Color.white.opacity(index == 0 ? 0.26 : 0.18),
                                    lineWidth: 0.6
                                )
                            }
                            .shadow(
                                color: Color.black.opacity(index == 0 ? 0.22 : 0.14),
                                radius: index == 0 ? 7 : 4,
                                y: index == 0 ? 3 : 2
                            )
                            .rotationEffect(.radians(Double(layer.angle)))
                            .offset(
                                x: layer.frame.minX,
                                y: layer.frame.minY
                            )
                    }
                    .buttonStyle(XDesignPressStyle())
                    .zIndex(Double(layers.count - index))
                    .accessibilityLabel(
                        Tr("预览图片") + " \(index + 1)/\(paths.count)"
                    )
                }
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)

            if paths.count > 1 {
                HStack(spacing: 4) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 10.5, weight: .semibold))
                    Text("\(paths.count)")
                        .font(.system(size: 11, weight: .semibold))
                        .monospacedDigit()
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .frame(height: 22)
                .background(Color.black.opacity(0.44), in: Capsule())
                .overlay {
                    Capsule()
                        .stroke(Color.white.opacity(0.18), lineWidth: 0.5)
                }
                .padding(.top, 10)
                .padding(.trailing, 16)
                .allowsHitTesting(false)
            }
        }
        .frame(width: size.width, height: size.height)
        .buttonStyle(XDesignPressStyle())
    }

    private func albumContainer<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .frame(width: ChatMediaCardMetrics.albumWidth)
            .background(ChatMediaCardMetrics.photoSurface)
            .clipShape(RoundedRectangle(cornerRadius: ChatMediaCardMetrics.radius,
                                        style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: ChatMediaCardMetrics.radius,
                                 style: .continuous)
                    .stroke(ChatMediaCardMetrics.border, lineWidth: 0.6)
            }
            .shadow(color: ChatMediaCardMetrics.shadow,
                    radius: ChatMediaCardMetrics.shadowRadius,
                    y: ChatMediaCardMetrics.shadowY)
    }

    private var giftBubble: some View {
        let o = dict(message.body)
        let icon = (o["icon"] as? String) ?? "🎁"
        let name = (o["name"] as? String) ?? "礼物"
        let price = (o["price"] as? Double) ?? 0
        return HStack(spacing: 10) {
            Text(icon).font(pf(30))
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(pf(15, .medium)).foregroundColor(bubblePrimaryInk)
                    Text("¥\(String(format: "%.0f", price))").font(pfMoney(12)).foregroundColor(C.red)
            }
        }
        .padding(.horizontal, ChatMessageSurface.cardPadding)
        .padding(.vertical, 12)
        .frame(width: min(maxBubbleWidth, ChatMessageSurface.cardWidth),
               alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                             style: .continuous)
                .fill(C.cardBg)
        }
        .overlay {
            RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                             style: .continuous)
                .stroke(ChatMessageSurface.cardBorder.opacity(0.82),
                        lineWidth: 0.6)
        }
    }

    private var fileBubble: some View {
        let o = dict(message.body)
        let name = (o["name"] as? String) ?? "文件"
        let bytes = (o["bytes"] as? Int) ?? 0
        let path = (o["url"] as? String) ?? ""
        let look = FileKind.look(name)
        let ext = (name as NSString).pathExtension
        let typeName = UTType(filenameExtension: ext)?.localizedDescription ?? look.badge
        return HStack(spacing: 11) {
            NativeFileThumbnail(name: name, path: path)

            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(pf(15, .semibold))
                    .foregroundColor(ChatTheme.ink)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(typeName + " · " + byteText(bytes))
                    .font(pf(12))
                    .foregroundColor(ChatTheme.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(ChatTheme.secondary.opacity(0.7))
        }
        .padding(.horizontal, ChatMessageSurface.cardPadding)
        .frame(
            width: min(ChatMessageSurface.cardWidth, maxBubbleWidth),
            height: ChatMessageSurface.compactHeight,
            alignment: .leading
        )
        .background {
            RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                             style: .continuous)
                .fill(C.cardBg)
                .overlay {
                    RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                                     style: .continuous)
                        .stroke(ChatMediaCardMetrics.border, lineWidth: 0.6)
                }
                .shadow(color: ChatMediaCardMetrics.shadow,
                        radius: ChatMediaCardMetrics.shadowRadius,
                        y: ChatMediaCardMetrics.shadowY)
        }
        .contentShape(RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                                       style: .continuous))
        .onTapGesture { onOpenFile?(message.body) }
    }

    private func byteText(_ n: Int) -> String {
        if n > 1024 * 1024 { return String(format: "%.1f MB", Double(n) / 1024 / 1024) }
        if n > 1024 { return "\(n / 1024) KB" }
        return "\(n) B"
    }

    private func card(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 10) {
            SVGIcon(markup: icon, size: 20, color: mine ? bubblePrimaryInk : C.green)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(pf(15, .medium)).foregroundColor(bubblePrimaryInk)
                if !detail.isEmpty {
                    Text(detail).font(pf(12)).foregroundColor(bubbleSecondaryInk).lineLimit(2)
                }
            }
        }
        .padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)
        .padding(.vertical, ChatFeedMetrics.textVerticalPadding)
        .background(
            BubbleFill(mine: mine, tail: showTail)
        )
    }
}

enum ImageSizeCache {
    private static var mem: [String: CGSize] = [:]
    private static let defaultsKey = "chris.imageSizes"
    private static var disk: [String: [CGFloat]] =
        (UserDefaults.standard.dictionary(forKey: defaultsKey) as? [String: [CGFloat]]) ?? [:]

    static func get(_ path: String) -> CGSize? {
        guard !path.isEmpty else { return nil }
        if let s = mem[path] { return s }
        if let a = disk[path], a.count == 2 {
            let s = CGSize(width: a[0], height: a[1])
            mem[path] = s
            return s
        }
        return nil
    }

    static func put(_ path: String, _ size: CGSize) {
        guard !path.isEmpty, size.width > 1, size.height > 1 else { return }

        if let old = mem[path], abs(old.width - size.width) < 0.5, abs(old.height - size.height) < 0.5 {
            return
        }
        mem[path] = size
        disk[path] = [size.width, size.height]
        if disk.count > 1200 { disk.removeAll(); disk[path] = [size.width, size.height] }
        UserDefaults.standard.set(disk, forKey: defaultsKey)
    }
}

struct ChatWebLinkPreview {
    var title: String
    var description: String
    var image: UIImage?
}

@MainActor
final class ChatWebLinkPreviewStore {
    static let shared = ChatWebLinkPreviewStore()

    private var cache: [String: ChatWebLinkPreview] = [:]
    private var order: [String] = []
    private var inFlight: [String: Task<ChatWebLinkPreview, Never>] = [:]

    func preview(for url: URL) async -> ChatWebLinkPreview {
        let key = url.absoluteString
        if let cached = cache[key] { return cached }
        if let task = inFlight[key] {
            return await task.value
        }
        let task = Task.detached(priority: .utility) {
            await Self.fetch(url)
        }
        inFlight[key] = task
        let preview = await task.value
        inFlight[key] = nil
        cache[key] = preview
        order.append(key)
        if order.count > 60 {
            let dropped = order.prefix(20)
            order.removeFirst(dropped.count)
            for item in dropped { cache.removeValue(forKey: item) }
        }
        return preview
    }

    private nonisolated static func fetch(_ url: URL) async -> ChatWebLinkPreview {
        let htmlPreview = await fetchHTML(url)
        if htmlPreview.image != nil { return htmlPreview }
        let systemPreview = await fetchSystemPreview(url)
        let systemTitle = systemPreview?.title ?? ""
        return ChatWebLinkPreview(
            title: systemTitle.isEmpty ? htmlPreview.title : systemTitle,
            description: htmlPreview.description,
            image: systemPreview?.image ?? htmlPreview.image
        )
    }

    private nonisolated static func fetchSystemPreview(
        _ url: URL
    ) async -> ChatWebLinkPreview? {
        let provider = LPMetadataProvider()
        provider.timeout = 8
        guard let metadata = try? await provider.startFetchingMetadata(for: url)
        else { return nil }
        let image: UIImage?
        if let imageProvider = metadata.imageProvider {
            image = await withCheckedContinuation { continuation in
                imageProvider.loadObject(ofClass: UIImage.self) { object, _ in
                    continuation.resume(returning: object as? UIImage)
                }
            }
        } else {
            image = nil
        }
        return ChatWebLinkPreview(
            title: clean(metadata.title ?? "", limit: 100),
            description: "",
            image: image
        )
    }

    private nonisolated static func fetchHTML(_ url: URL) async -> ChatWebLinkPreview {
        var request = URLRequest(url: url)
        request.timeoutInterval = 8
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15",
            forHTTPHeaderField: "User-Agent"
        )
        request.setValue("text/html,application/xhtml+xml", forHTTPHeaderField: "Accept")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse,
              (200...399).contains(http.statusCode),
              !data.isEmpty else {
            return ChatWebLinkPreview(title: "", description: "", image: nil)
        }
        let html = String(decoding: data.prefix(1_500_000), as: UTF8.self)
        let title = meta(html, keys: ["og:title", "twitter:title"])
            ?? firstGroup(html, pattern: "<title[^>]*>(.*?)</title>",
                          options: [.caseInsensitive, .dotMatchesLineSeparators])
            ?? ""
        let description = meta(html, keys: [
            "og:description", "twitter:description", "description"
        ]) ?? ""
        let imageRaw = meta(html, keys: [
            "og:image", "og:image:url", "og:image:secure_url",
            "twitter:image", "twitter:image:src"
        ]) ?? firstImageURL(from: html)
        let baseURL = firstGroup(
            html,
            pattern: "<base[^>]+href\\s*=\\s*[\"']([^\"']+)[\"']",
            options: [.caseInsensitive]
        ).flatMap(URL.init(string:)) ?? url
        let imageURL = imageRaw.flatMap { raw -> URL? in
            guard let resolved = URL(string: raw, relativeTo: baseURL)?.absoluteURL,
                  let scheme = resolved.scheme?.lowercased(),
                  scheme == "http" || scheme == "https",
                  !RichText.looksBadLink(resolved) else { return nil }
            return resolved
        }
        var previewImage: UIImage?
        if let imageURL {
            var imageRequest = URLRequest(url: imageURL)
            imageRequest.timeoutInterval = 8
            imageRequest.setValue(
                "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15",
                forHTTPHeaderField: "User-Agent"
            )
            imageRequest.setValue(
                "image/avif,image/webp,image/apng,image/*,*/*;q=0.8",
                forHTTPHeaderField: "Accept"
            )
            imageRequest.setValue(url.absoluteString, forHTTPHeaderField: "Referer")
            if let (imageData, _) = try? await URLSession.shared.data(for: imageRequest),
               !imageData.isEmpty {
                previewImage = thumbnail(imageData, maxPixel: 560)
            }
        }
        return ChatWebLinkPreview(
            title: clean(title, limit: 100),
            description: clean(description, limit: 220),
            image: previewImage
        )
    }

    private nonisolated static func meta(_ html: String, keys: [String]) -> String? {
        for key in keys {
            let escaped = NSRegularExpression.escapedPattern(for: key)
            let patterns = [
                "<meta[^>]+(?:property|name)\\s*=\\s*[\"']\(escaped)[\"'][^>]*content\\s*=\\s*[\"']([^\"']*)[\"']",
                "<meta[^>]+content\\s*=\\s*[\"']([^\"']*)[\"'][^>]*(?:property|name)\\s*=\\s*[\"']\(escaped)[\"']"
            ]
            for pattern in patterns {
                if let value = firstGroup(html, pattern: pattern,
                                          options: [.caseInsensitive]) {
                    return value
                }
            }
        }
        return nil
    }

    private nonisolated static func firstImageURL(from html: String) -> String? {
        let patterns = [
            "<img[^>]+data-src\\s*=\\s*[\"']([^\"']+)[\"']",
            "<img[^>]+data-original\\s*=\\s*[\"']([^\"']+)[\"']",
            "<link[^>]+rel\\s*=\\s*[\"'][^\"']*image_src[^\"']*[\"'][^>]+href\\s*=\\s*[\"']([^\"']+)[\"']",
            "<img[^>]+src\\s*=\\s*[\"']([^\"']+)[\"']",
            "<meta[^>]+itemprop\\s*=\\s*[\"']image[\"'][^>]+content\\s*=\\s*[\"']([^\"']+)[\"']"
        ]
        for pattern in patterns {
            if let value = firstGroup(html, pattern: pattern,
                                      options: [.caseInsensitive]),
               !value.lowercased().hasPrefix("data:"),
               !value.lowercased().hasPrefix("about:") {
                return value
            }
        }
        return nil
    }

    private nonisolated static func firstGroup(
        _ text: String,
        pattern: String,
        options: NSRegularExpression.Options
    )
        -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: options) else {
            return nil
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: range),
              match.numberOfRanges > 1,
              let valueRange = Range(match.range(at: 1), in: text) else {
            return nil
        }
        return decodeHTMLEntities(String(text[valueRange]))
    }

    private nonisolated static func decodeHTMLEntities(_ value: String) -> String {
        value
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&apos;", with: "'")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
    }

    private nonisolated static func clean(_ value: String, limit: Int) -> String {
        let text = decodeHTMLEntities(value)
            .replacingOccurrences(of: "\\s+", with: " ",
                                  options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return text.count > limit ? String(text.prefix(limit)) + "…" : text
    }

    private nonisolated static func thumbnail(_ data: Data,
                                              maxPixel: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(
            source,
            0,
            options as CFDictionary
        ) else { return nil }
        return UIImage(cgImage: image)
    }
}

private struct ChatWebLinkCard: View {
    let url: URL
    let mine: Bool
    let showTail: Bool
    let maxWidth: CGFloat
    let primaryInk: Color
    let secondaryInk: Color
    let linkInk: Color
    var onLayoutChanged: (() -> Void)? = nil

    @State private var preview = ChatWebLinkPreview(
        title: "", description: "", image: nil
    )

    private var host: String {
        (url.host ?? url.absoluteString).replacingOccurrences(of: "www.", with: "")
    }
    private var fallbackTitle: String {
        let raw = (url.lastPathComponent.removingPercentEncoding ?? "")
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "_", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return raw.isEmpty ? host : raw
    }
    private var title: String {
        preview.title.isEmpty ? fallbackTitle : preview.title
    }
    private var detail: String {
        if !preview.description.isEmpty { return preview.description }
        var value = url.path
        if let query = url.query, !query.isEmpty { value += "?" + query }
        value = value.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return value.isEmpty ? Tr("打开网页")
            : (value.removingPercentEncoding ?? value)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let image = preview.image {
                linkPreviewImage(image)
                    .aspectRatio(1.91, contentMode: .fit)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 7) {
                    siteMark
                    Text(host)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(linkInk.opacity(mine ? 0.90 : 0.98))
                        .lineLimit(1)
                    Spacer(minLength: 6)
                    Text(Tr("网页链接"))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(secondaryInk.opacity(0.74))
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(linkInk.opacity(0.88))
                }

                Text(title)
                    .font(.system(size: 15.5, weight: .semibold))
                    .foregroundStyle(primaryInk)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                if !detail.isEmpty {
                    Text(detail)
                        .font(.system(size: 12.5, weight: .regular))
                        .foregroundStyle(secondaryInk.opacity(0.92))
                        .lineSpacing(1.5)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(.horizontal, ChatMessageSurface.cardPadding)
            .padding(.vertical, preview.image == nil ? 14 : 12)
        }
        .frame(maxWidth: min(ChatMessageSurface.cardWidth, maxWidth),
               alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                             style: .continuous)
                .fill(C.cardBg)
        }
        .overlay {
            RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                             style: .continuous)
                .stroke(ChatMessageSurface.cardBorder.opacity(0.82),
                        lineWidth: 0.55)
        }
        .clipShape(
            RoundedRectangle(
                cornerRadius: ChatMessageSurface.cardRadius,
                style: .continuous
            )
        )
        .contentShape(RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                                       style: .continuous))
        .task(id: url.absoluteString) {
            preview = await ChatWebLinkPreviewStore.shared.preview(for: url)
            DispatchQueue.main.async {
                onLayoutChanged?()
            }
        }
    }

    private func linkPreviewImage(_ image: UIImage) -> some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFill()
            .frame(maxWidth: .infinity)
            .clipped()
    }

    private var siteMark: some View {
        let seed = host.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        let palettes: [[Color]] = [
            [Color(hex: 0x2C8CFF), Color(hex: 0x4F5DFF)],
            [Color(hex: 0x20A67A), Color(hex: 0x0E7D77)],
            [Color(hex: 0xF08A3E), Color(hex: 0xD54D46)],
            [Color(hex: 0x8A63D2), Color(hex: 0x4F62C8)]
        ]
        let colors = palettes[abs(seed) % palettes.count]
        return ZStack {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(LinearGradient(colors: colors,
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
            Text(host.first.map(String.init)?.uppercased() ?? "W")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(width: 22, height: 22)
    }
}

private struct ChatLinkCardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? 0.045 : 0)
            .scaleEffect(configuration.isPressed ? 0.992 : 1)
            .opacity(configuration.isPressed ? 0.84 : 1)
            .animation(
                .easeOut(duration: 0.12),
                value: configuration.isPressed
            )
    }
}

struct ImageBubble: View {
    let path: String

    var onSized: (() -> Void)? = nil

    var pixel: CGSize? = nil
    let onTap: () -> Void

    @Environment(\.colorScheme) private var scheme
    @State private var box: CGSize? = nil

    @State private var smallSticker = false

    init(path: String, pixel: CGSize? = nil, onSized: (() -> Void)? = nil, onTap: @escaping () -> Void) {
        self.path = path
        self.pixel = pixel
        self.onSized = onSized
        self.onTap = onTap
        var seed: CGSize? = nil
        var sticker = false
        if let p = pixel, p.width > 1, p.height > 1 {
            if ImageBubble.looksLikeSticker(p) {
                sticker = true
                seed = ImageBubble.stickerSize(p)
            }
            else { seed = ImageBubble.thumb(p) }
        }
        _box = State(initialValue: seed)
        _smallSticker = State(initialValue: sticker)
    }

    private var isSticker: Bool {
        path.hasPrefix("/emoji/") || path.contains("/emj")
    }

    private var stickerLook: Bool { isSticker || smallSticker }
    private let stickerSide: CGFloat = 112

    var body: some View {
        let size = stickerLook
            ? ImageBubble.stickerSize(
                box ?? CGSize(width: stickerSide, height: stickerSide)
            )
            : ImageBubble.thumb(box ?? CGSize(width: 150, height: 150))

        Button(action: onTap) {
            Group {
                if path.lowercased().hasSuffix(".gif") {
                    StickerThumb(url: path)
                } else {
                    RemoteImage(path: path, icon: "photo",
                                mode: stickerLook ? .fit : .fill,
                                maxSide: stickerLook ? 360 : 640,
                                onLoaded: { img in
                        if ImageBubble.looksLikeSticker(img.size) {
                            smallSticker = true
                        }
                        if box == nil {
                            let normalized = stickerLook
                                ? ImageBubble.stickerSize(img.size)
                                : ImageBubble.thumb(img.size)
                            box = normalized
                            ImageSizeCache.put(path, normalized)
                        }
                        onSized?()
                    })
                }
            }
            .frame(width: size.width, height: size.height)
            .clipShape(RoundedRectangle(
                cornerRadius: stickerLook ? 8 : ChatMediaCardMetrics.radius,
                style: .continuous
            ))
            .overlay(
                RoundedRectangle(
                    cornerRadius: stickerLook ? 8 : ChatMediaCardMetrics.radius,
                    style: .continuous
                )
                    .stroke(Color.black.opacity(stickerLook ? 0 : 0.10),
                            lineWidth: 0.6)
            )
            .saturation(stickerLook ? 1.025 : 1)
            .contrast(stickerLook ? 1.025 : 1)
            .compositingGroup()
            .shadow(
                color: Color.black.opacity(
                    stickerLook ? (scheme == .dark ? 0.30 : 0.14) : 0.16
                ),
                radius: stickerLook ? 9 : 7,
                x: 0,
                y: stickerLook ? 5 : 3
            )
            .shadow(
                color: stickerLook
                    ? Color.black.opacity(scheme == .dark ? 0.16 : 0.08)
                    : .clear,
                radius: 2.5,
                x: 0,
                y: 1
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle())
        .accessibilityLabel(Tr(stickerLook ? "查看表情" : "查看图片"))

        .onAppear {
            if box == nil, let cached = ImageSizeCache.get(path) {
                let normalized = ImageBubble.thumb(cached)
                box = normalized
                ImageSizeCache.put(path, normalized)
            }

            if let p = pixel, p.width > 1, p.height > 1, !stickerLook {
                ImageSizeCache.put(path, ImageBubble.looksLikeSticker(p) ? CGSize(width: 120, height: 120) : ImageBubble.thumb(p))
            }
        }
    }

    static func looksLikeSticker(_ size: CGSize) -> Bool {
        let w = max(1, size.width)
        let h = max(1, size.height)
        let m = max(w, h)
        return m <= 400 && abs(w - h) / m < 0.25
    }

    static func thumb(_ size: CGSize) -> CGSize {
        let w = max(1, size.width)
        let h = max(1, size.height)
        let scale = min(1, 200 / max(w, h))
        var tw = (w * scale).rounded()
        var th = (h * scale).rounded()
        if max(tw, th) < 60 {
            let k = 60 / max(tw, th)
            tw = (tw * k).rounded()
            th = (th * k).rounded()
        }
        return CGSize(width: min(200, tw), height: min(200, th))
    }

    static func stickerSize(_ size: CGSize) -> CGSize {
        let w = max(1, size.width)
        let h = max(1, size.height)
        let aspect = w / h
        let longest: CGFloat = 112
        let shortest = max(48, longest / max(1, max(aspect, 1 / aspect)))
        if aspect >= 1 {
            return CGSize(width: longest, height: shortest.rounded())
        }
        return CGSize(width: shortest.rounded(), height: longest)
    }
}

enum Tiles {
    static func url(lat: Double, lng: Double, z: Int = 15) -> String {
        let n = pow(2.0, Double(z))
        let x = Int(floor((lng + 180) / 360 * n))
        let rad = lat * .pi / 180
        let y = Int(floor((1 - log(tan(rad) + 1 / cos(rad)) / .pi) / 2 * n))
        return "https://tile.openstreetmap.org/\(z)/\(x)/\(y).png"
    }
}

enum FileKind {

    static func look(_ name: String) -> (symbol: String, color: Color, badge: String) {
        let ext = (name as NSString).pathExtension.lowercased()
        switch ext {
        case "pdf":
            return ("doc.richtext", Color(hex: 0xE5433B), "PDF")
        case "doc", "docx", "docm", "rtf", "rtfd", "odt", "pages", "wps":
            return ("doc.text", Color(hex: 0x2A6BC4), "WORD")
        case "xls", "xlsx", "xlsm", "xlsb", "csv", "tsv", "ods", "numbers", "et":
            return ("tablecells", Color(hex: 0x1E9E5A), "EXCEL")
        case "ppt", "pptx", "pptm", "pps", "ppsx", "odp", "key", "dps":
            return ("chart.bar.doc.horizontal", Color(hex: 0xE07B1F), "PPT")
        case "zip", "rar", "7z", "tar", "gz":
            return ("doc.zipper", Color(hex: 0xC79A2A), "压缩包")
        case "txt", "md", "log", "json", "xml":
            return ("doc.plaintext", Color(hex: 0x8A8A8E), "文本")
        case "mp3", "m4a", "wav", "aac", "flac":
            return ("music.note", Color(hex: 0x8A6FE8), "音频")
        case "mp4", "mov", "m4v", "avi", "mkv", "webm":
            return ("film", Color(hex: 0x5B6B7C), "视频")
        case "jpg", "jpeg", "png", "gif", "heic", "webp":
            return ("photo", Color(hex: 0x1180E0), "图片")
        default:
            let label = ext.isEmpty ? "文件" : ext.uppercased()
            return ("doc", Color(hex: 0x8A93FF), label)
        }
    }
}

private struct NativeFileThumbnail: View {
    let name: String
    let path: String

    @State private var thumbnail: UIImage?

    private static let cache = NSCache<NSString, UIImage>()

    private var look: (symbol: String, color: Color, badge: String) {
        FileKind.look(name)
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))

            if let thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFit()
                    .padding(3)
            } else {
                VStack(spacing: 2) {
                    Image(systemName: "doc.fill")
                        .font(.system(size: 24, weight: .regular))
                        .foregroundColor(look.color)
                    Text(look.badge)
                        .font(pfExact(7.5, .bold))
                        .foregroundColor(look.color)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
            }
        }
        .frame(width: 48, height: 56)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 0.5)
        }
        .task(id: path) { await loadThumbnail() }
    }

    private func loadThumbnail() async {
        guard let local = LocalStore.localURL(path),
              FileManager.default.fileExists(atPath: local.path) else { return }

        let key = (path + "#file-thumbnail") as NSString
        if let hit = Self.cache.object(forKey: key) {
            thumbnail = hit
            return
        }
        let request = QLThumbnailGenerator.Request(
            fileAt: local,
            size: CGSize(width: 144, height: 168),
            scale: UIScreen.main.scale,
            representationTypes: .thumbnail
        )
        guard let representation = try? await QLThumbnailGenerator.shared
            .generateBestRepresentation(for: request) else { return }
        let image = representation.uiImage
        Self.cache.setObject(image, forKey: key)
        thumbnail = image
    }
}

extension MessageRow: Equatable {
    static func == (lhs: MessageRow, rhs: MessageRow) -> Bool {
        lhs.message == rhs.message
            && lhs.mine == rhs.mine
            && lhs.myId == rhs.myId
            && lhs.senderName == rhs.senderName
            && lhs.senderNameUsesLightInk == rhs.senderNameUsesLightInk
            && lhs.senderNameColor == rhs.senderNameColor
            && lhs.wallpaperTint == rhs.wallpaperTint
            && lhs.usesWallpaperBackdrop == rhs.usesWallpaperBackdrop
            && lhs.senderAvatarPath == rhs.senderAvatarPath
            && lhs.senderQQLevel == rhs.senderQQLevel
            && lhs.senderOnline == rhs.senderOnline
            && lhs.avatarSize == rhs.avatarSize
            && lhs.maxBubbleWidth == rhs.maxBubbleWidth
            && lhs.showsAvatar == rhs.showsAvatar
            && lhs.reservesAvatarSpace == rhs.reservesAvatarSpace
            && lhs.currentNickname == rhs.currentNickname
            && lhs.currentUsername == rhs.currentUsername
            && lhs.themePreset == rhs.themePreset
            && lhs.showTail == rhs.showTail
            && lhs.asrText == rhs.asrText
            && lhs.asrBusy == rhs.asrBusy
    }

}

final class FileTransferState: ObservableObject {
    enum Phase: Equatable {
        case preparing
        case uploading
        case processing
        case waiting
        case sent
        case failed(String)
    }

    @Published private(set) var phase: Phase = .preparing
    @Published private(set) var progress: Double = 0
    @Published private(set) var name: String
    @Published private(set) var bytes: Int
    @Published private(set) var fileIndex = 1
    @Published private(set) var fileCount: Int

    init(name: String = "", bytes: Int = 0, fileCount: Int = 1) {
        self.name = name
        self.bytes = bytes
        self.fileCount = max(1, fileCount)
    }

    func begin(index: Int) {
        fileIndex = max(1, index)
        phase = .preparing
        progress = 0
    }

    func prepare(name: String, bytes: Int) {
        self.name = name
        self.bytes = bytes
        if phase != .sent { phase = .preparing }
    }

    func upload(progress value: Double) {
        progress = FileUploadUX.progress(max(progress, value))
        phase = .uploading
    }

    func processing() {
        progress = 1
        phase = .processing
    }

    func waiting() {
        progress = max(progress, 0.97)
        phase = .waiting
    }

    func sent() {
        progress = 1
        phase = .sent
    }

    func failed(_ reason: String) {
        phase = .failed(FileUploadUX.failure(reason))
    }
}

struct FilePreviewData: Identifiable {
    let id = UUID()
    var name: String
    var local: URL
    var favoriteTitle: String = ""
    var favoriteFrom: String = ""
    var transfer: FileTransferState? = nil
}

struct FilePreviewSheet: View {
    let name: String
    let local: URL
    var favoriteTitle: String = ""
    var favoriteFrom: String = ""
    var transfer: FileTransferState? = nil

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var showShare = false
    @State private var favoriting = false
    @State private var showDrop = false
    @State private var showOfficeInfo = false

    private var displayName: String {
        var value = name
            .replacingOccurrences(of: "xingyan-upload-[0-9A-Fa-f-]{36}-",
                                  with: "",
                                  options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if value.isEmpty {
            value = local.lastPathComponent
                .replacingOccurrences(of: "xingyan-upload-[0-9A-Fa-f-]{36}-",
                                      with: "",
                                      options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return value.isEmpty ? Tr("文件") : value
    }

    private var officeKind: OfficeDocumentKind? {
        OfficeDocumentKind(fileName: displayName)
    }

    private var fileExtension: String {
        let ext = local.pathExtension.trimmingCharacters(in: .whitespacesAndNewlines)
        return ext.isEmpty ? Tr("文件") : ext.uppercased()
    }

    private var fileSizeText: String {
        guard let size = (try? FileManager.default.attributesOfItem(atPath: local.path)[.size]) as? NSNumber
        else { return Tr("本地文件") }
        return ByteCountFormatter.string(fromByteCount: size.int64Value, countStyle: .file)
    }

    private var fileDateText: String {
        guard let date = (try? FileManager.default.attributesOfItem(atPath: local.path)[.modificationDate]) as? Date
        else { return "" }
        return date.formatted(date: .abbreviated, time: .shortened)
    }

    private var filePreviewInk: Color {
        scheme == .dark ? .white : .black
    }

    private var fileAccent: Color {
        switch local.pathExtension.lowercased() {
        case "pdf": return Color(hex: 0xF04444)
        case "doc", "docx", "pages": return Color(hex: 0x3B82F6)
        case "xls", "xlsx", "numbers", "csv": return Color(hex: 0x20B26B)
        case "ppt", "pptx", "key": return Color(hex: 0xF59E0B)
        case "zip", "rar", "7z": return Color(hex: 0x8B5CF6)
        case "txt", "md", "rtf": return Color(hex: 0x6B7280)
        default: return Color(hex: 0x0A84FF)
        }
    }

    private var fileSymbol: String {
        switch local.pathExtension.lowercased() {
        case "pdf": return "doc.richtext.fill"
        case "doc", "docx", "pages", "txt", "md", "rtf":
            return "doc.text.fill"
        case "xls", "xlsx", "numbers", "csv":
            return "tablecells.fill"
        case "ppt", "pptx", "key":
            return "rectangle.on.rectangle.fill"
        case "zip", "rar", "7z":
            return "archivebox.fill"
        default: return "doc.fill"
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                QuickLookView(url: local, title: displayName)
                    .environment(\.colorScheme, scheme)
                    .ignoresSafeArea(edges: .bottom)

                if let transfer {
                    VStack {
                        FileTransferProgressCard(transfer: transfer)
                            .padding(.horizontal, 14)
                            .padding(.top, 8)
                        Spacer()
                    }
                    .allowsHitTesting(false)
                }

                fileIdentityBadge
                    .padding(.horizontal, 16)
                    .padding(.bottom, 14)
                    .frame(maxWidth: .infinity,
                           maxHeight: .infinity,
                           alignment: .bottomLeading)
                    .allowsHitTesting(false)
            }
            .background(C.pageBg.ignoresSafeArea())
            .navigationTitle(displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        Text(Tr("完成"))
                            .font(pf(15, .semibold))
                            .foregroundStyle(filePreviewInk)
                    }
                    .buttonStyle(XDesignPressStyle())
                    .accessibilityLabel(Tr("关闭"))
                }

                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        favorite()
                    } label: {
                        if favoriting {
                            ProgressView()
                                .controlSize(.small)
                                .tint(filePreviewInk)
                        } else {
                            Image(systemName: "star")
                                .foregroundStyle(filePreviewInk)
                        }
                    }
                    .disabled(favoriting)
                    .accessibilityLabel(Tr("收藏"))

                    Button {
                        showShare = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundStyle(filePreviewInk)
                    }
                    .accessibilityLabel(Tr("分享"))

                    Menu {
                        Button {
                            showDrop = true
                        } label: {
                            Label(Tr("快速传送到附近设备"),
                                  systemImage: "dot.radiowaves.left.and.right")
                        }
                        if UIPrintInteractionController.canPrint(local) {
                            Button {
                                printDocument()
                            } label: {
                                Label(Tr("打印"), systemImage: "printer")
                            }
                        }
                        if officeKind != nil {
                            Button {
                                showOfficeInfo = true
                            } label: {
                                Label(Tr("文件信息"), systemImage: "info.circle")
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundStyle(filePreviewInk)
                    }
                    .accessibilityLabel(Tr("更多"))
                }
            }
            .sheet(isPresented: $showShare) { ShareSheet(items: [local]) }
            .sheet(isPresented: $showOfficeInfo) {
                if let kind = officeKind {
                    OfficeDocumentInfoSheet(kind: kind, name: displayName, local: local)
                }
            }
            .fullScreenCover(isPresented: $showDrop) {
                FaceToFaceFileSheet(rows: [], avatar: app.me?.avatarPath ?? "",
                                    name: app.me?.name ?? "我", ink: C.label,
                                    mode: .host, initialFiles: [local])
                    .environmentObject(app)
            }
            .tint(filePreviewInk)
        }
    }

    private var fileIdentityBadge: some View {
        HStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [fileAccent, fileAccent.opacity(0.76)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: fileSymbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 1) {
                Text(fileExtension)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(filePreviewInk)
                Text(fileSizeText)
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(filePreviewInk.opacity(0.62))
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                ),
                interactive: false,
                showsEdge: false,
                tint: scheme == .dark
                    ? Color.black.opacity(0.30)
                    : nil
            )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(.white.opacity(scheme == .dark ? 0.14 : 0.42),
                        lineWidth: 0.6)
        }
        .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
        .accessibilityHidden(true)
    }

    private var fileHero: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [fileAccent, fileAccent.opacity(0.72)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: fileSymbol)
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 52, height: 52)
            .shadow(color: fileAccent.opacity(0.22), radius: 8, y: 4)

            VStack(alignment: .leading, spacing: 5) {
                Text(displayName)
                    .font(pf(15.5, .semibold))
                    .foregroundStyle(C.label)
                    .lineLimit(2)
                HStack(spacing: 7) {
                    Text(fileExtension)
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(fileAccent)
                        .padding(.horizontal, 6)
                        .frame(height: 18)
                        .background(Capsule().fill(fileAccent.opacity(0.11)))
                    Text(fileSizeText)
                    if !fileDateText.isEmpty {
                        Text("·")
                        Text(fileDateText)
                    }
                }
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(C.subLabel)
                .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(13)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(C.cardBg)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(C.hairline, lineWidth: 0.7)
        }
        .padding(.horizontal, 12)
    }

    private var defaultActionBar: some View {
        HStack(spacing: 10) {
            Button {
                favorite()
            } label: {
                VStack(spacing: 4) {
                    if favoriting {
                        ProgressView().scaleEffect(0.62).frame(height: 21)
                    } else {
                        Image(systemName: "star.fill")
                            .font(.system(size: 18, weight: .medium))
                            .frame(height: 21)
                    }
                    Text(Tr("收藏")).font(.system(size: 10.5, weight: .medium))
                }
                .foregroundColor(C.green)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(C.controlSurface))
            }
            .buttonStyle(XDesignPressStyle())
            .disabled(favoriting)

            Button { showDrop = true } label: {
                VStack(spacing: 4) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: 18, weight: .medium))
                        .frame(height: 21)
                    Text(Tr("快传")).font(.system(size: 10.5, weight: .medium))
                }
                .foregroundColor(C.label)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(C.controlSurface))
            }
            .buttonStyle(XDesignPressStyle())

            Button { showShare = true } label: {
                VStack(spacing: 4) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 18, weight: .semibold))
                        .frame(height: 21)
                    Text(Tr("分享")).font(.system(size: 10.5, weight: .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(
                    LinearGradient(
                        colors: [Color(hex: 0x4EDC7C), C.green],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 15, style: .continuous)
                )
                .shadow(color: C.green.opacity(0.18), radius: 7, y: 3)
            }
            .buttonStyle(XDesignPressStyle())
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Rectangle()),
                tint: scheme == .dark
                    ? Color.black.opacity(0.30)
                    : nil
            )
            .ignoresSafeArea(edges: .bottom)
        }
    }

    private func printDocument() {
        guard UIPrintInteractionController.canPrint(local) else {
            app.show(Tr("这个文档暂时无法打印"))
            return
        }
        let controller = UIPrintInteractionController.shared
        let info = UIPrintInfo.printInfo()
        info.jobName = displayName
        info.outputType = .general
        controller.printInfo = info
        controller.printingItem = local
        _ = controller.present(animated: true, completionHandler: nil)
    }

    private func favorite() {
        favoriting = true
        Task {
            let ok = await API.shared.addFavorite(kind: "text",
                                                  content: "[文件] " + displayName,
                                                  title: favoriteTitle,
                                                  from: favoriteFrom)
            favoriting = false
            if ok { app.show(Tr("已收藏")) }
        }
    }
}

private struct FileTransferProgressCard: View {
    @ObservedObject var transfer: FileTransferState

    private var look: (symbol: String, color: Color, badge: String) {
        FileKind.look(transfer.name)
    }

    private var accent: Color {
        if case .failed = transfer.phase { return C.red }
        return look.color
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill(accent.opacity(0.12))
                    Image(systemName: symbol)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(accent)
                }
                .frame(width: 34, height: 34)

                VStack(alignment: .leading, spacing: 2) {
                    Text(statusTitle)
                        .font(pf(14, .semibold))
                        .foregroundColor(C.label)
                    Text(detail)
                        .font(pf(11.5))
                        .foregroundColor(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if transfer.phase == .sent {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(OrbitTheme.jade)
                } else if case .processing = transfer.phase {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Text("\(Int(transfer.progress * 100))%")
                        .font(pf(12, .semibold))
                        .foregroundColor(accent)
                        .monospacedDigit()
                }
            }

            FileUploadProgressBar(progress: transfer.progress,
                                  tint: FileTransferVisual.highlightBlue,
                                  height: 5)
        }
        .padding(13)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(C.cardBg)
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(C.hairline, lineWidth: 0.7)
                }
        )
        .accessibilityElement(children: .combine)
    }

    private var statusTitle: String {
        switch transfer.phase {
        case .preparing: return Tr("准备发送")
        case .uploading: return FileUploadUX.uploading(transfer.progress)
        case .processing: return Tr("发送中…")
        case .waiting: return Tr("等待网络…")
        case .sent: return Tr("已发送")
        case .failed: return Tr("发送失败")
        }
    }

    private var detail: String {
        let size = ByteCountFormatter.string(
            fromByteCount: Int64(transfer.bytes),
            countStyle: .file
        )
        let index = transfer.fileCount > 1
            ? "\(transfer.fileIndex)/\(transfer.fileCount) · "
            : ""
        if case .failed(let reason) = transfer.phase {
            return index + FileUploadUX.failure(reason)
        }
        return index + transfer.name + " · " + size
    }

    private var symbol: String {
        look.symbol
    }
}

enum QuickLookPreviewWarmer {
    static func warm(_ url: URL) {
        DispatchQueue.global(qos: .utility).async {
            let request = QLThumbnailGenerator.Request(
                fileAt: url,
                size: CGSize(width: 1024, height: 1024),
                scale: 2,
                representationTypes: [.thumbnail, .lowQualityThumbnail]
            )
            QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { _, _ in }
        }
    }
}

final class NamedPreviewItem: NSObject, QLPreviewItem {
    let previewItemURL: URL?
    let previewItemTitle: String?

    init(url: URL, title: String) {
        previewItemURL = url
        previewItemTitle = title
    }
}

struct QuickLookView: UIViewControllerRepresentable {
    let url: URL
    let title: String
    @Environment(\.colorScheme) private var scheme

    func makeUIViewController(context: Context) -> QLPreviewController {
        let vc = QLPreviewController()
        vc.dataSource = context.coordinator
        vc.view.tintColor = scheme == .dark ? .white : .black
        return vc
    }

    func updateUIViewController(_ vc: QLPreviewController,
                                context: Context) {
        let tint: UIColor = scheme == .dark ? .white : .black
        vc.view.tintColor = tint
        vc.navigationController?.navigationBar.tintColor = tint
    }

    func makeCoordinator() -> Coordinator { Coordinator(url: url, title: title) }

    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        let item: NamedPreviewItem
        init(url: URL, title: String) {
            item = NamedPreviewItem(url: url, title: title)
        }

        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }

        func previewController(_ controller: QLPreviewController,
                               previewItemAt index: Int) -> QLPreviewItem {
            item
        }
    }
}

private struct InlineVoiceWave: View {
    let level: CGFloat
    let active: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 2.5) {
            ForEach(0..<18, id: \.self) { index in
                let phase = abs(sin(Double(index) * 1.37 + Double(level) * 7.5))
                let intensity = 0.24 + phase * 0.76
                Capsule(style: .continuous)
                    .fill(active ? OrbitTheme.jade : Color.red)
                    .frame(width: 2.4,
                           height: 4 + (18 * max(0.06, level) * CGFloat(intensity)))
            }
        }
        .animation(.easeOut(duration: 0.08), value: level)
        .accessibilityHidden(true)
    }
}

private struct PendingVoiceWaveform: View {
    let samples: [CGFloat]
    let active: Bool

    var body: some View {
        let bars = samples.isEmpty ? Array(repeating: CGFloat(0.22), count: 30)
                                   : Array(samples.suffix(30))
        HStack(alignment: .center, spacing: 1.8) {
            ForEach(Array(bars.enumerated()), id: \.offset) { _, value in
                Capsule(style: .continuous)
                    .fill(active ? OrbitTheme.jade : C.subLabel.opacity(0.62))
                    .frame(width: 1.9, height: 4 + min(1, max(0.08, value)) * 16)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityHidden(true)
    }
}

private struct StarTargetPicker: View {
    let members: [User]
    let onPick: (User) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var filtered: [User] {
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return members }
        return members.filter {
            $0.name.localizedCaseInsensitiveContains(keyword)
                || ($0.username ?? "").localizedCaseInsensitiveContains(keyword)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(filtered) { member in
                        Button {
                            onPick(member)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Avatar(
                                    path: member.avatarPath,
                                    size: 42,
                                    radius: 21
                                )
                                Text(member.name)
                                    .font(systemTextFont(16, .medium,
                                                          relativeTo: .body))
                                    .foregroundStyle(C.label)
                                    .lineLimit(1)
                                Spacer(minLength: 8)
                            }
                            .padding(.vertical, 3)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(XDesignPressStyle())
                    }
                } header: {
                    Text(Tr("选择一位成员，发送一束星光"))
                        .font(systemTextFont(12.5, .regular,
                                             relativeTo: .caption1))
                        .textCase(nil)
                }
            }
            .listStyle(.plain)
            .navigationTitle(Tr("发起星光"))
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, prompt: Tr("搜索成员"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Tr("取消")) { dismiss() }
                }
            }
            .overlay {
                if filtered.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 28, weight: .light))
                            .foregroundStyle(Color(hex: 0x9F7AFF))
                        Text(Tr("没有找到成员"))
                            .font(systemTextFont(16, .semibold,
                                                  relativeTo: .headline))
                            .foregroundStyle(C.label)
                        Text(Tr("换一个名字试试"))
                            .font(systemTextFont(13, .regular,
                                                  relativeTo: .body))
                            .foregroundStyle(C.subLabel)
                    }
                }
            }
        }
    }
}
