import SwiftUI
import UIKit
import MediaPlayer
import AVFoundation

private let musicNowPlayingArtworkCache = NSCache<NSString, UIImage>()

@MainActor
public final class MusicDockState: ObservableObject {
    public static let shared = MusicDockState()

    @Published public private(set) var owners = 0
    @Published public private(set) var foregroundTab = 0
    public var active: Bool { owners > 0 }
    public var foregroundActive: Bool { owners > 0 && foregroundTab == 2 }

    private init() {}

    public func attach() { owners += 1 }
    public func detach() { owners = max(0, owners - 1) }
    public func setForegroundTab(_ value: Int) { foregroundTab = value }
}

public struct MusicDockedPlayerBar: View {
    @ObservedObject private var player = MusicPlayer.shared
    var fadesBackgroundWhilePlaying = false

    public init(fadesBackgroundWhilePlaying: Bool = false) {
        self.fadesBackgroundWhilePlaying = fadesBackgroundWhilePlaying
    }

    public var body: some View {
        HStack(spacing: 12) {
            MusicCover(path: player.current?.cover ?? "",
                       size: 40,
                       radius: 8,
                       seed: player.current?.artworkSeed ?? "")
            VStack(alignment: .leading, spacing: 3) {
                Text(player.current?.title ?? "")
                    .font(pfStyled(size: 16, weight: .medium))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                Text(player.current?.artistText ?? "")
                    .font(pfStyled(size: 13))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Button {
                if let track = player.current { player.toggle(track) }
            } label: {
                if !player.loadingId.isEmpty && player.loadingId == (player.current?.id ?? "") {
                    ProgressView().controlSize(.small)
                } else {
                    Image(systemName: player.playing ? "pause.fill" : "play.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .frame(width: 44, height: 44)
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .frame(height: 64)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(C.controlSurface)
                .opacity(fadesBackgroundWhilePlaying && player.playing ? 0.12 : 1)
                .animation(.easeInOut(duration: 0.38), value: player.playing)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture {
            if let track = player.current { MusicSheet.shared.open(track) }
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 20)
                .onEnded { value in
                    if value.translation.height < -44,
                       abs(value.translation.height) > abs(value.translation.width) {
                        if let track = player.current { MusicSheet.shared.open(track) }
                    } else if abs(value.translation.width) > 52,
                              abs(value.translation.width) > abs(value.translation.height) {
                        if value.translation.width < 0 { player.next() }
                        else { player.prev() }
                    }
                }
        )
    }
}

public struct MiniPlayerBall: View {
    @ObservedObject private var player = MusicPlayer.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var barStyle: Bool { UIConfig.num("miniBallStyle", 0) > 0 }

    var hidden: Bool = false

    public init(hidden: Bool = false) {
        self.hidden = hidden
    }

    @AppStorage("miniBallSide") private var side: Int = 1
    @AppStorage("miniBallBottom") private var storedBottom: Double = -1
    @AppStorage("miniBallX") private var storedX: Double = -1
    @AppStorage("miniBallY") private var storedY: Double = -1

    @State private var dx: CGFloat = 0
    @State private var dy: CGFloat = 0
    @State private var dragging = false

    private var dia: CGFloat { max(42, min(76, UIConfig.num("miniBallSize", 54))) }
    private var on: Bool { UIConfig.num("miniBallOn", 1) > 0 }
    private var showing: Bool { on && !hidden && player.current != nil }

    public var body: some View {
        if barStyle {
            miniBar
        } else {
            ballBody
        }
    }

    private var miniBar: some View {
        VStack {
            Spacer(minLength: 0)
            MusicDockedPlayerBar()
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 10).onEnded { v in

                if v.translation.height > 40 { MusicPlayer.shared.stop() }
            })
            .padding(.horizontal, 10)
            .padding(.bottom, L.safeBottom + L.tabH + 8)
        }
        .ignoresSafeArea()
        .opacity(showing ? 1 : 0)
        .allowsHitTesting(showing)
        .transition(.move(edge: .bottom))
        .animation(.easeOut(duration: 0.2), value: showing)
    }

    private var ballBody: some View {
        GeometryReader { geo in
            let w = max(geo.size.width, 1), h = max(geo.size.height, 1)
            let pad = dia / 2 + 6
            let fallbackX = side == 0 ? pad : w - pad
            let fallbackY = h - (storedBottom < 0 ? defaultBottom : CGFloat(storedBottom))
            let restX = storedX < 0 ? fallbackX : min(max(w * CGFloat(storedX), pad), w - pad)
            let restY = storedY < 0 ? fallbackY : min(max(h * CGFloat(storedY), L.safeTop + pad), h - pad)
            let cx = min(max(restX + dx, pad), w - pad)
            let cy = min(max(restY + dy, L.safeTop + pad), h - pad)

            ball
                .contentShape(Circle())

                .onTapGesture { openPlayer() }

                .highPriorityGesture(drag(w: w, h: h))
                .position(x: cx, y: cy)
        }
        .ignoresSafeArea()
        .opacity(showing ? 1 : 0)
        .allowsHitTesting(showing)
    }

    private var defaultBottom: CGFloat { dia / 2 + L.tabH + L.safeBottom + 10 }

    private var ball: some View {
        ZStack {
            MusicBallCoverProgress(
                path: player.current?.cover ?? "",
                seed: player.current?.artworkSeed ?? "",
                size: dia,
                active: showing && !dragging
            )

            MusicPlayButton(playing: player.playing,
                            loading: !player.loadingId.isEmpty && player.loadingId == (player.current?.id ?? ""),
                            size: dia * 0.44)
                .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 1.2))
                .offset(x: dia * 0.33, y: dia * 0.33)
                .onTapGesture {
                    guard let t = MusicPlayer.shared.current else { return }
                    MusicPlayer.shared.toggle(t)
                }

            ZStack {
                Circle().fill(Color.black.opacity(0.55))
                Image(systemName: "xmark")
                    .font(.system(size: dia * 0.17, weight: .bold))
                    .foregroundColor(.white)
            }
            .frame(width: dia * 0.36, height: dia * 0.36)
            .offset(x: -dia * 0.33, y: -dia * 0.33)
            .onTapGesture { MusicPlayer.shared.stop() }
        }
        .frame(width: dia, height: dia)
        .shadow(color: .black.opacity(0.24), radius: 10, y: 4)

        .scaleEffect(dragging ? 1.1 : 1)
        .animation(.easeOut(duration: 0.12), value: dragging)
    }

    private func openPlayer() {
        guard let t = MusicPlayer.shared.current else { return }
        MusicSheet.shared.open(t)
    }

    private func drag(w: CGFloat, h: CGFloat) -> some Gesture {

        DragGesture(minimumDistance: 5)
            .onChanged { v in
                dragging = true
                dx = v.translation.width
                dy = v.translation.height
            }
            .onEnded { v in
                let pad = dia / 2 + 6
                let fallbackX = side == 0 ? pad : w - pad
                let fallbackY = h - (storedBottom < 0 ? defaultBottom : CGFloat(storedBottom))
                let restX = storedX < 0 ? fallbackX : min(max(w * CGFloat(storedX), pad), w - pad)
                let restY = storedY < 0 ? fallbackY : min(max(h * CGFloat(storedY), L.safeTop + pad), h - pad)

                let nx = min(max(restX + v.translation.width, pad), w - pad)
                let ny = min(max(restY + v.translation.height, L.safeTop + pad), h - pad)
                withAnimation(.easeOut(duration: 0.16)) {
                    storedX = Double(nx / w)
                    storedY = Double(ny / h)
                    dx = 0; dy = 0
                }
                dragging = false
            }
    }
}

/// 只让唱片封面和进度环进入动画时间线。旧的 30fps Timer 会驱动整个
/// 悬浮球重新求值；现在静态玻璃、按钮和拖拽坐标不再跟着时钟重绘。
private struct MusicBallCoverProgress: View {
    let path: String
    let seed: String
    let size: CGFloat
    let active: Bool
    @ObservedObject private var player = MusicPlayer.shared
    @ObservedObject private var clock = MusicPlaybackClock.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive

    var body: some View {
        TimelineView(
            .animation(
                minimumInterval: 1.0 / 24.0,
                paused: !active
                    || !player.playing
                    || reduceMotion
                    || !surfaceMotionActive
            )
        ) { timeline in
            let angle = timeline.date
                .timeIntervalSinceReferenceDate * 54
            ZStack {
                MusicCover(
                    path: path,
                    size: size,
                    radius: size / 2,
                    seed: seed
                )
                .overlay {
                    Circle().stroke(
                        Color.white.opacity(0.9),
                        lineWidth: 1
                    )
                }

                Circle()
                    .trim(
                        from: 0,
                        to: max(0.02, min(1, clock.progress))
                    )
                    .stroke(
                        C.green,
                        style: StrokeStyle(
                            lineWidth: 2.5,
                            lineCap: .round
                        )
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(
                        width: size - 1.5,
                        height: size - 1.5
                    )
            }
            .rotationEffect(
                .degrees(angle.truncatingRemainder(dividingBy: 360))
            )
        }
        .frame(width: size, height: size)
    }
}

extension MusicPlayer {

    func setupRemoteControls() {
        let c = MPRemoteCommandCenter.shared()
        UIApplication.shared.beginReceivingRemoteControlEvents()

        c.playCommand.removeTarget(nil)
        c.playCommand.addTarget { [weak self] _ in
            guard self?.current != nil else {
                return .noActionableNowPlayingItem
            }
            Task { @MainActor in self?.remotePlay() }
            return .success
        }

        c.pauseCommand.removeTarget(nil)
        c.pauseCommand.addTarget { [weak self] _ in
            guard self?.current != nil else {
                return .noActionableNowPlayingItem
            }
            Task { @MainActor in self?.remotePause() }
            return .success
        }

        c.togglePlayPauseCommand.removeTarget(nil)
        c.togglePlayPauseCommand.addTarget { [weak self] _ in
            guard self?.current != nil else {
                return .noActionableNowPlayingItem
            }
            Task { @MainActor in
                guard let t = self?.current else { return }
                self?.toggle(t)
            }
            return .success
        }

        c.nextTrackCommand.removeTarget(nil)
        c.nextTrackCommand.addTarget { [weak self] _ in
            guard let self, self.queue.count > 1 else {
                return .noSuchContent
            }
            Task { @MainActor in self.next() }
            return .success
        }
        c.previousTrackCommand.removeTarget(nil)
        c.previousTrackCommand.addTarget { [weak self] _ in
            guard let self, self.queue.count > 1 else {
                return .noSuchContent
            }
            Task { @MainActor in self.prev() }
            return .success
        }

        c.changePlaybackPositionCommand.removeTarget(nil)
        c.changePlaybackPositionCommand.addTarget { [weak self] ev in
            guard let e = ev as? MPChangePlaybackPositionCommandEvent, let self else { return .commandFailed }
            Task { @MainActor in

                guard self.total > 0 else { return }
                self.seek(e.positionTime / self.total)
                self.syncNowPlaying()
            }
            return .success
        }

        c.changePlaybackRateCommand.removeTarget(nil)
        c.changePlaybackRateCommand.supportedPlaybackRates = [
            NSNumber(value: 0.75),
            NSNumber(value: 1),
            NSNumber(value: 1.25),
            NSNumber(value: 1.5),
            NSNumber(value: 2)
        ]
        c.changePlaybackRateCommand.addTarget { [weak self] event in
            guard let event = event as? MPChangePlaybackRateCommandEvent,
                  let self, self.current != nil else {
                return .noActionableNowPlayingItem
            }
            Task { @MainActor in
                self.setRate(event.playbackRate)
                self.syncNowPlaying()
            }
            return .success
        }

        c.skipForwardCommand.removeTarget(nil)
        c.skipForwardCommand.preferredIntervals = [
            NSNumber(value: 15),
            NSNumber(value: 30)
        ]
        c.skipForwardCommand.addTarget { [weak self] event in
            guard let event = event as? MPSkipIntervalCommandEvent,
                  let self, self.total > 0 else {
                return .noActionableNowPlayingItem
            }
            Task { @MainActor in
                self.seek(min(1, (self.seconds + event.interval) / self.total))
            }
            return .success
        }

        c.skipBackwardCommand.removeTarget(nil)
        c.skipBackwardCommand.preferredIntervals = [
            NSNumber(value: 15),
            NSNumber(value: 30)
        ]
        c.skipBackwardCommand.addTarget { [weak self] event in
            guard let event = event as? MPSkipIntervalCommandEvent,
                  let self, self.total > 0 else {
                return .noActionableNowPlayingItem
            }
            Task { @MainActor in
                self.seek(max(0, (self.seconds - event.interval) / self.total))
            }
            return .success
        }

        c.stopCommand.removeTarget(nil)
        c.stopCommand.addTarget { [weak self] _ in
            guard self?.current != nil else {
                return .noActionableNowPlayingItem
            }
            Task { @MainActor in self?.stop() }
            return .success
        }
    }

    private func remotePlay() {
        systemMusicResume()
    }

    private func remotePause() {
        pause()
    }

    func syncNowPlaying() {

        let c = MPRemoteCommandCenter.shared()
        let canSkip = queue.count > 1
        if c.nextTrackCommand.isEnabled != canSkip { c.nextTrackCommand.isEnabled = canSkip }
        if c.previousTrackCommand.isEnabled != canSkip { c.previousTrackCommand.isEnabled = canSkip }
        guard let t = current else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            c.playCommand.isEnabled = false
            c.pauseCommand.isEnabled = false
            c.togglePlayPauseCommand.isEnabled = false
            c.changePlaybackPositionCommand.isEnabled = false
            c.changePlaybackRateCommand.isEnabled = false
            c.skipForwardCommand.isEnabled = false
            c.skipBackwardCommand.isEnabled = false
            c.stopCommand.isEnabled = false
            return
        }
        c.playCommand.isEnabled = true
        c.pauseCommand.isEnabled = true
        c.togglePlayPauseCommand.isEnabled = true
        c.changePlaybackPositionCommand.isEnabled = total > 0
        c.changePlaybackRateCommand.isEnabled = true
        c.skipForwardCommand.isEnabled = total > 0
        c.skipBackwardCommand.isEnabled = total > 0
        c.stopCommand.isEnabled = true
        var info: [String: Any] = [:]
        info[MPMediaItemPropertyTitle] = t.title
        info[MPMediaItemPropertyArtist] = t.artistText
        info[MPMediaItemPropertyAlbumTitle] = Tr("星言听一听")
        info[MPMediaItemPropertyAlbumArtist] = t.artistText
        if total > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = total
        }
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = seconds
        info[MPNowPlayingInfoPropertyPlaybackRate] =
            playing ? Double(rate) : 0.0
        info[MPNowPlayingInfoPropertyDefaultPlaybackRate] = Double(rate)
        info[MPNowPlayingInfoPropertyIsLiveStream] = false
        info[MPNowPlayingInfoPropertyMediaType] =
            NSNumber(value: MPNowPlayingInfoMediaType.audio.rawValue)
        info[MPNowPlayingInfoPropertyExternalContentIdentifier] = t.id
        if let index = queue.firstIndex(where: { $0.id == t.id }) {
            info[MPNowPlayingInfoPropertyPlaybackQueueIndex] =
                NSNumber(value: index)
            info[MPNowPlayingInfoPropertyPlaybackQueueCount] =
                NSNumber(value: queue.count)
        }
        if let remote = API.shared.assetURL(t.url) {
            info[MPNowPlayingInfoPropertyAssetURL] = remote.absoluteString
        }
        if let art = MusicPlayer.cachedArtwork(t) {
            info[MPMediaItemPropertyArtwork] =
                MPMediaItemArtwork(boundsSize: art.size) { _ in art }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = playing ? .playing : .paused
    }

    static func cachedArtwork(_ t: MusicTrack) -> UIImage? {
        let key = t.id as NSString
        if let hit = musicNowPlayingArtworkCache.object(forKey: key) {
            return hit
        }
        guard let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else { return nil }
        let p = caches.appendingPathComponent("musiccover").appendingPathComponent("\(t.id)")
        guard let image = UIImage(contentsOfFile: p.path) else { return nil }
        musicNowPlayingArtworkCache.setObject(image, forKey: key)
        return image
    }
}
