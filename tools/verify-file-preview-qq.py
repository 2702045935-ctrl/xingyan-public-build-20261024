#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PREVIEW = (ROOT / "Sources" / "RemoteFilePreview.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
PICKER = (ROOT / "Sources" / "MyFilesPicker.swift").read_text(encoding="utf-8")
MISC = (ROOT / "Sources" / "MiscPages.swift").read_text(encoding="utf-8")
GROUP = (ROOT / "Sources" / "GroupToolsView.swift").read_text(encoding="utf-8")
CACHE = (ROOT / "Sources" / "RemoteFileCache.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)
OPEN_FILE = CHAT.split("private func openFile(", 1)[1].split(
    "private func prepareFileShare(", 1
)[0]
UPLOAD_FILE = CHAT.split("private func uploadAndSendFile(", 1)[1].split(
    "private func openFile(", 1
)[0]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("QQ file preview verification failed: " + message)


require(
    "struct RemoteFilePreviewData: Identifiable" in PREVIEW
    and "final class RemoteFilePreviewModel: ObservableObject" in PREVIEW
    and "struct RemoteFilePreviewSheet: View" in PREVIEW
    and "Toggle(" in PREVIEW
    and 'Tr("下载原文件")' in PREVIEW
    and "FileUploadProgressBar(" in PREVIEW
    and "func setDownloadEnabled(_ enabled: Bool)" in PREVIEW
    and "func cancelDownload()" in PREVIEW
    and "RemoteFileCache.shared.downloadForPreview(" in PREVIEW
    and "if case .ready(let local) = model.phase" in PREVIEW
    and "FilePreviewSheet(" in PREVIEW,
    "remote files must enter a real preview page with a download switch and progress bar",
)
require(
    "final class RemoteFileDownloadOperation" in CACHE
    and "URLSessionDownloadDelegate" in CACHE
    and "didWriteData bytesWritten: Int64" in CACHE
    and "withTaskCancellationHandler" in CACHE
    and "operation.cancel()" in CACHE
    and "URLFileProtection.complete" in CACHE
    and "HTTP \\(http.statusCode)" in CACHE
    and "fm.moveItem(at: location, to: destination)" in CACHE
    and "Data(contentsOf: remote)" not in CACHE,
    "download progress must come from a cancellable disk-backed URLSession task",
)
require(
    "@State private var remoteFilePreview: RemoteFilePreviewData?" in CHAT
    and ".fullScreenCover(item: $remoteFilePreview)" in CHAT
    and "RemoteFilePreviewSheet(item: f)" in CHAT
    and "remoteFilePreview = RemoteFilePreviewData(" in OPEN_FILE
    and "RemoteFileCache.shared.file(path: path" not in OPEN_FILE,
    "opening a remote chat file must not wait for the whole download before entering preview",
)
require(
    "@State private var remotePreview: RemoteFilePreviewData?" in PICKER
    and "RemoteFilePreviewSheet(item: f)" in PICKER
    and "remotePreview = RemoteFilePreviewData(" in PICKER
    and "@State private var remoteFavoriteFilePreview: RemoteFilePreviewData?" in MISC
    and "remoteFavoriteFilePreview = RemoteFilePreviewData(" in MISC
    and "@State private var remotePreview: RemoteFilePreviewData?" in GROUP
    and "RemoteFilePreviewSheet(item: f)" in GROUP
    and "remotePreview = RemoteFilePreviewData(" in GROUP
    and "UIApplication.shared.open(url)" not in GROUP.split(
        "private struct GroupFilesView: View", 1
    )[1].split("private func fileSymbol", 1)[0],
    "all remote file entry points must share the in-app preview page",
)
require(
    "private func uploadAndSendFile(" in CHAT
    and UPLOAD_FILE.index("outbox.append(pending)")
    < UPLOAD_FILE.index("await stageFileForSend(")
    and UPLOAD_FILE.index("await stageFileForSend(")
    < UPLOAD_FILE.index("commitOptimisticMedia(clientId, payload: ready)")
    and "API.shared.uploadBinaryFile(" in CHAT
    and "LocalStore.keepOriginal(remote, from: file)" in CHAT
    and "pendingMediaProgress[pending.id]" in CHAT,
    "file upload must keep the existing local-first staging and real progress path",
)
require(
    "python3 tools/verify-file-preview-qq.py" in WORKFLOW,
    "QQ-style file preview regression must run in the iOS gate",
)

print("file-preview-qq: passed")
