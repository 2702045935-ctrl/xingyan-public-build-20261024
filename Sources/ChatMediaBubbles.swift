import SwiftUI
import AVFoundation
import AVKit
import Photos
import XingyanVideoFeature
import XingyanStreamingCore

enum ChatMediaCardMetrics {
    static let radius: CGFloat = 8
    static let spacing: CGFloat = 3
    static var albumWidth: CGFloat {
        min(232, max(188, ChatMessageSurface.cardWidth - 12))
    }
    static let border = Color.white.opacity(0.12)
    static let photoSurface = Color.dyn(0xFFFFFF, 0x101010)
    static let shadow = Color.black.opacity(0.05)
    static let shadowRadius: CGFloat = 3
    static let shadowY: CGFloat = 1
}

struct ChatAlbumStackLayer: Equatable {
    let frame: CGRect
    let angle: CGFloat
}

/// Shared iMessage-style photo stack geometry for pending, native and
/// SwiftUI album bubbles. Front photo stays dominant while up to three real
/// photos fan out behind it, always inside the bubble bounds.
enum ChatAlbumStackLayout {
    static let maximumVisibleCount = 4
    static let cornerRadius: CGFloat = 16

    static func visibleCount(for total: Int) -> Int {
        min(maximumVisibleCount, max(0, total))
    }

    static func containerSize(for total: Int, width: CGFloat) -> CGSize {
        let w = max(1, width)
        if total <= 1 {
            return CGSize(width: w, height: min(188, w * 0.82))
        }
        return CGSize(
            width: w,
            height: min(246, max(196, floor(w * 0.96)))
        )
    }

    static func layers(count: Int, in bounds: CGRect) -> [ChatAlbumStackLayer] {
        let visible = visibleCount(for: count)
        guard visible > 0 else { return [] }
        if visible == 1 {
            return [ChatAlbumStackLayer(frame: bounds, angle: 0)]
        }
        let w = bounds.width
        let h = bounds.height
        let degree = CGFloat.pi / 180
        let specs: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (4, 4, w - 18, h - 18, -1.4 * degree),
            (10, 8, w - 18, h - 18, 2.2 * degree),
            (14, 11, w - 22, h - 18, -2.5 * degree),
            (18, 14, w - 24, h - 20, 1.8 * degree)
        ]
        return specs.prefix(visible).map { spec in
            ChatAlbumStackLayer(
                frame: CGRect(
                    x: bounds.minX + spec.0,
                    y: bounds.minY + spec.1,
                    width: max(1, spec.2),
                    height: max(1, spec.3)
                ),
                angle: spec.4
            )
        }
    }
}

// WeChat-style media thumbnails use different boxes for landscape, square and
// portrait photos. Keeping this calculation in one place prevents pending,
// confirmed, video and legacy bubbles from drifting into different geometries.
enum ChatMediaBubbleSizing {
    static let landscapeBounds = CGSize(width: 240, height: 180)
    static let squareBounds = CGSize(width: 200, height: 200)
    static let portraitBounds = CGSize(width: 180, height: 240)
    static var maximumHeight: CGFloat {
        // Landscape WhatsApp keeps media inside the short viewport instead of
        // forcing the user to scroll past a fixed portrait-height photo.
        guard L.width > L.height else { return 240 }
        return min(200, max(132, L.height - 166))
    }

    static func size(for source: CGSize?,
                     fallback: CGSize = squareBounds) -> CGSize {
        guard let source,
              source.width > 1,
              source.height > 1 else { return fallback }
        let aspect = source.width / source.height
        let bounds: CGSize
        if aspect > 1.08 {
            bounds = landscapeBounds
        } else if aspect < 0.92 {
            bounds = portraitBounds
        } else {
            bounds = squareBounds
        }
        let scale = min(
            bounds.width / source.width,
            bounds.height / source.height
        )
        return CGSize(
            width: max(1, (source.width * scale).rounded()),
            height: max(1, (source.height * scale).rounded())
        )
    }

    static func albumSize(for source: CGSize?) -> CGSize {
        guard let source,
              source.width > 1,
              source.height > 1 else {
            return CGSize(width: 220, height: 220)
        }
        let aspect = source.width / source.height
        if aspect > 1.08 {
            return CGSize(width: 236, height: 200)
        }
        if aspect < 0.92 {
            return CGSize(width: 190, height: 240)
        }
        return CGSize(width: 220, height: 220)
    }
}

private func jsonDict(_ s: String) -> [String: Any] {
    guard let d = s.data(using: .utf8),
          let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return [:] }
    return o
}

struct UserCardInfo {
    var userId: String = ""
    var name: String = ""
    var avatar: String = ""
    var username: String = ""

    static func decodePct(_ s: String) -> String {
        guard s.contains("%") else { return s }
        return s.removingPercentEncoding ?? s
    }

    init?(json: String) {
        let o = jsonDict(json)

        userId = ((o["userId"] as? String) ?? (o["id"] as? String)) ?? ""
        name = UserCardInfo.decodePct((o["name"] as? String) ?? "")
        avatar = (o["avatar"] as? String) ?? ""
        username = UserCardInfo.decodePct((o["username"] as? String) ?? "")
        guard !userId.isEmpty else { return nil }
    }
}

struct UserCardBubble: View {
    let info: UserCardInfo

    var body: some View {
        XingyanIdentityCompactCard(
            name: info.name,
            username: info.username,
            avatar: info.avatar,
            ambientGlow: false
        )
    }
}

struct AnnounceBubble: View {
    let text: String

    var onOpen: (() -> Void)? = nil

    var body: some View {
        WeChatMessageCard(width: 286, padding: 0) {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                Image(systemName: "megaphone.fill")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(OrbitTheme.jade)
                    .frame(width: 27, height: 27)
                    .background(
                        Circle().fill(OrbitTheme.jade.opacity(0.10))
                    )
                VStack(alignment: .leading, spacing: 1) {
                    Text(Tr("群公告"))
                        .font(pf(13, .semibold))
                        .foregroundStyle(C.label)
                    Text(Tr("群内通知"))
                        .font(pf(10.5, .medium))
                        .foregroundStyle(C.subLabel)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(height: 46)

            Text(text)
                .font(pf(14.5))
                .foregroundColor(C.label)
                .lineSpacing(3)
                .lineLimit(4)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 12)
                .padding(.bottom, 12)

            HairLine(inset: 0)

            HStack(spacing: 4) {
                Text(Tr("查看详情"))
                    .font(pf(12.5, .medium))
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .semibold))
            }
            .foregroundColor(OrbitTheme.jade)
            .padding(.horizontal, 12)
            .frame(height: 36)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(Rectangle())
        .onTapGesture { onOpen?() }
    }
}

func videoBubbleSize(w: Int, h: Int) -> CGSize {
    ChatMediaBubbleSizing.size(
        for: CGSize(width: max(0, w), height: max(0, h)),
        fallback: ChatMediaBubbleSizing.portraitBounds
    )
}

struct StickerBubble: View {
    let path: String

    var body: some View {
        StickerThumb(url: path, fillsFrame: false)
            .frame(width: 112, height: 112)
            .accessibilityLabel(Tr("动画表情"))
    }
}

struct VideoBubble: View {
    let message: Message
    let mine: Bool
    var onOpen: (URL, UIImage?) -> Void = { _, _ in }

    private var info: (url: String, cover: String, seconds: Int, w: Int, h: Int) {
        let o = jsonDict(message.body)
        return ((o["url"] as? String) ?? "",
                (o["cover"] as? String) ?? "",
                (o["seconds"] as? Int) ?? 0,
                (o["w"] as? Int) ?? 0,
                (o["h"] as? Int) ?? 0)
    }

    private var size: CGSize { videoBubbleSize(w: info.w, h: info.h) }

    private var playableURL: URL? {
        let path = URL(string: info.url)?.path ?? info.url
        if let local = LocalStore.localURL(path),
           FileManager.default.fileExists(atPath: local.path) {
            return local
        }
        let full = info.url.hasPrefix("http") ? info.url : API.shared.base + info.url
        return URL(string: full)
    }

    var body: some View {
        Button {
            if let url = playableURL { onOpen(url, nil) }
        } label: {
            ZStack {
                coverLayer
                playIcon
                if info.seconds > 0 { timeBadge }
            }
            .frame(width: size.width, height: size.height)
            .clipShape(RoundedRectangle(cornerRadius: ChatMediaCardMetrics.radius,
                                        style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: ChatMediaCardMetrics.radius,
                                 style: .continuous)
                    .stroke(ChatMediaCardMetrics.border, lineWidth: 0.6)
            }
            .shadow(color: ChatMediaCardMetrics.shadow,
                    radius: ChatMediaCardMetrics.shadowRadius,
                    y: ChatMediaCardMetrics.shadowY)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Tr("查看视频"))
    }

    @ViewBuilder
    private var coverLayer: some View {
        if !info.cover.isEmpty {
            RemoteImage(path: info.cover, mode: .fill, maxSide: 1280)
        } else {
            Color.dyn(0xDDDDDD, 0x333333)
        }
    }

    private var playIcon: some View {
        Image(systemName: "play.circle.fill")
            .font(.system(size: 42))
            .foregroundColor(.white.opacity(0.92))
            .shadow(color: .black.opacity(0.35), radius: 6)
    }

    private var timeBadge: some View {
        VStack {
            Spacer(minLength: 0)
            HStack {
                Spacer(minLength: 0)
                Text(String(format: "%02d:%02d", info.seconds / 60, info.seconds % 60))
                    .font(pfStyled(size: 11.5, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.black.opacity(0.45)))
            }
        }
        .padding(7)
    }

}

struct LivePhotoBubble: View {
    let message: Message
    var onPlay: (URL) -> Void = { _ in }

    private var info: (image: String, video: String) {
        let o = jsonDict(message.body)
        return ((o["image"] as? String) ?? "", (o["video"] as? String) ?? "")
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RemoteImage(path: info.image, mode: .fill, maxSide: 1600)
            HStack(spacing: 3) {
                Image(systemName: "livephoto")
                    .font(.system(size: 10.5, weight: .semibold))
                Text("LIVE")
                    .font(pfStyled(size: 10, weight: .bold))
                    .tracking(0.3)
            }
            .foregroundColor(.white)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Capsule().fill(Color.black.opacity(0.48)))
            .overlay {
                Capsule()
                    .stroke(
                        Color.white.opacity(0.20),
                        lineWidth: 0.5
                    )
            }
            .padding(7)
        }
        .frame(width: 150, height: 200)
        .clipShape(
            RoundedRectangle(
                cornerRadius: ChatMediaCardMetrics.radius,
                style: .continuous
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: ChatMediaCardMetrics.radius,
                style: .continuous
            )
            .stroke(ChatMediaCardMetrics.border, lineWidth: 0.6)
        }
        .shadow(
            color: ChatMediaCardMetrics.shadow,
            radius: ChatMediaCardMetrics.shadowRadius,
            y: ChatMediaCardMetrics.shadowY
        )
        .contentShape(Rectangle())
        .onTapGesture {
            play()
        }
        .onLongPressGesture(minimumDuration: 0.16) {
            UIImpactFeedbackGenerator(
                style: .medium
            ).impactOccurred(intensity: 0.72)
            play()
        }
        .accessibilityLabel(Tr("查看实况照片"))
    }

    private func play() {
        let value = info.video.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !value.isEmpty else { return }
        let full = value.hasPrefix("http")
            ? value
            : API.shared.base + value
        if let url = URL(string: full) {
            onPlay(url)
        }
    }
}

struct VideoPlayerSheet: View {
    let url: URL

    var forwardContent: String = ""
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer?

    @StateObject private var pip = PiPBox()

    @State private var note = ""

    @State private var now: Double = 0
    @State private var total: Double = 0
    @State private var dragging = false
    @State private var timeObs: Any?

    @State private var controls = true
    @State private var playing = true
    @State private var hideTask: Task<Void, Never>?
    @State private var showForward = false
    @State private var showShare = false
    @State private var saving = false

    @State private var speed: Double = 1

    @State private var lastHaptic = 0.0
    @State private var dismissOffset: CGFloat = 0
    @State private var dismissScale: CGFloat = 1

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black
                    .ignoresSafeArea()
                    .onTapGesture { toggleControls() }
                if let p = player {
                    PiPHostView(player: p, box: pip)
                        .ignoresSafeArea()
                        .scaleEffect(dismissScale)
                        .offset(y: dismissOffset)
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: min(
                                    30,
                                    max(0, dismissOffset / 8)
                                ),
                                style: .continuous
                            )
                        )
                        .shadow(
                            color: .black.opacity(
                                dismissOffset > 2 ? 0.48 : 0
                            ),
                            radius: 28,
                            y: 12
                        )
                        .onTapGesture { toggleControls() }
                        .simultaneousGesture(videoDismissGesture)
                }

                if pip.active {
                    Color.black.ignoresSafeArea()
                    VStack(spacing: 10) {
                        Image(systemName: "pip.fill")
                            .font(.system(size: 34))
                            .foregroundColor(.white.opacity(0.85))
                        Text(Tr("正在画中画播放"))
                            .font(pf(14)).foregroundColor(.white.opacity(0.8))
                        Text(Tr("点左上角按钮收回这一页"))
                            .font(pf(12)).foregroundColor(.white.opacity(0.55))
                    }
                    .allowsHitTesting(false)
                }
                if !note.isEmpty {
                    Text(note)
                        .font(pf(14))
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .padding(14)
                        .background {
                            NativeMediaGlassSurface(
                                shape: AnyShape(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                )
                            )
                        }
                        .padding(30)
                }

                if controls && !playing && !pip.active {
                    Button(action: togglePlayback) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 64, height: 64)
                            .contentShape(Circle())
                            .background { NativeMediaGlassCircleBackground() }
                    }
                    .buttonStyle(ApplePhotoGlassPressStyle())
                    .transition(.scale(scale: 0.86).combined(with: .opacity))
                    .accessibilityLabel(Text(Tr("播放")))
                }

                VStack(spacing: 0) {
                    videoTopBar
                        .opacity(controls ? 1 : 0)
                        .allowsHitTesting(controls)

                    Spacer(minLength: 0)

                    if controls {
                        VStack(spacing: 10) {
                            videoPlaybackBar
                            videoActionBar
                        }
                        .padding(.bottom, max(10, L.safeBottom + 4))
                        .transition(
                            .opacity.combined(
                                with: .move(edge: .bottom)
                            )
                        )
                    }
                }
            }
        }
        .onAppear {
            Task { await start() }
            autoHideControls()
        }
        .onDisappear {
            if let o = timeObs, let p = player { p.removeTimeObserver(o) }
            timeObs = nil
            hideTask?.cancel()
            pip.reset()
            player?.pause()
            player = nil
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .sheet(isPresented: $showForward) {
            VideoForwardPicker(link: url.absoluteString, videoContent: forwardContent)
                .environmentObject(app)
        }
        .sheet(isPresented: $showShare) {
            ShareSheet(items: shareItems)
        }
    }

    private var shareItems: [Any] {
        if let local = LocalStore.localURL(url.path), FileManager.default.fileExists(atPath: local.path) {
            return [local]
        }
        return [url.absoluteString]
    }

    private var videoDismissGesture: some Gesture {
        DragGesture(minimumDistance: 18)
            .onChanged { value in
                let dy = value.translation.height
                guard dy > 0,
                      abs(dy) > abs(value.translation.width) * 1.08 else {
                    return
                }
                if controls {
                    withAnimation(.easeOut(duration: 0.12)) {
                        controls = false
                    }
                }
                dismissOffset = dy
                dismissScale = max(0.84, 1 - dy / 1_500)
            }
            .onEnded { value in
                let dy = value.translation.height
                let projected = dy
                    + value.predictedEndTranslation.height * 0.18
                if dy > 110 || projected > 230 {
                    dismissOffset = 480
                    dismiss()
                } else {
                    withAnimation(
                        .spring(
                            response: 0.34,
                            dampingFraction: 0.84,
                            blendDuration: 0.04
                        )
                    ) {
                        dismissOffset = 0
                        dismissScale = 1
                    }
                    autoHideControls()
                }
            }
    }

    private var videoTopBar: some View {
        HStack(spacing: 8) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .contentShape(Circle())
                    .background {
                        NativeMediaGlassSurface(
                            shape: AnyShape(Circle()),
                            interactive: true,
                            showsEdge: true,
                            clear: true,
                            tint: nil
                        )
                    }
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(ApplePhotoGlassPressStyle())
            .accessibilityLabel(Tr("返回"))

            Spacer(minLength: 0)

            Button {
                pip.toggle()
            } label: {
                Image(systemName: pip.active ? "pip.exit" : "pip.enter")
                    .font(.system(size: 16.5, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .contentShape(Circle())
                    .background {
                        NativeMediaGlassSurface(
                            shape: AnyShape(Circle()),
                            interactive: true,
                            showsEdge: true,
                            clear: true,
                            tint: nil
                        )
                    }
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(ApplePhotoGlassPressStyle())
            .opacity(pip.possible || pip.active ? 1 : 0.42)
            .disabled(!(pip.possible || pip.active))
            .accessibilityLabel(pip.active ? Tr("退出画中画") : Tr("画中画"))
        }
        .padding(.horizontal, 10)
        .padding(.leading, max(0, L.safeLeft))
        .padding(.trailing, max(0, L.safeRight))
        .padding(.top, max(6, L.safeTop + 2))
        .padding(.bottom, 12)
    }

    private var videoPlaybackBar: some View {
        HStack(spacing: 8) {
            Button {
                togglePlayback()
            } label: {
                Image(systemName: playing ? "pause.fill" : "play.fill")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .contentShape(Circle())
            }
            .buttonStyle(ApplePhotoGlassPressStyle())
            .accessibilityLabel(Text(playing ? Tr("暂停") : Tr("播放")))

            Text(Self.fmt(now))
                .font(pfStyled(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.88))
                .frame(width: 38, alignment: .leading)
                .monospacedDigit()

            scrubBar

            Menu {
                ForEach([0.5, 1.0, 1.5, 2.0], id: \.self) { value in
                    Button {
                        setPlaybackSpeed(value)
                    } label: {
                        if abs(speed - value) < 0.01 {
                            Label(Self.speedLabel(value), systemImage: "checkmark")
                        } else {
                            Text(Self.speedLabel(value))
                        }
                    }
                }
            } label: {
                Text(Self.speedLabel(speed))
                    .font(pfStyled(size: 12, weight: .semibold))
                    .foregroundColor(
                        .white.opacity(abs(speed - 1) > 0.01 ? 1 : 0.72)
                    )
                    .frame(width: 40, height: 28)
                    .background(
                        Color.white.opacity(0.11),
                        in: Capsule(style: .continuous)
                    )
            }
            .menuStyle(.button)
            .accessibilityLabel(Tr("播放速度"))

            Text(Self.fmt(total))
                .font(pfStyled(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.88))
                .frame(width: 38, alignment: .trailing)
                .monospacedDigit()
        }
        .padding(.horizontal, 10)
        .frame(height: 48)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Capsule(style: .continuous)),
                interactive: true,
                showsEdge: true,
                clear: true,
                tint: nil
            )
        }
        .padding(.horizontal, 14)
    }

    private var videoActionBar: some View {
        HStack(spacing: 2) {
            action("转发", "arrowshape.turn.up.right") { showForward = true }
            action(saving ? "保存中" : "保存",
                   saving ? "hourglass" : "arrow.down.to.line") {
                saveVideo()
            }
            .disabled(saving)
            action("分享", "square.and.arrow.up") { showShare = true }
        }
        .padding(.horizontal, 6)
        .frame(height: 54)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Capsule(style: .continuous)),
                interactive: true,
                showsEdge: true,
                clear: true,
                tint: nil
            )
        }
        .frame(maxWidth: 236)
        .padding(.horizontal, 24)
    }

    /// 横屏时操作收进右侧悬浮坞，把底部留给画面和进度条。
    private var videoLandscapeActionBar: some View {
        VStack(spacing: 2) {
            action("转发", "arrowshape.turn.up.right") { showForward = true }
            action(
                saving ? "保存中" : "保存",
                saving ? "hourglass" : "arrow.down.to.line"
            ) {
                saveVideo()
            }
            .disabled(saving)
            action("分享", "square.and.arrow.up") { showShare = true }
        }
        .padding(.vertical, 5)
        .frame(width: 54, height: 162)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(
                        cornerRadius: 27,
                        style: .continuous
                    )
                ),
                interactive: true,
                showsEdge: true,
                clear: true,
                tint: nil
            )
        }
    }

    private var frac: Double {
        guard total > 0.05 else { return 0 }
        return min(1, max(0, now / total))
    }

    private var scrubBar: some View {
        GeometryReader { geo in
            let w = max(1, geo.size.width)
            let dot: CGFloat = dragging ? 14 : 10
            let barH: CGFloat = dragging ? 5 : 3.5
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.28)).frame(height: barH)
                Capsule().fill(Color.white).frame(width: max(0, w * frac), height: barH)
                Circle()
                    .fill(Color.white)
                    .frame(width: dot, height: dot)
                    .shadow(color: .black.opacity(0.24), radius: 2, y: 1)
                    .offset(x: min(max(0, w * frac - dot / 2), max(0, w - dot)))
            }
            .frame(height: 26)
            .animation(.easeOut(duration: 0.16), value: dragging)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        if !dragging { dragging = true; lastHaptic = 0 }
                        hideTask?.cancel()
                        let f = min(1, max(0, Double(v.location.x / w)))
                        now = f * max(total, 0.1)

                        if abs(f - lastHaptic) >= 0.03 {
                            lastHaptic = f
                            UISelectionFeedbackGenerator().selectionChanged()
                        }
                    }
                    .onEnded { _ in
                        dragging = false
                        if let p = player {
                            p.seek(to: CMTime(seconds: now, preferredTimescale: 600),
                                   toleranceBefore: .zero, toleranceAfter: .zero)
                            p.play()
                            p.rate = Float(speed)
                        }
                        autoHideControls()
                    }
            )
        }
        .frame(height: 26)
    }

    private static func speedLabel(_ value: Double) -> String {
        value == floor(value)
            ? "\(Int(value))×"
            : String(format: "%.1f×", value)
    }

    private func setPlaybackSpeed(_ value: Double) {
        speed = value
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if let p = player {
            if p.rate > 0 {
                p.rate = Float(value)
            }
        }
    }

    private func saveVideo() {
        guard !saving else { return }
        saving = true
        Task {
            defer { Task { @MainActor in saving = false } }
            guard let file = await videoFileForSaving() else {
                return
            }
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            guard status == .authorized || status == .limited else {
                await MainActor.run { app.show(Tr("没有相册保存权限")) }
                return
            }
            do {
                try await PHPhotoLibrary.shared().performChanges {
                    PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: file)
                }
                await MainActor.run { app.show(Tr("已保存到相册")) }
            } catch {
            }
        }
    }

    private func videoFileForSaving() async -> URL? {
        if url.isFileURL, FileManager.default.fileExists(atPath: url.path) {
            return url
        }
        if let local = LocalStore.localURL(url.path),
           FileManager.default.fileExists(atPath: local.path) {
            return local
        }
        guard !url.path.isEmpty,
              let data = try? await API.shared.assetData(url),
              !data.isEmpty else { return nil }
        let ext = url.pathExtension.isEmpty ? "mp4" : url.pathExtension
        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent("save-\(UUID().uuidString).\(ext)")
        guard (try? data.write(to: file)) != nil else { return nil }
        LocalStore.keep(url.path, data: data)
        return file
    }

    private func togglePlayback() {
        guard let p = player else { return }
        if p.rate > 0 {
            p.pause()
            playing = false
            hideTask?.cancel()
        } else {
            p.play()
            p.rate = Float(speed)
            playing = true
            autoHideControls()
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func action(_ title: String, _ symbol: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Image(systemName: symbol)
                .font(.system(size: 19.5, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(ApplePhotoGlassPressStyle())
        .accessibilityLabel(Tr(title))
    }

    private func toggleControls() {
        withAnimation(.easeOut(duration: 0.18)) { controls.toggle() }
        autoHideControls()
    }

    private func autoHideControls() {
        hideTask?.cancel()
        guard controls, playing else { return }
        hideTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if Task.isCancelled { return }
            withAnimation(.easeOut(duration: 0.2)) { controls = false }
        }
    }

    static func fmt(_ s: Double) -> String {
        guard s.isFinite, s > 0 else { return "00:00" }
        let t = Int(s.rounded())
        return String(format: "%02d:%02d", t / 60, t % 60)
    }

    private func start() async {

        if url.scheme == "http" || url.scheme == "https",
           let local = LocalStore.localURL(url.path),
           FileManager.default.fileExists(atPath: local.path) {
            mount(AVPlayer(url: local))
            return
        }
        if url.scheme == "http" || url.scheme == "https" {

            if let p = StreamPlay.player(url) {
                mount(p)
                Task { _ = await VideoPlaybackCache.shared.warm(url) }
                return
            }
        }
        mount(AVPlayer(url: url))
    }

    private func mount(_ p: AVPlayer) {
        p.actionAtItemEnd = .none
        if let item = p.currentItem {
            NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime,
                                                   object: item, queue: .main) { _ in
                p.seek(to: .zero); p.play()
            }
        }
        player = p
        p.play()
        playing = true
        if speed > 1.5 { p.rate = Float(speed) }

        timeObs = p.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.25, preferredTimescale: 600),
                                            queue: .main) { t in
            if !dragging { now = max(0, t.seconds) }
        }
        Task {
            if let item = p.currentItem, let d = try? await item.asset.load(.duration) {
                total = max(0.1, d.seconds)
            }
        }
    }

}

struct SendingVideoBubble: View {
    var cover: UIImage?
    var previews: [UIImage] = []
    var progress: Double
    var localURL: URL? = nil
    var onOpen: ((URL) -> Void)? = nil

    @State private var previewPlayer: AVPlayer?
    @State private var previewPlaying = false
    @State private var endObserver: NSObjectProtocol?

    private var images: [UIImage] {
        previews.isEmpty ? [cover].compactMap { $0 } : previews
    }

    private var size: CGSize {
        if images.count > 1 {
            return ChatAlbumStackLayout.containerSize(
                for: images.count,
                width: ChatMediaCardMetrics.albumWidth
            )
        }
        guard let c = images.first, c.size.width > 0, c.size.height > 0 else {
            return videoBubbleSize(w: 0, h: 0)
        }
        return videoBubbleSize(w: Int(c.size.width), h: Int(c.size.height))
    }

    private var normalizedProgress: Double {
        min(1, max(0, progress))
    }

    private var statusText: String {
        if normalizedProgress >= 0.999 { return Tr("已发送") }
        if normalizedProgress >= 0.97 { return Tr("正在确认…") }
        return Tr("上传中") + " \(Int(normalizedProgress * 100))%"
    }

    private var mediaBadge: String {
        if localURL != nil { return Tr("视频") }
        if images.count > 1 { return "\(images.count) " + Tr("张图片") }
        return Tr("图片")
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                if images.count > 1 {
                    GeometryReader { geo in
                        let layers = ChatAlbumStackLayout.layers(
                            count: images.count,
                            in: CGRect(origin: .zero, size: geo.size)
                        )
                        ZStack(alignment: .topLeading) {
                            ForEach(Array(layers.indices.reversed()), id: \.self) { index in
                                let layer = layers[index]
                                Image(uiImage: images[index])
                                    .resizable()
                                    .scaledToFill()
                                    .frame(
                                        width: layer.frame.width,
                                        height: layer.frame.height
                                    )
                                    .clipShape(RoundedRectangle(
                                        cornerRadius: ChatAlbumStackLayout.cornerRadius,
                                        style: .continuous
                                    ))
                                    .overlay {
                                        RoundedRectangle(
                                            cornerRadius: ChatAlbumStackLayout.cornerRadius,
                                            style: .continuous
                                        )
                                        .stroke(
                                            Color.white.opacity(index == 0 ? 0.26 : 0.18),
                                            lineWidth: 0.6
                                        )
                                    }
                                    .shadow(
                                        color: Color.black.opacity(index == 0 ? 0.22 : 0.14),
                                        radius: index == 0 ? 7 : 4,
                                        y: index == 0 ? 3 : 2
                                    )
                                    .rotationEffect(.radians(Double(layer.angle)))
                                    .offset(
                                        x: layer.frame.minX,
                                        y: layer.frame.minY
                                    )
                                    .zIndex(Double(layers.count - index))
                            }
                        }
                        .frame(
                            width: geo.size.width,
                            height: geo.size.height,
                            alignment: .topLeading
                        )
                    }
                } else if let c = images.first {
                    ZStack {
                        Image(uiImage: c)
                            .resizable()
                            .scaledToFill()
                        if let previewPlayer {
                            PlayerLayerView(player: previewPlayer)
                        }
                    }
                } else {
                    Color.dyn(0xDDDDDD, 0x333333)
                }
            }

            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .clear, location: 0.52),
                    .init(color: .black.opacity(0.58), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                HStack {
                    HStack(spacing: 5) {
                        Image(systemName: localURL == nil ? "photo.fill" : "play.rectangle.fill")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text(mediaBadge)
                            .font(pf(10.5, .semibold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .frame(height: 24)
                    .background(.black.opacity(0.38), in: Capsule())

                    Spacer(minLength: 0)

                    if localURL != nil {
                        Button {
                            if let localURL { onOpen?(localURL) }
                        } label: {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 26, height: 26)
                                .background(.black.opacity(0.38), in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Tr("全屏预览"))
                    }
                }

                Spacer(minLength: 0)

                if localURL != nil {
                    Button {
                        togglePreviewPlayback()
                    } label: {
                        Image(systemName: previewPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 19, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 46, height: 46)
                            .background(.black.opacity(0.32), in: Circle())
                            .overlay(Circle().stroke(.white.opacity(0.34), lineWidth: 0.8))
                            .shadow(color: .black.opacity(0.28), radius: 8, y: 3)
                    }
                    .buttonStyle(.plain)
                    .padding(.bottom, 12)
                    .accessibilityLabel(previewPlaying ? Tr("暂停") : Tr("播放"))
                }

                VStack(spacing: 6) {
                    HStack(spacing: 7) {
                        Text(statusText)
                            .font(pf(10.5, .semibold))
                            .foregroundColor(.white.opacity(0.94))
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Text("\(Int(normalizedProgress * 100))%")
                            .font(pf(10.5, .semibold))
                            .foregroundColor(.white.opacity(0.82))
                            .monospacedDigit()
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(.white.opacity(0.24))
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [Color(hex: 0x8AF2C5), Color(hex: 0x22C985)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: max(3, geo.size.width * normalizedProgress))
                        }
                    }
                    .frame(height: 3)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .background(.black.opacity(0.18))
            }
            .padding(9)
        }
        .frame(width: size.width, height: size.height)
        .clipShape(RoundedRectangle(cornerRadius: ChatMediaCardMetrics.radius,
                                    style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ChatMediaCardMetrics.radius,
                             style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.34), .white.opacity(0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.7
                )
        }
        .shadow(color: .black.opacity(0.12), radius: 7, y: 3)
        .contentShape(Rectangle())
        .accessibilityLabel(Tr("正在发送媒体"))
        .accessibilityValue(Text(statusText))
        .animation(.linear(duration: 0.12), value: normalizedProgress)
        .onAppear { preparePreviewPlayer() }
        .onChange(of: localURL) { _ in preparePreviewPlayer() }
        .onDisappear { teardownPreviewPlayer() }
    }

    private func preparePreviewPlayer() {
        teardownPreviewPlayer()
        guard let localURL else { return }
        let player = AVPlayer(url: localURL)
        player.actionAtItemEnd = .pause
        previewPlayer = player
        previewPlaying = false
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: player.currentItem,
            queue: .main
        ) { _ in
            player.pause()
            player.seek(to: .zero)
            previewPlaying = false
        }
    }

    private func togglePreviewPlayback() {
        guard let previewPlayer else { return }
        if previewPlaying {
            previewPlayer.pause()
            previewPlaying = false
        } else {
            previewPlayer.play()
            previewPlaying = true
        }
    }

    private func teardownPreviewPlayer() {
        previewPlayer?.pause()
        previewPlayer = nil
        previewPlaying = false
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
    }
}

struct SendingFileBubble: View {
    @ObservedObject var transfer: FileTransferState
    var onRetry: (() -> Void)? = nil

    private var name: String { transfer.name }
    private var bytes: Int { transfer.bytes }
    private var value: Double { min(1, max(0, transfer.progress)) }
    private var look: (symbol: String, color: Color, badge: String) {
        FileKind.look(name)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                VStack(spacing: 1) {
                    Image(systemName: look.symbol)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(look.color)
                    Text(look.badge)
                        .font(pfExact(7.5, .bold))
                        .foregroundColor(look.color)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(look.color.opacity(0.13)))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(look.color.opacity(0.18), lineWidth: 0.6))

                VStack(alignment: .leading, spacing: 3) {
                    Text(name)
                        .font(pf(14))
                        .foregroundColor(C.label)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    HStack(spacing: 6) {
                        Text(byteText(bytes))
                            .font(pf(11))
                            .foregroundColor(C.subLabel)
                        Spacer(minLength: 4)
                        Text(statusText)
                            .font(pf(10.5, .medium))
                            .foregroundColor(look.color)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .frame(width: 218)
        .background {
            RoundedRectangle(cornerRadius: ChatMediaCardMetrics.radius,
                             style: .continuous)
                .fill(C.cardBg)
                .overlay {
                    RoundedRectangle(cornerRadius: ChatMediaCardMetrics.radius,
                                     style: .continuous)
                        .stroke(C.hairline.opacity(0.78), lineWidth: 0.6)
                }
                .shadow(color: ChatMediaCardMetrics.shadow,
                        radius: ChatMediaCardMetrics.shadowRadius,
                        x: 0,
                        y: ChatMediaCardMetrics.shadowY)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(statusText + " " + name))
        .accessibilityValue(Text("\(Int(value * 100))%"))
        .contentShape(RoundedRectangle(cornerRadius: ChatMediaCardMetrics.radius,
                                       style: .continuous))
        .onTapGesture {
            if transfer.phase == .waiting {
                onRetry?()
            }
        }
    }

    private func byteText(_ n: Int) -> String {
        if n > 1024 * 1024 { return String(format: "%.1f MB", Double(n) / 1024 / 1024) }
        if n > 1024 { return "\(n / 1024) KB" }
        return "\(n) B"
    }

    private var statusText: String {
        switch transfer.phase {
        case .processing:
            return Tr("服务器确认中…")
        case .waiting:
            return Tr("等待网络 · 点按重试")
        default:
            return FileUploadUX.uploading(value)
        }
    }
}

struct PendingFileBubble: View {
    let name: String
    let bytes: Int
    let progress: Double

    private var value: Double { min(1, max(0, progress)) }
    private var look: (symbol: String, color: Color, badge: String) {
        FileKind.look(name)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                VStack(spacing: 1) {
                    Image(systemName: look.symbol)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(look.color)
                    Text(look.badge)
                        .font(pfExact(7.5, .bold))
                        .foregroundColor(look.color)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(look.color.opacity(0.13)))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(look.color.opacity(0.18), lineWidth: 0.6))

                VStack(alignment: .leading, spacing: 3) {
                    Text(name)
                        .font(pf(14))
                        .foregroundColor(C.label)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    HStack(spacing: 6) {
                        Text(byteText(bytes))
                            .font(pf(11))
                            .foregroundColor(C.subLabel)
                        Spacer(minLength: 4)
                        Text(statusText)
                            .font(pf(10.5, .medium))
                            .foregroundColor(look.color)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .frame(width: 218)
        .background {
            RoundedRectangle(cornerRadius: ChatMediaCardMetrics.radius,
                             style: .continuous)
                .fill(C.cardBg)
                .overlay {
                    RoundedRectangle(cornerRadius: ChatMediaCardMetrics.radius,
                                     style: .continuous)
                        .stroke(C.hairline.opacity(0.78), lineWidth: 0.6)
                }
                .shadow(color: ChatMediaCardMetrics.shadow,
                        radius: ChatMediaCardMetrics.shadowRadius,
                        x: 0,
                        y: ChatMediaCardMetrics.shadowY)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(statusText + " " + name))
        .accessibilityValue(Text("\(Int(value * 100))%"))
    }

    private func byteText(_ n: Int) -> String {
        if n > 1024 * 1024 { return String(format: "%.1f MB", Double(n) / 1024 / 1024) }
        if n > 1024 { return "\(n / 1024) KB" }
        return "\(n) B"
    }

    private var statusText: String {
        if value <= 0.04 { return Tr("已保存到本地") }
        if value >= 0.97 { return Tr("后台确认中…") }
        return FileUploadUX.uploading(value)
    }
}
