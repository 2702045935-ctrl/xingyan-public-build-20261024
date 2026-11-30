from pathlib import Path


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(message)


source = Path("Sources/ChatDetailView.swift").read_text(encoding="utf-8")
start = source.index("private func startPendingMediaSend")
send_start = source.index("private func sendPendingMedia", start)
catch_block = source[source.index("} catch {", start):send_start]

require("outbox.removeAll { $0.id == pending.id }" in catch_block,
        "Failed media must leave the outbox in one terminal step")
require("pendingMediaPreviews.removeValue(forKey: pending.id)" in catch_block,
        "Failed media preview cache must be cleared")
require("pendingMediaProgress.removeValue(forKey: pending.id)" in catch_block,
        "Failed media progress cache must be cleared")
require("cleanupOptimisticMedia(payload)" in catch_block,
        "Failed media staged files must be cleaned")
require("app.show(reason)" in catch_block,
        "Failed media must still report the real failure")

purge_start = source.index("private func purgeTerminalMediaPlaceholders")
purge_end = source.index("private static func quoteDict", purge_start)
purge = source[purge_start:purge_end]
require("pending.failed" in purge, "Legacy failed media must be identified")
require("PendingMediaPayload(json: pending.content)" in purge,
        "Only media placeholders should be purged")
require("outbox.removeAll" in purge, "Legacy failed media must not be restored")

send_end = source.index("private func cleanupOptimisticMedia", send_start)
send = source[send_start:send_end]
require("MediaTool.upload(" in send, "Real video upload path must remain intact")
require("uploadPreparedImageForSend(" in send, "Real image upload path must remain intact")
require("API.shared.send(" in send, "Server confirmation path must remain intact")

print("failed-media-placeholder-cleanup: passed")
