#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeStaticList.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat-history-coverage verification failed: " + message)


require(
    "const before = Number(query.get('before')) || Number.MAX_SAFE_INTEGER;" in SERVER
    and "m.seq < before" in SERVER
    and "func roamMessages(chatId:" in (
        ROOT / "Sources" / "API.swift"
    ).read_text(encoding="utf-8")
    and 'path += older ? "&before=\\(max(1, anchorSeq))" : "&since=\\(max(0, anchorSeq))"'
    in (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8"),
    "server history must remain sequence based in both directions",
)
require(
    "private func loadOlder() async" in CHAT
    and "private func loadNewer() async" in CHAT
    and "LocalStore.cachedMessages(" in CHAT
    and 'direction: "older"' in CHAT
    and 'direction: "newer"' in CHAT
    and "Array(merged.prefix(maxMessageWindow))" in CHAT
    and "Array(merged.suffix(maxMessageWindow))" in CHAT,
    "older and newer pages must rotate a bounded active window",
)
require(
    "prefetchDataSource = context.coordinator" in NATIVE
    and "prefetchItemsAt indexPaths" in NATIVE
    and "private func requestOlderPage()" in NATIVE
    and "private func requestNewerPage()" in NATIVE
    and "onApproachingStart: { autoLoadOlder() }" in CHAT
    and "onApproachingEnd: { autoLoadNewer() }" in CHAT
    and "newestHistorySeq" in CHAT
    and "hasOlder" in CHAT
    and "hasNewer" in CHAT,
    "system prefetch must drive both directions while evicted pages remain reusable",
)
require(
    "private var oldestHistorySeq: Int" in CHAT
    and "private var newestHistorySeq: Int" in CHAT
    and "hasOlder = more" in CHAT
    and "hasNewer = more" in CHAT,
    "window edges must drive both history availability flags after every rotation",
)
require(
    "private let chatHistoryPageSize = 120" in CHAT
    and "MessageStressFixture.isStressChat(chat.id) ? 1_200 : 600" in CHAT
    and "private let olderPrefetchRows = 40" in NATIVE
    and "ChatScrollHandle.shared.prepareForPrepend()" in CHAT,
    "complete history must remain reachable without materializing the entire chat",
)

print("chat-history-coverage: passed")
