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
    "chatsIsDark ? Color(hex: 0x17181D) : chatsTopFill" in CHATS
    and "private var chatsRowFill: Color {\n        chatsIsDark\n            ? Color(hex: 0x151517)\n            : ChatListVisual.whatsAppWhiteRow" in CHATS
    and "isDark\n            ? UIColor(hex: 0x151517)" in CHATS,
    "dark chrome uses deeper lunar charcoal while rows remain #151517",
)
require(
    "AppCanvas.isDark(appearance: app.appearance, scheme: scheme)" in CHATS
    and "private var chatsPageFill: Color {\n        if chatsIsDark {\n            return Color(hex: 0x151517)"
    in CHATS
    and "return ChatListVisual.whatsAppWhiteCanvas" in CHATS,
    "the conversation canvas must keep #151517 dark and light "
    "on the WhatsApp pure-white raised surface",
)
require(
    "enum AppCanvas" in CORE
    and "? C.chatRowBg\n            : C.luminousCanvas" in CORE
    and "AppCanvas.isDark(appearance: app.appearance, scheme: scheme)" in CHATS
    and "AppCanvas.color(appearance: app.appearance, scheme: scheme)" in CONTACTS,
    "conversation dark rows use #151517 while contacts keep the shared app canvas",
)
require(
    "chatsIsDark ? Color(hex: 0x303033)" in CHATS
    and "? UIColor(hex: 0x32343A)" in CHATS,
    "dark conversation rows need a visible native divider",
)

print("chat-dark-row-color: passed")
