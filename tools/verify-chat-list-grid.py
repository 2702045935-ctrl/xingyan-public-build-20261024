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
    "static let trailing: CGFloat = 15.5" in CHATS
    and "static let minimumTimeWidth: CGFloat = 52" in CHATS
    and "private let rowTrailing: CGFloat = 15.5" in NATIVE,
    "native and SwiftUI conversation rows must share the adaptive metadata grid",
)
require(
    "titleRow.trailingAnchor.constraint(equalTo: timeLabel.leadingAnchor" in NATIVE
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
    and "ChatNotificationVisual.uiTop" not in NATIVE
    and "ChatNotificationVisual.uiDepth" not in NATIVE
    and "unreadFill.layer.shadowOpacity = 0" in NATIVE
    and "unreadFill.backgroundColor = ChatNotificationVisual.ui" in NATIVE
    and "unreadLabel.layer.borderWidth = 1.25" in NATIVE
    and "tileContainer.layer.borderWidth = 0" in NATIVE
    and "onlineDot.backgroundColor = .systemGreen" in NATIVE
    and "moodLabel.backgroundColor = .clear" in NATIVE
    and "unreadLabel.backgroundColor = .clear" in NATIVE
    and "unreadLabel.backgroundColor = .systemRed" not in NATIVE
    and "titleLabel.frame =" not in NATIVE
    and "layoutTitleBadges" not in NATIVE,
    "conversation metadata must be laid out by Auto Layout, not manual frames",
)
require(
    "NativeChatRowMetrics.font(17, weight: .medium, textStyle: .headline)" in NATIVE
    and "NativeChatRowMetrics.font(14," in NATIVE
    and "max(72, (72 + (combinedScale - 1) * 34).rounded())" in NATIVE
    and "titleLabel.firstBaselineAnchor.constraint(" in NATIVE
    and "previewLabel.firstBaselineAnchor.constraint(" in NATIVE
    and "constant: NativeChatRowMetrics.titleBaseline" in NATIVE
    and "constant: NativeChatRowMetrics.previewBaseline" in NATIVE
    and "timeLabel.adjustsFontSizeToFitWidth = true" in NATIVE
    and "timeLabel.minimumScaleFactor = 0.86" in NATIVE
    and "let showsSecondaryBadges = configuration.unread == 0" in NATIVE
    and "paragraph.lineBreakMode = .byTruncatingTail" in NATIVE
    and "previewLabel.clipsToBounds = true" in NATIVE
    and "private let avatarGap: CGFloat = 12" in NATIVE
    and "UILayoutGuide()" not in NATIVE,
    "conversation rows must match WeChat's 72pt rhythm with fixed text baselines",
)
require(
    "private let mutedBell = UIImageView()" in NATIVE
    and 'systemName: "bell.slash.fill"' in NATIVE
    and "titleRow.addArrangedSubview(mutedBell)\n        titleRow.addArrangedSubview(officialBadge)" in NATIVE
    and "mutedBell.isHidden = !configuration.unreadMuted" in NATIVE
    and "mutedBell.widthAnchor.constraint(equalToConstant: 12)" in NATIVE
    and "mutedBell.heightAnchor.constraint(equalToConstant: 13)" in NATIVE,
    "a muted conversation needs one compact slashed bell immediately after "
    "the title and before secondary badges",
)
require(
    "private func chatListMetaSlot" in CHATS
    and CHATS.count("chatListMetaSlot {") >= 3
    and ".frame(minWidth: ChatListVisual.minimumTimeWidth, alignment: .trailing)" in CHATS,
    "special conversation rows must use the adaptive trailing metadata slot",
)
require(
    "python3 tools/verify-chat-list-grid.py" in WORKFLOW,
    "conversation metadata-grid regression must run in the iOS gate",
)

print("chat-list-grid: passed")
