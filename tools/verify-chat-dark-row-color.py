#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat dark row color verification failed: " + message)


require(
    'static var chatRowBg   : Color { UIConfig.fixedDark("chatRowBg", 0xFAFBF9, 0x191919) }'
    in CORE,
    "dark conversation rows must use the fixed #191919 surface",
)
require(
    "? Color(hex: 0x0D0D0F)" in CHATS
    and "? Color(hex: 0x242426)" in CHATS,
    "conversation canvas, row and search controls need distinct dark layers",
)

print("chat-dark-row-color: passed")
