#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
NAV = (ROOT / "Sources" / "NavGlass.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
VIDEO = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8")
VIEWER = (ROOT / "Sources" / "IOS27MediaViewer.swift").read_text(
    encoding="utf-8"
)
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
    and "UIBlurEffect(style: dark" in NAV
    and "struct NativeMediaGlassSurface: View" in NAV
    and "var shape: AnyShape = AnyShape(Capsule(style: .continuous))" in NAV
    and "var liquid = true" in NAV
    and "glassEffect(" not in NAV
    and "struct NativeMediaGlassCircleBackground" in NAV,
    "viewer controls must share one native system glass component",
)
legacy_material = NAV[
    NAV.index("private var usesLiquidGlass"):
    NAV.index("struct NativeMediaGlassCircleBackground")
]
require(
    "var body: some View {\n        materialSurface\n    }" in NAV
    and "NativeMediaGlassMaterial(" in legacy_material
    and "UIBlurEffect(style:" in NAV
    and "liquid: usesLiquidGlass" in legacy_material
    and "UIGlassEffect(" not in legacy_material
    and "LinearGradient(" not in legacy_material
    and "Color(hex: 0x080A0C)" not in legacy_material,
    "media and general controls must resolve to native UIGlassEffect on "
    "iOS 26 and newer while older systems fall back to UIBlurEffect",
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
    "NativeMediaGlassSurface(" in VIDEO
    and "shape: AnyShape(" in VIDEO
    and "RoundedRectangle(" in VIDEO
    and "struct VideoPlayerSheet" in VIDEO
    and "private var videoTopBar" in VIDEO
    and "private var videoPlaybackBar" in VIDEO
    and "private var videoActionBar" in VIDEO
    and "private var scrubBar" in VIDEO
    and "private var videoDismissGesture" in VIDEO
    and ".scaleEffect(dismissScale)" in VIDEO
    and "clear: true" in VIDEO
    and "ApplePhotoGlassPressStyle()" in VIDEO
    and "autoHideControls()" in VIDEO
    and "GlassBackground(" not in VIDEO,
    "iOS 27 video viewer controls must float in clear native Liquid Glass, "
    "support interactive swipe-down dismiss, keep a compact playback/scrubber "
    "capsule and auto-hide only while playing",
)
require(
    "struct IOS27PhotoPager: View" in VIEWER
    and "private var dismissGesture: some Gesture" in VIEWER
    and "private var topBar: some View" in VIEWER
    and "private var actionBar: some View" in VIEWER
    and "struct IOS27ZoomableImage: View" in VIEWER
    and "SpatialTapGesture(count: 2)" in VIEWER
    and "MagnificationGesture()" in VIEWER
    and "TabView(selection: $index)" in VIEWER
    and ".tabViewStyle(.page(indexDisplayMode: .never))" in VIEWER
    and "ForEach(paths.indices, id: \\.self)" in VIEWER
    and "NativeMediaGlassSurface(" in VIEWER
    and "Color.black.opacity(0.52)" in VIEWER
    and "clear: false" in VIEWER
    and "tint: Color.black.opacity(0.26)" in VIEWER
    and "veilStrength: 0.20" in VIEWER
    and ".environment(\\.colorScheme, .dark)" in VIEWER
    and "private func scheduleChromeHide()" in VIEWER
    and "private func clamped(" in VIEWER
    and ".persistentSystemOverlays(.hidden)" in VIEWER,
    "iOS 27 Photos viewer must use an edge-to-edge native pager, "
    "pinch/double-tap zoom, swipe-down dismissal, auto-hiding Liquid Glass "
    "chrome over Photos-style dark scrims and aspect-fit high-resolution "
    "imagery so controls remain legible on every image brightness",
)
require(
    "import Photos" in VIEWER
    and "enum PhotoAlbumBatchSaver" in VIEWER
    and "static func requestAddAccess() async -> Bool" in VIEWER
    and "static func save(path: String) async -> Bool" in VIEWER
    and "PHAssetCreationRequest.forAsset()" in VIEWER
    and "request.addResource(" in VIEWER
    and "PHPhotoLibrary.shared().performChanges" in VIEWER
    and "private func saveAll()" in VIEWER
    and VIEWER.count("PhotoAlbumBatchSaver.save(path: path)") >= 2
    and "\"\\(Tr(\"正在保存\")) \\(offset + 1) / \\(paths.count)\""
    in VIEWER
    and 'systemImage: "photo.stack"' in VIEWER
    and "private func saveAll()" in CORE
    and "PhotoAlbumBatchSaver.requestAddAccess()" in CORE
    and "PhotoAlbumBatchSaver.save(path: path)" in CORE
    and "savingAll ? Tr(\"保存中\") : Tr(\"保存全部\")" in CORE,
    "multi-image viewers must offer one-tap save-all through sequential "
    "Photos export with add-only authorization and bounded image memory",
)
require(
    "private var messagesChatHeader: some View" in CHAT
    and "return ZStack(alignment: .top)" in CHAT
    and "messagesChatAvatar" in CHAT
    and "ChatHeaderGlassGroup" not in CHAT
    and "NativeFrostedHeaderMaterial(chrome: prominent)" not in CHAT,
    "chat chrome must use direct Messages controls without duplicate glass "
    "capsules; the media viewer keeps its own native glass surfaces",
)
require(
    "@State private var chromeVisible = false" in CORE
    and "onChromeVisibilityChange?(false)" in CORE
    and "TabView(selection: $index)" in CORE
    and ".tabViewStyle(.page(indexDisplayMode: .never))" in CORE
    and "if let originalImage {" in CORE
    and "Self.fittedSize(" in CORE
    and ".frame(width: fitted.width, height: fitted.height)" in CORE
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
    and "NativeMediaGlassSurface(" in COMPOSER
    and "shape: AnyShape(editorShape)" in COMPOSER
    and "interactive: true" in COMPOSER
    and 'id: "composer-expanded-surface"' in COMPOSER
    and "UIGlassEffect(" not in COMPOSER,
    "the full-screen composer editor must use native system glass; page-tint "
    "and send-button gradients must not simulate a second glass material",
)
require(
    "GlassBackground(" not in PANELS
    and "struct NativeUltraThinFrostedSurface" in NAV
    and "NativeMediaGlassMaterial(\n"
        "                    interactive: interactive,\n"
        "                    clear: true,\n"
        "                    tint: nil\n"
        "                )" in NAV
    and PANELS.count("NativeUltraThinFrostedSurface(") >= 3
    and "interactive: interactive" in PANELS
    and "adaptiveLight: true" in PANELS,
    "emoji panel and composer family must use the shared native iOS 27 "
    "glass surface, selecting adaptive regular glass on white/light "
    "backgrounds and clear glass only in dark appearance",
)
require(
    "NativeMediaGlassSurface(" in NOTIFY
    and "if #available(iOS 26.0, *)" not in NOTIFY
    and "veilStrength: scheme == .dark ? 0.27 : 0.18" in NOTIFY,
    "the floating group notification must use native frosted material on every "
    "iOS version without a simulated glass highlight",
)
require(
    "python3 tools/verify-media-viewer-glass.py" in WORKFLOW,
    "media viewer glass regression must run in the iOS gate",
)

print("media-viewer-glass: passed")
