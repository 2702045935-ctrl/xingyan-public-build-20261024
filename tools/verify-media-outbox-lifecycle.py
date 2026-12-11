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
    and "LocalStore.stageOutboxFile(" in CHAT
    and 'kind: "video"' in CHAT
    and "LocalStore.outboxDirectory(\"file\")" in CHAT,
    "all pending media types must use the protected outbox directory",
)
require(
    "func rebasedToCurrentOutbox() -> PendingMediaPayload?" in CHAT
    and "FileManager.default.fileExists(atPath: path)" in CHAT
    and "resolvedPaths.count == paths.count else" in CHAT
    and "remotePath?.isEmpty" in CHAT
    and "private static func sanitizedOutbox(" in CHAT
    and "_outbox = State(initialValue: Self.sanitizedOutbox(" in CHAT,
    "stale media placeholders must be rebased or removed before retry",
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
queue = CHAT[
    CHAT.index("private func flushOutbox"):
    CHAT.index("private func startPendingMediaSend",
               CHAT.index("private func flushOutbox"))
]
require(
    "var attempted = Set<String>()" in queue
    and "!$0.sending && !attempted.contains($0.id)" in queue
    and "if outbox[i2].failed { continue }" in queue
    and "outbox[i2].failureReason = reason\n                    continue" in queue,
    "failed outbox entries must remain retryable without blocking later messages",
)

print("media-outbox-lifecycle: passed")
