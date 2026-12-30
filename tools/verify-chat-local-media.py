#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
MEDIA = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat local media verification failed: " + message)


require(
    "let cachedData = self.diskRead(stable) ?? LocalStore.read(stable)"
    in CORE
    and "ImageStore.shared.diskRead(stableRequestedKey)\n"
    "                ?? LocalStore.read(stableRequestedKey)" in CORE,
    "image display must prefer the private local media store before network",
)
require(
    "private func prefetchRecentChatMedia()" in CHAT
    and "prefetchRecentChatMedia()" in CHAT
    and "ImageStore.shared.prefetchImage(path, maxSide: 720)" in CHAT
    and "private var prefetchInFlight = Set<String>()" in CORE
    and "private var imageTasks: [String: Task<UIImage?, Never>] = [:]" in CORE
    and "imageTasks[stable] = task" in CORE
    and "prefetchInFlight.count < 6" in CORE
    and "let recent = Array(messages.suffix(80))\n"
        "        Task.detached(priority: .utility)" in CHAT
    and "maxSide: stickerLook ? 360 : 640" in CHAT
    and "RemoteImage(path: paths[0], maxSide: 700)" in CHAT
    and "RemoteImage(path: paths[index],\n"
        "                                    mode: .fill,\n"
        "                                    maxSide: 720)" in CHAT,
    "recent chat thumbnails must share one bounded network-aware loader so "
    "prefetch, single photos and album layers never download or decode twice",
)
require(
    "if let local = LocalStore.localURL(path)" in MEDIA
    and "return local" in MEDIA
    and "if url.scheme == \"http\" || url.scheme == \"https\",\n"
    "           let local = LocalStore.localURL(url.path)" in MEDIA,
    "video bubbles and the player must use an existing local file first",
)
require(
    "private func uploadGatewayURL(for url: URL) -> URL?" in API
    and "if let gateway = uploadGatewayURL(for: url)" in API
    and "var targets: [URL] = [url]" in API
    and "for mediaOrigin in mediaUploadOriginURLs(for: url)" in API
    and "private func mediaUploadOriginURLs(for url: URL) -> [URL]" in API
    and "for base in API.directUploadBases" in API
    and "private func uploadGatewayRawURL(for url: URL) -> URL?" in API
    and 'range(of: "/uploads/")' in API
    and "!(200...299).contains(http.statusCode)" in API
    and "var videoPreviewPath = \"\"" in BUBBLE
    and "private func loadVideoFrame(_ path: String)" in BUBBLE
    and "MediaTool.firstFrame(url)" in BUBBLE
    and 'let cacheKey = "video-frame:" + path' in BUBBLE,
    "received uploads must try the chat gateway and every direct media "
    "origin with authenticated raw fallback, and outgoing videos must "
    "extract a local first frame instead of rendering an empty placeholder",
)
require(
    "python3 tools/verify-chat-local-media.py" in WORKFLOW,
    "local-first chat media verification must run in the iOS gate",
)

print("chat-local-media: passed")
