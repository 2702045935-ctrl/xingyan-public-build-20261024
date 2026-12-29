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
    and "static let rowLeading: CGFloat = 16" in CHATS
    and "static let trailing: CGFloat = 16" in CHATS
    and "static let avatarSize: CGFloat = 50" in CHATS
    and "static let avatarGap: CGFloat = 12" in CHATS
    and "static let dividerLeading: CGFloat = 78" in CHATS
    and "static let minimumTimeWidth: CGFloat = 52" in CHATS,
    "SwiftUI and native built-in rows must share one horizontal skeleton",
)
require(
    "NativeChatRowMetrics.swiftFont(" in CHATS
    and "static let previewFontSize: CGFloat = 15" in CHATS
    and "static let previewFontSize: CGFloat = 15" in NATIVE,
    "all built-in conversation previews must use the shared iMessage 15pt token",
)
require(
    "private let rowLeading: CGFloat = 16" in NATIVE
    and "private let rowTrailing: CGFloat = 16" in NATIVE
    and "private let avatarSize: CGFloat = 50" in NATIVE
    and "private let avatarGap: CGFloat = 12" in NATIVE
    and "private let dividerLeading: CGFloat = 78" in NATIVE,
    "native conversation rows must retain the locked skeleton",
)
require(
    "tileContainer.layer.borderWidth = 0.5" in NATIVE
    and "layer.shadowOpacity = 0.13" in NATIVE
    and "private final class NativeGroupSphereOverlayView: UIView" in NATIVE
    and "sphereOverlay.isHidden = false" in NATIVE
    and "UIColor(hex: 0xD1D7DB)" in NATIVE
    and "UIColor(hex: 0x3B4A54)" in NATIVE
    and "layer.shadowPath = UIBezierPath(ovalIn: bounds).cgPath" not in NATIVE,
    "conversation avatars must keep the spherical overlay, soft border and "
    "compact contact shadow",
)

print("conversation-row-skeleton: passed")
