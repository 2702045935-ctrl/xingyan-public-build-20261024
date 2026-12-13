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
    and "mediaUploadBase" in DIRECT_UPLOAD_BASES
    and 'static let mediaUploadBase = "https://43.242.194.89:8443"' in API
    and '"https://43.242.194.89:5443"' not in DIRECT_UPLOAD_BASES
    and 'guard let url = URL(string: base + "/api/upload/raw")' in UPLOAD_BINARY
    and "req.timeoutInterval = 180" in UPLOAD_BINARY
    and 'guard let url = URL(string: base + "/api/upload/raw")' in UPLOAD_BINARY_FILE
    and "req.timeoutInterval = 600" in UPLOAD_BINARY_FILE
    and "private func uploadRaw(" not in API
    and "RawUploadSource" not in API
    and "private let uploadSession: URLSession" in API
    and API.count("uploadSession.upload") >= 3,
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
    and "uploadSession.upload(" in UPLOAD_BINARY_FILE
    and "fromFile: file," in UPLOAD_BINARY_FILE
    and "delegate: delegate" in UPLOAD_BINARY_FILE,
    "binary and file uploads must use the restored 11/20 session and request bodies",
)
require(
    "private func uploadRawJPEG(" in API
    and 'req.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")' in API
    and "req.timeoutInterval = timeout" in API
    and 'req.setValue("1", forHTTPHeaderField: "x-chris-compressed")' in API,
    "base64 image uploads must keep the compressed direct raw endpoint",
)
require(
    "return try await uploadRawJPEG(" in API,
    "images must try the direct raw endpoint first",
)
require(
    "private func uploadData(" in API
    and "return try await uploadRawJPEG(" in API
    and "private func postDirectUpload<T: Decodable>" in API,
    "image uploads must use the raw direct path while control uploads keep JSON",
)
require(
    "var candidates = await orderedUploadBases()" in API
    and "for candidate in candidates" in API,
    "all upload transports must share the direct-first candidate order",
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
    "PendingFileBubble(" in CHAT
    and "SendingVideoBubble(" in CHAT
    and "previews: images" in CHAT
    and "localURL: videoURL" in CHAT
    and "struct PendingFileBubble: View" in MEDIA
    and "struct SendingVideoBubble: View" in MEDIA
    and "struct SendingFileBubble: View" in MEDIA
    and "FileUploadProgressBar(progress: value" in MEDIA
    and "return FileUploadUX.uploading(value)" in MEDIA
    and ".progressViewStyle(.circular)" not in MEDIA
    and "var phase:" not in MEDIA,
    "media and file placeholders must use the compact local-first cards",
)
require(
    "fs.createWriteStream(outPath)" in SERVER
    and "req.pipe(ws2)" in SERVER
    and "fs.readFileSync(outPath)" in SERVER
    and "fs.writeFileSync(outPath, final2)" in SERVER
    and "const videoCanPass = clientCompressed;" in SERVER
    and "const videoTooBig = video && size > 2 * 1024 * 1024 && !videoCanPass;" in SERVER
    and "videoCanPass = clientCompressed && videoCanSkipServerShrink" not in SERVER
    and "const tmpIn = path.join(os.tmpdir()" in SERVER
    and "async function sealReceivedUpload(name)" in SERVER
    and "await sealReceivedUpload(name)" in SERVER
    and "文件加密落盘失败，请重试" in SERVER
    and "streamSealedVideo" not in SERVER
    and "streamSealedUpload" not in SERVER
    and "parts[0] === 'transfer'" not in SERVER,
    "the server upload path must receive fully then seal and retain the 1120 checks",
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
    and "sealUploadInPlace(name)" in SERVER,
    "normal chat video exports must use the 11/20 receive-then-seal upload path",
)

print("upload-baseline-1121: passed")
