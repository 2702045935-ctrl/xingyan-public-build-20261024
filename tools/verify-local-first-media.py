#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
MEDIA = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)
VIDEO_BUBBLE = MEDIA.split("struct SendingVideoBubble: View", 1)[1].split(
    "struct SendingFileBubble: View", 1
)[0]
VIDEO_SEND = CHAT.split("case .video(let url, let preview):", 1)[1].split(
    "case .live(", 1
)[0]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("local-first media verification failed: " + message)


require(
    "private func orderedUploadBases() async -> [String]" in API
    and "request.timeoutInterval = 2" in API
    and "return [base]\n                    + API.directUploadBases.filter { $0 != base }\n                    + [fallback]" in API
    and "return [fallback] + API.directUploadBases" in API
    and "for base in await orderedUploadBases()" in API,
    "uploads must probe the direct origin first and use public ingress only "
    "when the phone cannot reach the direct data path",
)
require(
    "pendingVoiceURL = stagePendingVoice(got.url)" in CHAT
    and "private func stagePendingVoice(_ temporary: URL) -> URL" in CHAT
    and 'let path = "local-voice-\\(UUID().uuidString).\\(ext)"' in CHAT
    and "LocalStore.keepOriginal(path, from: temporary)" in CHAT
    and "if let local = LocalStore.localURL(path)" in CHAT,
    "press-to-talk must persist the recording locally before showing its preview",
)
require(
    "struct PendingMediaPayload: Hashable" in CHAT
    and "private func enqueueOptimisticMedia(" in CHAT
    and "pendingMediaPreviews[id] = images" in CHAT
    and "private func startPendingMediaSend(" in CHAT
    and "outbox.first(where: {" in CHAT
    and "!attempted.contains($0.id)" in CHAT
    and "private func sendPendingMedia(" in CHAT
    and "API.shared.uploadPreparedImageForSend(" in CHAT
    and "withThrowingTaskGroup(of: (Int, String).self)" in CHAT
    and "let maxParallel = 4" in CHAT
    and "while next < min(maxParallel, total)" in CHAT
    and "seedLocalImage(uploaded[index], image, data: datasets[index])" in CHAT
    and "private func sendPendingMediaMessage(" in CHAT
    and "let coverTask = Task" in CHAT
    and "await coverTask.value" in CHAT
    and "clientId: pending.id" in CHAT
    and "private func uploadAndSendFile(" in CHAT
    and "kind: \"file\"" in CHAT
    and "outbox.append(pending)" in CHAT
    and "private func stageFileForSend(" in CHAT
    and "NSFileCoordinator().coordinate(" in CHAT
    and "commitOptimisticMedia(clientId, payload: ready)" in CHAT
    and "for u in urls" in CHAT
    and "await uploadAndSendFile(u)" in CHAT
    and "for (index, u) in stagedURLs.enumerated()" not in CHAT,
    "images and files must enter the local outbox before staged background upload",
)
require(
    "private func confirmedSentMessage(_ message: Message?, kind: String) throws -> Message" in CHAT
    and CHAT.count("confirmedSentMessage(") >= 3
    and "guard let message else" in CHAT
    and "服务器没有确认这条媒体消息" in CHAT
    and "try? await API.shared.send" not in CHAT,
    "the local media row may be replaced only after the server confirms a message id",
)
require(
    "private func seedLocalImageMemory(_ path: String, _ image: UIImage)" in CHAT
    and "seedLocalImageMemory(path, image)" in CHAT
    and "model.galleryPaths = media.kind == \"images\" ? media.paths : []" in CHAT
    and "model.imagePath = media.coverPath ?? media.paths.first ?? \"\"" in CHAT
    and 'media.kind == "file", let path = media.paths.first' in CHAT
    and "local: URL(fileURLWithPath: path)" in CHAT,
    "outgoing images must be cached at their local outbox keys on the first "
    "frame, and sending file cards must open the staged local file directly",
)
require(
    "private func pendingMediaBubble(" in CHAT
    and "PendingMediaPayload(json: p.content)" in CHAT
    and "SendingVideoBubble(" in CHAT
    and "previews: images" in CHAT
    and "pendingMediaProgress[pending.id]" in CHAT
    and "ChatAlbumStackLayout.layers(" in MEDIA,
    "the local image or album stack must render inside the real outbox row "
    "while upload continues",
)
require(
    "private var statusText: String" in VIDEO_BUBBLE
    and "GeometryReader { geo in" in VIDEO_BUBBLE
    and "geo.size.width * normalizedProgress" in VIDEO_BUBBLE
    and "PlayerLayerView(player: previewPlayer)" in VIDEO_BUBBLE
    and "private func togglePreviewPlayback()" in VIDEO_BUBBLE
    and ".black.opacity(0.58)" in VIDEO_BUBBLE,
    "upload preview must use a production media card with inline playback and real progress",
)
require(
    "private var playableURL: URL?" in MEDIA
    and "LocalStore.localURL(path)" in MEDIA
    and "return local" in MEDIA
    and "private func enqueueOptimisticVideo(" in CHAT
    and "kind: \"video\"" in CHAT
    and "localURL: videoURL" in CHAT
    and "LocalStore.stageOutboxFile(" in CHAT
    and "LocalStore.keepOriginal(remote, from: file)" in CHAT
    and "await coverTask.value" in CHAT
    and "var localURL: URL? = nil" in VIDEO_BUBBLE
    and "if let localURL { onOpen?(localURL) }" in VIDEO_BUBBLE,
    "a video must be locally playable immediately after send and while its upload row is visible",
)
require(
    "let stable = ImageCacheKey.stablePath(path)" in CHAT
    and "ImageStore.shared.put(path, image)" in CHAT
    and "ImageStore.shared.put(stable, image)" in CHAT
    and "ImageStore.shared.diskWrite(stable, data)" in CHAT
    and "LocalStore.keep(stable, data: data)" in CHAT,
    "a sent image must be indexed under both its exact and stable cache keys for immediate viewing",
)
require(
    "DispatchQueue.main.asyncAfter(deadline: .now() + 0.24)" not in CHAT
    and "struct PendingFileBubble" in MEDIA
    and "pendingMediaProgress[clientId] = 0.02" in CHAT
    and "pendingMediaProgress[pending.id]" in CHAT
    and "API.shared.uploadBinaryFile(" in CHAT
    and "kind: \"file\"" in CHAT
    and "NativeGroupItem(id: \"native-sending-file\"" in CHAT,
    "selected files must enter the chat as a local progress card before upload",
)
require(
    "python3 tools/verify-local-first-media.py" in WORKFLOW,
    "local-first media regression must run in the iOS gate",
)

print("local-first-media: passed")
