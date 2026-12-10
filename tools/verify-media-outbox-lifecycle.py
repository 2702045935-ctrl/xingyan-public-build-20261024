#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
STORE = (ROOT / "Sources" / "LocalStore.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("media outbox lifecycle verification failed: " + message)


require(
    "static func outboxDirectory(_ kind: String)" in STORE
    and '"Outbox/video", "Outbox/image", "Outbox/file"' in STORE,
    "pending media must live outside the user-clearable media cache",
)
require(
    "LocalStore.outboxDirectory(\"image\")" in CHAT
    and "LocalStore.outboxDirectory(\"video\")" in CHAT
    and "LocalStore.outboxDirectory(\"file\")" in CHAT,
    "all pending media types must use the protected outbox directory",
)
require(
    "private static let outboxPersistenceQueue" in CHAT
    and "Self.outboxPersistenceQueue.async" in CHAT,
    "outbox snapshots must persist in queue order",
)
commit = CHAT[
    CHAT.index("private func commitOptimisticMedia"):
    CHAT.index("private func enqueueOptimisticImages",
               CHAT.index("private func commitOptimisticMedia"))
]
require(
    "cleanupOptimisticMedia(payload)" not in commit,
    "a stale view completion must not delete bytes still owned by the outbox",
)
require(
    "cleanupOptimisticMedia(payload)" in CHAT[
        CHAT.index("private func startPendingMediaSend"):
        CHAT.index("private func sendPendingMedia",
                   CHAT.index("private func startPendingMediaSend"))
    ],
    "pending media may be deleted only after the server confirms the message",
)
media_confirm = CHAT[
    CHAT.index("private func sendPendingMediaMessage"):
    CHAT.index("private func cleanupOptimisticMedia",
               CHAT.index("private func sendPendingMediaMessage"))
]
require(
    "return try await API.shared.send(" in media_confirm,
    "the confirmed media message must be returned to the outbox acknowledgement",
)

print("media-outbox-lifecycle: passed")
