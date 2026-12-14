#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
NAV = (ROOT / "Sources" / "NavGlass.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
VIDEO = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
PIP = (
    ROOT / "Modules" / "VideoFeature" / "PiPPlayer.swift"
).read_text(encoding="utf-8")
MALL = (ROOT / "Sources" / "MallNative.swift").read_text(encoding="utf-8")
COMPOSER = (ROOT / "Sources" / "ChatComposerField.swift").read_text(encoding="utf-8")
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("media viewer glass verification failed: " + message)


require(
    "struct NativeMediaGlassMaterial" in NAV
    and "UIGlassEffect(style: clear ? .clear : .regular)" in NAV
    and "struct NativeMediaGlassSurface: View" in NAV
    and "var shape: AnyShape = AnyShape(Capsule(style: .continuous))" in NAV
    and "glassEffect(" not in NAV
    and "struct NativeMediaGlassCircleBackground" in NAV,
    "viewer controls must share one native system glass component",
)
require(
    CORE.count("NativeMediaGlassSurface()") >= 2
    and "NativeMediaGlassCircleBackground()" in CORE
    and "GlassBackground(\n                                shape: Capsule(style: .continuous)"
    not in CORE
    and "GlassBackground(shape: Capsule(style: .continuous), shadow: true)" not in CORE,
    "photo viewer count and action bar must use native system glass",
)
require(
    "NativeMediaGlassSurface(\n                            shape: AnyShape(\n                                RoundedRectangle(" in VIDEO
    and "NativeMediaGlassSurface(\n                                        shape: AnyShape(Capsule(style: .continuous)),\n                                        interactive: true" in VIDEO
    and "NativeMediaGlassSurface()" in VIDEO
    and "NativeMediaGlassCircleBackground()" in VIDEO
    and "GlassBackground(" not in VIDEO,
    "video viewer scrubber, speed and message controls must use native system glass",
)
require(
    "NativeMediaGlassSurface(" in CHAT
    and "clear: true" in CHAT
    and "NativeTopGlassMask(active: true" in CHAT
    and "messagesStyle: true" in CHAT,
    "chat chrome must use native material without duplicate glass controls",
)
require(
    "@State private var chromeVisible = false" in CORE
    and "chromeVisible = false\n            onChromeVisibilityChange?(false)" in CORE
    and "NativePhotoPager(\n                paths: paths," in CORE
    and "UIPageViewController(\n            transitionStyle: .scroll" in CORE
    and "$0.isPagingEnabled = true" in CORE
    and "$0.bounces = true" in CORE
    and "if let originalImage {\n                    Image(uiImage: originalImage)" in CORE
    and ".scaledToFit()" in CORE
    and "RemoteImage(path: path, mode: .fit, maxSide: 4096)" in CORE
    and ".task(id: path)" in CORE
    and "LocalStore.read(path)" in CORE
    and "UIImage(data: data)" in CORE
    and "ZoomableRemoteImage(path: paths[index])" in CORE
    and "private func toggleChrome()" in CORE
    and ".statusBarHidden(true)" in CORE
    and ".persistentSystemOverlays(.hidden)" in CORE
    and "guard let img = data.flatMap(UIImage.init(data:))" in CORE
    and "ImageStore.shared.getBestAvailable(path)" in CORE,
    "the full-screen image viewer must preserve aspect ratio with native paging",
)
require(
    ".statusBarHidden(true)" in VIDEO
    and ".persistentSystemOverlays(.hidden)" in VIDEO
    and "v.playerLayer.videoGravity = .resizeAspect" in PIP
    and "PlayerLayerView(player: player)" in MALL
    and ".scaledToFit()" in CORE[
        CORE.index("struct ZoomableRemoteImage"):
        CORE.index("struct PhotoPager")
    ],
    "image and video viewers must fill the complete screen while preserving aspect ratio",
)
require(
    "GlassBackground(" not in COMPOSER
    and COMPOSER.count("NativeMediaGlassSurface(") >= 4,
    "full-screen composer controls must use native system glass",
)
require(
    "GlassBackground(" not in PANELS
    and PANELS.count("NativeMediaGlassSurface(") >= 3,
    "emoji and attachment panels must use native system glass",
)
require(
    "python3 tools/verify-media-viewer-glass.py" in WORKFLOW,
    "media viewer glass regression must run in the iOS gate",
)

print("media-viewer-glass: passed")
