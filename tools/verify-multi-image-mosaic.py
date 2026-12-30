#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
MEDIA = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("multi-image album verification failed: " + message)


require(
    "struct ChatAlbumStackLayer: Equatable" in MEDIA
    and "enum ChatAlbumStackLayout" in MEDIA
    and "static let maximumVisibleCount = 4" in MEDIA
    and "static func visibleCount(for total: Int) -> Int" in MEDIA
    and "static func layers(count: Int, in bounds: CGRect)" in MEDIA
    and "let specs: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)]" in MEDIA
    and "for: images.count" in MEDIA
    and "ChatAlbumStackLayout.layers(" in MEDIA
    and "ForEach(Array(layers.indices.reversed()), id: \\.self)" in MEDIA
    and ".rotationEffect(.radians(Double(layer.angle)))" in MEDIA,
    "pending, native and SwiftUI albums must share one bounded iMessage photo "
    "stack geometry with up to four real photo layers",
)
require(
    "private func albumStack(_ paths: [String]) -> some View" in CHAT
    and "ChatAlbumStackLayout.layers(" in CHAT
    and "ForEach(Array(layers.indices.reversed()), id: \\.self)" in CHAT
    and ".rotationEffect(.radians(Double(layer.angle)))" in CHAT
    and "photo.on.rectangle.angled" in CHAT
    and "paths.count > 1" in CHAT
    and "LazyVGrid(" not in CHAT[
        CHAT.index("private func albumGridBubble"):
        CHAT.index("private func albumStack")
    ],
    "SwiftUI multi-image messages must use the iMessage album stack rather "
    "than a grid or mosaic",
)
require(
    "private let galleryDeckBacks = (0..<4).map" in BUBBLE
    and "galleryDeckBacks.forEach { bubbleView.addSubview($0) }" in BUBBLE
    and "loadGalleryImages(activePage: galleryPageIndex)" in BUBBLE
    and "private var galleryViewPaths" in BUBBLE
    and "ChatAlbumStackLayout.layers(" in BUBBLE
    and "photo.transform = CGAffineTransform(" in BUBBLE
    and "private lazy var gallerySwipeLeft" in BUBBLE
    and "private lazy var gallerySwipeRight" in BUBBLE
    and "gesture.direction = .left" in BUBBLE
    and "gesture.direction = .right" in BUBBLE
    and "handleGallerySwipe(_ gesture: UISwipeGestureRecognizer)" in BUBBLE
    and "let step = gesture.direction == .left ? 1 : -1" in BUBBLE
    and "let count = model.galleryPaths.count" in BUBBLE
    and "guard next >= 0, next < count else" in BUBBLE
    and "let pathIndex = (activePage + offset) % total" in BUBBLE
    and "let photoIndex = pathIndex % self.galleryViews.count" in BUBBLE
    and "layoutGalleryPhotos(layers: layers, animated: true)" in BUBBLE
    and "backing.layer.shadowPath = UIBezierPath(" in BUBBLE
    and '"photo.on.rectangle.angled"' in BUBBLE
    and "galleryCountIcon" in BUBBLE
    and BUBBLE.count("UIBlurEffect(") == 1
    and "systemUltraThinMaterialDark" in BUBBLE
    and "timeMaterialView" in BUBBLE,
    "native multi-image messages must render real overlapping photos with "
    "bounded card shadows, one album count badge and horizontal real-photo "
    "swipes through every path inside the bubble while keeping the visible "
    "deck bounded to four layers",
)
require(
    "width: ChatMediaCardMetrics.albumWidth" in MEDIA
    and "SendingVideoBubble" in MEDIA
    and "enum ChatMediaCardMetrics" in MEDIA
    and MEDIA.count("cornerRadius: ChatMediaCardMetrics.radius") >= 4
    and CHAT.count("ChatMediaCardMetrics.radius") >= 3,
    "single image, album, video and file cards must keep one shared geometry",
)
require(
    "private func openAlbum(_ paths: [String], startIndex: Int)" in CHAT
    and "openAlbum(paths, startIndex: 0)" in CHAT
    and "viewer = PhotoPager.Item(" in CHAT
    and "IOS27PhotoPager(" in CHAT
    and "startsWithChromeVisible: true" in CHAT
    and "autoHideChrome: true" in CHAT
    and "let paths = (object[\"paths\"] as? [String]) ?? []" in CHAT
    and "media.kind == \"image\" || media.kind == \"images\"" in CHAT,
    "tapping a multi-image message must open that message's real photos in "
    "the native swipe pager, with a visible counter and back affordance",
)
require(
    "python3 tools/verify-multi-image-mosaic.py" in WORKFLOW,
    "multi-image album regression must run in the iOS gate",
)

print("multi-image-album: passed")
