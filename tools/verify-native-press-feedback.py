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
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")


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
    and "func playOutgoingArrivalBounce()" in BUBBLE
    and "usingSpringWithDamping: 0.66" in BUBBLE
    and "cell.playOutgoingArrivalBounce()" in NATIVE,
    "outgoing feedback must combine native collection insertion with one "
    "spring rebound on the newly sent bubble",
)
require(
    "struct TabBarTouchLayer: UIViewRepresentable" in MAIN
    and "UIPanGestureRecognizer" in MAIN
    and "abs(translation.x) >= 18" in MAIN
    and "abs(translation.x) > abs(translation.y) * 1.25" in MAIN
    and "TabBarTouchLayer(" in TAB
    and "slideTarget = dockIndex(at: x, width: width)" in TAB
    and "let target = dockIndex(at: x, width: width)" in TAB
    and "guard target != selection else { return }" in TAB
    and "return min(count - 1, max(0, Int(normalized * CGFloat(count))))"
    in TAB
    and "DragGesture(minimumDistance: 18)" not in TAB,
    "the bottom dock must switch adjacent tabs by horizontal swipe without "
    "wrapping at either edge through the native touch layer",
)

print("native-press-feedback: passed")
