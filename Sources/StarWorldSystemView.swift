import SwiftUI
import UIKit
import XingyanMusicFeature
import XingyanVideoFeature

private struct StarWorldRouteIcon: View {
    let symbol: String
    let tint: Color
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

private enum StarWorldMomentPreviewMetrics {
    static let limit = 6
    static let width: CGFloat = 70
    static let height: CGFloat = 48
    static let gap: CGFloat = 1.5
    static let radius: CGFloat = 6
    static let maxSide: CGFloat = 96
}

private struct StarWorldMomentPreviewMosaic: View {
    let paths: [String]
    var onSelect: (Int) -> Void

    private var shown: [String] {
        Array(paths.prefix(StarWorldMomentPreviewMetrics.limit))
    }

    private var columnCount: Int {
        switch shown.count {
        case 0, 1: return 1
        case 2: return 2
        case 3: return 3
        case 4: return 2
        default: return 3
        }
    }

    private var rowCount: Int {
        guard !shown.isEmpty else { return 0 }
        return (shown.count + columnCount - 1) / columnCount
    }

    var body: some View {
        GeometryReader { geo in
            let columns = max(1, columnCount)
            let rows = max(1, rowCount)
            let gap = StarWorldMomentPreviewMetrics.gap
            let tileWidth = max(
                0,
                (geo.size.width - gap * CGFloat(columns - 1))
                    / CGFloat(columns)
            )
            let tileHeight = max(
                0,
                (geo.size.height - gap * CGFloat(rows - 1))
                    / CGFloat(rows)
            )

            VStack(spacing: gap) {
                ForEach(0..<rows, id: \.self) { row in
                    let start = row * columns
                    let count = min(columns, shown.count - start)
                    HStack(spacing: gap) {
                        ForEach(0..<max(0, count), id: \.self) { column in
                            let index = start + column
                            let shape = RoundedRectangle(
                                cornerRadius: StarWorldMomentPreviewMetrics.radius,
                                style: .continuous
                            )
                            RemoteImage(
                                path: shown[index],
                                mode: .fill,
                                maxSide: StarWorldMomentPreviewMetrics.maxSide
                            )
                            .frame(width: tileWidth, height: tileHeight)
                            .clipShape(shape)
                            .overlay {
                                shape.strokeBorder(
                                    Color.white.opacity(0.28),
                                    lineWidth: 0.55
                                )
                            }
                            .contentShape(shape)
                            .highPriorityGesture(
                                TapGesture().onEnded {
                                    onSelect(index)
                                }
                            )
                        }
                    }
                }
            }
            .frame(
                width: geo.size.width,
                height: geo.size.height,
                alignment: .center
            )
        }
        .frame(
            width: StarWorldMomentPreviewMetrics.width,
            height: StarWorldMomentPreviewMetrics.height
        )
        .accessibilityHidden(true)
    }
}

private struct StarWorldRowPreview: View {
    let item: StarWorldRoute
    let paths: [String]
    let bottleTotal: Int
    let playing: Bool
    var width: CGFloat = 58
    var height: CGFloat = 44
    var cornerRadius: CGFloat = 11
    var showsBottleBadge = false

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    var body: some View {
        Group {
            if item == .bottle {
                bottlePreview
            } else if paths.count >= 4 {
                mosaicPreview(Array(paths.prefix(4)))
            } else if paths.count >= 2 {
                splitPreview(Array(paths.prefix(2)))
            } else if let path = paths.first {
                mediaPreview(path)
            } else if item == .search {
                searchFallback
            } else {
                routeFallback
            }
        }
        .frame(width: width, height: height)
        .clipShape(shape)
        .overlay {
            shape.strokeBorder(C.hairline.opacity(0.88), lineWidth: 0.6)
        }
        .overlay(alignment: .bottomTrailing) {
            previewIndicator
        }
        .accessibilityHidden(true)
    }

    private func mediaPreview(_ path: String) -> some View {
        RemoteImage(path: path, mode: .fill, maxSide: 240)
            .frame(width: width, height: height)
    }

    private func splitPreview(_ shown: [String]) -> some View {
        GeometryReader { geo in
            let gap: CGFloat = 1.5
            let tileWidth = max(0, (geo.size.width - gap) / 2)
            HStack(spacing: gap) {
                ForEach(Array(shown.enumerated()), id: \.offset) { _, path in
                    RemoteImage(path: path, mode: .fill, maxSide: 180)
                        .frame(width: tileWidth, height: geo.size.height)
                }
            }
        }
    }

    private func mosaicPreview(_ shown: [String]) -> some View {
        GeometryReader { geo in
            let gap: CGFloat = 1.5
            let tileWidth = max(0, (geo.size.width - gap) / 2)
            let tileHeight = max(0, (geo.size.height - gap) / 2)
            let columns = [
                GridItem(.fixed(tileWidth), spacing: gap),
                GridItem(.fixed(tileWidth), spacing: gap)
            ]
            LazyVGrid(columns: columns, spacing: gap) {
                ForEach(Array(shown.enumerated()), id: \.offset) { _, path in
                    RemoteImage(path: path, mode: .fill, maxSide: 180)
                        .frame(width: tileWidth, height: tileHeight)
                }
            }
        }
    }

    private var bottlePreview: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: 0x0B5870),
                    Color(hex: 0x1694AA),
                    Color(hex: 0x75D5DE)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(Color.white.opacity(0.13))
                .frame(width: 36, height: 36)
                .offset(x: 18, y: -15)
            Capsule()
                .fill(Color.white.opacity(0.16))
                .frame(width: 72, height: 16)
                .rotationEffect(.degrees(-8))
                .offset(y: 17)
            Image(systemName: "waterbottle.fill")
                .font(.system(
                    size: min(width, height) * 0.43,
                    weight: .semibold
                ))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
        }
        .frame(width: width, height: height)
    }

    private var searchFallback: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: 0x3B4651),
                    Color(hex: 0x7A8794)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "magnifyingglass")
                .font(.system(
                    size: min(width, height) * 0.40,
                    weight: .semibold
                ))
                .foregroundStyle(.white)
        }
        .frame(width: width, height: height)
    }

    private var routeFallback: some View {
        ZStack {
            shape.fill(item.tint)
            Image(systemName: item.symbol)
                .font(.system(
                    size: min(width, height) * item.glyphScale,
                    weight: .semibold
                ))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(.white)
        }
        .frame(width: width, height: height)
    }

    @ViewBuilder
    private var previewIndicator: some View {
        if item == .music && playing {
            HStack(spacing: 1.5) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(Color.white)
                        .frame(
                            width: 1.7,
                            height: index == 1 ? 10 : (index == 0 ? 6 : 5)
                        )
                }
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 2.5)
            .background(Color.black.opacity(0.46), in: Capsule())
            .padding(5)
        } else if showsBottleBadge, item == .bottle, bottleTotal > 0 {
            Text(UnreadBadgeText.value(bottleTotal))
                .font(.system(
                    size: max(9.5, min(width, height) * 0.19),
                    weight: .semibold
                ))
                .foregroundStyle(.white)
                .monospacedDigit()
                .padding(.horizontal, bottleTotal > 9 ? 4 : 0)
                .frame(
                    minWidth: 18,
                    minHeight: 18
                )
                .background(
                    Capsule().fill(ChatNotificationVisual.color)
                )
                .padding(4)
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
            .frame(
                maxWidth: .infinity,
                alignment: .topLeading
            )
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
    @Environment(\.deviceNavigationTab) private var deviceNavigationTab
    @StateObject private var festival = FestivalCenter.shared
    @ObservedObject private var musicPlayer = MusicPlayer.shared
    @ObservedObject private var musicLibrary = MusicLibrary.shared
    @ObservedObject private var mall = DDStore.shared
    @State private var scanPresented = false
    @State private var navigationPath = NavigationPath()
    @State private var musicRouteActive = false
    @State private var remotePreview: [StarWorldRoute: String] = [:]
    @State private var previewText: [StarWorldRoute: String] = [:]
    @State private var momentPreviewPager: PhotoPager.Item?
    @State private var bottleTotal = 0
    @State private var loadingPreviews = false
    @State private var landscapeWorldSplitRatio =
        StarWorldSystemView.storedLandscapeWorldSplitRatio()
    @State private var landscapeWorldDragging = false

    private static let landscapeWorldSplitRatioKey =
        "chris.world.landscapeSplitRatio.v1"

    private static func storedLandscapeWorldSplitRatio() -> CGFloat {
        let defaults = UserDefaults.standard
        guard defaults.object(
            forKey: landscapeWorldSplitRatioKey
        ) != nil else { return 0.5 }
        return clampedLandscapeWorldSplitRatio(
            CGFloat(defaults.double(
                forKey: landscapeWorldSplitRatioKey
            ))
        )
    }

    private static func clampedLandscapeWorldSplitRatio(
        _ value: CGFloat
    ) -> CGFloat {
        min(0.62, max(0.38, value))
    }

    private func setLandscapeWorldSplitRatio(
        _ value: CGFloat,
        persist: Bool
    ) {
        let next = Self.clampedLandscapeWorldSplitRatio(value)
        if abs(next - landscapeWorldSplitRatio) > 0.0005 {
            landscapeWorldSplitRatio = next
        }
        if persist {
            UserDefaults.standard.set(
                Double(next),
                forKey: Self.landscapeWorldSplitRatioKey
            )
        }
    }

    private var usesLandscapeRailBack: Bool {
        deviceNavigationTab != nil
            && DeviceAdaptiveCapabilities.isLandscapeRailReturnAvailable
    }

    private var worldIsDark: Bool {
        AppCanvas.isDark(
            appearance: app.appearance,
            scheme: scheme
        )
    }

    private var festivalOccasion: FestivalOccasion? {
        festival.current
    }

    private var worldCanvas: Color {
        if let occasion = festivalOccasion {
            return occasion.theme.canvas(dark: worldIsDark)
        }
        return worldIsDark
            ? Color(hex: 0x101012)
            : C.pageBg
    }

    private var worldBackdrop: some View {
        ZStack {
            worldCanvas
            if let occasion = festivalOccasion {
                FestivalAtmosphereBackdrop(
                    theme: occasion.theme,
                    mode: .conversation,
                    dark: worldIsDark
                )
                .opacity(
                    occasion.kind == .winter
                        ? (worldIsDark ? 0.48 : 0.60)
                        : (worldIsDark ? 0.66 : 0.76)
                )
            }
        }
    }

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
            GeometryReader { proxy in
                Group {
                    if proxy.size.width > proxy.size.height {
                        landscapeWorldContent
                    } else {
                        portraitWorldContent
                    }
                }
                .frame(
                    width: proxy.size.width,
                    height: proxy.size.height
                )
            }
            .overlay {
                if festivalOccasion?.kind == .winter {
                    FestivalSnowOverlay(
                        dark: worldIsDark,
                        count: 10
                    )
                    .ignoresSafeArea()
                }
            }
            .background(worldBackdrop.ignoresSafeArea())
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
            .fullScreenCover(item: $momentPreviewPager) { item in
                PhotoPager(
                    paths: item.paths,
                    startIndex: item.index,
                    showActions: true,
                    startsWithChromeVisible: true,
                    autoHideChrome: false
                ) {
                    momentPreviewPager = nil
                }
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
            .onReceive(
                NotificationCenter.default.publisher(
                    for: .chrisGameRecentChanged
                )
            ) { _ in
                refreshRecentGamePreview()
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

    private func openMiniMusicPlayer() {
        guard let track = musicPlayer.current else { return }
        MusicSheet.shared.open(track)
    }

    private var landscapeWorldRoutes: [StarWorldRoute] {
        contentRoutes + discoveryRoutes + serviceRoutes
    }

    /// 全屏统一使用原生 inset-grouped 列表，不额外覆盖系统分组间距。
    private var portraitWorldContent: some View {
        portraitWorldList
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
        .background(worldBackdrop.ignoresSafeArea())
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
        let showsPreview = item != .moments && hasWorldRowPreview(item)
        return HStack(spacing: 12) {
            StarWorldRouteIcon(
                symbol: item.symbol,
                tint: item.tint,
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
                if item == .music, !showsPreview {
                    Image(systemName: "waveform")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }

            if showsPreview {
                StarWorldRowPreview(
                    item: item,
                    paths: worldRowPreviewPaths(item),
                    bottleTotal: bottleTotal,
                    playing: item == .music && musicPlayer.playing
                )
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
        .frame(minHeight: 54)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item.title + "，" + previewSubtitle(item))
    }

    /// 横屏默认 50/50 分栏，可使用原生手势拖动并持久化左右比例。
    private var landscapeWorldContent: some View {
        GeometryReader { proxy in
            let available = max(1, proxy.size.width)
            let leftWidth = available
                * landscapeWorldSplitRatio
            let rightWidth = max(1, available - leftWidth)
            ZStack(alignment: .topLeading) {
                HStack(spacing: 0) {
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 10) {
                            worldSectionTitle(
                                Tr("动态"),
                                horizontalPadding: 0
                            )
                            landscapeMomentsCard
                        }
                        .padding(.leading, 18)
                        .padding(.trailing, 10)
                        .padding(.top, 8)
                        .padding(.bottom, max(22, L.safeBottom + 16))
                        .frame(
                            maxWidth: .infinity,
                            alignment: .topLeading
                        )
                    }
                    .frame(
                        width: leftWidth,
                        height: proxy.size.height
                    )

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 10) {
                            worldSectionTitle(
                                Tr("探索"),
                                horizontalPadding: 0
                            )
                            StarWorldGroupSurface {
                                VStack(spacing: 0) {
                                    ForEach(
                                        Array(
                                            landscapeWorldRoutes
                                                .enumerated()
                                        ),
                                        id: \.offset
                                    ) { index, item in
                                        worldRankedLink(
                                            item,
                                            rank: index + 1
                                        )
                                        if index + 1 < landscapeWorldRoutes.count {
                                            Rectangle()
                                                .fill(C.hairline)
                                                .frame(height: 0.5)
                                                .padding(.leading, 82)
                                                .accessibilityHidden(true)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.leading, 10)
                        .padding(.trailing, 18)
                        .padding(.top, 8)
                        .padding(.bottom, max(22, L.safeBottom + 16))
                        .frame(
                            maxWidth: .infinity,
                            alignment: .topLeading
                        )
                    }
                    .frame(
                        width: rightWidth,
                        height: proxy.size.height
                    )
                }
                .frame(
                    width: available,
                    height: proxy.size.height,
                    alignment: .topLeading
                )
                .clipped()

                landscapeWorldDivider(
                    at: leftWidth,
                    width: available,
                    height: proxy.size.height
                )
            }
            .coordinateSpace(name: "world-landscape-split")
        }
        .background(worldBackdrop.ignoresSafeArea())
        .ignoresSafeArea(edges: .trailing)
    }

    private func landscapeWorldDivider(
        at x: CGFloat,
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        ZStack {
            Rectangle()
                .fill(C.hairline.opacity(0.72))
                .frame(width: 0.5)
                .allowsHitTesting(false)

            NativeMediaGlassSurface(
                shape: AnyShape(Capsule(style: .continuous)),
                interactive: true,
                showsEdge: true,
                clear: true,
                liquid: true
            )
            .frame(width: 10, height: 44)
            .overlay {
                ZStack {
                    Capsule(style: .continuous)
                        .stroke(
                            Color.white.opacity(
                                scheme == .dark ? 0.16 : 0.62
                            ),
                            lineWidth: 0.55
                        )
                    Capsule(style: .continuous)
                        .fill(
                            Color.primary.opacity(
                                scheme == .dark ? 0.34 : 0.22
                            )
                        )
                        .frame(width: 1.5, height: 14)
                }
            }
            .shadow(
                color: Color.black.opacity(
                    scheme == .dark ? 0.24 : 0.10
                ),
                radius: 7,
                y: 3
            )
            .scaleEffect(landscapeWorldDragging ? 1.08 : 1)
            .animation(
                .interactiveSpring(
                    response: 0.24,
                    dampingFraction: 0.74,
                    blendDuration: 0.03
                ),
                value: landscapeWorldDragging
            )
            .allowsHitTesting(false)

            Color.clear
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(
                        minimumDistance: 1,
                        coordinateSpace: .named(
                            "world-landscape-split"
                        )
                    )
                    .onChanged { value in
                        guard width > 1 else { return }
                        if !landscapeWorldDragging {
                            landscapeWorldDragging = true
                            UIImpactFeedbackGenerator(style: .soft)
                                .impactOccurred(intensity: 0.42)
                        }
                        setLandscapeWorldSplitRatio(
                            value.location.x / width,
                            persist: false
                        )
                    }
                    .onEnded { value in
                        guard width > 1 else { return }
                        landscapeWorldDragging = false
                        SystemHaptics.selection()
                        setLandscapeWorldSplitRatio(
                            value.location.x / width,
                            persist: true
                        )
                    }
                )
        }
        .frame(width: 28, height: max(1, height))
        .position(x: x, y: height / 2)
        .zIndex(30)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Tr("调整世界页横屏左右分栏"))
        .accessibilityValue(
            "\(Int((landscapeWorldSplitRatio * 100).rounded()))%"
        )
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                setLandscapeWorldSplitRatio(
                    landscapeWorldSplitRatio + 0.04,
                    persist: true
                )
            case .decrement:
                setLandscapeWorldSplitRatio(
                    landscapeWorldSplitRatio - 0.04,
                    persist: true
                )
            @unknown default:
                break
            }
        }
    }

    private var landscapeMomentsCard: some View {
        let cardHeight = min(220, max(148, L.height * 0.44))
        return StarWorldGroupSurface {
            NavigationLink(value: StarWorldRoute.moments) {
                ZStack(alignment: .bottomLeading) {
                    if currentMomentPreviewImage.isEmpty {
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
                            path: currentMomentPreviewImage,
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
                                        .semibold,
                                        relativeTo: .caption2
                                    ))
                                    .foregroundStyle(.white)
                                    .monospacedDigit()
                                    .padding(.horizontal, app.moments.count > 9 ? 5.5 : 0)
                                    .frame(
                                        minWidth: ChatBadgeMetrics.minSide,
                                        minHeight: ChatBadgeMetrics.minSide
                                    )
                                    .background(
                                        Capsule().fill(ChatNotificationVisual.gradient)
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
            .overlay(alignment: .topLeading) {
                if !currentMomentPreviewImage.isEmpty {
                    Button {
                        openMomentPhotoPreview()
                    } label: {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                            .background(
                                Color.black.opacity(0.34),
                                in: Circle()
                            )
                            .overlay {
                                Circle()
                                    .stroke(
                                        Color.white.opacity(0.24),
                                        lineWidth: 0.6
                                    )
                            }
                    }
                    .buttonStyle(XDesignPressStyle(scale: 0.92))
                    .padding(10)
                    .accessibilityLabel(Tr("预览主图"))
                }
            }
            .accessibilityLabel(Tr("打开生活圈"))
        }
    }

    private func worldRankedLink(
        _ item: StarWorldRoute,
        rank: Int
    ) -> some View {
        Group {
            if item == .music {
                NavigationLink {
                    ListenView()
                        .environmentObject(app)
                } label: {
                    worldRankedRow(item, rank: rank)
                }
            } else {
                NavigationLink(value: item) {
                    worldRankedRow(item, rank: rank)
                }
            }
        }
        .buttonStyle(XDesignPressStyle(scale: 0.985))
    }

    private func worldRankedRow(
        _ item: StarWorldRoute,
        rank: Int
    ) -> some View {
        let badgeText: String? = {
            if item == .bottle, bottleTotal > 0 {
                return UnreadBadgeText.value(bottleTotal)
            }
            if item == .moments, !app.moments.isEmpty {
                return UnreadBadgeText.value(app.moments.count)
            }
            return nil
        }()
        return HStack(spacing: 11) {
            Text(String(format: "%02d", rank))
                .font(.system(
                    size: 12.5,
                    weight: .semibold,
                    design: .monospaced
                ))
                .foregroundStyle(C.subLabel)
                .frame(width: 22, alignment: .leading)

            StarWorldRowPreview(
                item: item,
                paths: worldRowPreviewPaths(item),
                bottleTotal: bottleTotal,
                playing: item == .music && musicPlayer.playing,
                width: 44,
                height: 44,
                cornerRadius: 11,
                showsBottleBadge: false
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(systemTextFont(
                        15.5,
                        .semibold,
                        relativeTo: .body
                    ))
                    .foregroundStyle(C.label)
                    .lineLimit(1)
                Text(previewSubtitle(item))
                    .font(systemTextFont(
                        12.5,
                        .regular,
                        relativeTo: .footnote
                    ))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            if let badgeText {
                Text(badgeText)
                    .font(systemTextFont(
                        11.5,
                        .semibold,
                        relativeTo: .caption1
                    ))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                    .padding(
                        .horizontal,
                        badgeText.count > 1 ? 6 : 0
                    )
                    .frame(
                        minWidth: ChatBadgeMetrics.minSide,
                        minHeight: ChatBadgeMetrics.minSide
                    )
                    .background(
                        Capsule().fill(
                            ChatNotificationVisual.gradient
                        )
                    )
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(C.subLabel.opacity(0.72))
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 60)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(rank)，\(item.title)，\(previewSubtitle(item))"
        )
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
                    StarWorldMomentPreviewMosaic(
                        paths: latestMomentPreviews
                    ) { index in
                        openMomentPhotoPreview(startIndex: index)
                    }
                    .padding(.trailing, 4)
                }

                if app.moments.count > 0 {
                    Text(UnreadBadgeText.value(app.moments.count))
                        .font(systemTextFont(
                            10.5,
                            .semibold,
                            relativeTo: .caption2
                        ))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                        .padding(
                            .horizontal,
                            app.moments.count > 9 ? 5 : 0
                        )
                        .frame(
                            minWidth: ChatBadgeMetrics.minSide,
                            minHeight: ChatBadgeMetrics.minSide
                        )
                        .background(
                            Capsule().fill(ChatNotificationVisual.gradient)
                        )
                }
            }
            .padding(.vertical, 6)
            .frame(minHeight: 76)
            .contentShape(Rectangle())
        }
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
        if !currentMomentPreviewImage.isEmpty {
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
            return currentMomentPreviewImage
        case .channels:
            let live = latestVideoImage
            return live.isEmpty
                ? (remotePreview[.channels] ?? "")
                : live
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

    private func hasWorldRowPreview(_ item: StarWorldRoute) -> Bool {
        item == .bottle
            || item == .search
            || !worldRowPreviewPaths(item).isEmpty
    }

    private func worldRowPreviewPaths(
        _ item: StarWorldRoute
    ) -> [String] {
        if item == .search {
            var result: [String] = []
            var seen = Set<String>()
            let candidates: [StarWorldRoute] = [
                .search, .moments, .channels, .live, .news,
                .look, .music, .games, .miniApps, .shop, .nearby
            ]
            for route in candidates {
                guard let path = remotePreview[route], !path.isEmpty,
                      seen.insert(path).inserted else { continue }
                result.append(path)
                if result.count == 4 { break }
            }
            return result
        }
        let path = previewPath(item)
        return path.isEmpty ? [] : [path]
    }

    private var latestMomentImage: String {
        for moment in app.moments.prefix(24) {
            if let image = moment.images?.first, !image.isEmpty {
                return image
            }
            if let cover = moment.videoCover, !cover.isEmpty {
                return cover
            }
        }
        return ""
    }

    private var currentMomentPreviewImage: String {
        let live = latestMomentImage
        return live.isEmpty ? (remotePreview[.moments] ?? "") : live
    }

    private var latestMomentPreviews: [String] {
        var result: [String] = []
        var seen = Set<String>()
        for moment in app.moments.prefix(24) {
            for image in moment.images ?? [] where !image.isEmpty {
                if seen.insert(image).inserted {
                    result.append(image)
                }
                if result.count == StarWorldMomentPreviewMetrics.limit {
                    return result
                }
            }
            if let cover = moment.videoCover,
               !cover.isEmpty,
               seen.insert(cover).inserted {
                result.append(cover)
            }
            if result.count == StarWorldMomentPreviewMetrics.limit { break }
        }
        if result.count < StarWorldMomentPreviewMetrics.limit,
           let fallback = remotePreview[.moments],
           !fallback.isEmpty,
           seen.insert(fallback).inserted {
            result.append(fallback)
        }
        return result
    }

    private func openMomentPhotoPreview(startIndex: Int = 0) {
        let previews = latestMomentPreviews
        let fallback = currentMomentPreviewImage
        let paths = previews.isEmpty && !fallback.isEmpty
            ? [fallback]
            : previews
        guard !paths.isEmpty else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        momentPreviewPager = PhotoPager.Item(
            paths: paths,
            index: min(max(0, startIndex), paths.count - 1)
        )
    }

    private var latestVideoImage: String {
        for moment in app.moments.prefix(24)
        where !(moment.video ?? "").isEmpty {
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

        let momentImage = currentMomentPreviewImage
        if !momentImage.isEmpty {
            next[.moments] = momentImage
        }
        let videoImage = latestVideoImage
        if !videoImage.isEmpty {
            next[.channels] = videoImage
        }
        applyPreferredGamePreview(
            from: apps + API.shared.cachedMiniApps(kind: "game"),
            to: &next,
            text: &nextText
        )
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

        var next = remotePreview
        var nextText = previewText
        let momentImage = currentMomentPreviewImage
        if !momentImage.isEmpty {
            next[.moments] = momentImage
        }
        let localVideoImage = latestVideoImage
        let lookVideo = look?.videos?.first(where: {
            !($0.cover ?? "").isEmpty
        }) ?? look?.hot?.first(where: {
            !($0.cover ?? "").isEmpty
        })
        if !localVideoImage.isEmpty {
            next[.channels] = localVideoImage
        } else if let cover = lookVideo?.cover, !cover.isEmpty {
            next[.channels] = cover
        }
        if let title = lookVideo?.title, !title.isEmpty {
            nextText[.channels] = title
        }
        if let article = look?.articles?.first(where: {
            !($0.cover ?? "").isEmpty
        }) ?? look?.friendArticles?.first(where: {
            !($0.cover ?? "").isEmpty
        }) {
            next[.look] = article.cover
            nextText[.look] = article.title
        } else if let cover = lookVideo?.cover, !cover.isEmpty {
            next[.look] = cover
            nextText[.look] = lookVideo?.title ?? Tr("值得阅读")
        }
        if let postImage = look?.moments?.first(where: {
            !($0.images ?? []).isEmpty
        })?.images?.first, next[.moments] == nil {
            next[.moments] = postImage
        }

        if let room = liveRooms.first(where: {
            !($0.cover ?? "").isEmpty
        }) {
            next[.live] = room.cover
            nextText[.live] = room.title ?? room.hostName
        }
        applyPreferredGamePreview(
            from: apps + API.shared.cachedMiniApps(kind: "game"),
            to: &next,
            text: &nextText
        )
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
            nextText[.nearby] = person.distanceText.isEmpty
                ? person.name
                : person.name + " · " + person.distanceText
        }
        if let product = mall.products.first(where: {
            !($0.img ?? "").isEmpty
        }), let image = product.img {
            next[.shop] = image
            nextText[.shop] = product.title
        } else if let banner = mall.banners.first {
            next[.shop] = banner
        }

        bottleTotal = bottles
        if bottles > 0 {
            nextText[.bottle] = bottles > 99
                ? Tr("99+ 个星愿瓶正在漂流")
                : (bottles == 1 ? Tr("1 个星愿瓶正在漂流")
                   : "\(bottles) " + Tr("个星愿瓶正在漂流"))
        } else {
            nextText[.bottle] = ""
        }
        remotePreview = next
        previewText = nextText
    }

    private func preferredGamePreview(from apps: [MiniApp]) -> MiniApp? {
        let games = apps.filter(\.isGame)
        guard !games.isEmpty else { return nil }
        for id in GameRecentStore.ids {
            if let recent = games.first(where: { $0.id == id }) {
                return recent
            }
        }
        return games.first(where: {
            !gamePreviewReference($0).isEmpty
        }) ?? games.first
    }

    private func gamePreviewReference(_ game: MiniApp) -> String {
        let cover = (game.cover ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !cover.isEmpty { return cover }
        let icon = (game.icon ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !icon.isEmpty else { return "" }
        if icon.hasPrefix("http://") || icon.hasPrefix("https://")
            || icon.hasPrefix("data:") || icon.hasPrefix("/")
            || icon.contains("/uploads/")
            || (icon.contains(".") && !icon.contains(" ")) {
            return icon
        }
        return ""
    }

    private func applyPreferredGamePreview(
        from apps: [MiniApp],
        to next: inout [StarWorldRoute: String],
        text nextText: inout [StarWorldRoute: String]
    ) {
        guard let game = preferredGamePreview(from: apps) else { return }
        let reference = gamePreviewReference(game)
        if reference.isEmpty {
            next.removeValue(forKey: .games)
        } else {
            next[.games] = reference
        }
        nextText[.games] = game.name
    }

    private func refreshRecentGamePreview() {
        let cached = API.shared.cachedMiniApps(kind: "game")
            + API.shared.cachedMiniApps()
        guard !cached.isEmpty else { return }
        var next = remotePreview
        var nextText = previewText
        applyPreferredGamePreview(
            from: cached,
            to: &next,
            text: &nextText
        )
        remotePreview = next
        previewText = nextText
    }

    @ViewBuilder
    private func destination(_ route: StarWorldRoute) -> some View {
        switch route {
        case .moments: MomentsView()
        case .channels:
            ChannelsView(
                onBack: closeWorldRoute,
                hidesLandscapeBack: usesLandscapeRailBack
            )
            .deviceLandscapeBackDock(
                tab: deviceNavigationTab,
                enabled: usesLandscapeRailBack,
                action: { closeWorldRoute() }
            )
        case .live: LiveListView()
        case .games: GamesPageView()
        case .music:
            ListenView(
                onLeave: closeWorldMusicRoute,
                hidesLandscapeBackButton: usesLandscapeRailBack
            )
            .deviceLandscapeBackDock(
                tab: deviceNavigationTab,
                enabled: usesLandscapeRailBack,
                action: { closeWorldMusicRoute() }
            )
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

    private func closeWorldRoute() {
        if !navigationPath.isEmpty {
            navigationPath.removeLast()
        }
    }

    private func closeWorldMusicRoute() {
        MusicSheet.shared.close()
        closeWorldRoute()
    }
}
