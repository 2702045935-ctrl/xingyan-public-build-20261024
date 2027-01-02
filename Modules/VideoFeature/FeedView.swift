import SwiftUI
import AVKit
import CoreTransferable
import PhotosUI
import UIKit
import UniformTypeIdentifiers
import XingyanStreamingCore

private enum LocalVideoPickError: Error {
    case storageUnavailable
}

private struct PickedLocalVideo: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { received in
            let ext = received.file.pathExtension.isEmpty
                ? "mov"
                : received.file.pathExtension
            guard let staged = LocalStore.stageOutboxFile(
                from: received.file,
                kind: "video",
                name: "feed-\(UUID().uuidString).\(ext)"
            ) else {
                throw LocalVideoPickError.storageUnavailable
            }
            return Self(url: staged)
        }
    }
}

private struct PublishLocalVideoPreview: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PublishVideoSurfaceView {
        let view = PublishVideoSurfaceView()
        view.load(url)
        return view
    }

    func updateUIView(_ uiView: PublishVideoSurfaceView, context: Context) {
        uiView.load(url)
    }
}

private final class PublishVideoSurfaceView: UIView {
    override static var layerClass: AnyClass { AVPlayerLayer.self }

    private var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }
    private var player: AVPlayer?
    private var sourceURL: URL?
    private var endObserver: NSObjectProtocol?

    func load(_ url: URL) {
        playerLayer.videoGravity = .resizeAspectFill
        if sourceURL == url {
            player?.play()
            return
        }
        if let token = endObserver {
            NotificationCenter.default.removeObserver(token)
        }
        endObserver = nil
        player?.pause()

        let item = AVPlayerItem(url: url)
        let next = AVPlayer(playerItem: item)
        next.isMuted = true
        next.actionAtItemEnd = .none
        player = next
        sourceURL = url
        playerLayer.player = next
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak next] _ in
            next?.seek(to: .zero)
            next?.play()
        }
        next.play()
    }

    deinit {
        player?.pause()
        if let token = endObserver {
            NotificationCenter.default.removeObserver(token)
        }
    }
}

public struct FeedAuthor: Decodable, Hashable {
    public var id: String?
    public var name: String?
    public var avatar: String?
}

public struct FeedItem: Decodable, Identifiable, Hashable {
    public var id: String
    public var video: String?

    public var hls: String?
    public var cover: String?

    public var playPath: String {
        if let h = hls, !h.isEmpty { return h }
        return video ?? ""
    }
    public var desc: String?
    public var music: String?
    public var tag: String?

    public var ep: String?
    public var epTotal: Int?
    public var series: String?
    public var seriesName: String?
    public var favorited: Bool?
    public var favorites: Int?
    public var author: FeedAuthor?
    public var createdAt: String?
    public var likes: Int?
    public var liked: Bool?

    public var followed: Bool?
    public var comments: Int?
    public var shares: Int?
    public var mine: Bool?
    public var visibility: String?
}

public struct ChannelsView: View {
    @ObservedObject private var app = VideoAppState.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    var embedded = false
    var active = true
    var startingItems: [FeedItem]? = nil
    var startingItemID: String? = nil
    var openPublisherOnAppear = false
    var onBack: (() -> Void)? = nil
    var hidesLandscapeBack = false

    @State private var items: [FeedItem] = []

    @State private var index = 0

    @State private var tab = 2
    @State private var loading = true
    @State private var commentFor: FeedItem?
    @State private var commentsExpanded = false

    @State private var shareItem: FeedItem?
    @State private var forwardItem: FeedItem?
    @State private var commentText = ""
    @State private var comments: [FeedCommentItem] = []
    @State private var pickOpen = false
    @State private var picked: PhotosPickerItem?
    @State private var uploading = false

    @State private var uploadProgress: Double = 0
    @State private var uploadStage = ""

    @State private var pendingCover: UIImage?
    @State private var showPublish = false
    @State private var publishDesc = ""
    @State private var publishMusic = ""
    @State private var publishVisibility = "public"
    @State private var pendingVideoPath = ""
    @State private var pendingVideoLocalURL: URL?
    @State private var pendingCoverPath = ""
    @State private var pendingCoverLocalPath = ""
    @State private var publishError = ""
    @State private var publishing = false
    @State private var coverPickOpen = false
    @State private var coverPicked: PhotosPickerItem?
    @State private var uploadJobID = UUID()
    @State private var uploadMB: Double = 0
    @State private var trim = 0
    @State private var style = FeedStyle()
    @State private var flags = FeedFlags()
    @State private var loadingMore = false
    public init(embedded: Bool = false,
                active: Bool = true,
                startingItems: [FeedItem]? = nil,
                startingItemID: String? = nil,
                openPublisherOnAppear: Bool = false,
                onBack: (() -> Void)? = nil,
                hidesLandscapeBack: Bool = false) {
        self.embedded = embedded
        self.active = active
        self.startingItems = startingItems
        self.startingItemID = startingItemID
        self.openPublisherOnAppear = openPublisherOnAppear
        self.onBack = onBack
        self.hidesLandscapeBack = hidesLandscapeBack
    }

    public var body: some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            ZStack {
                videoCanvas.ignoresSafeArea()
                if loading && items.isEmpty {
                    ProgressView().tint(.white)
                } else if items.isEmpty {
                    Text(Tr("视频号还没有内容\n去后台 data/feed.json 加，或者点右上角 ＋ 发一条"))
                        .font(pf(14)).foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                } else if landscape {
                    landscapeFeed(geo)
                } else {
                    videoPager(
                        width: geo.size.width,
                        height: geo.size.height,
                        landscapeChrome: false
                    )
                }
                topBar
            }
            .allowsHitTesting(commentFor == nil)
            .contentShape(Rectangle())
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar(!embedded)
        .swipeBack(!embedded) {
            if let onBack {
                onBack()
            } else {
                dismiss()
            }
        }

        .overlay(alignment: .bottom) {
            if let item = commentFor {
                commentOverlay(item)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(80)
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.88),
                   value: commentFor?.id)
        .animation(.spring(response: 0.30, dampingFraction: 0.90),
                   value: commentsExpanded)

        .sheet(item: $shareItem) { item in
            VideoShareSheet(
                item: item,
                onForward: { forwardItem = item },
                onToMoments: {
                    UIPasteboard.general.string = item.video ?? ""
                    app.show(Tr("链接已复制，去「发现 → 朋友圈」粘贴就能发"))
                },
                onFavorite: {
                    Task {
                        if let r = try? await API.shared.feedFavorite(item.id) {
                            app.show((r.favorited ? Tr("已收藏") : Tr("已取消收藏")))
                            await load()
                        }
                    }
                },
                onSaveLocal: {
                    UIPasteboard.general.string = item.video ?? ""
                    app.show(Tr("视频链接已复制；保存到相册会占内存，先在聊天里发给自己也能存"))
                },
                onHide: {
                    app.show(Tr("已经减少这类视频的推荐"))
                }
            )
            .environmentObject(app)
        }
        .sheet(item: $forwardItem) { item in
            VideoForwardPicker(link: item.video ?? "")
                .environmentObject(app)
        }
        .fullScreenCover(isPresented: $showPublish) {
            publishEditor
        }
        .photosPicker(isPresented: $pickOpen, selection: $picked, matching: .videos)
        .onChange(of: picked) { v in Task { await uploadPicked(v) } }
        .photosPicker(isPresented: $coverPickOpen, selection: $coverPicked, matching: .images)
        .onChange(of: coverPicked) { item in
            Task {
                guard let item,
                      let data = try? await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else { return }
                pendingCover = image
                pendingCoverPath = ""
                pendingCoverLocalPath = LocalStore.writeOutboxData(
                    data,
                    kind: "image",
                    name: "feed-cover-\(UUID().uuidString).jpg"
                )?.path ?? ""
                coverPicked = nil
            }
        }
        .task {
            await load()
            if active { PlayerPool.shared.focus(items: items, index: index) }
        }

        .onChange(of: index) { i in
            if active { PlayerPool.shared.focus(items: items, index: i) }
            if i >= items.count - 2 { Task { await loadMore() } }
        }

        .onAppear {
            if active {
                activatePlaybackSession()
                setVideoLandscape(true)
            }
            if openPublisherOnAppear {
                pickOpen = true
            }
        }
        .onChange(of: active) { on in
            if on {
                activatePlaybackSession()
                PlayerPool.shared.focus(items: items, index: index)
                setVideoLandscape(true)
            } else {
                setVideoLandscape(false)
                suspendPlaybackSession(release: true)
            }
        }
        .onDisappear {
            setVideoLandscape(false)
            suspendPlaybackSession()
        }
    }

    private var videoCanvas: Color {
        AppCanvas.isDark(appearance: app.appearance, scheme: scheme)
            ? C.chatRowBg
            : .black
    }

    @ViewBuilder
    private func videoPager(
        width: CGFloat,
        height: CGFloat,
        landscapeChrome: Bool
    ) -> some View {
        if #available(iOS 17.0, *) {
            ScrollView(.vertical, showsIndicators: false) {
                feedPages(
                    width: width,
                    height: height,
                    landscapeChrome: landscapeChrome
                )
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: Binding(
                get: { index },
                set: { next in if let next { index = next } }
            ))
        } else {
            ScrollView(.vertical, showsIndicators: false) {
                feedPages(
                    width: width,
                    height: height,
                    landscapeChrome: landscapeChrome
                )
            }
        }
    }

    private func landscapeFeed(
        _ geo: GeometryProxy
    ) -> some View {
        HStack(spacing: 0) {
            videoPager(
                width: geo.size.width / 2,
                height: geo.size.height,
                landscapeChrome: true
            )
            .frame(
                width: geo.size.width / 2,
                height: geo.size.height
            )

            landscapeInfoPanel(
                width: geo.size.width / 2,
                height: geo.size.height
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .overlay {
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 0.5)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private func landscapeInfoPanel(
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        let item = items.indices.contains(index)
            ? items[index]
            : items.first
        if let item {
        let likedNow = item.liked == true
        ZStack {
            Color.black
            if let cover = item.cover, !cover.isEmpty {
                RemoteImage(
                    path: cover,
                    maxSide: 900,
                    placeholder: .black
                )
                .scaleEffect(1.18)
                .blur(radius: 44, opaque: true)
                .drawingGroup()
                .opacity(0.46)
            } else {
                RadialGradient(
                    colors: [
                        Color(hex: 0x163D69).opacity(0.72),
                        Color.black
                    ],
                    center: .topLeading,
                    startRadius: 12,
                    endRadius: max(width, height) * 0.78
                )
            }
            LinearGradient(
                stops: [
                    .init(color: Color.black.opacity(0.20), location: 0),
                    .init(color: Color.black.opacity(0.34), location: 0.42),
                    .init(color: Color.black.opacity(0.78), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Text(
                        String(
                            format: "%02d / %02d",
                            min(index + 1, items.count),
                            items.count
                        )
                    )
                    .font(pf(11.5, .semibold))
                    .foregroundStyle(.white.opacity(0.82))
                    .monospacedDigit()
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(
                        Color.white.opacity(0.10),
                        in: Capsule(style: .continuous)
                    )
                    .overlay {
                        Capsule(style: .continuous)
                            .stroke(
                                Color.white.opacity(0.14),
                                lineWidth: 0.6
                            )
                    }
                    Spacer(minLength: 0)
                    if let tag = item.tag, !tag.isEmpty {
                        Text("#" + tag)
                            .font(pf(12, .semibold))
                            .foregroundStyle(.white.opacity(0.80))
                    }
                }
                .padding(.top, L.safeTop + L.navH + 16)

                Spacer(minLength: 22)

                if let series = item.seriesName, !series.isEmpty {
                    Text(series)
                        .font(pf(13, .semibold))
                        .foregroundStyle(.white.opacity(0.74))
                        .lineLimit(1)
                        .padding(.bottom, 8)
                }

                Text(
                    (item.desc ?? "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .isEmpty
                        ? Tr("这一刻，值得被看见")
                        : (item.desc ?? "")
                )
                .font(pf(22, .semibold))
                .foregroundStyle(.white)
                .lineSpacing(4)
                .lineLimit(4)

                HStack(spacing: 6) {
                    Image(systemName: "music.note")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text(
                        item.music?.isEmpty == false
                            ? (item.music ?? "")
                            : Tr("原创声音")
                    )
                    .font(pf(12.5, .medium))
                    .lineLimit(1)
                }
                .foregroundStyle(.white.opacity(0.76))
                .padding(.top, 12)

                Spacer(minLength: 16)

                HStack(spacing: 12) {
                    Button {
                        VideoKernelTelemetry.shared.event(
                            "avatar",
                            itemId: item.id
                        )
                        openAuthor(item)
                    } label: {
                        HStack(spacing: 11) {
                            Avatar(
                                path: item.author?.avatar ?? "",
                                size: 46,
                                radius: 23,
                                circle: true
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(
                                    item.author?.name
                                        ?? Tr("视频作者")
                                )
                                .font(pf(15.5, .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                Text(Tr("视频号"))
                                    .font(pf(11.5))
                                    .foregroundStyle(
                                        .white.opacity(0.58)
                                    )
                            }
                        }
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 0)

                    if item.mine != true {
                        Button {
                            VideoKernelTelemetry.shared.event(
                                "follow",
                                itemId: item.id
                            )
                            follow(item)
                        } label: {
                            Text(
                                item.followed == true
                                    ? Tr("已关注")
                                    : Tr("关注")
                            )
                            .font(pf(13, .semibold))
                            .foregroundStyle(
                                item.followed == true
                                    ? Color.white
                                    : Color.black
                            )
                            .padding(.horizontal, 16)
                            .frame(height: 36)
                            .background(
                                item.followed == true
                                    ? Color.white.opacity(0.14)
                                    : Color.white,
                                in: Capsule(style: .continuous)
                            )
                            .overlay {
                                Capsule(style: .continuous)
                                    .stroke(
                                        Color.white.opacity(0.18),
                                        lineWidth: 0.6
                                    )
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 9) {
                    landscapeAction(
                        icon: likedNow ? "heart.fill" : "heart",
                        title: compactVideoCount(item.likes ?? 0),
                        active: likedNow,
                        activeColor: Color(hex: 0xFF4D6D)
                    ) {
                        toggleLike(item)
                    }
                    landscapeAction(
                        icon: "bubble.right",
                        title: compactVideoCount(item.comments ?? 0)
                    ) {
                        commentFor = item
                        commentsExpanded = false
                        commentText = ""
                        comments = []
                    }
                    landscapeAction(
                        icon: "arrowshape.turn.up.right",
                        title: compactVideoCount(item.shares ?? 0)
                    ) {
                        share(item)
                    }
                }
                .padding(.top, 18)
                .padding(.bottom, max(20, L.safeBottom + 16))
            }
            .padding(.horizontal, max(24, width * 0.07))
        }
        } else {
            Color.black
        }
    }

    private func landscapeAction(
        icon: String,
        title: String,
        active: Bool = false,
        activeColor: Color = .white,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(
                        active
                            ? activeColor
                            : Color.white.opacity(0.90)
                    )
                Text(title)
                    .font(pf(12.5, .semibold))
                    .foregroundStyle(.white.opacity(0.88))
                    .monospacedDigit()
            }
            .padding(.horizontal, 13)
            .frame(height: 40)
            .background(
                Color.white.opacity(active ? 0.14 : 0.085),
                in: Capsule(style: .continuous)
            )
            .overlay {
                Capsule(style: .continuous)
                    .stroke(
                        Color.white.opacity(0.14),
                        lineWidth: 0.6
                    )
            }
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    private func compactVideoCount(_ value: Int) -> String {
        if value >= 10_000 {
            return String(
                format: "%.1f万",
                Double(value) / 10_000
            )
        }
        return String(value)
    }

    private func setVideoLandscape(_ enabled: Bool) {
        Task { @MainActor in
            VideoFeatureBridge.shared.host?
                .setVideoLandscape(enabled)
        }
    }

    private func feedPages(
        width: CGFloat,
        height: CGFloat,
        landscapeChrome: Bool
    ) -> some View {
        LazyVStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { i in
                let item = items[i]
                FeedCell(item: item,
                         active: active && i == index,
                         preload: active && i == index + 1,
                         style: style,
                         flags: flags,
                         onLike: { toggleLike(item) },
                         onComment: {
                             commentFor = item
                             commentsExpanded = false
                             commentText = ""
                             comments = []
                         },
                         onShare: { share(item) },
                         onFollow: { follow(item) },
                         onAvatar: { openAuthor(item) },
                         videoScale: landscapeChrome
                            ? 1
                            : (commentFor?.id == item.id
                                ? (commentsExpanded ? 0.56 : 0.72)
                                : 1),
                         landscapeLayout: landscapeChrome)
                    .frame(width: width, height: height)
                    .id(i)
            }
        }
    }

    private func activatePlaybackSession() {
        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(.playback, mode: .moviePlayback, options: [.mixWithOthers])
        try? s.setActive(true)
    }

    private func suspendPlaybackSession(release: Bool = false) {
        VideoKernelTelemetry.shared.finishAll()
        if release {
            PlayerPool.shared.releaseAll()
        } else {
            PlayerPool.shared.suspend()
        }
        if VideoFeatureBridge.shared.host?.videoMusicIsActive() == true {
            // Music and video share one app audio session. Deactivating it here
            // sends an interruption and pauses the global music player whenever
            // the user changes tabs. Restore the long-form music policy instead.
            VideoFeatureBridge.shared.host?.restoreMusicAudioSession()
            return
        }
        if VideoFeatureBridge.shared.host?.videoCallIsBusy() == false {
            VideoFeatureBridge.shared.host?.deactivateVideoAudioSession()
        }
    }

    private var topBar: some View {
        VStack {
            HStack(spacing: 4) {
                if embedded {
                    Color.clear
                        .frame(width: 44, height: L.navH)
                } else if !hidesLandscapeBack {
                    Button {
                        if let onBack {
                            onBack()
                        } else {
                            dismiss()
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: L.navH)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("返回"))
                }

                Spacer(minLength: 2)

                if startingItems == nil {
                    HStack(spacing: 24) {
                        ForEach(Array([UIConfig.text("feedTab0", "关注"),
                                       UIConfig.text("feedTab1", "朋友"),
                                       UIConfig.text("feedTab2", "推荐")].enumerated()), id: \.offset) { i, name in
                            Button {
                                guard tab != i else { return }
                                tab = i
                                index = 0
                                items = []
                                loading = true
                                Task { await load() }
                            } label: {
                                VStack(spacing: 5) {
                                    Text(Tr(name))
                                        .font(pf(tab == i ? 17 : 16, tab == i ? .semibold : .regular))
                                        .foregroundColor(tab == i ? .white : Color.white.opacity(0.58))
                                    Capsule()
                                        .fill(tab == i ? Color.white : Color.clear)
                                        .frame(width: 18, height: 2.5)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else {
                    Text(Tr("我的作品"))
                        .font(pf(17, .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                }

                Spacer(minLength: 2)

                if flags.allowPublish != false, startingItems == nil {
                    Button { pickOpen = true } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 42, height: L.navH)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("发布视频"))
                }
            }
            .padding(.leading, max(6, L.safeLeft + 6))
            .padding(.trailing, max(6, L.safeRight + 6))
            .padding(.top, L.safeTop + 2)
            Spacer()
        }
    }

    private func load() async {
        if let startingItems, !startingItems.isEmpty {
            items = startingItems
            if let startingItemID,
               let start = startingItems.firstIndex(where: { $0.id == startingItemID }) {
                index = start
            } else {
                index = 0
            }
            loading = false
            return
        }
        if let r = try? await API.shared.feed(tab: ["follow", "friends", "recommend"][tab]) {
            items = r.items
            style = r.style
            flags = r.flags
        }
        loading = false
    }

    private func loadMore() async {
        guard startingItems == nil else { return }
        if loadingMore { return }
        loadingMore = true
        defer { loadingMore = false }
        guard let r = try? await API.shared.feed(tab: ["follow", "friends", "recommend"][tab]) else { return }
        style = r.style
        flags = r.flags
        let known = Set(items.map { $0.id })
        let add = r.items.filter { !known.contains($0.id) }
        if add.isEmpty {
            items.append(contentsOf: r.items)
        } else {
            items.append(contentsOf: add)
        }
    }

    private func toggleLike(_ item: FeedItem) {
        guard let i = items.firstIndex(where: { $0.id == item.id }) else { return }
        Task {
            if let r = try? await API.shared.feedLike(item.id) {
                items[i].liked = r.liked
                items[i].likes = r.likes
            }
        }
    }

    private func share(_ item: FeedItem) {
        shareItem = item
    }

    private func follow(_ item: FeedItem) {
        guard let uid = item.author?.id, !uid.isEmpty else { return }
        Task {

            let now = !(item.followed == true)
            let ok = await API.shared.feedFollow(userId: uid, follow: now)
            if ok {
                app.show(now ? Tr("已关注") : Tr("已取消关注"))
                await load()
            } else {
                app.show(Tr("关注失败，稍后再试"))
            }
        }
    }

    private func openAuthor(_ item: FeedItem) {
        guard let userId = item.author?.id, !userId.isEmpty else { return }
        Task {
            await VideoFeatureBridge.shared.host?.openAuthor(
                userId: userId,
                fallbackName: item.author?.name ?? ""
            )
        }
    }

    private func sendComment(_ item: FeedItem) {
        let text = commentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        commentText = ""
        Task {
            if let n = try? await API.shared.feedComment(item.id, text: text),
               let i = items.firstIndex(where: { $0.id == item.id }) {
                items[i].comments = n
            }
            await loadComments(item)
            app.show(Tr("评论成功"))
        }
    }

    private func loadComments(_ item: FeedItem) async {
        comments = (try? await API.shared.feedComments(item.id)) ?? []
    }

    private func commentOverlay(_ item: FeedItem) -> some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            let panelWidth = min(
                400,
                max(320, geo.size.width * 0.42)
            )
            ZStack(alignment: landscape ? .trailing : .bottom) {
                Color.black.opacity(0.20)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { closeComments() }

                VStack(spacing: 0) {
                    Capsule()
                        .fill(Color.white.opacity(0.28))
                        .frame(width: 38, height: 4)
                        .padding(.top, 8)

                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            RollingValueText(
                                text: listCommentCount,
                                font: pf(16, .semibold),
                                color: .white,
                                height: 20
                            )
                            Text(item.desc ?? "")
                                .font(pf(12.5))
                                .foregroundColor(.white.opacity(0.56))
                                .lineLimit(1)
                        }
                        Spacer()
                        if !landscape {
                            Button {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                                    commentsExpanded.toggle()
                                }
                            } label: {
                                Image(systemName: commentsExpanded
                                      ? "arrow.down.right.and.arrow.up.left"
                                      : "arrow.up.left.and.arrow.down.right")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(width: 34, height: 34)
                                    .background(Color.white.opacity(0.10), in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(commentsExpanded ? Tr("收评论") : Tr("展开评论"))
                        }
                        Button { closeComments() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white.opacity(0.86))
                                .frame(width: 34, height: 34)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Tr("关闭评论"))
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 9)
                    .padding(.bottom, 10)

                    Rectangle()
                        .fill(Color.white.opacity(0.08))
                        .frame(height: 0.5)

                    ScrollView(showsIndicators: false) {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            if comments.isEmpty {
                                Text(Tr("还没有评论，来说第一句"))
                                    .font(pf(14))
                                    .foregroundColor(.white.opacity(0.52))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 28)
                            }
                            ForEach(comments) { comment in
                                HStack(alignment: .top, spacing: 11) {
                                    Avatar(path: comment.avatar ?? "",
                                           size: 36,
                                           radius: 18,
                                           circle: true)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(comment.name ?? Tr("用户"))
                                            .font(pf(13, .medium))
                                            .foregroundColor(.white.opacity(0.56))
                                        Text(comment.text ?? "")
                                            .font(pf(15))
                                            .foregroundColor(.white.opacity(0.94))
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                        Text(TimeFmt.ago(comment.at))
                                            .font(pf(11))
                                            .foregroundColor(.white.opacity(0.35))
                                    }
                                    Image(systemName: "heart")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(.white.opacity(0.42))
                                        .padding(.top, 3)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                Rectangle()
                                    .fill(Color.white.opacity(0.055))
                                    .frame(height: 0.5)
                                    .padding(.leading, 63)
                            }
                        }
                        .padding(.bottom, 10)
                    }
                    .scrollDismissesKeyboard(.interactively)

                    HStack(spacing: 9) {
                        TextField(Tr("说点什么…"), text: $commentText)
                            .font(pf(15))
                            .foregroundColor(.white)
                            .padding(.horizontal, 13)
                            .frame(height: 40)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(Color.white.opacity(0.10))
                            )
                        Button { sendComment(item) } label: {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 40, height: 40)
                                .background(Circle().fill(Color(hex: 0xFE2C55)))
                        }
                        .buttonStyle(.plain)
                        .disabled(commentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .opacity(commentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.42 : 1)
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 9)
                    .padding(.bottom, max(10, L.safeBottom + 4))
                    .background(C.floatingSurface)
                }
                .frame(
                    width: landscape ? panelWidth : nil,
                    height: landscape
                        ? geo.size.height + L.safeBottom
                        : (
                            commentsExpanded
                                ? geo.size.height * 0.86
                                : geo.size.height * 0.62
                        )
                )
                .background(Color.black.opacity(0.96))
                .clipShape(
                    landscape
                        ? AnyShape(
                            RoundedRectangle(
                                cornerRadius: 22,
                                style: .continuous
                            )
                        )
                        : AnyShape(TopRounded(radius: 24))
                )
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(Color.white.opacity(0.08))
                        .frame(height: 0.5)
                }
                .padding(.trailing, landscape ? L.safeRight : 0)
                .gesture(
                    DragGesture(minimumDistance: 12)
                        .onEnded { value in
                            guard !landscape else { return }
                            if value.translation.height > 70 {
                                if commentsExpanded {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                                        commentsExpanded = false
                                    }
                                } else {
                                    closeComments()
                                }
                            } else if value.translation.height < -70 {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                                    commentsExpanded = true
                                }
                            }
                        }
                )
            }
        }
        .preferredColorScheme(.dark)
        .task { await loadComments(item) }
    }

    private var listCommentCount: String {
        comments.isEmpty ? Tr("评论") : "\(comments.count) \(Tr("条评论"))"
    }

    private func closeComments() {
        withAnimation(.easeOut(duration: 0.20)) {
            commentFor = nil
            commentsExpanded = false
            commentText = ""
        }
    }

    private var publishEditor: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 0) {
                    publishHeader(topInset: max(geo.safeAreaInsets.top, L.safeTop))

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 14) {
                            publishPreview(height: min(470, max(330, geo.size.height * 0.46)))
                            publishDescriptionCard
                            publishSettingsCard

                            if uploading || !uploadStage.isEmpty {
                                publishUploadCard
                            }

                            if !publishError.isEmpty {
                                HStack(alignment: .top, spacing: 9) {
                                    Image(systemName: "exclamationmark.circle.fill")
                                        .foregroundColor(Color(hex: 0xFF4D4F))
                                    Text(publishError)
                                        .font(pf(12.5))
                                        .foregroundColor(Color.white.opacity(0.70))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .padding(12)
                                .background(Color(hex: 0xFF4D4F).opacity(0.10),
                                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }

                            Text(Tr("发布后将自动转码并生成清晰封面，稍后即可在作品页查看。"))
                                .font(pf(11.5))
                                .foregroundColor(Color.white.opacity(0.34))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 2)
                        }
                        .padding(.horizontal, 14)
                        .padding(.top, 6)
                        .padding(.bottom, max(24, L.safeBottom + 18))
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        .interactiveDismissDisabled(uploading || publishing)
    }

    private func publishHeader(topInset: CGFloat) -> some View {
        HStack(spacing: 12) {
            Button {
                cancelPublish()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.10), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("取消发布"))

            Spacer(minLength: 0)

            Text(Tr("发布作品"))
                .font(pf(17, .semibold))
                .foregroundColor(.white)

            Spacer(minLength: 0)

            Button {
                publish()
            } label: {
                HStack(spacing: 6) {
                    if publishing {
                        ProgressView()
                            .controlSize(.small)
                            .tint(.white)
                    }
                    Text(publishing ? Tr("发布中") : Tr("发布"))
                        .font(pf(14, .semibold))
                }
                .foregroundColor(canPublish ? .white : Color.white.opacity(0.34))
                .padding(.horizontal, 16)
                .frame(height: 34)
                .background(
                    Capsule(style: .continuous)
                        .fill(canPublish ? Color(hex: 0xFE2C55) : Color.white.opacity(0.10))
                )
            }
            .buttonStyle(.plain)
            .disabled(!canPublish || publishing)
            .accessibilityLabel(Tr("发布作品"))
        }
        .padding(.horizontal, 14)
        .padding(.top, topInset + 4)
        .padding(.bottom, 8)
        .background(Color.black)
    }

    private func publishPreview(height: CGFloat) -> some View {
        ZStack(alignment: .bottomLeading) {
            Color(hex: 0x111214)

            if let local = pendingVideoLocalURL {
                PublishLocalVideoPreview(url: local)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
            } else if let cover = pendingCover {
                Image(uiImage: cover)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
            } else {
                LinearGradient(
                    colors: [Color(hex: 0x24252A), Color(hex: 0x08090B)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Image(systemName: uploading ? "arrow.triangle.2.circlepath" : "play.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundColor(.white.opacity(0.58))
            }

            LinearGradient(
                colors: [.clear, .black.opacity(0.08), .black.opacity(0.78)],
                startPoint: .top,
                endPoint: .bottom
            )

            if uploading {
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.18), lineWidth: 4)
                        Circle()
                            .trim(from: 0, to: max(0.02, min(1, uploadProgress)))
                            .stroke(.white, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text(uploadProgress > 0.01
                             ? "\(Int(min(1, uploadProgress) * 100))%"
                             : "…")
                            .font(pfStyled(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                    }
                    .frame(width: 54, height: 54)

                    Text(uploadStage.isEmpty ? Tr("正在处理视频…") : uploadStage)
                        .font(pf(13, .medium))
                        .foregroundColor(.white.opacity(0.88))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black.opacity(0.30))
            }

            VStack(alignment: .leading, spacing: 10) {
                if uploadMB > 0 {
                    Label(String(format: "%.1f MB", uploadMB), systemImage: "checkmark.circle.fill")
                        .font(pf(11.5, .medium))
                        .foregroundColor(.white.opacity(0.88))
                }

                HStack(spacing: 9) {
                    Label(publishMusic.isEmpty ? Tr("原声") : publishMusic,
                          systemImage: "music.note")
                        .font(pf(12, .medium))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .padding(.horizontal, 10)
                        .frame(height: 30)
                        .background(Color.black.opacity(0.44), in: Capsule())

                    Spacer(minLength: 8)

                    Button { coverPickOpen = true } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "photo.on.rectangle.angled")
                            Text(pendingCover == nil ? Tr("选择封面") : Tr("更换封面"))
                        }
                        .font(pf(12, .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 11)
                        .frame(height: 30)
                        .background(C.floatingSurface, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(13)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.10), lineWidth: 0.7)
        }
    }

    private var publishDescriptionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(Tr("作品描述"))
                    .font(pf(14.5, .semibold))
                    .foregroundColor(.white)
                Spacer()
                Text("\(publishDesc.count)/120")
                    .font(pf(11))
                    .foregroundColor(Color.white.opacity(0.38))
            }

            ZStack(alignment: .topLeading) {
                if publishDesc.isEmpty {
                    Text(Tr("添加作品描述，让更多人了解这条作品…"))
                        .font(pf(14.5))
                        .foregroundColor(Color.white.opacity(0.36))
                        .padding(.top, 8)
                        .padding(.leading, 5)
                }

                TextEditor(text: $publishDesc)
                    .font(pf(14.5))
                    .foregroundColor(.white)
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
                    .onChange(of: publishDesc) { value in
                        if value.count > 120 {
                            publishDesc = String(value.prefix(120))
                        }
                    }
            }
            .frame(height: 92)

            HStack(spacing: 8) {
                publishQuickToken("@")
                publishQuickToken("#")
                Button {
                    publishDesc += "😊"
                } label: {
                    Image(systemName: "face.smiling")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.78))
                        .frame(width: 30, height: 28)
                        .background(Color.white.opacity(0.08), in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                Text(Tr("添加话题和好友，更容易被发现"))
                    .font(pf(10.5))
                    .foregroundColor(Color.white.opacity(0.30))
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.065),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.07), lineWidth: 0.7)
        }
    }

    private var publishSettingsCard: some View {
        VStack(spacing: 0) {
            publishSettingRow(icon: "music.note", title: Tr("添加音乐")) {
                TextField(Tr("选填，例如：原声"), text: $publishMusic)
                    .font(pf(13.5))
                    .multilineTextAlignment(.trailing)
                    .foregroundColor(Color.white.opacity(0.58))
                    .frame(maxWidth: 170)
            }

            publishSettingDivider

            publishSettingRow(icon: "eye", title: Tr("谁可以看"),
                              detail: publishAudienceTitle) {
                Menu {
                    Button(Tr("公开")) { publishVisibility = "public" }
                    Button(Tr("仅朋友")) { publishVisibility = "friends" }
                    Button(Tr("仅自己")) { publishVisibility = "private" }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.32))
                }
            }

            publishSettingDivider

            Button { coverPickOpen = true } label: {
                publishSettingRow(icon: "photo", title: Tr("选择封面"),
                                  detail: pendingCover == nil ? Tr("视频首帧") : Tr("已选择")) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.32))
                }
            }
            .buttonStyle(.plain)

            if flags.allowTrim != false {
                publishSettingDivider

                publishSettingRow(icon: "wand.and.stars", title: Tr("清除水印"),
                                  detail: trimTitle) {
                    Menu {
                        Button(Tr("不处理")) { trim = 0 }
                        Button(Tr("底部 10%")) { trim = 1 }
                        Button(Tr("底部 14%")) { trim = 2 }
                        Button(Tr("右侧 12%")) { trim = 3 }
                        Button(Tr("右下角")) { trim = 4 }
                    } label: {
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.32))
                    }
                }
            }

            publishSettingDivider

            publishSettingRow(icon: "bolt.hd.fill", title: Tr("画质"),
                              detail: Tr("高清 · 自动转码")) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(Color(hex: 0x25F4EE))
            }
        }
        .background(Color.white.opacity(0.065),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.07), lineWidth: 0.7)
        }
    }

    private var publishUploadCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(uploadStage.isEmpty ? Tr("视频已就绪") : uploadStage)
                    .font(pf(12.5, .medium))
                    .foregroundColor(.white.opacity(0.78))
                Spacer()
                if uploadMB > 0 {
                    Text(String(format: "%.1f MB", uploadMB))
                        .font(pf(11))
                        .foregroundColor(.white.opacity(0.38))
                }
            }

            if uploading {
                ProgressView(value: max(0.02, min(1, uploadProgress)))
                    .tint(Color(hex: 0x25F4EE))
            } else {
                Label(Tr("可以发布"), systemImage: "checkmark.seal.fill")
                    .font(pf(12))
                    .foregroundColor(Color(hex: 0x25F4EE))
            }
        }
        .padding(13)
        .background(Color.white.opacity(0.065),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func publishQuickToken(_ token: String) -> some View {
        Button {
            publishDesc += token
        } label: {
            Text(token)
                .font(pf(16, .semibold))
                .foregroundColor(Color.white.opacity(0.82))
                .frame(width: 30, height: 28)
                .background(Color.white.opacity(0.08), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var publishSettingDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.06))
            .frame(height: 0.6)
            .padding(.leading, 48)
    }

    private var publishAudienceTitle: String {
        switch publishVisibility {
        case "friends": return Tr("仅朋友")
        case "private": return Tr("仅自己")
        default: return Tr("公开")
        }
    }

    private var canPublish: Bool {
        let hasVideo = !pendingVideoPath.isEmpty
            || pendingVideoLocalURL.map {
                FileManager.default.fileExists(atPath: $0.path)
            } == true
        return hasVideo && !uploading && !publishing
    }

    private func publishSettingRow<Accessory: View>(
        icon: String,
        title: String,
        detail: String? = nil,
        @ViewBuilder accessory: () -> Accessory
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.82))
                .frame(width: 22)
            Text(title)
                .font(pf(15))
                .foregroundColor(.white)
            Spacer(minLength: 10)
            if let detail {
                Text(detail)
                    .font(pf(13.5))
                    .foregroundColor(Color.white.opacity(0.40))
                    .lineLimit(1)
            }
            accessory()
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
    }

    private var trimTitle: String {
        switch trim {
        case 1: return Tr("底部 10%")
        case 2: return Tr("底部 14%")
        case 3: return Tr("右侧 12%")
        case 4: return Tr("右下角")
        default: return Tr("不处理")
        }
    }

    private func uploadPicked(_ v: PhotosPickerItem?) async {
        guard let v = v else { return }
        let job = UUID()
        uploadJobID = job
        pendingVideoPath = ""
        if let old = pendingVideoLocalURL {
            try? FileManager.default.removeItem(at: old)
        }
        pendingVideoLocalURL = nil
        pendingCoverPath = ""
        if !pendingCoverLocalPath.isEmpty {
            try? FileManager.default.removeItem(
                at: URL(fileURLWithPath: pendingCoverLocalPath)
            )
        }
        pendingCoverLocalPath = ""
        pendingCover = nil
        publishError = ""
        publishVisibility = "public"
        uploadMB = 0
        uploading = true
        showPublish = true
        uploadProgress = 0
        uploadStage = Tr("准备中…")
        defer {
            picked = nil
            if uploadJobID == job {
                uploading = false
                if !uploadStage.isEmpty {
                    uploadStage = ""
                }
            }
        }
        do {
            let local: URL
            if let pickedFile = try? await v.loadTransferable(
                type: PickedLocalVideo.self
            ) {
                local = pickedFile.url
            } else {
                let ext = v.supportedContentTypes
                    .first(where: { $0.conforms(to: .movie) })?
                    .preferredFilenameExtension ?? "mov"
                guard let data = try await v.loadTransferable(type: Data.self),
                      !data.isEmpty,
                      let staged = LocalStore.writeOutboxData(
                          data,
                          kind: "video",
                          name: "feed-\(job.uuidString).\(ext)"
                      ) else {
                    if uploadJobID == job {
                        publishError = Tr("读不到这个视频，请重新选择")
                    }
                    return
                }
                local = staged
            }
            guard uploadJobID == job else {
                try? FileManager.default.removeItem(at: local)
                return
            }
            guard FileManager.default.fileExists(atPath: local.path) else {
                if uploadJobID == job {
                    publishError = Tr("读不到这个视频，请重新选择")
                }
                return
            }
            pendingVideoLocalURL = local
            let size = ((try? FileManager.default.attributesOfItem(
                atPath: local.path
            ))?[.size] as? NSNumber)?.doubleValue ?? 0
            uploadMB = size / 1024 / 1024
            uploadProgress = 0
            uploadStage = ""
            uploading = false

            if pendingCover == nil, let img = await MediaTool.firstFrame(local) {
                if uploadJobID == job { pendingCover = img }
            }
            guard uploadJobID == job else { return }
        } catch {
            if uploadJobID == job {
                publishError = (error as? APIError)?.errorDescription
                    ?? Tr("视频没有保存到本地，请重新选择")
            }
        }
    }

    nonisolated static func compress(_ url: URL, preset: String = "1080p") async -> Data? {
        let asset = AVURLAsset(url: url)

        let exportName = (preset == "720p") ? AVAssetExportPreset1280x720 : AVAssetExportPreset1920x1080
        guard let export = AVAssetExportSession(asset: asset, presetName: exportName) else { return nil }
        let out = FileManager.default.temporaryDirectory.appendingPathComponent("feed-out-\(UUID().uuidString).mp4")
        export.outputURL = out
        export.outputFileType = .mp4
        export.shouldOptimizeForNetworkUse = true
        export.fileLengthLimit = 52 * 1024 * 1024
        await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
            export.exportAsynchronously { c.resume() }
        }
        guard export.status == .completed else { return nil }
        let d = try? Data(contentsOf: out)
        try? FileManager.default.removeItem(at: out)
        return d
    }

    private func publish() {
        guard canPublish, !publishing else { return }
        let desc = publishDesc.trimmingCharacters(in: .whitespacesAndNewlines)
        let music = publishMusic.trimmingCharacters(in: .whitespacesAndNewlines)
        let visibility = publishVisibility
        let cover = pendingCover
        let baseVideo = pendingVideoPath
        let localVideo = pendingVideoLocalURL
        let localCoverPath = pendingCoverLocalPath
        let crop = trim
        publishing = true
        uploading = true
        uploadProgress = 0.02
        uploadStage = Tr("准备上传…")
        publishError = ""
        Task {
            var scratch: URL?
            var localPlaybackSource = localVideo
            do {
                if baseVideo.isEmpty {
                    guard let localVideo,
                          FileManager.default.fileExists(atPath: localVideo.path) else {
                        throw APIError.message(Tr("本地视频不见了，请重新选择"))
                    }
                    let size = ((try? FileManager.default.attributesOfItem(
                        atPath: localVideo.path
                    ))?[.size] as? NSNumber)?.doubleValue ?? 0
                    let mb = size / 1024 / 1024
                    var uploadFile = localVideo
                    if mb > 6 {
                        uploadStage = Tr("压缩中…")
                        uploadProgress = 0.06
                        let preset = mb > 90 ? "720p" : "1080p"
                        if let data = await Self.compress(localVideo, preset: preset),
                           !data.isEmpty,
                           let staged = LocalStore.writeOutboxData(
                               data,
                               kind: "video",
                               name: "feed-upload-\(UUID().uuidString).mp4"
                           ) {
                            scratch = staged
                            uploadFile = staged
                            localPlaybackSource = staged
                            uploadMB = Double(data.count) / 1024 / 1024
                        }
                    } else {
                        uploadMB = mb
                    }
                    if localPlaybackSource == nil {
                        localPlaybackSource = uploadFile
                    }
                    uploadStage = Tr("上传中…")
                    let uploaded = try await API.shared.uploadBinaryFile(
                        uploadFile,
                        mime: uploadFile.pathExtension.lowercased() == "mov"
                            ? "video/quicktime"
                            : "video/mp4",
                        skipTranscode: true
                    ) { progress in
                        DispatchQueue.main.async {
                            outputProgress(progress, from: 0.12, to: 0.90)
                        }
                    }
                    await LocalStore.keepOriginalAsync(
                        uploaded,
                        from: uploadFile
                    )
                    pendingVideoPath = uploaded
                }

                var video = baseVideo
                if video.isEmpty { video = pendingVideoPath }
                guard !video.isEmpty else {
                    throw APIError.message(Tr("视频上传没有完成，请重试"))
                }
                if crop > 0 {
                    let area: (top: Double, bottom: Double, left: Double, right: Double)
                    switch crop {
                    case 1: area = (0, 0.10, 0, 0)
                    case 2: area = (0, 0.14, 0, 0)
                    case 3: area = (0, 0, 0, 0.12)
                    default: area = (0, 0.12, 0, 0.10)
                    }
                    uploadStage = Tr("处理画面…")
                    uploadProgress = 0.92
                    if let trimmed = try? await API.shared.feedTrim(video, top: area.top, bottom: area.bottom,
                                                                     left: area.left, right: area.right) {
                        video = trimmed
                    }
                }
                var coverPath = pendingCoverPath
                if coverPath.isEmpty, let cover {
                    uploadStage = Tr("处理封面…")
                    uploadProgress = 0.94
                    coverPath = (try? await API.shared.uploadCover(image: cover)) ?? ""
                    if !coverPath.isEmpty {
                        pendingCoverPath = coverPath
                        if !localCoverPath.isEmpty {
                            LocalStore.keepOriginal(
                                coverPath,
                                from: URL(fileURLWithPath: localCoverPath)
                            )
                        }
                    }
                }
                uploadStage = Tr("发布中…")
                uploadProgress = 0.98
                let publishedID = try await API.shared.feedPublish(
                    video: video,
                    desc: desc,
                    music: music,
                    cover: coverPath,
                    visibility: visibility,
                    clientProcessed: true
                )
                await load()
                if let source = localPlaybackSource,
                   let published = items.first(where: { $0.id == publishedID }) {
                    let finalVideo = published.video?.isEmpty == false
                        ? published.video!
                        : published.playPath
                    if !finalVideo.isEmpty {
                        await LocalStore.keepOriginalAsync(
                            finalVideo,
                            from: source
                        )
                    }
                }
                app.show(Tr("发表成功"))
                resetPublishDraft(close: true)
                index = 0
            } catch {
                publishError = (error as? APIError)?.errorDescription
                    ?? Tr("发表失败，请检查网络后重试")
            }
            if let scratch,
               scratch.standardizedFileURL != localVideo?.standardizedFileURL {
                try? FileManager.default.removeItem(at: scratch)
            }
            publishing = false
            uploading = false
            uploadStage = ""
        }
    }

    private func outputProgress(_ value: Double, from: Double, to: Double) {
        let normalized = min(1, max(0, value))
        uploadProgress = min(0.97, from + normalized * (to - from))
        uploadStage = normalized >= 0.97 ? Tr("服务器确认中…") : Tr("上传中…")
    }

    private func cancelPublish() {
        uploadJobID = UUID()
        uploading = false
        publishing = false
        resetPublishDraft(close: true)
    }

    private func resetPublishDraft(close: Bool) {
        publishDesc = ""
        publishMusic = ""
        pendingCover = nil
        pendingCoverPath = ""
        if !pendingCoverLocalPath.isEmpty {
            try? FileManager.default.removeItem(
                at: URL(fileURLWithPath: pendingCoverLocalPath)
            )
        }
        pendingCoverLocalPath = ""
        pendingVideoPath = ""
        if let local = pendingVideoLocalURL {
            try? FileManager.default.removeItem(at: local)
        }
        pendingVideoLocalURL = nil
        publishVisibility = "public"
        publishError = ""
        uploadProgress = 0
        uploadStage = ""
        uploadMB = 0
        trim = 0
        if close { showPublish = false }
    }
}

struct FeedCell: View {
    let item: FeedItem
    let active: Bool
    var preload = false
    var style = FeedStyle()
    var flags = FeedFlags()
    var onLike: () -> Void
    var onComment: () -> Void
    var onShare: () -> Void
    var onFollow: () -> Void
    var onAvatar: () -> Void
    var videoScale: CGFloat = 1
    var landscapeLayout = false

    @ObservedObject private var playerPool = PlayerPool.shared
    @State private var liked = false
    @State private var likes = 0
    @State private var bounced = false
    @State private var timeObserver: Any?
    @State private var observedPlayer: AVPlayer?

    private var player: AVPlayer? { playerPool.player(for: item) }
    private var loadingVideo: Bool {
        !playerPool.isReady(item.id)
            && !playerPool.hasPlayed(item.id)
            && !playerPool.failed.contains(item.id)
    }
    var body: some View {
        ZStack {
            Color.black
            if !(item.cover ?? "").isEmpty {
                RemoteImage(path: item.cover ?? "", placeholder: .black)
                    .opacity(
                        playerPool.hasPlayed(item.id)
                            || playerPool.isReady(item.id)
                            ? 0.001
                            : 1
                    )
            }
            if let p = player {
                PlayerSurface(
                    player: p,
                    videoGravity: L.width > L.height
                        ? .resizeAspect
                        : .resizeAspectFill
                )
            }
            if loadingVideo {
                ProgressView().tint(.white)
            }
            if !landscapeLayout {
                VStack(spacing: 0) {
                    VideoEdgeBlur(edge: .top)
                        .frame(height: max(78, L.safeTop + 28))
                    Spacer(minLength: 0)
                    VideoEdgeBlur(edge: .bottom)
                        .frame(height: max(68, L.safeBottom + 34))
                }
                .allowsHitTesting(false)
            }
            LinearGradient(colors: [.black.opacity(0.16), .clear, .black.opacity(0.30)],
                           startPoint: .top, endPoint: .bottom)

            if flags.showRail != false && !landscapeLayout {
                HStack(alignment: .bottom, spacing: 0) {
                    Spacer()
                    rightRail
                }
                .padding(.trailing, max(8, L.safeRight + 8))
                .padding(.bottom, L.safeBottom + 94)
            }

            if !landscapeLayout {
                VStack(alignment: .leading, spacing: 8) {
                    Spacer()
                    Text("@\(item.author?.name ?? "用户")")
                        .font(pf(style.nameSize ?? 16, .semibold)).foregroundColor(.white)
                    Text(item.desc ?? "")
                        .font(pf(style.descSize ?? 14)).foregroundColor(.white.opacity(0.95))
                        .lineLimit(3)
                    HStack(spacing: 5) {
                        Image(systemName: "music.note").font(.system(size: 12))
                        Text(item.music?.isEmpty == false ? (item.music ?? "") : Tr("原创声音"))
                            .font(pf(style.musicSize ?? 12.5))
                    }
                    .foregroundColor(.white.opacity(0.9))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, max(16, L.safeLeft + 16))
                .padding(
                    .trailing,
                    L.width > L.height
                        ? max(76, L.safeRight + 76)
                        : max(16, L.safeRight + 16)
                )
                .padding(.bottom, max(style.padBottom ?? 28, L.safeBottom + 30))
            }
        }
        .scaleEffect(videoScale, anchor: .top)
        .offset(y: videoScale < 0.99 ? 10 : 0)

        .onAppear {
            if active { setup() }
            else if preload { _ = player }
        }
        .onDisappear { deactivate() }
        .onChange(of: active) { on in
            if on {
                setup()
                playerPool.play(item)
            } else {
                deactivate()
            }
        }
        .onChange(of: preload) { on in
            if on, !active { _ = player }
        }
    }

    private func deactivate() {
        VideoKernelTelemetry.shared.finish(item.id)
        if let timeObserver, let observedPlayer {
            observedPlayer.removeTimeObserver(timeObserver)
        }
        timeObserver = nil
        observedPlayer = nil
        playerPool.pause(item)
    }

    private var rightRail: some View {
        VStack(spacing: max(style.railGap ?? 18, 18)) {
            ZStack(alignment: .bottom) {
                Button(action: onAvatar) {
                    Avatar(path: item.author?.avatar ?? "", size: 48,
                           radius: 24, circle: true)
                        .overlay(Circle().stroke(Color.white.opacity(0.94), lineWidth: 1.4))
                        .shadow(color: .black.opacity(0.42), radius: 7, y: 3)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("查看作者主页"))
                Button {
                    VideoKernelTelemetry.shared.event("follow", itemId: item.id)
                    onFollow()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(.white)
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(Color(hex: 0xFE2C55)))
                        .overlay(Circle().stroke(Color.white, lineWidth: 1.2))
                        .shadow(color: .black.opacity(0.34), radius: 4, y: 2)
                        .offset(y: 8)
                }
                .buttonStyle(.plain)
            }
            .padding(.bottom, 10)

            railAction(icon: "heart.fill", tint: liked ? Color(hex: 0xFF4D6D) : .white,
                       count: "\(likes)", active: liked, bounce: bounced) {
                liked.toggle()
                likes += liked ? 1 : -1
                bounced = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { bounced = false }
                VideoKernelTelemetry.shared.event(liked ? "like" : "unlike", itemId: item.id)
                onLike()
            }
            railAction(icon: "bubble.right.fill", tint: .white, count: "\(item.comments ?? 0)") {
                VideoKernelTelemetry.shared.event("comment", itemId: item.id)
                onComment()
            }

            railAction(icon: "arrowshape.turn.up.right.fill", tint: .white, count: "\(item.shares ?? 0)") {
                VideoKernelTelemetry.shared.event("share", itemId: item.id)
                onShare()
            }
        }
    }

    private func railAction(icon: String, tint: Color, count: String, active: Bool = false,
                            bounce: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 29, weight: .semibold))
                    .foregroundColor(tint)
                    .shadow(color: .black.opacity(0.65), radius: 4, y: 2)
                    .scaleEffect(bounce ? 1.20 : 1)
                    .frame(width: 46, height: 34)
                    .overlay(alignment: .topTrailing) {
                        if active {
                            Circle()
                                .fill(Color.white.opacity(0.92))
                                .frame(width: 4, height: 4)
                                .offset(x: -3, y: 2)
                        }
                }
                if !count.isEmpty {
                    RollingValueText(
                        text: count,
                        font: pf(12.5, .semibold),
                        color: .white,
                        height: 18
                    )
                        .shadow(color: .black.opacity(0.72), radius: 3, y: 1)
                }
            }
            .frame(width: 54)
        }
        .buttonStyle(.plain)
    }

    private func setup() {
        if active {
            VideoKernelTelemetry.shared.begin(item.id)
        }
        liked = item.liked ?? false
        likes = item.likes ?? 0
        guard let player else { return }
        observedPlayer = player
        installTelemetryObserver(player)
        playerPool.play(item)
    }

    private func installTelemetryObserver(_ player: AVPlayer) {
        guard timeObserver == nil else { return }
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.5, preferredTimescale: 600),
            queue: .main
        ) { time in
            let duration = player.currentItem?.duration.seconds ?? 0
            guard duration.isFinite, duration > 0 else { return }
            VideoKernelTelemetry.shared.update(item.id,
                progress: min(1, max(0, time.seconds / duration)),
                duration: duration
            )
        }
    }
}

struct FeedPlayerSheet: View {
    let item: FeedItem
    var all: [FeedItem] = []

    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer?
    @State private var loading = true
    @State private var liked = false
    @State private var likes = 0
    @State private var index = 0
    @State private var heartBurst = false

    private var list: [FeedItem] { all.isEmpty ? [item] : all }
    private var cur: FeedItem { list[min(index, list.count - 1)] }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let p = player { PlayerSurface(player: p) }
            if loading { ProgressView().tint(.white) }
            VStack {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 40, height: 40)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
                .padding(.horizontal, 8)
                Spacer()
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("@\(cur.author?.name ?? "用户")")
                            .font(pf(15, .semibold)).foregroundColor(.white)
                        Text(cur.desc ?? "").font(pf(13.5)).foregroundColor(.white.opacity(0.95))
                            .lineLimit(3)
                        if !(cur.music ?? "").isEmpty {
                            Text("♪ \(cur.music ?? "")").font(pf(12)).foregroundColor(.white.opacity(0.8))
                        }
                    }
                    Spacer(minLength: 12)
                    Button {
                        let willLike = !liked
                        liked.toggle(); likes += liked ? 1 : -1
                        if willLike {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            heartBurst = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                                heartBurst = false
                            }
                        }
                        Task { _ = try? await API.shared.feedLike(cur.id) }
                    } label: {
                        VStack(spacing: 4) {
                            ZStack {
                                Image(systemName: "heart.fill")
                                    .font(.system(size: 26))
                                    .foregroundColor(liked ? Color(hex: 0xFF4D6D) : .white)
                                if heartBurst { HeartBurst() }
                            }
                            Text("\(likes)").font(pf(12.5)).foregroundColor(.white)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, max(20, L.safeBottom + 8))
            }

            if list.count > 1 {
                HStack {
                    Button { step(-1) } label: { chevron("chevron.left") }
                    Spacer()
                    Button { step(1) } label: { chevron("chevron.right") }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 6)
            }
        }
        .onAppear {
            index = list.firstIndex(where: { $0.id == item.id }) ?? 0
            liked = cur.liked ?? false
            likes = cur.likes ?? 0
            heartBurst = false
            load(cur)
        }

        .onDisappear {
            player?.pause()
            player = nil
        }
    }

    private func chevron(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 22, weight: .semibold))
            .foregroundColor(.white.opacity(0.75))
            .frame(width: 44, height: 60)
    }

    private func step(_ d: Int) {
        let n = index + d
        guard n >= 0, n < list.count else { return }
        index = n
        liked = cur.liked ?? false
        likes = cur.likes ?? 0
        player?.pause()
        player = nil
        load(cur)
    }

    private func load(_ w: FeedItem) {

        let path = w.playPath
        guard let url = API.shared.assetURL(path) else { loading = false; return }
        loading = true
        let canFallback = !(w.video ?? "").isEmpty && (w.video ?? "") != path
        Task { @MainActor in
            func mount(_ playURL: URL, allowFallback: Bool, viaDownload: Bool = false) async {
                var realURL = playURL
                if viaDownload {

                    guard let local = await StreamPlay.download(playURL) else { loading = false; return }
                    realURL = local
                }
                let p = viaDownload ? AVPlayer(url: realURL) : (StreamPlay.player(realURL) ?? AVPlayer(url: realURL))
                p.actionAtItemEnd = .none

                p.automaticallyWaitsToMinimizeStalling = false
                p.currentItem?.preferredForwardBufferDuration = 1.5
                NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime,
                                                       object: p.currentItem, queue: .main) { _ in
                    p.seek(to: .zero); p.play()
                }
                if let old = player, old !== p {
                    old.pause()
                    StreamPlay.cancel(old.currentItem)
                }
                player = p
                p.play()
                var moved = false
                for _ in 0..<(allowFallback ? 15 : 60) {
                    if let it = p.currentItem {
                        if it.status == .failed { break }
                        if it.status == .readyToPlay, CMTimeGetSeconds(p.currentTime()) > 0.05 {
                            moved = true
                            break
                        }
                    }
                    try? await Task.sleep(nanoseconds: 200_000_000)
                    if player !== p { return }
                }
                if player !== p { return }
                if moved { loading = false; return }
                if allowFallback, let v = w.video, !v.isEmpty, let u2 = API.shared.assetURL(v) {
                    CrashCatcher.note("视频号", "分片 3 秒没画面，改用整包 MP4（先下后播）id=\(w.id)")
                    await mount(u2, allowFallback: false, viaDownload: true)
                } else {
                    loading = false
                }
            }
            await mount(url, allowFallback: canFallback)
        }
    }
}

struct PlayerSurface: UIViewRepresentable {
    let player: AVPlayer
    var videoGravity: AVLayerVideoGravity = .resizeAspectFill

    func makeUIView(context: Context) -> PlayerView {
        let v = PlayerView()
        v.backgroundColor = .black
        v.playerLayer.player = player
        v.playerLayer.videoGravity = videoGravity
        return v
    }

    func updateUIView(_ v: PlayerView, context: Context) {
        v.playerLayer.player = player
        v.playerLayer.videoGravity = videoGravity
    }

    static func dismantleUIView(_ uiView: PlayerView, coordinator: ()) {
        uiView.playerLayer.player = nil
    }

    final class PlayerView: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}
