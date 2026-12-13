#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
PHOTO_READER = (ROOT / "Sources" / "MomentPhotoReader.swift").read_text(
    encoding="utf-8"
)
FEED = (ROOT / "Modules" / "VideoFeature" / "FeedView.swift").read_text(
    encoding="utf-8"
)
PLAYER = (
    ROOT / "Modules" / "VideoFeature" / "FeedPlayerView.swift"
).read_text(encoding="utf-8")
VIDEO_SUPPORT = (
    ROOT / "Modules" / "VideoFeature" / "VideoFeatureSupport.swift"
).read_text(encoding="utf-8")
CHAT_MEDIA = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("landscape media verification failed: " + message)


require(
    "static var safeLeading: CGFloat" in CORE
    and "static var safeTrailing: CGFloat" in CORE
    and ".safeAreaInsets.left" in CORE
    and ".safeAreaInsets.right" in CORE,
    "landscape media chrome must read both horizontal safe-area edges",
)
require(
    "static var safeLeading: CGFloat" in VIDEO_SUPPORT
    and "static var safeTrailing: CGFloat" in VIDEO_SUPPORT
    and ".safeAreaInsets.left" in VIDEO_SUPPORT
    and ".safeAreaInsets.right" in VIDEO_SUPPORT,
    "the isolated video module must expose its own live horizontal safe areas",
)
require(
    "sizeObservation = item.observe(" in PLAYER
    and "\\.presentationSize" in PLAYER
    and "let wideViewport = bounds.width > bounds.height * 1.04" in PLAYER
    and "? .resizeAspect" in PLAYER
    and ": .resizeAspectFill" in PLAYER
    and "v.backgroundColor = .clear" in PLAYER,
    "portrait video in landscape must show the full frame over its cover "
    "instead of cropping to a narrow center",
)
require(
    "let landscape = geo.size.width > geo.size.height * 1.04" in FEED
    and "ZStack(alignment: landscape ? .trailing : .bottom)" in FEED
    and "min(480, geo.size.width * 0.56)" in FEED
    and "RoundedRectangle(" in FEED
    and "L.safeLeading" in FEED
    and "L.safeTrailing" in FEED,
    "video comments and feed chrome must become a safe trailing sheet in landscape",
)
require(
    "let landscape = geo.size.width > geo.size.height * 1.04" in PHOTO_READER
    and "let sidePanelWidth = min(" in PHOTO_READER
    and "if landscape {\n                    HStack(spacing: 0)" in PHOTO_READER
    and "readerPanel(maxHeight: geo.size.height)" in PHOTO_READER
    and ".scaledToFit()" in CORE,
    "photo reading must move its text panel beside the full-fit image in landscape",
)
require(
    "struct VideoPlayerSheet: View" in CHAT_MEDIA
    and CHAT_MEDIA.count("L.safeLeading") >= 3
    and CHAT_MEDIA.count("L.safeTrailing") >= 3
    and "max(18, L.safeBottom + 12)" in CHAT_MEDIA,
    "chat video controls must stay inside the physical landscape safe area",
)
require(
    "python3 tools/verify-landscape-media.py" in WORKFLOW,
    "landscape video and image regression must stay in the iOS build gate",
)

print("landscape-media: passed")
