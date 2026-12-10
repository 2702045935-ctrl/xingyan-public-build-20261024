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
    and "rowLeading: CGFloat = 16" in CHATS
    and "trailing: CGFloat = 15.5" in CHATS
    and "avatarSize: CGFloat = 48" in CHATS
    and "avatarGap: CGFloat = 12" in CHATS
    and "dividerLeading: CGFloat = 77" in CHATS,
    "SwiftUI and native built-in rows must share one horizontal skeleton",
)
require(
    CHATS.count("systemTextFont(ChatListVisual.previewFontSize") == 4
    and "static let previewFontSize: CGFloat = 14" in CHATS,
    "all built-in conversation previews must use the native 14pt token",
)
require(
    NATIVE.count("private let rowLeading: CGFloat = 16") == 1
    and NATIVE.count("private let rowTrailing: CGFloat = 15.5") == 1
    and NATIVE.count("private let avatarGap: CGFloat = 12") == 1
    and NATIVE.count("private let dividerLeading: CGFloat = 77") == 1,
    "native conversation rows must retain the locked skeleton",
)
require(
    "tileContainer.layer.borderWidth = 0.5" in NATIVE
    and "UIColor.white.withAlphaComponent(0.10)" in NATIVE
    and "layer.shadowOpacity = 0.13" in NATIVE
    and "layer.shadowPath = UIBezierPath(ovalIn: bounds).cgPath" in NATIVE,
    "avatar imagery needs a restrained rim and contact shadow",
)

print("conversation-row-skeleton: passed")
