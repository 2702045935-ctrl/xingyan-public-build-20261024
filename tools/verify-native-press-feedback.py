#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DESIGN = (ROOT / "Sources" / "XDesign.swift").read_text(encoding="utf-8")
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
PLUS = (ROOT / "Sources" / "NativePlusPanel.swift").read_text(encoding="utf-8")
TAB = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("native press feedback verification failed: " + message)


require(
    ".opacity(pressed ? 0.72 : 1)" in DESIGN
    and ".easeOut(\n            duration: pressed ? XDesign.Motion.press : 0.16\n        )"
    in DESIGN
    and ".scaleEffect(" not in DESIGN[
        DESIGN.index("private struct XPressFeedbackModifier"):
        DESIGN.index("extension View", DESIGN.index("private struct XPressFeedbackModifier"))
    ],
    "shared press feedback must use the header's dimming curve without scale",
)
require(
    ".buttonStyle(.plain)" not in CHAT
    and ".buttonStyle(.plain)" not in CHATS
    and ".buttonStyle(.plain)" not in PANELS
    and CHAT.count(".buttonStyle(XDesignPressStyle())") >= 30
    and CHATS.count(".buttonStyle(XDesignPressStyle())") >= 15
    and PANELS.count(".buttonStyle(XDesignPressStyle())") >= 15,
    "chat controls must share the same visible press response",
)
require(
    "self.box.transform = .identity" in PLUS
    and "self.box.alpha = self.isHighlighted ? 0.72 : 1" in PLUS
    and "CGAffineTransform(scaleX: 0.94, y: 0.94)" not in PLUS,
    "native plus tiles must dim rather than scale",
)
require(
    "DragGesture(minimumDistance: 18)" in TAB
    and "let next = dx < 0 ? selection + 1 : selection - 1" in TAB
    and "guard (0..<titles.count).contains(next)" in TAB
    and "abs(dx) > abs(dy) * 1.25" in TAB,
    "the bottom dock must switch adjacent tabs by horizontal swipe without "
    "wrapping at either edge",
)

print("native-press-feedback: passed")
