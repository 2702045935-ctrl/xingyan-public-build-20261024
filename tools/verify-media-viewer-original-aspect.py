#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
VIEWER = (ROOT / "Sources" / "IOS27MediaViewer.swift").read_text(
    encoding="utf-8"
)
PIP = (
    ROOT / "Modules" / "VideoFeature" / "PiPPlayer.swift"
).read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(message)


viewer = CORE[
    CORE.index("struct ZoomableRemoteImage"):
    CORE.index("struct PhotoPager")
]

require(
    "Image(uiImage: originalImage)" in viewer
    and "Self.fittedSize(" in viewer
    and "min(\n            viewport.width / source.width,\n"
        "            viewport.height / source.height\n"
        "        )" in viewer
    and ".scaledToFit()" in viewer
    and ".interpolation(.high)" in viewer
    and ".antialiased(true)" in viewer
    and ".scaledToFill()" not in viewer,
    "the full-screen image viewer must preserve source ratio and high-quality scaling",
)
require(
    "RemoteImage(path: path, mode: .fit, maxSide: 4096)" in viewer,
    "the image viewer fallback must also use aspect-fit",
)
require(
    "Color.black.ignoresSafeArea()" in CORE[
        CORE.index("struct PhotoPager"):
        CORE.index("private var topBar", CORE.index("struct PhotoPager"))
    ],
    "aspect-fit media must sit on a full-screen black canvas",
)
require(
    ".resizeAspect" in PIP
    and ".resizeAspectFill" not in PIP,
    "the full-screen video layer must preserve the encoded video aspect ratio",
)
require(
    "TabView(selection: $index)" in CORE
    and "ForEach(paths.indices, id: \\.self)" in CORE
    and ".tabViewStyle(.page(indexDisplayMode: .never))" in CORE
    and "ZoomableRemoteImage(path: paths[page])" in CORE,
    "left and right photo paging must create one native page for every "
    "image in the complete moment image array",
)
require(
    "preferredPeakBitRate = 0" in (
        ROOT / "Modules" / "StreamingCore" / "StreamingCore.swift"
    ).read_text(encoding="utf-8")
    and "preferredMaximumResolution = CGSize(" in (
        ROOT / "Modules" / "StreamingCore" / "StreamingCore.swift"
    ).read_text(encoding="utf-8")
    and "preferredForwardBufferDuration = 3" in (
        ROOT / "Modules" / "StreamingCore" / "StreamingCore.swift"
    ).read_text(encoding="utf-8")
    and "playerLayer.contentsScale = UIScreen.main.scale" in PIP,
    "video playback must request the highest source quality and native screen scale",
)
require(
    "PiPHostView(player: p, box: pip)\n                        .ignoresSafeArea()" in
    (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8"),
    "the aspect-fit video layer must remain full screen",
)
require(
    "IOS27PhotoPager" in VIEWER
    and "IOS27ZoomableImage" in VIEWER
    and "RemoteImage(\n                        path: path,\n                        mode: .fit,\n                        maxSide: 4096\n                    )" in VIEWER
    and ".scaledToFit()" in VIEWER
    and "private func fittedSize(" in VIEWER
    and "scaleEffect(scale)" in VIEWER
    and "SpatialTapGesture(count: 2)" in VIEWER,
    "the iOS 27 image viewer must keep native aspect-fit decoding, "
    "high-resolution loading, pinch zoom and double-tap zoom",
)

print("media-viewer-original-aspect: passed")
