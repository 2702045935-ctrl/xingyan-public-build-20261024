#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MOSAIC = (ROOT / "Sources" / "MultiImageMosaic.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
MEDIA = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("multi-image mosaic verification failed: " + message)


require(
    "static let gap: CGFloat = 3" in MOSAIC
    and "min(9, max(0, total))" in MOSAIC
    and "let columns = gridColumns(for: total)" in MOSAIC
    and "if total == 3 { return 3 }" in MOSAIC
    and "if total == 4 { return 2 }" in MOSAIC
    and "return (0..<visible).map" in MOSAIC,
    "the shared mosaic must use 2-up, 3-up and square grid compositions",
)
require(
    "let columns = total == 4 ? 2 : 3" in CHAT
    and "LazyVGrid(" in CHAT
    and 'Text("+\\(total - visible)")' in CHAT
    and "RemoteImage(path: paths[0], maxSide: 700)" in CHAT
    and "private func albumContainer<Content: View>" in CHAT
    and CHAT.count("albumContainer {") == 3
    and "stackedMultiImageGlass" not in CHAT
    and ".rotation3DEffect(" not in CHAT
    and ".background(ChatMediaCardMetrics.photoSurface)" in CHAT,
    "SwiftUI multi-image messages must use one clean Apple-style album surface",
)
require(
    "private let galleryDeckBacks" in BUBBLE
    and "galleryDeckBacks.forEach { bubbleView.addSubview($0) }" in BUBBLE
    and "galleryDeckBacks[1].frame" in BUBBLE
    and "galleryDeckBacks[0].frame" in BUBBLE
    and "height: max(1, bounds.height - 12)" in BUBBLE
    and '"photo.on.rectangle"' in BUBBLE
    and "galleryCountIcon" in BUBBLE
    and BUBBLE.count("UIBlurEffect(") == 1
    and "systemUltraThinMaterialDark" in BUBBLE
    and "timeMaterialView" in BUBBLE,
    "native multi-image messages must use two lightweight card backs and a photo count badge",
)
require(
    "width: ChatMediaCardMetrics.albumWidth" in MEDIA
    and "MultiImageMosaic.frames(" in MEDIA
    and "SendingVideoBubble" in MEDIA
    and "enum ChatMediaCardMetrics" in MEDIA
    and MEDIA.count("cornerRadius: ChatMediaCardMetrics.radius") >= 4
    and CHAT.count("ChatMediaCardMetrics.radius") >= 3,
    "single image, multi-image, video and file cards must share one geometry",
)
require(
    "python3 tools/verify-multi-image-mosaic.py" in WORKFLOW,
    "multi-image mosaic regression must run in the iOS gate",
)

print("multi-image-mosaic: passed")
