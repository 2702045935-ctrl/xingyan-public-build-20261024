#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MEDIA = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
VIEWER = (ROOT / "Sources" / "IOS27MediaViewer.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat media aspect verification failed: " + message)


require(
    "enum ChatMediaBubbleSizing" in MEDIA
    and "landscapeBounds = CGSize(width: 240, height: 180)" in MEDIA
    and "squareBounds = CGSize(width: 200, height: 200)" in MEDIA
    and "portraitBounds = CGSize(width: 180, height: 240)" in MEDIA
    and "if aspect > 1.08" in MEDIA
    and "else if aspect < 0.92" in MEDIA
    and "bounds.width / source.width" in MEDIA
    and "bounds.height / source.height" in MEDIA,
    "WeChat-style landscape, square and portrait media boxes must share one aspect calculation",
)
require(
    "static func albumSize(for source: CGSize?)" in MEDIA
    and "return CGSize(width: 236, height: 200)" in MEDIA
    and "return CGSize(width: 190, height: 240)" in MEDIA
    and "return CGSize(width: 220, height: 220)" in MEDIA,
    "multi-image deck geometry must follow the first image orientation",
)
require(
    "ChatMediaBubbleSizing.size(\n                for: sendingPreview?.size" in CHAT
    and "ChatMediaBubbleSizing.albumSize(" in CHAT
    and "ChatMediaBubbleSizing.size(\n                for: CGSize(width: width, height: height)" in CHAT
    and "nativeMediaSize(pixel, sticker: model.sticker)" in CHAT
    and "return sticker\n            ? ImageBubble.stickerSize(size)\n            : ChatMediaBubbleSizing.size(for: size)" in CHAT,
    "pending, confirmed and legacy image bubbles must use the same sizing path",
)
require(
    "ChatMediaBubbleSizing.maximumHeight / imageHeight" in BUBBLE
    and "width: max(1, (model.imageSize.width * scale).rounded())" in BUBBLE
    and "height: max(1, (model.imageSize.height * scale).rounded())" in BUBBLE
    and "width: max(80," not in BUBBLE
    and "height: max(80," not in BUBBLE,
    "native layout must preserve the calculated aspect instead of forcing an 80-point square",
)
require(
    "private func cachedChatThumbnail(for key: String) -> UIImage?" in BUBBLE
    and "imageView.image = cachedChatThumbnail(for: key)" in BUBBLE
    and 'key + "#chat-thumb"' in BUBBLE
    and "ImageStore.shared.diskRead(key) ?? LocalStore.read(key)" in BUBBLE
    and "private func persistChatImage(_ image: UIImage, key: String) async" in BUBBLE
    and "LocalStore.keep(key, data: display)" in BUBBLE
    and "ImageStore.shared.diskWrite(key, display)" in BUBBLE
    and "ImageStore.shared.diskWrite(key + \"#chat-thumb\", thumb)" in BUBBLE
    and "await persistChatImage(image, key: key)" in BUBBLE,
    "already-cached chat photos must paint from a local thumbnail in the same "
    "frame, persist their display bytes locally, and upgrade asynchronously "
    "to the sharp decode",
)
require(
    "func loadImage(_ path: String, maxSide: CGFloat = 720) async -> UIImage?"
    in CORE
    and "let cachedData = self.diskRead(stable) ?? LocalStore.read(stable)"
    in CORE
    and "let url = API.shared.assetURL(path)," in CORE
    and "imageTasks[stable] = task" in CORE
    and "imageTasks.removeValue(forKey: stable)" in CORE
    and BUBBLE.count("ImageStore.shared.loadImage(") >= 2,
    "received and gallery photos must share one deduplicated memory/disk/"
    "remote loader so prefetch and visible cells paint the first completed "
    "decode instead of competing or leaving an empty bubble",
)
require(
    "private var imageRetryTask: Task<Void, Never>?" in BUBBLE
    and "guard imageRetryCount < 3 else { return }" in BUBBLE
    and "self.window != nil" in BUBBLE
    and "StickerImageCache.decodeAsync(" in BUBBLE,
    "visible chat images and stickers must retry failures with bounded "
    "backoff and decode sticker assets off the main thread",
)
require(
    'liveBadgeLabel.text = "LIVE"' in BUBBLE
    and "liveBadge.layer.borderWidth = 0.55" in BUBBLE
    and 'Text("LIVE")' in MEDIA
    and "onLongPressGesture(minimumDuration: 0.16)" in MEDIA
    and "private func play()" in MEDIA
    and "@State private var livePhotoViewer: LivePhotoViewerItem?" in CHAT
    and "IOS27LivePhotoViewer(item: item)" in CHAT
    and "private func livePhotoViewerItem(" in CHAT
    and "autoPlay: true" in CHAT
    and "autoPlay: false" in CHAT
    and "struct LivePhotoViewerItem: Identifiable" in VIEWER
    and "struct IOS27LivePhotoViewer: View" in VIEWER
    and "onLongPressGesture(" in VIEWER
    and "AVPlayerItemDidPlayToEndTime" in VIEWER
    and "player.seek(\n            to: .zero" in VIEWER
    and "AVPlayerLayer.self" in VIEWER,
    "sent Live Photos must keep the Photos LIVE badge and open the native "
    "press-and-hold viewer, with long press on the bubble auto-playing once "
    "and release returning to the still frame",
)
require(
    "python3 tools/verify-chat-media-aspect.py" in WORKFLOW,
    "chat media aspect regression must run in the iOS gate",
)

print("chat-media-aspect: passed")
