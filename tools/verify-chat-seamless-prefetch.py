#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeStaticList.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat seamless prefetch verification failed: " + message)


require(
    "private var olderPrefetch: [Message]" in CHAT
    and "private func scheduleOlderPrefetch(" in CHAT
    and "private func takeOlderPrefetch()" in CHAT
    and "private var newerPrefetch: [Message]" in CHAT
    and "private func scheduleNewerPrefetch(" in CHAT
    and "private func takeNewerPrefetch()" in CHAT,
    "older and newer history must each keep one prefetched page runway",
)
require(
    "if olderPrefetch.isEmpty, let pending = olderPrefetchTask" in CHAT
    and "await pending.value" in CHAT,
    "foreground paging must reuse an in-flight prefetch instead of waiting twice",
)
require(
    "onApproachingStart: { autoLoadOlder() }" in CHAT
    and "onApproachingEnd: { autoLoadNewer() }" in CHAT
    and "collection.prefetchDataSource = context.coordinator" in NATIVE
    and "prefetchItemsAt indexPaths" in NATIVE
    and "top < max(2_400, scrollView.bounds.height * 4)" in NATIVE
    and "indexPath.item <= 24" in NATIVE
    and "indexPath.item >= max(0, order.count - 25)" in NATIVE,
    "chat must use native prefetch, display and distance triggers in both directions",
)
require(
    "olderPageRequestFinishedHandler" in NATIVE
    and "newerPageRequestFinishedHandler" in NATIVE
    and "func finishOlderPageRequest()" in NATIVE
    and "func finishNewerPageRequest()" in NATIVE
    and "nativeMessageController.finishOlderPageRequest()" in CHAT
    and "nativeMessageController.finishNewerPageRequest()" in CHAT,
    "prefetch request latches must clear when accepted work finishes or is rejected",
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
    and "let target = chatHistoryPageSize" in CHAT
    and "let canContinue = explicitMore ?? hasOlder" in CHAT
    and "guard canContinue, olderPrefetch.isEmpty, olderPrefetchTask == nil" in CHAT
    and "olderPrefetch = visibleMessages(page.messages)" in CHAT
    and "before: seq" in CHAT
    and "let maxPages" not in CHAT,
    "chat prefetch must keep exactly one automatic page in the runway",
)
require(
    "scheduleOlderPrefetch(before: nextCursor" in CHAT
    and "knownIds: Set(bounded.map(\\.id))" in CHAT
    and "continues: more" in CHAT,
    "each consumed history page must enqueue exactly one fresh prefetch page",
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
