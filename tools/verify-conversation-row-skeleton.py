#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("conversation row skeleton failed: " + message)


require(
    "NativeChatRowMetrics.rowHeight" in CHATS
    and "static let rowLeading = NativeChatRowMetrics.rowLeading" in CHATS
    and "static let trailing = NativeChatRowMetrics.rowTrailing" in CHATS
    and "static let avatarSize = NativeChatRowMetrics.avatarSize" in CHATS
    and "static let avatarGap = NativeChatRowMetrics.avatarGap" in CHATS
    and "static let dividerLeading = NativeChatRowMetrics.dividerLeading" in CHATS
    and "static var contentLeading: CGFloat" in CHATS
    and "NativeChatRowMetrics.rowLeading + L.safeLeft" in CHATS
    and "NativeChatRowMetrics.rowTrailing + L.safeRight" in CHATS
    and "NativeChatRowMetrics.dividerLeading + L.safeLeft" in CHATS,
    "SwiftUI and native built-in rows must share one horizontal skeleton",
)
require(
    CHATS.count("NativeChatRowMetrics.swiftFont(") >= 11
    and "static let previewFontSize = NativeChatRowMetrics.previewFontSize" in CHATS
    and "static let previewFontSize: CGFloat = 14" in NATIVE,
    "all built-in conversation previews must use the shared 14pt token",
)
require(
    NATIVE.count("private let rowLeading = NativeChatRowMetrics.rowLeading") == 1
    and NATIVE.count("private let rowTrailing = NativeChatRowMetrics.rowTrailing") == 1
    and NATIVE.count("private let avatarGap = NativeChatRowMetrics.avatarGap") == 1
    and NATIVE.count(
        "private let dividerLeading = NativeChatRowMetrics.dividerLeading"
    ) == 1,
    "native conversation rows must retain the locked skeleton",
)
require(
    "tileContainer.layer.borderWidth = 0" in NATIVE
    and "tileContainer.layer.borderWidth = 0.65" not in NATIVE
    and "layer.shadowOpacity = 0" in NATIVE
    and "layer.shadowOpacity = 0.10" not in NATIVE
    and "UIColor(hex: 0xD1D7DB)" in NATIVE
    and "UIColor(hex: 0x3B4A54)" in NATIVE
    and "layer.shadowPath = UIBezierPath(ovalIn: bounds).cgPath" not in NATIVE,
    "conversation avatars must sit flat on WhatsApp's clean grid without "
    "an optical rim, border or contact shadow",
)

print("conversation-row-skeleton: passed")
