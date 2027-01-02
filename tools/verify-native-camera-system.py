#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CAMERA = (ROOT / "Sources" / "NativeCameraView.swift").read_text(encoding="utf-8")
EDITOR = (ROOT / "Sources" / "PhotoEditor.swift").read_text(encoding="utf-8")
MEDIA = (ROOT / "Sources" / "MediaPicker.swift").read_text(encoding="utf-8")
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
capture_callback = CAMERA[
    CAMERA.index(".onChange(of: camera.capturedPhoto)"):
    CAMERA.index(".onChange(of: camera.capturedVideo)")
]
require(
    "AVVideoCodecType.jpeg" in CAMERA
    and "CGImageSourceCreateThumbnailAtIndex(" in CAMERA
    and "kCGImageSourceThumbnailMaxPixelSize: maxPixel" in CAMERA
    and "maxPixel: 2400" in CAMERA
    and "photoCaptureInFlight" in CAMERA
    and "maxPhotoQualityPrioritization" in CAMERA
    and "capturedPhotoData" in CAMERA
    and "onPick: (UIImage, Data)" in CAMERA
    and "reviewActions(allowsEditing: true)" in CAMERA
    and "showPhotoEditor = true" in CAMERA
    and "camera.stop()" in capture_callback
    and "selectedImage = image" in capture_callback
    and "DispatchQueue.main.async {\n"
        "                showPhotoEditor = true\n"
        "            }" in capture_callback
    and "PhotoEditorView(image: image)" in CAMERA
    and "selectedPhotoData = output.jpegData(" in CAMERA
    and "sendNativeCameraPhoto" in CHAT
    and '"outbox-\\(id)-original.jpg"' in CHAT
    and "original: true" in CHAT
    and "sendRecordedVideo(url)" in CHAT
    and "sendMedia(.video(url, nil), live: false, original: true)" in CHAT
    and "skipServerTranscode: true" in CHAT,
    "captured photos must automatically launch the same native Photos-style "
    "editor as library picks, while keeping the manual Edit entry, retaining "
    "the edited image and upload data; videos retain playback and original "
    "upload behaviour",
)
require(
    "private enum PhotoEditorVisual" in EDITOR
    and "static let accent = Color(hex: 0xFFD60A)" in EDITOR
    and 'Text(Tr("取消"))' in EDITOR
    and 'Text(exporting ? Tr("照片处理中…") : Tr("完成"))' in EDITOR
    and "@State private var preset: PhotoEditPreset = .original" in EDITOR
    and "@State private var settings = PhotoEditSettings.neutral" in EDITOR
    and "case exposure" in EDITOR
    and "case highlights" in EDITOR
    and "case shadows" in EDITOR
    and "case warmth" in EDITOR
    and "case vibrance" in EDITOR
    and 'filter("CIHighlightShadowAdjust"' in EDITOR
    and 'filter("CITemperatureAndTint"' in EDITOR
    and 'filter("CIVibrance"' in EDITOR
    and "minimumDuration: 0.08" in EDITOR
    and 'accessibilityHint(Tr("按住查看原图"))' in EDITOR
    and "NativeMediaGlassSurface(" in EDITOR
    and "shape: AnyShape(Rectangle())" in EDITOR
    and "clear: true" in EDITOR
    and "liquid: true" in EDITOR
    and "Slider(value: value, in: range)\n                .tint(PhotoEditorVisual.accent)"
    in EDITOR
    and ".interactiveSpring(" in EDITOR
    and "XDesignPressStyle(" in EDITOR
    and "SystemHaptics.selection()" in EDITOR
    and "SystemHaptics.medium()" in EDITOR
    and "SystemHaptics.success()" in EDITOR
    and ".buttonStyle(.plain)" not in EDITOR
    and "C.green" not in EDITOR,
    "the captured-photo editor must open neutral like Photos and use its native "
    "hierarchy: "
    "immersive black canvas, cancel/done top bar, press-and-hold original "
    "comparison, yellow tool selection, real iOS 27 Liquid Glass tray, "
    "core Photos exposure/highlight/shadow/warmth/vibrance adjustments, "
    "native spring selection and native sliders",
)
require(
    "MediaSendSheet" in MEDIA
    and 'Label(Tr("编辑"), systemImage: "slider.horizontal.3")' in MEDIA
    and "NativeMediaGlassSurface(" in MEDIA
    and "XDesignPressStyle(scale: 0.94)" in MEDIA
    and "SystemHaptics.soft()" in MEDIA,
    "the post-capture edit entry must use the same native glass button and "
    "touch response as Photos",
)
require(
    "python3 tools/verify-native-camera-system.py" in WORKFLOW,
    "the native camera regression must run in the iOS gate",
)

print("native-camera-system: passed")
