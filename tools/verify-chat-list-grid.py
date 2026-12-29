#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat-list-grid verification failed: " + message)


require(
    "static let rowLeading: CGFloat = 16" in NATIVE
    and "static let rowTrailing: CGFloat = 16" in NATIVE
    and "static let avatarSize: CGFloat = 48" in NATIVE
    and "static let avatarGap: CGFloat = 12" in NATIVE
    and "static let dividerLeading: CGFloat = 76" in NATIVE
    and "static let timeRailWidth: CGFloat = 52" in NATIVE
    and "static let trailing = NativeChatRowMetrics.rowTrailing" in CHATS
    and "static let minimumTimeWidth = NativeChatRowMetrics.timeRailWidth" in CHATS
    and "private let rowTrailing = NativeChatRowMetrics.rowTrailing" in NATIVE,
    "native and SwiftUI conversation rows must consume one shared metadata grid",
)
require(
    "let titleToTime = titleRow.trailingAnchor.constraint(" in NATIVE
    and "previewTrailingConstraint" in NATIVE
    and "unreadWidthConstraint" in NATIVE
    and "timeMinWidthConstraint" in NATIVE
    and "static let timeRailWidth: CGFloat = 52" in NATIVE
    and "timeLabel.widthAnchor.constraint(\n            greaterThanOrEqualToConstant: NativeChatRowMetrics.timeRailWidth\n        )" in NATIVE
    and "timeLabel.firstBaselineAnchor.constraint(\n                equalTo: titleLabel.firstBaselineAnchor\n            )" in NATIVE
    and "previewTrailingConstraint?.constant = -rowTrailing\n" in NATIVE
    and "unreadLabel.trailingAnchor.constraint(equalTo: avatarView.trailingAnchor" in NATIVE
    and "unreadLabel.centerYAnchor.constraint(equalTo: avatarView.topAnchor" in NATIVE
    and "private let unreadFill = UIView()" in NATIVE
    and "private let unreadGradient = CAGradientLayer()" in NATIVE
    and "ChatNotificationVisual.uiTop.cgColor" in NATIVE
    and "ChatNotificationVisual.uiDepth.cgColor" in NATIVE
    and "unreadFill.layer.shadowOpacity = 0" in NATIVE
    and "unreadFill.backgroundColor = ChatNotificationVisual.ui\n" in NATIVE
    and "unreadLabel.layer.borderWidth = 1.25" in NATIVE
    and "unreadHeightConstraint?.constant = 18" in NATIVE
    and "unreadCenterYConstraint?.constant = 7" in NATIVE
    and "let unreadText = String(max(0, configuration.unread))" in NATIVE
    and "unreadLabel.text = unreadText" in NATIVE
    and "let numericWidth = ceil(12 + CGFloat(digits) * 5.5)" in NATIVE
    and "UnreadBadgeText.value(configuration.unread)" not in NATIVE
    and 'unreadLabel.text = "●"' not in NATIVE
    and "tileContainer.layer.borderWidth = 0.5" in NATIVE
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
    and "Circle()\n                    .fill(ChatListVisual.utilityIconInk)" not in avatar_badge
    and "UnreadBadgeText.value(chat.unreadCount)" not in avatar_badge,
    "avatar unread indicators must always show the numeric count instead of a dot",
)
pay_row = CHATS[
    CHATS.index("private var payOfficialConversationRow"):
    CHATS.index("private var weatherConversationRow")
]
require(
    "VStack(alignment: .leading,\n"
    "                           spacing: NativeChatRowMetrics.titlePreviewSpacing)"
    in pay_row
    and "Text(payOfficialConversationPreview)" in pay_row
    and "ChatListTextColumn {" not in pay_row
    and "Spacer(minLength: 8)" in pay_row
    and ".fixedSize(horizontal: false, vertical: true)" in pay_row
    and ".chatListRowSurface(\n"
        "                    fill: chatsRowFill,\n"
        "                    height: payOfficialConversationRowHeight,\n"
        "                    showsDivider: chatsIsDark\n"
        "                )" in pay_row
    and "private var payOfficialConversationRowHeight: CGFloat" in CHATS
    and "private var payOfficialConversationRowHeight: CGFloat {\n"
        "        ChatListVisual.rowHeight\n"
        "    }" in CHATS
    and "case .pay:\n            return payOfficialConversationRowHeight" in CHATS,
    "the payment conversation row must keep its two-line title and preview "
    "column visible beside the time rail, including enlarged admin fonts",
)
require(
    "static let titleFontSize: CGFloat = 17" in NATIVE
    and "static let previewFontSize: CGFloat = 15" in NATIVE
    and "static let timeFontSize: CGFloat = 12" in NATIVE
    and "static let baseRowHeight: CGFloat = 76" in NATIVE
    and "static var titleFont: UIFont" in NATIVE
    and "static var titleEmphasisFont: UIFont" in NATIVE
    and "font(titleFontSize, weight: .medium, textStyle: .headline)" in NATIVE
    and "font(titleFontSize, weight: .semibold, textStyle: .headline)" in NATIVE
    and "static var previewFont: UIFont" in NATIVE
    and "font(previewFontSize, weight: .regular, textStyle: .subheadline)" in NATIVE
    and "static var timeFont: UIFont" in NATIVE
    and "static let titlePreviewSpacing: CGFloat = 3" in NATIVE
    and "titleLabel.font = configuration.showsOfficialMark\n"
        "            ? NativeChatRowMetrics.titleEmphasisFont\n"
        "            : NativeChatRowMetrics.titleFont" in NATIVE
    and "timeLabel.font = NativeChatRowMetrics.timeFont" in NATIVE
    and "static func baselineConstants(" in NATIVE
    and "let top = max(0, (rowHeight - stackHeight) * 0.5)" in NATIVE
    and "titleBaselineConstraint?.constant = baselines.title" in NATIVE
    and "previewBaselineConstraint?.constant = baselines.preview" in NATIVE
    and "(baseRowHeight + (combinedScale - 1) * 34).rounded()" in NATIVE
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
    "conversation rows must keep one system-level 76pt optical grid and "
    "consistent typography",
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
    "private struct ChatListRowSurface: ViewModifier" in CHATS
    and ".padding(.leading, ChatListVisual.rowLeading)" in CHATS
    and ".padding(.trailing, ChatListVisual.trailing)" in CHATS
    and ".chatListRowSurface(fill:" in CHATS
    and "private struct ChatListTextColumn" in CHATS
    and "HStack(alignment: .firstTextBaseline, spacing: 0)" in CHATS
    and "spacing: NativeChatRowMetrics.titlePreviewSpacing" in CHATS
    and CHATS.count("ChatListTextColumn {") >= 4
    and "digestUnreadBadge(officialAccounts.digestUnread)" in CHATS
    and ".offset(x: 2, y: -2)" in CHATS
    and ".minimumScaleFactor(0.86)" in CHATS,
    "native and SwiftUI rows must share one centered title, preview and "
    "time-baseline grid without hiding row metadata",
)
require(
    "showsDivider: isDark" in CHATS
    and ".chatListRowSurface(fill: rowFill, showsDivider: chatsIsDark)" in CHATS
    and ".chatListRowSurface(fill: chatsRowFill, showsDivider: chatsIsDark)" in CHATS,
    "light conversation rows must stay clean without separators while dark "
    "rows keep their restrained divider",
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
require(
    "groupCountLabel" not in NATIVE
    and "NativeOfficialBadgeView" not in NATIVE
    and 'Image(systemName: "checkmark.seal.fill")' not in CHATS,
    "conversation rows must not append group member counts or official "
    "checkmark badges after conversation names",
)

print("chat-list-grid: passed")
