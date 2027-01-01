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
    static let rowHeight: CGFloat = 54
    static let avatarSize: CGFloat = 60
    static let cornerRadius: CGFloat = 28
    static let cardRadius: CGFloat = 18

    static func panelWidth(for containerWidth: CGFloat) -> CGFloat {
        min(maxWidth, max(240, containerWidth - minimumTrailingReveal))
    }

    static func contentPush(for containerWidth: CGFloat) -> CGFloat {
        panelWidth(for: containerWidth)
    }
}

private enum AccountSidebarAtmosphere {
    static let game = Color.dyn(0x367D72, 0x318B7B)
    static let music = Color.dyn(0x9B743B, 0xB97D36)
    static let miniApp = Color.dyn(0x4D6EA8, 0x477EDB)
}

private enum AccountSidebarActionTone: Equatable {
    case neutral
    case accent
    case game
    case music
    case miniApp
    case danger

    func tint(for scheme: ColorScheme) -> Color {
        switch self {
        case .neutral:
            return scheme == .dark
                ? Color.white.opacity(0.78)
                : AppSemanticColor.secondaryText
        case .accent:
            return AppSemanticColor.highlight
        case .game:
            return AccountSidebarAtmosphere.game
        case .music:
            return AccountSidebarAtmosphere.music
        case .miniApp:
            return AccountSidebarAtmosphere.miniApp
        case .danger:
            return AppSemanticColor.danger
        }
    }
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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let isOpen: Bool
    let onClose: () -> Void
    let onOpenProfile: () -> Void

    @GestureState private var dragTranslation: CGFloat = 0

    private var accountScrim: Color {
        scheme == .dark ? Color.black.opacity(0.18) : Color.clear
    }

    private var drawerAnimation: Animation? {
        guard !reduceMotion else { return nil }
        return .interactiveSpring(
            response: XDesign.Motion.control + 0.08,
            dampingFraction: 0.88,
            blendDuration: 0.04
        )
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
                .environment(\.colorScheme, scheme)
                .offset(x: isOpen ? dragTranslation : -width - 24)
                .scaleEffect(
                    isOpen ? 1 : 0.985,
                    anchor: .leading
                )
                .opacity(isOpen ? 1 : 0.92)
                .shadow(
                    color: .black.opacity(scheme == .dark ? 0.32 : 0.13),
                    radius: 24,
                    x: 8,
                    y: 0
                )
                .shadow(
                    color: .black.opacity(scheme == .dark ? 0.20 : 0.07),
                    radius: 4,
                    x: 1,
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
        .animation(drawerAnimation, value: isOpen)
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
    private var sidebarBase: Color {
        Color.dyn(0xF7F5F2, 0x151517)
    }
    private var panelTint: Color {
        scheme == .dark
            ? Color(hex: 0x151517).opacity(0.94)
            : Color(hex: 0xF7F5F2).opacity(0.94)
    }
    private var sidebarWallpaperPath: String {
        let value = effectiveGlobalChatBackground(app.me?.chatBackground)
        if value.isEmpty || value == "auto" {
            return effectiveDefaultChatBackground(app.defaultChatBackground)
        }
        return normalizedChatBackground(value)
    }
    private var cardFill: Color {
        Color.dyn(0xFFFFFC, 0x1E1F22)
    }
    private var cardStroke: Color {
        scheme == .dark
            ? Color.white.opacity(0.055)
            : Color.black.opacity(0.045)
    }
    private var panelSheen: LinearGradient {
        LinearGradient(
            stops: [
                .init(
                    color: scheme == .dark
                        ? Color.white.opacity(0.055)
                        : Color.white.opacity(0.32),
                    location: 0
                ),
                .init(color: .clear, location: 0.42),
                .init(
                    color: scheme == .dark
                        ? Color.black.opacity(0.075)
                        : Color.black.opacity(0.018),
                    location: 1
                )
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    private var cardSheen: LinearGradient {
        LinearGradient(
            stops: [
                .init(
                    color: scheme == .dark
                        ? Color.white.opacity(0.060)
                        : Color.white.opacity(0.74),
                    location: 0
                ),
                .init(color: .clear, location: 0.48),
                .init(
                    color: scheme == .dark
                        ? Color.black.opacity(0.11)
                        : Color.black.opacity(0.028),
                    location: 1
                )
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
    private var cardShadow: Color {
        scheme == .dark
            ? Color.black.opacity(0.14)
            : Color.black.opacity(0.035)
    }
    private var panelRim: Color {
        scheme == .dark
            ? Color.white.opacity(0.075)
            : Color.black.opacity(0.050)
    }

    @ViewBuilder
    private var sidebarWallpaperGhost: some View {
        let path = sidebarWallpaperPath
        if let solid = renderedChatBackgroundSolidColor(
            path,
            dark: scheme == .dark
        ) {
            solid
        } else if !path.isEmpty {
            RemoteImage(
                path: path,
                mode: .fill,
                maxSide: chatWallpaperDecodeSide(),
                usesWallpaperCache: true
            )
            .id(path)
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

    private var statusTint: Color {
        app.offline || !realtime.networkAvailable
            ? tertiaryInk
            : accent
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
                accountList
            }

            footer
        }
        .padding(.top, max(4, L.safeTop))
        .padding(.bottom, max(4, L.safeBottom))
        .background {
            ZStack {
                sidebarBase
                NativeFrostedHeaderMaterial(chrome: false)
                    .opacity(scheme == .dark ? 0.06 : 0.12)
                sidebarWallpaperGhost
                    .opacity(scheme == .dark ? 0.035 : 0.055)
                    .saturation(scheme == .dark ? 0.34 : 0.54)
                    .contrast(scheme == .dark ? 0.90 : 0.94)
                    .allowsHitTesting(false)
                panelTint
                Rectangle()
                    .fill(panelSheen)
                    .allowsHitTesting(false)
            }
        }
        .clipShape(AccountSidebarShape())
        .overlay {
            AccountSidebarShape()
                .stroke(panelRim, lineWidth: 0.5)
                .padding(0.25)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(rule.opacity(scheme == .dark ? 0.72 : 0.52))
                .frame(width: 0.5)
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
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text("星言")
                    .font(systemTextFont(
                        28,
                        .semibold,
                        relativeTo: .title2
                    ))
                    .tracking(-0.35)
                    .foregroundStyle(primaryInk)
                Text(Tr("账号与设置"))
                    .font(systemTextFont(
                        13,
                        .regular,
                        relativeTo: .subheadline
                    ))
                    .foregroundStyle(secondaryInk)
            }
            Spacer(minLength: 8)
            SidebarThemeSwitch()
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(primaryInk)
                    .frame(width: 38, height: 38)
                    .background {
                        NativeGlassControlMaterial(
                            shape: AnyShape(Circle()),
                            interactive: true
                        )
                    }
                    .clipShape(Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("关闭"))
        }
        .padding(.horizontal, AccountSidebarMetrics.horizontal)
        .padding(.top, 4)
        .frame(height: 58)
    }

    private func categoryGlyph(_ symbol: String, tint: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(tint)

            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(
                    Color.white.opacity(scheme == .dark ? 0.20 : 0.34),
                    lineWidth: 0.6
                )

            Image(systemName: symbol)
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.98))
        }
        .frame(width: 32, height: 32)
        .shadow(
            color: tint.opacity(scheme == .dark ? 0.20 : 0.16),
            radius: 4,
            y: 1.5
        )
        .accessibilityHidden(true)
    }

    private var accountList: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                sectionTitle(Tr("最近使用"))
                recentActivityGroup

                sectionTitle(Tr("快捷"))
                actionGroup {
                    actionRow(
                        title: Tr("我的二维码"),
                        symbol: "qrcode",
                        tone: .accent
                    ) {
                        route {
                            showQR = true
                        }
                    }
                    insetRule
                    actionRow(
                        title: Tr("收藏"),
                        symbol: "star",
                        tone: .music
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
                        tone: .game,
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
                        symbol: "iphone.gen3",
                        tone: .miniApp
                    ) {
                        route {
                            showDevices = true
                        }
                    }
                    insetRule
                    actionRow(
                        title: Tr("设置"),
                        symbol: "gearshape",
                        tone: .neutral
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

    private var recentActivityGroup: some View {
        VStack(spacing: 0) {
            playedGamesPanel
            if !musicLibrary.recents.isEmpty {
                insetRule
                listenedMusicPanel
            }
            if !recentMiniApps.isEmpty {
                insetRule
                recentMiniAppsPanel
            }
        }
        .background(
            ZStack {
                RoundedRectangle(
                    cornerRadius: AccountSidebarMetrics.cardRadius,
                    style: .continuous
                )
                .fill(cardFill)
                RoundedRectangle(
                    cornerRadius: AccountSidebarMetrics.cardRadius,
                    style: .continuous
                )
                .fill(cardSheen)
            }
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: AccountSidebarMetrics.cardRadius,
                style: .continuous
            )
            .stroke(cardStroke, lineWidth: 0.5)
            .allowsHitTesting(false)
        }
        .clipShape(
            RoundedRectangle(
                cornerRadius: AccountSidebarMetrics.cardRadius,
                style: .continuous
            )
        )
        .shadow(color: cardShadow, radius: 2, y: 1)
        .padding(.horizontal, AccountSidebarMetrics.horizontal)
    }

    private var playedGamesPanel: some View {
        let displayedGames = recentGames.isEmpty
            ? Array(gameCatalog.prefix(3))
            : Array(recentGames.prefix(3))
        return HStack(spacing: 6) {
            Button {
                route { showGames = true }
            } label: {
                HStack(spacing: 8) {
                    categoryGlyph(
                        "gamecontroller.fill",
                        tint: AccountSidebarAtmosphere.game
                    )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(recentGames.isEmpty
                             ? Tr("热门游戏")
                             : Tr("常玩"))
                            .font(systemTextFont(
                                17,
                                .regular,
                                relativeTo: .body
                            ))
                            .foregroundStyle(primaryInk)
                            .lineLimit(1)
                        Text(recentGames.isEmpty
                             ? (displayedGames.isEmpty
                                ? Tr("探索游戏")
                                : Tr("热门推荐"))
                             : "\(recentGames.count) " + Tr("款常玩"))
                            .font(systemTextFont(
                                13,
                                .regular,
                                relativeTo: .footnote
                            ))
                            .foregroundStyle(secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(AccountSidebarPressStyle())

            HStack(spacing: 2) {
                ForEach(displayedGames) { game in
                    Button {
                        route {
                            GameRecentStore.record(game.id)
                            recentGames.removeAll { $0.id == game.id }
                            recentGames.insert(game, at: 0)
                            launchedGame = game
                        }
                    } label: {
                        sidebarGameIcon(game)
                            .frame(width: 34, height: 46)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(AccountSidebarPreviewPressStyle())
                    .accessibilityLabel(game.name)
                }
            }

            Button {
                route { showGames = true }
            } label: {
                ZStack {
                    NativeUltraThinFrostedSurface(
                        shape: AnyShape(Circle()),
                        showsEdge: true
                    )
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(secondaryInk)
                }
                .frame(width: 28, height: 28)
                .frame(width: 28, height: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(AccountSidebarPressStyle())
            .accessibilityLabel(Tr("更多"))
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 60)
    }

    private func sidebarGameIcon(_ game: MiniApp) -> some View {
        MiniAppArtwork(app: game, preferIcon: true, emojiSize: 14)
        .frame(width: 30, height: 30)
        .background(AccountSidebarAtmosphere.game.opacity(
            scheme == .dark ? 0.20 : 0.12
        ))
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(
                    Color.white.opacity(scheme == .dark ? 0.12 : 0.42),
                    lineWidth: 0.5
                )
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.24 : 0.08),
            radius: 3,
            y: 1.5
        )
    }

    private var listenedMusicPanel: some View {
        let recents = Array(musicLibrary.recents.prefix(3))
        return HStack(spacing: 6) {
            Button {
                route { showMusic = true }
            } label: {
                HStack(spacing: 8) {
                    categoryGlyph(
                        "waveform",
                        tint: AccountSidebarAtmosphere.music
                    )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(Tr("常听"))
                            .font(systemTextFont(
                                17,
                                .regular,
                                relativeTo: .body
                            ))
                            .foregroundStyle(primaryInk)
                            .lineLimit(1)
                        Text(recents.isEmpty
                             ? Tr("打开音乐")
                             : "\(recents.count) " + Tr("首常听"))
                            .font(systemTextFont(
                                13,
                                .regular,
                                relativeTo: .footnote
                            ))
                            .foregroundStyle(secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(AccountSidebarPressStyle())

            HStack(spacing: 2) {
                ForEach(recents) { recent in
                    Button {
                        playRecentMusic(recent)
                    } label: {
                        sidebarMusicCover(recent)
                            .frame(width: 34, height: 46)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(AccountSidebarPreviewPressStyle())
                    .accessibilityLabel(recent.title)
                }
            }

            Button {
                route { showMusic = true }
            } label: {
                ZStack {
                    NativeUltraThinFrostedSurface(
                        shape: AnyShape(Circle()),
                        showsEdge: true
                    )
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(secondaryInk)
                }
                .frame(width: 28, height: 28)
                .frame(width: 28, height: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(AccountSidebarPressStyle())
            .accessibilityLabel(Tr("更多"))
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 60)
    }

    private func sidebarMusicCover(_ recent: MusicRecent) -> some View {
        ZStack {
            MusicCover(path: recent.cover ?? "",
                       size: 30,
                       radius: 9,
                       seed: recent.artworkSeed)
            if musicPlayer.current?.id == recent.id && musicPlayer.playing {
                Image(systemName: "waveform")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.34),
                            radius: 2,
                            y: 1)
            }
        }
        .frame(width: 30, height: 30)
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.24 : 0.08),
            radius: 3,
            y: 1.5
        )
        .overlay {
            if musicPlayer.current?.id == recent.id {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(AppSemanticColor.highlight, lineWidth: 1.1)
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
        return HStack(spacing: 6) {
            Button {
                route { showMiniApps = true }
            } label: {
                HStack(spacing: 8) {
                    categoryGlyph(
                        "square.grid.2x2.fill",
                        tint: AccountSidebarAtmosphere.miniApp
                    )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(Tr("小程序"))
                            .font(systemTextFont(
                                17,
                                .regular,
                                relativeTo: .body
                            ))
                            .foregroundStyle(primaryInk)
                            .lineLimit(1)
                        Text(recents.isEmpty
                             ? Tr("打开小程序")
                             : "\(recents.count) " + Tr("个小程序"))
                            .font(systemTextFont(
                                13,
                                .regular,
                                relativeTo: .footnote
                            ))
                            .foregroundStyle(secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(AccountSidebarPressStyle())

            HStack(spacing: 2) {
                ForEach(recents) { mini in
                    Button {
                        route {
                            MiniAppRecentStore.record(mini.id)
                            app.launchMiniApp(mini)
                        }
                    } label: {
                        sidebarMiniAppIcon(mini)
                            .frame(width: 34, height: 46)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(AccountSidebarPreviewPressStyle())
                    .accessibilityLabel(mini.name)
                }
            }

            Button {
                route { showMiniApps = true }
            } label: {
                ZStack {
                    NativeUltraThinFrostedSurface(
                        shape: AnyShape(Circle()),
                        showsEdge: true
                    )
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(secondaryInk)
                }
                .frame(width: 28, height: 28)
                .frame(width: 28, height: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(AccountSidebarPressStyle())
            .accessibilityLabel(Tr("更多"))
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 60)
    }

    private func sidebarMiniAppIcon(_ mini: MiniApp) -> some View {
        MiniAppArtwork(app: mini, preferIcon: true, emojiSize: 14)
        .frame(width: 30, height: 30)
        .background(AccountSidebarAtmosphere.miniApp.opacity(
            scheme == .dark ? 0.18 : 0.10
        ))
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(
                    Color.white.opacity(scheme == .dark ? 0.12 : 0.42),
                    lineWidth: 0.5
                )
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.24 : 0.08),
            radius: 3,
            y: 1.5
        )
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
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 12) {
                    profileAvatar

                    VStack(alignment: .leading, spacing: 2) {
                        Text(app.me?.name ?? Tr("星言用户"))
                            .nicknameStyle(.identity)
                            .font(systemTextFont(
                                20,
                                .semibold,
                                relativeTo: .title3
                            ))
                            .foregroundStyle(primaryInk)
                            .lineLimit(1)
                        Text(accountLine)
                            .font(systemTextFont(
                                13,
                                .regular,
                                relativeTo: .subheadline
                            ))
                            .foregroundStyle(secondaryInk)
                            .lineLimit(1)
                        HStack(spacing: 5) {
                            Circle()
                                .fill(statusTint)
                                .frame(width: 6, height: 6)
                            Text(statusText)
                                .font(systemTextFont(
                                    11.5,
                                    .medium,
                                    relativeTo: .caption1
                                ))
                                .foregroundStyle(secondaryInk)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 7)
                        .frame(height: 22)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.primary.opacity(
                                    scheme == .dark ? 0.060 : 0.045
                                ))
                        )
                        .overlay {
                            Capsule(style: .continuous)
                                .stroke(
                                    cardStroke.opacity(0.80),
                                    lineWidth: 0.5
                                )
                        }
                    }

                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(tertiaryInk.opacity(0.55))
                }
                .padding(.bottom, 12)

                Rectangle()
                    .fill(rule.opacity(0.72))
                    .frame(height: 0.5)

                HStack(spacing: 0) {
                    profileMetric(
                        socialLoaded ? (social?.following ?? 0) : nil,
                        title: Tr("关注")
                    )
                    profileMetricDivider
                    profileMetric(
                        socialLoaded ? (social?.followers ?? 0) : nil,
                        title: Tr("粉丝")
                    )
                    profileMetricDivider
                    profileMetric(
                        socialLoaded
                            ? (social?.likes ?? app.me?.moodLikeCount ?? 0)
                            : nil,
                        title: Tr("获赞")
                    )
                }
                .padding(.top, 12)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background {
                ZStack {
                    RoundedRectangle(
                        cornerRadius: AccountSidebarMetrics.cardRadius,
                        style: .continuous
                    )
                    .fill(cardFill)
                    RoundedRectangle(
                        cornerRadius: AccountSidebarMetrics.cardRadius,
                        style: .continuous
                    )
                    .fill(cardSheen)
                }
            }
            .overlay {
                RoundedRectangle(
                    cornerRadius: AccountSidebarMetrics.cardRadius,
                    style: .continuous
                )
                .stroke(cardStroke, lineWidth: 0.5)
                .allowsHitTesting(false)
            }
            .clipShape(
                RoundedRectangle(
                    cornerRadius: AccountSidebarMetrics.cardRadius,
                    style: .continuous
                )
            )
            .shadow(color: cardShadow, radius: 2.5, y: 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(AccountSidebarCardPressStyle())
        .padding(.horizontal, AccountSidebarMetrics.horizontal)
        .padding(.top, 2)
        .padding(.bottom, 4)
        .accessibilityLabel(Tr("打开个人资料"))
    }

    private var profileAvatar: some View {
        ZStack {
            NativeUltraThinFrostedSurface(
                shape: AnyShape(Circle()),
                showsEdge: false
            )
            Avatar(
                path: app.me?.avatarPath ?? "",
                size: AccountSidebarMetrics.avatarSize,
                radius: AccountSidebarMetrics.avatarSize / 2,
                circle: true,
                level: 0
            )
            .overlay {
                Circle()
                    .strokeBorder(
                        Color.white.opacity(
                            scheme == .dark ? 0.20 : 0.66
                        ),
                        lineWidth: 0.8
                    )
            }
        }
        .frame(
            width: AccountSidebarMetrics.avatarSize + 8,
            height: AccountSidebarMetrics.avatarSize + 8
        )
        .clipShape(Circle())
        .overlay {
            Circle()
                .stroke(
                    scheme == .dark
                        ? Color.white.opacity(0.12)
                        : Color.black.opacity(0.06),
                    lineWidth: 0.5
                )
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.30 : 0.10),
            radius: 5,
            y: 2
        )
    }

    private func profileMetric(_ value: Int?, title: String) -> some View {
        VStack(spacing: 2) {
            if let value {
                RollingValueText(
                    text: metric(value),
                    font: systemTextFont(
                        15,
                        .semibold,
                        relativeTo: .subheadline
                    ),
                    color: primaryInk,
                    height: 19
                )
                .lineLimit(1)
            } else {
                Text("—")
                    .font(systemTextFont(
                        15,
                        .semibold,
                        relativeTo: .subheadline
                    ))
                    .foregroundStyle(primaryInk)
                    .monospacedDigit()
            }
            Text(title)
                .font(systemTextFont(
                    12,
                    .regular,
                    relativeTo: .caption1
                ))
                .foregroundStyle(tertiaryInk)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private var profileMetricDivider: some View {
        Rectangle()
            .fill(rule.opacity(0.58))
            .frame(width: 0.5, height: 24)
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
                tone: .miniApp,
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
                            tone: .accent,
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

    private func sectionTitle(_ title: String) -> some View {
        HStack(spacing: 0) {
            Text(title)
                .font(systemTextFont(
                    13,
                    .semibold,
                    relativeTo: .footnote
                ))
                .foregroundStyle(secondaryInk)
                .textCase(nil)
            Spacer(minLength: 0)
        }
        .frame(height: 30, alignment: .bottomLeading)
        .padding(.top, 16)
        .padding(.horizontal, AccountSidebarMetrics.horizontal)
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
                size: 44,
                radius: UIConfig.avatarCircle ? 22 : 12,
                circle: UIConfig.avatarCircle,
                level: 0
            )

            VStack(alignment: .leading, spacing: 3) {
                Text(inlineAccountName(account))
                    .font(systemTextFont(
                        17,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(primaryInk)
                    .lineLimit(1)
                Text(
                    current
                        ? Tr("当前账号")
                        : (tokenReady
                            ? account.username
                            : Tr("登录已过期，点击重新登录"))
                )
                .font(systemTextFont(
                    13,
                    .regular,
                    relativeTo: .footnote
                ))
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
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tertiaryInk.opacity(0.55))
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 60)
        .background {
            if current {
                accent.opacity(scheme == .dark ? 0.12 : 0.075)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(current ? .isSelected : .isButton)
    }

    private func inlineAccountName(_ account: SavedAccount) -> String {
        let name = account.nickname
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty { return name }
        if let cached = AppState.cachedUser(username: account.username) {
            let cachedName = (cached.nickname ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !cachedName.isEmpty { return cachedName }
        }
        return account.username
    }

    private func switchSidebarAccount(_ account: SavedAccount) {
        let current = account.username == (app.me?.username ?? "")
        guard !current, switchingAccount.isEmpty else { return }
        SystemHaptics.light()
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
                SystemHaptics.success()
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
                    symbol: "questionmark.circle",
                    tone: .accent
                ) {
                    route {
                        showFeedback = true
                    }
                }
                insetRule
                actionRow(
                    title: loggingOut ? Tr("正在退出…") : Tr("退出登录"),
                    symbol: "rectangle.portrait.and.arrow.right",
                    tone: .danger,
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

    private func actionRow(
        title: String,
        symbol: String,
        tone: AccountSidebarActionTone = .neutral,
        trailing: String? = nil,
        destructive: Bool = false,
        showsChevron: Bool = true,
        busy: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                sidebarActionGlyph(
                    symbol,
                    tone: destructive ? .danger : tone
                )

                Text(title)
                    .font(systemTextFont(
                        17,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(destructive ? danger : primaryInk)
                    .lineLimit(1)

                Spacer(minLength: 8)

                if busy {
                    ProgressView()
                        .controlSize(.small)
                        .tint(secondaryInk)
                } else if let trailing {
                    Text(trailing)
                        .font(systemTextFont(
                            15,
                            .regular,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(tertiaryInk)
                        .monospacedDigit()
                }

                if showsChevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(tertiaryInk.opacity(0.55))
                }
            }
            .padding(.horizontal, 16)
            .frame(height: AccountSidebarMetrics.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(AccountSidebarPressStyle())
    }

    private func sidebarActionGlyph(
        _ symbol: String,
        tone: AccountSidebarActionTone
    ) -> some View {
        let tint = tone.tint(for: scheme)
        return ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(
                    tint.opacity(
                        scheme == .dark
                            ? (tone == .neutral ? 0.10 : 0.19)
                            : (tone == .neutral ? 0.065 : 0.11)
                    )
                )
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(
                    Color.white.opacity(
                        scheme == .dark ? 0.065 : 0.40
                    ),
                    lineWidth: 0.5
                )
            Image(systemName: symbol)
                .symbolRenderingMode(.hierarchical)
                .font(.system(size: 16.5, weight: .medium))
                .foregroundStyle(tint)
        }
        .frame(width: 28, height: 28)
        .shadow(
            color: tint.opacity(scheme == .dark ? 0.14 : 0.08),
            radius: 2.5,
            y: 1
        )
        .accessibilityHidden(true)
    }

    private func actionGroup<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .background {
            ZStack {
                RoundedRectangle(
                    cornerRadius: AccountSidebarMetrics.cardRadius,
                    style: .continuous
                )
                .fill(cardFill)
                RoundedRectangle(
                    cornerRadius: AccountSidebarMetrics.cardRadius,
                    style: .continuous
                )
                .fill(cardSheen)
            }
        }
        .overlay {
            RoundedRectangle(
                cornerRadius: AccountSidebarMetrics.cardRadius,
                style: .continuous
            )
            .stroke(cardStroke, lineWidth: 0.5)
            .allowsHitTesting(false)
        }
        .clipShape(
            RoundedRectangle(
                cornerRadius: AccountSidebarMetrics.cardRadius,
                style: .continuous
            )
        )
        .shadow(color: cardShadow, radius: 2, y: 1)
        .padding(.horizontal, AccountSidebarMetrics.horizontal)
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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
            .brightness(
                configuration.isPressed
                    ? (scheme == .dark ? 0.055 : 0.020)
                    : 0
            )
            .scaleEffect(
                configuration.isPressed && !reduceMotion ? 0.994 : 1
            )
            .animation(
                reduceMotion
                    ? nil
                    : (configuration.isPressed
                        ? .easeOut(duration: 0.06)
                        : .interactiveSpring(
                            response: 0.30,
                            dampingFraction: 0.72,
                            blendDuration: 0.04
                        )),
                value: configuration.isPressed
            )
    }
}

private struct AccountSidebarCardPressStyle: ButtonStyle {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(
                configuration.isPressed
                    ? (scheme == .dark ? 0.055 : 0.022)
                    : 0
            )
            .opacity(configuration.isPressed ? 0.90 : 1)
            .scaleEffect(
                configuration.isPressed && !reduceMotion ? 0.985 : 1
            )
            .animation(
                reduceMotion
                    ? nil
                    : (configuration.isPressed
                        ? .easeOut(duration: 0.06)
                        : .interactiveSpring(
                            response: 0.34,
                            dampingFraction: 0.72,
                            blendDuration: 0.04
                        )),
                value: configuration.isPressed
            )
    }
}

private struct AccountSidebarPreviewPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(
                configuration.isPressed && !reduceMotion ? 0.91 : 1
            )
            .opacity(configuration.isPressed ? 0.76 : 1)
            .animation(
                reduceMotion
                    ? nil
                    : (configuration.isPressed
                        ? .easeOut(duration: 0.06)
                        : .interactiveSpring(
                            response: 0.28,
                            dampingFraction: 0.66,
                            blendDuration: 0.04
                        )),
                value: configuration.isPressed
            )
    }
}
