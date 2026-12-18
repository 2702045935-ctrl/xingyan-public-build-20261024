import SwiftUI
import UIKit
import XingyanMusicFeature

extension Notification.Name {
    static let chrisOpenAccountSidebar = Notification.Name("chris.openAccountSidebar")
}

enum AccountSidebarMetrics {
    static let maxWidth: CGFloat = 320
    static let minimumTrailingReveal: CGFloat = 48
    static let horizontal: CGFloat = 16
    static let rowHeight: CGFloat = 52
    static let sectionTitleHeight: CGFloat = 28
    static let profileHeight: CGFloat = 72
    static let avatarSize: CGFloat = 56
    static let textOrigin: CGFloat = 84
    static let cornerRadius: CGFloat = 24

    static func panelWidth(for containerWidth: CGFloat) -> CGFloat {
        min(maxWidth, max(240, containerWidth - minimumTrailingReveal))
    }

    static func contentPush(for containerWidth: CGFloat) -> CGFloat {
        panelWidth(for: containerWidth)
    }
}

private enum AccountSidebarAtmosphere {
    static let game = Color.dyn(0x3B8073, 0x2F9E8C)
    static let music = Color.dyn(0x98713A, 0xBD8233)
    static let miniApp = Color.dyn(0x4C70B3, 0x3F86FF)
}

private struct AccountSidebarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = min(
            AccountSidebarMetrics.cornerRadius,
            min(rect.width, rect.height) / 2
        )
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
        path.addArc(
            center: CGPoint(x: rect.maxX - radius, y: rect.minY + radius),
            radius: radius,
            startAngle: .degrees(-90),
            endAngle: .degrees(0),
            clockwise: false
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - radius))
        path.addArc(
            center: CGPoint(x: rect.maxX - radius, y: rect.maxY - radius),
            radius: radius,
            startAngle: .degrees(0),
            endAngle: .degrees(90),
            clockwise: false
        )
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct SidebarThemeSwitch: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isDark: Bool {
        if app.appearance == "dark" { return true }
        if app.appearance == "light" { return false }
        return systemScheme == .dark
    }

    private var symbolName: String {
        isDark ? "moon.stars.fill" : "sun.max.fill"
    }

    private var orbOffset: CGFloat {
        isDark ? 10 : -10
    }

    private var symbolInk: Color {
        isDark ? Color(hex: 0x172033) : Color(hex: 0x754A12)
    }

    @ViewBuilder
    private var activeSymbol: some View {
        if #available(iOS 17.0, *) {
            Image(systemName: symbolName)
                .contentTransition(.symbolEffect(.replace))
                .symbolEffect(.bounce, value: isDark)
        } else {
            Image(systemName: symbolName)
                .rotationEffect(.degrees(isDark ? 8 : -8))
        }
    }

    var body: some View {
        Button {
            UIImpactFeedbackGenerator(style: .light)
                .impactOccurred(intensity: 0.72)
            app.setAppearance(isDark ? "light" : "dark")
        } label: {
            ZStack {
                Capsule(style: .continuous)
                    .fill(trackGradient)
                Capsule(style: .continuous)
                    .strokeBorder(
                        isDark
                            ? Color.white.opacity(0.14)
                            : Color.black.opacity(0.10),
                        lineWidth: 0.6
                    )

                Circle()
                    .fill(
                        isDark
                            ? Color(hex: 0x8EAEFF)
                            : Color(hex: 0xFFD45C)
                    )
                    .frame(width: 29, height: 29)
                    .blur(radius: 3.5)
                    .opacity(isDark ? 0.30 : 0.42)
                    .offset(x: orbOffset)

                Circle()
                    .fill(orbGradient)
                    .frame(width: 28, height: 28)
                    .overlay {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(
                                            isDark ? 0.52 : 0.44
                                        ),
                                        Color.clear
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .center
                                )
                            )
                    }
                    .overlay {
                        Circle()
                            .strokeBorder(
                                Color.white.opacity(isDark ? 0.50 : 0.34),
                            lineWidth: 0.7
                        )
                    }
                    .overlay {
                        activeSymbol
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(symbolInk)
                            .frame(width: 28, height: 28)
                    }
                    .shadow(
                        color: isDark
                            ? Color.black.opacity(0.46)
                            : Color(hex: 0xC88A20).opacity(0.28),
                        radius: 4,
                        y: 2
                    )
                    .offset(x: orbOffset)
            }
            .frame(width: 56, height: 36)
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(SidebarThemeSwitchPressStyle(reduceMotion: reduceMotion))
        .animation(
            reduceMotion
                ? nil
                : .interactiveSpring(
                    response: 0.40,
                    dampingFraction: 0.72,
                    blendDuration: 0.08
                ),
            value: isDark
        )
        .accessibilityLabel(Tr("深浅模式"))
        .accessibilityValue(isDark ? Tr("深色") : Tr("浅色"))
        .accessibilityHint(Tr("双击切换外观"))
    }

    private var trackGradient: LinearGradient {
        LinearGradient(
            colors: isDark
                ? [Color(hex: 0x202638), Color(hex: 0x0D111B)]
                : [Color(hex: 0xFFF8E9), Color(hex: 0xF1DEB5)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var orbGradient: RadialGradient {
        RadialGradient(
            colors: isDark
                ? [
                    Color(hex: 0xF8FBFF),
                    Color(hex: 0xC8D7EE),
                    Color(hex: 0x8298BD)
                ]
                : [
                    Color(hex: 0xFFFFF6),
                    Color(hex: 0xFFDF78),
                    Color(hex: 0xE09A22)
                ],
            center: UnitPoint(x: 0.30, y: 0.24),
            startRadius: 1,
            endRadius: 19
        )
    }
}

private struct SidebarThemeSwitchPressStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(
                configuration.isPressed && !reduceMotion ? 0.95 : 1
            )
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(
                reduceMotion
                    ? nil
                    : .interactiveSpring(
                        response: 0.20,
                        dampingFraction: 0.82,
                        blendDuration: 0.04
                    ),
                value: configuration.isPressed
            )
    }
}

struct AccountSidebarOverlay: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.colorScheme) private var scheme
    @ObservedObject private var chatTheme = ChatThemeStore.shared

    let isOpen: Bool
    let onClose: () -> Void
    let onOpenProfile: () -> Void

    @GestureState private var dragTranslation: CGFloat = 0

    private var accountScrim: Color {
        scheme == .dark ? Color.black.opacity(0.18) : Color.clear
    }

    var body: some View {
        GeometryReader { proxy in
            let width = AccountSidebarMetrics.panelWidth(for: proxy.size.width)

            ZStack(alignment: .leading) {
                accountScrim
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture {
                        close()
                    }

                AccountSidebarPanel(
                    active: isOpen,
                    onClose: close,
                    onOpenProfile: {
                        routeToProfile()
                    }
                )
                .frame(width: width)
                .frame(maxHeight: .infinity)
                .environment(
                    \.colorScheme,
                    chatTheme.selected() == .liquidGlass ? .light : scheme
                )
                .offset(x: isOpen ? dragTranslation : -width - 24)
                .shadow(
                    color: .black.opacity(scheme == .dark ? 0.46 : 0.18),
                    radius: 24,
                    x: 8,
                    y: 0
                )
                .simultaneousGesture(
                    DragGesture(minimumDistance: 12)
                        .updating($dragTranslation) { value, state, _ in
                            guard abs(value.translation.width)
                                > abs(value.translation.height) * 1.15
                            else { return }
                            state = min(0, value.translation.width)
                        }
                        .onEnded { value in
                            let horizontal = value.translation.width
                            let velocity = value.predictedEndTranslation.width
                            if horizontal < -72 || velocity < -520 {
                                close()
                            }
                        }
                )

            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea()
        .allowsHitTesting(isOpen)
        .accessibilityHidden(!isOpen)
        .animation(
            .easeOut(duration: XDesign.Motion.control),
            value: isOpen
        )
    }

    private func close() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        onClose()
    }

    private func routeToProfile() {
        UISelectionFeedbackGenerator().selectionChanged()
        onClose()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            onOpenProfile()
        }
    }

}

private struct AccountSidebarPanel: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.colorScheme) private var scheme
    @ObservedObject private var lang = LangStore.shared
    @ObservedObject private var realtime = RealtimeLinkState.shared
    @ObservedObject private var musicLibrary = MusicLibrary.shared
    @ObservedObject private var musicPlayer = MusicPlayer.shared
    @ObservedObject private var chatBg = ChatBgStore.shared
    @ObservedObject private var chatTheme = ChatThemeStore.shared
    @ObservedObject private var transferBadge = FileTransferCenter.shared.badge

    let active: Bool
    let onClose: () -> Void
    let onOpenProfile: () -> Void

    @State private var showAccounts = false
    @State private var showAccountLogin = false
    @State private var switchingAccount = ""
    @State private var accountError = ""
    @State private var showQR = false
    @State private var showFavorites = false
    @State private var showDevices = false
    @State private var showTransfers = false
    @State private var showSettings = false
    @State private var showFeedback = false
    @State private var showGames = false
    @State private var showMusic = false
    @State private var showMiniApps = false
    @State private var launchedGame: MiniApp?
    @State private var gameCatalog: [MiniApp] =
        API.shared.cachedMiniApps(kind: "game")
    @State private var recentGames: [MiniApp] = {
        let catalog = API.shared.cachedMiniApps(kind: "game")
        return GameRecentStore.ids.compactMap { id in
            catalog.first(where: { $0.id == id })
        }
    }()
    @State private var recentMiniApps: [MiniApp] = {
        let catalog = API.shared.cachedMiniApps(kind: "")
        return MiniAppRecentStore.ids.compactMap { id in
            catalog.first(where: { $0.id == id && !$0.isGame })
        }
    }()
    @State private var loggingOut = false
    @State private var social: API.FeedSocialStats?
    @State private var socialLoaded = false
    @State private var socialRefreshTask: Task<Void, Never>?

    private var primaryInk: Color { AppSemanticColor.primaryText }
    private var secondaryInk: Color { AppSemanticColor.secondaryText }
    private var tertiaryInk: Color { AppSemanticColor.tertiaryText }
    private var rule: Color { AppSemanticColor.divider }
    private var accent: Color { AppSemanticColor.highlight }
    private var danger: Color { AppSemanticColor.danger }
    private var panelTint: Color {
        scheme == .dark
            ? Color.black.opacity(0.30)
            : Color(hex: 0xF4F7F6).opacity(0.38)
    }
    private var sidebarWallpaperPath: String {
        let value = effectiveGlobalChatBackground(app.me?.chatBackground)
        if value.isEmpty || value == "auto" {
            return effectiveDefaultChatBackground(app.defaultChatBackground)
        }
        return normalizedChatBackground(value)
    }
    private var cardFill: Color {
        scheme == .dark
            ? Color.white.opacity(0.055)
            : Color.white.opacity(0.58)
    }
    private var cardStroke: Color {
        scheme == .dark
            ? Color.white.opacity(0.075)
            : Color.black.opacity(0.055)
    }
    private var nestedControlFill: Color {
        scheme == .dark
            ? Color.white.opacity(0.07)
            : Color(hex: 0xEEF2F0).opacity(0.82)
    }
    private var nestedTileFill: Color {
        scheme == .dark
            ? Color.white.opacity(0.06)
            : Color(hex: 0xF1F4F3).opacity(0.76)
    }
    private var panelColorGlow: LinearGradient {
        LinearGradient(
            colors: scheme == .dark
                ? [
                    accent.opacity(0.07),
                    Color.clear,
                    Color.black.opacity(0.08)
                ]
                : [
                    Color.white.opacity(0.22),
                    Color(hex: 0xEAF2F0).opacity(0.08),
                    Color(hex: 0xE7ECEB).opacity(0.10)
                ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    @ViewBuilder
    private var sidebarWallpaperGhost: some View {
        let path = sidebarWallpaperPath
        if chatTheme.selected() == .liquidGlass {
            ChatLiquidGlassBackdrop(
                path: path,
                renderSize: CGSize(width: 960, height: 1800)
            )
        } else if let solid = renderedChatBackgroundSolidColor(
            path,
            dark: scheme == .dark
        ) {
            solid
        } else if !path.isEmpty {
            ChatWallpaperEffectImage(
                path: path,
                effect: scheme == .dark ? .blackBlur : .whiteBlur,
                renderSize: CGSize(width: 960, height: 1800)
            )
        } else {
            ChatDefaultWallpaper(preset: chatTheme.selected())
        }
    }

    private var accountLine: String {
        let username = (app.me?.username ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !username.isEmpty { return Tr("星言号") + " " + username }
        let phone = (app.me?.phone ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return phone.isEmpty ? Tr("星言用户") : maskPhone(phone)
    }

    private var statusText: String {
        if app.offline || !realtime.networkAvailable { return Tr("离线") }
        if app.syncing { return Tr("同步中") }
        return Tr("在线")
    }

    private var activeTransferCount: Int {
        transferBadge.activeCount
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            profileButton
            if app.accounts.count > 1 {
                accountSwitchRow
            }

            if showAccounts {
                inlineAccountSwitcher
                    .transition(.opacity.combined(with: .move(edge: .top)))
            } else {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    categoryHeader(Tr("游戏")) {
                        route { showGames = true }
                    }
                    playedGamesPanel

                    if !musicLibrary.recents.isEmpty {
                        categoryHeader(Tr("音乐")) {
                            route { showMusic = true }
                        }
                        listenedMusicPanel
                    }

                    if !recentMiniApps.isEmpty {
                        categoryHeader(Tr("小程序")) {
                            route { showMiniApps = true }
                        }
                        recentMiniAppsPanel
                    }

                    sectionTitle(Tr("快捷"))
                    actionGroup {
                        actionRow(
                            title: Tr("我的二维码"),
                            symbol: "qrcode"
                        ) {
                            route {
                                showQR = true
                            }
                        }
                        insetRule
                        actionRow(
                            title: Tr("收藏"),
                            symbol: "star"
                        ) {
                            route {
                                showFavorites = true
                            }
                        }
                    }

                    sectionTitle(Tr("管理"))
                    actionGroup {
                        actionRow(
                            title: Tr("文件传输中心"),
                            symbol: "arrow.up.arrow.down.circle",
                            trailing: activeTransferCount > 0
                                ? "\(activeTransferCount)"
                                : nil
                        ) {
                            route {
                                showTransfers = true
                            }
                        }
                        insetRule
                        actionRow(
                            title: Tr("设备与同步"),
                            symbol: "iphone.gen3"
                        ) {
                            route {
                                showDevices = true
                            }
                        }
                        insetRule
                        actionRow(
                            title: Tr("设置"),
                            symbol: "gearshape"
                        ) {
                            route {
                                showSettings = true
                            }
                        }
                    }
                }
                .padding(.bottom, 22)
            }
            .frame(maxHeight: .infinity)
            }

            footer
        }
        .padding(.top, max(4, L.safeTop))
        .padding(.bottom, max(4, L.safeBottom))
        .background {
            let liquidGlass = chatTheme.selected() == .liquidGlass
            ZStack {
                if !liquidGlass {
                    if scheme == .dark {
                        Color.black
                    } else {
                        NativeGlassHeaderMaterial(forcedDark: false)
                    }
                }
                sidebarWallpaperGhost
                    .opacity(
                        liquidGlass
                            ? 0.94
                            : (scheme == .dark ? 0.64 : 0.72)
                    )
                    .saturation(
                        liquidGlass
                            ? 0.92
                            : (scheme == .dark ? 0.68 : 0.80)
                    )
                    .contrast(
                        liquidGlass
                            ? 0.98
                            : (scheme == .dark ? 0.94 : 0.98)
                    )
                    .allowsHitTesting(false)
                if liquidGlass {
                    Color.white.opacity(0.10)
                } else {
                    panelTint
                    Rectangle().fill(panelColorGlow)
                }
                LinearGradient(
                    colors: liquidGlass
                        ? [
                            Color.white.opacity(0.10),
                            Color.clear,
                            Color.clear
                        ]
                        : [
                            scheme == .dark
                                ? Color.black.opacity(0.08)
                                : Color.white.opacity(0.16),
                            Color.clear,
                            scheme == .dark
                                ? Color.black.opacity(0.18)
                                : Color(hex: 0xDFE6E4).opacity(0.12)
                        ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .clipShape(AccountSidebarShape())
        .overlay(alignment: .trailing) {
            LinearGradient(
                colors: [
                    Color.white.opacity(scheme == .dark ? 0.05 : 0.56),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(width: 1)
        }
        .fullScreenCover(isPresented: $showAccountLogin) {
            HarmonyLoginView()
                .environmentObject(app)
        }
        .fullScreenCover(isPresented: $showQR) {
            MyQRView()
                .environmentObject(app)
        }
        .fullScreenCover(isPresented: $showFavorites) {
            FavoritesView()
                .environmentObject(app)
        }
        .fullScreenCover(isPresented: $showDevices) {
            LoginDevicesView()
                .environmentObject(app)
        }
        .fullScreenCover(isPresented: $showTransfers) {
            FileTransferCenterView(
                center: FileTransferCenter.shared,
                onClose: { showTransfers = false },
                onOpenChat: { chatId in
                    showTransfers = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
                        NotificationCenter.default.post(
                            name: .chrisOpenChat,
                            object: nil,
                            userInfo: ["chatId": chatId]
                        )
                    }
                }
            )
            .environmentObject(app)
        }
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                AppleSettingsView()
                    .environmentObject(app)
            }
        }
        .fullScreenCover(isPresented: $showFeedback) {
            SupportView()
                .environmentObject(app)
        }
        .fullScreenCover(isPresented: $showGames) {
            GamesPageView()
                .environmentObject(app)
        }
        .fullScreenCover(isPresented: $showMusic) {
            ListenView(onLeave: { showMusic = false })
                .environmentObject(app)
        }
        .fullScreenCover(isPresented: $showMiniApps) {
            NavigationStack {
                MiniAppsView(modal: true)
                    .environmentObject(app)
            }
        }
        .fullScreenCover(item: $launchedGame) { game in
            GameWebPage(game: game)
                .environmentObject(app)
        }
        .task(id: active) {
            guard active else {
                socialRefreshTask?.cancel()
                return
            }
            scheduleSocialRefresh(immediate: true)
            await refreshRecentGames()
            await refreshRecentMiniApps()
        }
        .onChange(of: app.me?.id) { _ in
            social = nil
            socialLoaded = false
            guard active else { return }
            scheduleSocialRefresh(immediate: true)
        }
        .onChange(of: active) { isActive in
            if !isActive {
                showAccounts = false
                accountError = ""
            }
        }
        .onReceive(Realtime.shared.$event) { event in
            guard event.tick > 0 else { return }
            guard active else { return }
            switch event.type {
            case "social", "moment", "statusLike", "profile":
                scheduleSocialRefresh()
            default:
                break
            }
        }
    }

    private var topBar: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text("星言")
                    .font(pf(17, .semibold))
                    .foregroundStyle(primaryInk)
                Text(Tr("账号与设置"))
                    .font(pf(10.5, .medium))
                    .foregroundStyle(tertiaryInk)
                    .tracking(0.2)
            }
            Spacer(minLength: 8)
            SidebarThemeSwitch()
                .padding(.trailing, 1)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(secondaryInk)
                    .frame(width: 34, height: 34)
                    .background(
                        Circle().fill(primaryInk.opacity(scheme == .dark ? 0.075 : 0.05))
                    )
                    .overlay {
                        Circle()
                            .strokeBorder(cardStroke, lineWidth: 0.5)
                    }
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("关闭"))
        }
        .padding(.horizontal, AccountSidebarMetrics.horizontal)
        .padding(.top, 2)
        .frame(height: 48)
    }

    private func categoryGlyph(_ symbol: String, tint: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(tint)

            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(scheme == .dark ? 0.16 : 0.22),
                            Color.clear,
                            Color.black.opacity(scheme == .dark ? 0.16 : 0.10)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Image(systemName: symbol)
                .font(.system(size: 17.5, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.98))
        }
        .frame(width: 42, height: 42)
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(
                    Color.white.opacity(scheme == .dark ? 0.14 : 0.28),
                    lineWidth: 0.5
                )
        }
        .accessibilityHidden(true)
    }

    private var playedGamesPanel: some View {
        let displayedGames = recentGames.isEmpty
            ? Array(gameCatalog.prefix(3))
            : Array(recentGames.prefix(3))
        return VStack(alignment: .leading, spacing: 13) {
            Button {
                route { showGames = true }
            } label: {
                HStack(spacing: 11) {
                    categoryGlyph(
                        "gamecontroller.fill",
                        tint: AccountSidebarAtmosphere.game
                    )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(recentGames.isEmpty
                             ? Tr("热门游戏")
                             : Tr("常玩"))
                            .font(pf(16, .semibold))
                            .foregroundStyle(primaryInk)
                        Text(recentGames.isEmpty
                             ? (displayedGames.isEmpty
                                ? Tr("探索游戏")
                                : Tr("热门推荐"))
                             : "\(recentGames.count) " + Tr("款常玩"))
                            .font(pf(11))
                            .foregroundStyle(tertiaryInk)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(tertiaryInk)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(AccountSidebarPressStyle())

            if displayedGames.isEmpty {
                Button {
                    route { showGames = true }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                        Text(Tr("进入游戏中心"))
                        Spacer(minLength: 0)
                    }
                    .font(pf(13, .semibold))
                    .foregroundStyle(primaryInk)
                    .padding(.horizontal, 12)
                    .frame(height: 38)
                    .background(nestedControlFill,
                                in: RoundedRectangle(cornerRadius: 11,
                                                     style: .continuous))
                }
                .buttonStyle(.plain)
            } else {
                HStack(spacing: 8) {
                    ForEach(displayedGames) { game in
                        Button {
                            route {
                                GameRecentStore.record(game.id)
                                recentGames.removeAll { $0.id == game.id }
                                recentGames.insert(game, at: 0)
                                launchedGame = game
                            }
                        } label: {
                            VStack(spacing: 7) {
                                sidebarGameIcon(game)
                                Text(game.name)
                                    .font(pf(10.5, .medium))
                                    .foregroundStyle(primaryInk)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity)
                            }
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity)
                            .background(
                                nestedTileFill,
                                in: RoundedRectangle(cornerRadius: 12,
                                                     style: .continuous)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(AccountSidebarCardPressStyle())
                    }
                }
            }
        }
        .padding(13)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(cardFill)
                Circle()
                    .fill(AccountSidebarAtmosphere.game.opacity(
                        scheme == .dark ? 0.15 : 0.046
                    ))
                    .frame(width: 120, height: 120)
                    .blur(radius: 34)
                    .offset(x: 102, y: -54)
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(cardStroke, lineWidth: 0.6)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(.horizontal, 12)
    }

    private func sidebarGameIcon(_ game: MiniApp) -> some View {
        MiniAppArtwork(app: game, preferIcon: true, emojiSize: 18)
        .frame(width: 42, height: 42)
        .background(AccountSidebarAtmosphere.game.opacity(
            scheme == .dark ? 0.20 : 0.12
        ))
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    private var listenedMusicPanel: some View {
        let recents = Array(musicLibrary.recents.prefix(3))
        return VStack(alignment: .leading, spacing: 13) {
            Button {
                route { showMusic = true }
            } label: {
                HStack(spacing: 11) {
                    categoryGlyph(
                        "waveform",
                        tint: AccountSidebarAtmosphere.music
                    )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(Tr("常听"))
                            .font(pf(16, .semibold))
                            .foregroundStyle(primaryInk)
                        Text(recents.isEmpty
                             ? Tr("打开音乐")
                             : "\(recents.count) " + Tr("首常听"))
                            .font(pf(11))
                            .foregroundStyle(tertiaryInk)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(tertiaryInk)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(AccountSidebarPressStyle())

            if recents.isEmpty {
                Button {
                    route { showMusic = true }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "music.note")
                        Text(Tr("去听一首"))
                        Spacer(minLength: 0)
                    }
                    .font(pf(13, .semibold))
                    .foregroundStyle(primaryInk)
                    .padding(.horizontal, 12)
                    .frame(height: 38)
                    .background(nestedControlFill,
                                in: RoundedRectangle(cornerRadius: 11,
                                                     style: .continuous))
                }
                .buttonStyle(.plain)
            } else {
                HStack(spacing: 8) {
                    ForEach(recents) { recent in
                        Button {
                            playRecentMusic(recent)
                        } label: {
                            VStack(spacing: 7) {
                                sidebarMusicCover(recent)
                                Text(recent.title)
                                    .font(pf(10.5, .medium))
                                    .foregroundStyle(primaryInk)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity)
                            }
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity)
                            .background(
                                nestedTileFill,
                                in: RoundedRectangle(cornerRadius: 12,
                                                     style: .continuous)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(AccountSidebarCardPressStyle())
                    }
                }
            }
        }
        .padding(13)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(cardFill)
                Circle()
                    .fill(AccountSidebarAtmosphere.music.opacity(
                        scheme == .dark ? 0.13 : 0.042
                    ))
                    .frame(width: 120, height: 120)
                    .blur(radius: 34)
                    .offset(x: 104, y: -54)
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(cardStroke, lineWidth: 0.6)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(.horizontal, 12)
    }

    private func sidebarMusicCover(_ recent: MusicRecent) -> some View {
        ZStack {
            MusicCover(path: recent.cover ?? "",
                       size: 42,
                       radius: 11,
                       seed: recent.artworkSeed)
            if musicPlayer.current?.id == recent.id && musicPlayer.playing {
                Image(systemName: "waveform")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.34),
                            radius: 2,
                            y: 1)
            }
        }
        .frame(width: 42, height: 42)
        .overlay {
            if musicPlayer.current?.id == recent.id {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(AppSemanticColor.highlight, lineWidth: 1.2)
            }
        }
    }

    private func playRecentMusic(_ recent: MusicRecent) {
        let queue = musicLibrary.recents.map(\.asTrack)
        let track = recent.asTrack
        route {
            MusicPlayer.shared.setQueue(queue)
            MusicPlayer.shared.play(track)
            MusicSheet.shared.open(track)
        }
    }

    private var recentMiniAppsPanel: some View {
        let recents = Array(recentMiniApps.prefix(3))
        return VStack(alignment: .leading, spacing: 13) {
            Button {
                route { showMiniApps = true }
            } label: {
                HStack(spacing: 11) {
                    categoryGlyph(
                        "square.grid.2x2.fill",
                        tint: AccountSidebarAtmosphere.miniApp
                    )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(Tr("最近使用"))
                            .font(pf(16, .semibold))
                            .foregroundStyle(primaryInk)
                        Text(recents.isEmpty
                             ? Tr("打开小程序")
                             : "\(recents.count) " + Tr("个小程序"))
                            .font(pf(11))
                            .foregroundStyle(tertiaryInk)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(tertiaryInk)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(AccountSidebarPressStyle())

            if recents.isEmpty {
                Button {
                    route { showMiniApps = true }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "square.stack.3d.up")
                        Text(Tr("浏览小程序"))
                        Spacer(minLength: 0)
                    }
                    .font(pf(13, .semibold))
                    .foregroundStyle(primaryInk)
                    .padding(.horizontal, 12)
                    .frame(height: 38)
                    .background(nestedControlFill,
                                in: RoundedRectangle(cornerRadius: 11,
                                                     style: .continuous))
                }
                .buttonStyle(.plain)
            } else {
                HStack(spacing: 8) {
                    ForEach(recents) { mini in
                        Button {
                            route {
                                MiniAppRecentStore.record(mini.id)
                                app.launchMiniApp(mini)
                            }
                        } label: {
                            VStack(spacing: 7) {
                                sidebarMiniAppIcon(mini)
                                Text(mini.name)
                                    .font(pf(10.5, .medium))
                                    .foregroundStyle(primaryInk)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity)
                            }
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity)
                            .background(
                                nestedTileFill,
                                in: RoundedRectangle(cornerRadius: 12,
                                                     style: .continuous)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(AccountSidebarCardPressStyle())
                    }
                }
            }
        }
        .padding(13)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(cardFill)
                Circle()
                    .fill(AccountSidebarAtmosphere.miniApp.opacity(
                        scheme == .dark ? 0.14 : 0.044
                    ))
                    .frame(width: 120, height: 120)
                    .blur(radius: 34)
                    .offset(x: 104, y: -54)
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(cardStroke, lineWidth: 0.6)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(.horizontal, 12)
    }

    private func sidebarMiniAppIcon(_ mini: MiniApp) -> some View {
        MiniAppArtwork(app: mini, preferIcon: true, emojiSize: 18)
        .frame(width: 42, height: 42)
        .background(AccountSidebarAtmosphere.miniApp.opacity(
            scheme == .dark ? 0.18 : 0.10
        ))
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    @MainActor
    private func refreshRecentMiniApps() async {
        var catalog = API.shared.cachedMiniApps(kind: "")
        if catalog.isEmpty {
            catalog = await API.shared.miniApps()
        }
        let byID = Dictionary(
            catalog.filter { !$0.isGame }.map { ($0.id, $0) },
            uniquingKeysWith: { _, latest in latest }
        )
        recentMiniApps = MiniAppRecentStore.ids.compactMap { byID[$0] }
    }

    @MainActor
    private func refreshRecentGames() async {
        var catalog = API.shared.cachedMiniApps(kind: "game")
        if catalog.isEmpty {
            catalog = await API.shared.miniApps(kind: "game")
        }
        gameCatalog = catalog
        let byID = Dictionary(
            catalog.map { ($0.id, $0) },
            uniquingKeysWith: { _, latest in latest }
        )
        recentGames = GameRecentStore.ids.compactMap { byID[$0] }
    }

    private func scheduleSocialRefresh(immediate: Bool = false) {
        socialRefreshTask?.cancel()
        socialRefreshTask = Task { @MainActor in
            if !immediate {
                try? await Task.sleep(nanoseconds: 120_000_000)
            }
            guard !Task.isCancelled, active else { return }
            social = try? await API.shared.feedSocial()
            socialLoaded = true
        }
    }

    private var profileButton: some View {
        Button(action: onOpenProfile) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 13) {
                    Avatar(
                        path: app.me?.avatarPath ?? "",
                        size: AccountSidebarMetrics.avatarSize,
                        radius: AccountSidebarMetrics.avatarSize / 2,
                        circle: true,
                        level: active ? max(0, app.me?.qqLevel ?? 0) : 0
                    )

                    VStack(alignment: .leading, spacing: 4) {
                        Text(app.me?.name ?? Tr("星言用户"))
                            .nicknameStyle(.identity)
                            .font(pf(21, .bold))
                            .foregroundStyle(primaryInk)
                            .lineLimit(1)
                        Text(accountLine)
                            .font(pfStyled(size: 11.5, weight: .medium,
                                           design: .monospaced))
                            .tracking(0.32)
                            .foregroundStyle(tertiaryInk)
                            .lineLimit(1)
                        HStack(spacing: 5.5) {
                            Circle()
                                .fill(app.offline || !realtime.networkAvailable
                                      ? tertiaryInk
                                      : accent)
                                .frame(width: 5.5, height: 5.5)
                            Text(statusText)
                                .font(pf(11.5, .medium))
                                .foregroundStyle(secondaryInk)
                                .lineLimit(1)
                        }
                    }

                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(tertiaryInk.opacity(0.78))
                }

                HStack(spacing: 0) {
                    profileMetric(
                        socialLoaded ? (social?.following ?? 0) : nil,
                        title: Tr("关注")
                    )
                    profileMetric(
                        socialLoaded ? (social?.followers ?? 0) : nil,
                        title: Tr("粉丝")
                    )
                    profileMetric(
                        socialLoaded
                            ? (social?.likes ?? app.me?.moodLikeCount ?? 0)
                            : nil,
                        title: Tr("获赞")
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(cardFill)
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(cardStroke, lineWidth: 0.6)
                    }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(AccountSidebarCardPressStyle())
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .padding(.bottom, 7)
        .accessibilityLabel(Tr("打开个人资料"))
    }

    private func profileMetric(_ value: Int?, title: String) -> some View {
        VStack(spacing: 2) {
            if let value {
                RollingValueText(
                    text: metric(value),
                    font: pf(16, .bold),
                    color: primaryInk,
                    height: 20
                )
                .lineLimit(1)
            } else {
                Text("—")
                    .font(pf(16, .bold))
                    .foregroundStyle(primaryInk)
                    .monospacedDigit()
            }
            Text(title)
                .font(pf(10.5, .medium))
                .foregroundStyle(tertiaryInk)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private func metric(_ value: Int?) -> String {
        guard let value else { return "—" }
        let n = max(0, value)
        if n < 10_000 { return "\(n)" }
        let wan = Double(n) / 10_000
        return (wan >= 10
                ? String(Int(wan.rounded()))
                : String(format: "%.1f", wan)) + "万"
    }

    private var accountSwitchRow: some View {
        actionGroup {
            actionRow(
                title: showAccounts
                    ? Tr("收起账号列表")
                    : Tr("切换账号"),
                symbol: showAccounts
                    ? "chevron.up.circle"
                    : "arrow.left.arrow.right.circle",
                trailing: "\(app.accounts.count)",
                showsChevron: !showAccounts
            ) {
                UISelectionFeedbackGenerator().selectionChanged()
                accountError = ""
                withAnimation(.easeOut(duration: 0.18)) {
                    showAccounts.toggle()
                }
            }
        }
        .padding(.bottom, 3)
    }

    private var inlineAccountSwitcher: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                sectionTitle(Tr("选择账号"))
                actionGroup {
                    ForEach(app.accounts) { account in
                        inlineAccountRow(account)
                        if account.id != app.accounts.last?.id {
                            insetRule
                        }
                    }
                }

                if app.accounts.count < AccountStore.maxCount {
                    actionGroup {
                        actionRow(
                            title: Tr("添加账号"),
                            symbol: "person.badge.plus",
                            trailing: "\(app.accounts.count)/\(AccountStore.maxCount)"
                        ) {
                            accountError = ""
                            showAccountLogin = true
                        }
                    }
                    .padding(.top, 8)
                }

                if !accountError.isEmpty {
                    Label(
                        accountError,
                        systemImage: "exclamationmark.circle.fill"
                    )
                    .font(.footnote)
                    .foregroundStyle(danger)
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                }

                if app.accounts.count >= AccountStore.maxCount {
                    Text(Tr("已保存满 5 个身份，新增时请先移除旧账号"))
                        .font(.footnote)
                        .foregroundStyle(tertiaryInk)
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                }
            }
            .padding(.bottom, 18)
        }
        .frame(maxHeight: .infinity)
    }

    @ViewBuilder
    private func inlineAccountRow(_ account: SavedAccount) -> some View {
        let current = account.username == (app.me?.username ?? "")
        let loading = switchingAccount == account.username
        let tokenReady = !AccountStore.token(for: account.username).isEmpty
        if current {
            inlineAccountRowContent(
                account,
                current: true,
                loading: false,
                tokenReady: true
            )
        } else {
            Button {
                switchSidebarAccount(account)
            } label: {
                inlineAccountRowContent(
                    account,
                    current: false,
                    loading: loading,
                    tokenReady: tokenReady
                )
            }
            .buttonStyle(AccountSidebarPressStyle())
            .disabled(!switchingAccount.isEmpty)
            .contextMenu {
                Button(role: .destructive) {
                    AccountStore.remove(username: account.username)
                    app.accounts = AccountStore.load()
                } label: {
                    Label(Tr("从这台设备移除"), systemImage: "trash")
                }
            }
        }
    }

    private func inlineAccountRowContent(
        _ account: SavedAccount,
        current: Bool,
        loading: Bool,
        tokenReady: Bool
    ) -> some View {
        HStack(spacing: 12) {
            Avatar(
                path: account.avatar,
                size: 42,
                radius: UIConfig.avatarCircle ? 21 : 12,
                circle: UIConfig.avatarCircle,
                level: 0
            )

            VStack(alignment: .leading, spacing: 3) {
                Text(inlineAccountName(account))
                    .font(pf(15, .medium))
                    .foregroundStyle(primaryInk)
                    .lineLimit(1)
                Text(
                    current
                        ? Tr("当前账号")
                        : (tokenReady
                            ? account.username
                            : Tr("登录已过期，点击重新登录"))
                )
                .font(.footnote)
                .foregroundStyle(!tokenReady && !current
                                 ? danger
                                 : secondaryInk)
                .lineLimit(1)
            }

            Spacer(minLength: 8)

            if loading {
                ProgressView()
                    .controlSize(.small)
                    .tint(accent)
            } else if current {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(accent)
                    .accessibilityHidden(true)
            } else {
                Image(systemName: "chevron.right")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(tertiaryInk.opacity(0.72))
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 58)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(current ? .isSelected : .isButton)
    }

    private func inlineAccountName(_ account: SavedAccount) -> String {
        let name = account.nickname
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? account.username : name
    }

    private func switchSidebarAccount(_ account: SavedAccount) {
        let current = account.username == (app.me?.username ?? "")
        guard !current, switchingAccount.isEmpty else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        accountError = ""
        let saved = AccountStore.token(for: account.username)
        guard !saved.isEmpty else {
            accountError = Tr("这个账号需要重新登录")
            showAccountLogin = true
            return
        }
        switchingAccount = account.username
        Task { @MainActor in
            let ok = await app.quickLogin(
                token: saved,
                username: account.username,
                switchingAccount: true
            )
            switchingAccount = ""
            if ok {
                UINotificationFeedbackGenerator()
                    .notificationOccurred(.success)
                withAnimation(.easeOut(duration: 0.18)) {
                    showAccounts = false
                }
            } else {
                accountError = Tr("切换失败，请重新登录")
                showAccountLogin = true
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 8) {
            sidebarRule
                .padding(.horizontal, AccountSidebarMetrics.horizontal)
            actionGroup {
                actionRow(
                    title: Tr("帮助与反馈"),
                    symbol: "questionmark.circle"
                ) {
                    route {
                        showFeedback = true
                    }
                }
                insetRule
                actionRow(
                    title: loggingOut ? Tr("正在退出…") : Tr("退出登录"),
                    symbol: "rectangle.portrait.and.arrow.right",
                    destructive: true,
                    showsChevron: false,
                    busy: loggingOut
                ) {
                    guard !loggingOut else { return }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    loggingOut = true
                    Task { @MainActor in
                        await app.logout()
                        loggingOut = false
                        onClose()
                    }
                }
            }
            .padding(.bottom, 6)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        HStack(spacing: 9) {
            Text(title)
                .font(pf(11.5, .semibold))
                .foregroundStyle(secondaryInk)
                .tracking(0.35)
            Rectangle()
                .fill(rule.opacity(0.7))
                .frame(height: 0.5)
        }
        .padding(.horizontal, AccountSidebarMetrics.horizontal)
        .padding(.top, 17)
        .padding(.bottom, 7)
        .frame(height: AccountSidebarMetrics.sectionTitleHeight + 24, alignment: .bottomLeading)
    }

    private func categoryHeader(_ title: String,
                                action: @escaping () -> Void) -> some View {
        HStack(spacing: 9) {
            Text(title)
                .font(pf(11.5, .semibold))
                .foregroundStyle(secondaryInk)
                .tracking(0.35)
            Rectangle()
                .fill(rule.opacity(0.7))
                .frame(height: 0.5)
            Button(action: action) {
                HStack(spacing: 2) {
                    Text(Tr("更多"))
                        .font(pf(11.5, .medium))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8.5, weight: .semibold))
                }
                .foregroundStyle(tertiaryInk)
                .frame(height: 28)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, AccountSidebarMetrics.horizontal)
        .padding(.top, 17)
        .padding(.bottom, 7)
        .frame(height: AccountSidebarMetrics.sectionTitleHeight + 24,
               alignment: .bottomLeading)
    }

    private func actionRow(
        title: String,
        symbol: String,
        trailing: String? = nil,
        destructive: Bool = false,
        showsChevron: Bool = true,
        busy: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(destructive ? danger : secondaryInk)
                    .frame(width: 28, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(
                                destructive
                                    ? danger.opacity(scheme == .dark ? 0.13 : 0.09)
                                    : primaryInk.opacity(scheme == .dark ? 0.075 : 0.05)
                            )
                    )

                Text(title)
                    .font(pf(15, .medium))
                    .foregroundStyle(destructive ? danger : primaryInk)
                    .lineLimit(1)

                Spacer(minLength: 8)

                if busy {
                    ProgressView()
                        .controlSize(.small)
                        .tint(secondaryInk)
                } else if let trailing {
                    Text(trailing)
                        .font(pf(12.5, .medium))
                        .foregroundStyle(tertiaryInk)
                        .monospacedDigit()
                        .padding(.horizontal, 7)
                        .frame(minWidth: 22, minHeight: 20)
                        .background(Capsule().fill(primaryInk.opacity(scheme == .dark ? 0.065 : 0.045)))
                }

                if showsChevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(tertiaryInk.opacity(0.72))
                }
            }
            .padding(.horizontal, 14)
            .frame(height: AccountSidebarMetrics.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(AccountSidebarPressStyle())
    }

    private func actionGroup<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(cardFill)
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(cardStroke, lineWidth: 0.6)
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.horizontal, 12)
    }

    private var insetRule: some View {
        Rectangle()
            .fill(rule.opacity(0.82))
            .frame(height: 0.5)
            .padding(.leading, 56)
            .padding(.trailing, 14)
    }

    private var sidebarRule: some View {
        Rectangle()
            .fill(rule)
            .frame(height: 0.5)
    }

    private func route(_ action: @escaping () -> Void) {
        UISelectionFeedbackGenerator().selectionChanged()
        onClose()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.20, execute: action)
    }
}

private struct AccountSidebarPressStyle: ButtonStyle {
    @Environment(\.colorScheme) private var scheme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                Rectangle().fill(
                    Color.primary.opacity(
                        configuration.isPressed
                            ? (scheme == .dark ? 0.075 : 0.045)
                            : 0
                    )
                )
            )
            .animation(.easeOut(duration: 0.09), value: configuration.isPressed)
    }
}

private struct AccountSidebarCardPressStyle: ButtonStyle {
    @Environment(\.colorScheme) private var scheme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(
                        Color.primary.opacity(
                            configuration.isPressed
                                ? (scheme == .dark ? 0.075 : 0.045)
                                : 0
                        )
                    )
            }
            .scaleEffect(configuration.isPressed ? 0.992 : 1)
            .animation(.easeOut(duration: 0.09), value: configuration.isPressed)
    }
}
