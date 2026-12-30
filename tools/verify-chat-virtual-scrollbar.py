#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeStaticList.swift").read_text(encoding="utf-8")
TIMELINE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)
CHAT_LIST = (ROOT / "Sources" / "NativeChatList.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat-native-scrollbar verification failed: " + message)


require(
    "virtualHistoryPosition" not in CHAT
    and "nativeHistoryPosition" not in CHAT
    and "collection.showsVerticalScrollIndicator = true" in NATIVE
    and "collection.isDirectionalLockEnabled = true" in NATIVE,
    "shared static collections must keep their native scroll indicator",
)
require(
    CHAT_LIST.count("private func updateBouncePolicy") == 1
    and NATIVE.count("private func updateBouncePolicy") == 1
    and "scrollRange >= scrollView.bounds.height" in CHAT_LIST
    and "scrollRange >= scrollView.bounds.height" in NATIVE
    and "table.alwaysBounceVertical = false" in CHAT_LIST
    and "collection.alwaysBounceVertical = false" in NATIVE,
    "short and partial second screens must not enter elastic edge bounce",
)
require(
    "collection.showsVerticalScrollIndicator = false" in TIMELINE
    and "func attachScrollIndicator(to scroll: UIScrollView, dark: Bool)" in TIMELINE
    and "private func updateScrollIndicator(in scrollView: UIScrollView," in TIMELINE
    and "updateScrollIndicator(in: scrollView, reveal: active)" in TIMELINE
    and "scrollIndicator?.fadeOut()" in TIMELINE
    and "scrollView.flashScrollIndicators()" not in TIMELINE
    and "NativeChatScrollIndicatorView()" in TIMELINE,
    "the message timeline must replace the coarse system indicator with the "
    "same custom Xingyan capsule in both appearances",
)
require(
    "final class NativeChatScrollIndicatorView: UIView, UIGestureRecognizerDelegate"
    in CHAT_LIST
    and "? UIColor(hex: 0x151517)" in CHAT_LIST
    and ": UIColor.black.withAlphaComponent(0.28)" in CHAT_LIST
    and "UILongPressGestureRecognizer(" in CHAT_LIST
    and "private func setExpanded(_ value: Bool)" in CHAT_LIST
    and "private var thumbFrame: CGRect" in CHAT_LIST
    and "override func point(" in CHAT_LIST,
    "the shared dark scrollbar must follow the #151517 canvas while light "
    "stays unchanged, and a long press must widen the capsule",
)

print("chat-native-scrollbar: passed")
