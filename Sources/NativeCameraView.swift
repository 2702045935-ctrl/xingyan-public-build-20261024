import AVFoundation
import AVKit
import ImageIO
import SwiftUI
import UIKit

enum NativeCameraMode: String, CaseIterable, Identifiable {
    case photo
    case video

    var id: String { rawValue }
    var title: String { self == .photo ? Tr("照片") : Tr("视频") }
}

final class NativeCameraController: NSObject, ObservableObject {
    let session = AVCaptureSession()

    @Published private(set) var isReady = false
    @Published private(set) var denied = false
    @Published private(set) var microphoneDenied = false
    @Published private(set) var usingFront = false
    @Published private(set) var flashMode: AVCaptureDevice.FlashMode = .auto
    @Published private(set) var torchOn = false
    @Published private(set) var zoomFactor: CGFloat = 1
    @Published private(set) var maxZoom: CGFloat = 1
    @Published private(set) var isRecording = false
    @Published private(set) var recordingSeconds = 0
    @Published var capturedPhoto: UIImage?
    @Published var capturedPhotoData: Data?
    @Published var capturedVideo: URL?
    @Published var errorText = ""

    private let photoOutput = AVCapturePhotoOutput()
    private let movieOutput = AVCaptureMovieFileOutput()
    private let sessionQueue = DispatchQueue(label: "xingyan.native.camera")
    private var videoInput: AVCaptureDeviceInput?
    private var audioInput: AVCaptureDeviceInput?
    private var configured = false
    private var recordingTimer: Timer?
    private var photoCaptureInFlight = false

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureAndStart()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor in
                    guard let self else { return }
                    if granted { self.configureAndStart() }
                    else { self.denied = true }
                }
            }
        default:
            denied = true
        }
    }

    func stop() {
        recordingTimer?.invalidate()
        recordingTimer = nil
        sessionQueue.async { [session] in
            if session.isRunning { session.stopRunning() }
        }
    }

    func flip() {
        guard !isRecording else { return }
        replaceCamera()
    }

    func cycleFlash() {
        if torchOn {
            torchOn = false
            setTorch(false)
            flashMode = .auto
            return
        }
        switch flashMode {
        case .auto: flashMode = .on
        case .on: flashMode = .off
        case .off: flashMode = .auto
        @unknown default: flashMode = .auto
        }
    }

    var flashSymbol: String {
        if torchOn { return "bolt.fill" }
        switch flashMode {
        case .on: return "bolt.fill"
        case .off: return "bolt.slash.fill"
        default: return "bolt.badge.automatic.fill"
        }
    }

    func setZoom(_ zoom: CGFloat) {
        let factor = min(max(1, zoom), maxZoom)
        guard let device = currentDevice() else { return }
        do {
            try device.lockForConfiguration()
            device.videoZoomFactor = factor
            device.unlockForConfiguration()
            zoomFactor = factor
        } catch {
            errorText = Tr("无法调整缩放")
        }
    }

    func focus(at point: CGPoint) {
        guard point.x >= 0, point.x <= 1, point.y >= 0, point.y <= 1,
              let device = currentDevice() else { return }
        do {
            try device.lockForConfiguration()
            if device.isFocusPointOfInterestSupported {
                device.focusPointOfInterest = point
                device.focusMode = .autoFocus
            }
            if device.isExposurePointOfInterestSupported {
                device.exposurePointOfInterest = point
                device.exposureMode = .continuousAutoExposure
            }
            device.unlockForConfiguration()
            UISelectionFeedbackGenerator().selectionChanged()
        } catch { }
    }

    func capturePhoto() {
        guard isReady, !isRecording else { return }
        sessionQueue.async { [weak self] in
            guard let self else { return }
            guard !self.photoCaptureInFlight,
                  self.session.isRunning,
                  self.photoOutput.connection(with: .video) != nil else {
                return
            }
            self.photoCaptureInFlight = true
            let settings: AVCapturePhotoSettings
            if self.photoOutput.availablePhotoCodecTypes.contains(.jpeg) {
                settings = AVCapturePhotoSettings(format: [
                    AVVideoCodecKey: AVVideoCodecType.jpeg
                ])
            } else {
                settings = AVCapturePhotoSettings()
            }
            if let device = self.currentDevice(), device.hasFlash,
               self.photoOutput.supportedFlashModes.contains(self.flashMode) {
                settings.flashMode = self.flashMode
            }
            switch self.photoOutput.maxPhotoQualityPrioritization {
            case .quality:
                settings.photoQualityPrioritization = .quality
            case .balanced:
                settings.photoQualityPrioritization = .balanced
            default:
                settings.photoQualityPrioritization = .speed
            }
            if #available(iOS 16.0, *) {
                let maxDimensions = self.photoOutput.maxPhotoDimensions
                if maxDimensions.width > 0, maxDimensions.height > 0 {
                    settings.maxPhotoDimensions = maxDimensions
                }
            }
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    func toggleRecording() {
        if isRecording {
            movieOutput.stopRecording()
            return
        }
        guard isReady else { return }
        AVCaptureDevice.requestAccess(for: .audio) { [weak self] granted in
            Task { @MainActor in
                guard let self else { return }
                self.microphoneDenied = !granted
                self.beginRecording(withAudio: granted)
            }
        }
    }

    private func configureAndStart() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if !self.configured { self.configureSession() }
            guard self.configured else { return }
            if !self.session.isRunning { self.session.startRunning() }
            Task { @MainActor in self.isReady = true }
        }
    }

    private func configureSession() {
        session.beginConfiguration()
        if session.canSetSessionPreset(.hd4K3840x2160) {
            session.sessionPreset = .hd4K3840x2160
        } else if session.canSetSessionPreset(.hd1920x1080) {
            session.sessionPreset = .hd1920x1080
        } else {
            session.sessionPreset = .high
        }

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                   for: .video,
                                                   position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            Task { @MainActor in self.denied = true }
            return
        }
        session.addInput(input)
        videoInput = input

        if AVCaptureDevice.authorizationStatus(for: .audio) == .authorized,
           let audio = AVCaptureDevice.default(for: .audio),
           let audioInput = try? AVCaptureDeviceInput(device: audio),
           session.canAddInput(audioInput) {
            session.addInput(audioInput)
            self.audioInput = audioInput
        }

        guard session.canAddOutput(photoOutput), session.canAddOutput(movieOutput) else {
            session.commitConfiguration()
            Task { @MainActor in self.errorText = Tr("相机输出初始化失败") }
            return
        }
        session.addOutput(photoOutput)
        session.addOutput(movieOutput)
        configurePhotoQuality(for: device)
        movieOutput.maxRecordedDuration = CMTime(seconds: 60, preferredTimescale: 600)
        configureConnections()
        session.commitConfiguration()
        configured = true

        let maxZoom = min(10, device.activeFormat.videoMaxZoomFactor)
        Task { @MainActor in
            self.maxZoom = max(1, maxZoom)
            self.usingFront = false
        }
    }

    private func replaceCamera() {
        sessionQueue.async { [weak self] in
            guard let self, !self.isRecording else { return }
            let nextPosition: AVCaptureDevice.Position = self.currentDevice()?.position == .front
                ? .back : .front
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                       for: .video,
                                                       position: nextPosition),
                  let nextInput = try? AVCaptureDeviceInput(device: device) else { return }

            self.session.beginConfiguration()
            if let old = self.videoInput { self.session.removeInput(old) }
            if self.session.canAddInput(nextInput) {
                self.session.addInput(nextInput)
                self.videoInput = nextInput
            } else if let old = self.videoInput {
                self.session.addInput(old)
            }
            if self.session.canSetSessionPreset(.hd4K3840x2160) {
                self.session.sessionPreset = .hd4K3840x2160
            } else if self.session.canSetSessionPreset(.hd1920x1080) {
                self.session.sessionPreset = .hd1920x1080
            }
            self.configurePhotoQuality(for: device)
            self.configureConnections()
            self.session.commitConfiguration()
            let maxZoom = min(10, device.activeFormat.videoMaxZoomFactor)
            Task { @MainActor in
                self.usingFront = device.position == .front
                self.maxZoom = max(1, maxZoom)
                self.zoomFactor = 1
            }
        }
    }

    private func configureConnections() {
        for output in [photoOutput, movieOutput] {
            guard let connection = output.connection(with: .video) else { continue }
            if #available(iOS 17.0, *) {
                if connection.isVideoRotationAngleSupported(90) {
                    connection.videoRotationAngle = 90
                }
            } else {
                connection.videoOrientation = .portrait
            }
            if connection.isVideoMirroringSupported {
                connection.isVideoMirrored = currentDevice()?.position == .front
            }
            if output === movieOutput, connection.isVideoStabilizationSupported {
                connection.preferredVideoStabilizationMode = .auto
            }
        }
    }

    private func configurePhotoQuality(for device: AVCaptureDevice) {
        photoOutput.isHighResolutionCaptureEnabled = true
        guard #available(iOS 16.0, *) else { return }
        let serverSafe = device.activeFormat.supportedMaxPhotoDimensions.filter { size in
            let pixels = Int64(size.width) * Int64(size.height)
            return size.width <= 10_000 && size.height <= 10_000
                && pixels > 0 && pixels <= 38_000_000
        }
        if let largest = serverSafe.max(by: {
            Int64($0.width) * Int64($0.height) < Int64($1.width) * Int64($1.height)
        }) {
            photoOutput.maxPhotoDimensions = largest
        }
    }

    private func currentDevice() -> AVCaptureDevice? {
        videoInput?.device
    }

    private func setTorch(_ on: Bool) {
        guard let device = currentDevice(), device.hasTorch else { return }
        do {
            try device.lockForConfiguration()
            device.torchMode = on ? .on : .off
            device.unlockForConfiguration()
        } catch { }
    }

    private func beginRecording(withAudio: Bool) {
        guard !isRecording else { return }
        if !withAudio {
            errorText = Tr("视频将不包含声音，请在设置中开启麦克风")
        }
        let lightOn = flashMode == .on
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if withAudio, self.audioInput == nil,
               let audio = AVCaptureDevice.default(for: .audio),
               let input = try? AVCaptureDeviceInput(device: audio) {
                self.session.beginConfiguration()
                if self.session.canAddInput(input) {
                    self.session.addInput(input)
                    self.audioInput = input
                }
                self.session.commitConfiguration()
            }
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("xingyan-native-\(UUID().uuidString).mov")
            self.configureConnections()
            self.setTorch(lightOn)
            self.movieOutput.startRecording(to: url, recordingDelegate: self)
            Task { @MainActor in
                self.torchOn = lightOn
                self.isRecording = true
                self.recordingSeconds = 0
                self.recordingTimer?.invalidate()
                self.recordingTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                    Task { @MainActor in
                        guard let self, self.isRecording else { return }
                        self.recordingSeconds += 1
                        if self.recordingSeconds >= 60 { self.toggleRecording() }
                    }
                }
            }
        }
    }
}

extension NativeCameraController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        sessionQueue.async { [weak self] in
            self?.photoCaptureInFlight = false
        }
        guard error == nil,
              let data = photo.fileDataRepresentation(),
              let image = Self.previewImage(from: data, maxPixel: 2400) else {
            Task { @MainActor in
                self.errorText = Tr("照片保存失败")
            }
            return
        }
        Task { @MainActor in
            self.capturedPhotoData = data
            self.capturedPhoto = image
        }
    }

    private static func previewImage(from data: Data,
                                     maxPixel: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(
            data as CFData,
            [kCGImageSourceShouldCache: false] as CFDictionary
        ) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(
            source,
            0,
            options as CFDictionary
        ) else { return nil }
        return UIImage(cgImage: image)
    }
}

extension NativeCameraController: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput,
                    didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection],
                    error: Error?) {
        Task { @MainActor in
            self.isRecording = false
            self.recordingTimer?.invalidate()
            self.recordingTimer = nil
            self.setTorch(false)
            self.torchOn = false
            if error == nil || FileManager.default.fileExists(atPath: outputFileURL.path) {
                self.capturedVideo = outputFileURL
            } else {
                self.errorText = Tr("视频保存失败")
            }
        }
    }
}

private enum NativeCameraWatermark {
    private static let timeFormat: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy.MM.dd  HH:mm"
        return formatter
    }()

    static func apply(to image: UIImage) -> UIImage {
        guard image.size.width > 1, image.size.height > 1 else { return image }
        let sourceWidth = CGFloat(image.cgImage?.width ?? Int(image.size.width * image.scale))
        let sourceHeight = CGFloat(image.cgImage?.height ?? Int(image.size.height * image.scale))
        guard sourceWidth > 1, sourceHeight > 1 else { return image }
        let pixelSize = CGSize(width: sourceWidth, height: sourceHeight)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        format.preferredRange = .extended
        let renderer = UIGraphicsImageRenderer(size: pixelSize, format: format)
        return renderer.image { context in
            image.draw(in: CGRect(origin: .zero, size: pixelSize))

            let shortSide = min(pixelSize.width, pixelSize.height)
            let unit = max(0.72, min(1.65, shortSide / 1080))
            let margin = 26 * unit
            let cardHeight = 54 * unit
            let cardRadius = cardHeight / 2
            let brandSize = 13.2 * unit
            let detailSize = 9.8 * unit
            let baseDescriptor = UIFont.systemFont(ofSize: brandSize, weight: .semibold)
                .fontDescriptor
            let roundedDescriptor = baseDescriptor.withDesign(.rounded) ?? baseDescriptor
            let brandFont = UIFont(descriptor: roundedDescriptor, size: brandSize)
            let detailFont = UIFont.monospacedDigitSystemFont(ofSize: detailSize,
                                                              weight: .medium)
            let brand = "Star Chat" as NSString
            let time = timeFormat.string(from: Date()) as NSString
            let brandAttributes: [NSAttributedString.Key: Any] = [
                .font: brandFont,
                .foregroundColor: UIColor.white.withAlphaComponent(0.94),
                .kern: 0.1 * unit
            ]
            let timeAttributes: [NSAttributedString.Key: Any] = [
                .font: detailFont,
                .foregroundColor: UIColor.white.withAlphaComponent(0.60),
                .kern: 0.3 * unit
            ]
            let brandBox = brand.size(withAttributes: brandAttributes)
            let timeBox = time.size(withAttributes: timeAttributes)
            let textGap = 2.2 * unit
            let horizontalPad = 17 * unit
            let cardWidth = horizontalPad * 2 + max(brandBox.width, timeBox.width)
            let cardRect = CGRect(
                x: margin,
                y: pixelSize.height - margin - cardHeight,
                width: cardWidth,
                height: cardHeight
            )

            context.cgContext.saveGState()
            context.cgContext.setShadow(
                offset: CGSize(width: 0, height: 4 * unit),
                blur: 14 * unit,
                color: UIColor.black.withAlphaComponent(0.24).cgColor
            )
            let card = UIBezierPath(roundedRect: cardRect, cornerRadius: cardRadius)
            UIColor.black.withAlphaComponent(0.30).setFill()
            card.fill()
            context.cgContext.restoreGState()

            let glass = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [
                    UIColor.white.withAlphaComponent(0.14).cgColor,
                    UIColor.white.withAlphaComponent(0.025).cgColor
                ] as CFArray,
                locations: [0, 1]
            )
            if let glass {
                context.cgContext.saveGState()
                card.addClip()
                context.cgContext.drawLinearGradient(
                    glass,
                    start: CGPoint(x: cardRect.midX, y: cardRect.minY),
                    end: CGPoint(x: cardRect.midX, y: cardRect.maxY),
                    options: []
                )
                context.cgContext.restoreGState()
            }
            UIColor.white.withAlphaComponent(0.18).setStroke()
            card.lineWidth = 0.8 * unit
            card.stroke()

            let textX = cardRect.minX + horizontalPad
            let brandY = cardRect.midY - textGap / 2 - brandBox.height
            brand.draw(at: CGPoint(x: textX, y: brandY),
                       withAttributes: brandAttributes)
            time.draw(at: CGPoint(x: textX, y: cardRect.midY + textGap / 2),
                      withAttributes: timeAttributes)
        }
    }
}

struct NativeCameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.backgroundColor = .black
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.previewLayer.session = session
    }
}

private struct NativeZoomCompass: View {
    let value: CGFloat
    let maxValue: CGFloat
    let onChange: (CGFloat) -> Void

    @State private var lastTick = 1

    private var upper: CGFloat { max(1, min(10, maxValue)) }
    private var clampedValue: CGFloat { min(max(1, value), upper) }

    private var readout: String {
        if abs(clampedValue.rounded() - clampedValue) < 0.04 {
            return "\(Int(clampedValue.rounded()))×"
        }
        return String(format: "%.1f×", clampedValue)
    }

    var body: some View {
        VStack(spacing: 7) {
            Text(readout)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)

            GeometryReader { geo in
                let width = geo.size.width
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(Color.black.opacity(0.36))
                    Capsule(style: .continuous)
                        .stroke(Color.white.opacity(0.13), lineWidth: 0.7)

                    HStack(spacing: 0) {
                        ForEach(1...10, id: \.self) { mark in
                            let active = abs(clampedValue - CGFloat(mark)) < 0.22
                            VStack(spacing: 4) {
                                Capsule(style: .continuous)
                                    .fill(active ? Color.white : Color.white.opacity(0.28))
                                    .frame(width: active ? 2 : 1, height: active ? 13 : 7)
                                Text("\(mark)")
                                    .font(.system(size: mark == 10 ? 9.5 : 10,
                                                  weight: active ? .bold : .medium,
                                                  design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(active ? Color.white : Color.white.opacity(0.52))
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, 5)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .local)
                        .onChanged { gesture in
                            let inset: CGFloat = 13
                            let usable = max(1, width - inset * 2)
                            let x = min(max(gesture.location.x - inset, 0), usable)
                            let factor = 1 + (x / usable) * (upper - 1)
                            onChange(factor)
                            let tick = Int(factor.rounded())
                            if tick != lastTick {
                                lastTick = tick
                                UISelectionFeedbackGenerator().selectionChanged()
                            }
                        }
                )
            }
            .frame(height: 31)
        }
        .padding(.horizontal, 11)
        .padding(.top, 8)
        .padding(.bottom, 7)
        .frame(maxWidth: 342)
        .background(
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .fill(C.floatingSurface)
                .environment(\.colorScheme, .dark)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 0.7)
        }
        .shadow(color: .black.opacity(0.20), radius: 12, y: 5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Tr("变焦"))
        .accessibilityValue(readout)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                onChange(min(clampedValue + 0.5, upper))
            case .decrement:
                onChange(max(clampedValue - 0.5, 1))
            @unknown default:
                break
            }
        }
    }
}

private struct CameraControlPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.96,
                opacity: 0.82
            )
    }
}

struct NativeCameraView: View {
    let initialMode: NativeCameraMode
    let onPick: (UIImage, Data) -> Void
    let onVideo: (URL) -> Void
    let onClose: (() -> Void)?
    let showsCloseButton: Bool

    @Environment(\.dismiss) private var dismiss
    @StateObject private var camera = NativeCameraController()
    @State private var mode: NativeCameraMode
    @State private var selectedImage: UIImage?
    @State private var selectedPhotoData: Data?
    @State private var selectedVideo: URL?
    @State private var reviewPlayer: AVPlayer?
    @State private var showPhotoEditor = false
    @State private var showGrid = false
    @State private var focusPoint: CGPoint?
    @State private var zoomStart: CGFloat = 1
    @State private var flashOverlay = false

    init(initialMode: NativeCameraMode = .photo,
         onPick: @escaping (UIImage, Data) -> Void,
         onVideo: @escaping (URL) -> Void,
         onClose: (() -> Void)? = nil,
         showsCloseButton: Bool = true) {
        self.initialMode = initialMode
        self.onPick = onPick
        self.onVideo = onVideo
        self.onClose = onClose
        self.showsCloseButton = showsCloseButton
        _mode = State(initialValue: initialMode)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.ignoresSafeArea()

                if camera.denied {
                    permissionView
                } else {
                    NativeCameraPreview(session: camera.session)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)

                    cameraInteractionLayer(geo)

                    if showGrid { gridOverlay }

                    if let focusPoint {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .stroke(Color.yellow, lineWidth: 1.4)
                            .frame(width: 62, height: 62)
                            .position(focusPoint)
                            .transition(.scale(scale: 1.35).combined(with: .opacity))
                            .allowsHitTesting(false)
                    }

                    cameraChromeShade

                    VStack(spacing: 0) {
                        cameraTopBar
                        Spacer()
                        cameraBottomShelf
                    }
                    .padding(.top, max(10, geo.safeAreaInsets.top + 4))
                    .padding(.bottom, max(10, geo.safeAreaInsets.bottom + 6))
                    .padding(.horizontal, 18)
                    .zIndex(10)
                }

                if flashOverlay {
                    Color.white.opacity(0.88)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }

                if let image = selectedImage {
                    reviewImage(image)
                } else if let url = selectedVideo {
                    reviewVideo(url)
                }
            }
        }
        .statusBarHidden(true)
        .preferredColorScheme(.dark)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            camera.start()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            reviewPlayer?.pause()
            camera.stop()
        }
        .onChange(of: camera.capturedPhoto) { image in
            guard let image else { return }
            camera.stop()
            selectedPhotoData = camera.capturedPhotoData
            selectedImage = image
            camera.capturedPhoto = nil
            camera.capturedPhotoData = nil
            DispatchQueue.main.async {
                showPhotoEditor = true
            }
        }
        .onChange(of: camera.capturedVideo) { url in
            guard let url else { return }
            reviewPlayer?.pause()
            reviewPlayer = AVPlayer(url: url)
            selectedVideo = url
            camera.capturedVideo = nil
        }
        .alert(Tr("相机提示"), isPresented: Binding(
            get: { !camera.errorText.isEmpty },
            set: { if !$0 { camera.errorText = "" } }
        )) {
            Button(Tr("好")) { camera.errorText = "" }
        } message: {
            Text(camera.errorText)
        }
        .fullScreenCover(isPresented: $showPhotoEditor) {
            if let image = selectedImage {
                PhotoEditorView(image: image) { output in
                    selectedImage = output
                    selectedPhotoData = output.jpegData(
                        compressionQuality: 0.96
                    )
                    showPhotoEditor = false
                }
            }
        }
    }

    private func cameraInteractionLayer(_ geo: GeometryProxy) -> some View {
        Color.clear
            .contentShape(Rectangle())
            .simultaneousGesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onEnded { value in
                        focusPoint = value.location
                        let point = CGPoint(
                            x: value.location.x / max(1, geo.size.width),
                            y: value.location.y / max(1, geo.size.height)
                        )
                        camera.focus(at: point)
                        withAnimation(.easeOut(duration: 0.18)) {
                            focusPoint = value.location
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                            withAnimation(.easeOut(duration: 0.15)) {
                                focusPoint = nil
                            }
                        }
                    }
            )
            .simultaneousGesture(
                MagnificationGesture()
                    .onChanged { value in
                        camera.setZoom(zoomStart * value)
                    }
                    .onEnded { _ in zoomStart = camera.zoomFactor }
            )
            .accessibilityHidden(true)
    }

    private var cameraTopBar: some View {
        ZStack {
            HStack {
                if showsCloseButton {
                    cameraToolButton("xmark", accessibility: Tr("关闭相机")) {
                        close()
                    }
                } else {
                    Color.clear.frame(width: 44, height: 44)
                }
                Spacer()
                if !camera.isRecording {
                    HStack(spacing: 9) {
                        cameraToolButton(camera.flashSymbol,
                                         accessibility: Tr("闪光灯")) {
                            camera.cycleFlash()
                        }
                        cameraToolButton(showGrid ? "grid" : "grid.circle",
                                         accessibility: Tr("构图网格")) {
                            withAnimation(.easeOut(duration: 0.15)) {
                                showGrid.toggle()
                            }
                        }
                    }
                }
            }

            if camera.isRecording { recordingBadge }
        }
    }

    private var cameraBottomShelf: some View {
        VStack(spacing: 12) {
            if !camera.isRecording {
                modeSwitcher
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            zoomBadge

            HStack {
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    AlbumPicker.present { image in
                        guard let data = image.jpegData(compressionQuality: 1) else {
                            SystemHaptics.error()
                            return
                        }
                        camera.stop()
                        onPick(image, data)
                        complete()
                    }
                } label: {
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 21, weight: .medium))
                        .foregroundStyle(.white)
                    .frame(
                        width: XDesign.Hit.minimum,
                        height: XDesign.Hit.minimum
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(CameraControlPressStyle())
                .disabled(camera.isRecording)
                .opacity(camera.isRecording ? 0 : 1)
                .accessibilityLabel(Tr("从相册选择"))

                Spacer()

                Button {
                    if mode == .photo { takePhoto() }
                    else { camera.toggleRecording() }
                } label: {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.97), lineWidth: 4)
                            .frame(width: 82, height: 82)
                            .shadow(color: .black.opacity(0.24),
                                    radius: 7, y: 2)
                        if mode == .photo {
                            Circle()
                                .fill(Color.white)
                                .frame(width: 68, height: 68)
                                .transition(.scale(scale: 0.82).combined(with: .opacity))
                        } else {
                            Circle()
                                .fill(Color.red)
                                .frame(width: 68, height: 68)
                            RoundedRectangle(cornerRadius: camera.isRecording ? 6 : 34,
                                             style: .continuous)
                                .fill(Color.white)
                                .frame(width: camera.isRecording ? 27 : 34,
                                       height: camera.isRecording ? 27 : 34)
                        }
                    }
                }
                .buttonStyle(CameraControlPressStyle())
                .accessibilityLabel(mode == .photo ? Tr("拍照") : Tr("录制视频"))

                Spacer()

                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    camera.flip()
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath.camera")
                        .font(.system(size: 21, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(
                            width: XDesign.Hit.minimum,
                            height: XDesign.Hit.minimum
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(CameraControlPressStyle())
                .disabled(camera.isRecording)
                .opacity(camera.isRecording ? 0 : 1)
                .accessibilityLabel(Tr("切换摄像头"))
            }
            .frame(height: 82)
            .padding(.horizontal, 6)
        }
        .padding(.top, 10)
        .padding(.bottom, 2)
        .animation(
            .easeOut(duration: XDesign.Motion.control),
            value: camera.isRecording
        )
    }

    private var modeSwitcher: some View {
        HStack(spacing: 30) {
            ForEach(NativeCameraMode.allCases) { item in
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(.easeOut(duration: XDesign.Motion.control)) {
                        mode = item
                    }
                } label: {
                    VStack(spacing: 6) {
                        Text(item.title)
                            .font(XDesign.font(.sectionTitle))
                            .foregroundStyle(mode == item
                                             ? Color.white
                                             : Color.white.opacity(0.56))
                        Capsule(style: .continuous)
                            .fill(mode == item
                                  ? Color(hex: 0xFFD60A)
                                  : Color.clear)
                            .frame(width: 22, height: 2.5)
                    }
                    .frame(
                        minWidth: 66,
                        minHeight: XDesign.Hit.minimum
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(CameraControlPressStyle())
                .accessibilityAddTraits(mode == item ? .isSelected : [])
            }
        }
        .frame(height: XDesign.Hit.minimum)
    }

    private var cameraChromeShade: some View {
        VStack(spacing: 0) {
            LinearGradient(
                colors: [
                    Color.black.opacity(0.52),
                    Color.black.opacity(0.18),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 172)
            Spacer()
            LinearGradient(
                colors: [
                    Color.clear,
                    Color.black.opacity(0.24),
                    Color.black.opacity(0.58),
                    Color.black.opacity(0.84)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 360)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var zoomBadge: some View {
        NativeZoomCompass(value: camera.zoomFactor,
                          maxValue: camera.maxZoom) { value in
            zoomStart = value
            camera.setZoom(value)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 14)
    }

    private var recordingBadge: some View {
        HStack(spacing: 7) {
            Circle().fill(Color.red).frame(width: 8, height: 8)
            Text(String(format: "%02d:%02d",
                        camera.recordingSeconds / 60,
                        camera.recordingSeconds % 60))
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .frame(height: 30)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Capsule(style: .continuous)),
                interactive: false,
                showsEdge: true
            )
        }
        .overlay {
            Capsule(style: .continuous)
                .stroke(Color.white.opacity(0.13), lineWidth: 0.7)
        }
    }

    private var gridOverlay: some View {
        GeometryReader { geo in
            Path { path in
                for i in 1...2 {
                    let x = geo.size.width * CGFloat(i) / 3
                    let y = geo.size.height * CGFloat(i) / 3
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: geo.size.height))
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: geo.size.width, y: y))
                }
            }
            .stroke(Color.white.opacity(0.28), lineWidth: 0.7)
        }
        .allowsHitTesting(false)
    }

    private var permissionView: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.fill")
                .font(.system(size: 34, weight: .medium))
            Text(Tr("需要相机权限"))
                .font(.title3.weight(.semibold))
            Text(Tr("到系统设置中允许星言使用相机后再回来"))
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button(Tr("打开设置")) {
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                UIApplication.shared.open(url)
            }
            .font(.headline)
            .foregroundStyle(.white)
            .frame(width: 180, height: 44)
            .background(Capsule().fill(Color.blue))
            if showsCloseButton {
                Button(Tr("关闭")) { close() }
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .foregroundStyle(.white)
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }

    private func reviewImage(_ image: UIImage) -> some View {
        VStack(spacing: 0) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black)
            reviewActions(allowsEditing: true) {
                selectedImage = nil
                selectedPhotoData = nil
                camera.start()
            } onUse: {
                guard let data = selectedPhotoData
                    ?? image.jpegData(compressionQuality: 1) else { return }
                camera.stop()
                onPick(image, data)
                complete()
            }
        }
        .background(Color.black.ignoresSafeArea())
    }

    private func reviewVideo(_ url: URL) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let reviewPlayer {
                VideoPlayer(player: reviewPlayer)
                    .ignoresSafeArea()
            } else {
                ProgressView()
                    .tint(.white)
            }

            VStack {
                Spacer()
                reviewActions {
                    reviewPlayer?.pause()
                    reviewPlayer = nil
                    try? FileManager.default.removeItem(at: url)
                    selectedVideo = nil
                    camera.start()
                } onUse: {
                    reviewPlayer?.pause()
                    reviewPlayer = nil
                    camera.stop()
                    onVideo(url)
                    complete()
                }
            }
        }
    }

    private func reviewActions(
        allowsEditing: Bool = false,
        onRetake: @escaping () -> Void,
        onUse: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 12) {
            Button(Tr("重拍"), action: onRetake)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background {
                    NativeMediaGlassSurface(
                        shape: AnyShape(Capsule(style: .continuous)),
                        interactive: true,
                        showsEdge: true
                    )
                }
                .overlay {
                    Capsule(style: .continuous)
                        .stroke(Color.white.opacity(0.14), lineWidth: 0.7)
                }
            if allowsEditing {
                Button {
                    SystemHaptics.soft()
                    showPhotoEditor = true
                } label: {
                    Label(
                        Tr("编辑"),
                        systemImage: "slider.horizontal.3"
                    )
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background {
                        NativeMediaGlassSurface(
                            shape: AnyShape(
                                Capsule(style: .continuous)
                            ),
                            interactive: true,
                            showsEdge: true
                        )
                    }
                    .overlay {
                        Capsule(style: .continuous)
                            .stroke(
                                Color.white.opacity(0.14),
                                lineWidth: 0.7
                            )
                    }
                }
                .accessibilityHint(
                    Tr("使用与相册一致的滤镜、美颜和调整")
                )
            }
            Button(Tr("使用"), action: onUse)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(Capsule(style: .continuous).fill(C.green))
        }
        .buttonStyle(CameraControlPressStyle())
        .padding(.horizontal, 18)
        .padding(.vertical, 18)
        .background {
            LinearGradient(
                colors: [
                    Color.black.opacity(0.74),
                    Color.black
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        }
    }

    private func cameraToolButton(_ symbol: String,
                                  accessibility: String,
                                  action: @escaping () -> Void) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.white)
                .frame(
                    width: XDesign.Hit.minimum,
                    height: XDesign.Hit.minimum
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(CameraControlPressStyle())
        .accessibilityLabel(accessibility)
    }

    private func takePhoto() {
        flashOverlay = true
        withAnimation(.easeOut(duration: 0.1)) { flashOverlay = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
            withAnimation(.easeIn(duration: 0.14)) { flashOverlay = false }
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        camera.capturePhoto()
    }

    private func close() {
        camera.stop()
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }

    private func complete() {
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }
}
