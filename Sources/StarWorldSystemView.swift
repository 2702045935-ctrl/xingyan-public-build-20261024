import SwiftUI

private struct StarWorldRouteIconSurface: View {
    let shape: AnyShape
    let tint: Color
    let size: CGFloat
    let dark: Bool

    var body: some View {
        ZStack {
            shape.fill(
                LinearGradient(
                    colors: dark
                        ? [tint.opacity(0.88), tint.opacity(0.48), tint.opacity(0.28)]
                        : [tint.opacity(0.98), tint.opacity(0.78), tint.opacity(0.62)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            shape.fill(
                RadialGradient(
                    colors: [
                        Color.white.opacity(dark ? 0.26 : 0.40),
                        Color.white.opacity(0.07),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.24, y: 0.16),
                    startRadius: 0,
                    endRadius: size * 0.76
                )
            )
            shape.fill(
                LinearGradient(
                    colors: [
                        Color.clear,
                        Color.black.opacity(dark ? 0.22 : 0.11)
                    ],
                    startPoint: UnitPoint(x: 0.46, y: 0.40),
                    endPoint: .bottomTrailing
                )
            )
            shape.fill(
                LinearGradient(
                    stops: [
                        .init(color: Color.white.opacity(dark ? 0.18 : 0.28),
                              location: 0),
                        .init(color: Color.white.opacity(0.025), location: 0.42),
                        .init(color: Color.clear, location: 0.64)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            shape.stroke(
                LinearGradient(
                    colors: [
                        Color.white.opacity(dark ? 0.38 : 0.55),
                        Color.white.opacity(0.08),
                        Color.black.opacity(dark ? 0.24 : 0.10)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 0.7
            )
        }
        .clipShape(shape)
    }
}

private struct StarWorldRouteIcon: View {
    let symbol: String
    let tint: Color
    let preview: String
    var playing = false
    var badge = ""
    var size: CGFloat = 30
    var circular = false
    var spinning = false
    var nativeGlass = false

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive
    @State private var diskRotation = 0.0

    private var shape: AnyShape {
        if circular {
            return AnyShape(Circle())
        }
        return AnyShape(
            RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
        )
    }

    var body: some View {
        ZStack {
            if preview.isEmpty {
                if nativeGlass && !reduceTransparency {
                    NativeMediaGlassSurface(
                        shape: shape,
                        interactive: true,
                        showsEdge: false
                    )
                } else {
                    StarWorldRouteIconSurface(
                        shape: shape,
                        tint: tint,
                        size: size,
                        dark: scheme == .dark
                    )
                }
            }

            Image(systemName: symbol)
                .font(.system(size: size * 0.54, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(
                    LinearGradient(
                        colors: preview.isEmpty
                            ? [Color.white, Color.white.opacity(0.82)]
                            : [Color.white, scheme == .dark
                                ? Color.white.opacity(0.82)
                                : tint.opacity(0.92)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: .black.opacity(preview.isEmpty ? 0.28 : 0.16),
                        radius: 1.15, y: 0.8)
                .shadow(color: .white.opacity(preview.isEmpty ? 0.16 : 0.08),
                        radius: 0.6, y: -0.35)

            if !preview.isEmpty {
                RemoteImage(path: preview, mode: .fill, maxSide: 180)
                    .frame(width: size, height: size)
                    .clipShape(shape)
                    .opacity(0.94)
                    .rotationEffect(.degrees(diskRotation))
                    .onAppear { updateDiskMotion() }
                    .onChange(of: spinning) { _ in updateDiskMotion() }
                    .onChange(of: surfaceMotionActive) { _ in updateDiskMotion() }

                shape.fill(
                    LinearGradient(
                        stops: [
                            .init(color: .white.opacity(0.24), location: 0),
                            .init(color: .clear, location: 0.38),
                            .init(color: .black.opacity(0.12), location: 1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .allowsHitTesting(false)
            }

            if circular {
                Circle()
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(scheme == .dark ? 0.34 : 0.48),
                                Color.white.opacity(0.06),
                                Color.black.opacity(scheme == .dark ? 0.20 : 0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.65
                    )
            } else {
                RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(scheme == .dark ? 0.34 : 0.48),
                                Color.white.opacity(0.06),
                                Color.black.opacity(scheme == .dark ? 0.20 : 0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.65
                    )
            }

            if playing {
                HStack(spacing: 1.3) {
                    ForEach(0..<3, id: \.self) { index in
                        Capsule()
                            .fill(Color.white)
                            .frame(
                                width: 1.5,
                                height: index == 1 ? 8 : (index == 0 ? 5 : 4)
                            )
                    }
                }
                .padding(.horizontal, 3.2)
                .padding(.vertical, 2)
                .background(.black.opacity(0.34), in: Capsule())
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(size * 0.07)
            } else if !badge.isEmpty {
                Text(badge)
                    .font(.system(size: size * 0.25, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 2.6)
                    .frame(minHeight: size * 0.31)
                    .background(.black.opacity(0.38), in: Capsule())
                    .frame(maxWidth: .infinity, maxHeight: .infinity,
                           alignment: .bottomTrailing)
                    .padding(size * 0.05)
            }
        }
        .frame(width: size, height: size)
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.32 : 0.11),
            radius: preview.isEmpty ? 4 : 3,
            y: 2
        )
        .accessibilityHidden(true)
    }

    private func updateDiskMotion() {
        guard circular, !preview.isEmpty else {
            diskRotation = 0
            return
        }
        if spinning && surfaceMotionActive && !reduceMotion {
            diskRotation = 0
            withAnimation(
                .linear(duration: 9)
                    .repeatForever(autoreverses: false)
            ) {
                diskRotation = 360
            }
        } else {
            withAnimation(.easeOut(duration: 0.24)) {
                diskRotation = 0
            }
        }
    }
}

private enum StarWorldRoute: String, Identifiable, Hashable {
    case moments
    case channels
    case live
    case games
    case music
    case look
    case shop
    case nearby
    case miniApps
    case search
    case news
    case bottle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .moments: return Tr("生活圈")
        case .channels: return Tr("视频")
        case .live: return Tr("直播")
        case .games: return Tr("游戏")
        case .music: return Tr("音乐")
        case .look: return Tr("看一看")
        case .shop: return Tr("商城")
        case .nearby: return Tr("附近")
        case .miniApps: return Tr("小程序")
        case .search: return Tr("搜索")
        case .news: return Tr("资讯")
        case .bottle: return Tr("星愿瓶")
        }
    }

    var subtitle: String {
        switch self {
        case .moments: return Tr("朋友与日常")
        case .channels: return Tr("短视频与新内容")
        case .live: return Tr("正在发生")
        case .games: return Tr("轻量游戏")
        case .music: return Tr("继续聆听")
        case .look: return Tr("值得阅读")
        case .shop: return Tr("商品与服务")
        case .nearby: return Tr("同城与周边")
        case .miniApps: return Tr("常用服务")
        case .search: return Tr("查找全部内容")
        case .news: return Tr("今日更新")
        case .bottle: return Tr("随机相遇")
        }
    }

    var symbol: String {
        switch self {
        case .moments: return "photo.stack.fill"
        case .channels: return "play.rectangle.fill"
        case .live: return "dot.radiowaves.left.and.right"
        case .games: return "gamecontroller.fill"
        case .music: return "music.note"
        case .look: return "book.pages.fill"
        case .shop: return "bag.fill"
        case .nearby: return "location.fill"
        case .miniApps: return "square.grid.2x2.fill"
        case .search: return "magnifyingglass"
        case .news: return "newspaper.fill"
        case .bottle: return "waterbottle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .moments: return Color(hex: 0x1677FF)
        case .channels: return Color(hex: 0xF04459)
        case .live: return Color(hex: 0xE83E8C)
        case .games: return Color(hex: 0x7A5AF8)
        case .music: return Color(hex: 0xFA2C56)
        case .look: return Color(hex: 0x0A84FF)
        case .shop: return OrbitTheme.jadeDeep
        case .nearby: return Color(hex: 0x2E9E64)
        case .miniApps: return Color(hex: 0x5B6B7A)
        case .search: return Color(hex: 0x6E7882)
        case .news: return OrbitTheme.jadeDeep
        case .bottle: return Color(hex: 0x0997A3)
        }
    }
}

private struct StarWorldGroupSurface<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
    }

    var body: some View {
        content
            .background(shape.fill(C.cardBg))
            .clipShape(shape)
            .overlay {
                shape.stroke(
                    scheme == .dark
                        ? C.hairline
                        : Color.black.opacity(0.045),
                    lineWidth: 0.6
                )
            }
            .shadow(
                color: Color.black.opacity(scheme == .dark ? 0.12 : 0.035),
                radius: 10,
                y: 3
            )
    }
}

struct StarWorldSystemView: View {
    var embedded = true
    var active = true

    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var musicPlayer = MusicPlayer.shared
    @ObservedObject private var musicLibrary = MusicLibrary.shared
    @ObservedObject private var mall = DDStore.shared
    @State private var scanPresented = false
    @State private var remotePreview: [StarWorldRoute: String] = [:]
    @State private var previewText: [StarWorldRoute: String] = [:]
    @State private var bottleTotal = 0
    @State private var loadingPreviews = false

    private let contentRoutes: [StarWorldRoute] = [
        .channels, .live, .news, .games, .music
    ]
    private let discoveryRoutes: [StarWorldRoute] = [
        .look, .nearby, .bottle, .search
    ]
    private let serviceRoutes: [StarWorldRoute] = [
        .miniApps, .shop
    ]
    private let worldColumns: [GridItem] = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 0) {
                    worldSectionTitle(Tr("动态"))
                    momentsRow
                        .padding(.horizontal, 16)

                    Color.clear.frame(height: 14)
                    worldSectionTitle(Tr("探索"))

                    StarWorldGroupSurface {
                        VStack(spacing: 0) {
                            worldGridSection(
                                title: Tr("内容与现场"),
                                routes: contentRoutes
                            )
                            worldGroupRule
                            worldGridSection(
                                title: Tr("发现"),
                                routes: discoveryRoutes
                            )
                            worldGroupRule
                            worldGridSection(
                                title: Tr("服务与工具"),
                                routes: serviceRoutes
                            )
                        }
                    }
                    .padding(.horizontal, 16)

                    Color.clear.frame(height: 112)
                }
            }
            .scrollIndicators(.hidden)
            .background(C.pageBg)
            .background(C.pageBg.ignoresSafeArea())
            .navigationTitle(Tr("世界"))
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                if !embedded {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "chevron.left")
                        }
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        scanPresented = true
                    } label: {
                        Image(systemName: "qrcode.viewfinder")
                            .foregroundStyle(OrbitTheme.jadeDeep)
                    }
                    .accessibilityLabel(Tr("扫一扫"))

                    NavigationLink(value: StarWorldRoute.search) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(OrbitTheme.jadeDeep)
                    }
                    .accessibilityLabel(Tr("搜索"))
                }
            }
            .navigationDestination(for: StarWorldRoute.self) { route in
                destination(route)
                    .environmentObject(app)
            }
            .fullScreenCover(isPresented: $scanPresented) {
                ScannerView { text in handleScanned(text, app: app) }
            }
        }
        .tint(OrbitTheme.jadeDeep)
        .overlay(alignment: .trailing) {
            if active && musicPlayer.playing {
                StarWorldRouteIcon(
                    symbol: StarWorldRoute.music.symbol,
                    tint: StarWorldRoute.music.tint,
                    preview: previewPath(.music),
                    playing: true,
                    size: 36,
                    circular: true,
                    spinning: true,
                    nativeGlass: true
                )
                .frame(width: 44, height: 44)
                .contentShape(Circle())
                .shadow(color: .black.opacity(0.20), radius: 9, y: 4)
                .onTapGesture {
                    openMiniMusicPlayer()
                }
                .highPriorityGesture(
                    DragGesture(minimumDistance: 12)
                        .onEnded { _ in }
                )
                .padding(.trailing, 2)
                .transition(.scale(scale: 0.72).combined(with: .opacity))
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(Tr("正在播放，打开音乐"))
                .accessibilityAction {
                    openMiniMusicPlayer()
                }
            }
        }
        .animation(
            .spring(response: 0.28, dampingFraction: 0.84),
            value: musicPlayer.playing
        )
        .onAppear {
            seedCachedPreviews()
        }
        .task(id: active) {
            if active { await loadPreviews() }
        }
    }

    private func openMiniMusicPlayer() {
        guard let track = musicPlayer.current else { return }
        MusicSheet.shared.open(track)
    }

    private func worldSectionTitle(_ title: String) -> some View {
        HStack(spacing: 9) {
            Text(title)
                .font(systemTextFont(13, .semibold, relativeTo: .footnote))
                .foregroundStyle(C.subLabel)
                .tracking(0.18)
            Rectangle()
                .fill(C.hairline.opacity(0.72))
                .frame(height: 0.5)
        }
        .padding(.horizontal, 20)
        .frame(height: 32)
        .accessibilityAddTraits(.isHeader)
    }

    private var momentsRow: some View {
        StarWorldGroupSurface {
            NavigationLink(value: StarWorldRoute.moments) {
                HStack(spacing: 14) {
                    StarWorldRouteIcon(
                        symbol: StarWorldRoute.moments.symbol,
                        tint: StarWorldRoute.moments.tint,
                        preview: latestMomentImage,
                        size: 58
                    )

                    VStack(alignment: .leading, spacing: 4) {
                        Text(Tr("生活圈"))
                            .font(systemTextFont(
                                17,
                                .semibold,
                                relativeTo: .headline
                            ))
                            .foregroundStyle(C.label)
                        Text(momentSummary)
                            .font(systemTextFont(
                                13,
                                .regular,
                                relativeTo: .footnote
                            ))
                            .foregroundStyle(C.subLabel)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 8)

                    if !latestMomentPreviews.isEmpty {
                        HStack(spacing: -8) {
                            ForEach(
                                Array(latestMomentPreviews.prefix(3).enumerated()),
                                id: \.offset
                            ) { _, path in
                                RemoteImage(path: path, mode: .fill, maxSide: 120)
                                    .frame(width: 31, height: 40)
                                    .clipShape(
                                        RoundedRectangle(
                                            cornerRadius: 8,
                                            style: .continuous
                                        )
                                    )
                                    .overlay {
                                        RoundedRectangle(
                                            cornerRadius: 8,
                                            style: .continuous
                                        )
                                        .strokeBorder(
                                            Color.white.opacity(0.34),
                                            lineWidth: 0.7
                                        )
                                    }
                            }
                        }
                        .padding(.trailing, 4)
                    }

                    if app.moments.count > 0 {
                        Text(app.moments.count > 99 ? "99+" : "\(app.moments.count)")
                            .font(systemTextFont(10, .bold, relativeTo: .caption2))
                            .foregroundStyle(.white)
                            .monospacedDigit()
                            .padding(.horizontal, app.moments.count > 9 ? 5 : 0)
                            .frame(minWidth: 20, minHeight: 20)
                            .background(
                                Capsule().fill(ChatNotificationVisual.color)
                            )
                    }

                    Image(systemName: "chevron.right")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(C.subLabel.opacity(0.50))
                }
                .padding(.horizontal, 16)
                .frame(height: 92)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var worldGroupRule: some View {
        Rectangle()
            .fill(C.hairline)
            .frame(height: 0.5)
            .padding(.horizontal, 18)
    }

    private func worldGridSection(
        title: String,
        routes: [StarWorldRoute]
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(systemTextFont(13, .semibold, relativeTo: .subheadline))
                .foregroundStyle(C.subLabel)
                .tracking(0.14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)

            LazyVGrid(columns: worldColumns, spacing: 16) {
                ForEach(routes) { item in
                    worldGridLink(item)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 18)
    }

    @ViewBuilder
    private func worldGridLink(_ item: StarWorldRoute) -> some View {
        if item == .music {
            NavigationLink {
                ListenView(onLeave: { dismiss() })
                    .environmentObject(app)
            } label: {
                worldGridTile(item)
            }
            .buttonStyle(XDesignPressStyle(scale: 0.95))
        } else {
            NavigationLink(value: item) {
                worldGridTile(item)
            }
            .buttonStyle(XDesignPressStyle(scale: 0.95))
        }
    }

    private func worldGridTile(_ item: StarWorldRoute) -> some View {
        VStack(spacing: 8) {
            StarWorldRouteIcon(
                symbol: item.symbol,
                tint: item.tint,
                preview: previewPath(item),
                playing: item == .music && musicPlayer.playing,
                badge: item == .bottle && bottleTotal > 0
                    ? (bottleTotal > 99 ? "99+" : "\(bottleTotal)")
                    : "",
                size: 50,
                circular: item == .music,
                spinning: item == .music && musicPlayer.playing
            )

            Text(item.title)
                .font(systemTextFont(12.5, .medium, relativeTo: .caption1))
                .foregroundStyle(C.label)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 78, alignment: .top)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item.title + "，" + previewSubtitle(item))
    }

    private var momentSummary: String {
        guard let moment = app.moments.first else {
            return Tr("记录此刻，也看看朋友的日常")
        }
        let text = (moment.content ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty {
            return String(text.prefix(28))
        }
        if moment.video != nil {
            return Tr("朋友刚刚分享了一段视频")
        }
        if !latestMomentImage.isEmpty {
            return Tr("朋友刚刚更新了照片")
        }
        return Tr("朋友刚刚更新了动态")
    }

    private func previewSubtitle(_ item: StarWorldRoute) -> String {
        if item == .music {
            if musicPlayer.playing, let track = musicPlayer.current {
                return track.title + " · " + track.artistText
            }
            if let recent = musicLibrary.recents.first {
                return recent.title + " · " + (recent.artist ?? Tr("最近播放"))
            }
            if let track = musicPlayer.current {
                return track.title + " · " + track.artistText
            }
        }
        if item == .shop,
           let product = mall.products.first(where: {
               !($0.img ?? "").isEmpty
           }) {
            return product.title
        }
        let text = (previewText[item] ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? item.subtitle : text
    }

    private func previewPath(_ item: StarWorldRoute) -> String {
        switch item {
        case .moments:
            return latestMomentImage
        case .channels:
            return latestVideoImage.isEmpty
                ? (remotePreview[.channels] ?? "")
                : latestVideoImage
        case .music:
            if musicPlayer.playing,
               let cover = musicPlayer.current?.cover,
               !cover.isEmpty {
                return cover
            }
            return musicLibrary.recents.first?.cover
                ?? musicPlayer.current?.cover
                ?? (remotePreview[.music] ?? "")
        case .shop:
            return mall.products.first(where: {
                !($0.img ?? "").isEmpty
            })?.img
                ?? mall.banners.first
                ?? (remotePreview[.shop] ?? "")
        case .games, .live, .look, .nearby, .miniApps, .search, .news:
            return remotePreview[item] ?? ""
        case .bottle:
            return remotePreview[.bottle] ?? ""
        }
    }

    private var latestMomentImage: String {
        for moment in app.moments {
            if let image = moment.images?.first, !image.isEmpty {
                return image
            }
            if let cover = moment.videoCover, !cover.isEmpty {
                return cover
            }
        }
        return ""
    }

    private var latestMomentPreviews: [String] {
        var result: [String] = []
        var seen = Set<String>()
        for moment in app.moments {
            let path: String
            if let image = moment.images?.first, !image.isEmpty {
                path = image
            } else if let cover = moment.videoCover, !cover.isEmpty {
                path = cover
            } else {
                continue
            }
            if seen.insert(path).inserted {
                result.append(path)
            }
            if result.count == 3 { break }
        }
        return result
    }

    private var latestVideoImage: String {
        for moment in app.moments where !(moment.video ?? "").isEmpty {
            if let cover = moment.videoCover, !cover.isEmpty {
                return cover
            }
        }
        return ""
    }

    private func seedCachedPreviews() {
        var next = remotePreview
        var nextText = previewText
        let apps = API.shared.cachedMiniApps()
        let tracks = API.shared.cachedMusicTracks()

        if let game = apps.first(where: {
            $0.isGame && !($0.cover ?? "").isEmpty
        }) {
            next[.games] = game.cover
            nextText[.games] = game.name
        }
        if let appItem = apps.first(where: {
            !$0.isGame && !($0.cover ?? "").isEmpty
        }) {
            next[.miniApps] = appItem.cover
            nextText[.miniApps] = appItem.name
        }
        if let track = tracks.first(where: {
            !($0.cover ?? "").isEmpty
        }) {
            next[.music] = track.cover
            nextText[.music] = track.title + " · " + track.artistText
        }
        if let product = mall.products.first(where: {
            !($0.img ?? "").isEmpty
        }) {
            next[.shop] = product.img
            nextText[.shop] = product.title
        } else if let banner = mall.banners.first {
            next[.shop] = banner
        }

        remotePreview = next
        previewText = nextText
    }

    private func loadPreviews() async {
        guard !loadingPreviews else { return }
        loadingPreviews = true
        defer { loadingPreviews = false }

        if app.moments.isEmpty {
            await app.loadMoments()
        }

        async let liveRequest = API.shared.liveRooms()
        async let lookRequest = API.shared.lookAround()
        async let newsRequest = API.shared.news(source: "qq", limit: 4, offset: 0)
        async let nearbyRequest = API.shared.nearby(lat: nil, lng: nil)
        async let appsRequest = API.shared.miniApps()
        async let musicRequest = API.shared.musicTracks()
        async let bottleRequest = API.shared.bottleCount()

        let liveRooms = (try? await liveRequest) ?? []
        let look = try? await lookRequest
        let newsFeed = try? await newsRequest
        let nearby = try? await nearbyRequest
        let apps = await appsRequest
        let tracks = await musicRequest
        let bottles = await bottleRequest

        var next: [StarWorldRoute: String] = [:]
        var nextText: [StarWorldRoute: String] = [:]
        next[.moments] = latestMomentImage
        next[.channels] = latestVideoImage

        if let cover = look?.videos?.first(where: {
            !($0.cover ?? "").isEmpty
        })?.cover ?? look?.hot?.first(where: {
            !($0.cover ?? "").isEmpty
        })?.cover {
            next[.channels] = next[.channels] ?? cover
            next[.look] = cover
        }
        if let video = look?.videos?.first(where: {
            !($0.cover ?? "").isEmpty
        }) ?? look?.hot?.first(where: {
            !($0.cover ?? "").isEmpty
        }) {
            nextText[.channels] = video.title ?? Tr("短视频与新内容")
            nextText[.look] = video.title ?? Tr("值得阅读")
        }
        if let postImage = look?.moments?.first(where: {
            !($0.images ?? []).isEmpty
        })?.images?.first {
            next[.moments] = next[.moments] ?? postImage
        }

        if let room = liveRooms.first(where: {
            !($0.cover ?? "").isEmpty
        }) {
            next[.live] = room.cover
            nextText[.live] = room.title ?? room.hostName
        }
        if let game = apps.first(where: {
            $0.isGame && !($0.cover ?? "").isEmpty
        }) {
            next[.games] = game.cover
            nextText[.games] = game.name
        }
        if let appItem = apps.first(where: {
            !$0.isGame && !($0.cover ?? "").isEmpty
        }) {
            next[.miniApps] = appItem.cover
            nextText[.miniApps] = appItem.name
        }
        if let track = tracks.first(where: {
            !($0.cover ?? "").isEmpty
        }) {
            next[.music] = track.cover
            nextText[.music] = track.title + " · " + track.artistText
        }
        if let news = newsFeed?.items.first(where: {
            !$0.cover.isEmpty
        }) {
            next[.news] = news.cover
            next[.search] = news.cover
            nextText[.news] = news.title
            nextText[.search] = news.title
        }
        if let person = nearby?.people.first(where: {
            !($0.avatar ?? "").isEmpty
        }) {
            next[.nearby] = person.avatar
            nextText[.nearby] = person.name + " · " + person.distanceText
        }
        if let product = mall.products.first(where: {
            !($0.img ?? "").isEmpty
        }), let image = product.img {
            next[.shop] = image
        } else if let banner = mall.banners.first {
            next[.shop] = banner
        }

        bottleTotal = bottles
        if bottles > 0 {
            nextText[.bottle] = bottles > 99
                ? Tr("99+ 个星愿瓶正在漂流")
                : (bottles == 1 ? Tr("1 个星愿瓶正在漂流")
                   : "\(bottles) " + Tr("个星愿瓶正在漂流"))
        }
        remotePreview = next
        previewText = nextText
    }

    @ViewBuilder
    private func destination(_ route: StarWorldRoute) -> some View {
        switch route {
        case .moments: MomentsView()
        case .channels: ChannelsView()
        case .live: LiveListView()
        case .games: GamesPageView()
        case .music: ListenView(onLeave: { dismiss() })
        case .look: LookView()
        case .shop: MallAuthGate { MallNativeView(app: app) }
        case .nearby: NearbyPageView()
        case .miniApps: MiniAppsView(modal: false)
        case .search: SearchAllView()
        case .news: NewsView(modal: true)
        case .bottle: BottlePageView()
        }
    }
}
