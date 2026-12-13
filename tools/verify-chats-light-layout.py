#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("light chat layout verification failed: " + message)


require(
    "private var chatsHeaderVerticalOffset: CGFloat {\n"
    "        chatsIsDark ? -13 : 0" in CHATS
    and "private var chatsSearchVerticalOffset: CGFloat {\n"
    "        chatsIsDark ? -6 : 0" in CHATS
    and "private var chatsSearchHorizontalInset: CGFloat {\n"
    "        chatsIsDark ? 12 : 8" in CHATS
    and ".offset(y: chatsHeaderVerticalOffset)" in CHATS
    and ".offset(y: chatsSearchVerticalOffset)" in CHATS,
    "light chat chrome must use WeChat's non-overlapping 44pt title and "
    "36pt search geometry while dark keeps its existing offsets",
)
require(
    "chatsIsDark\n            ? chatsPageFill\n"
    "            : Color(uiColor: .systemBackground)" in CHATS
    and "chatsIsDark ? Color(hex: 0x303033) : Color(hex: 0xE5E5E5)" in CHATS
    and "chatsIsDark\n            ? C.chatRowBg\n"
    "            : Color(hex: 0xF7F7F7)" in CHATS
    and "UIColor.systemBackground" in CHATS
    and "UIColor(hex: 0xE5E5E5)" in CHATS,
    "light chat surfaces must use a white list, WeChat search grey and a "
    "quiet #E5E5E5 separator",
)
require(
    "static let ink = Color.dyn(0x191919, 0xF2F2F4)" in CHATS
    and "static let previewInk = Color.dyn(0x999999, 0x9C9CA1)" in CHATS
    and "static let timeInk = Color.dyn(0xB2B2B2, 0x4D4D50)" in CHATS
    and "NativeChatRowMetrics.titleBaseline" in ROW
    and "NativeChatRowMetrics.previewBaseline" in ROW
    and "private let dividerLeading: CGFloat = 76" in ROW,
    "light conversation typography must keep WeChat's three-level hierarchy "
    "on the 76pt divider grid",
)
require(
    "private let surfaceDepth = CAGradientLayer()" in ROW
    and "surfaceDepth.locations = [0, 0.09, 0.90, 1]" in ROW
    and "UIColor.white.withAlphaComponent(0.14).cgColor" in ROW
    and "layer.shadowOpacity = dark ? 0.28 : 0.11" in ROW
    and "Color.white.opacity(0.82)" in CHATS
    and "radius: chatsIsDark ? 0 : 2.4" in CHATS,
    "WeChat-like depth must come from native row light falloff, avatar "
    "contact shadow and a gently lifted search field",
)
require(
    "python3 tools/verify-chats-light-layout.py" in WORKFLOW,
    "light chat layout regression must stay in the iOS build gate",
)

print("chats-light-layout: passed")
