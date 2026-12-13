#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CAMERA = (ROOT / "Sources" / "NativeCameraView.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("native camera system verification failed: " + message)


require(
    CHAT.count("NativeCameraView(") >= 2
    and "CameraPicker(onPick:" not in CHAT
    and "CameraVideoPicker { url in" not in CHAT,
    "chat camera entrypoints must use the native camera kernel",
)
require(
    "private struct NativeZoomCompass: View" in CAMERA
    and "NativeZoomCompass(value: camera.zoomFactor" in CAMERA,
    "the native zoom scale must remain in place",
)
require(
    "private var cameraTopBar" in CAMERA
    and "private var cameraBottomShelf" in CAMERA
    and "private func cameraToolButton" in CAMERA
    and "NativeMediaGlassSurface(" in CAMERA
    and "interactive: true" in CAMERA
    and "private struct CameraControlPressStyle: ButtonStyle" in CAMERA
    and "xPressFeedback(" in CAMERA
    and "scale: 0.96" in CAMERA
    and ".easeOut(duration: XDesign.Motion.control)" in CAMERA
    and ".spring" not in CAMERA
    and "cameraControlGradient" not in CAMERA
    and "UISelectionFeedbackGenerator().selectionChanged()" in CAMERA
    and "Color(hex: 0xFFD60A)" in CAMERA
    and "private var cameraModePill" not in CAMERA
    and 'Image(systemName: "photo.on.rectangle")' in CAMERA
    and 'Image(systemName: "arrow.triangle.2.circlepath.camera")' in CAMERA
    and CAMERA.count("width: XDesign.Hit.minimum") >= 3
    and CAMERA.count("height: XDesign.Hit.minimum") >= 3
    and "NativeCameraPreview(session: camera.session)\n                        .ignoresSafeArea()\n                        .allowsHitTesting(false)" in CAMERA
    and "private func cameraInteractionLayer(_ geo: GeometryProxy)" in CAMERA
    and ".zIndex(10)" in CAMERA,
    "camera chrome must keep controls above one non-blocking preview interaction layer",
)
require(
    "import AVKit" in CAMERA
    and "import ImageIO" in CAMERA
    and "VideoPlayer(player: reviewPlayer)" in CAMERA
    and "UIApplication.shared.isIdleTimerDisabled = true" in CAMERA
    and "UISelectionFeedbackGenerator().selectionChanged()" in CAMERA,
    "the camera must keep the system preview, playback and tactile behaviours",
)
require(
    "AVVideoCodecType.jpeg" in CAMERA
    and "CGImageSourceCreateThumbnailAtIndex(" in CAMERA
    and "kCGImageSourceThumbnailMaxPixelSize: maxPixel" in CAMERA
    and "maxPixel: 2400" in CAMERA
    and "photoCaptureInFlight" in CAMERA
    and "maxPhotoQualityPrioritization" in CAMERA
    and "capturedPhotoData" in CAMERA
    and "onPick: (UIImage, Data)" in CAMERA
    and "sendNativeCameraPhoto" in CHAT
    and '"outbox-\\(id)-original.jpg"' in CHAT
    and "original: true" in CHAT
    and "sendRecordedVideo(url)" in CHAT
    and "sendMedia(.video(url, nil), live: false, original: true)" in CHAT
    and "skipServerTranscode: true" in CHAT,
    "captured photos and videos must retain and upload their original data",
)
require(
    "python3 tools/verify-native-camera-system.py" in WORKFLOW,
    "the native camera regression must run in the iOS gate",
)

print("native-camera-system: passed")
