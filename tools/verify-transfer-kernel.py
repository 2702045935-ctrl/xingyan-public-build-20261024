#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
MEDIA = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8")
MEDIA_PICKER = (ROOT / "Sources" / "MediaPicker.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)
DIRECT_UPLOAD_BASES = API.split("static let directUploadBases = [", 1)[1].split(
    "]", 1
)[0]
UPLOAD_DATA = API.split("private func uploadData(", 1)[1].split(
    "private func uploadRawJPEG(", 1
)[0]
UPLOAD_BINARY = API.split("func uploadBinary(", 1)[1].split(
    "func uploadBinaryFile(", 1
)[0]
UPLOAD_BINARY_FILE = API.split("func uploadBinaryFile(", 1)[1].split(
    "func uploadOriginal(", 1
)[0]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("upload baseline verification failed: " + message)


require(
    'static let directUploadBases = [' in API
    and '"https://43.242.194.89:8443"' in DIRECT_UPLOAD_BASES
    and '"https://43.242.194.89:5443"' not in DIRECT_UPLOAD_BASES
    and 'guard let url = URL(string: base + "/api/upload/raw")' in UPLOAD_BINARY
    and "req.timeoutInterval = 180" in UPLOAD_BINARY
    and 'guard let url = URL(string: base + "/api/upload/raw")' in UPLOAD_BINARY_FILE
    and "req.timeoutInterval = 600" in UPLOAD_BINARY_FILE
    and "private func uploadRaw(" not in API
    and "RawUploadSource" not in API
    and "uploadSession" not in API
    and API.count("session.upload") >= 3,
    "uploads must use the 11/20 direct session and origin as the primary path",
)
require(
    "fileSize >= 4 * 1024 * 1024" not in API
    and "TransferUploader.shared.uploadFile(" not in API
    and "TransferUploaderError.unsupported" not in API
    and not (ROOT / "Sources" / "TransferUploader.swift").exists()
    and "ENABLE_TRANSFER_KERNEL" not in SERVER
    and "parts[0] === 'transfer'" not in SERVER,
    "the post-1120 resumable upload kernel must not remain in the production path",
)
require(
    "req.httpBody = data" in UPLOAD_BINARY
    and "session.upload(" in UPLOAD_BINARY_FILE
    and "fromFile: file," in UPLOAD_BINARY_FILE
    and "delegate: delegate" in UPLOAD_BINARY_FILE,
    "binary and file uploads must use the restored 11/20 session and request bodies",
)
require(
    "private func uploadRawJPEG(" in API
    and 'req.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")' in API
    and "req.timeoutInterval = 120" in API
    and 'req.setValue("1", forHTTPHeaderField: "x-chris-compressed")' in API,
    "base64 image uploads must keep the compressed direct raw endpoint",
)
require(
    'if let url = try? await uploadRawJPEG(' in API,
    "images must try the direct raw endpoint first",
)
require(
    "let b64 = data.base64EncodedString()" in API
    and "private func postDirectUpload<T: Decodable>" in API,
    "base64 uploads must retain a typed JSON fallback",
)
require(
    'path: String = "/api/upload"' in API
    and "try await postDirectUpload(" in UPLOAD_DATA,
    "base64 uploads must stay on the direct origin",
)
require(
    'post("/api/upload"' not in API
    and "base: publicBase" not in UPLOAD_DATA,
    "base64 uploads must not route through the slower public origin",
)
require(
    "private final class ImageUploadProgress" in CHAT
    and "pendingMediaProgress[pending.id]" in CHAT
    and "enqueueOptimisticMedia(" in CHAT
    and "startPendingMediaSend(" in CHAT,
    "multi-image uploads must use local-first coalesced progress",
)
require(
    "progress - last >= 0.02" in API,
    "upload percentage must follow the 11/26 low-overhead byte callback cadence",
)
require(
    "@State private var sendingPreview: UIImage?" in CHAT
    and "@State private var sendingPreviews: [UIImage] = []" in CHAT
    and "@State private var sendProgress: Double = 0" in CHAT
    and "@State private var sendingFileProgress: Double? = nil" in CHAT
    and "@State private var sendingFileTransfer = FileTransferState()" in CHAT
    and "mediaUploadPhase" not in CHAT
    and "fileUploadPhase" not in CHAT
    and "UploadRateMeter" not in CHAT,
    "the local-first page must retain a simple progress state without phase chrome",
)
require(
    "SendingVideoBubble(cover: sendingPreview," in CHAT
    and "previews: sendingPreviews" in CHAT
    and "SendingFileBubble(transfer: sendingFileTransfer)" in CHAT
    and "struct SendingVideoBubble: View" in MEDIA
    and "struct SendingFileBubble: View" in MEDIA
    and "@ObservedObject var transfer: FileTransferState" in MEDIA
    and "FileUploadProgressBar(progress: value" in MEDIA
    and "Text(FileUploadUX.uploading(value))" in MEDIA
    and ".progressViewStyle(.circular)" not in MEDIA
    and "var phase:" not in MEDIA
    and "onRetry:" not in MEDIA
    and ".frame(width: 218)" in MEDIA,
    "media and file placeholders must use the compact local-first cards",
)
require(
    "fs.createWriteStream(stagingPath)" in SERVER
    and "const streamSealedVideo = ctype.indexOf('video/') === 0 && clientSaidCompressed" in SERVER
    and "req.pipe(streamCipher).pipe(ws2)" in SERVER
    and "if (streamSealedVideo) fs.renameSync(stagingPath, outPath)" in SERVER
    and "req.pipe(ws2)" in SERVER
    and "fs.readFileSync(outPath)" in SERVER
    and "fs.writeFileSync(outPath, final2)" in SERVER
    and "const videoCanPass = clientCompressed;" in SERVER
    and "const videoTooBig = video && size > 2 * 1024 * 1024 && !videoCanPass;" in SERVER
    and "videoCanPass = clientCompressed && videoCanSkipServerShrink" not in SERVER
    and "const tmpIn = path.join(os.tmpdir()" in SERVER
    and "if (!streamSealedVideo) sealUploadInPlace(name)" in SERVER
    and "parts[0] === 'transfer'" not in SERVER,
    "the server upload path must stream encrypted videos and retain the 1120 checks",
)
require(
    "onOpenFile: { body in openFile(body) }" in CHAT
    and "private func openFile(_ body: String)" in CHAT
    and ".onTapGesture { onOpenFile?(message.body) }" in CHAT
    and "filePreview = FilePreviewData" in CHAT,
    "uploaded file cards must open the local or downloaded file preview",
)
require(
    "node server/test/transfer-kernel.test.js" not in WORKFLOW,
    "the iOS build must not run the removed transfer-kernel path",
)
require(
    "size <= 8 * 1024 * 1024" in MEDIA_PICKER
    and "min(Int64(7_500_000), targetBytes)" in MEDIA_PICKER
    and "streamSealedVideo" in SERVER,
    "normal chat video exports must use the streaming encrypted upload path",
)

print("upload-baseline-1121: passed")
