import SwiftUI
import WebKit
import AVFoundation

struct GameTableSeat: Decodable {
    var id: String?
    var name: String?
    var avatar: String?
    var mine: Bool?
}

struct GameTable: Decodable, Identifiable {
    var code: String
    var id: String { code }
    var game: String?
    var host: String?
    var started: Bool?
    var seated: Int?
    var seats: [GameTableSeat?]?

    var seatNames: [String?] { (seats ?? []).map { $0?.name } }
}

extension Notification.Name {
    static let chrisGameRecentChanged = Notification.Name(
        "chris.games.recentChanged"
    )
}

enum GameRecentStore {
    static let key = "chris.games.recent"

    static var ids: [String] {
        UserDefaults.standard.stringArray(forKey: key) ?? []
    }

    static func record(_ id: String) {
        var next = ids.filter { $0 != id }
        next.insert(id, at: 0)
        UserDefaults.standard.set(Array(next.prefix(8)), forKey: key)
        NotificationCenter.default.post(
            name: .chrisGameRecentChanged,
            object: id
        )
    }
}

func miniAppSharePayload(_ g: MiniApp) -> String {
    var d: [String: Any] = ["id": g.id, "name": g.name, "kind": g.kind ?? "game", "url": g.url]
    if let v = g.desc, !v.isEmpty { d["desc"] = v }
    if let v = g.icon, !v.isEmpty { d["icon"] = v }
    if let v = g.cover, !v.isEmpty { d["cover"] = v }
    if let v = g.action, !v.isEmpty { d["action"] = v }
    guard let data = try? JSONSerialization.data(withJSONObject: d),
          let s = String(data: data, encoding: .utf8) else { return "" }
    return s
}

struct GamesPageView: View {

    static func stableKey(_ s: String) -> String {
        var h: UInt64 = 5381
        for b in s.utf8 { h = (h &* 33) &+ UInt64(b) }
        return String(h, radix: 16)
    }

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @Environment(\.deviceNavigationTab) private var deviceNavigationTab
    @State private var games: [MiniApp] = API.shared.cachedMiniApps(kind: "game")
    @State private var shareApp: MiniApp?

    @State private var iconPickFor = ""
    @State private var showIconPick = false

    @State private var bannerIndex = 0

    @State private var detail: MiniApp?
    @State private var showDetail = false
    @State private var playingGame: MiniApp?
    @State private var previewGame: MiniApp?

    @State private var showRankBoard = false

    private let tick = Timer.publish(every: 4, on: .main, in: .common).autoconnect()

    private let recentKey = GameRecentStore.key
    @State private var recentIds: [String] = []

    private var pageBg: Color { C.pageBg }
    private var cardBg: Color { C.cardBg }
    private var ink: Color { C.label }
    private var subInk: Color { C.subLabel }
    private var usesLandscapeRailBack: Bool {
        deviceNavigationTab != nil
            && DeviceAdaptiveCapabilities.isLandscapeRailReturnAvailable
    }
    private var topBarHeight: CGFloat { L.navH + 18 }

    @State private var loading = API.shared.cachedMiniApps(kind: "game").isEmpty
    @State private var isVisible = false
    @State private var isInteracting = false
    @State private var lastInteraction = Date.distantPast

    @State private var showAdmin = false

    var body: some View {
        GeometryReader { proxy in
            let landscape = proxy.size.width > proxy.size.height
            ZStack(alignment: .top) {
                gameWorldBackdrop
                if landscape {
                    landscapeGameContent
                } else {
                    portraitGameContent
                }
                topBar
            }
        }
        .background(pageBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()
        .swipeBack { dismiss() }
        .deviceLandscapeBackDock(
            tab: deviceNavigationTab,
            enabled: usesLandscapeRailBack,
            action: { dismiss() }
        )

        .sheet(isPresented: $showIconPick) {
            PhotoPicker { img in
                let id = iconPickFor
                Task {
                    if let url = try? await API.shared.upload(image: img) {
                        try? await API.shared.manageSetIcon(kind: "miniapp", id: id, cover: url)
                        games = await API.shared.miniApps(kind: "game")
                    }
                }
            }
        }

        .sheet(item: $shareApp) { g in
            ForwardPickerView(items: [ForwardItem(kind: "miniapp", content: miniAppSharePayload(g))]) { shareApp = nil }
                .environmentObject(app)
        }
        .sheet(isPresented: $showAdmin) {
            GamesPageAdminSheet(games: list).environmentObject(app)
        }
        .task {

            recentIds = UserDefaults.standard.stringArray(forKey: recentKey) ?? []
            await loadGames()
        }
        .onChange(of: games.count) { _ in bannerIndex = 0 }
        .onReceive(tick) { _ in
            let n = bannerGames.count
            guard n > 1,
                  isVisible,
                  scenePhase == .active,
                  !isInteracting,
                  Date().timeIntervalSince(lastInteraction) > 1.2 else { return }
            withAnimation(.easeInOut(duration: 0.4)) { bannerIndex = (bannerIndex + 1) % n }
        }
        .onAppear {
            isVisible = true
            GameRuntimeWarmup.warm()
        }
        .onChange(of: scenePhase) { phase in
            guard phase == .active,
                  list.isEmpty,
                  !loading else { return }
            Task { await loadGames() }
        }
        .onDisappear { isVisible = false }
        .navigationDestination(isPresented: $showDetail) {
            if let g = detail {
                GameDetailView(game: g) { pick in
                    recordPlayed(pick)
                    Task { @MainActor in
                        await Task.yield()
                        playingGame = pick
                    }
                }
            }
        }
        .navigationDestination(isPresented: $showRankBoard) {
            GameRankBoardView(games: list)
        }
        .fullScreenCover(item: $playingGame) { game in
            GameWebPage(game: game)
                .environmentObject(app)
        }
        .fullScreenCover(item: $previewGame) { game in
            GameWebPage(game: game, previewMode: true) { pick in
                previewGame = nil
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 240_000_000)
                    play(pick)
                }
            }
            .environmentObject(app)
        }
    }

    private var portraitGameContent: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                if !bannerGames.isEmpty {
                    banner
                }
                if !recentGames.isEmpty {
                    recentRow
                }
                if !list.isEmpty {
                    rankEntry
                }
                if stressMode {
                    stressPosterGrid
                } else if !list.isEmpty {
                    hallDirectoryHeader
                    ForEach(
                        Array(groups.enumerated()),
                        id: \.offset
                    ) { index, group in
                        gameWorldShelf(
                            index: index + 1,
                            title: group.0,
                            games: group.1
                        )
                        .padding(.top, 18)
                    }
                }
                gameStatusContent
                Color.clear.frame(
                    height: max(34, L.safeBottom + 20)
                )
            }
        }
        .scrollIndicators(.hidden)
        .simultaneousGesture(gameInteractionGesture)
    }

    private var landscapeGameContent: some View {
        HStack(spacing: 0) {
            ScrollView {
                LazyVStack(spacing: 0) {
                    if !bannerGames.isEmpty {
                        banner
                    }
                    if !recentGames.isEmpty {
                        recentRow
                    }
                    if !list.isEmpty {
                        rankEntry
                    }
                    Color.clear.frame(
                        height: max(30, L.safeBottom + 18)
                    )
                }
            }
            .scrollIndicators(.hidden)
            .simultaneousGesture(gameInteractionGesture)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            ScrollView {
                LazyVStack(spacing: 0) {
                    if stressMode {
                        stressPosterGrid
                    } else if !list.isEmpty {
                        hallDirectoryHeader
                        ForEach(
                            Array(groups.enumerated()),
                            id: \.offset
                        ) { index, group in
                            gameWorldShelf(
                                index: index + 1,
                                title: group.0,
                                games: group.1
                            )
                            .padding(.top, 18)
                        }
                    }
                    gameStatusContent
                    Color.clear.frame(
                        height: max(30, L.safeBottom + 18)
                    )
                }
                .padding(.top, topBarHeight)
            }
            .scrollIndicators(.hidden)
            .simultaneousGesture(gameInteractionGesture)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .overlay {
            Rectangle()
                .fill(C.hairline.opacity(0.72))
                .frame(width: 0.5)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var gameStatusContent: some View {
        if loading && list.isEmpty {
            HStack(spacing: 10) {
                ProgressView().tint(subInk)
                Text(Tr("正在加载…"))
                    .font(pf(14))
                    .foregroundColor(subInk)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 30)
        } else if list.isEmpty {
            Button {
                Task { await loadGames() }
            } label: {
                Label(
                    Tr("游戏暂时没准备好，点一下再试"),
                    systemImage: "arrow.clockwise"
                )
                .font(pf(14, .medium))
                .foregroundColor(subInk)
                .padding(.horizontal, 15)
                .frame(height: 40)
                .background(cardBg, in: Capsule())
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)
            .padding(.top, 30)
        }
    }

    private var gameInteractionGesture: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { _ in isInteracting = true }
            .onEnded { _ in
                isInteracting = false
                lastInteraction = Date()
            }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            if !usesLandscapeRailBack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(ink)
                        .frame(width: 40, height: 40)
                        .background {
                            NativeMediaGlassSurface(
                                shape: AnyShape(Circle()),
                                interactive: true,
                                showsEdge: true
                            )
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("返回"))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(Tr("游戏"))
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(ink)
                Text(list.isEmpty
                     ? Tr("正在载入精选游戏")
                     : (stressMode
                        ? "\(Tr("压力夹")) · \(displayedGameCount) " + Tr("款游戏")
                        : Tr("精选推荐") + " · \(displayedGameCount) " + Tr("款游戏")))
                    .font(.subheadline)
                    .foregroundStyle(subInk)
            }

            Spacer(minLength: 0)

            if app.me?.ops == true {
                Button { showAdmin = true } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(ink)
                        .frame(width: 40, height: 40)
                        .background {
                            NativeMediaGlassSurface(
                                shape: AnyShape(Circle()),
                                interactive: true,
                                showsEdge: true
                            )
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("游戏管理"))
            }
        }
        .padding(.horizontal, 16)
        .frame(height: topBarHeight)
        .background {
            LinearGradient(
                stops: [
                    .init(color: pageBg.opacity(0.97), location: 0),
                    .init(color: pageBg.opacity(0.86), location: 0.72),
                    .init(color: pageBg.opacity(0.0), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .top)
        }
    }

    @MainActor
    private func loadGames() async {
        if GameStressFixture.isActive {
            games = GameStressFixture.preview
            loading = false
            return
        }
        loading = true
        var fresh = await API.shared.miniApps(kind: "game")
        if fresh.isEmpty {
            await API.shared.loadEndpointList()
            fresh = await API.shared.miniApps(kind: "game")
        }
        if !fresh.isEmpty || games.isEmpty {
            games = fresh
        }
        loading = false
    }

    private var list: [MiniApp] { games }

    private var stressMode: Bool { GameStressFixture.isActive }

    private var displayedGameCount: Int {
        stressMode ? GameStressFixture.count : list.count
    }

    private var bannerGames: [MiniApp] {

        let picked = UIConfig.text("gamesBannerIds", "")
            .split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if !picked.isEmpty {
            let mapped = picked.compactMap { id in list.first { $0.id == id } }
            if !mapped.isEmpty { return Array(mapped.prefix(8)) }
        }
        let withCover = list.filter { ($0.cover?.isEmpty == false) }
        if withCover.count >= 2 { return Array(withCover.prefix(5)) }
        return Array(list.prefix(3))
    }

    private var activeHero: MiniApp? {
        guard !bannerGames.isEmpty else { return nil }
        return bannerGames[max(0, min(bannerIndex, bannerGames.count - 1))]
    }

    private var gameWorldBackdrop: some View {
        ZStack {
            wallpaperBg
            LinearGradient(
                colors: [
                    Color.white.opacity(scheme == .dark ? 0.035 : 0.26),
                    Color.clear,
                    pageBg.opacity(0.90)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [
                    Color.white.opacity(scheme == .dark ? 0.045 : 0.34),
                    Color.clear
                ],
                center: UnitPoint(x: 0.14, y: 0.02),
                startRadius: 2,
                endRadius: 380
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    @ViewBuilder private var wallpaperBg: some View {
        let wp = UIConfig.text("gamesWallpaper", "").trimmingCharacters(in: .whitespaces)
        ZStack {
            pageBg
            if !wp.isEmpty {
                RemoteImage(path: wp, mode: .fill, maxSide: 1000)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .opacity(scheme == .dark ? 0.18 : 0.08)
            }
        }
        .ignoresSafeArea()
    }

    private var banner: some View {
        let items = bannerGames
        return VStack(spacing: 12) {
            TabView(selection: $bannerIndex) {
                ForEach(Array(items.enumerated()), id: \.element.id) { i, g in
                    Button { openDetail(g) } label: { bannerCard(g) }
                        .buttonStyle(.plain)
                        .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 300)

            if items.count > 1 {
                HStack(spacing: 6) {
                    ForEach(0..<items.count, id: \.self) { i in
                        Capsule()
                            .fill(i == min(bannerIndex, items.count - 1)
                                  ? ink
                                  : subInk.opacity(0.28))
                            .frame(
                                width: i == min(bannerIndex, items.count - 1)
                                    ? 20 : 6,
                                height: 6
                            )
                    }
                }
                .frame(maxWidth: .infinity)
                .animation(.easeInOut(duration: 0.24), value: bannerIndex)
            }
        }
        .padding(.top, topBarHeight + 8)
        .padding(.bottom, 2)
    }

    private func bannerCard(_ g: MiniApp) -> some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(
                colors: [
                    Color.dyn(0xE8ECF5, 0x242733),
                    Color.dyn(0xD4DBE9, 0x11131A)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            if let cv = g.cover, !cv.isEmpty {
                RemoteImage(path: cv, mode: .fill, maxSide: 1200)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
            } else {
                ZStack {
                    RadialGradient(
                        colors: [
                            Color.white.opacity(scheme == .dark ? 0.12 : 0.62),
                            Color.clear
                        ],
                        center: .topLeading,
                        startRadius: 2,
                        endRadius: 280
                    )
                    appleGameArtwork(g, side: 132, radius: 30)
                }
            }

            // Static top light and specular edge keep artwork rich and legible
            // without adding animated blur or per-frame work.
            LinearGradient(
                colors: [
                    Color.white.opacity(scheme == .dark ? 0.15 : 0.24),
                    Color.clear,
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .allowsHitTesting(false)
            RadialGradient(
                colors: [
                    Color.white.opacity(scheme == .dark ? 0.13 : 0.22),
                    Color.clear
                ],
                center: .topLeading,
                startRadius: 0,
                endRadius: 260
            )
            .allowsHitTesting(false)

            LinearGradient(
                colors: [
                    Color.clear,
                    Color.black.opacity(0.06),
                    Color.black.opacity(0.86)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 9) {
                Text(g.groupText.isEmpty ? Tr("精选游戏") : g.groupText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.82))
                    .lineLimit(1)
                Text(g.name)
                    .font(.system(size: 29, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                Text(gameIntro(g))
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.82))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 7) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 10, weight: .bold))
                    Text(g.actionText.isEmpty ? Tr("开始游戏") : g.actionText)
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(Color.black)
                .padding(.horizontal, 16)
                .frame(height: 38)
                .background(Color.white, in: Capsule())
                .overlay {
                    Capsule().stroke(
                        Color.black.opacity(0.08),
                        lineWidth: 0.5
                    )
                }
                .shadow(color: Color.black.opacity(0.16), radius: 8, y: 3)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 22)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 300)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(scheme == .dark ? 0.38 : 0.66),
                            Color.white.opacity(0.14),
                            Color.white.opacity(0.06)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.85
                )
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.36 : 0.18),
            radius: 24,
            y: 12
        )
        .padding(.horizontal, 16)
        .overlay(alignment: .topLeading) {
            HStack(spacing: 5) {
                Image(systemName: "sparkles")
                    .font(.system(size: 10, weight: .semibold))
                Text(Tr("编辑精选"))
                    .font(.system(size: 11.5, weight: .semibold))
            }
                .foregroundStyle(.white)
                .padding(.horizontal, 11)
                .frame(height: 28)
                .background {
                    ZStack {
                        Capsule().fill(Color.black.opacity(0.26))
                        NativeMediaGlassSurface(
                            shape: AnyShape(Capsule(style: .continuous)),
                            interactive: false,
                            showsEdge: true
                        )
                    }
                }
                .padding(.horizontal, 31)
                .padding(.top, 15)
        }
        .accessibilityLabel(
            g.name + "，" + gameIntro(g)
        )
    }

    private var recentGames: [MiniApp] {
        recentIds.compactMap { id in list.first { $0.id == id } }
    }

    private var recentRow: some View {
        VStack(alignment: .leading, spacing: 12) {
            appleSectionHeader(
                title: Tr("继续游玩"),
                subtitle: Tr("最近打开过 · 点按继续，长按试玩")
            )
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(Array(recentGames.prefix(12))) { g in
                        Button { play(g) } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                ZStack(alignment: .bottomTrailing) {
                                    appleGameArtwork(
                                        g,
                                        side: 112,
                                        radius: 24
                                    )
                                    Image(systemName: "play.fill")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(.white)
                                        .frame(width: 28, height: 28)
                                        .background(
                                            Color.black.opacity(0.56),
                                            in: Circle()
                                        )
                                        .overlay {
                                            Circle().stroke(
                                                Color.white.opacity(0.28),
                                                lineWidth: 0.5
                                            )
                                        }
                                        .padding(8)
                                }
                                Text(g.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(ink)
                                    .lineLimit(1)
                                Text(recentIntro(g))
                                    .font(.caption)
                                    .foregroundStyle(subInk)
                                    .lineLimit(1)
                            }
                            .frame(width: 112, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .simultaneousGesture(
                            LongPressGesture(minimumDuration: 0.32)
                                .onEnded { _ in
                                    SystemHaptics.selection()
                                    previewGame = g
                                }
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            }
        }
        .padding(.top, 26)
    }

    private func recordPlayed(_ g: MiniApp) {
        GameRecentStore.record(g.id)
        recentIds = GameRecentStore.ids
    }

    private func openDetail(_ g: MiniApp) {
        detail = g
        showDetail = true
    }

    private func play(_ g: MiniApp) {
        recordPlayed(g)
        playingGame = g
    }

    private var rankEntry: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(Tr("排行榜"))
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(ink)
                    Text(Tr("本周热门 · 看看好友的最高分"))
                        .font(.system(size: 13))
                        .foregroundStyle(subInk)
                }
                Spacer(minLength: 0)
                Button {
                    showRankBoard = true
                } label: {
                    HStack(spacing: 3) {
                        Text(Tr("查看全部"))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(subInk)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 12) {
                    ForEach(
                        Array(list.prefix(6).enumerated()),
                        id: \.element.id
                    ) { index, game in
                        appleRankCard(game, rank: index + 1)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            }
        }
        .padding(.top, 26)
    }

    private var groups: [(String, [MiniApp])] {
        var order: [String] = []
        var map: [String: [MiniApp]] = [:]
        for g in list {
            let k = g.groupText
            if map[k] == nil { map[k] = []; order.append(k) }
            map[k]?.append(g)
        }
        return order.map { ($0, map[$0] ?? []) }
    }

    private var hallDirectoryHeader: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Tr("探索游戏"))
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(ink)
                Text(Tr("按分类浏览 · 点按查看介绍，长按可先试玩"))
                    .font(.system(size: 13))
                    .foregroundStyle(subInk)
            }
            Spacer(minLength: 0)
            Text("\(displayedGameCount) " + Tr("款"))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(subInk)
        }
        .padding(.horizontal, 16)
        .padding(.top, 28)
    }

    private func gameWorldShelf(index: Int,
                                title: String,
                                games: [MiniApp]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            appleSectionHeader(
                title: title.isEmpty ? Tr("精选游戏") : title,
                subtitle: shelfIntro(title: title, games: games)
            )
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(games) { game in
                        appleGameTile(game)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            }
        }
        .padding(.top, 24)
    }

    private func appleSectionHeader(
        title: String,
        subtitle: String? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(ink)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(subInk)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
    }

    private func recentIntro(_ game: MiniApp) -> String {
        let text = (game.desc ?? "").trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        return text.isEmpty ? Tr("继续上次进度") : text
    }

    private func gameIntro(_ game: MiniApp) -> String {
        let text = (game.desc ?? "").trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        if !text.isEmpty { return text }
        let group = game.groupText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        return group.isEmpty
            ? Tr("轻点查看游戏介绍")
            : group + " · " + Tr("轻点查看游戏介绍")
    }

    private func shelfIntro(title: String, games: [MiniApp]) -> String {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.isEmpty {
            return Tr("为你挑选的 \(games.count) 款游戏 · 点按看介绍，长按直接试玩")
        }
        return Tr("\(games.count) 款\(clean)精选 · 点按看介绍，长按直接试玩")
    }

    @ViewBuilder
    private func appleGameArtwork(
        _ game: MiniApp,
        side: CGFloat,
        radius: CGFloat
    ) -> some View {
        ZStack {
            if let cover = game.cover?.trimmingCharacters(
                in: .whitespacesAndNewlines
            ), !cover.isEmpty {
                RemoteImage(
                    path: cover,
                    mode: .fill,
                    maxSide: max(240, side * 3)
                )
                .frame(width: side, height: side)
                .clipped()
            } else {
                LinearGradient(
                    colors: [
                        Color.dyn(0xEEF0F6, 0x2A2D37),
                        Color.dyn(0xDCE2ED, 0x171A21)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                RadialGradient(
                    colors: [
                        Color.white.opacity(scheme == .dark ? 0.10 : 0.48),
                        Color.clear
                    ],
                    center: .topLeading,
                    startRadius: 2,
                    endRadius: max(80, side * 1.15)
                )
                MiniAppArtwork(
                    app: game,
                    preferIcon: true,
                    emojiSize: side * 0.44
                )
                .frame(width: side * 0.58, height: side * 0.58)
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: side * 0.17,
                        style: .continuous
                    )
                )
                .overlay {
                    RoundedRectangle(
                        cornerRadius: side * 0.17,
                        style: .continuous
                    )
                    .stroke(
                        Color.primary.opacity(0.08),
                        lineWidth: 0.6
                    )
                }
                .shadow(
                    color: Color.black.opacity(0.14),
                    radius: 10,
                    y: 5
                )
            }
            LinearGradient(
                colors: [
                    Color.white.opacity(scheme == .dark ? 0.10 : 0.22),
                    Color.clear,
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .allowsHitTesting(false)
        }
        .frame(width: side, height: side)
        .clipShape(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(scheme == .dark ? 0.34 : 0.74),
                            Color.primary.opacity(0.06)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.7
                )
        }
    }

    private func appleGameTile(_ game: MiniApp) -> some View {
        Button {
            openDetail(game)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                appleGameArtwork(game, side: 156, radius: 24)
                Text(game.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(ink)
                    .lineLimit(1)
                Text(gameIntro(game))
                    .font(.system(size: 12))
                    .foregroundStyle(subInk)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 5) {
                    Text(
                        game.groupText.isEmpty
                            ? Tr("小游戏") : game.groupText
                    )
                    .font(.caption.weight(.medium))
                    .foregroundStyle(subInk)
                    .lineLimit(1)
                    Spacer(minLength: 0)
                    Image(systemName: "play.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 156, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.32)
                .onEnded { _ in
                    SystemHaptics.selection()
                    previewGame = game
                }
        )
        .contextMenu {
            Button {
                previewGame = game
            } label: {
                Label(Tr("按住试玩"), systemImage: "play.rectangle.fill")
            }
            Button {
                openDetail(game)
            } label: {
                Label(Tr("查看介绍"), systemImage: "info.circle")
            }
            Button {
                shareApp = game
            } label: {
                Label(Tr("分享"), systemImage: "square.and.arrow.up")
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            game.name + "，" + gameIntro(game) + "，"
                + Tr("轻点查看介绍，长按直接试玩")
        )
        .accessibilityAddTraits(.isButton)
    }

    private func appleRankCard(
        _ game: MiniApp,
        rank: Int
    ) -> some View {
        Button {
            openDetail(game)
        } label: {
            HStack(spacing: 10) {
                Text("\(rank)")
                    .font(.system(size: 20, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(
                        rank == 1 ? AppSemanticColor.warning : subInk
                    )
                    .frame(width: 20, alignment: .center)
                appleGameArtwork(game, side: 62, radius: 16)
                VStack(alignment: .leading, spacing: 2) {
                    Text(game.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(ink)
                        .lineLimit(1)
                    Text(gameIntro(game))
                        .font(.caption)
                        .foregroundStyle(subInk)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(10)
            .frame(width: 224, alignment: .leading)
            .background(
                cardBg,
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(C.hairline.opacity(0.62), lineWidth: 0.6)
            }
            .contentShape(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.32)
                .onEnded { _ in
                    SystemHaptics.selection()
                    previewGame = game
                }
        )
    }

    private func hallCabinet(_ g: MiniApp) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Text("PLAY")
                    .font(.system(size: 8.5, weight: .black))
                    .tracking(1.1)
                    .foregroundStyle(Color(hex: 0x7FF5DF))
                Text(g.name)
                    .font(pf(13.5, .bold))
                    .foregroundColor(.white.opacity(0.94))
                    .lineLimit(1)
                Spacer(minLength: 0)
                Circle()
                    .fill(Color(hex: 0x62F0C6))
                    .frame(width: 5, height: 5)
            }
            .padding(.horizontal, 10)
            .frame(height: 31)
            .background(
                LinearGradient(
                    colors: [
                        Color(hex: 0x191D2A),
                        Color(hex: 0x0D1018)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(Color(hex: 0x05070C))

                screenArtwork(g)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                    }

                LinearGradient(
                    colors: [
                        Color.white.opacity(0.10),
                        Color.clear,
                        Color.black.opacity(0.22)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                )
                .allowsHitTesting(false)

                VStack {
                    HStack {
                        Spacer(minLength: 0)
                        Label(Tr("按住试玩"), systemImage: "play.rectangle.fill")
                            .font(pf(8.5, .semibold))
                            .foregroundStyle(.white.opacity(0.82))
                            .padding(.horizontal, 7)
                            .frame(height: 21)
                            .background(.black.opacity(0.46), in: Capsule())
                    }
                    Spacer(minLength: 0)
                }
                .padding(7)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .frame(height: 142)

            HStack(spacing: 8) {
                MiniAppArtwork(app: g, preferIcon: true, emojiSize: 22)
                    .frame(width: 27, height: 27)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                    )

                VStack(alignment: .leading, spacing: 1) {
                    Text((g.desc?.isEmpty == false)
                         ? (g.desc ?? "") : Tr("小游戏"))
                        .font(pf(9.5, .medium))
                        .foregroundColor(.white.opacity(0.66))
                        .lineLimit(1)
                    Text(Tr("轻点进入"))
                        .font(pf(8.5))
                        .foregroundColor(.white.opacity(0.34))
                }

                Spacer(minLength: 0)

                ZStack {
                    Circle()
                        .fill(GameVisual.action.opacity(0.92))
                    Image(systemName: "play.fill")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(.white)
                        .offset(x: 0.6)
                }
                .frame(width: 25, height: 25)
            }
            .padding(.horizontal, 10)
            .frame(height: 45)
            .background(
                LinearGradient(
                    colors: [
                        Color(hex: 0x1A2030).opacity(0.96),
                        Color(hex: 0x0C0F17)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.15),
                            Color.white.opacity(0.04),
                            GameVisual.action.opacity(0.16)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.7
                )
        }
        .shadow(color: .black.opacity(0.30), radius: 11, y: 7)
        .contentShape(Rectangle())
        .onTapGesture { openDetail(g) }
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.32)
                .onEnded { _ in
                    SystemHaptics.selection()
                    previewGame = g
                }
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(g.name + "，" + Tr("轻点进入，按住试玩"))
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private func screenArtwork(_ g: MiniApp) -> some View {
        if let cover = g.cover, !cover.isEmpty {
            RemoteImage(path: cover, mode: .fill, maxSide: 520)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
        } else {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(hex: 0x27345E),
                        Color(hex: 0x0B101A)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                RadialGradient(
                    colors: [
                        Color(hex: 0x6A7EFF).opacity(0.30),
                        Color.clear
                    ],
                    center: .center,
                    startRadius: 4,
                    endRadius: 80
                )
                MiniAppArtwork(app: g, preferIcon: true, emojiSize: 54)
                    .frame(width: 68, height: 68)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .stroke(Color.white.opacity(0.14), lineWidth: 0.6)
                    }
            }
        }
    }

    private var stressPosterGrid: some View {
        LazyVGrid(columns: [
            GridItem(
                .adaptive(minimum: 92, maximum: 108),
                spacing: 10,
                alignment: .top
            )
        ], alignment: .leading, spacing: 16) {
            ForEach(0..<GameStressFixture.count, id: \.self) { index in
                if let game = GameStressFixture.game(at: index) {
                    appleCompactTile(game)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
    }

    private func appleCompactTile(_ game: MiniApp) -> some View {
        Button {
            openDetail(game)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                appleGameArtwork(game, side: 102, radius: 20)
                Text(game.name)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ink)
                    .lineLimit(1)
            }
            .frame(width: 102, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.32)
                .onEnded { _ in
                    SystemHaptics.selection()
                    previewGame = game
                }
        )
    }

    private func gameCircle(_ g: MiniApp, size: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [Color(hex: 0x2B2F3A), Color(hex: 0x171B22)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            MiniAppArtwork(app: g, preferIcon: true,
                           emojiSize: size * 0.42)
                .frame(width: size, height: size)
                .clipShape(Circle())
        }
        .frame(width: size, height: size)
    }

    private func posterCard(_ g: MiniApp) -> some View {
        Button { openDetail(g) } label: {
            ZStack(alignment: .bottomLeading) {
                LinearGradient(
                    colors: [Color(hex: 0x283467), Color(hex: 0x111520)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                if let cv = g.cover, !cv.isEmpty {
                    RemoteImage(path: cv, mode: .fill, maxSide: 640)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipped()
                } else {
                    ZStack {
                        MiniAppArtwork(app: g, preferIcon: true, emojiSize: 50)
                            .frame(width: 88, height: 88)
                            .clipShape(RoundedRectangle(cornerRadius: 20,
                                                        style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 20,
                                                 style: .continuous)
                                    .stroke(Color.white.opacity(0.15),
                                            lineWidth: 0.6)
                            }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                LinearGradient(
                    colors: [.clear, .black.opacity(0.18), .black.opacity(0.84)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                VStack(alignment: .leading, spacing: 5) {
                    Text(g.name)
                        .font(pf(16, .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text((g.desc?.isEmpty == false) ? (g.desc ?? "") : Tr("小游戏"))
                        .font(pf(11.5))
                        .foregroundColor(.white.opacity(0.68))
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Text(g.actionText)
                            .font(pf(11.5, .semibold))
                            .foregroundColor(.white.opacity(0.90))
                        Spacer(minLength: 0)
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundColor(.white.opacity(0.72))
                    }
                }
                .padding(.horizontal, 13)
                .padding(.bottom, 12)
            }
            .frame(height: 184)
            .clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 19, style: .continuous)
                    .stroke(Color.white.opacity(0.13), lineWidth: 0.6)
            }
            .shadow(color: .black.opacity(0.28), radius: 12, y: 7)
        }
        .buttonStyle(.plain)
    }

    private func card(_ g: MiniApp) -> some View {
        HStack(spacing: 12) {

            Button { openDetail(g) } label: {
                HStack(spacing: 12) {
                    ZStack {

                        Circle()
                            .fill(LinearGradient(colors: [Color(hex: 0x2B2F3A), Color(hex: 0x171B22)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                        Text(g.iconText).font(pfStyled(size: 30))
                        if let cv = g.cover, !cv.isEmpty {
                            RemoteImage(path: cv, maxSide: 240)
                                .frame(width: 72, height: 72)
                                .clipShape(Circle())
                        }
                    }
                    .frame(width: 72, height: 72)

                    VStack(alignment: .leading, spacing: 5) {
                        Text(g.name).font(pf(16, .medium)).foregroundColor(ink).lineLimit(1)
                        Text(g.desc ?? "").font(pf(12.5)).foregroundColor(subInk)
                            .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Spacer(minLength: 6)

            if app.me?.ops == true {
                Button {
                    iconPickFor = g.id
                    showIconPick = true
                } label: {
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: 16))
                        .foregroundColor(C.green)
                        .frame(width: 34, height: 34)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            Button { shareApp = g } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 16))
                    .foregroundColor(subInk)
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button { play(g) } label: {
                Text(g.actionText)
                    .font(pf(13.5, .medium))

                    .foregroundColor(Color.dyn(0x111111, 0x111111))
                    .padding(.horizontal, 14)
                    .frame(height: 32)
                    .background(Capsule().fill(Color.white))
                    .overlay(Capsule().stroke(Color.black.opacity(0.10), lineWidth: 0.5))
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(cardBg))
    }
}

struct GameWebPage: View {
    let game: MiniApp
    var previewMode = false
    var onEnterPreview: ((MiniApp) -> Void)? = nil

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var localIndex: URL?
    @State private var localDir: URL?
    @State private var remoteGameURL: URL?
    @State private var loading = true
    @State private var errorText = ""

    @StateObject private var box = WebBox()

    @State private var share = false

    @State private var capsuleMenu = false

    @State private var about = false
    @State private var closing = false
    @State private var chromeVisible = true
    @State private var chromeHideTask: Task<Void, Never>?
    @StateObject private var teenGuard = TeenGameGuard()
    @State private var landscapeRequesterID = UUID().uuidString

    private var isRoomGame: Bool { false }
    @State private var tables: [GameTable] = []
    @State private var myRoom: String = ""
    @State private var mySeat: Int = 0
    @State private var roomNames: [String?] = []
    @State private var roomStarted = false
    @State private var lobbyMsg = ""
    @State private var moveSeq = 0
    @State private var pollTask: Task<Void, Never>? = nil

    var body: some View {
        ZStack {
            stage
            if previewMode {
                previewChrome
                    .zIndex(12)
            }
            if teenGuard.checking || teenGuard.blockReason != nil {
                TeenGameBlockedView(
                    checking: teenGuard.checking,
                    reason: teenGuard.blockReason,
                    remaining: teenGuard.remaining,
                    onClose: closeGame
                )
                .zIndex(20)
            }
            }
            .background(Color(hex: 0x0B0E17).ignoresSafeArea())
            .statusBarHidden(!chromeVisible || previewMode)

            .onAppear {
                PushCenter.setGameLandscape(
                    landscapeRequesterID,
                    enabled: true
                )
                GameRuntimeWarmup.warm()
                StatusBarStyle.shared.set(light: true)
                if !previewMode {
                    scheduleGameChromeHide(after: 1.8)
                }
            }
            .onDisappear {
                PushCenter.setGameLandscape(
                    landscapeRequesterID,
                    enabled: false
                )
                chromeHideTask?.cancel()
                chromeHideTask = nil
                teenGuard.stop()
                Self.setGameAudio(false)
                StatusBarStyle.shared.set(light: false)
                box.shutdown()
            }
            .task {
                await teenGuard.begin()
                guard teenGuard.blockReason == nil else { return }
                Self.setGameAudio(!previewMode)
                if isRoomGame { await loadTables() }
                await prepare()
            }
            .onChange(of: teenGuard.blockReason) { reason in
                guard reason != nil else { return }
                chromeHideTask?.cancel()
                chromeHideTask = nil
                Self.setGameAudio(false)
                box.shutdown()
            }
            .onChange(of: loading) { value in
                if value || !errorText.isEmpty {
                    revealGameChrome()
                } else {
                    scheduleGameChromeHide(after: 1.4)
                }
            }
            .onChange(of: capsuleMenu) { open in
                if !open { scheduleGameChromeHide(after: 1.4) }
            }
            .confirmationDialog(game.name, isPresented: $capsuleMenu, titleVisibility: .visible) {

                Button(Tr("转发给朋友")) { share = true }
                Button(Tr("好友排名")) { box.web?.evaluateJavaScript("window.chrisRank && chrisRank.show()") }
                if isRoomGame && !myRoom.isEmpty {
                    Button(Tr("复制桌号邀请")) {
                        UIPasteboard.general.string = Tr("四国军棋 桌号 ") + myRoom
                        lobbyMsg = Tr("桌号已复制")
                    }
                }
                Button(Tr("关于")) { about = true }
                Button(Tr("重新进入")) { Task { await prepare(force: true) } }
                Button(Tr("关闭"), role: .destructive) { closeGame() }
                Button(Tr("取消"), role: .cancel) { }
            }
            .sheet(isPresented: $share) {
                ForwardPickerView(items: [ForwardItem(kind: "miniapp", content: miniAppSharePayload(game))]) {
                    share = false
                }
                .environmentObject(app)
            }
            .alert(Tr("关于"), isPresented: $about) {
                Button(Tr("知道了"), role: .cancel) { }
            } message: {
                Text(aboutText)
            }
            .onDisappear {
                pollTask?.cancel()
                if !myRoom.isEmpty { Task { await API.shared.gameTableLeave(myRoom) } }
            }
    }

    private var aboutText: String {
        var s = game.name
        if let d = game.desc, !d.isEmpty { s += "\n" + d }
        s += "\n\n" + Tr("星言小游戏")
        if let g = game.group, !g.isEmpty { s += "\n" + g }
        return s
    }

    private var gameWebSafeAreaEdges: Edge.Set {
        L.width > L.height ? [.horizontal, .top] : .all
    }

    private var previewChrome: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button {
                    box.shutdown()
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(.black.opacity(0.46), in: Circle())
                        .overlay {
                            Circle().stroke(
                                Color.white.opacity(0.14),
                                lineWidth: 0.6
                            )
                        }
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 1) {
                    Text(Tr("街机试玩"))
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(Color(hex: 0x7FF5DF))
                    Text(game.name)
                        .font(pf(15.5, .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                Button {
                    box.shutdown()
                    onEnterPreview?(game)
                    dismiss()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 8.5, weight: .bold))
                        Text(Tr("进入游戏"))
                            .font(pf(12, .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 13)
                    .frame(height: 34)
                    .background(
                        LinearGradient(
                            colors: [
                                GameVisual.action,
                                GameVisual.actionDepth
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Capsule()
                    )
                    .shadow(
                        color: GameVisual.action.opacity(0.34),
                        radius: 8,
                        y: 3
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(.leading, max(14, L.safeLeft + 14))
            .padding(.trailing, max(14, L.safeRight + 14))
            .padding(.top, max(10, L.safeTop + 10))
            .padding(.bottom, 16)
            .background(
                LinearGradient(
                    colors: [.black.opacity(0.78), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea(edges: .top)
            )

            Spacer(minLength: 0)

            HStack(spacing: 7) {
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: 10, weight: .semibold))
                Text(Tr("预览模式 · 可直接试玩"))
                    .font(pf(10.5, .medium))
            }
            .foregroundStyle(.white.opacity(0.62))
            .padding(.horizontal, 12)
            .frame(height: 29)
            .background(.black.opacity(0.42), in: Capsule())
            .padding(.bottom, max(12, L.safeBottom + 8))
        }
        .allowsHitTesting(true)
    }

    private var stage: some View {
        ZStack(alignment: .topTrailing) {
            Group {
                if isRoomGame && !roomStarted {
                    lobby
                } else if let localIndex {
                    GameWebView(index: localIndex, dir: localDir, gameID: game.id,
                                rankJs: chrisRankJs(game: game.id),
                                box: box,
                                onScore: { g, s in Task { await API.shared.gameScore(g, s) } },
                                onRank: { g, done in Task { done(await API.shared.gameRankJSONWithAvatars(g)) } },
                                onCloud: { g, done in Task { done(await API.shared.gameRankJSONWithAvatars(g)) } },
                                roomJs: roomJs,
                                onMove: { mv in Task { await API.shared.gameTableMove(myRoom, mv) } },
                                onInteraction: revealGameChrome)
                } else if let remoteGameURL {
                    GameWebView(index: nil, dir: nil, gameID: game.id,
                                remoteURL: remoteGameURL,
                                rankJs: chrisRankJs(game: game.id),
                                box: box,
                                onScore: { g, s in Task { await API.shared.gameScore(g, s) } },
                                onRank: { g, done in Task { done(await API.shared.gameRankJSONWithAvatars(g)) } },
                                onCloud: { g, done in Task { done(await API.shared.gameRankJSONWithAvatars(g)) } },
                                onFailure: { message in
                                    errorText = message
                                    loading = false
                                },
                                onInteraction: revealGameChrome)
                } else if loading {
                    VStack(spacing: 10) {
                        ProgressView().tint(.white)
                        Text(Tr("正在准备游戏…")).font(pf(13.5)).foregroundColor(.white.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    VStack(spacing: 12) {
                        Text(errorText.isEmpty ? Tr("游戏打不开") : errorText)
                            .font(pf(14)).foregroundColor(.white.opacity(0.8))
                            .multilineTextAlignment(.center).padding(.horizontal, 30)
                        Button { Task { await prepare(force: true) } } label: {
                            Text(Tr("重试"))
                                .font(pf(15, .medium)).foregroundColor(.white)
                                .padding(.horizontal, 22).frame(height: 40)
                                .background(Capsule().fill(C.green))
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }

            .ignoresSafeArea(edges: gameWebSafeAreaEdges)

            if chromeVisible {
                miniCapsule
                    .padding(.top, max(8, L.safeTop + 6))
                    .padding(.trailing, max(10, L.safeRight + 10))
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            if localIndex != nil && chromeVisible {
                VStack {
                    Spacer(minLength: 0)
                    HStack {
                        Spacer(minLength: 0)
                        Button {
                            box.web?.evaluateJavaScript("window.chrisRank && chrisRank.show()")
                        } label: {
                            Text("🏆")
                                .font(pfStyled(size: 20))
                                .frame(width: 42, height: 42)
                                .background(Circle().fill(Color.black.opacity(0.35)))
                                .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 0.5))
                        }
                        .buttonStyle(.plain)
                        .padding(.trailing, max(12, L.safeRight + 12))

                        .padding(.bottom, max(18, L.safeBottom + 14))
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .animation(.easeInOut(duration: 0.28), value: chromeVisible)
    }

    private var miniCapsule: some View {
        GameWindowCapsule(
            onMenu: {
                revealGameChrome()
                capsuleMenu = true
            },
            onClose: { closeGame() }
        )
    }

    private func revealGameChrome() {
        guard !chromeVisible else { return }
        chromeHideTask?.cancel()
        chromeHideTask = nil
        withAnimation(.easeOut(duration: 0.20)) {
            chromeVisible = true
        }
        scheduleGameChromeHide(after: 2.6)
    }

    private func scheduleGameChromeHide(after delay: TimeInterval) {
        chromeHideTask?.cancel()
        guard !loading, errorText.isEmpty, !capsuleMenu, !share, !about else {
            return
        }
        chromeHideTask = Task { @MainActor in
            try? await Task.sleep(
                nanoseconds: UInt64(max(0.2, delay) * 1_000_000_000)
            )
            guard !Task.isCancelled,
                  !loading,
                  errorText.isEmpty,
                  !capsuleMenu,
                  !share,
                  !about else {
                return
            }
            withAnimation(.easeInOut(duration: 0.30)) {
                chromeVisible = false
            }
        }
    }

    private func closeGame() {
        guard !closing else { return }
        closing = true
        Self.setGameAudio(false)
        box.shutdown()
        dismiss()
    }

    private var lobby: some View {
        ZStack {
            Color(hex: 0x0B0E17).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 12) {
                    Text(Tr("四国军棋 · 棋牌大厅")).font(pf(17, .semibold)).foregroundColor(.white)
                    Text(myRoom.isEmpty ? Tr("点一张桌子坐下，缺的位置由电脑顶上")
                                        : (Tr("你在 ") + myRoom + Tr(" 号桌（") + "\(mySeat + 1)" + Tr(" 号位）")))
                        .font(pf(12.5)).foregroundColor(.white.opacity(0.6))

                    if !myRoom.isEmpty {
                        roomCard
                    } else {
                        Button { Task { await createTable() } } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "plus.circle.fill")
                                Text(Tr("自己开一桌"))
                            }
                            .font(pf(15, .medium)).foregroundColor(.white)
                            .frame(maxWidth: .infinity).frame(height: 44)
                            .background(Capsule().fill(C.green))
                        }
                        .buttonStyle(.plain)

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                                            GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            ForEach(tables) { t in tableCard(t) }
                        }
                        if tables.isEmpty {
                            Text(Tr("还没有人开桌，你可以先开一桌等好友"))
                                .font(pf(13)).foregroundColor(.white.opacity(0.5))
                                .padding(.top, 20)
                        }
                    }
                    if !lobbyMsg.isEmpty {
                        Text(lobbyMsg).font(pf(12.5)).foregroundColor(.white.opacity(0.7))
                    }
                    Spacer().frame(height: 20)
                }
                .padding(16)
            }
        }
    }

    private func tableCard(_ t: GameTable) -> some View {
        Button { Task { await sit(t.code) } } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(Tr("桌 ") + t.code).font(pf(14, .semibold)).foregroundColor(.white)
                    Spacer(minLength: 0)
                    Text("\(t.seated ?? 0)/4").font(pf(11.5)).foregroundColor(.white.opacity(0.55))
                }
                let names = t.seatNames
                ForEach(0..<4, id: \.self) { i in
                    HStack(spacing: 6) {
                        Circle()
                            .fill(i < names.count && names[i] != nil ? C.green : Color.white.opacity(0.12))
                            .frame(width: 7, height: 7)
                        Text(i < names.count ? (names[i] ?? Tr("空位")) : Tr("空位"))
                            .font(pf(12))
                            .foregroundColor(i < names.count && names[i] != nil ? .white : .white.opacity(0.45))
                            .lineLimit(1)
                    }
                }
                Text((t.started == true) ? Tr("已开局") : Tr("点一下坐下"))
                    .font(pf(11.5)).foregroundColor(C.green)
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(hex: 0x1B1B1D)))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var roomCard: some View {
        VStack(spacing: 10) {
            HStack {
                Text(Tr("桌号 ") + myRoom).font(pf(19, .semibold)).foregroundColor(.white)
                Spacer(minLength: 0)

                Button {
                    UIPasteboard.general.string = Tr("来打四国军棋，桌号 ") + myRoom + Tr("（进「游戏 → 四国军棋」大厅点这张桌坐下）")
                    lobbyMsg = Tr("桌号已复制，去聊天里发给好友就行")
                } label: {
                    Text(Tr("复制桌号邀请")).font(pf(13)).foregroundColor(C.green)
                }
                .buttonStyle(.plain)
            }
            ForEach(0..<4, id: \.self) { i in
                HStack(spacing: 8) {
                    Text("\(i + 1)").font(pf(12)).foregroundColor(.white.opacity(0.5)).frame(width: 14)
                    Text(i < roomNames.count ? (roomNames[i] ?? Tr("空位（电脑）")) : Tr("空位（电脑）"))
                        .font(pf(14))
                        .foregroundColor(i == mySeat ? C.green : .white)
                    Spacer(minLength: 0)
                    if i == mySeat { Text(Tr("我")).font(pf(11.5)).foregroundColor(C.green) }
                }
                .padding(.horizontal, 12).frame(height: 34)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.white.opacity(i == mySeat ? 0.10 : 0.05)))
            }
            Button { startRoom() } label: {
                Text(roomStarted ? Tr("开局啦") : Tr("开始（缺的人电脑顶上）"))
                    .font(pf(15, .medium)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).frame(height: 44)
                    .background(Capsule().fill(C.green))
            }
            .buttonStyle(.plain)
            Button { Task { await API.shared.gameTableLeave(myRoom); myRoom = ""; roomStarted = false; await loadTables() } } label: {
                Text(Tr("离开这桌")).font(pf(13)).foregroundColor(.white.opacity(0.6))
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(hex: 0x1B1B1D)))
    }

    private func loadTables() async {
        tables = await API.shared.gameTables(game.id)
    }

    private func createTable() async {
        guard let r = await API.shared.gameTableCreate(game.id) else { lobbyMsg = Tr("开桌失败，再试一次"); return }
        myRoom = r.code
        mySeat = r.seat
        await refreshRoom()
    }

    private func sit(_ code: String) async {
        guard let r = await API.shared.gameTableSit(code) else { lobbyMsg = Tr("坐不进去，换一桌试试"); return }
        myRoom = code
        mySeat = r.seat
        roomNames = r.players
        if r.started { startRoom() }
    }

    private func refreshRoom() async {
        let list = await API.shared.gameTables(game.id)
        if let t = list.first(where: { $0.code == myRoom }) {
            roomNames = t.seatNames
            if t.started == true { roomStarted = true }
        }
    }

    private func startRoom() {
        roomStarted = true
        moveSeq = 0
        Task {
            await API.shared.gameTableStart(myRoom)
            await prepare(force: true)
        }

        pollTask?.cancel()
        pollTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                if Task.isCancelled { return }
                let r = await API.shared.gameTableMoves(myRoom, since: moveSeq)
                moveSeq = r.n
                if !r.list.isEmpty,
                   let data = try? JSONSerialization.data(withJSONObject: r.list),
                   let s = String(data: data, encoding: .utf8) {
                    DispatchQueue.main.async {
                        box.web?.evaluateJavaScript("window.chrisOnMoves && window.chrisOnMoves(\(s));")
                    }
                }
            }
        }
    }

    private var roomJs: String {
        let names = roomNames.map { $0 ?? "" }
        var arr = "[]"
        if let d = try? JSONSerialization.data(withJSONObject: names.map { ["name": $0.isEmpty ? "电脑" : $0] }),
           let s = String(data: d, encoding: .utf8) { arr = s }
        return """
        window.chrisRoom = { code: "\(myRoom)", seat: \(mySeat), players: \(arr) };
        window.chrisMove = function (mv) {
          try { window.webkit.messageHandlers.chrisRoom.postMessage({ action: 'move', move: mv }); } catch (e) {}
        };
        """
    }

    private var gameFiles: [String] {
        ["index.html", "js/adapter.js", "js/engine.js", "js/sound.js", "js/main.js"]
    }

    static func setGameAudio(_ on: Bool) {
        let s = AVAudioSession.sharedInstance()
        if on {
            try? s.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try? s.setActive(true)
        } else {
            try? s.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        }
    }

    private func prepare(force: Bool = false) async {
        errorText = ""
        let path = game.url
        if let direct = URL(string: path),
           let scheme = direct.scheme?.lowercased(),
           scheme == "https" {
            localIndex = nil
            localDir = nil
            remoteGameURL = direct
            loading = false
            return
        }
        if let direct = URL(string: path),
           direct.scheme?.lowercased() == "http" {
            loading = false
            errorText = Tr("网页游戏必须使用 HTTPS")
            return
        }
        remoteGameURL = nil
        guard !path.isEmpty, let remoteIndex = API.shared.assetURL(path) else {
            loading = false
            errorText = Tr("这款游戏还没配地址（后台「游戏」里填 url）")
            return
        }
        let remoteDir = remoteIndex.deletingLastPathComponent()
        let fm = FileManager.default
        guard let caches = fm.urls(for: .cachesDirectory, in: .userDomainMask).first else {
            loading = false
            return
        }

        let rootKey = "games/\(game.id)-\(GamesPageView.stableKey(game.url))"
        let root = caches.appendingPathComponent(rootKey, isDirectory: true)
        do {
            try fm.createDirectory(at: root, withIntermediateDirectories: true)

            let cachedIndex = root.appendingPathComponent("index.html")
            if !force,
               let size = try? cachedIndex.resourceValues(
                   forKeys: [.fileSizeKey]
               ).fileSize,
               size > 0 {
                localDir = root
                localIndex = cachedIndex
                loading = false
            } else {
                loading = localIndex == nil
            }

            let list = await miniAppFileList(baseDir: remoteDir)

            let stamp = GamesPageView.stableKey(list.joined(separator: "|"))
            let stampFile = root.appendingPathComponent(".list")
            let oldStamp = (try? String(contentsOf: stampFile, encoding: .utf8)) ?? ""
            let needAll = force || oldStamp != stamp
            try await GameRuntimeAssets.download(
                list,
                from: remoteDir,
                to: root,
                force: needAll
            )
            try? stamp.write(to: stampFile, atomically: true, encoding: .utf8)
            localDir = root
            localIndex = root.appendingPathComponent("index.html")
        } catch {
            errorText = Tr("游戏下载失败：") + error.localizedDescription
        }
        loading = false
    }
}

struct GamesPageAdminSheet: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    let games: [MiniApp]
    @State private var picked: [String] = []
    @State private var wallpaper = ""
    @State private var showPick = false
    @State private var busy = false

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("游戏页设置"), back: { dismiss() })
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(Tr("轮播（点一下加入/移出，顺序就是轮播顺序）"))
                        .font(pf(14, .semibold)).foregroundColor(C.label)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                        ForEach(games) { g in
                            Button {
                                if let i = picked.firstIndex(of: g.id) { picked.remove(at: i) } else { picked.append(g.id) }
                            } label: {
                                Text(g.name).font(pf(12.5))
                                    .foregroundColor(picked.contains(g.id) ? .white : C.label)
                                    .lineLimit(1)
                                    .padding(.horizontal, 8).frame(height: 30)
                                    .frame(maxWidth: .infinity)
                                    .background(Capsule().fill(picked.contains(g.id) ? C.green : C.cardBg))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Text(Tr("默认壁纸（没封面的轮播用这张）"))
                        .font(pf(14, .semibold)).foregroundColor(C.label).padding(.top, 8)
                    HStack(spacing: 10) {
                        RoundedRectangle(cornerRadius: 10, style: .continuous).fill(C.cardBg)
                            .frame(width: 96, height: 56)
                            .overlay {
                                if !wallpaper.isEmpty {
                                    RemoteImage(path: wallpaper, mode: .fill, maxSide: 480)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                            }
                        Button(Tr("上传壁纸")) { showPick = true }.font(pf(14)).foregroundColor(C.green)
                        Button(Tr("清除")) { wallpaper = "" }.font(pf(14)).foregroundColor(DDColor.red)
                        Spacer(minLength: 0)
                    }
                    Button {
                        busy = true
                        Task {
                            _ = await API.shared.opsSetUIKey("gamesBannerIds", picked.joined(separator: ","))
                            _ = await API.shared.opsSetUIKey("gamesWallpaper", wallpaper)
                            busy = false
                            app.show(Tr("已保存"))
                            dismiss()
                        }
                    } label: {
                        Text(busy ? Tr("保存中…") : Tr("保存")).font(pf(16, .semibold)).foregroundColor(.white)
                            .frame(maxWidth: .infinity).frame(height: 46)
                            .background(RoundedRectangle(cornerRadius: 23, style: .continuous)
                                .fill(C.green.opacity(busy ? 0.5 : 1)))
                    }
                    .buttonStyle(.plain).padding(.top, 10)
                }
                .padding(16)
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea())
        .sheet(isPresented: $showPick) {
            PhotoPicker { img in
                busy = true
                Task {
                    if let url = try? await API.shared.upload(image: img) { wallpaper = url }
                    busy = false
                }
            }
        }
        .onAppear {
            picked = UIConfig.text("gamesBannerIds", "").split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            wallpaper = UIConfig.text("gamesWallpaper", "").trimmingCharacters(in: .whitespaces)
        }
    }
}

struct GameWebView: UIViewRepresentable {
    let index: URL?

    let dir: URL?

    let gameID: String

    var remoteURL: URL? = nil

    var rankJs: String = ""
    var box: WebBox? = nil

    var onScore: ((String, Int) -> Void)? = nil

    var onRank: ((String, @escaping (String) -> Void) -> Void)? = nil

    var onCloud: ((String, @escaping (String) -> Void) -> Void)? = nil

    var onFailure: ((String) -> Void)? = nil

    var onFinish: (() -> Void)? = nil

    var roomJs: String = ""

    var onMove: (([String: Any]) -> Void)? = nil

    var onInteraction: (() -> Void)? = nil

    func makeCoordinator() -> RankBridge {
        let b = RankBridge()
        return b
    }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = GameRuntimeConfiguration.make(gameViewport: true)
        context.coordinator.userContentController = cfg.userContentController
        context.coordinator.onInteraction = onInteraction
        cfg.userContentController.add(
            context.coordinator,
            name: "chrisGameInteraction"
        )
        cfg.userContentController.addUserScript(
            WKUserScript(
                source: """
                (() => {
                  if (window.__chrisGameChromeBridgeV1) return;
                  window.__chrisGameChromeBridgeV1 = true;
                  document.addEventListener('pointerdown', () => {
                    try {
                      window.webkit.messageHandlers.chrisGameInteraction
                        .postMessage({});
                    } catch (_) {}
                  }, { capture: true, passive: true });
                })();
                """,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: false
            )
        )
        if !rankJs.isEmpty {
            cfg.userContentController.addUserScript(
                WKUserScript(source: rankJs, injectionTime: .atDocumentStart, forMainFrameOnly: true))

            let b = context.coordinator
            b.gameID = gameID
            b.onScore = onScore
            b.onRank = onRank
            b.onCloud = onCloud
            cfg.userContentController.add(b, name: "chrisRank")
        }

        if !roomJs.isEmpty {
            cfg.userContentController.addUserScript(
                WKUserScript(source: roomJs, injectionTime: .atDocumentStart, forMainFrameOnly: true))
            context.coordinator.room.onMove = onMove
            cfg.userContentController.add(context.coordinator.room, name: "chrisRoom")
        }
        let v = WKWebView(frame: .zero, configuration: cfg)
        GameRuntimeConfiguration.configure(v)
        context.coordinator.allowsLocalContent = remoteURL == nil
        context.coordinator.initialHost = remoteURL?.host?.lowercased()
        v.navigationDelegate = context.coordinator
        v.uiDelegate = context.coordinator
        context.coordinator.onFailure = onFailure
        context.coordinator.onFinish = onFinish
        if remoteURL != nil {
            GameRuntimeSecurity.install(on: cfg.userContentController) { [weak v] in
                guard let v, let remoteURL else { return }
                v.load(URLRequest(url: remoteURL))
            }
        } else if let index {
            v.loadFileURL(index,
                          allowingReadAccessTo: dir ?? index.deletingLastPathComponent())
        }
        box?.web = v
        context.coordinator.web = v
        return v
    }

    func updateUIView(_ v: WKWebView, context: Context) {
        let size = v.bounds.size
        guard size.width > 1, size.height > 1 else { return }
        let previous = context.coordinator.lastViewportSize
        guard abs(previous.width - size.width) > 0.5
                || abs(previous.height - size.height) > 0.5 else {
            return
        }
        context.coordinator.lastViewportSize = size
        DispatchQueue.main.async { [weak v] in
            v?.evaluateJavaScript(
                "window.__chrisGameViewportSync && window.__chrisGameViewportSync();"
            )
        }
    }

    static func dismantleUIView(_ v: WKWebView, coordinator: RankBridge) {
        v.stopLoading()
        v.navigationDelegate = nil
        v.uiDelegate = nil
        coordinator.shutdown()
        v.removeFromSuperview()
    }
}
