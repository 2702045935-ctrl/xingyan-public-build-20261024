#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
MEDIA = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8")
NAV = (ROOT / "Sources" / "NavGlass.swift").read_text(encoding="utf-8")
EXTERNAL = (ROOT / "Sources" / "ExternalFileInbox.swift").read_text(encoding="utf-8")
RULES = (ROOT / "Sources" / "FileUploadRules.swift").read_text(encoding="utf-8")
CACHE = (ROOT / "Sources" / "RemoteFileCache.swift").read_text(encoding="utf-8")
AI_PAGE = (ROOT / "Sources" / "AIPage.swift").read_text(encoding="utf-8")
AI_WORKSPACE = (ROOT / "Sources" / "AIWorkspaceView.swift").read_text(encoding="utf-8")
UPLOAD_FILE = CHAT.split("private func uploadAndSendFile(", 1)[1].split(
    "private func openFile(", 1
)[0]
SENDING_FILE = MEDIA.split("struct SendingFileBubble: View", 1)[1].split(
    "private func byteText", 1
)[0]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("file transfer preview verification failed: " + message)


require(
    "final class FileTransferState" in CHAT
    and "struct FileTransferProgressCard" in CHAT
    and "var transfer: FileTransferState? = nil" in CHAT
    and "transfer: f.transfer" in CHAT
    and "private func uploadAndSendFile(_ url: URL," in CHAT
    and "clientId suppliedClientId: String = \"\"" in CHAT
    and "transfer.upload(progress: value)" in CHAT,
    "file upload progress must remain real and monotonic",
)
require(
    "sendingFileTransfer.waiting()" in CHAT
    and "sendingFileRetryURL = url" in CHAT
    and "clientId: clientId" in CHAT
    and "func sendDirect(chatId: String," in (
        ROOT / "Sources" / "API.swift"
    ).read_text(encoding="utf-8")
    and 'path: "/api/chats/\\(chatId)/messages"' in (
        ROOT / "Sources" / "API.swift"
    ).read_text(encoding="utf-8")
    and "API.shared.sendDirect(\n                        chatId: chat.id,\n                        kind: \"file\""
    in CHAT
    and "sendingFileTransfer.failed(reason)\n"
        "                sendingFileName = \"\"" not in CHAT,
    "file confirmation must commit on the same direct nodes used by the upload",
)
require(
    UPLOAD_FILE.index("API.shared.sendDirect(")
    < UPLOAD_FILE.index("await cacheUploadedFileLocally(")
    and UPLOAD_FILE.index("sendingFileTransfer.sent()")
    < UPLOAD_FILE.index("await cacheUploadedFileLocally(")
    and "sendingFileTransfer.sent()\n                uploading = false" in UPLOAD_FILE
    and "private nonisolated static func cachedPreviewFile(path: String," in CACHE
    and "let exact = directory.appendingPathComponent(cacheKey + \"-\" + name)"
    in CACHE,
    "upload confirmation must paint the sent card before local caching completes",
)
require(
    "await uploadAndSendFile(u)" in CHAT
    and "sendingFileProgress != nil && !sendingFileName.isEmpty" in CHAT
    and "case .sendingFile:" in CHAT
    and "NativeMediaGlassSurface(shape: AnyShape(Rectangle()))" in CHAT,
    "files must first appear as a chat card with real upload progress",
)
require(
    "private func discardFailedPending(_ pending: PendingMsg)" in CHAT
    and 'Image(systemName: "xmark.circle.fill")' in CHAT
    and "outbox.removeAll { $0.id == pending.id }" in CHAT
    and "LocalPersistence.saveOutbox(chat.id, outbox)" in CHAT
    and "pendingMediaPreviews.removeValue(forKey: pending.id)" in CHAT,
    "failed send placeholders must be removable from UI and persistent outbox",
)
require(
    "struct NativeMediaGlassMaterial" in NAV
    and "UIGlassEffect(style: .regular)" in NAV
    and "UIBlurEffect(style: scheme == .dark" in NAV
    and "struct NativeMediaGlassSurface" in NAV,
    "media glass must be a native system component with a native fallback",
)
require(
    "NativeMediaGlassCircleBackground()" in CORE
    and "NativeMediaGlassCircleBackground()" in MEDIA
    and "NativeGlassCircleBackground()" not in CORE
    and "NativeGlassCircleBackground()" not in MEDIA,
    "photo and video viewer controls must use the native media glass component",
)
require(
    "enum FileUploadUX" in RULES
    and "struct FileUploadProgressBar" in RULES
    and "static let maxBytes = 100 * 1024 * 1024" in RULES
    and "FileUploadUX.uploading(value)" in MEDIA
    and "private var statusText: String" in MEDIA
    and 'Tr("等待网络 · 点按重试")' in MEDIA
    and "FileUploadProgressBar(progress: value" in SENDING_FILE
    and "FileUploadUX.uploading(transfer.progress)" in CHAT
    and "FileUploadProgressBar(progress: transfer.progress" in CHAT
    and "FileUploadUX.batchUploading" in EXTERNAL
    and "FileUploadProgressBar(progress: transferFraction" in EXTERNAL
    and 'if fraction >= 0.97 { return Tr("正在确认…") }' in RULES
    and "服务器处理中" not in SENDING_FILE,
    "all file upload surfaces must share one QQ-style progress system and show server confirmation",
)
require(
    "@State private var previewPlayer: AVPlayer?" in MEDIA
    and "PlayerLayerView(player: previewPlayer)" in MEDIA
    and "private func togglePreviewPlayback()" in MEDIA
    and 'previewPlaying ? "pause.fill" : "play.fill"' in MEDIA
    and 'Tr("全屏预览")' in MEDIA,
    "outgoing image/video previews must support inline playback and a full-screen affordance",
)
require(
    "private var statusText: String" in MEDIA
    and 'if normalizedProgress >= 0.97 { return Tr("正在确认…") }' in MEDIA,
    "media upload previews must show a clear server-confirmation state",
)
require(
    "文件发送失败" not in AI_PAGE
    and "文件发送失败" not in AI_WORKSPACE
    and ".alert(alert" not in EXTERNAL
    and "operationError" in EXTERNAL
    and "FileUploadUX.failure" in CHAT,
    "file failures must stay in the upload surface instead of raising generic failure dialogs",
)

print("file-transfer-preview: passed")
