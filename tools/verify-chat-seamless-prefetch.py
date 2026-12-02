#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeStaticList.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat seamless prefetch verification failed: " + message)


require(
    "olderPrefetch" not in CHAT
    and "newerPrefetch" not in CHAT
    and "scheduleOlderPrefetch(" not in CHAT
    and "scheduleNewerPrefetch(" not in CHAT,
    "the chat layer must not maintain a second custom prefetch runway",
)
require(
    "onApproachingStart: { autoLoadOlder() }" in CHAT
    and "onApproachingEnd: { autoLoadNewer() }" in CHAT
    and "items: nativeChatFeedItems" in CHAT
    and "reversedVertical: true" in CHAT
    and "Array(nativeGroupItems.reversed())" in CHAT
    and "collection.prefetchDataSource = context.coordinator" in NATIVE
    and "prefetchItemsAt indexPaths" in NATIVE
    and "let olderNear = reversedVertical" in NATIVE
    and "$0 >= max(0, order.count - olderPrefetchRows - 1)" in NATIVE
    and "private let olderPrefetchRows = 40" in NATIVE
    and "let newerNear = reversedVertical" in NATIVE
    and "$0 <= 25" in NATIVE
    and "top < max(2_400, scrollView.bounds.height * 4)" not in NATIVE
    and "if indexPath.item <= 24" not in NATIVE
    and "if active { requestOlderPageIfNearStart() }" in NATIVE
    and "func requestOlderPageIfNearStart()" in NATIVE
    and "guard consumed > 0 else {" in NATIVE
    and "self?.requestOlderPageIfNearStart()" in NATIVE
    and "private var olderPageAwaitingApply = false" in NATIVE
    and "if self.olderPageAwaitingApply" in NATIVE
    and "self.olderPageAwaitingApply = false" in NATIVE
    and "!olderPageAwaitingApply" in NATIVE
    and "collection.transform = reversedVertical" in NATIVE
    and "cell.contentView.transform = context.coordinator.reversedVertical" in NATIVE
    and "cell.contentView.transform = reversedVertical" in NATIVE
    and "if active { requestOlderPage() }" not in NATIVE
    and ".onAppear { autoLoadOlder() }" not in CHAT
    and "messages.prefix(24).contains" not in CHAT,
    "chat history must append in reverse and continue only after the page is applied",
)
require(
    "olderRequestInFlight = false\n            newerRequestInFlight = false" not in NATIVE
    and "scrollViewWillBeginDragging" in NATIVE
    and "ChatScrollHandle.shared.noteUserMotion()" in NATIVE,
    "row applications and new gestures must not release an active page request",
)
require(
    "olderPageRequestFinishedHandler" in NATIVE
    and "newerPageRequestFinishedHandler" in NATIVE
    and "func finishOlderPageRequest(consumed: Int = 0)" in NATIVE
    and "func finishNewerPageRequest(consumed: Int = 0)" in NATIVE
    and "nativeMessageController.finishOlderPageRequest(" in CHAT
    and "nativeMessageController.finishNewerPageRequest(" in CHAT
    and "collection.collectionViewLayout.invalidateLayout()" in NATIVE,
    "each consumed page must acknowledge the system and release the prefetch latch",
)
require(
    "private var oldestHistorySeq: Int" in CHAT
    and "messages.lazy.compactMap(\\.seq).first(where: { $0 > 0 })" in CHAT
    and CHAT.count("oldestHistorySeq") >= 4
    and "let seq = messages.first?.seq" not in CHAT,
    "history cursors must skip leading system rows that have no sequence",
)
require(
    "private let chatHistoryPageSize = 20" in CHAT
    and "private let initialMessageWindow = 120" in CHAT
    and "private let maxMessageWindow = 120" in CHAT
    and "limit: chatHistoryPageSize" in CHAT
    and "before: seq" in CHAT
    and "let maxPages" not in CHAT,
    "every native prefetch acknowledgement must materialize exactly twenty messages",
)
require(
    "prependAnchor =" in NATIVE
    and "attributes.frame.minY - anchor.delta" in NATIVE
    and "clearPendingPrepend()" in NATIVE,
    "native prepend must restore the visible row before the next frame",
)
require(
    "ChatScrollHandle.shared.prepareForPrepend()" in CHAT
    and "_ = ChatScrollHandle.shared.compensatePendingPrepend()" in NATIVE,
    "B2611191645 history prepends must use the original atomic compensation path",
)

print("chat-seamless-prefetch: passed")
