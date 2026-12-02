#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MOSAIC = (ROOT / "Sources" / "MultiImageMosaic.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
MEDIA = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("multi-image mosaic verification failed: " + message)


require(
    "static let gap: CGFloat = 3" in MOSAIC
    and "if total <= 4 { return max(0, total) }" in MOSAIC
    and "return 3\n    }" in MOSAIC
    and "if total == 2" in MOSAIC
    and "let heroW = floor(innerW * 0.64)" in MOSAIC
    and "let leftW = floor((bounds.width - gap) / 2)" in MOSAIC
    and "let topH = floor((bounds.height - gap) / 2)" in MOSAIC,
    "the shared mosaic must use two-up, hero, and 2x2 compositions",
)
require(
    "let strip = Array(paths.dropFirst().prefix(3))" in CHAT
    and 'Text("+\\(total - strip.count - 1)")' in CHAT
    and "RemoteImage(path: paths[0], maxSide: 700)" in CHAT
    and "private func albumContainer<Content: View>" in CHAT
    and CHAT.count("albumContainer {") == 3
    and "stackedMultiImageGlass" not in CHAT
    and ".rotation3DEffect(" not in CHAT
    and ".background(ChatMediaCardMetrics.photoSurface)" in CHAT,
    "SwiftUI multi-image messages must use one clean Apple-style album surface",
)
require(
    "MultiImageMosaic.containerSize(for: images.count, width: 208)" in MEDIA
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
