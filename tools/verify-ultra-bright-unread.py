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
    "static let ui = UIColor.dyn(0x007AFF, 0x0A84FF)" in CORE
    and "static let uiTop = UIColor.dyn(0x36A5FF, 0x5AC8FF)" in CORE
    and "static let uiDepth = UIColor.dyn(0x0062C8, 0x0071E3)" in CORE,
    "unread badges must use the layered iOS blue family",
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
    CHATS.count("ChatNotificationVisual.gradient") >= 2
    and "background(Capsule().fill(C.red))" not in CHATS,
    "conversation and header unread badges must not fall back to red",
)
require(
    "ChatNotificationVisual.gradient" in TAB
    and "ChatNotificationVisual.color" in TAB,
    "the tab bar must share the same iOS blue unread treatment",
)
require(
    "ChatNotificationVisual.gradient" in GROUP,
    "group notification badges must use the global unread treatment",
)

print("ultra-bright-unread: passed")
