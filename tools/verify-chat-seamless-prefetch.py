#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)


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
    "case older" not in CHAT[
        CHAT.index("private enum NativeGroupItemKind"):
        CHAT.index("private struct NativeGroupItem")
    ]
    and "native-older" not in CHAT
    and 'Tr("正在加载更早消息…")' not in CHAT,
    "history prefetch must never insert a loading row into the message stream",
)
require(
    "onApproachingStart: { autoLoadOlder() }" in CHAT
    and "onApproachingEnd: { autoLoadNewer() }" in CHAT
    and "NativeChatTimeline(" in CHAT
    and "NativeStaticList(" not in CHAT
    and "collection.prefetchDataSource = context.coordinator" in NATIVE
    and "prefetchItemsAt indexPaths" in NATIVE
    and "olderAwaitingApply" in NATIVE
    and "olderRunwayPending" in NATIVE
    and "desiredPageSize: Int = 120" in NATIVE
    and "prefetchRows: Int = 40" in NATIVE
    and "if let first = indexPaths.map(\\.item).min()," in NATIVE
    and "first <= parent.prefetchRows" in NATIVE
    and "if active { requestOlderIfNearStart() }" in NATIVE
    and "last >= max(0, order.count - 25)" in NATIVE
    and "top < max(2_400, scrollView.bounds.height * 4)" not in NATIVE
    and "if indexPath.item <= 24" not in NATIVE
    and ".onAppear { autoLoadOlder() }" not in CHAT
    and "messages.prefix(24).contains" not in CHAT,
    "chat must use UICollectionView prefetch as the only page trigger",
)
require(
    "for indexPath in indexPaths" in NATIVE
    and "_ = rowHeight(for: item, width: width)" in NATIVE
    and "private func preheatChatRows(firstID: String, lastID: String)" in CHAT
    and "preheatChatRows(firstID: firstID, lastID: lastID)" in CHAT
    and "let rawFirst = visibleMessageIndex(for: firstID) ?? 0" in CHAT
    and "let rawLast = visibleMessageIndex(for: lastID) ?? messages.count - 1"
    in CHAT
    and "let lower = max(0, first - 20)" in CHAT
    and "let upper = min(messages.count - 1, last + 20)" in CHAT
    and "for message in messages[lower...upper]" in CHAT
    and "ImageStore.shared.prefetchImage(path, maxSide: 520)" in CHAT
    and "private func prewarmVisibleRunway(_ collection: UICollectionView)" in NATIVE
    and "let lower = max(0, first - 20)" in NATIVE
    and "let upper = min(order.count - 1, last + 20)" in NATIVE
    and "self.prewarmVisibleRunway(collection)" in NATIVE,
    "prefetching must warm viewport-adjacent media from the indexed message "
    "window without rebuilding the full row list or owning history paging",
)
require(
    "olderFinishedHandler" in NATIVE
    and "newerFinishedHandler" in NATIVE
    and "func finishOlderPageRequest(consumed: Int = 0)" in NATIVE
    and "func finishNewerPageRequest(consumed: Int = 0)" in NATIVE
    and "nativeMessageController.finishOlderPageRequest(" in CHAT
    and "nativeMessageController.finishNewerPageRequest(" in CHAT
    and "collection?.collectionViewLayout.invalidateLayout()" in NATIVE,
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
    "private let chatHistoryPageSize = 120" in CHAT
    and "chatRoamSegmentSize" not in CHAT
    and "private let initialMessageWindow = 120" in CHAT
    and "MessageStressFixture.isStressChat(chat.id) ? 1_200 : 600" in CHAT
    and CHAT.count("limit: chatHistoryPageSize") >= 3
    and "before: seq" in CHAT
    and "let maxPages" not in CHAT,
    "initial cache and every history request must consume one identical page",
)
require(
    "let oldAnchor = anchor()" in NATIVE
    and "attrs.frame.minY - anchor.1" in NATIVE
    and "clearPendingPrepend()" in NATIVE,
    "native prepend must restore the visible row before the next frame",
)
require(
    "ChatScrollHandle.shared.prepareForPrepend()" in CHAT
    and "_ = ChatScrollHandle.shared.compensatePendingPrepend()" in NATIVE,
    "B2611191645 history prepends must use the original atomic compensation path",
)

print("chat-seamless-prefetch: passed")
