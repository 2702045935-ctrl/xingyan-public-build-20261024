#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
FEED = (ROOT / "Modules" / "VideoFeature" / "FeedView.swift").read_text(
    encoding="utf-8"
)
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("upload fallback verification failed: " + message)


require(
    "private var uploadBases: [String]" in API
    and "API.directUploadBases" in API[
        API.index("private var uploadBases: [String] {"):
        API.index("private func uploadFailureMessage",
                  API.index("private var uploadBases: [String] {"))
    ]
    and "API.publicIngressBase" not in API[
        API.index("private var uploadBases: [String] {"):
        API.index("private func uploadFailureMessage",
                  API.index("private var uploadBases: [String] {"))
    ],
    "large media uploads must stay on verified direct origins",
)
require(
    API.count("for base in uploadBases {") == 2
    and "req.httpBody = data" in API
    and "fromFile: file" in API,
    "raw image/file uploads must retry through both direct origins",
)
require(
    API.count("var candidates = uploadBases") == 2
    and "private func postDirectUpload" in API
    and "private func uploadRawJPEG" in API,
    "base64 voice/file and JPEG uploads must support both direct origins",
)
require(
    "private let uploadSession: URLSession" in API
    and "let uploadConfig = URLSessionConfiguration.default" in API
    and "URLSessionConfiguration.background(" not in API
    and "uploadConfig.timeoutIntervalForRequest = 180" in API
    and "uploadConfig.timeoutIntervalForResource = 900" in API
    and "uploadConfig.httpMaximumConnectionsPerHost = 6" in API
    and "uploadSession.upload(" in API
    and "uploadSession.data(for: req)" in API,
    "all media transfers must use the dedicated upload transport session",
)
require(
    "private func uploadFailureMessage(_ data: Data, status: Int)" in API
    and 'dict["error"] as? String' in API
    and 'return "上传失败（HTTP \\(status)）"' in API,
    "upload failures must surface the server reason instead of a generic message",
)
require(
    'req.setValue(uploadGroup, forHTTPHeaderField: "x-chris-upload-group")' in API
    and "x-chris-upload-group" in SERVER
    and "if (!r.groups.has(uploadGroup))" in SERVER
    and "r.groups.add(uploadGroup)" in SERVER,
    "one multi-image send must consume one upload quota unit",
)
require(
    'let payload: Any = object["data"] ?? object' in API
    and 'JSONSerialization.jsonObject(with: responseData)' in API
    and '(object["ok"] as? Bool) == false' in API,
    "direct uploads must unwrap the server envelope and preserve its error",
)
require(
    "let progress = min(0.97, max(0,\n"
    "            Double(totalBytesSent) / Double(totalBytesExpectedToSend)))" in API
    and "let path = try Self.rawUploadURL(from: d)\n"
        "                onProgress(1)" in API
    and "let path = try Self.rawUploadURL(from: d)\n"
        "                onProgress?(1)" in API,
    "upload bytes may report at most 97% until the server confirms success",
)
require(
    "private static func canonicalUploadReference" in API
    and API.count("return canonicalUploadReference(url)") >= 2
    and "components.path.range(of: \"/uploads/\")" in API
    and "const configured = mediaBaseUrl()" in SERVER
    and "return '/uploads/' + m[1]" in SERVER,
    "signed media-origin upload replies must be canonicalized before send",
)
require(
    "let value = min(0.97, max(0, p))" in FEED
    and 'Tr("服务器确认中…")' in FEED
    and "uploadProgress = 1\n"
        "            pendingVideoPath = url" in FEED,
    "feed video uploads must distinguish network completion from server confirmation",
)
require(
    "const ws2 = fs.createWriteStream(outPath)" in SERVER
    and "req.pipe(ws2)" in SERVER
    and "async function sealReceivedUpload(name)" in SERVER
    and "await sealReceivedUpload(name)" in SERVER
    and "文件加密落盘失败，请重试" in SERVER
    and "const deferSeal = clientSaidCompressed" in SERVER
    and "ctype.indexOf('video/') === 0" in SERVER
    and "ctype.indexOf('image/') !== 0 && ctype.indexOf('audio/') !== 0" in SERVER
    and "if (!deferSeal)" in SERVER
    and "if (deferSeal) scheduleUploadSeal(name)" in SERVER
    and "const UPLOAD_SEAL_WORKERS = 2" in SERVER
    and "streamSealedUpload" not in SERVER
    and "req.pipe(streamCipher).pipe(ws2)" not in SERVER,
    "only compressed video/file uploads may defer sealing; images and audio stay synchronous",
)
require(
    "python3 tools/verify-upload-fallback.py" in WORKFLOW,
    "upload fallback regression must run in the iOS gate",
)
require(
    'Tr("已上传 · 正在确认")' in CHAT
    and "pendingMediaProgress[pending.id] = 1" in CHAT
    and "for attempt in 0..<2" not in CHAT
    and "progress >= 0.999" in BUBBLE,
    "media must wait for the server confirmation after object upload",
)

print("upload-fallback: passed")
