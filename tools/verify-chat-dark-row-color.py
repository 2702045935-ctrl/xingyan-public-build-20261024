#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")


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
    "chatsIsDark\n            ? C.chatRowBg" in CHATS,
    "the dark conversation canvas must share the row background",
)
require(
    "chatsIsDark ? Color(hex: 0x303033)" in CHATS
    and "? UIColor(hex: 0x303033)" in CHATS,
    "dark conversation rows need a visible native divider",
)

print("chat-dark-row-color: passed")
