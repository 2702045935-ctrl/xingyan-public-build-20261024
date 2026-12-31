#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(
            "light luminous paper verification failed: " + message
        )


require(
    'UIConfig.fixedDark("luminousCanvas", 0xF8F8FA, 0x191919)' in CORE
    and 'UIConfig.fixedDark("pageBg", 0xF8F8FA, 0x191919)' in CORE
    and 'UIConfig.fixedDark("cardBg", 0xFFFFFF, 0x1C1C1E)' in CORE
    and 'UIConfig.fixedDark("chatsRowBg", 0xFFFFFF, 0x191919)' in CORE
    and "? C.chatRowBg\n            : C.luminousCanvas" in CORE,
    "the light app canvas must be cool luminous near-white while cards and "
    "conversation rows stay pure white",
)
require(
    "Color(hex: 0xF7F7FB),\n"
    "                    Color(hex: 0xFBFBFD),\n"
    "                    chatsRowFill" in CHATS
    and "Color(hex: 0xF4F2FF)" not in CHATS
    and "Color(hex: 0xFAF9FF)" not in CHATS
    and "chatsIsDark\n                ? [\n"
        "                    Color(hex: 0x101012)" in CHATS,
    "the light conversation chrome must remove the old lilac-grey cast "
    "without changing the #101012 dark hierarchy",
)
require(
    "python3 tools/verify-light-luminous-paper.py" in WORKFLOW,
    "the clean luminous-white regression must stay in the iOS gate",
)

print("light-luminous-paper: passed")
