#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("conversation row skeleton failed: " + message)


require(
    "private enum ChatListVisual" in CHATS
    and "static let rowLeading = NativeChatRowMetrics.rowLeading" in CHATS
    and "static let trailing = NativeChatRowMetrics.rowTrailing" in CHATS
    and "static let avatarSize = NativeChatRowMetrics.avatarSize" in CHATS
    and "static let avatarGap = NativeChatRowMetrics.avatarGap" in CHATS
    and "static let dividerLeading = NativeChatRowMetrics.dividerLeading" in CHATS
    and "static let minimumTimeWidth = NativeChatRowMetrics.timeRailWidth" in CHATS,
    "SwiftUI and native built-in rows must share one measured iMessage skeleton",
)
require(
    "NativeChatRowMetrics.swiftFont(" in CHATS
    and "static let previewFontSize = NativeChatRowMetrics.previewFontSize" in CHATS
    and "static let previewFontSize: CGFloat = 15" in NATIVE
    and "static let titleFontSize: CGFloat = 17" in NATIVE
    and "static let timeFontSize: CGFloat = 13" in NATIVE,
    "all built-in conversation previews must use the shared iMessage 15pt token",
)
require(
    "static let rowLeading: CGFloat = 26" in NATIVE
    and "static let rowTrailing: CGFloat = 16" in NATIVE
    and "static let avatarSize: CGFloat = 45" in NATIVE
    and "static let avatarGap: CGFloat = 12" in NATIVE
    and "static let dividerLeading: CGFloat = 83" in NATIVE
    and "static let baseRowHeight: CGFloat = 260.0 / 3.0" in NATIVE
    and "static let titleTopInset: CGFloat = 13" in NATIVE
    and "static let previewLineSpacing: CGFloat = 2" in NATIVE
    and "previewLabel.numberOfLines = 2" in NATIVE
    and "static let unreadDotLeading: CGFloat = 7.5" in NATIVE
    and "static let unreadDotSize: CGFloat = 11" in NATIVE
    and "static let dividerHeight: CGFloat = 1" in NATIVE,
    "native conversation rows must retain the measured iOS 27 skeleton: "
    "86.666pt row pitch, 45pt avatar, 83pt text/divider inset, 2-line "
    "preview, 11pt leading unread dot and 1pt rule",
)
require(
    "tileContainer.layer.borderWidth = 0" in NATIVE
    and "layer.shadowOpacity = 0" in NATIVE
    and "private final class NativeGroupSphereOverlayView: UIView" in NATIVE
    and "sphereOverlay.isHidden = true" in NATIVE
    and "sphereOverlay.isHidden = false" not in NATIVE
    and "imageView.layer.borderWidth = 0" in NATIVE
    and "UIColor(hex: 0xD1D7DB)" in NATIVE
    and "UIColor(hex: 0x3B4A54)" in NATIVE
    and "layer.shadowPath = UIBezierPath(ovalIn: bounds).cgPath" not in NATIVE,
    "conversation avatars must keep clean circular iMessage photographs "
    "without a sphere highlight, border or contact shadow",
)

print("conversation-row-skeleton: passed")
