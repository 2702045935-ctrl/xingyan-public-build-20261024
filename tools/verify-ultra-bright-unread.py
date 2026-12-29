#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
TAB = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
GROUP = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("ultra-bright unread verification failed: " + message)


require(
    "static let ui = UIColor(hex: 0xFF3B30)" in CORE
    and "static let uiTop = UIColor(hex: 0xFF625A)" in CORE
    and "static let uiDepth = UIColor(hex: 0xC72820)" in CORE,
    "unread badges must use the layered system-red family",
)
require(
    "static var gradient: LinearGradient" in CORE
    and "Capsule().fill(ChatNotificationVisual.gradient)" in CORE
    and "RadialGradient(" in CORE,
    "SwiftUI unread badges and dots must carry the same glossy highlight",
)
require(
    "ChatNotificationVisual.uiTop.cgColor" in ROW
    and "ChatNotificationVisual.uiDepth.cgColor" in ROW,
    "native conversation badges must use the bright three-stop gradient",
)
require(
    "private struct ConversationUnreadDot" in CHATS
    and "Color(uiColor: .systemBlue)" in CHATS
    and CHATS.count("ChatNotificationVisual.gradient") >= 1
    and "background(Capsule().fill(C.red))" not in CHATS,
    "conversation rows must use the authentic iMessage system-blue dot while "
    "remaining numeric filter badges keep the high-brightness notification red",
)
require(
    "ChatNotificationVisual.uiTop" in TAB
    and "ChatNotificationVisual.uiDepth" in TAB,
    "the tab bar must share the same high-brightness unread color",
)
require(
    "ChatNotificationVisual.gradient" in GROUP,
    "group notification badges must use the global unread treatment",
)

print("ultra-bright-unread: passed")
