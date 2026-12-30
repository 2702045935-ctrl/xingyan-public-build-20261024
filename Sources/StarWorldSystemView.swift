import SwiftUI
import XingyanMusicFeature
import XingyanVideoFeature

private struct StarWorldRouteIcon: View {
    let symbol: String
    let tint: Color
    let preview: String
    var playing = false
    var badge = ""
    var size: CGFloat = 30
    var glyphScale: CGFloat = 0.48

    private var iconShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: size * 0.235, style: .continuous)
    }

    var body: some View {
        ZStack {
            iconShape.fill(tint)
            Image(systemName: symbol)
                .font(.system(size: size * glyphScale, weight: .semibold))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: size, height: size)
        .clipShape(iconShape)
        .accessibilityHidden(true)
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

    var glyphScale: CGFloat {
        switch self {
        case .moments: return 0.47
        case .channels: return 0.47
        case .live: return 0.48
        case .games: return 0.50
        case .music: return 0.53
        case .look: return 0.48
        case .shop: return 0.49
        case .nearby: return 0.49
        case .miniApps: return 0.43
        case .search: return 0.46
        case .news: return 0.47
        case .bottle: return 0.50
        }
    }
}

struct StarWorldSystemView: View {
    var embedded = true
    var active = true

    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @ObservedObject private var musicPlayer = MusicPlayer.shared
    @ObservedObject private var musicLibrary = MusicLibrary.shared
    @ObservedObject private var mall = DDStore.shared
    @State private var scanPresented = false
    @State private var navigationPath = NavigationPath()
    @State private var musicRouteActive = false
    @State private var remotePreview: [StarWorldRoute: String] = [:]
    @State private var previewText: [StarWorldRoute: String] = [:]
    @State private var bottleTotal = 0
    @State private var loadingPreviews = false

    private let contentRoutes: [StarWorldRoute] = [
        .channels, .live, .news, .games
    ]
    private let discoveryRoutes: [StarWorldRoute] = [
        .look, .nearby, .bottle, .search
    ]
    private let serviceRoutes: [StarWorldRoute] = [
        .miniApps, .shop
    ]

    var body: some View {
        NavigationStack(path: $navigationPath) {
            portraitWorldContent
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
            .onReceive(
                NotificationCenter.default.publisher(
                    for: .chrisOpenMomentRoute
                )
            ) { _ in
                navigationPath = NavigationPath()
                navigationPath.append(StarWorldRoute.moments)
            }
            .onReceive(
                NotificationCenter.default.publisher(
                    for: .chrisExitMusicRoute
                )
            ) { _ in
                guard musicRouteActive else { return }
                musicRouteActive = false
                navigationPath = NavigationPath()
            }
        }
        .tint(OrbitTheme.jadeDeep)
        .onAppear {
            seedCachedPreviews()
        }
        .task(id: active) {
            if active { await loadPreviews() }
        }
    }

    private var contentRouteRows: [[StarWorldRoute]] {
        stride(from: 0, to: contentRoutes.count, by: 2).map { index in
            Array(
                contentRoutes[
                    index..<min(index + 2, contentRoutes.count)
                ]
            )
        }
    }

    /// 全屏统一使用原生 inset-grouped 列表：顶部主视觉，下方原生分组。
    private var portraitWorldContent: some View {
        portraitWorldList
    }

    private var portraitWorldList: some View {
        List {
            Section {
                momentsRow
                    .listRowInsets(
                        EdgeInsets(
                            top: 6,
                            leading: 16,
                            bottom: 10,
                            trailing: 16
                        )
                    )
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            Section {
                worldMediaGrid
                    .listRowInsets(EdgeInsets())
                worldListLink(.music)
            } header: {
                worldListSectionHeader(Tr("内容与现场"))
            }

            Section {
                ForEach(discoveryRoutes) { item in
                    worldListLink(item)
                }
            } header: {
                worldListSectionHeader(Tr("发现"))
            }

            Section {
                ForEach(serviceRoutes) { item in
                    worldListLink(item)
                }
            } header: {
                worldListSectionHeader(Tr("服务与工具"))
            }
        }
        .listStyle(.insetGrouped)
        .environment(\.defaultMinListRowHeight, 56)
        .scrollContentBackground(.hidden)
        .background(C.pageBg.ignoresSafeArea())
        .refreshable {
            await loadPreviews()
        }
    }

    private func worldListSectionHeader(_ title: String) -> some View {
        Text(title)
            .font(systemTextFont(13, .semibold, relativeTo: .footnote))
            .foregroundStyle(.secondary)
            .textCase(nil)
    }

    @ViewBuilder
    private func worldListLink(_ item: StarWorldRoute) -> some View {
        if item == .music {
            NavigationLink {
                ListenView()
                    .environmentObject(app)
            } label: {
                worldListRow(item)
            }
        } else {
            NavigationLink(value: item) {
                worldListRow(item)
            }
        }
    }

    private func worldListRow(_ item: StarWorldRoute) -> some View {
        let badgeText: String? = {
            if item == .bottle, bottleTotal > 0 {
                return UnreadBadgeText.value(bottleTotal)
            }
            if item == .moments, !app.moments.isEmpty {
                return UnreadBadgeText.value(app.moments.count)
            }
            return nil
        }()
        return HStack(spacing: 12) {
            StarWorldRouteIcon(
                symbol: item.symbol,
                tint: item.tint,
                preview: "",
                size: 29
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(systemTextFont(17, .regular, relativeTo: .body))
                    .foregroundStyle(C.label)
                    .lineLimit(1)
                Text(previewSubtitle(item))
                    .font(systemTextFont(
                        15,
                        .regular,
                        relativeTo: .subheadline
                    ))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            if active && musicPlayer.playing {
                if item == .music {
                    Image(systemName: "waveform")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }

            if let badgeText {
                Text(badgeText)
                    .font(systemTextFont(
                        13,
                        .semibold,
                        relativeTo: .footnote
                    ))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                    .padding(.horizontal, badgeText.count > 1 ? 6 : 0)
                    .frame(minWidth: 20, minHeight: 20)
                    .background(Capsule().fill(ChatNotificationVisual.color))
            }
        }
        .frame(minHeight: 56)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item.title + "，" + previewSubtitle(item))
    }

    private var worldMediaGrid: some View {
        VStack(spacing: 0) {
            ForEach(Array(contentRouteRows.enumerated()), id: \.offset) {
                rowIndex, row in
                HStack(spacing: 0) {
                    ForEach(Array(row.enumerated()), id: \.element) {
                        columnIndex, item in
                        worldMediaTile(item)
                        if columnIndex < row.count - 1 {
                            Rectangle()
                                .fill(C.hairline)
                                .frame(width: 0.5)
                                .padding(.vertical, 12)
                        }
                    }
                }
                if rowIndex < contentRouteRows.count - 1 {
                    Rectangle()
                        .fill(C.hairline)
                        .frame(height: 0.5)
                        .padding(.leading, 14)
                }
            }
        }
    }

    private func worldMediaTile(_ item: StarWorldRoute) -> some View {
        Button {
            navigationPath.append(item)
        } label: {
            VStack(alignment: .leading, spacing: 9) {
                StarWorldRouteIcon(
                    symbol: item.symbol,
                    tint: item.tint,
                    preview: "",
                    size: 34,
                    glyphScale: item.glyphScale
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(systemTextFont(
                            15,
                            .semibold,
                            relativeTo: .headline
                        ))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    Text(previewSubtitle(item))
                        .font(systemTextFont(
                            13,
                            .regular,
                            relativeTo: .footnote
                        ))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item.title + "，" + previewSubtitle(item))
        .accessibilityHint(Tr("轻点打开"))
    }

    private var momentsRow: some View {
        Button {
            navigationPath.append(StarWorldRoute.moments)
        } label: {
            momentsHeroCard
        }
        .buttonStyle(XDesignPressStyle(scale: 0.985))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Tr("打开生活圈"))
        .accessibilityValue(momentSummary)
    }

    private var momentsHeroCard: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        return ZStack(alignment: .bottomLeading) {
            LinearGradient(
                colors: [
                    Color(hex: 0x0A84FF),
                    Color(hex: 0x0A5ED7),
                    Color(hex: 0x0A3A8F)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            if latestMomentImage.isEmpty {
                Image(systemName: "photo.stack.fill")
                    .font(.system(size: 94, weight: .light))
                    .foregroundStyle(.white.opacity(0.14))
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity,
                        alignment: .topTrailing
                    )
                    .padding(.trailing, 22)
                    .padding(.top, 12)
            } else {
                RemoteImage(
                    path: latestMomentImage,
                    mode: .fill,
                    maxSide: 1_200
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
            }

            LinearGradient(
                colors: [
                    Color.black.opacity(0.02),
                    Color.black.opacity(0.74)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    if app.moments.count > 0 {
                        Text(UnreadBadgeText.value(app.moments.count))
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                            .monospacedDigit()
                            .padding(.horizontal, app.moments.count > 9 ? 7 : 0)
                            .frame(minWidth: 24, minHeight: 24)
                            .background(
                                Capsule().fill(ChatNotificationVisual.color)
                            )
                    }

                    Spacer(minLength: 8)

                    if !momentAvatarPaths.isEmpty {
                        momentAvatarStack
                    }
                }

                Spacer(minLength: 10)

                HStack(alignment: .bottom, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(Tr("生活圈"))
                            .font(systemTextFont(
                                24,
                                .bold,
                                relativeTo: .title2
                            ))
                            .tracking(-0.3)
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        Text(momentSummary)
                            .font(systemTextFont(
                                15,
                                .regular,
                                relativeTo: .subheadline
                            ))
                            .foregroundStyle(.white.opacity(0.84))
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 8)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.86))
                        .accessibilityHidden(true)
                }
            }
            .padding(16)
        }
        .frame(height: 184)
        .clipShape(shape)
        .overlay {
            shape.stroke(
                Color.white.opacity(scheme == .dark ? 0.12 : 0.20),
                lineWidth: 0.6
            )
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.24 : 0.12),
            radius: 18,
            y: 8
        )
        .contentShape(shape)
    }

    private var momentAvatarStack: some View {
        HStack(spacing: -9) {
            ForEach(
                Array(momentAvatarPaths.prefix(3).enumerated()),
                id: \.offset
            ) { _, path in
                RemoteImage(path: path, mode: .fill, maxSide: 120)
                    .frame(width: 30, height: 30)
                    .clipShape(Circle())
                    .overlay {
                        Circle()
                            .stroke(
                                Color.white.opacity(0.74),
                                lineWidth: 1.2
                            )
                    }
            }
        }
        .accessibilityHidden(true)
    }

    private var momentAvatarPaths: [String] {
        var result: [String] = []
        var seen = Set<String>()
        for moment in app.moments.prefix(24) {
            guard let path = moment.author?.avatar, !path.isEmpty,
                  seen.insert(path).inserted else {
                continue
            }
            result.append(path)
            if result.count == 3 { break }
        }
        return result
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
        case .music:
            ListenView()
                .onAppear { musicRouteActive = true }
                .onDisappear { musicRouteActive = false }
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
