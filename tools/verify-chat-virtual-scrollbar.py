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
    "chat must use the native collection scroll indicator without a custom thumb",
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
    "collection.indicatorStyle = dark == true ? .white : .black" in TIMELINE
    and "scrollView.flashScrollIndicators()" in TIMELINE
    and "lastScrollState != true" in TIMELINE,
    "the chat scrollbar must be theme-visible and flash while the list is moving",
)

print("chat-native-scrollbar: passed")
