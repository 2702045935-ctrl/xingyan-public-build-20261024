#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
NATIVE_LIST = (ROOT / "Sources" / "NativeChatList.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat-list-grid verification failed: " + message)


require(
    "static let trailing = NativeChatRowMetrics.rowTrailing" in CHATS
    and "static let minimumTimeWidth = NativeChatRowMetrics.timeRailWidth" in CHATS
    and "private let rowTrailing = NativeChatRowMetrics.rowTrailing" in NATIVE,
    "native and SwiftUI conversation rows must share the WeChat metadata grid",
)
require(
    "let titleToTime = titleRow.trailingAnchor.constraint(" in NATIVE
    and "previewTrailingConstraint" in NATIVE
    and "unreadWidthConstraint" in NATIVE
    and "timeMinWidthConstraint" in NATIVE
    and "static let timeRailWidth: CGFloat = 52" in NATIVE
    and "timeLabel.widthAnchor.constraint(\n            greaterThanOrEqualToConstant: NativeChatRowMetrics.timeRailWidth\n        )" in NATIVE
    and "static let timeBaselineLift: CGFloat = 4" in NATIVE
    and "timeLabel.firstBaselineAnchor.constraint(\n"
        "                equalTo: titleLabel.firstBaselineAnchor,\n"
        "                constant: -NativeChatRowMetrics.timeBaselineLift\n"
        "            )" in NATIVE
    and "previewTrailingConstraint?.constant = -rowTrailing\n" in NATIVE
    and "unreadLabel.trailingAnchor.constraint(equalTo: avatarView.trailingAnchor" in NATIVE
    and "unreadLabel.centerYAnchor.constraint(equalTo: avatarView.topAnchor" in NATIVE
    and "private let unreadFill = UIView()" in NATIVE
    and "private let unreadGradient = CAGradientLayer()" in NATIVE
    and "private let unreadSpecular = CAGradientLayer()" in NATIVE
    and "private let unreadRim = CAShapeLayer()" in NATIVE
    and "ChatNotificationVisual.uiTop.cgColor" in NATIVE
    and "ChatNotificationVisual.uiDepth.cgColor" in NATIVE
    and "unreadFill.layer.insertSublayer(unreadSpecular, above: unreadGradient)" in NATIVE
    and "unreadFill.layer.insertSublayer(unreadRim, above: unreadSpecular)" in NATIVE
    and "unreadFill.layer.shadowOpacity = configuration.isLight" in NATIVE
    and "unreadFill.layer.shadowRadius = 2" in NATIVE
    and "unreadFill.backgroundColor = ChatNotificationVisual.ui\n" in NATIVE
    and "unreadLabel.layer.borderWidth = 1.25" in NATIVE
    and "unreadHeightConstraint?.constant = 18" in NATIVE
    and "unreadCenterYConstraint?.constant = 7" in NATIVE
    and "let unreadText = String(max(0, configuration.unread))" in NATIVE
    and "unreadLabel.text = unreadText" in NATIVE
    and "let numericWidth = ceil(12 + CGFloat(digits) * 5.5)" in NATIVE
    and "UnreadBadgeText.value(configuration.unread)" not in NATIVE
    and 'unreadLabel.text = "●"' not in NATIVE
    and "tileContainer.layer.borderWidth = 0" in NATIVE
    and "onlineDot.backgroundColor = .systemGreen" in NATIVE
    and "moodLabel.backgroundColor = .clear" in NATIVE
    and "unreadLabel.backgroundColor = .clear" in NATIVE
    and "unreadLabel.backgroundColor = .systemRed" not in NATIVE
    and "titleLabel.frame =" not in NATIVE
    and "layoutTitleBadges" not in NATIVE,
    "conversation metadata must be laid out by Auto Layout, not manual frames",
)
avatar_badge = CHATS[
    CHATS.index("private var unreadAvatarBadge"):
    CHATS.index("private var avatar: some View", CHATS.index("private var unreadAvatarBadge"))
]
require(
    "let unreadText = String(max(0, chat.unreadCount))" in avatar_badge
    and "Text(unreadText)" in avatar_badge
    and "Capsule().fill(ChatNotificationVisual.gradient)" in avatar_badge
    and "ChatNotificationVisual.specular" in avatar_badge
    and "Color.white.opacity(0.20)" in avatar_badge
    and "Circle()\n                    .fill(ChatListVisual.utilityIconInk)" not in avatar_badge
    and "UnreadBadgeText.value(chat.unreadCount)" not in avatar_badge,
    "avatar unread indicators must keep the numeric count while sharing the "
    "layered red pill, top specular, inner rim and restrained depth shadow",
)
pay_row = CHATS[
    CHATS.index("private var payOfficialConversationRow"):
    CHATS.index("private var weatherConversationRow")
]
require(
    "VStack(alignment: .leading," in pay_row
    and "spacing: NativeChatRowMetrics.titlePreviewSpacing)" in pay_row
    and "Text(payOfficialConversationPreview)" in pay_row
    and "ChatListTextColumn {" not in pay_row
    and "ZStack(alignment: .topTrailing)" in pay_row
    and "ChatListVisual.minimumTimeWidth + 8" in pay_row
    and ".fixedSize(horizontal: false, vertical: true)" in pay_row
    and ".frame(height: payOfficialConversationRowHeight)" in pay_row
    and "private var payOfficialConversationRowHeight: CGFloat" in CHATS
    and "private var payOfficialConversationRowHeight: CGFloat {\n        ChatListVisual.rowHeight\n    }"
    in CHATS
    and "case .pay:\n            return payOfficialConversationRowHeight" in CHATS,
    "the payment conversation row must keep its two-line title and preview "
    "column visible beside a top-aligned time rail, including enlarged admin "
    "fonts",
)
require(
    "static let titleFontSize: CGFloat = 17" in NATIVE
    and "static let previewFontSize: CGFloat = 14" in NATIVE
    and "static let timeFontSize: CGFloat = 12" in NATIVE
    and "static var titleFont: UIFont" in NATIVE
    and "font(titleFontSize, weight: .medium, textStyle: .headline)" in NATIVE
    and "font(titleFontSize, weight: .semibold, textStyle: .headline)" in NATIVE
    and "static var lightTitleFont: UIFont" in NATIVE
    and "static var lightTitleEmphasisFont: UIFont" in NATIVE
    and "let emphasisFont = configuration.isLight" in NATIVE
    and "let regularFont = configuration.isLight" in NATIVE
    and "let hasUnreadSignal = configuration.isManuallyUnread" in NATIVE
    and "configuration.showsOfficialMark || hasUnreadSignal" in NATIVE
    and "titleLabel.layer.shadowOpacity = 0" in NATIVE
    and "titleLabel.layer.shadowRadius = 0" in NATIVE
    and ".kern: -0.16" not in NATIVE
    and ".kern: -0.06" not in NATIVE
    and "titleLabel.allowsDefaultTighteningForTruncation = false" in NATIVE
    and "previewLabel.allowsDefaultTighteningForTruncation = false" in NATIVE
    and "titleLabel.allowsDefaultTighteningForTruncation = configuration.isLight" in NATIVE
    and "previewLabel.allowsDefaultTighteningForTruncation = configuration.isLight" in NATIVE
    and "static var previewFont: UIFont" in NATIVE
    and "font(previewFontSize, weight: .regular, textStyle: .body)" in NATIVE
    and "static var timeFont: UIFont" in NATIVE
    and "font(timeFontSize, weight: .regular, textStyle: .footnote)" in NATIVE
    and "let preferred = max(9, size * AppFontPrefs.scale * CareMode.scale)" in NATIVE
    and "min(scaled, preferred * dynamicTypeCap).rounded()" in NATIVE
    and "private static var cachedFonts: [String: UIFont]" in NATIVE
    and "if let cached = cachedFonts[key]" in NATIVE
    and "static func invalidateScaleCache()" in NATIVE
    and "NativeChatRowMetrics.invalidateScaleCache()" in NATIVE_LIST
    and "static func swiftFont(" in NATIVE
    and CHATS.count("NativeChatRowMetrics.swiftFont(") >= 11
    and "static let rowLeading: CGFloat = 16" in NATIVE
    and "static let rowTrailing: CGFloat = 16" in NATIVE
    and "static let avatarSize: CGFloat = 49" in NATIVE
    and "static let avatarGap: CGFloat = 12" in NATIVE
    and "static let dividerLeading: CGFloat = 77" in NATIVE
    and "static let baseRowHeight: CGFloat = 74" in NATIVE
    and "static let titlePreviewSpacing: CGFloat = 2" in NATIVE
    and "static func baselineConstants(" in NATIVE
    and "let top = max(rowVerticalPadding, (rowHeight - stackHeight) * 0.5)" in NATIVE
    and "titleBaselineConstraint?.constant = baselines.title" in NATIVE
    and "previewBaselineConstraint?.constant = baselines.preview" in NATIVE
    and "let textStack = ceil(" in NATIVE
    and "return max(baseRowHeight, textStack + rowVerticalPadding * 2)" in NATIVE
    and "titleLabel.firstBaselineAnchor.constraint(" in NATIVE
    and "previewLabel.firstBaselineAnchor.constraint(" in NATIVE
    and "constant: NativeChatRowMetrics.titleBaseline" in NATIVE
    and "constant: NativeChatRowMetrics.previewBaseline" in NATIVE
    and "timeLabel.adjustsFontSizeToFitWidth = true" in NATIVE
    and "timeLabel.minimumScaleFactor = 0.86" in NATIVE
    and "let showsSecondaryBadges = configuration.unread == 0" in NATIVE
    and "paragraph.lineBreakMode = .byTruncatingTail" in NATIVE
    and "previewLabel.clipsToBounds = true" in NATIVE
    and "private let avatarGap = NativeChatRowMetrics.avatarGap" in NATIVE
    and "UILayoutGuide()" not in NATIVE,
    "conversation rows must match WhatsApp's 74pt rhythm with 17/14/12 "
    "typography and fixed text baselines",
)
require(
    "private let mutedBell = UIImageView()" in NATIVE
    and 'systemName: "bell.slash.fill"' in NATIVE
    and "foreground.addSubview(mutedBell)" in NATIVE
    and "mutedBell.isHidden = !configuration.unreadMuted" in NATIVE
    and "mutedBell.trailingAnchor.constraint(equalTo: timeLabel.leadingAnchor,\n                                                constant: -5)" in NATIVE
    and "titleToMutedConstraint?.isActive = true" in NATIVE
    and "mutedBell.widthAnchor.constraint(equalToConstant: 12)" in NATIVE
    and "mutedBell.heightAnchor.constraint(equalToConstant: 13)" in NATIVE,
    "a muted conversation needs one compact slashed bell beside the time rail",
)
require(
    "private struct ChatListTextColumn" in CHATS
    and "HStack(alignment: .firstTextBaseline, spacing: 0)" in CHATS
    and ".offset(y: -NativeChatRowMetrics.timeBaselineLift)" in CHATS
    and "spacing: NativeChatRowMetrics.titlePreviewSpacing" in CHATS
    and CHATS.count("ChatListTextColumn {") >= 4
    and "digestUnreadBadge(officialAccounts.digestUnread)" in CHATS
    and ".offset(x: 2, y: -2)" in CHATS
    and ".minimumScaleFactor(0.86)" in CHATS,
    "native and SwiftUI rows must share one centered title/preview grid while "
    "the timestamp sits four points above the title baseline, not on it, "
    "without hiding row metadata",
)
require(
    "private func chatListMetaSlot" in CHATS
    and CHATS.count("chatListMetaSlot {") >= 3
    and "NativeChatRowMetrics.swiftFont(" in CHATS
    and ".frame(minWidth: ChatListVisual.minimumTimeWidth, alignment: .trailing)" in CHATS,
    "special conversation rows must use the adaptive trailing metadata slot",
)
require(
    "python3 tools/verify-chat-list-grid.py" in WORKFLOW,
    "conversation metadata-grid regression must run in the iOS gate",
)

print("chat-list-grid: passed")
