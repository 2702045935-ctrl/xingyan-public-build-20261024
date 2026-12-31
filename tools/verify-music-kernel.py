#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
FEATURE = ROOT / "Modules" / "MusicFeature"
KERNEL = (FEATURE / "SystemMusicKernel.swift").read_text(encoding="utf-8")
PLAYER = (FEATURE / "MusicShare.swift").read_text(encoding="utf-8")
FULL_PLAYER = PLAYER[PLAYER.index("public struct MusicPlayingView"):]
MAIN_TAB = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
BALL = (FEATURE / "MiniPlayerBall.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
PRESENCE = (FEATURE / "MusicPresenceStore.swift").read_text(encoding="utf-8")
SIDEBAR = (FEATURE / "MusicPlayerModeSidebar.swift").read_text(encoding="utf-8")
Q_BADGE = (FEATURE / "MusicQCoverBadge.swift").read_text(encoding="utf-8")
NATIVE_CHAT = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
HOST = (ROOT / "Sources" / "MusicFeatureHost.swift").read_text(
    encoding="utf-8"
)
SUPPORT = (FEATURE / "MusicFeatureSupport.swift").read_text(encoding="utf-8")
REALTIME = (ROOT / "Sources" / "Realtime.swift").read_text(encoding="utf-8")
KEEPALIVE = (ROOT / "Sources" / "KeepAlive.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("music kernel verification failed: " + message)


require(
    "AVAudioSession.interruptionNotification" in KERNEL
    and "AVAudioSession.routeChangeNotification" in KERNEL
    and "AVAudioSession.mediaServicesWereResetNotification" in KERNEL
    and "oldDeviceUnavailable" in KERNEL
    and "newDeviceAvailable" in KERNEL,
    "music kernel must recover from interruptions, route changes and media-service resets",
)
require(
    "preferredForwardBuffer" in KERNEL
    and "waitsToMinimizeStalling" in KERNEL
    and "NWPathMonitor" in KERNEL
    and "20_000_000_000" in KERNEL,
    "music kernel must adapt buffering to network and publish a bounded heartbeat",
)
require(
    ".allowAirPlay" in KERNEL
    and ".allowBluetoothA2DP" in KERNEL
    and "MPNowPlayingInfoPropertyPlaybackQueueIndex" in BALL
    and "MPNowPlayingInfoPropertyPlaybackQueueCount" in BALL
    and "MPNowPlayingInfoPropertyAssetURL" in BALL
    and "MPNowPlayingInfoPropertyMediaType" in BALL
    and "changePlaybackRateCommand" in BALL
    and "skipForwardCommand" in BALL
    and "skipBackwardCommand" in BALL
    and "stopCommand" in BALL,
    "system music must expose route, queue, rate and lock-screen seek metadata",
)
require(
    "UIApplication.didEnterBackgroundNotification" in PLAYER
    and "UIApplication.willEnterForegroundNotification" in PLAYER
    and "reassertAudioContinuity()" in PLAYER
    and "if !player.isPlaying {\n                player.play()" in PLAYER
    and "if stream.rate == 0 {\n                stream.play()" in PLAYER
    and "if MusicPlayer.shared.playing {" in KEEPALIVE
    and "Realtime.shared.start()\n                    return" in KEEPALIVE,
    "playing music must keep its playback session alive across app backgrounding "
    "instead of starting a competing silent keep-alive track",
)
require(
    "MusicFeatureNotifications.callActiveChanged" in KERNEL
    and "systemMusicDucking" in KERNEL
    and "systemMusicDucking" in PLAYER,
    "an active call must duck rather than abruptly replace music audio",
)
require(
    "SystemMusicHost" in PLAYER
    and "kernel.attach(self)" in PLAYER
    and "kernel.begin(t)" in PLAYER
    and "kernel.update(position: seconds, duration: total, playing: playing)" in PLAYER
    and "systemMusicPrefetchNext()" in PLAYER
    and "prefetchNextTrack()" in PLAYER,
    "MusicPlayer must use the system kernel and prewarm the next queued track",
)
require(
    '"music.player.currentTrack.v1"' in PLAYER
    and "restorePersistedCurrentTrack()" in PLAYER
    and "persistCurrentTrack(t)" in PLAYER
    and "if let current = player.current,\n"
        "           !selected.contains(where: { $0.id == current.id })" in PLAYER
    and "guard player.current == nil else { return }" in PLAYER,
    "music must restore the last actual track and reconcile its queue "
    "without restarting from the same first song on every launch",
)
require(
    '"playing": playing' in API
    and '"position": seconds.isFinite ? max(0, seconds) : 0' in API
    and '"duration": duration.isFinite ? max(0, duration) : 0' in API,
    "now-playing presence must include playback state and progress",
)
require(
    "musicPresence" in SERVER
    and "friendIds(user.id).forEach" in SERVER
    and "playing: it.playing !== false" in SERVER
    and "position: Math.max(0, Number(it.position) || 0)" in SERVER,
    "server presence must fan out to friends and return live position state",
)
require(
    'ev.type == "musicPresence"' in REALTIME
    and ".chrisMusicPresenceChanged" in REALTIME
    and ".chrisMusicPresenceChanged" in PLAYER
    and "friend.liveProgress" in PLAYER,
    "friend music cards must refresh in real time and render live progress",
)
require(
    "public final class MusicPresenceStore" in PRESENCE
    and "struct MusicListeningRing" in PRESENCE
    and "musicOrbit.layer.add(spin" in NATIVE_CHAT
    and "musicListening" in NATIVE_CHAT
    and "musicOrbit.isHidden = !listening" in NATIVE_CHAT,
    "friends who are listening must animate their chat avatars and stop on pause",
)
listen_start = PLAYER.index("struct ListenView: View")
listen_end = PLAYER.index("private var libraryBody", listen_start)
listen_entry = PLAYER[listen_start:listen_end]
player_only = PLAYER[
    PLAYER.index("private var playerOnlyBody"):
    PLAYER.index("private var libraryBody")
]
require(
    "if sendMode {" in listen_entry
    and "playerOnlyBody" in listen_entry
    and "sendMode || player.current == nil" not in listen_entry
    and "MusicPlayingView(onExit: leaveListen" in listen_entry,
    "the music tab must enter the full player directly while keeping send-mode picking",
)
require(
    "MusicPlayingView(onExit: leaveListen" in player_only
    and "musicList" not in player_only
    and "正在准备音乐" not in player_only
    and "曲库暂时没有音乐" not in player_only
    and "ProgressView()" in player_only,
    "the music entry must render the player from its first frame instead "
    "of replacing it with a loading or preview page",
)
require(
    "private func bindDirectPlayerEntry()" in PLAYER
    and "player.setQueue(next, adaptive: true)" in PLAYER
    and "musicSheet.open(first)" in PLAYER
    and ".onAppear { bindDirectPlayerEntry() }" in player_only
    and "await refreshTracks(force: true)\n            bindDirectPlayerEntry()" in player_only,
    "the first frame must bind the current recommendation to the full player "
    "before the async library refresh completes",
)
require(
    MAIN_TAB.count("MusicPlayingView(onExit: { closeMusicOverlay() })") >= 2
    and "private func closeMusicOverlay()" in MAIN_TAB
    and "name: .chrisExitMusicRoute" in MAIN_TAB
    and "for: .chrisExitMusicRoute" in (
        ROOT / "Sources" / "StarWorldSystemView.swift"
    ).read_text(encoding="utf-8"),
    "overlay players must close through an explicit exit action",
)
require(
    "&& !musicSheet.open" in MAIN_TAB,
    "the root tab dock must hide while the full music player is presented",
)
portrait_start = PLAYER.index("private func portraitPlayer")
portrait_end = PLAYER.index("private func landscapePlayer", portrait_start)
portrait = PLAYER[portrait_start:portrait_end]
require(
    "private var lyricTopBar" in PLAYER
    and "private var lyricTrackHeader" in PLAYER
    and "private var songSwitchGesture" in PLAYER
    and "private var exitSwipeGesture" not in PLAYER
    and "private func lyricsCard(width: CGFloat, height: CGFloat)" in PLAYER
    and "private func portraitFlipCard(width: CGFloat, height: CGFloat)" in PLAYER
    and "private func portraitCoverFace(width: CGFloat, height: CGFloat)" in PLAYER
    and "rotation3DEffect(.degrees(flipped ? -90 : 0)" in PLAYER
    and "rotation3DEffect(.degrees(flipped ? 0 : 90)" in PLAYER
    and "let cardWidth = max(280, min(380, size.width - 40))" in PLAYER
    and "let cardHeight = min(380, max(320, L.height * 0.398))" in PLAYER
    and "return min(size.height - 24, size.width * 0.46)" in PLAYER
    and "let halfWidth = max(1, size.width / 2)" in PLAYER
    and ".frame(\n                    width: halfWidth,\n                    height: size.height\n                )" in PLAYER
    and "private func landscapePlayer(size: CGSize) -> some View" in PLAYER
    and "ZStack(alignment: .bottomTrailing)" in PLAYER
    and "MusicPresenceSeal(" in PLAYER
    and "lyricsViewport" in portrait
    and "artworkPanel" not in portrait
    and "private struct SmoothLyricWindow: View" in PLAYER
    and "minimumInterval: 1.0 / 20.0" in PLAYER
    and "|| reduceMotion" in PLAYER
    and "|| !surfaceMotionActive" in PLAYER
    and "MusicLyricsCache.shared.lines" in PLAYER
    and "NativeMediaGlassSurface(" not in FULL_PLAYER
    and "chromeButtonFill, in: Circle()" in FULL_PLAYER
    and 'Tr("翻到歌词")' in PLAYER
    and "MusicPlayer.shared.next()" in PLAYER
    and "MusicPlayer.shared.prev()" in PLAYER
    and "transportSideControl" not in PLAYER
    and "vertical < 0" in PLAYER
    and ".simultaneousGesture(songSwitchGesture)" in PLAYER
    and ".simultaneousGesture(exitSwipeGesture)" not in PLAYER
    and ".swipeBack { closeMe() }" in PLAYER,
    "the lyric board must switch songs vertically and exit only from the screen edge",
)
queue_start = PLAYER.index("private var queueEmptyCard")
queue_end = PLAYER.index("private var musicCardJSON", queue_start)
queue = PLAYER[queue_start:queue_end]
require(
    "FullPlayerAmbient(track: player.current ?? t)" in queue
    and ".scrollContentBackground(.hidden)" in queue
    and "chromeButtonFill" in queue
    and "MusicArtTimeline(" in PLAYER
    and "Canvas(opaque: false, rendersAsynchronously: true)" in PLAYER
    and "onCommit: { value in\n                    player.seek(value)" in PLAYER
    and 'Image(systemName: player.playing\n                              ? "pause.fill" : "play.fill")' in PLAYER
    and 'Image(systemName: "backward.end.fill")' in PLAYER
    and 'Image(systemName: "forward.end.fill")' in PLAYER,
    "the playlist and transport controls must share the full-player atmosphere",
)
ambient_start = PLAYER.index("private struct FullPlayerAmbient")
ambient_end = PLAYER.index("private struct MusicPrimaryTransportStyle", ambient_start)
ambient = PLAYER[ambient_start:ambient_end]
require(
    "@StateObject private var palettes = MusicArtworkPaletteStore.shared" in ambient
    and "palette.primary.opacity" in ambient
    and "palette.secondary.opacity" in ambient
    and "primePalette()" in ambient
    and ".brightness(0.025)" in ambient
    and ambient.count(".drawingGroup()") >= 1
    and ".blendMode(" not in ambient
    and ".opacity(0.76)" in ambient
    and ambient.count(".mask {") >= 1
    and "detail-\\(ambientCover)" not in ambient
    and "maxSide: 220" in ambient
    and "duration: 14" not in ambient
    and "repeatForever" not in ambient
    and "player.level" not in ambient
    and "scheme == .dark ? 0.66 : 0.24" in ambient
    and ".frame(width: geo.size.width," in PLAYER
    and "height: geo.size.height)" in PLAYER
    and PLAYER.count("FullPlayerAmbient(track: t)") == 1,
    "full-player ambience must derive restrained colour from the artwork",
)
require(
    "private var playerChromeBase: Color { Color(uiColor: .systemBackground) }" in PLAYER
    and "playerChromeBase.opacity(scheme == .dark ? 0.54 : 0.22)" in PLAYER
    and "playerChromeBase.opacity(scheme == .dark ? 0.16 : 0.05)" in PLAYER
    and "private struct MusicArtTimeline: View" in PLAYER
    and "Gradient(colors: [" in PLAYER
    and ".shadow(color: glow.opacity(0.72)" in PLAYER
    and ".accessibilityLabel(Tr(\"播放进度\"))" in PLAYER,
    "dark chrome masks and progress must use the interactive artwork timeline",
)
require(
    "private struct MusicTransportOrbit: View" in PLAYER
    and "minimumInterval: 1.0 / 12.0" in PLAYER
    and "private struct MusicPlayBubbleField: View" not in PLAYER
    and ".opacity(playing ? 1 : 0.72)" in PLAYER,
    "the background orbit may remain decorative but controls stay native",
)
require(
    "private static let samplingContext = CIContext(" in PLAYER
    and "private var artworkPaletteKey: String" in PLAYER
    and "return cover.isEmpty ? (t?.artworkSeed ?? \"music\") : cover"
    in PLAYER
    and "palettes.palette(for: artworkPaletteKey)" in PLAYER
    and "private static let palettes:" in PLAYER
    and "paused: !playing" in PLAYER
    and "surfaceMotionActive" in PLAYER,
    "music presentation must reuse Core Image sampling, key fallback art "
    "by track seed and stop decorative timelines off-surface",
)
require(
    "func prewarm(_ track: MusicTrack)" in PLAYER
    and "RemoteImage.downsampled(data, maxSide: 160)" in PLAYER
    and "MusicArtworkPaletteStore.shared.prewarm(t)" in PLAYER
    and "MusicArtworkPaletteStore.shared.prewarm(next)" in PLAYER
    and "guard let url = API.shared.assetURL(t.url) else { return }\n        current = t" in PLAYER
    and "ImageStore.shared.get(cacheKey)" in PLAYER
    and "getBestAvailable(cacheKey)" not in PLAYER[
        PLAYER.index("func prewarm(_ track: MusicTrack)"):
        PLAYER.index("private struct FullPlayerAmbient")
    ]
    and "palette.primary.opacity(scheme == .dark ? 0.52 : 0.34)" in PLAYER
    and ".animation(.easeOut(duration: 0.24), value: ambientCover)" in PLAYER
    and ".animation(.easeOut(duration: 0.28), value: palette.key)" in PLAYER
    and ".id(path)" in PLAYER
    and ".id(ambientCover)" in PLAYER
    and "maxSide: 220" in PLAYER
    and ".blur(radius: 46, opaque: false)" in PLAYER
    and "await Task.detached(priority: .utility) {\n                ImageStore.shared.diskWrite(cacheKey, data)"
    in PLAYER
    and "await Task.detached(priority: .utility) {\n                    try? d.write(to: to, options: .atomic)"
    in PLAYER
    and "await Task.detached(priority: .utility) {\n            ImageStore.shared.diskWrite(key, data)"
    in SUPPORT,
    "track changes must reset the remote artwork state and paint a deterministic "
    "per-track ambience immediately while cached cover colours are prewarmed "
    "without disk writes or oversized blur textures blocking the main thread",
)
require(
    "let catalog = Array(tracks.prefix(3_000))" in PLAYER
    and "var remaining = Array(ranked.prefix(480))" in PLAYER
    and "minimumInterval: 1.0 / 20.0" in PLAYER
    and "NativeMediaGlassSurface(" not in PLAYER[
        PLAYER.index("struct MusicPresenceSeal"):
        PLAYER.index("private struct MusicTransportOrbit")
    ]
    and ".blur(" not in PLAYER[
        PLAYER.index("struct MusicPresenceSeal"):
        PLAYER.index("private struct MusicTransportOrbit")
    ]
    and "Circle()\n                    .trim(from: 0.06, to: 0.34)" in PLAYER[
        PLAYER.index("struct MusicPresenceSeal"):
        PLAYER.index("private struct MusicTransportOrbit")
    ]
    and "let angle = playing ? time * 42 : -72" in PLAYER[
        PLAYER.index("struct MusicPresenceSeal"):
        PLAYER.index("private struct MusicTransportOrbit")
    ]
    and "MusicCover(\n                    path: cover,\n                    size: core"
    in PLAYER[
        PLAYER.index("struct MusicPresenceSeal"):
        PLAYER.index("private struct MusicTransportOrbit")
    ],
    "music queues and lyric motion must use bounded synchronous work so "
    "large catalogs do not block taps or transitions",
)
require(
    SIDEBAR.count("mode(\"") >= 60
    and "private static let featuredIDs" in SIDEBAR
    and "private static let sectionSpecs" in SIDEBAR
    and 'Text(Tr("听歌模式"))' in SIDEBAR
    and 'sectionHeader(Tr("精选"))' in SIDEBAR
    and "private func featuredCard(" in SIDEBAR
    and "private func modeRow(" in SIDEBAR
    and "MusicPlayerModeSidebar(" in PLAYER
    and "trackCover: t?.cover ?? \"\"" in PLAYER
    and "highlight: palette.highlight" in PLAYER
    and "cover: trackCover" in SIDEBAR
    and "selectedListeningModeID" in PLAYER
    and 'Image(systemName: "line.3.horizontal")' in PLAYER,
    "the full player must expose the Apple Music style grouped 60-mode side panel",
)
require(
    "@Environment(\\.colorScheme) private var scheme" in SIDEBAR
    and "private struct MusicSidebarSection: Identifiable" in SIDEBAR
    and "private struct MusicSidebarPressStyle: ButtonStyle" in SIDEBAR
    and "L.safeTop" in SIDEBAR
    and 'Image(systemName: "checkmark")' in SIDEBAR
    and "Text(\"\\(MusicListeningModes.all.count)\")" in SIDEBAR
    and "NativeMediaGlassSurface(" not in SIDEBAR
    and "MusicPresenceSeal(" in SIDEBAR
    and "private var panelBackground: Color" in SIDEBAR
    and "Color(hex: scheme == .dark ? 0x151517 : 0xF7F5F2)" in SIDEBAR
    and "RoundedRectangle(cornerRadius: 28" in SIDEBAR,
    "the mode sidebar must use Apple-style typography, grouped solid surfaces, "
    "a live record glyph and a clear selected state without stacked glass",
)
require(
    "var freshnessBoost: Int" in SIDEBAR
    and "var familiarityBoost: Int" in SIDEBAR
    and "var explorationBoost: Int" in SIDEBAR
    and "func affinity(for track: MusicTrack) -> Int" in SIDEBAR
    and "categoryHints.contains(track.displayCategory)" in SIDEBAR
    and "listeningMode.affinity(for: track)" in PLAYER
    and "modeJitter(track)" in PLAYER
    and "return hash % 901" in PLAYER
    and "let catalog = player.queue" in PLAYER
    and "listeningModeID: item.id" in PLAYER,
    "each listening mode must modulate the queue instead of only changing its label",
)
require(
    "struct MusicQCoverBadge: View" in Q_BADGE
    and 'Image(systemName: "music.note")' in Q_BADGE
    and "MusicQCoverBadge(" in PLAYER
    and "primary: palette.primary" in PLAYER
    and "secondary: palette.secondary" in PLAYER,
    "the cover must show the colour-reactive borderless Q music badge",
)
menu_start = PLAYER.index("private var playbackMenu")
menu_end = PLAYER.index("private func seekTo", menu_start)
overflow = PLAYER[menu_start:menu_end]
require(
    'Label(Tr("转发给朋友")' in overflow
    and 'Label(Tr("系统分享")' in overflow
    and 'Label(Tr("播放列表")' in overflow
    and 'likeIt()' in overflow
    and "playerActions(" not in PLAYER
    and "private func playerAction(" not in PLAYER,
    "secondary music actions must live in one overflow menu instead of a "
    "flat control row",
)
require(
    "private func socialActionLabel(" in PLAYER
    and "private var socialActionButtons: some View" in PLAYER
    and '"bubble.left.fill"' in PLAYER
    and '"arrowshape.turn.up.right.fill"' in PLAYER
    and "private struct MusicCommentsSheet: View" in PLAYER
    and "commentsOpen = true" in PLAYER
    and "API.shared.musicComments" in PLAYER
    and "API.shared.musicComment" in PLAYER
    and "func musicComments(_ id: String) async -> [MusicCommentItem]"
    in SUPPORT
    and "func musicComment(\n        _ id: String,\n        text: String"
    in SUPPORT
    and "API.shared.musicComments(id)" in HOST
    and "API.shared.musicComment(id, text: text)" in HOST
    and "/api/music/comments" in API
    and "/api/music/comment" in API
    and "parts[1] === 'comments'" in SERVER
    and "parts[1] === 'comment'" in SERVER
    and ".ignoresSafeArea(.container, edges: .horizontal)" in PLAYER,
    "music must expose designed like, comment and share actions, persist "
    "comments and fill the landscape width without safe-area rails",
)
require(
    "final class MusicPlaybackClock: ObservableObject" in PLAYER
    and "@Published private(set) var snapshot = MusicPlaybackClockSnapshot()"
    in PLAYER
    and "@Published public private(set) var progress" not in PLAYER
    and "@Published public private(set) var seconds" not in PLAYER
    and "private func updatePlaybackPosition(" in PLAYER
    and "RunLoop.main.add(next, forMode: .common)" in PLAYER
    and "s - syncedSecond >= 15" in PLAYER
    and "private struct MusicProgressControl: View" in PLAYER
    and "private struct MusicHomeLyricPreview: View" in PLAYER
    and "private struct MusicBallCoverProgress: View" in BALL
    and "musicNowPlayingArtworkCache" in BALL
    and "MusicPlaybackClock.shared" in PLAYER,
    "high-frequency playback progress must be isolated from the full player "
    "and lists, stay alive in common run-loop mode, throttle lock-screen "
    "updates and cache now-playing artwork",
)
require(
    "python3 tools/verify-music-kernel.py" in WORKFLOW,
    "music kernel regression must run in the iOS gate",
)
FEED = (ROOT / "Modules" / "VideoFeature" / "FeedView.swift").read_text(
    encoding="utf-8"
)
VIDEO_HOST = (ROOT / "Sources" / "VideoFeatureHost.swift").read_text(
    encoding="utf-8"
)
require(
    "videoMusicIsActive" in FEED
    and "restoreMusicAudioSession" in FEED
    and "videoCallIsBusy" in FEED
    and "MusicPlayer.shared.current != nil" in VIDEO_HOST
    and "_ = SystemMusicKernel.shared.activateSession()" in VIDEO_HOST
    and "CallCenter.shared.phase.isBusy" in VIDEO_HOST
    and "Music and video share one app audio session" in FEED,
    "leaving video must not deactivate the shared audio session under playing music",
)
require(
    "private func nativeMusicPresenceItem(" in CHATS
    and "private func nativeMusicPresenceLine(" in CHATS
    and 'return "♪ " + body' in CHATS
    and "let showsMusicPreview = musicListening" in CHATS
    and "&& draft.isEmpty" in CHATS
    and "&& !mentioned" in CHATS
    and "&& chat.unreadCount == 0" in CHATS
    and "if showsMusicPreview { preview = musicLine }" in CHATS
    and "private func chatMusicVisualSignature(" in CHATS
    and "chatContactVisualSignature(chat))-\\(chatMusicVisualSignature(chat))" in CHATS
    and ".onChange(of: musicPresence.byUser)" in CHATS,
    "conversation rows must show the listening friend and track without hiding drafts or unread messages",
)
require(
    'UIConfig.num("miniBallStyle", 0)' in BALL
    and 'case "miniBallX"' not in BALL
    and '@AppStorage("miniBallX")' in BALL
    and '@AppStorage("miniBallY")' in BALL
    and "private func drag(w: CGFloat, h: CGFloat)" in BALL
    and MAIN_TAB.count("overlay(MiniPlayerBall())") >= 3
    and "MiniPlayerBall(hidden: tab == 0)" in MAIN_TAB
    and "MiniPlayerBall()" in CHATS,
    "the draggable mini player must be available from the app root and covered pages",
)

print("music-kernel: passed")
