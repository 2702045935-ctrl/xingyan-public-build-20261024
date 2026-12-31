#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
TAB = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
GROUP = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
RAIL = (ROOT / "Sources" / "DeviceAdaptiveNavigation.swift").read_text(
    encoding="utf-8"
)
NATIVE_TAB = (ROOT / "Sources" / "NativeTabBar.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("ultra-bright unread verification failed: " + message)


require(
    "static let ui = UIColor.systemBlue" in CORE
    and "static let uiTop = ui" in CORE
    and "static let uiDepth = ui" in CORE,
    "unread badges must use one adaptive system notification blue like iMessage",
)
require(
    "static var gradient: LinearGradient" in CORE
    and "Capsule().fill(ChatNotificationVisual.gradient)" in CORE
    and "colors: [color]" in CORE
    and ".fill(ChatNotificationVisual.color)" in CORE
    and ".shadow(\n                color: .black.opacity(0.12)" not in CORE,
    "SwiftUI unread badges and dots must stay flat, rimmed system blue "
    "without gradient, gloss or shadow",
)
require(
    "ChatNotificationVisual.uiTop.cgColor" in ROW
    and "ChatNotificationVisual.uiDepth.cgColor" in ROW,
    "native conversation badges must use the bright three-stop gradient",
)
require(
    CHATS.count("ChatNotificationVisual.gradient") >= 2
    and "background(Capsule().fill(C.red))" not in CHATS,
    "conversation and header unread badges must not fall back to red",
)
require(
    "ChatNotificationVisual.gradient" in TAB
    and "ChatNotificationVisual.color" in TAB,
    "the tab bar must share the same flat iMessage blue unread treatment",
)
require(
    "ChatNotificationVisual.gradient" in GROUP,
    "group notification badges must use the global unread treatment",
)
require(
    "static let iconBadgeOffsetX: CGFloat = 6" in CORE
    and "static let iconBadgeOffsetY: CGFloat = -4" in CORE
    and "static let dot: CGFloat = 11" in CORE
    and "size: ChatBadgeMetrics.dot" in CHATS
    and "unreadDot.layer.cornerRadius = ChatBadgeMetrics.dot / 2" in ROW
    and NATIVE_TAB.count("ChatBadgeMetrics.iconBadgeOffsetX") >= 2
    and NATIVE_TAB.count("ChatBadgeMetrics.iconBadgeOffsetY") >= 2
    and RAIL.count("ChatBadgeMetrics.iconBadgeOffsetX") >= 2
    and RAIL.count("ChatBadgeMetrics.iconBadgeOffsetY") >= 2
    and TAB.count("ChatBadgeMetrics.iconBadgeOffsetX") >= 3
    and TAB.count("ChatBadgeMetrics.iconBadgeOffsetY") >= 3
    and "XingyanTabCountBadge(count: badge)" in TAB
    and "Text(UnreadBadgeText.value(badge))" in NATIVE_TAB
    and "Text(unreadChats > 99 ? \"99+\" : \"\\(unreadChats)\")" in RAIL
    and 'Image(systemName: "sparkle")' not in TAB[
        TAB.index("private struct XingyanWorldBadge"):
        TAB.index("private struct SystemTabDotBadge")
    ],
    "every tab and rail badge must share one anchored top-right position; "
    "only the conversations slot keeps the numeric unread total while every "
    "other notification remains one identical system-blue dot",
)

print("ultra-bright-unread: passed")
