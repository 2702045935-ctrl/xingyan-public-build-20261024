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
    and "timeLabel.topAnchor.constraint(equalTo: titleRow.topAnchor)" in NATIVE
    and "previewTrailingConstraint?.constant = rowTrailing\n"
        "            + (unread > 0 ? unreadWidth + 10 : 0)" in NATIVE
    and "unreadLabel.trailingAnchor.constraint(equalTo: foreground.trailingAnchor" in NATIVE
    and "unreadLabel.centerYAnchor.constraint(equalTo: previewLabel.centerYAnchor)" in NATIVE
    and "private let unreadFill = UIView()" in NATIVE
    and "private let unreadGradient = CAGradientLayer()" in NATIVE
    and "UIColor(hex: 0xFF6670)" in NATIVE
    and "UIColor(hex: 0xD8142B)" in NATIVE
    and "unreadLabel.backgroundColor = .clear" in NATIVE
    and "unreadLabel.backgroundColor = .systemRed" not in NATIVE
    and "titleLabel.frame =" not in NATIVE
    and "layoutTitleBadges" not in NATIVE,
    "conversation metadata must be laid out by Auto Layout, not manual frames",
)
require(
    "NativeChatRowMetrics.font(16.5, weight: .medium, textStyle: .headline)" in NATIVE
    and "max(72, (72 + (combinedScale - 1) * 34).rounded())" in NATIVE
    and "previewLabel.topAnchor.constraint(equalTo: titleRow.bottomAnchor" in NATIVE
    and "private let avatarGap: CGFloat = 12" in NATIVE
    and "textGuide.centerYAnchor.constraint(equalTo: foreground.centerYAnchor" in NATIVE,
    "conversation rows must match WeChat's 72pt rhythm, medium title and top-aligned time",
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
