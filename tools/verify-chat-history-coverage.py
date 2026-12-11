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
    and "(hasSince ? m.seq > since : m.seq < before)" in SERVER
    and "API.shared.messagesSince(" in CHAT
    and 'direction: "older"' in CHAT
    and 'direction: "newer"' in CHAT,
    "server history must remain sequence based in both directions",
)
require(
    "private func loadOlder() async" in CHAT
    and "private func loadNewer() async" in CHAT
    and "let merged = visibleMessages(older + messages)" in CHAT
    and "let merged = visibleMessages(messages + newer)" in CHAT
    and "Array(merged.prefix(maxMessageWindow))" in CHAT
    and "Array(merged.suffix(maxMessageWindow))" in CHAT,
    "older and newer pages must rotate a bounded active window",
)
require(
    "prefetchDataSource = context.coordinator" in NATIVE
    and "prefetchItemsAt indexPaths" in NATIVE
    and "nativeMessageController.finishOlderPageRequest(" in CHAT
    and "nativeMessageController.finishNewerPageRequest(" in CHAT
    and "private func prefetchForwardLead()" in CHAT
    and 'direction: "newer"' in CHAT,
    "system prefetch must drive both directions and keep a newer lead",
)
require(
    "oldestHistorySeq" in CHAT
    and "newestHistorySeq" in CHAT
    and "hasOlder = more" in CHAT
    and "hasNewer = more" in CHAT,
    "window edges must drive both history availability flags after every rotation",
)
require(
    "MessageStressFixture.isStressChat(chat.id) ? 1_200 : 600" in CHAT
    and "private let chatHistoryPageSize = 120" in CHAT
    and "ChatScrollHandle.shared.prepareForPrepend()" in CHAT,
    "complete history must remain reachable without materializing the entire chat",
)

print("chat-history-coverage: passed")
