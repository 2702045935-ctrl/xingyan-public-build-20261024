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
NOTIFY = (ROOT / "Sources" / "InAppGroupNotification.swift").read_text(
    encoding="utf-8"
)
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
legacy_material = NAV[
    NAV.index("private var nativeMaterialSurface"):
    NAV.index("private var liquidGlassSurface")
]
require(
    "if #available(iOS 26.0, *) {\n            liquidGlassSurface\n"
    "        } else {\n            nativeMaterialSurface\n        }" in NAV
    and "NativeMediaGlassMaterial(" in legacy_material
    and "UIBlurEffect(style:" in NAV
    and "if #available(iOS 26.0, *) {\n        let glass = UIGlassEffect" in NAV
    and "LinearGradient(" not in legacy_material
    and "Color(hex: 0x080A0C)" not in legacy_material,
    "iOS 26 must use native Liquid Glass while earlier systems use a real "
    "UIBlurEffect material with a neutral hairline and no simulated glass "
    "highlight or veil",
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
    and "struct VideoPlayerSheet" in VIDEO
    and "private var videoTopBar" in VIDEO
    and "private var videoPlaybackBar" in VIDEO
    and "private var videoActionBar" in VIDEO
    and "private var scrubBar" in VIDEO
    and "NativeMediaGlassSurface(" in VIDEO
    and "AnyShape(Capsule(style: .continuous))" in VIDEO
    and "interactive: true" in VIDEO
    and "ApplePhotoGlassPressStyle()" in VIDEO
    and "NativeMediaGlassSurface()" in VIDEO
    and "NativeMediaGlassCircleBackground()" in VIDEO
    and "GlassBackground(" not in VIDEO,
    "photo and video viewer controls must float with native glass: top "
    "circular controls, a compact playback/scrubber capsule and an icon-only "
    "bottom action capsule with restrained press feedback",
)
require(
    "NativeMediaGlassSurface(" in CHAT
    and "clear: true" in CHAT
    and "private struct ChatHeaderGlassGroup" in CHAT
    and "showsEdge: true" in CHAT,
    "chat chrome must use native material without duplicate glass controls",
)
require(
    "@State private var chromeVisible = false" in CORE
    and "onChromeVisibilityChange?(false)" in CORE
    and "TabView(selection: $index)" in CORE
    and ".tabViewStyle(.page(indexDisplayMode: .never))" in CORE
    and "if let originalImage {\n                    Image(uiImage: originalImage)" in CORE
    and ".scaledToFit()" in CORE
    and "RemoteImage(path: path, mode: .fit, maxSide: 4096)" in CORE
    and ".task(id: path)" in CORE
    and "LocalStore.read(path)" in CORE
    and "UIImage(data: data)" in CORE
    and "ZoomableRemoteImage(path: paths[page])" in CORE
    and "private func toggleChrome()" in CORE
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
    and COMPOSER.count("NativeMediaGlassSurface(") >= 4
    and COMPOSER.count("if #available(iOS 26.0, *)") >= 3
    and "LinearGradient(" in COMPOSER[
        COMPOSER.index("if #available(iOS 26.0, *)", COMPOSER.index("private var editor")):
        COMPOSER.index("private var footer")
    ],
    "full-screen composer controls must use native system glass and reserve "
    "simulated specular gradients for iOS 26",
)
require(
    "GlassBackground(" not in PANELS
    and PANELS.count("NativeMediaGlassSurface(") >= 3,
    "emoji and attachment panels must use native system glass",
)
require(
    "if #available(iOS 26.0, *) {\n                    RoundedRectangle(cornerRadius: 24"
    in NOTIFY
    and "NativeMediaGlassSurface(" in NOTIFY,
    "the floating group notification must use system material below iOS 26 "
    "without drawing a simulated glass highlight",
)
require(
    "python3 tools/verify-media-viewer-glass.py" in WORKFLOW,
    "media viewer glass regression must run in the iOS gate",
)

print("media-viewer-glass: passed")
