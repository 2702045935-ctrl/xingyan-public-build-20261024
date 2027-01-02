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
    and ".easeOut(duration: 0.06)" in DESIGN
    and "dampingFraction: 0.64" in DESIGN
    and ".offset(y: pressed && !reduceMotion ? 0.45 : 0)" in DESIGN,
    "shared press feedback must compress immediately and release with one "
    "interruptible Messages-style spring",
)
require(
    ".buttonStyle(.plain)" not in CHAT
    and ".buttonStyle(.plain)" not in CHATS
    and ".buttonStyle(.plain)" not in PANELS
    and CHAT.count(".buttonStyle(XDesignPressStyle())")
        + CHAT.count("NativeGlassActionButton(")
        + CHAT.count("ChatHeaderButtonStyle(") >= 30
    and CHATS.count(".buttonStyle(XDesignPressStyle())") >= 15
    and PANELS.count(".buttonStyle(XDesignPressStyle())") >= 15,
    "chat controls must share the same visible press response",
)
require(
    "self.transform = self.isHighlighted" in PLUS
    and "CGAffineTransform(scaleX: 0.93, y: 0.93)" in PLUS
    and "self.alpha = self.isHighlighted ? 0.72 : 1" in PLUS
    and "UIViewPropertyAnimator.runningPropertyAnimator(" in PLUS,
    "native plus tiles must use one restrained system dim-and-shrink press response",
)
require(
    "SystemHaptics.soft()" in CHAT
    and "SystemHaptics.medium()" in BUBBLE
    and "String(describing: $0) == tail" in NATIVE
    and "animatingDifferences: animated && !isAppend" in NATIVE
    and "func playOutgoingOrbitArrival()" in BUBBLE
    and "!UIAccessibility.isReduceMotionEnabled" in BUBBLE
    and "bubbleView.alpha = 1" in BUBBLE
    and "bubbleView.alpha = 0" not in BUBBLE
    and "usingSpringWithDamping: 0.80" in BUBBLE
    and 'forKey: "chat.send.orbit.sheen"' in BUBBLE
    and 'forKey: "chat.send.orbit.star"' in BUBBLE
    and 'forKey: "chat.send.orbit.star.glint"' in BUBBLE
    and "orbitSparkPath(" in BUBBLE
    and "clearOutgoingArrivalEffect()" in BUBBLE
    and "cell.playOutgoingOrbitArrival()" in NATIVE,
    "outgoing feedback must keep one signature transform/sheen/star arrival "
    "without fading the bubble or its text from transparent",
)
require(
    "struct TabBarTouchLayer: UIViewRepresentable" in MAIN
    and "UIPanGestureRecognizer" in MAIN
    and "abs(translation.x) >= 18" in MAIN
    and "abs(translation.x) > abs(translation.y) * 1.25" in MAIN
    and "TabBarTouchLayer(" in TAB
    and "slideTarget = target" in TAB
    and "let target = dockIndex(at: x, width: width)" in TAB
    and "endDockPress()" in TAB
    and "return min(count - 1, max(0, Int(normalized * CGFloat(count))))"
    in TAB
    and "DragGesture(minimumDistance: 18)" not in TAB,
    "the bottom dock must switch adjacent tabs by horizontal swipe without "
    "wrapping at either edge through the native touch layer",
)
require(
    "func handleQuickPress" in MAIN
    and "quickPress.minimumPressDuration = 0" in MAIN
    and "onPressBegan: { x in" in TAB
    and "@State private var pressedTabIndex: Int?" in TAB
    and "x: pressed ? 0.91 : 1" in TAB
    and "y: pressed ? 0.84 : 1" in TAB
    and "anchor: .bottom" in TAB
    and "dampingFraction: 0.47" in TAB,
    "each dock button must shrink immediately on touch-down and rebound "
    "with one per-button jelly spring while preserving horizontal swipe",
)

print("native-press-feedback: passed")
