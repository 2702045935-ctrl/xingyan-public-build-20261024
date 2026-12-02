#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeStaticList.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat bottom-anchored layout verification failed: " + message)


require(
    "items: nativeChatFeedItems" in CHAT
    and "bottomAligned: true" in CHAT
    and "Array(nativeGroupItems.reversed())" in CHAT,
    "chat must pass newest-first items into the bottom-aligned native list",
)
require(
    "NativeBottomAlignedVerticalLayout" in NATIVE
    and "bottomAligned: Bool = false" in NATIVE
    and "layout = NativeBottomAlignedVerticalLayout()" in NATIVE,
    "the bottom-aligned layout must be opt-in and leave shared lists unchanged",
)
require(
    "var cursor = contentHeight" in NATIVE
    and "cursor -= itemHeight" in NATIVE
    and "height: itemHeight" in NATIVE,
    "item zero must occupy the bottom edge while later rows grow upward",
)
require(
    "collection.transform" not in NATIVE
    and "cell.transform" not in NATIVE
    and "CGAffineTransform(scaleX: 1, y: -1)" not in NATIVE,
    "chat rows must never be produced by rotating the collection or its cells",
)
require(
    "bottomHistoryAnchor" in NATIVE
    and "bottomAligned && (isPureAppend || isSlidingWindow)" in NATIVE
    and "let removedIDs = oldIDSet.subtracting(nextIDSet)" in NATIVE
    and "let insertedIDs = nextIDSet.subtracting(oldIDSet)" in NATIVE
    and "(bottomAligned || order.first != nextOrder.first)" in NATIVE
    and "ChatScrollHandle.shared.clearPendingPrepend()" in NATIVE,
    "history window replacement must not depend on fixed sentinel rows",
)
require(
    "let olderNear = bottomAligned" in NATIVE
    and "$0 >= max(0, order.count - olderPrefetchRows - 1)" in NATIVE
    and "let newerNear = bottomAligned" in NATIVE
    and "$0 <= 25" in NATIVE,
    "prefetch must follow the visual top and bottom after reversing item indexes",
)
require(
    "python3 tools/verify-chat-bottom-anchored-layout.py" in WORKFLOW,
    "the bottom-anchored chat regression must run in the iOS build gate",
)

print("chat-bottom-anchored-layout: passed")
