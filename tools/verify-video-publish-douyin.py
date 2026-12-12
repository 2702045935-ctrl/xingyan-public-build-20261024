#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
FEED = (ROOT / "Modules" / "VideoFeature" / "FeedView.swift").read_text(
    encoding="utf-8"
)
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SUPPORT = (
    ROOT / "Modules" / "VideoFeature" / "VideoFeatureSupport.swift"
).read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("video publish verification failed: " + message)


require(
    ".fullScreenCover(isPresented: $showPublish)" in FEED
    and "private var publishEditor: some View" in FEED
    and "private var publishSheet" not in FEED,
    "publishing must use the new full-screen editor instead of the legacy form sheet",
)
require(
    "publishPreview(height:" in FEED
    and "publishDescriptionCard" in FEED
    and "publishSettingsCard" in FEED
    and "publishQuickToken(\"#\")" in FEED,
    "the Douyin editor needs immersive preview, caption tools and grouped publishing settings",
)
require(
    "private struct PublishLocalVideoPreview: UIViewRepresentable" in FEED
    and "override static var layerClass: AnyClass { AVPlayerLayer.self }" in FEED
    and "next.isMuted = true" in FEED
    and ".AVPlayerItemDidPlayToEndTime" in FEED
    and "if let local = pendingVideoLocalURL" in FEED
    and "PublishLocalVideoPreview(url: local)" in FEED,
    "the publishing preview must play the selected local video silently in a loop",
)
require(
    "private struct PickedLocalVideo: Transferable" in FEED
    and "FileRepresentation(importedContentType: .movie)" in FEED
    and "LocalStore.stageOutboxFile(" in FEED
    and "v.loadTransferable(\n                type: PickedLocalVideo.self" in FEED
    and "let publishedID = try await API.shared.feedPublish(" in FEED
    and "LocalStore.keepOriginalAsync(" in FEED
    and "finalVideo,\n                            from: source" in FEED,
    "video picks must be staged as files without loading whole assets into "
    "memory, and the final server path must map back to the local source",
)
require(
    "coverPickOpen = true" in FEED
    and "API.shared.uploadCover(image: cover)" in FEED
    and "cover: coverPath" in FEED,
    "custom cover selection must upload and persist with the work",
)
require(
    "publishHeader(topInset: max(geo.safeAreaInsets.top, L.safeTop))" in FEED
    and ".padding(.top, topInset + 4)" in FEED,
    "the complete publishing header must stay below the device safe area",
)
require(
    'Button(Tr("公开")) { publishVisibility = "public" }' in FEED
    and 'Button(Tr("仅朋友")) { publishVisibility = "friends" }' in FEED
    and 'Button(Tr("仅自己")) { publishVisibility = "private" }' in FEED
    and "visibility === 'friends'" in SERVER
    and "['friends', 'private', 'partial', 'exclude']" in SERVER,
    "audience selection must be enforced by the server",
)
require(
    'func feedPublish(video: String, desc: String, music: String, cover: String = ""' in API,
    "the API must carry the selected cover into the published work",
)
require(
    "export.fileLengthLimit = 52 * 1024 * 1024" in FEED
    and 'let preset = mb > 90 ? "720p" : "1080p"' in FEED
    and "clientProcessed: true" in FEED
    and '"clientProcessed": clientProcessed' in API
    and "const clientProcessed = body.clientProcessed === true" in SERVER
    and "!clientProcessed && fs.statSync(tmpSrc).size > 2.2 * 1024 * 1024" in SERVER
    and '"2200k"' in SERVER
    and "v: '2200k'" in (
        ROOT / "server" / "hls-build.js"
    ).read_text(encoding="utf-8")
    and "v: '4200k'" in (
        ROOT / "server" / "hls-build.js"
    ).read_text(encoding="utf-8"),
    "client-processed video must upload at 1080p without a second 1.2Mbps "
    "server transcode, and HLS must retain a high-quality 720p/1080p ladder",
)
require(
    "python3 tools/verify-video-publish-douyin.py" in WORKFLOW,
    "the full-screen publishing regression must run in the iOS gate",
)
require(
    "static func writeOutboxData(_ data: Data," in SUPPORT
    and "static func stageOutboxFile(from source: URL," in SUPPORT
    and '"VideoFeature", isDirectory: true' in SUPPORT
    and '"Playback", isDirectory: true' in SUPPORT
    and "static func keepOriginalAsync(" in SUPPORT
    and "VideoFeature/Outbox" in SUPPORT
    and "options: .atomic" in SUPPORT
    and "static func date(_ raw: String?) -> Date?" in SUPPORT,
    "the video module must provide durable local staging for picks and covers",
)

print("video-publish-douyin: passed")
