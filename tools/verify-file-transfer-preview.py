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
NATIVE_BUBBLE = (
    ROOT / "Sources" / "NativeChatBubbleCell.swift"
).read_text(encoding="utf-8")
ASSISTANT_FEATURE = "\n".join(
    path.read_text(encoding="utf-8")
    for path in sorted(
        (ROOT / "Modules" / "XingyanAssistantFeature").glob("*.swift")
    )
)
UPLOAD_FILE = CHAT.split("private func uploadAndSendFile(", 1)[1].split(
    "private func openFile(", 1
)[0]
SENDING_FILE = MEDIA.split("struct SendingFileBubble: View", 1)[1].split(
    "private func byteText", 1
)[0]
PENDING_FILE = MEDIA.split("struct PendingFileBubble: View", 1)[1].split(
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
    and "struct PendingFileBubble" in MEDIA
    and "pendingMediaProgress[pending.id]" in CHAT
    and "API.shared.uploadBinaryFile(" in CHAT,
    "file upload progress must remain real and monotonic after local staging",
)
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
require(
    "let fallbackData: Data?" in API
    and "size <= 60 * 1024 * 1024" in API
    and "Data(contentsOf: file, options: .mappedIfSafe)" in API
    and "if API.isConnectivity(error), let fallbackData, !fallbackData.isEmpty" in API
    and "from: fallbackData" in API,
    "file and video streaming uploads must retry the same local bytes in memory "
    "when the iOS file-stream TLS path fails",
)
require(
    "private func startPendingMediaSend(" in CHAT
    and "private func sendPendingMedia(" in CHAT
    and 'if payload.kind == "file"' in CHAT
    and "sendPendingMediaMessage(" in CHAT
    and 'kind: "file"' in CHAT
    and "clientId: pending.id" in CHAT
    and "LocalStore.keepOriginal(remote, from: file)" in CHAT,
    "file confirmation must upgrade the existing local outbox row",
)
require(
    UPLOAD_FILE.index("outbox.append(pending)")
    < UPLOAD_FILE.index("await stageFileForSend(")
    and UPLOAD_FILE.index("await stageFileForSend(")
    < UPLOAD_FILE.index("commitOptimisticMedia(clientId, payload: ready)")
    and "private func stageFileForSend(" in UPLOAD_FILE
    and "NSFileCoordinator().coordinate(" in UPLOAD_FILE
    and "private nonisolated static func cachedPreviewFile(path: String," in CACHE
    and "let exact = directory.appendingPathComponent(cacheKey + \"-\" + name)"
    in CACHE,
    "the local file card must exist before staging and background upload",
)
require(
    "await uploadAndSendFile(u)" in CHAT
    and "struct PendingFileBubble" in MEDIA
    and "PendingFileBubble(" in CHAT
    and "pendingMediaProgress[pending.id]" in CHAT
    and ".fill(C.cardBg)" in MEDIA
    and "FileUploadProgressBar(" not in PENDING_FILE
    and "FileUploadProgressBar(" not in SENDING_FILE
    and "progressView.isHidden = true" in NATIVE_BUBBLE
    and "if model.progress != nil" not in NATIVE_BUBBLE
    and "transfer: previewTransferState(" in CHAT
    and "FileTransferProgressCard(transfer: transfer)" in CHAT,
    "chat file cards must stay clean while real upload progress remains "
    "inside the opened file view and transfer center",
)
require(
    "private func discardFailedPending(_ pending: PendingMsg)" in CHAT
    and 'Image(systemName: "xmark.circle.fill")' in CHAT
    and "outbox.removeAll { $0.id == pending.id }" in CHAT
    and "persistOutboxAfterFrame()" in CHAT
    and "pendingMediaPreviews.removeValue(forKey: pending.id)" in CHAT,
    "failed send placeholders must be removable from UI and persistent outbox",
)
require(
    "struct NativeMediaGlassMaterial" in NAV
    and "UIBlurEffect(style: dark" in NAV
    and "UIBlurEffect(style: scheme == .dark" in NAV
    and "struct NativeMediaGlassSurface" in NAV,
    "media frost must be a native UIBlurEffect system component",
)
require(
    "NativeMediaGlassCircleBackground()" in CORE
    and "NativeMediaGlassCircleBackground()" in MEDIA
    and "NativeGlassCircleBackground()" not in CORE
    and "NativeGlassCircleBackground()" not in MEDIA,
    "photo and video viewer controls must use the native media glass component",
)
require(
    '["text", "image", "images", "transfer", "file", "handwriting"]\n'
    '            .contains(k)' in CHAT
    and 'if kind == "file"' in (
        ROOT / "Sources" / "MiscPages.swift"
    ).read_text(encoding="utf-8")
    and "private func openFavoriteFile(_ item: API.FavoriteItem)" in (
        ROOT / "Sources" / "MiscPages.swift"
    ).read_text(encoding="utf-8"),
    "favorited files must retain file kind and open the real file preview",
)
require(
    "enum FileUploadUX" in RULES
    and "enum FileTransferVisual" in RULES
    and "static let highlightBlue = Color(hex: 0x0A84FF)" in RULES
    and "struct FileUploadProgressBar" in RULES
    and "LinearGradient(" in RULES
    and "Color(hex: 0x58BAFF)" in RULES
    and ".strokeBorder(" in RULES
    and ".shadow(" in RULES
    and "reduceMotion" in RULES
    and "static let maxBytes = 100 * 1024 * 1024" in RULES
    and "FileUploadUX.uploading(value)" in MEDIA
    and "private var statusText: String" in MEDIA
    and 'Tr("等待网络 · 点按重试")' in MEDIA
    and "FileUploadUX.uploading(transfer.progress)" in CHAT
    and "FileUploadProgressBar(progress: transfer.progress" in CHAT
    and "tint: FileTransferVisual.highlightBlue" in CHAT
    and "FileUploadUX.batchUploading" in EXTERNAL
    and "FileUploadProgressBar(progress: transferFraction" in EXTERNAL
    and "tint: FileTransferVisual.highlightBlue" in EXTERNAL
    and 'if fraction >= 0.97 { return Tr("正在确认…") }' in RULES
    and "服务器处理中" not in SENDING_FILE,
    "file transfer progress must use one highlight-blue system inside file "
    "surfaces and show server confirmation",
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
    not (ROOT / "Sources" / "AIPage.swift").exists()
    and not (ROOT / "Sources" / "AIWorkspaceView.swift").exists()
    and "文件发送失败" not in ASSISTANT_FEATURE
    and ".alert(alert" not in EXTERNAL
    and "operationError" in EXTERNAL
    and "FileUploadUX.failure" in CHAT,
    "legacy Xiaoxing pages must be removed while the unified assistant keeps "
    "file failures in the upload surface instead of generic failure dialogs",
)

print("file-transfer-preview: passed")
