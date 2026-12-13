#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DESIGN = (ROOT / "Sources" / "XDesign.swift").read_text(encoding="utf-8")
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
PLUS = (ROOT / "Sources" / "NativePlusPanel.swift").read_text(encoding="utf-8")
TAB = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
ROW_LIST = (ROOT / "Sources" / "NativeChatList.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("native press feedback verification failed: " + message)


require(
    ".opacity(pressed ? 0.72 : 1)" in DESIGN
    and ".scaleEffect(pressed && !reduceMotion ? scale : 1)" in DESIGN
    and ".interactiveSpring(" in DESIGN
    and "dampingFraction: 0.86" in DESIGN,
    "shared press feedback must use a restrained Messages-style spring",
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
    "SystemHaptics.soft()" in CHAT
    and "SystemHaptics.medium()" in BUBBLE
    and "let animateSendInsert = isAppend" in NATIVE
    and "!UIAccessibility.isReduceMotionEnabled" in NATIVE
    and "String(describing: $0) == tail" in NATIVE
    and "animatingDifferences: animated || animateSendInsert" in NATIVE
    and "animateOutgoingArrival" not in BUBBLE,
    "outgoing feedback must use native collection insertion and system haptics "
    "instead of a custom bubble animation",
)
require(
    "DragGesture(minimumDistance: 18)" in TAB
    and "let next = dx < 0 ? selection + 1 : selection - 1" in TAB
    and "guard (0..<titles.count).contains(next)" in TAB
    and "abs(dx) > abs(dy) * 1.25" in TAB,
    "the bottom dock must switch adjacent tabs by horizontal swipe without "
    "wrapping at either edge",
)
require(
    "override func setHighlighted(_ highlighted: Bool, animated: Bool)" in ROW
    and "self.pressSurface.alpha = highlighted ? 1 : 0" in ROW
    and "CGAffineTransform(scaleX: 0.997, y: 0.994)" in ROW
    and "CGAffineTransform(scaleX: 0.975, y: 0.975)" in ROW
    and "UIAccessibility.isReduceMotionEnabled" in ROW
    and "UISelectionFeedbackGenerator().selectionChanged()" in ROW_LIST,
    "conversation rows need immediate native dimming, restrained content "
    "compression, reduced-motion support and selection haptics",
)

print("native-press-feedback: passed")
