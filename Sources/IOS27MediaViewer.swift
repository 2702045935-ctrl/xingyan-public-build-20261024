import SwiftUI
import UIKit
import Photos
import AVFoundation

/// Bounded, sequential Photos export used by every multi-image viewer. Only
/// one decoded image is retained at a time so large galleries cannot spike
/// memory or block the main thread.
enum PhotoAlbumBatchSaver {
    static func requestAddAccess() async -> Bool {
        let status = await PHPhotoLibrary.requestAuthorization(
            for: .addOnly
        )
        return status == .authorized || status == .limited
    }

    /// Prefer the original file resource. Photos then imports the untouched
    /// bytes without decoding every full-resolution picture in app memory.
    static func save(path: String) async -> Bool {
        if let local = LocalStore.localURL(path),
           FileManager.default.fileExists(atPath: local.path) {
            if await write(fileURL: local) {
                return true
            }
            if let image = UIImage(contentsOfFile: local.path),
               await write(image) {
                return true
            }
        }

        var remoteData: Data?
        if let url = API.shared.assetURL(path) {
            remoteData = try? await API.shared.imageData(url)
        }
        if remoteData == nil {
            remoteData = await Task.detached(
                priority: .userInitiated
            ) {
                LocalStore.read(path)
            }.value
        }
        if let data = remoteData, !data.isEmpty {
            let ext = (path as NSString).pathExtension.isEmpty
                ? "jpg"
                : (path as NSString).pathExtension.lowercased()
            let temporary = FileManager.default.temporaryDirectory
                .appendingPathComponent(
                    "photo-save-\(UUID().uuidString).\(ext)"
                )
            defer { try? FileManager.default.removeItem(at: temporary) }
            let written = await Task.detached(
                priority: .userInitiated
            ) {
                (try? data.write(to: temporary, options: .atomic)) != nil
            }.value
            if written, await write(fileURL: temporary) {
                return true
            }
            if let image = UIImage(data: data), await write(image) {
                return true
            }
        }
        guard let cached = ImageStore.shared.getBestAvailable(path) else {
            return false
        }
        return await write(cached)
    }

    private static func write(fileURL: URL) async -> Bool {
        do {
            try await PHPhotoLibrary.shared().performChanges {
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(
                    with: .photo,
                    fileURL: fileURL,
                    options: nil
                )
            }
            return true
        } catch {
            return false
        }
    }

    private static func write(_ image: UIImage) async -> Bool {
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(
                    from: image
                )
            }
            return true
        } catch {
            return false
        }
    }
}

/// iOS 27 Photos-style full-screen media viewer. The image/video pixels stay
/// edge-to-edge; navigation and actions are independent native Liquid Glass
/// controls that fade out while browsing and return on tap.
struct IOS27PhotoPager: View {
    let paths: [String]
    let startIndex: Int

    var showActions: Bool = false
    var startsWithChromeVisible: Bool = false
    var autoHideChrome: Bool = true
    var onLongPress: (() -> Void)? = nil
    var onIndexChange: ((Int) -> Void)? = nil
    var onChromeVisibilityChange: ((Bool) -> Void)? = nil
    var onOpenDetails: (() -> Void)? = nil
    var onClose: () -> Void

    @EnvironmentObject private var app: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var index = 0
    @State private var chromeVisible = false
    @State private var hideChromeTask: Task<Void, Never>?
    @State private var saved = false
    @State private var savingOne = false
    @State private var savingAll = false
    @State private var savedMessage = ""
    @State private var showForward = false
    @State private var showShare = false
    @State private var shareItems: [Any] = []
    @State private var pageZoomed = false
    @State private var dismissOffset: CGFloat = 0

    private var currentPath: String? {
        paths.indices.contains(index) ? paths[index] : nil
    }

    private var dismissScale: CGFloat {
        max(0.84, 1 - max(0, dismissOffset) / 1_500)
    }

    private var dismissCornerRadius: CGFloat {
        min(30, max(0, dismissOffset / 8))
    }

    var body: some View {
        ZStack {
            Color.black
                .opacity(
                    max(
                        CGFloat(0.56),
                        CGFloat(1) - max(
                            CGFloat(0),
                            dismissOffset
                        ) / CGFloat(900)
                    )
                )
                .ignoresSafeArea()

            TabView(selection: $index) {
                ForEach(paths.indices, id: \.self) { page in
                    IOS27ZoomableImage(path: paths[page]) { zoomed in
                        if page == index {
                            pageZoomed = zoomed
                        }
                    }
                    .tag(page)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()
            .scaleEffect(dismissScale)
            .offset(y: dismissOffset)
            .clipShape(
                RoundedRectangle(
                    cornerRadius: dismissCornerRadius,
                    style: .continuous
                )
            )
            .shadow(
                color: .black.opacity(dismissOffset > 2 ? 0.48 : 0),
                radius: 28,
                y: 12
            )
            .simultaneousGesture(
                dismissGesture,
                including: pageZoomed ? .none : .all
            )
            .simultaneousGesture(
                TapGesture().onEnded {
                    if showActions {
                        toggleChrome()
                    } else {
                        closePager()
                    }
                }
            )
            .simultaneousGesture(
                LongPressGesture(minimumDuration: 0.42).onEnded { _ in
                    if let callback = onLongPress {
                        callback()
                    } else {
                        save(index)
                    }
                }
            )

            if showActions {
                VStack(spacing: 0) {
                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.52),
                            Color.black.opacity(0.22),
                            Color.clear
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: max(128, L.safeTop + 102))
                    Spacer(minLength: 0)
                    LinearGradient(
                        colors: [
                            Color.clear,
                            Color.black.opacity(0.16),
                            Color.black.opacity(0.52)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: max(154, L.safeBottom + 126))
                }
                .ignoresSafeArea()
                .opacity(chromeVisible ? 1 : 0)
                .allowsHitTesting(false)
                .animation(
                    reduceMotion
                        ? nil
                        : .easeInOut(duration: 0.20),
                    value: chromeVisible
                )
            }

            if showActions {
                VStack(spacing: 0) {
                    topBar
                    Spacer(minLength: 0)
                    if saved || savingAll {
                        savedPill
                            .padding(.bottom, 10)
                            .transition(
                                .opacity.combined(
                                    with: .scale(scale: 0.94)
                                )
                            )
                    }
                    if chromeVisible {
                        actionBar
                            .transition(
                                .opacity.combined(
                                    with: .move(edge: .bottom)
                                )
                            )
                    }
                }
                .opacity(chromeVisible ? 1 : 0)
                .allowsHitTesting(chromeVisible)
                .environment(\.colorScheme, .dark)
                .animation(
                    reduceMotion
                        ? nil
                        : .easeInOut(duration: 0.20),
                    value: chromeVisible
                )
            } else if !chromeVisible, paths.count > 1 {
                VStack {
                    Spacer(minLength: 0)
                    countPill
                        .padding(.bottom, max(26, L.safeBottom + 18))
                }
                .environment(\.colorScheme, .dark)
            }
        }
        .onAppear {
            index = min(
                max(0, startIndex),
                max(0, paths.count - 1)
            )
            chromeVisible = startsWithChromeVisible
            onChromeVisibilityChange?(chromeVisible)
            if chromeVisible && autoHideChrome {
                scheduleChromeHide()
            }
        }
        .onChange(of: index) { value in
            pageZoomed = false
            onIndexChange?(value)
            if showActions {
                revealChrome(autoHide: true)
            }
        }
        .onDisappear {
            hideChromeTask?.cancel()
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .sheet(isPresented: $showForward) {
            if let path = currentPath {
                ForwardPickerView(
                    items: [ForwardItem(kind: "image", content: path)]
                ) { }
                .environmentObject(app)
            }
        }
        .sheet(isPresented: $showShare) {
            ShareSheet(items: shareItems)
        }
    }

    private var dismissGesture: some Gesture {
        DragGesture(minimumDistance: 18)
            .onChanged { value in
                let dy = value.translation.height
                guard dy > 0,
                      abs(dy) > abs(value.translation.width) * 1.08 else {
                    return
                }
                if chromeVisible {
                    withAnimation(.easeOut(duration: 0.12)) {
                        chromeVisible = false
                    }
                    onChromeVisibilityChange?(false)
                }
                dismissOffset = dy
            }
            .onEnded { value in
                let dy = value.translation.height
                let projected = dy
                    + value.predictedEndTranslation.height * 0.18
                if dy > 110 || projected > 230 {
                    closePager()
                } else {
                    withAnimation(
                        .spring(
                            response: 0.34,
                            dampingFraction: 0.84,
                            blendDuration: 0.04
                        )
                    ) {
                        dismissOffset = 0
                    }
                }
            }
    }

    private var topBar: some View {
        ZStack {
            if paths.count > 1 {
                countPill
            }

            HStack(spacing: 0) {
                glassCircleButton(
                    "chevron.left",
                    label: Tr("返回")
                ) {
                    closePager()
                }

                Spacer(minLength: 0)

                Menu {
                    Button {
                        showForward = true
                    } label: {
                        Label(
                            Tr("转发"),
                            systemImage: "arrowshape.turn.up.right"
                        )
                    }
                    if paths.count > 1 {
                        Button {
                            saveAll()
                        } label: {
                            Label(
                                "\(Tr("保存全部")) \(paths.count) "
                                    + Tr("张"),
                                systemImage: "photo.stack"
                            )
                        }
                        .disabled(savingAll || savingOne)
                    }
                    Divider()
                    Button {
                        save(index)
                    } label: {
                        Label(
                            saved ? Tr("已保存") : Tr("保存"),
                            systemImage: saved
                                ? "checkmark"
                                : "arrow.down.to.line"
                        )
                    }
                    .disabled(savingAll || savingOne)
                    Button {
                        shareCurrent()
                    } label: {
                        Label(
                            Tr("分享"),
                            systemImage: "square.and.arrow.up"
                        )
                    }
                    if let onOpenDetails {
                        Divider()
                        Button {
                            onOpenDetails()
                        } label: {
                            Label(
                                Tr("阅读模式"),
                                systemImage: "info.circle"
                            )
                        }
                    }
                } label: {
                    glassCircleGlyph("ellipsis")
                }
                .buttonStyle(ApplePhotoGlassPressStyle())
                .accessibilityLabel(Tr("更多"))
            }
        }
        .padding(.leading, max(12, L.safeLeft + 12))
        .padding(.trailing, max(12, L.safeRight + 12))
        .padding(.top, max(8, L.safeTop + 2))
        .padding(.bottom, 10)
    }

    private var countPill: some View {
        Text("\(index + 1) / \(paths.count)")
            .font(systemTextFont(
                13.5,
                .semibold,
                relativeTo: .subheadline
            ))
            .foregroundStyle(.white.opacity(0.96))
            .monospacedDigit()
            .padding(.horizontal, 13)
            .frame(height: 36)
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(Capsule(style: .continuous)),
                    interactive: false,
                    showsEdge: true,
                    clear: false,
                    tint: Color.black.opacity(0.26),
                    veilStrength: 0.20
                )
            }
            .accessibilityLabel("\(index + 1) / \(paths.count)")
    }

    private var savedPill: some View {
        Text(
            savedMessage.isEmpty
                ? Tr("已保存到相册")
                : savedMessage
        )
            .font(systemTextFont(
                12.5,
                .medium,
                relativeTo: .footnote
            ))
            .foregroundStyle(.white.opacity(0.96))
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(Capsule(style: .continuous)),
                    interactive: false,
                    showsEdge: true,
                    clear: false,
                    tint: Color.black.opacity(0.26),
                    veilStrength: 0.20
                )
            }
    }

    private func glassCircleButton(
        _ symbol: String,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .contentShape(Circle())
                .background {
                    NativeMediaGlassSurface(
                        shape: AnyShape(Circle()),
                        interactive: true,
                        showsEdge: true,
                        clear: false,
                        tint: Color.black.opacity(0.26),
                        veilStrength: 0.20
                    )
                }
                .frame(width: 46, height: 46)
        }
        .buttonStyle(ApplePhotoGlassPressStyle())
        .accessibilityLabel(label)
    }

    private func glassCircleGlyph(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 42, height: 42)
            .contentShape(Circle())
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(Circle()),
                    interactive: true,
                    showsEdge: true,
                    clear: false,
                    tint: Color.black.opacity(0.26),
                    veilStrength: 0.20
                )
            }
            .frame(width: 46, height: 46)
    }

    private var actionBar: some View {
        HStack(spacing: 2) {
            actionButton(
                Tr("转发"),
                "arrowshape.turn.up.right"
            ) {
                showForward = true
            }
            actionButton(
                Tr("分享"),
                "square.and.arrow.up"
            ) {
                shareCurrent()
            }
            if paths.count > 1 {
                actionButton(
                    savingAll ? Tr("保存中") : Tr("保存全部"),
                    savingAll ? "hourglass" : "photo.stack"
                ) {
                    saveAll()
                }
                .disabled(savingAll || savingOne)
            } else {
                actionButton(
                    savingOne
                        ? Tr("保存中")
                        : (saved ? Tr("已保存") : Tr("保存")),
                    savingOne
                        ? "hourglass"
                        : (saved ? "checkmark" : "arrow.down.to.line")
                ) {
                    save(index)
                }
                .disabled(savingOne || savingAll)
            }
            if let onOpenDetails {
                actionButton(
                    Tr("阅读模式"),
                    "info.circle"
                ) {
                    onOpenDetails()
                }
            }
        }
        .padding(.horizontal, 7)
        .frame(height: 54)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Capsule(style: .continuous)),
                interactive: true,
                showsEdge: true,
                clear: false,
                tint: Color.black.opacity(0.26),
                veilStrength: 0.20
            )
        }
        .frame(maxWidth: onOpenDetails == nil ? 288 : 360)
        .padding(.leading, max(18, L.safeLeft + 18))
        .padding(.trailing, max(18, L.safeRight + 18))
        .padding(.bottom, max(10, L.safeBottom + 4))
    }

    private func actionButton(
        _ title: String,
        _ symbol: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .contentShape(Rectangle())
        }
        .buttonStyle(ApplePhotoGlassPressStyle())
        .accessibilityLabel(title)
    }

    private func closePager() {
        hideChromeTask?.cancel()
        onClose()
    }

    private func toggleChrome() {
        hideChromeTask?.cancel()
        withAnimation(.easeInOut(duration: 0.20)) {
            chromeVisible.toggle()
        }
        onChromeVisibilityChange?(chromeVisible)
        if chromeVisible {
            scheduleChromeHide()
        }
    }

    private func revealChrome(autoHide: Bool) {
        guard showActions else { return }
        withAnimation(.easeInOut(duration: 0.18)) {
            chromeVisible = true
        }
        onChromeVisibilityChange?(true)
        if autoHide, autoHideChrome {
            scheduleChromeHide()
        }
    }

    private func scheduleChromeHide() {
        hideChromeTask?.cancel()
        guard showActions, autoHideChrome else { return }
        hideChromeTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.24)) {
                chromeVisible = false
            }
            onChromeVisibilityChange?(false)
        }
    }

    private func save(_ i: Int) {
        guard paths.indices.contains(i),
              !savingOne,
              !savingAll else { return }
        let path = paths[i]
        savingOne = true
        Task {
            defer { savingOne = false }
            guard await PhotoAlbumBatchSaver.requestAddAccess() else {
                app.show(Tr("没有相册保存权限"))
                return
            }
            guard await PhotoAlbumBatchSaver.save(path: path) else {
                app.show(Tr("保存失败"))
                return
            }
            savingOne = false
            savedMessage = Tr("已保存到相册")
            withAnimation(.easeOut(duration: 0.18)) {
                saved = true
            }
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            withAnimation(.easeOut(duration: 0.18)) {
                saved = false
                savedMessage = ""
            }
        }
    }

    private func saveAll() {
        guard paths.count > 1,
              !savingAll,
              !savingOne else { return }
        savingAll = true
        savedMessage = "\(Tr("正在保存")) 0 / \(paths.count)"
        Task {
            guard await PhotoAlbumBatchSaver.requestAddAccess() else {
                savingAll = false
                savedMessage = ""
                app.show(Tr("没有相册保存权限"))
                return
            }
            var savedCount = 0
            for (offset, path) in paths.enumerated() {
                if Task.isCancelled { break }
                savedMessage =
                    "\(Tr("正在保存")) \(offset + 1) / \(paths.count)"
                if await PhotoAlbumBatchSaver.save(path: path) {
                    savedCount += 1
                }
            }
            savingAll = false
            guard savedCount > 0 else {
                savedMessage = ""
                app.show(Tr("保存失败"))
                return
            }
            if savedCount == paths.count {
                savedMessage =
                    "\(Tr("已保存到相册")) \(savedCount) \(Tr("张"))"
            } else {
                savedMessage =
                    "\(Tr("已保存到相册")) \(savedCount) / "
                    + "\(paths.count) \(Tr("张"))"
                app.show(Tr("部分照片保存失败，请重试"))
            }
            withAnimation(.easeOut(duration: 0.18)) {
                saved = true
            }
            try? await Task.sleep(nanoseconds: 2_400_000_000)
            withAnimation(.easeOut(duration: 0.18)) {
                saved = false
                savedMessage = ""
            }
        }
    }

    private func shareCurrent() {
        guard let path = currentPath else { return }
        Task {
            var items: [Any] = []
            var data = LocalStore.read(path)
            if data == nil, let url = API.shared.assetURL(path) {
                data = try? await API.shared.imageData(url)
            }
            if let data, !data.isEmpty {
                let ext = (path as NSString).pathExtension.isEmpty
                    ? "jpg"
                    : (path as NSString).pathExtension
                let file = FileManager.default.temporaryDirectory
                    .appendingPathComponent(
                        "share-\(UUID().uuidString).\(ext)"
                    )
                if (try? data.write(to: file)) != nil {
                    items = [file]
                }
            }
            if items.isEmpty,
               let image = ImageStore.shared.get(path)
                    ?? ImageStore.shared.getBestAvailable(path) {
                items = [image]
            }
            if items.isEmpty,
               let url = API.shared.assetURL(path) {
                items = [url]
            }
            guard !items.isEmpty else {
                app.show(Tr("这张图暂时分享不了，先保存到相册再发"))
                return
            }
            shareItems = items
            showShare = true
        }
    }
}

struct LivePhotoViewerItem: Identifiable {
    let id = UUID()
    let coverPath: String
    let videoPath: String
    var autoPlay = false
}

struct IOS27LivePhotoViewer: View {
    let item: LivePhotoViewerItem
    let onClose: () -> Void

    @StateObject private var playback =
        IOS27LivePhotoPlaybackController()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var liveBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: "livephoto")
                .font(.system(size: 12, weight: .semibold))
            Text("LIVE")
                .font(systemTextFont(
                    11,
                    .bold,
                    relativeTo: .caption1
                ))
                .tracking(0.35)
        }
        .foregroundStyle(Color(hex: 0xFFD60A))
        .padding(.horizontal, 10)
        .frame(height: 32)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    Capsule(style: .continuous)
                ),
                interactive: false,
                showsEdge: true,
                clear: false,
                tint: Color.black.opacity(0.34),
                veilStrength: 0.18
            )
        }
        .accessibilityLabel(Tr("实况照片"))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ZStack {
                RemoteImage(
                    path: item.coverPath,
                    mode: .fit,
                    maxSide: 4096
                )
                .opacity(playback.isPlaying ? 0 : 1)

                IOS27LivePhotoPlayerLayer(player: playback.player)
                    .opacity(playback.isPlaying ? 1 : 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onLongPressGesture(
                minimumDuration: 0.16,
                maximumDistance: 64,
                pressing: { pressing in
                    guard !item.autoPlay else { return }
                    if pressing {
                        UIImpactFeedbackGenerator(
                            style: .medium
                        ).impactOccurred(intensity: 0.72)
                        playback.start()
                    } else {
                        playback.stop()
                    }
                },
                perform: {}
            )

            VStack(spacing: 0) {
                HStack {
                    Button(action: onClose) {
                        Image(systemName: "chevron.left")
                            .font(.system(
                                size: 17,
                                weight: .semibold
                            ))
                            .foregroundStyle(.white)
                            .frame(width: 42, height: 42)
                            .contentShape(Circle())
                            .background {
                                NativeMediaGlassSurface(
                                    shape: AnyShape(Circle()),
                                    interactive: true,
                                    showsEdge: true,
                                    clear: false,
                                    tint: Color.black.opacity(0.26),
                                    veilStrength: 0.20
                                )
                            }
                            .frame(width: 46, height: 46)
                    }
                    .buttonStyle(ApplePhotoGlassPressStyle())
                    .accessibilityLabel(Tr("返回"))

                    Spacer(minLength: 0)
                    liveBadge
                    Spacer(minLength: 0)

                    Color.clear
                        .frame(width: 46, height: 46)
                }
                .padding(.horizontal, max(12, L.safeLeft + 12))
                .padding(.top, max(8, L.safeTop + 2))

                Spacer(minLength: 0)

                if !playback.isPlaying {
                    Text(
                        playback.failed
                            ? Tr("实况暂时无法播放")
                            : Tr("按住屏幕播放实况")
                    )
                    .font(systemTextFont(
                        12.5,
                        .medium,
                        relativeTo: .footnote
                    ))
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(.horizontal, 13)
                    .frame(height: 34)
                    .background {
                        NativeMediaGlassSurface(
                            shape: AnyShape(
                                Capsule(style: .continuous)
                            ),
                            interactive: false,
                            showsEdge: true,
                            clear: false,
                            tint: Color.black.opacity(0.30),
                            veilStrength: 0.18
                        )
                    }
                    .padding(
                        .bottom,
                        max(22, L.safeBottom + 14)
                    )
                    .transition(.opacity)
                }
            }
            .opacity(playback.isPlaying ? 0.001 : 1)
            .allowsHitTesting(!playback.isPlaying)
            .animation(
                reduceMotion
                    ? nil
                    : .easeOut(duration: 0.16),
                value: playback.isPlaying
            )
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear {
            let clean = item.videoPath.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            var url: URL?
            if let local = LocalStore.localURL(clean),
               FileManager.default.fileExists(atPath: local.path) {
                url = local
            } else if let remote = API.shared.assetURL(clean) {
                url = remote
            } else if clean.hasPrefix("http") {
                url = URL(string: clean)
            } else if !clean.isEmpty {
                url = URL(fileURLWithPath: clean)
            }
            playback.prepare(url)
            if item.autoPlay, url != nil {
                Task { @MainActor in
                    try? await Task.sleep(
                        nanoseconds: 120_000_000
                    )
                    guard !Task.isCancelled else { return }
                    playback.start()
                }
            }
        }
        .onDisappear {
            playback.stop()
        }
    }
}

@MainActor
private final class IOS27LivePhotoPlaybackController:
    ObservableObject {
    let player = AVPlayer()
    @Published private(set) var isPlaying = false
    @Published private(set) var failed = false

    private var endObserver: NSObjectProtocol?
    private var statusObservation: NSKeyValueObservation?

    func prepare(_ url: URL?) {
        failed = false
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
        statusObservation?.invalidate()
        statusObservation = nil
        guard let url else {
            failed = true
            player.replaceCurrentItem(with: nil)
            return
        }
        let item = AVPlayerItem(url: url)
        player.replaceCurrentItem(with: item)
        player.actionAtItemEnd = .pause
        statusObservation = item.observe(
            \.status,
            options: [.new]
        ) { [weak self] item, _ in
            guard item.status == .failed else { return }
            Task { @MainActor [weak self] in
                self?.failed = true
                self?.stop()
            }
        }
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.stop()
            }
        }
    }

    func start() {
        guard !failed, player.currentItem != nil else { return }
        isPlaying = true
        player.seek(
            to: .zero,
            toleranceBefore: .zero,
            toleranceAfter: .zero
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isPlaying else { return }
                self.player.play()
            }
        }
    }

    func stop() {
        isPlaying = false
        player.pause()
        player.seek(
            to: .zero,
            toleranceBefore: .zero,
            toleranceAfter: .zero
        )
    }
}

private struct IOS27LivePhotoPlayerLayer:
    UIViewRepresentable {
    let player: AVPlayer

    final class PlayerView: UIView {
        override class var layerClass: AnyClass {
            AVPlayerLayer.self
        }

        var playerLayer: AVPlayerLayer {
            layer as! AVPlayerLayer
        }
    }

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        view.backgroundColor = .black
        view.playerLayer.videoGravity = .resizeAspect
        view.playerLayer.player = player
        return view
    }

    func updateUIView(
        _ view: PlayerView,
        context: Context
    ) {
        view.playerLayer.player = player
    }
}

private struct IOS27ZoomableImage: View {
    let path: String
    let onZoomChange: (Bool) -> Void

    @State private var scale: CGFloat = 1
    @State private var baseScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var baseOffset: CGSize = .zero
    @State private var dragStart: CGSize = .zero
    @State private var viewportSize: CGSize = .zero
    @State private var originalImage: UIImage?

    private var magnify: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                let next = min(4, max(1, baseScale * value))
                scale = next
                offset = clamped(offset, scale: next)
            }
            .onEnded { _ in
                baseScale = scale
                if scale <= 1.02 {
                    withAnimation(.spring(
                        response: 0.28,
                        dampingFraction: 0.86
                    )) {
                        scale = 1
                        baseScale = 1
                        offset = .zero
                        baseOffset = .zero
                    }
                    onZoomChange(false)
                } else {
                    offset = clamped(offset, scale: scale)
                    baseOffset = offset
                    dragStart = offset
                    onZoomChange(true)
                }
            }
    }

    private var doubleTap: some Gesture {
        SpatialTapGesture(count: 2)
            .onEnded { value in
                withAnimation(.spring(
                    response: 0.30,
                    dampingFraction: 0.84
                )) {
                    if scale > 1.02 {
                        scale = 1
                        baseScale = 1
                        offset = .zero
                        baseOffset = .zero
                        dragStart = .zero
                        onZoomChange(false)
                    } else {
                        let target: CGFloat = 2.5
                        let center = CGPoint(
                            x: viewportSize.width / 2,
                            y: viewportSize.height / 2
                        )
                        let proposed = CGSize(
                            width: (center.x - value.location.x)
                                * (target - 1),
                            height: (center.y - value.location.y)
                                * (target - 1)
                        )
                        let nextOffset = clamped(
                            proposed,
                            scale: target
                        )
                        scale = target
                        baseScale = target
                        offset = nextOffset
                        baseOffset = nextOffset
                        dragStart = nextOffset
                        onZoomChange(true)
                    }
                }
            }
    }

    private var pan: some Gesture {
        DragGesture()
            .onChanged { value in
                guard scale > 1.02 else { return }
                let proposed = CGSize(
                    width: dragStart.width + value.translation.width,
                    height: dragStart.height + value.translation.height
                )
                offset = clamped(proposed, scale: scale)
            }
            .onEnded { _ in
                offset = clamped(offset, scale: scale)
                baseOffset = offset
                dragStart = offset
            }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let originalImage {
                    let fitted = fittedSize(
                        for: originalImage.size,
                        in: geo.size
                    )
                    Image(uiImage: originalImage)
                        .interpolation(.high)
                        .antialiased(true)
                        .resizable()
                        .scaledToFit()
                        .frame(
                            width: fitted.width,
                            height: fitted.height
                        )
                        .frame(
                            width: geo.size.width,
                            height: geo.size.height
                        )
                } else {
                    RemoteImage(
                        path: path,
                        mode: .fit,
                        maxSide: 4096
                    )
                    .frame(
                        width: geo.size.width,
                        height: geo.size.height
                    )
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .scaleEffect(scale)
            .offset(offset)
            .clipped()
            .onAppear {
                viewportSize = geo.size
            }
            .onChange(of: geo.size) { size in
                viewportSize = size
                offset = clamped(offset, scale: scale)
                baseOffset = offset
                dragStart = offset
            }
        }
        .contentShape(Rectangle())
        .gesture(magnify)
        .simultaneousGesture(doubleTap)
        .simultaneousGesture(
            pan,
            including: scale > 1.02 ? .all : .none
        )
        .onChange(of: scale) { value in
            if value <= 1.02 {
                dragStart = .zero
                baseOffset = .zero
            } else {
                dragStart = baseOffset
            }
        }
        .onChange(of: path) { _ in
            resetZoom()
            onZoomChange(false)
        }
        .task(id: path) {
            originalImage = nil
            let data = await Task.detached(priority: .userInitiated) {
                () -> Data? in
                if let local = LocalStore.read(path), !local.isEmpty {
                    return local
                }
                guard let url = API.shared.assetURL(path) else {
                    return nil
                }
                return try? await API.shared.imageData(url)
            }.value
            guard !Task.isCancelled, let data else { return }
            let decoded = await Task.detached(
                priority: .userInitiated
            ) {
                UIImage(data: data)
            }.value
            guard !Task.isCancelled, let decoded else { return }
            originalImage = decoded
        }
    }

    private func resetZoom() {
        scale = 1
        baseScale = 1
        offset = .zero
        baseOffset = .zero
        dragStart = .zero
    }

    private func clamped(
        _ proposed: CGSize,
        scale: CGFloat
    ) -> CGSize {
        guard viewportSize.width > 1,
              viewportSize.height > 1 else {
            return proposed
        }
        let source = originalImage?.size
            ?? CGSize(
                width: viewportSize.width,
                height: viewportSize.height
            )
        let fitted = fittedSize(
            for: source,
            in: viewportSize
        )
        let maxX = max(
            0,
            (fitted.width * scale - viewportSize.width) / 2
        )
        let maxY = max(
            0,
            (fitted.height * scale - viewportSize.height) / 2
        )
        return CGSize(
            width: min(maxX, max(-maxX, proposed.width)),
            height: min(maxY, max(-maxY, proposed.height))
        )
    }

    private func fittedSize(
        for source: CGSize,
        in viewport: CGSize
    ) -> CGSize {
        guard source.width > 0, source.height > 0,
              viewport.width > 0, viewport.height > 0 else {
            return viewport
        }
        let ratio = min(
            viewport.width / source.width,
            viewport.height / source.height
        )
        return CGSize(
            width: max(1, source.width * ratio),
            height: max(1, source.height * ratio)
        )
    }
}
