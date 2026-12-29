import SwiftUI
import XingyanMusicFeature
import XingyanVideoFeature

private struct StarWorldRouteIconSurface: View {
    let shape: AnyShape
    let tint: Color
    let size: CGFloat
    let dark: Bool

    var body: some View {
        ZStack {
            shape.fill(tint)

            shape.fill(
                Color.black.opacity(dark ? 0.075 : 0.04)
            )

            shape.fill(
                LinearGradient(
                    stops: [
                        .init(color: Color.white.opacity(dark ? 0.10 : 0.17),
                              location: 0),
                        .init(color: Color.clear, location: 0.52),
                        .init(color: Color.black.opacity(dark ? 0.38 : 0.25),
                              location: 1)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )

            shape.fill(
                RadialGradient(
                    colors: [
                        Color.white.opacity(dark ? 0.24 : 0.34),
                        Color.white.opacity(0.065),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.24, y: 0.16),
                    startRadius: 0,
                    endRadius: size * 0.78
                )
            )

            shape.fill(
                LinearGradient(
                    stops: [
                        .init(color: Color.white.opacity(dark ? 0.10 : 0.17),
                              location: 0),
                        .init(color: Color.white.opacity(0.025), location: 0.34),
                        .init(color: Color.clear, location: 0.58)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            shape.fill(
                LinearGradient(
                    colors: [
                        Color.clear,
                        Color.black.opacity(dark ? 0.20 : 0.12)
                    ],
                    startPoint: UnitPoint(x: 0.38, y: 0.42),
                    endPoint: UnitPoint(x: 0.88, y: 0.92)
                )
            )

            shape.stroke(
                LinearGradient(
                    colors: [
                        Color.white.opacity(dark ? 0.46 : 0.62),
                        Color.white.opacity(0.10),
                        Color.black.opacity(dark ? 0.30 : 0.16)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 0.75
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
    var glyphScale: CGFloat = 0.48

    @Environment(\.colorScheme) private var scheme

    private var iconShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: size * 0.235, style: .continuous)
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            iconShape.fill(tint)
            Image(systemName: symbol)
                .font(.system(size: size * glyphScale, weight: .semibold))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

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
                .padding(.horizontal, 2.4)
                .padding(.vertical, 1.8)
                .background(.black.opacity(0.34), in: Capsule())
                .padding(max(2, size * 0.06))
            } else if !badge.isEmpty {
                Text(badge)
                    .font(.system(size: size * 0.25, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 2.6)
                    .frame(minHeight: size * 0.31)
                    .background(.black.opacity(0.38), in: Capsule())
                    .padding(max(2, size * 0.045))
            }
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
        .channels, .live, .news, .games, .music
    ]
    private let discoveryRoutes: [StarWorldRoute] = [
        .look, .nearby, .bottle, .search
    ]
    private let serviceRoutes: [StarWorldRoute] = [
        .miniApps, .shop
    ]

    var body: some View {
        NavigationStack(path: $navigationPath) {
            Group {
                if isLandscapeViewport {
                    ScrollView {
                        landscapeWorldContent
                    }
                    .scrollIndicators(.hidden)
                } else {
                    portraitWorldContent
                }
            }
            .background(C.pageBg)
            .background(C.pageBg.ignoresSafeArea())
            .safeAreaInset(edge: .top, spacing: 0) {
                worldToolbar
            }
            .toolbar(.hidden, for: .navigationBar)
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
        .overlay(alignment: .trailing) {
            if active && musicPlayer.playing {
                StarWorldRouteIcon(
                    symbol: StarWorldRoute.music.symbol,
                    tint: StarWorldRoute.music.tint,
                    preview: previewPath(.music),
                    playing: true,
                    size: 36,
                    glyphScale: StarWorldRoute.music.glyphScale
                )
                .frame(width: 44, height: 44)
                .contentShape(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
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

    private var worldToolbar: some View {
        HStack(spacing: 12) {
            if !embedded {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(width: 38, height: 38)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(Tr("世界"))
                    .font(pf(28, .bold))
                    .foregroundStyle(C.label)
                Text(Tr("内容、工具与服务"))
                    .font(pf(12.5))
                    .foregroundStyle(C.subLabel)
            }

            Spacer(minLength: 8)

            worldToolbarButton(
                "qrcode.viewfinder",
                label: Tr("扫一扫")
            ) {
                scanPresented = true
            }

            worldToolbarButton(
                "magnifyingglass",
                label: Tr("搜索")
            ) {
                navigationPath.append(StarWorldRoute.search)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 6)
        .padding(.bottom, 10)
        .background(C.pageBg)
    }

    private func worldToolbarButton(
        _ symbol: String,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(C.label)
                .frame(width: 38, height: 38)
                .background(C.searchBg, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func openMiniMusicPlayer() {
        guard let track = musicPlayer.current else { return }
        MusicSheet.shared.open(track)
    }

    private var isLandscapeViewport: Bool {
        L.width > L.height
    }

    private var landscapeWorldRailWidth: CGFloat {
        min(300, max(238, L.width * 0.34))
    }

    private var landscapeWorldColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 70, maximum: 108), spacing: 8)]
    }

    /// 竖屏使用原生 inset-grouped 列表：生活圈单独成组，其余入口按用途分组。
    @ViewBuilder
    private var portraitWorldContent: some View {
        if #available(iOS 17.0, *) {
            portraitWorldList.listSectionSpacing(12)
        } else {
            portraitWorldList
        }
    }

    private var portraitWorldList: some View {
        List {
            Section {
                momentsRow
            } header: {
                worldListSectionHeader(Tr("动态"))
            }

            Section {
                ForEach(contentRoutes) { item in
                    worldListLink(item)
                }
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
        .environment(\.defaultMinListRowHeight, 52)
        .scrollContentBackground(.hidden)
        .background(C.pageBg.ignoresSafeArea())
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
        HStack(spacing: 12) {
            StarWorldRouteIcon(
                symbol: item.symbol,
                tint: item.tint,
                preview: "",
                playing: item == .music && musicPlayer.playing,
                badge: item == .bottle && bottleTotal > 0
                    ? UnreadBadgeText.value(bottleTotal)
                    : "",
                size: 28,
                glyphScale: 0.52
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(systemTextFont(17, .regular, relativeTo: .body))
                    .foregroundStyle(C.label)
                    .lineLimit(1)
                Text(previewSubtitle(item))
                    .font(systemTextFont(
                        12.5,
                        .regular,
                        relativeTo: .caption1
                    ))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)
        }
        .frame(minHeight: 50)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item.title + "，" + previewSubtitle(item))
    }

    /// 横屏采用 iPad 式双栏：左侧固定动态入口，右侧为高密度自适应图标组。
    private var landscapeWorldContent: some View {
        HStack(alignment: .top, spacing: 18) {
            VStack(alignment: .leading, spacing: 10) {
                worldSectionTitle(Tr("动态"), horizontalPadding: 0)
                landscapeMomentsCard
            }
            .frame(
                width: landscapeWorldRailWidth,
                alignment: .topLeading
            )

            VStack(alignment: .leading, spacing: 10) {
                worldSectionTitle(Tr("探索"), horizontalPadding: 0)
                StarWorldGroupSurface {
                    VStack(spacing: 0) {
                        landscapeWorldGridSection(
                            title: Tr("内容与现场"),
                            routes: contentRoutes
                        )
                        worldGroupRule
                        landscapeWorldGridSection(
                            title: Tr("发现"),
                            routes: discoveryRoutes
                        )
                        worldGroupRule
                        landscapeWorldGridSection(
                            title: Tr("服务与工具"),
                            routes: serviceRoutes
                        )
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .padding(.leading, max(18, L.safeLeft + 18))
        .padding(.trailing, max(18, L.safeRight + 18))
        .padding(.top, 8)
        .padding(.bottom, max(22, L.safeBottom + 16))
    }

    private var landscapeMomentsCard: some View {
        let cardHeight = min(220, max(148, L.height * 0.44))
        return StarWorldGroupSurface {
            NavigationLink(value: StarWorldRoute.moments) {
                ZStack(alignment: .bottomLeading) {
                    if latestMomentImage.isEmpty {
                        LinearGradient(
                            colors: [
                                Color(hex: 0x1677FF),
                                Color(hex: 0x5AB7FF)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    } else {
                        RemoteImage(
                            path: latestMomentImage,
                            mode: .fill,
                            maxSide: 720
                        )
                    }

                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.03),
                            Color.black.opacity(0.68)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    VStack(alignment: .leading, spacing: 7) {
                        HStack {
                            Spacer(minLength: 8)
                            if app.moments.count > 0 {
                                Text(UnreadBadgeText.value(app.moments.count))
                                    .font(systemTextFont(
                                        10.5,
                                        .bold,
                                        relativeTo: .caption2
                                    ))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 7)
                                    .frame(minHeight: 22)
                                    .background(
                                        Capsule().fill(ChatNotificationVisual.color)
                                    )
                            }
                        }

                        Spacer(minLength: 0)

                        Text(Tr("生活圈"))
                            .font(systemTextFont(
                                19,
                                .semibold,
                                relativeTo: .headline
                            ))
                            .foregroundStyle(.white)
                        Text(momentSummary)
                            .font(systemTextFont(
                                12.5,
                                .regular,
                                relativeTo: .footnote
                            ))
                            .foregroundStyle(.white.opacity(0.84))
                            .lineLimit(2)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxWidth: .infinity)
                .frame(height: cardHeight)
                .clipped()
                .contentShape(Rectangle())
            }
            .buttonStyle(XDesignPressStyle(scale: 0.985))
            .accessibilityLabel(Tr("打开生活圈"))
        }
    }

    private func landscapeWorldGridSection(
        title: String,
        routes: [StarWorldRoute]
    ) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            Text(title)
                .font(systemTextFont(13, .semibold, relativeTo: .subheadline))
                .foregroundStyle(C.subLabel)
                .tracking(0.14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)

            LazyVGrid(columns: landscapeWorldColumns, spacing: 11) {
                ForEach(routes) { item in
                    worldGridLink(item)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private func worldSectionTitle(
        _ title: String,
        horizontalPadding: CGFloat = 20
    ) -> some View {
        HStack(spacing: 9) {
            Text(title)
                .font(systemTextFont(13, .semibold, relativeTo: .footnote))
                .foregroundStyle(C.subLabel)
                .tracking(0.18)
            Rectangle()
                .fill(C.hairline.opacity(0.72))
                .frame(height: 0.5)
        }
        .padding(.horizontal, horizontalPadding)
        .frame(height: 32)
        .accessibilityAddTraits(.isHeader)
    }

    private var momentsRow: some View {
        NavigationLink(value: StarWorldRoute.moments) {
            HStack(spacing: 12) {
                StarWorldRouteIcon(
                    symbol: StarWorldRoute.moments.symbol,
                    tint: StarWorldRoute.moments.tint,
                    preview: "",
                    size: 32,
                    glyphScale: 0.50
                )

                VStack(alignment: .leading, spacing: 3) {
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
                    Text(UnreadBadgeText.value(app.moments.count))
                        .font(systemTextFont(10, .bold, relativeTo: .caption2))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                        .padding(.horizontal, app.moments.count > 9 ? 5 : 0)
                        .frame(minWidth: 20, minHeight: 20)
                        .background(
                            Capsule().fill(ChatNotificationVisual.color)
                        )
                }
            }
            .padding(.vertical, 6)
            .frame(minHeight: 76)
            .contentShape(Rectangle())
        }
    }

    private var worldGroupRule: some View {
        Rectangle()
            .fill(C.hairline)
            .frame(height: 0.5)
            .padding(.horizontal, 18)
    }

    @ViewBuilder
    private func worldGridLink(_ item: StarWorldRoute) -> some View {
        if item == .music {
            NavigationLink {
                ListenView()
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
                preview: "",
                playing: item == .music && musicPlayer.playing,
                badge: item == .bottle && bottleTotal > 0
                    ? UnreadBadgeText.value(bottleTotal)
                    : "",
                size: 52,
                glyphScale: item.glyphScale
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
