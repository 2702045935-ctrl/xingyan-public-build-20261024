#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat dark row color verification failed: " + message)


require(
    'static var chatRowBg   : Color { UIConfig.fixedDark("chatRowBg", 0xFAFBF9, 0x151517) }'
    in CORE,
    "dark conversation rows must use the fixed #151517 surface",
)
require(
    "chatsIsDark ? Color(hex: 0x151517) : chatsTopFill" in CHATS
    and "? Color(hex: 0x212124)" in CHATS,
    "conversation chrome, row and search controls need distinct dark layers",
)
require(
    "AppCanvas.isDark(appearance: app.appearance, scheme: scheme)" in CHATS
    and "private var chatsPageFill: Color {\n        AppCanvas.color(" in CHATS,
    "the conversation canvas must use the shared application surface",
)
require(
    "enum AppCanvas" in CORE
    and "? C.chatRowBg\n            : Color(uiColor: .systemGroupedBackground)" in CORE
    and "AppCanvas.color(appearance: app.appearance, scheme: scheme)" in CHATS
    and "AppCanvas.color(appearance: app.appearance, scheme: scheme)" in CONTACTS
    and "AppCanvas.color(appearance: app.appearance, scheme: scheme)" in DISCOVER,
    "chats, contacts and world must share one page canvas source",
)
require(
    "chatsIsDark ? Color(hex: 0x303033)" in CHATS
    and "? UIColor(hex: 0x303033)" in CHATS,
    "dark conversation rows need a visible native divider",
)

print("chat-dark-row-color: passed")
