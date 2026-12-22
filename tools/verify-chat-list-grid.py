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
    "native and SwiftUI conversation rows must share the WhatsApp metadata grid",
)
require(
    "let titleToTime = titleRow.trailingAnchor.constraint(" in NATIVE
    and "previewTrailingConstraint" in NATIVE
    and "unreadWidthConstraint" in NATIVE
    and "timeMinWidthConstraint" in NATIVE
    and "static let timeRailWidth: CGFloat = 48" in NATIVE
    and "timeLabel.widthAnchor.constraint(\n            greaterThanOrEqualToConstant: NativeChatRowMetrics.timeRailWidth\n        )" in NATIVE
    and "static let timeBaselineLift: CGFloat = 4" in NATIVE
    and "timeLabel.firstBaselineAnchor.constraint(\n"
        "                equalTo: titleLabel.firstBaselineAnchor,\n"
        "                constant: -NativeChatRowMetrics.timeBaselineLift\n"
        "            )" in NATIVE
    and "previewTrailingReserve" in NATIVE
    and "previewTrailingConstraint?.constant = -(trailing + previewTrailingReserve)" in NATIVE
    and "previewTrailingConstraint?.constant = -(rowTrailing + trailingReserve)" in NATIVE
    and "unreadLabel.trailingAnchor.constraint(\n            equalTo: foreground.trailingAnchor" in NATIVE
    and "unreadLabel.centerYAnchor.constraint(\n            equalTo: previewLabel.centerYAnchor" in NATIVE
    and "unreadBell.centerYAnchor.constraint(\n                equalTo: previewLabel.centerYAnchor" in NATIVE
    and "private let unreadFill = UIView()" in NATIVE
    and "unreadGradient" not in NATIVE
    and "unreadSpecular" not in NATIVE
    and "unreadRim" not in NATIVE
    and "unreadFill.backgroundColor = ChatNotificationVisual.ui\n" in NATIVE
    and "unreadFill.layer.shadowOpacity = 0" in NATIVE
    and "unreadLabel.layer.borderWidth = 0" in NATIVE
    and "unreadLabel.layer.cornerRadius = badgeHeight / 2" in NATIVE
    and "unreadHeightConstraint?.constant = 20" in NATIVE
    and "unreadCenterYConstraint?.constant = 0" in NATIVE
    and "let unreadText = String(max(0, configuration.unread))" in NATIVE
    and "unreadLabel.text = unreadText" in NATIVE
    and "let numericWidth = max(\n            20,\n            ceil(14 + CGFloat(digits) * 6.2)\n        ) * badgeScale" in NATIVE
    and "UnreadBadgeText.value(configuration.unread)" not in NATIVE
    and 'unreadLabel.text = "●"' not in NATIVE
    and "tileContainer.layer.borderWidth = 0" in NATIVE
    and "onlineDot.backgroundColor = .systemGreen" in NATIVE
    and "moodLabel.backgroundColor = .clear" in NATIVE
    and "unreadLabel.backgroundColor = .clear" in NATIVE
    and "unreadLabel.backgroundColor = .systemRed" not in NATIVE
    and "titleLabel.frame =" not in NATIVE
    and "layoutTitleBadges" not in NATIVE,
    "conversation metadata must use WhatsApp's flat right-rail unread badge "
    "and reserve preview width through Auto Layout",
)
unread_badge = CHATS[
    CHATS.index("private struct ChatListUnreadBadge: View"):
    CHATS.index("private func conversationGroupCountCopy", CHATS.index("private struct ChatListUnreadBadge: View"))
]
avatar_block = CHATS[
    CHATS.index("private var avatarBlock: some View"):
    CHATS.index("private var textColumn: some View")
]
require(
    "let value = String(max(0, count))" in unread_badge
    and "Text(value)" in unread_badge
    and "Capsule().fill(Color(uiColor: ChatNotificationVisual.ui))" in unread_badge
    and "UnreadBadgeText.value(chat.unreadCount)" not in unread_badge
    and "private var unreadAvatarBadge" not in CHATS
    and "unread" not in avatar_block.lower()
    and "badge" not in avatar_block.lower()
    and "private var chatListManualUnreadBadge" in CHATS
    and "badgeReserve:" in CHATS,
    "unread indicators must sit on WhatsApp's right metadata rail as a flat "
    "brand badge (or compact manual-unread bell), never on the avatar",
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
    and "font(titleFontSize, weight: .regular, textStyle: .headline)" in NATIVE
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
    and "static let avatarSize: CGFloat = 52" in NATIVE
    and "static let avatarGap: CGFloat = 12" in NATIVE
    and "static let dividerLeading: CGFloat = 80" in NATIVE
    and "static let baseRowHeight: CGFloat = 76" in NATIVE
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
    "conversation rows must match WhatsApp's 76pt rhythm with 17/14/12 "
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
    and CHATS.count("ChatListTextColumn") >= 4
    and "ZStack(alignment: .bottomTrailing)" in CHATS
    and "badgeReserve: officialAccounts.digestUnread > 0 ? 28 : 0" in CHATS
    and CHATS.count("ChatListUnreadBadge(") >= 2
    and "chatListManualUnreadBadge" in CHATS
    and "digestUnreadBadge(" not in CHATS
    and ".minimumScaleFactor(0.86)" in CHATS,
    "native and SwiftUI rows must share WhatsApp's centered title/preview "
    "grid, top-right time and bottom-right unread rail without hiding metadata",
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
