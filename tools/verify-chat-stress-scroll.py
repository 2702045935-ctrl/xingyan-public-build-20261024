#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
LIST = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(encoding="utf-8")
FIXTURE = (ROOT / "Sources" / "MessageStressFixture.swift").read_text(encoding="utf-8")
CONFIG = (ROOT / "Sources" / "StressTestConfiguration.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat stress scroll verification failed: " + message)


require(
    "!isPrepend, !isSliding," in LIST
    and "common != order || nextSignatures != signatures" in LIST
    and "let oldAnchor = anchor()" in LIST,
    "history prepends and two-way window slides must apply with atomic anchoring",
)
require(
    "if isPrepend, !order.isEmpty" in LIST
    and "let recalc = Set(nextOrder[firstExisting..<end])" in LIST,
    "prepending must reuse unchanged row signatures and remeasure only the boundary",
)
require(
    "onApproachingStart: { autoLoadOlder() }" in CHAT
    and "prefetchItemsAt indexPaths" in LIST
    and "olderAwaitingApply" in LIST
    and "olderRunwayPending" in LIST
    and "if let first = indexPaths.map(\\.item).min()," in LIST
    and "first <= parent.prefetchRows" in LIST
    and "if active { requestOlderIfNearStart() }" in LIST
    and "top < max(2_400, scrollView.bounds.height * 4)" not in LIST,
    "group history must use UICollectionView prefetch as the only page trigger",
)
require(
    "final class NativeChatBubbleCell: UICollectionViewCell" in BUBBLE
    and "nativeCellRegistration: { collection in" in CHAT
    and "nativeCell: { [self] collection, indexPath, item in" in CHAT
    and "nativeSize: { [self] item, width in" in CHAT
    and "collection.register(" in CHAT
    and "forCellWithReuseIdentifier: NativeChatBubbleCell.reuseIdentifier" in CHAT
    and "let nativeCell: (UICollectionView, IndexPath, Item) -> UICollectionViewCell?" in LIST
    and "let nativeSize: (Item, CGFloat) -> CGSize?" in LIST,
    "plain text chat rows must render through a native virtual collection cell",
)
require(
    "private let chatHistoryPageSize = 120" in CHAT
    and "chatRoamSegmentSize" not in CHAT
    and "private let initialMessageWindow = 120" in CHAT
    and "limit: chatHistoryPageSize" in CHAT
    and "API.shared.roamMessages(" in CHAT
    and "LocalStore.cachedMessages(" in CHAT
    and "olderPrefetch" not in CHAT
    and "scheduleOlderPrefetch(" not in CHAT
    and "nativeMessageController.finishOlderPageRequest(" in CHAT,
    "group history must consume exactly one system-requested page and acknowledge it",
)
require(
    "ChatScrollHandle.shared.prepareForPrepend()" in CHAT
    and "_ = ChatScrollHandle.shared.compensatePendingPrepend()" in LIST
    and "attrs.frame.minY - anchor.1" in LIST,
    "history prepend must restore the B2611191645 anchor compensation path",
)
require(
    all(f'kind = "{kind}"' in FIXTURE for kind in (
        "image", "pat", "system", "audio", "location", "video", "redpacket",
        "images", "file", "livephoto", "miniapp", "card", "gift", "transfer",
        "music", "announce", "mall"
    )),
    "100k stress fixture must cover the real chat message-kind distribution",
)
require(
    "?? (allPressure ? 10_000 : 8)" in CONFIG,
    "the realistic single-group stress fixture must default to an 8-member family group",
)
require(
    "avatar: StressAvatarFixture.path(index)" in FIXTURE
    and "avatar: StressAvatarFixture.path(500_000 + group)" in FIXTURE
    and "avatar: StressAvatarFixture.path(900_000 + index)" in (
        ROOT / "Sources" / "ChatStressFixture.swift"
    ).read_text(encoding="utf-8")
    and "senderAvatar: kind == \"system\"" in FIXTURE
    and "StressAvatarFixture.path(ordinal)" in FIXTURE
    and "private func inlineAvatarData" in (
        ROOT / "Sources" / "NativeChatRowCell.swift"
    ).read_text(encoding="utf-8")
    and "API.shared.chatMembersPage(" in (
        ROOT / "Sources" / "NativeChatRowCell.swift"
    ).read_text(encoding="utf-8")
    and "let limit = GroupMosaicGeometry.previewMemberLimit" in (
        ROOT / "Sources" / "NativeChatRowCell.swift"
    ).read_text(encoding="utf-8"),
    "member, group and conversation stress rows must load unique inline avatars",
)
require(
    'environment["XINGYAN_STRESS_GROUPS"].flatMap(Int.init)' in CONFIG
    and "?? (allPressure ? 20_000 : 1)" in CONFIG,
    "the default 100k stress run must be one exact single-group chat",
)
require(
    "let dominantCount = groupCount > 1 ? count * 3 / 4 : count" in FIXTURE,
    "a one-group stress run must materialize all 100000 messages in that group",
)
require(
    'return "第 \\(page) 页 · 窗口 \\(messages.count) · \\(first)–\\(last) / \\(MessageStressFixture.count)"' in CHAT
    and "MessageStressFixture.isStressChat(chat.id) ? 1_200 : 600" in CHAT,
    "stress chat header must expose page, bounded window and exact sequence range",
)

CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
require(
    "allowInsertionDuringScroll: false" in CHATS,
    "stress conversation lists must accept appended pages during active scrolling",
)

NATIVE_CHAT_LIST = (ROOT / "Sources" / "NativeChatList.swift").read_text(encoding="utf-8")
require(
    "allowInsertionDuringScroll,\n"
    "                   next.count > oldCount,\n"
    "                   sameBoundaries,\n"
    "                   appendPureTail(next, from: oldCount, keepPending: true)"
    in NATIVE_CHAT_LIST
    and "table.isDragging || table.isTracking || table.isDecelerating" in NATIVE_CHAT_LIST
    and "pendingItems = next" in NATIVE_CHAT_LIST,
    "appended conversation pages must stay live during touch motion",
)
require(
    "allowInsertionDuringScroll,\n"
    "                   next.count == oldCount,\n"
    "                   slideWindowDuringScroll(next)"
    in NATIVE_CHAT_LIST
    and "private func slideWindowDuringScroll(_ next: [Item]) -> Bool" in NATIVE_CHAT_LIST,
    "equal-size conversation window slides must stay live during touch motion",
)
require(
    NATIVE_CHAT_LIST.index("slideWindowDuringScroll(next)")
    < NATIVE_CHAT_LIST.index("if next.count == oldCount {"),
    "window slides must run before unchanged-row deferral during active scrolling",
)
require(
    "prependWindowDuringScroll(next)" in NATIVE_CHAT_LIST
    and "snapshot.insertItems(addedIDs, beforeItem: retainedFirst)"
    in NATIVE_CHAT_LIST
    and "snapshot.deleteItems(removedIDs)" in NATIVE_CHAT_LIST,
    "upward conversation runway pages must commit without ending the gesture",
)
FIXTURE = (ROOT / "Sources" / "ChatStressFixture.swift").read_text(encoding="utf-8")
require(
    "private static var cache: [Chat]" in FIXTURE
    and "static func chats(range: Range<Int>)" in FIXTURE
    and "static let pageSize = 120" in FIXTURE,
    "100k conversation stress data must materialize incrementally",
)
require(
    "let existingChatIDs = Set(updated.list.lazy.map(\\.id))" in CHATS
    and "let freshChats = added.filter { !existingChatIDs.contains($0.id) }" in CHATS
    and "updated.list.append(contentsOf: freshChats)" in CHATS,
    "stress conversation snapshots must append only fresh page identifiers",
)
require(
    "let isPureAppend = !order.isEmpty" in NATIVE_CHAT_LIST
    and "snapshot.appendItems(addedIDs, toSection: 0)" in NATIVE_CHAT_LIST,
    "pure conversation-list appends must update only the new identifiers",
)

MOMENTS = (ROOT / "Sources" / "MomentStressFixture.swift").read_text(encoding="utf-8")
require(
    '"#\\(index + 1) · \\(bodySamples[index % bodySamples.count])"' in MOMENTS,
    "100k Moments stress cards must expose their exact ordinal",
)

print("chat-stress-scroll: passed")
