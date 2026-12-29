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
    "private var chatsTopFill: Color {\n        Color(uiColor: .systemBackground)" in CHATS
    and "private var chatsRowFill: Color {\n        Color(uiColor: .systemBackground)" in CHATS
    and "let rowBg = UIColor.systemBackground" in CHATS
    and "Color(uiColor: .secondarySystemFill)" in CHATS
    and "Color(uiColor: .secondaryLabel)" in CHATS,
    "iOS 27 messages must use the dynamic system background, search fill "
    "and secondary label hierarchy",
)
require(
    "AppCanvas.isDark(appearance: app.appearance, scheme: scheme)" in CHATS
    and "private var chatsPageFill: Color {\n        AppCanvas.color(" in CHATS,
    "the conversation canvas must use the shared application surface",
)
require(
    "enum AppCanvas" in CORE
    and "? C.chatRowBg\n            : C.luminousCanvas" in CORE
    and "AppCanvas.color(appearance: app.appearance, scheme: scheme)" in CHATS
    and "usesDarkContacts ? C.chatRowBg : C.chatsRowBg" in CONTACTS,
    "chats and contacts must keep the same #191919 dark row surface while "
    "contacts use the clean white iOS canvas in light mode",
)
require(
    "chatsIsDark ? Color(uiColor: .separator) : Color.clear" in CHATS
    and "dividerColor: .separator" in CHATS,
    "dark conversation rows need the native iOS separator",
)

print("chat-dark-row-color: passed")
