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
    'static var chatRowBg   : Color { UIConfig.fixedDark("chatRowBg", 0xFFFFFF, 0x191919) }'
    in CORE,
    "dark conversation rows must use the fixed #191919 surface",
)
require(
    "chatsIsDark ? Color(hex: 0x101012) : C.chatsRowBg" in CHATS
    and "chatsIsDark\n            ? Color(hex: 0x101012)" in CHATS
    and "isDark\n            ? UIColor(hex: 0x101012)" in CHATS
    and "chatsIsDark\n            ? Color(hex: 0x101012)" in CHATS,
    "iOS 27 messages must unify dark conversation chrome, rows and search "
    "on #101012",
)
require(
    "AppCanvas.isDark(appearance: app.appearance, scheme: scheme)" in CHATS
    and "private var chatsPageFill: Color {\n"
        "        if let occasion = festivalOccasion {\n"
        "            return occasion.theme.canvas(dark: chatsIsDark)\n"
        "        }\n"
        "        return chatsIsDark\n"
        "            ? Color(hex: 0x101012)" in CHATS,
    "the conversation canvas must unify on #101012 in standard dark mode "
    "while following the active winter night festival canvas",
)
require(
    "enum AppCanvas" in CORE
    and "? C.chatRowBg\n            : C.luminousCanvas" in CORE
    and "AppCanvas.color(appearance: app.appearance, scheme: scheme)" in CHATS
    and "usesDarkContacts ? Color(hex: 0x101012) : C.chatsRowBg" in CONTACTS,
    "chats and contacts must share the #101012 dark row surface while "
    "contacts keep the clean white iOS canvas in light mode",
)
require(
    "chatsIsDark ? Color(hex: 0x242427)" in CHATS
    and "? UIColor(hex: 0x242427)" in CHATS,
    "dark conversation rows need the restrained iOS 27 hairline divider",
)

print("chat-dark-row-color: passed")
