import SwiftUI
import UIKit
import AVFoundation
import XingyanMusicFeature
import XingyanVideoFeature

struct MainTabView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tab = 0
    @State private var lastNonVideoTab = 0
    @State private var mountedTabs: Set<Int> = [0]
    @State private var shownCrash = false
    @State private var showAccountSidebar = false
    @State private var showUnreadAggregate = false
    @State private var shortcutScannerPresented = false
    @State private var lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var thermalState = ProcessInfo.processInfo.thermalState
    @State private var dockVideoPreview: FeedItem?
    @State private var dockVideoPreviewVisible = false
    @State private var dockVideoPreviewTask: Task<Void, Never>?
    @State private var dockVideoPreviewHeld = false

    @ObservedObject private var lang = LangStore.shared

    @ObservedObject private var musicSheet = MusicSheet.shared
    @ObservedObject private var musicDock = MusicDockState.shared
    @StateObject private var festival = FestivalCenter.shared

    @ObservedObject private var mallSheet = MallSheet.shared
    @State private var rootViewportSize = CGSize(
        width: L.width,
        height: L.height
    )

    /// Mount the destination in the same SwiftUI transaction as the selection
    /// change. Updating `tab` first leaves an empty Color.clear frame until the
    /// onChange callback inserts the tab, which makes every first visit look
    /// like a network/load delay and builds the page one frame late.
    private func selectTab(_ next: Int) {
        guard (0..<5).contains(next) else { return }
        mountedTabs.insert(next)
        guard tab != next else { return }
        if tab != 2 {
            lastNonVideoTab = tab
        }
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            tab = next
        }
    }

    private var unreadTotal: Int {
        app.unreadForIcon
    }

    private var mutedOnlyUnread: Bool {
        unreadTotal == 0 && app.chats.contains { $0.muted == true && ($0.unread ?? 0) > 0 }
    }

    private var effectiveScheme: ColorScheme {
        scheme
    }

    private var tabAvatarPath: String {
        let current = app.me?.avatarPath ?? ""
        return current.isEmpty ? app.lastAvatar : current
    }

    private var rootTabBarHeight: CGFloat {
        return usesPadNavigation ? 0 : SolidNativeTabBar.standardHeight
    }

    private var rootTabBackdrop: Color {
        let dark = AppCanvas.isDark(
            appearance: app.appearance,
            scheme: scheme
        )
        if tab == 0 {
            if let current = festival.current {
                return current.theme.rowSurface(dark: dark)
            }
            return dark
                ? Color(hex: 0x101012)
                : C.chatsRowBg
        }
        if tab != 2, let current = festival.current {
            return current.theme.canvas(
                dark: dark
            )
        }
        if dark {
            return tab == 2
                ? Color(hex: 0x151517)
                : Color(hex: 0x101012)
        }
        return C.pageBg
    }

    private var rootTabBarBottomGap: CGFloat {
        min(17, max(8, L.safeBottom * 0.5))
    }

    private var rootTabBarLeadingInset: CGFloat {
        max(
            XDesign.Layout.dockInset(for: L.referenceWidth),
            L.safeLeft + XDesign.Layout.dockSafeAreaGap
        )
    }

    private var rootTabBarTrailingInset: CGFloat {
        max(
            XDesign.Layout.dockInset(for: L.referenceWidth),
            L.safeRight + XDesign.Layout.dockSafeAreaGap
        )
    }

    private var rootTabBarVisible: Bool {
        !usesPadNavigation
            && !app.tabBarHidden
            && app.openChat == nil
            && app.openMiniApp == nil
            && !musicSheet.open
            && tab != 2
    }

    private var usesPadNavigation: Bool {
        (DeviceAdaptiveCapabilities.isPad
            && horizontalSizeClass == .regular)
            || (rootViewportSize.width > rootViewportSize.height
                && rootViewportSize.width >= 600)
    }

    private func synchronizeRootViewport(_ size: CGSize) {
        guard size.width > 1, size.height > 1 else { return }
        let changed =
            abs(rootViewportSize.width - size.width) > 0.5
            || abs(rootViewportSize.height - size.height) > 0.5
        guard changed else { return }
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            rootViewportSize = size
        }
    }

    private var rootPadNavigationVisible: Bool {
        usesPadNavigation
            && app.openMiniApp == nil
            && app.scanWebURL == nil
            && app.nearbyDropInvite == nil
            && !musicSheet.open
            && !mallSheet.open
            && !shortcutScannerPresented
            && tab != 2
    }

    private var padNavigationContentInset: CGFloat {
        rootPadNavigationVisible
            ? DeviceAdaptiveMetrics.padRailWidth + max(0, L.safeLeft)
            : 0
    }

    private var rootLandscapeActive: Bool {
        true
    }

    private var rootLandscapeSignature: String {
        [
            String(tab),
            app.openMiniApp == nil ? "1" : "0",
            app.scanWebURL == nil ? "1" : "0",
            app.nearbyDropInvite == nil ? "1" : "0",
            musicSheet.open ? "1" : "0",
            mallSheet.open ? "1" : "0",
            shortcutScannerPresented ? "1" : "0",
            showAccountSidebar ? "1" : "0"
        ].joined(separator: "|")
    }

    private func syncRootLandscape() {
        PushCenter.setRootLandscape(rootLandscapeActive)
    }

    private var ambientMotionAllowed: Bool {
        scenePhase == .active
            && !reduceMotion
            && !lowPowerMode
            && thermalState != .serious
            && thermalState != .critical
    }

    @ViewBuilder
    private func mountedTab<Content: View>(
        _ index: Int,
        @ViewBuilder content: () -> Content
    ) -> some View {
        Group {
            if mountedTabs.contains(index) {
                content()
            } else {
                Color.clear
            }
        }
        .opacity(tab == index ? 1 : 0)
        .allowsHitTesting(tab == index)
        .accessibilityHidden(tab != index)
        .zIndex(tab == index ? 1 : 0)
        .environment(\.deviceNavigationTab, index)
        .environment(\.deviceNavigationTabIsActive, tab == index)
        .statusBarHidden(false)
        .environment(\.surfaceMotionActive, ambientMotionAllowed && tab == index)
    }

    private var tabRootStack: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                mountedTab(0) { ChatsView() }
                mountedTab(1) { ContactsView(initialContacts: app.contacts) }
                mountedTab(2) {
                    VideoTabView(
                        active: tab == 2,
                        onExit: { selectTab(lastNonVideoTab) }
                    )
                }
                mountedTab(3) { StarWorldSystemView(embedded: true, active: tab == 3) }
                mountedTab(4) { MeView() }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.leading, padNavigationContentInset)

            if rootPadNavigationVisible {
                DeviceNavigationRail(
                    selection: tab,
                    unreadChats: unreadTotal,
                    contactsDot: app.showDot(
                        "contacts",
                        auto: app.friendRequests > 0
                    ),
                    worldDot: app.showDot(
                        "discover",
                        auto: app.momentsUnread > 0
                    ),
                    avatarPath: tabAvatarPath,
                    onVideoPreview: handleVideoDockPreview,
                    onUnreadLongPress: {
                        showUnreadAggregate = true
                    },
                    onSelect: { selectTab($0) }
                )
                .padding(.leading, max(0, L.safeLeft))
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity,
                    alignment: .leading
                )
                .zIndex(25)
            }

            // The native dock sits on top of full-height content so system
            // Liquid Glass samples rows scrolling underneath it, like App Store.
            if rootTabBarVisible {
                rootTabBar
                    .padding(.leading, rootTabBarLeadingInset)
                    .padding(.trailing, rootTabBarTrailingInset)
                    .persistentSystemOverlays(
                        tab == 0 ? .hidden : .automatic
                    )
                    .statusBarHidden(false)
                    .zIndex(20)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(rootTabBackdrop.ignoresSafeArea())
        .ignoresSafeArea(edges: [.horizontal, .bottom])
        .overlay(alignment: .top) {
            if rootTabBarVisible {
                StatusBarTapScrollTop()
                    .frame(height: max(20, L.safeTop))
                    .ignoresSafeArea(edges: .top)
            }
        }
        .offset(x: showAccountSidebar
                ? AccountSidebarMetrics.contentPush(for: L.width)
                : 0)
    }

    @ViewBuilder
    private var rootTabBar: some View {
        if #available(iOS 26.0, *) {
            NativeTabBar(selection: Binding(
                get: { tab },
                set: { selectTab($0) }),
                badge: app.showDot(
                    "chats",
                    auto: unreadTotal > 0
                ) ? unreadTotal : 0,
                contactsDot: app.showDot(
                    "contacts",
                    auto: app.friendRequests > 0
                ),
                momentsDot: app.showDot(
                    "discover",
                    auto: app.momentsUnread > 0
                ),
                meDot: app.showDot("me", auto: false),
                avatarPath: tabAvatarPath,
                onVideoPreview: handleVideoDockPreview,
                onUnreadLongPress: {
                    showUnreadAggregate = true
                }
            )
            .frame(height: NativeTabBar.standardHeight)
            .padding(.bottom, rootTabBarBottomGap)
            .transition(.move(edge: .bottom))
        } else {
            SolidNativeTabBar(selection: Binding(
                get: { tab },
                set: { selectTab($0) }),
                badge: app.showDot(
                    "chats",
                    auto: unreadTotal > 0
                ) ? unreadTotal : 0,
                contactsDot: app.showDot(
                    "contacts",
                    auto: app.friendRequests > 0
                ),
                momentsDot: app.showDot(
                    "discover",
                    auto: app.momentsUnread > 0
                ),
                meDot: app.showDot("me", auto: false),
                avatarPath: tabAvatarPath,
                surface: C.tabBg,
                onVideoPreview: handleVideoDockPreview,
                onUnreadLongPress: {
                    showUnreadAggregate = true
                }
            )
            .frame(height: SolidNativeTabBar.standardHeight)
            .padding(.bottom, rootTabBarBottomGap)
            .transition(.move(edge: .bottom))
        }
    }

    private var baseShell: some View {
        ZStack(alignment: .bottom) {
            tabRootStack
        }
        .background(rootTabBackdrop.ignoresSafeArea())
        .overlay {
            AccountSidebarOverlay(
                isOpen: showAccountSidebar,
                onClose: {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.88)) {
                        showAccountSidebar = false
                    }
                },
                onOpenProfile: { selectTab(4) }
            )
            .environmentObject(app)
            .zIndex(200)
        }
        .overlay {
            MiniPlayerBall(hidden: tab == 0)
                .zIndex(150)
        }
        .overlay(alignment: .bottom) {
            if dockVideoPreviewVisible {
                DockVideoPeekCard(item: dockVideoPreview)
                    .padding(.bottom,
                             rootTabBarHeight
                                + L.safeBottom + 12)
                    .transition(
                        .asymmetric(
                            insertion: .scale(scale: 0.86, anchor: .bottom)
                                .combined(with: .opacity)
                                .combined(with: .offset(y: 12)),
                            removal: .opacity.combined(with: .scale(
                                scale: 0.94,
                                anchor: .bottom
                            ))
                        )
                    )
                    .zIndex(170)
                    .allowsHitTesting(false)
            }
        }
        .overlay {
            FloatingChatPiP(isEnabled: floatingLayerOwnsRoot)
                .environmentObject(app)
                .zIndex(180)
        }
        .overlay(CallOverlay())
        .onReceive(NotificationCenter.default.publisher(for: .chrisOpenAccountSidebar)) { _ in
            guard !showAccountSidebar else { return }
            withAnimation(.spring(response: 0.26, dampingFraction: 0.88)) {
                showAccountSidebar = true
            }
        }
        .sheet(isPresented: Binding(
            get: { CrashCatcher.hasUnseenCrash() && !shownCrash },
            set: { value in
                if !value {
                    shownCrash = true
                    CrashCatcher.acknowledgeCrashNotice()
                }
            }
        )) {
            CrashLogView()
        }
        .sheet(isPresented: $showUnreadAggregate) {
            UnreadAggregateSheet()
                .environmentObject(app)
        }
        .overlay(CallDialogOverlay())
        .overlay(OtherLoginCard().environmentObject(app))
    }

    private var scanShell: some View {
        baseShell
            .sheet(item: $app.payScan) { info in
                PayConfirmPage(target: info, scanText: app.payScanText)
                    .environmentObject(app)
            }
            .sheet(isPresented: Binding(get: { app.scanCardUser != nil },
                                        set: { if !$0 { app.scanCardUser = nil } })) {
                if let user = app.scanCardUser {
                    NavigationStack {
                        ContactCardView(
                            user: user,
                            onOpenChat: { chat in
                                app.scanCardUser = nil
                                app.openChatViaList(chat)
                            },
                            onOpenMoments: { _ in app.scanCardUser = nil }
                        )
                        .environmentObject(app)
                    }
                }
            }
            .fullScreenCover(isPresented: Binding(
                get: { app.scanWebURL != nil },
                set: { if !$0 { app.scanWebURL = nil } }
            )) {
                if let raw = app.scanWebURL,
                   let url = URL(string: raw),
                   let scheme = url.scheme?.lowercased(),
                   scheme == "http" || scheme == "https" {
                    ScannedWebBrowserView(url: url) {
                        app.scanWebURL = nil
                    }
                    .environmentObject(app)
                    .overlay(MiniPlayerBall())
                    .overlay {
                        FloatingChatPiP(isEnabled: app.floatingChat != nil)
                            .environmentObject(app)
                            .zIndex(180)
                    }
                    .overlay(CallOverlay())
                    .overlay(alignment: .top) {
                        InAppGroupNotificationHost(topInset: L.safeTop)
                            .environmentObject(app)
                            .zIndex(190)
                    }
                    .ignoresSafeArea()
                }
            }
            .sheet(isPresented: Binding(
                get: { app.scanTextResult != nil },
                set: { if !$0 { app.scanTextResult = nil } }
            )) {
                if let text = app.scanTextResult {
                    ScannedTextResultView(text: text)
                        .environmentObject(app)
                        .overlay(CallOverlay())
                }
            }
            .fullScreenCover(item: $app.nearbyDropInvite) { invite in
                FaceToFaceFileSheet(rows: [], avatar: "", name: invite.name, mode: .join(invite))
                    .environmentObject(app)
                    .overlay(MiniPlayerBall())
                    .overlay {
                        FloatingChatPiP(isEnabled: app.floatingChat != nil)
                            .environmentObject(app)
                            .zIndex(180)
                    }
                    .overlay(CallOverlay())
                    .overlay(alignment: .top) {
                        InAppGroupNotificationHost(topInset: L.safeTop)
                            .environmentObject(app)
                            .zIndex(190)
                    }
            }
    }

    private var mediaShell: some View {
        scanShell
            .overlay {
                if musicSheet.open && !musicDock.active {
                    MusicPlayingView(onExit: { closeMusicOverlay() })
                        .transition(.move(edge: .bottom))
                        .zIndex(60)
                }
            }
            .systemAnimation(.easeOut(duration: 0.22), value: musicSheet.open)
            .fullScreenCover(item: Binding(
                get: { mallSheet.open ? mallSheet.product : nil },
                set: { if $0 == nil { mallSheet.close() } }
            )) { product in
                DDDetailView(
                    product: product,
                    onCart: { mallSheet.close() },
                    onOpenOther: { mallSheet.product = $0 },
                    onDismiss: { mallSheet.close() }
                )
                .environmentObject(app)
                .overlay {
                    FloatingChatPiP(isEnabled: app.floatingChat != nil)
                        .environmentObject(app)
                        .zIndex(180)
                }
                .overlay(CallOverlay())
                .overlay(alignment: .top) {
                    InAppGroupNotificationHost(topInset: L.safeTop)
                        .environmentObject(app)
                        .zIndex(190)
                }
            }
    }

    private var navigationShell: some View {
        mediaShell
            .fullScreenCover(
                item: $app.openChat,
                onDismiss: { app.openChatCoverDidDismiss() }
            ) { chat in
                NavigationStack {
                    DeferredChatView(chat: chat).environmentObject(app)
                }
                .environmentObject(app)
                .preferredColorScheme(app.preferredScheme)
                .modifier(ChatPresentationBackgroundModifier())
                .overlay(MiniPlayerBall())
                .overlay {
                    if musicSheet.open {
                        MusicPlayingView(onExit: { closeMusicOverlay() })
                            .transition(.move(edge: .bottom))
                            .zIndex(60)
                    }
                }
                .animation(.easeOut(duration: 0.22), value: musicSheet.open)
                .overlay(CallOverlay())
            }
            .fullScreenCover(
                item: $app.openMiniApp,
                onDismiss: { app.miniAppDidClose() }
            ) { game in
                Group {
                    if game.isGame {
                        GameWebPage(game: game).environmentObject(app)
                    } else {
                        MiniAppRuntimeHostView(app: game)
                    }
                }
                    .overlay(MiniPlayerBall())
                    .overlay {
                        FloatingChatPiP(isEnabled: app.floatingChat != nil)
                            .environmentObject(app)
                            .zIndex(180)
                    }
                    .overlay(CallOverlay())
                    .overlay(alignment: .top) {
                        InAppGroupNotificationHost(topInset: L.safeTop)
                            .environmentObject(app)
                            .zIndex(190)
                    }
            }
            .fullScreenCover(isPresented: $shortcutScannerPresented) {
                ScannerView { text in
                    handleScanned(text, app: app)
                }
            }
    }

    private var floatingLayerOwnsRoot: Bool {
        app.openChat == nil
            && app.openMiniApp == nil
            && app.scanWebURL == nil
            && app.nearbyDropInvite == nil
            && !mallSheet.open
    }

    private var eventShell: some View {
        navigationShell
            .onReceive(NotificationCenter.default.publisher(for: .chrisOpenChat)) { note in
            guard let chatId = note.userInfo?["chatId"] as? String, !chatId.isEmpty else { return }
            NotificationRouteQueue.shared.enqueueChat(chatId)
            routePendingNotificationChat()
        }
            .onChange(of: app.wantChatsTab) { value in
                if value {
                    selectTab(0)
                    app.wantChatsTab = false
                }
            }
            .onChange(of: tab) { value in
                mountedTabs.insert(value)
                musicDock.setForegroundTab(value)
            }
            .onChange(of: lang.code) { _ in
                HomeShortcutCenter.refreshShortcuts()
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
                lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
            }
            .onReceive(NotificationCenter.default.publisher(
                for: ProcessInfo.thermalStateDidChangeNotification
            )) { _ in
                thermalState = ProcessInfo.processInfo.thermalState
            }
            .onReceive(NotificationCenter.default.publisher(for: .chrisSwitchMainTab)) { note in
                guard let next = note.userInfo?["tab"] as? Int,
                      (0..<5).contains(next),
                      next != tab else { return }
                SystemHaptics.selection()
                selectTab(next)
            }
            .onReceive(NotificationCenter.default.publisher(for: .chrisOpenPair)) { note in
                guard let code = note.userInfo?["code"] as? String, !code.isEmpty else { return }
                app.pairApproveCode = code
            }
            .onReceive(NotificationCenter.default.publisher(for: .chrisHomeShortcut)) { _ in
                consumeHomeShortcutIfActive()
            }
            .onChange(of: scenePhase) { phase in
                if phase == .active {
                    consumeHomeShortcutIfActive()
                }
            }
            .task {
                while !Task.isCancelled {
                    await app.checkReachability()
                    try? await Task.sleep(nanoseconds: 15_000_000_000)
                }
            }
            .task {
                try? await Task.sleep(nanoseconds: 450_000_000)
                await loadDockVideoPreviewIfNeeded()
            }
            .environment(\.surfaceMotionActive, ambientMotionAllowed)
            .onAppear {
                syncRootLandscape()
                CrashCatcher.note("启动", "7 主界面出现")
                HomeShortcutCenter.refreshShortcuts()
                consumeHomeShortcutIfActive()
            }
            .onChange(of: rootLandscapeSignature) { _ in
                syncRootLandscape()
            }
            .onDisappear {
                PushCenter.setRootLandscape(false)
            }
    }

    private func consumeHomeShortcutIfActive() {
        guard scenePhase == .active,
              let action = HomeShortcutCenter.shared.consumePending() else {
            return
        }
        handleHomeShortcut(action)
    }

    private func closeMusicOverlay() {
        musicSheet.close()
        NotificationCenter.default.post(
            name: .chrisExitMusicRoute,
            object: nil
        )
    }

    private func routePendingNotificationChat() {
        guard let chatId = NotificationRouteQueue.shared.takeChat()
        else { return }
        CrashCatcher.note("推送", "点通知 chatId=" + chatId)
        Task { @MainActor in
            for _ in 0..<40 {
                if UIApplication.shared.applicationState == .active { break }
                try? await Task.sleep(nanoseconds: 200_000_000)
            }
            if app.openChatFromNotification(chatId: chatId) { return }
            await app.loadChats()
            CrashCatcher.note(
                "推送",
                "会话已加载 " + String(app.chats.count) + " 个"
            )
            if !app.openChatFromNotification(chatId: chatId) {
                selectTab(0)
                app.pendingPushChatId = chatId
            }
        }
    }

    private func handleHomeShortcut(_ action: HomeShortcutAction) {
        showUnreadAggregate = false
        shortcutScannerPresented = false
        app.pendingPushChatId = nil
        app.floatingChat = nil
        app.openChat = nil
        app.openMiniApp = nil
        if musicSheet.open { musicSheet.close() }
        if mallSheet.open { mallSheet.close() }

        switch action {
        case .unread:
            selectTab(0)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
                showUnreadAggregate = true
            }
        case .scan:
            selectTab(0)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.40) {
                shortcutScannerPresented = true
            }
        case .moment:
            selectTab(3)
            HomeShortcutCenter.shared.requestMomentComposer()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                NotificationCenter.default.post(
                    name: .chrisOpenMomentRoute,
                    object: nil
                )
            }
        case .contacts:
            selectTab(1)
        }
    }

    private func handleVideoDockPreview(_ active: Bool) {
        dockVideoPreviewHeld = active
        if !active {
            withAnimation(.easeOut(duration: 0.16)) {
                dockVideoPreviewVisible = false
            }
            return
        }
        dockVideoPreviewTask?.cancel()
        dockVideoPreviewTask = Task { @MainActor in
            await loadDockVideoPreviewIfNeeded()
            guard dockVideoPreviewHeld, dockVideoPreview != nil,
                  !Task.isCancelled else { return }
            withAnimation(
                .spring(response: 0.30, dampingFraction: 0.82)
            ) {
                dockVideoPreviewVisible = true
            }
        }
    }

    private func loadDockVideoPreviewIfNeeded(force: Bool = false) async {
        if !force, dockVideoPreview != nil { return }
        guard let feed = try? await API.shared.feed(tab: "recommend") else {
            return
        }
        let myId = app.me?.id ?? ""
        dockVideoPreview = feed.items.first { item in
            !item.playPath.isEmpty
                && item.mine != true
                && item.author?.id != myId
        } ?? feed.items.first { !$0.playPath.isEmpty }
    }

    var body: some View {
        GeometryReader { proxy in
            eventShell
                .onAppear {
                    synchronizeRootViewport(proxy.size)
                    routePendingNotificationChat()
                }
                .onChange(of: proxy.size) { size in
                    synchronizeRootViewport(size)
                }
        }
        .environment(\.colorScheme, effectiveScheme)
    }
}

private struct DockVideoPeekCard: View {
    let item: FeedItem?

    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let width: CGFloat = 142
    private let height: CGFloat = 252

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(hex: 0x101113)

            if let cover = item?.cover, !cover.isEmpty {
                RemoteImage(
                    path: cover,
                    icon: "play.rectangle.fill",
                    mode: .fill,
                    maxSide: 720
                )
            }

            if let item,
               let url = API.shared.assetURL(item.playPath) {
                DockVideoPeekPlayer(
                    url: url,
                    active: scenePhase == .active && !reduceMotion
                )
            }

            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: Color.black.opacity(0.08), location: 0.42),
                    .init(color: Color.black.opacity(0.78), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack {
                HStack(spacing: 5) {
                    HStack(spacing: 3.5) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 7.5, weight: .bold))
                        Text(Tr("热点"))
                            .font(pf(8, .semibold))
                    }
                    .foregroundStyle(.white.opacity(0.96))
                    .padding(.horizontal, 7)
                    .frame(height: 20)
                    .background(
                        Capsule(style: .continuous)
                            .fill(Color.black.opacity(0.28))
                    )

                    Spacer(minLength: 0)

                    Image(systemName: "speaker.slash.fill")
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.86))
                        .frame(width: 20, height: 20)
                        .background(
                            Circle().fill(Color.black.opacity(0.24))
                        )
                }
                .padding(.horizontal, 9)
                .padding(.top, 9)

                Spacer(minLength: 0)

                HStack(alignment: .bottom, spacing: 7) {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 5) {
                            if let path = item?.author?.avatar,
                               !path.isEmpty {
                                RemoteImage(
                                    path: path,
                                    icon: "person.fill",
                                    mode: .fill,
                                    maxSide: 96
                                )
                                .frame(width: 20, height: 20)
                                .clipShape(Circle())
                                .overlay {
                                    Circle().stroke(
                                        Color.white.opacity(0.55),
                                        lineWidth: 0.7
                                    )
                                }
                            }
                            Text("@" + (item?.author?.name ?? Tr("星友")))
                                .font(pf(9.5, .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        Text(item?.desc?.isEmpty == false
                             ? item?.desc ?? ""
                             : Tr("别人正在看的热门视频"))
                            .font(pf(9.5, .regular))
                            .foregroundStyle(.white.opacity(0.86))
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }

                    Spacer(minLength: 0)

                    VStack(spacing: 8) {
                        peekAction("heart.fill", count: item?.likes ?? 0)
                        peekAction(
                            "bubble.right.fill",
                            count: item?.comments ?? 0
                        )
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 21, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            .white.opacity(scheme == .dark ? 0.18 : 0.30),
                            .white.opacity(0.02)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.7
                )
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.34 : 0.24),
            radius: 18,
            y: 8
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Tr("热门视频预览"))
    }

    private func peekAction(_ symbol: String, count: Int) -> some View {
        VStack(spacing: 1.5) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
            Text(count > 999 ? "\(count / 1000)k" : "\(count)")
                .font(pf(7.5, .semibold))
                .monospacedDigit()
        }
        .foregroundStyle(.white.opacity(0.92))
        .shadow(color: .black.opacity(0.38), radius: 1.5, y: 0.5)
    }
}

private final class DockVideoPeekLayerView: UIView {
    override class var layerClass: AnyClass {
        AVPlayerLayer.self
    }

    var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }
}

private struct DockVideoPeekPlayer: UIViewRepresentable {
    let url: URL
    let active: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> DockVideoPeekLayerView {
        let view = DockVideoPeekLayerView()
        view.isUserInteractionEnabled = false
        view.playerLayer.videoGravity = .resizeAspectFill
        view.playerLayer.backgroundColor = UIColor.clear.cgColor
        context.coordinator.load(url: url, in: view, active: active)
        return view
    }

    func updateUIView(_ view: DockVideoPeekLayerView,
                      context: Context) {
        context.coordinator.load(url: url, in: view, active: active)
    }

    static func dismantleUIView(_ view: DockVideoPeekLayerView,
                                coordinator: Coordinator) {
        coordinator.stop()
        view.playerLayer.player = nil
    }

    final class Coordinator {
        private var queue: AVQueuePlayer?
        private var looper: AVPlayerLooper?
        private var currentURL: URL?

        func load(url: URL,
                  in view: DockVideoPeekLayerView,
                  active: Bool) {
            if currentURL != url {
                stop()
                let item = AVPlayerItem(url: url)
                let queue = AVQueuePlayer()
                queue.isMuted = true
                queue.volume = 0
                looper = AVPlayerLooper(
                    player: queue,
                    templateItem: item
                )
                self.queue = queue
                currentURL = url
                view.playerLayer.player = queue
            }
            if active, queue?.timeControlStatus != .playing {
                queue?.play()
            } else if !active {
                queue?.pause()
            }
        }

        func stop() {
            queue?.pause()
            looper?.disableLooping()
            queue?.removeAllItems()
            looper = nil
            queue = nil
            currentURL = nil
        }

        deinit {
            stop()
        }
    }
}

private struct ChatPresentationBackgroundModifier: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 16.4, *) {
            content.presentationBackground(Color.clear)
        } else {
            content
        }
    }
}

private struct StatusBarTapScrollTop: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        let tap = UITapGestureRecognizer(target: context.coordinator,
                                         action: #selector(Coordinator.handleTap(_:)))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    final class Coordinator: NSObject {
        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard gesture.state == .ended,
                  let window = gesture.view?.window else { return }
            SystemHaptics.soft()
            let viewport = window.bounds
            let minimumHeight = viewport.height * 0.42
            var candidates: [(view: UIScrollView, visibleArea: CGFloat)] = []

            func visit(_ view: UIView) {
                if let scroll = view as? UIScrollView,
                   scroll.window === window,
                   !scroll.isHidden,
                   scroll.alpha > 0.05,
                   scroll.bounds.height >= minimumHeight,
                   scroll.contentSize.height > scroll.bounds.height + 16 {
                    let frame = scroll.convert(scroll.bounds, to: window)
                    let visible = frame.intersection(viewport)
                    if !visible.isNull, visible.height > minimumHeight {
                        candidates.append((scroll, visible.width * visible.height))
                    }
                }
                for child in view.subviews { visit(child) }
            }

            visit(window)
            guard let target = candidates.max(by: { $0.visibleArea < $1.visibleArea })?.view else {
                return
            }
            target.setContentOffset(
                CGPoint(x: 0, y: -target.adjustedContentInset.top),
                animated: true
            )
        }
    }
}

private struct SystemTabBarHider: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        DispatchQueue.main.async {
            var responder: UIResponder? = uiView
            while let current = responder {
                if let tabs = current as? UITabBarController {
                    tabs.tabBar.isHidden = true
                    tabs.tabBar.alpha = 0
                    tabs.tabBar.isUserInteractionEnabled = false
                    return
                }
                responder = current.next
            }
        }
    }
}

struct TabBarTouchLayer: UIViewRepresentable {

    var onTap: (CGFloat) -> Void
    var onLongPressBegan: (CGFloat) -> Void
    var onLongPressChanged: (CGFloat) -> Void
    var onLongPressEnded: (CGFloat) -> Void

    var onPressBegan: (CGFloat) -> Void = { _ in }
    var onPressMoved: (CGFloat) -> Void = { _ in }
    var onPressEnded: (CGFloat) -> Void = { _ in }

    var onSlide: (CGFloat) -> Void

    var onSlideEnded: (CGFloat) -> Void
    var minimumPressDuration: TimeInterval? = nil

    final class Coord: NSObject, UIGestureRecognizerDelegate {
        var onTap: (CGFloat) -> Void = { _ in }
        var onBegan: (CGFloat) -> Void = { _ in }
        var onChanged: (CGFloat) -> Void = { _ in }
        var onEnded: (CGFloat) -> Void = { _ in }
        var onPressBegan: (CGFloat) -> Void = { _ in }
        var onPressMoved: (CGFloat) -> Void = { _ in }
        var onPressEnded: (CGFloat) -> Void = { _ in }
        var onSlide: (CGFloat) -> Void = { _ in }
        var onSlideEnded: (CGFloat) -> Void = { _ in }

        private var lastPressEnd = Date.distantPast
        private var slideActive = false

        @objc func handleTap(_ g: UITapGestureRecognizer) {
            guard g.state == .ended, let v = g.view else { return }
            if Date().timeIntervalSince(lastPressEnd) < 0.35 { return }
            onTap(g.location(in: v).x)
        }

        @objc func handlePan(_ g: UIPanGestureRecognizer) {
            guard let v = g.view else { return }
            let x = g.location(in: v).x
            switch g.state {
            case .began, .changed:
                if !slideActive {
                    let translation = g.translation(in: v)
                    guard abs(translation.x) >= 18,
                          abs(translation.x) > abs(translation.y) * 1.25 else {
                        return
                    }
                    slideActive = true
                }
                onSlide(x)
            case .ended, .cancelled, .failed:
                guard slideActive else { return }
                slideActive = false
                onSlideEnded(x)
            default:
                break
            }
        }

        @objc func handlePress(_ g: UILongPressGestureRecognizer) {
            guard let v = g.view else { return }
            let x = g.location(in: v).x
            switch g.state {
            case .began:
                onBegan(x)
            case .changed:
                onChanged(x)
            case .ended, .cancelled, .failed:
                lastPressEnd = Date()
                onEnded(x)
            default:
                break
            }
        }

        @objc func handleQuickPress(_ g: UILongPressGestureRecognizer) {
            guard let v = g.view else { return }
            let x = g.location(in: v).x
            switch g.state {
            case .began:
                onPressBegan(x)
            case .changed:
                onPressMoved(x)
            case .ended, .cancelled, .failed:
                onPressEnded(x)
            default:
                break
            }
        }

        func gestureRecognizer(_ g: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            true
        }
    }

    func makeCoordinator() -> Coord { Coord() }

    func makeUIView(context: Context) -> UIView {
        let v = UIView()
        v.backgroundColor = .clear
        v.isUserInteractionEnabled = true

        let tap = UITapGestureRecognizer(target: context.coordinator,
                                         action: #selector(Coord.handleTap(_:)))
        v.addGestureRecognizer(tap)

        let quickPress = UILongPressGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coord.handleQuickPress(_:))
        )
        quickPress.minimumPressDuration = 0
        quickPress.allowableMovement = 10000
        quickPress.cancelsTouchesInView = false
        quickPress.delaysTouchesBegan = false
        quickPress.delaysTouchesEnded = false
        quickPress.delegate = context.coordinator
        v.addGestureRecognizer(quickPress)

        let press = UILongPressGestureRecognizer(target: context.coordinator,
                                                 action: #selector(Coord.handlePress(_:)))

        press.minimumPressDuration = minimumPressDuration
            ?? min(0.18, max(0.12, UIConfig.num("tabLoupePress", 0.12)))

        press.allowableMovement = 10000
        press.delegate = context.coordinator
        v.addGestureRecognizer(press)

        let pan = UIPanGestureRecognizer(target: context.coordinator,
                                         action: #selector(Coord.handlePan(_:)))
        pan.delegate = context.coordinator
        v.addGestureRecognizer(pan)

        return v
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.onTap = onTap
        context.coordinator.onBegan = onLongPressBegan
        context.coordinator.onChanged = onLongPressChanged
        context.coordinator.onEnded = onLongPressEnded
        context.coordinator.onPressBegan = onPressBegan
        context.coordinator.onPressMoved = onPressMoved
        context.coordinator.onPressEnded = onPressEnded
        context.coordinator.onSlide = onSlide
        context.coordinator.onSlideEnded = onSlideEnded
    }
}

private struct XingyanTabCountBadge: View {
    let count: Int
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Text(count > 99 ? "•••" : "\(count)")
            .font(pf(10.5, .bold))
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .padding(.horizontal, count > 9 ? 5.5 : 0)
            .frame(
                minWidth: ChatBadgeMetrics.minSide,
                minHeight: ChatBadgeMetrics.minSide
            )
            .background {
                Capsule(style: .continuous)
                    .fill(ChatNotificationVisual.gradient)
            }
            .overlay {
                Capsule(style: .continuous)
                    .stroke(
                        C.tabBg,
                        lineWidth: ChatBadgeMetrics.ring
                    )
                    .padding(-ChatBadgeMetrics.ring)
            }
            .offset(
                x: ChatBadgeMetrics.iconBadgeOffsetX,
                y: ChatBadgeMetrics.iconBadgeOffsetY
            )
            .accessibilityHidden(true)
    }
}

private struct XingyanTabDotBadge: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(ChatNotificationVisual.color)
                .frame(
                    width: ChatBadgeMetrics.dot,
                    height: ChatBadgeMetrics.dot
                )
                .overlay {
                    Circle()
                        .stroke(
                            C.tabBg,
                            lineWidth: ChatBadgeMetrics.ring
                        )
                        .padding(-ChatBadgeMetrics.ring)
                }
        }
        .frame(
            width: ChatBadgeMetrics.minSide,
            height: ChatBadgeMetrics.minSide
        )
        .offset(
            x: ChatBadgeMetrics.iconBadgeOffsetX,
            y: ChatBadgeMetrics.iconBadgeOffsetY
        )
        .accessibilityHidden(true)
    }
}

private struct XingyanWorldBadge: View {
    var body: some View {
        XingyanTabDotBadge()
    }
}

private struct SystemTabDotBadge: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(ChatNotificationVisual.color)
                .frame(
                    width: ChatBadgeMetrics.dot,
                    height: ChatBadgeMetrics.dot
                )
                .overlay {
                    Circle()
                        .stroke(
                            C.tabBg,
                            lineWidth: ChatBadgeMetrics.ring
                        )
                        .padding(-ChatBadgeMetrics.ring)
                }
        }
        .frame(
            width: ChatBadgeMetrics.minSide,
            height: ChatBadgeMetrics.minSide
        )
        .offset(
            x: ChatBadgeMetrics.iconBadgeOffsetX,
            y: ChatBadgeMetrics.iconBadgeOffsetY
        )
        .accessibilityHidden(true)
    }
}

struct TabBar: View {
    @ObservedObject private var lang = LangStore.shared
    @EnvironmentObject var app: AppState
    @Environment(\.colorScheme) private var scheme
    @Binding var selection: Int
    var badge: Int

    var contactsDot: Bool = false

    var momentsDot: Bool = false

    var meDot: Bool = false

    private var items: [(String, String, String)] {
        [
            ("message", "message.fill", C.tabText0),
            ("person.2", "person.2.fill", C.tabText1),
            ("play.rectangle", "play.rectangle.fill", C.tabTextVideo),
            ("safari", "safari", C.tabText2),
            ("person.crop.circle", "person.crop.circle.fill", C.tabText3)
        ]
    }

    private func iconFont(_ i: Int) -> Font {
        let def = (i == 0 || i == 1) ? L.tabIcon - 2 : L.tabIcon
        return pf(UIConfig.num("tabIcon\(i)", def))
    }

    private let customKeys = ["tab.chat", "tab.contacts", "tab.video", "tab.discover", "tab.me"]

    private func customSize(_ i: Int) -> CGFloat {
        UIConfig.num("tabIcon\(i)", L.tabIconBox)
    }

    private var selColor: Color { UIConfig.color("tabOrbitSelColor", 0x17201C, 0x0A84FF) }
    private var unselColor: Color {
        UIConfig.color("tabOrbitUnselColor", 0x667781, 0x8696A0)
    }

    private func activeColor(_ index: Int) -> Color {
        index < 4
            ? (scheme == .dark ? Color(hex: 0x0A84FF) : .black)
            : selColor
    }

    private func tabIconFont(_ i: Int, on: Bool) -> Font {
        let base = UIConfig.num("tabIcon\(i)", (i == 0 || i == 1) ? L.tabIcon - 2 : L.tabIcon)
        return .system(size: base, weight: on ? .semibold : .regular)
    }

    @State private var barWidth: CGFloat = 0
    @State private var dragX: CGFloat? = nil
    @State private var dragIndex: Int? = nil
    @State private var dragOriginX: CGFloat? = nil
    @Namespace private var tabLoupeNS

    @State private var slideX: CGFloat? = nil
    @State private var slideIndex: Int? = nil
    private let dragHaptic = UIImpactFeedbackGenerator(style: .light)

    private func updateDrag(_ x: CGFloat) {
        guard barWidth > 1, !items.isEmpty else { return }
        let seg = barWidth / CGFloat(items.count)
        if dragOriginX == nil { dragOriginX = x }
        let first = seg * 0.5
        let last = barWidth - seg * 0.5
        let bounded: CGFloat
        if x < first {
            bounded = first - (first - x) * 0.4
        } else if x > last {
            bounded = last + (x - last) * 0.4
        } else {
            bounded = x
        }
        let origin = dragOriginX ?? bounded
        let damped = origin + (bounded - origin) * 0.92
        let nearest = min(items.count - 1, max(0, Int(((damped - seg * 0.5) / seg).rounded())))
        let center = seg * (CGFloat(nearest) + 0.5)
        let magnetized = abs(damped - center) <= 18 ? center : damped
        let i = min(items.count - 1, max(0, Int(((magnetized - seg * 0.5) / seg).rounded())))
        if i != dragIndex { dragHaptic.impactOccurred() }
        dragX = magnetized
        dragIndex = i
    }

    private func selectTab(at x: CGFloat) {
        guard barWidth > 1, !items.isEmpty else { return }
        let seg = barWidth / CGFloat(items.count)
        selection = min(items.count - 1, max(0, Int(x / seg)))
    }

    private var tabMaskLayer: some View {
        let fill = scheme == .dark
            ? C.tabBg
            : (UIConfig.colorIfSet("tabBarColor")
                ?? UIConfig.colorIfSet("tabBg")
                ?? C.tabBg)

        if scheme == .dark {
            return AnyView(ZStack {
                Rectangle().fill(C.floatingSurface)
                    .opacity(0.58)
                GlassBackground(shape: Rectangle(),
                                opacity: 0.82,
                                edgeAlpha: 0.58,
                                shadow: false,
                                seed: 0.55,
                                native: true)
                fill.opacity(0.16)
            })
        }

        let glassOn = UIConfig.num("tabGlass", 1) > 0
        if glassOn {
            return AnyView(ZStack {

                let blurA = UIConfig.num("tabBarBlur", 0.9)
                if blurA > 0 {
                    Rectangle()
                        .fill(C.navBg)
                        .opacity(max(0, min(1, blurA)))
                }
                GlassBackground(shape: Rectangle(),
                                opacity: UIConfig.num("tabBarGlass", 0.9),

                                edgeAlpha: UIConfig.num("tabEdgeAlpha", 0.5),
                                shadow: false,
                                seed: 0.55,
                                native: true)

                fill.opacity(UIConfig.num("tabBarOpaque", 0.10))
            })
        }
        let glass = UIConfig.num("tabGlass", 1) > 0 ? UIConfig.num("tabGlassAlpha", 0.5) : 0
        return AnyView(ZStack {
            fill
                .opacity(UIConfig.num("tabBarOpaque", 0.32))
            Rectangle().fill(C.navBg)
                .opacity(glass)
        })
    }

    private var dropH: CGFloat { max(0, UIConfig.num("tabBarDrop", 0)) }

    @ViewBuilder
    private func magnifier(_ i: Int, x: CGFloat) -> some View {
        /* WhatsApp 的预览是一个悬浮液体玻璃胶囊：图标和文字一起装在
           28pt 圆角胶囊里，按节点磁吸移动；切换节点时只替换泡内内容，
           旧内容向一侧滑出，新内容延迟 25ms 从另一侧滑入，形成粘连感。 */
        let h = 58.0
        if i < items.count {
            ZStack {
                GlassBackground(shape: Capsule(style: .continuous),
                                opacity: 0.96,
                                edgeAlpha: 0.82,
                                shadow: false,
                                seed: 0.74,
                                native: true)
                Capsule(style: .continuous)
                    .fill(scheme == .dark ? Color(hex: 0x1A1A1C).opacity(0.88)
                                          : Color.white.opacity(0.18))
                Capsule(style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [scheme == .dark ? Color.white.opacity(0.24)
                                                     : Color.white.opacity(0.78),
                                     Color.white.opacity(0.12)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.8
                    )
                VStack(spacing: 0) {
                    Image(systemName: items[i].1)
                        .font(.system(size: 28, weight: .regular))
                    Text(items[i].2)
                        .font(pf(15, .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .contentTransition(.interpolate)
                }
                .foregroundColor(activeColor(i))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .id(i)
                .transition(.asymmetric(
                    insertion: .offset(x: 10).combined(with: .opacity),
                    removal: .offset(x: -10).combined(with: .opacity)
                ))
                .animation(.easeOut(duration: 0.12), value: i)
            }
            .frame(width: 108, height: h)
            .matchedGeometryEffect(id: "tab-loupe-\(i)", in: tabLoupeNS,
                                   isSource: dragIndex == i)
            .animation(.interactiveSpring(response: 0.22, dampingFraction: 0.76), value: i)
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { i in
                Button {
                    selection = i
                } label: {
                    VStack(spacing: 3) {
                        ZStack(alignment: .topTrailing) {
                            if let custom = IconOverrides.custom(customKeys[i]) {

                                if custom.hasPrefix("http") || custom.hasPrefix("/uploads") || custom.hasPrefix("data:") {
                                    RemoteImage(path: custom, template: true)
                                        .frame(width: customSize(i), height: customSize(i))
                                        .foregroundColor(selection == i ? activeColor(i) : unselColor)
                                } else {
                                    FlexIcon(custom: custom, size: customSize(i),
                                             color: selection == i ? activeColor(i) : unselColor,
                                             symbol: items[i].0)
                                }
                            } else if i == 3, let av = app.me?.avatarPath, !av.isEmpty {

                                Avatar(path: av, size: UIConfig.num("tabAvatar", 24), radius: 0, circle: true)
                                    .overlay(Circle().stroke(selection == i ? selColor : Color.clear, lineWidth: 1.5))
                            } else {
                                Image(systemName: selection == i ? items[i].1 : items[i].0)
                                    .font(tabIconFont(i, on: selection == i))
                                    .frame(width: L.tabIconBox, height: L.tabIconBox)
                            }
                            if i == 0 && badge > 0 {
                                XingyanTabCountBadge(count: badge)
                            }

                            if i == 2 && momentsDot {
                                SystemTabDotBadge()
                            }

                            if i == 1 && contactsDot {
                                SystemTabDotBadge()
                            }

                            if i == 3 && meDot {
                                SystemTabDotBadge()
                            }
                        }
                        .frame(width: L.tabIconBox + 10, height: L.tabIconBox + 3)
                        .overlay(alignment: .bottomTrailing) {
                            if i == 0 && selection == 0 {
                                Image(systemName: "face.smiling.fill")
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundStyle(activeColor(i))
                                    .frame(width: 14, height: 14)
                                    .background(
                                        Circle().fill(
                                            scheme == .dark
                                                ? Color.black.opacity(0.72)
                                                : Color.white.opacity(0.88)
                                        )
                                    )
                                    .overlay {
                                        Circle().stroke(
                                            scheme == .dark
                                                ? Color.white.opacity(0.20)
                                                : Color.black.opacity(0.08),
                                            lineWidth: 0.5
                                        )
                                    }
                                    .offset(x: 7, y: 5)
                                    .transition(
                                        .scale(scale: 0.62)
                                            .combined(with: .opacity)
                                    )
                                    .allowsHitTesting(false)
                                    .accessibilityHidden(true)
                            }
                        }
                        .animation(
                            .spring(response: 0.24, dampingFraction: 0.76),
                            value: selection
                        )
                        .matchedGeometryEffect(id: "tab-loupe-\(i)", in: tabLoupeNS,
                                               isSource: dragIndex != i)
                        .opacity(dragIndex == i ? 0.05 : 1)
                        .scaleEffect(dragIndex == i ? 1.08 : 1)
                        .opacity(dragIndex != nil && dragIndex != i ? 0.58 : 1)
                        .animation(.easeOut(duration: 0.12), value: dragIndex)
                        Text(items[i].2)
                            .font(pf(UIConfig.num("tabLabel", L.tabLabel),
                                     selection == i ? .medium : .regular))
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                            .frame(height: max(12, L.tabLabel + 2))
                    }
                    .foregroundColor(selection == i ? activeColor(i) : unselColor)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 2)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(height: L.tabH)

        .allowsHitTesting(false)

        .background(alignment: .leading) {
            if barWidth > 1, !items.isEmpty {
                let seg = barWidth / CGFloat(items.count)
                let w = max(0, seg - UIConfig.num("tabSliderInset", 7))
                let cx = slideX ?? dragX ?? (seg * (CGFloat(selection) + 0.5))
                ZStack {
                    GlassBackground(shape: Capsule(style: .continuous),
                                    opacity: UIConfig.num("tabSliderAlpha", 0.72),
                                    edgeAlpha: 0.78,
                                    shadow: false,
                                    seed: 0.22,
                                    native: true)
                    Capsule(style: .continuous)
                        .fill(scheme == .dark ? Color(hex: 0x1A1A1C).opacity(0.80)
                                              : Color.white.opacity(0.20))
                }
                    .overlay(

                        Capsule(style: .continuous)
                            .stroke(LinearGradient(colors: [scheme == .dark
                                                            ? Color.white.opacity(0.22)
                                                            : Color.white.opacity(0.70),
                                                            Color.white.opacity(0.12)],
                                                   startPoint: .top, endPoint: .bottom),
                                    lineWidth: 0.9)
                    )
                    .frame(width: w, height: max(0, L.tabH - UIConfig.num("tabSliderVInset", 10)))
                    .scaleEffect(slideX != nil ? 1.035 : 1)
                    .offset(x: cx - w / 2)

                    .animation(.spring(response: 0.30, dampingFraction: 0.78), value: selection)
                    .animation(nil, value: dragX)
            }
        }
        .background(

            tabMaskLayer
                .ignoresSafeArea(edges: .bottom)
        )

        .background(GeometryReader { g in
            Color.clear
                .onAppear { barWidth = g.size.width }
                .onChange(of: g.size.width) { w in barWidth = w }
        })

        .overlay(alignment: .top) {
            tabMaskLayer
                .frame(height: dropH)
                .offset(y: -dropH)
                .allowsHitTesting(false)
        }
        .contentShape(Rectangle())

        .overlay {
            TabBarTouchLayer(
                onTap: { x in
                    selectTab(at: x)
                },
                onLongPressBegan: { x in
                    updateDrag(x)
                    dragHaptic.impactOccurred()
                },
                onLongPressChanged: { x in
                    updateDrag(x)
                },
                onLongPressEnded: { x in
                    updateDrag(x)
                    if let i = dragIndex, i < items.count { selection = i }
                    withAnimation(.easeOut(duration: 0.16)) {
                        dragX = nil
                        dragIndex = nil
                        dragOriginX = nil
                    }
                },
                onSlide: { x in
                    updateDrag(x)
                    slideIndex = dragIndex
                    slideX = dragX
                },
                onSlideEnded: { x in
                    if let i = dragIndex, i < items.count { selection = i }
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                        slideX = nil
                        slideIndex = nil
                        dragX = nil
                        dragIndex = nil
                        dragOriginX = nil
                    }
                }
            )
        }
        .overlay(alignment: .topLeading) {
            if let i = dragIndex, let x = dragX {
                magnifier(i, x: x)
                    .position(x: x, y: 8)
                    .animation(.interactiveSpring(response: 0.20, dampingFraction: 0.82), value: i)
                    .transition(.scale.combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
    }
}

struct NavBar<Right: View>: View {
    let title: String

    let titleView: AnyView?
    let back: (() -> Void)?
    let onLongPressTitle: (() -> Void)?
    private let titleColor: Color?
    private let titleOutline: Color?
    private let backColor: Color?
    private let hideChromeExceptBack: Bool

    let leftExtra: AnyView?

    @Environment(\.deviceNavigationTab) private var deviceNavigationTab

    var backGlass: Bool = false
    var floating: Bool = true

    var titleGlass: Bool = true
    var leftExtraGlass: Bool = true
    var rightGlass: Bool = true
    private let right: Right

    init(title: String,
         back: (() -> Void)? = nil,
         onLongPressTitle: (() -> Void)? = nil,
         titleColor: Color? = nil,
         titleOutline: Color? = nil,
         backColor: Color? = nil,
         hideChromeExceptBack: Bool = false,
         titleView: AnyView? = nil,
         leftExtra: AnyView? = nil,
         backGlass: Bool = false,
         floating: Bool = true,
         titleGlass: Bool = true,
         leftExtraGlass: Bool = true,
         rightGlass: Bool = true,
         @ViewBuilder right: () -> Right) {
        self.title = title
        self.titleView = titleView
        self.back = back
        self.onLongPressTitle = onLongPressTitle
        self.titleColor = titleColor
        self.titleOutline = titleOutline
        self.backColor = backColor
        self.hideChromeExceptBack = hideChromeExceptBack
        self.leftExtra = leftExtra
        self.backGlass = backGlass
        self.floating = floating
        self.titleGlass = titleGlass
        self.leftExtraGlass = leftExtraGlass
        self.rightGlass = rightGlass
        self.right = right()
    }

    private var useFloating: Bool { floating && UIConfig.num("navFloating", 1) > 0 }

    private var usesLandscapeRailBack: Bool {
        back != nil
            && deviceNavigationTab != nil
            && DeviceAdaptiveCapabilities.isLandscapeRailReturnAvailable
    }

    var body: some View {
        ZStack {
            if useFloating {

                if !title.isEmpty {
                    Group {
                        if let titleView { titleView } else { titleText }
                    }
                    .opacity(hideChromeExceptBack ? 0 : 1)
                    .allowsHitTesting(!hideChromeExceptBack)
                    .animation(
                        .easeOut(duration: XDesign.Motion.control),
                        value: hideChromeExceptBack
                    )
                    .padding(.horizontal, 14)
                    .frame(height: 36)
                    .background {
                        if titleGlass {
                            GlassBackground(shape: Capsule(),
                                            shadow: true,
                                            seed: 0.30,
                                            darkEdgeOff: true)
                        }
                    }
                }
            } else {

                Group {
                    if let titleView { titleView } else { titleText }
                }
                    .opacity(hideChromeExceptBack ? 0 : 1)
                    .allowsHitTesting(!hideChromeExceptBack)

                if titleView == nil && titleStroke > 0 {
                    titleText.offset(x: titleStroke)
                        .opacity(hideChromeExceptBack ? 0 : 1)
                }
            }

            HStack(spacing: 0) {
                if let back = back, !usesLandscapeRailBack {
                    Button {
                        SystemHaptics.selection()
                        back()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(backColor ?? Color.accentColor)
                            .frame(width: 44, height: 44)
                            .background {
                                if backGlass {
                                    GlassBackground(shape: Circle(),
                                                    shadow: true,
                                                    seed: 0.18,
                                                    native: true)
                                        .frame(width: 36, height: 36)
                                }
                            }
                    }
                    .buttonStyle(SystemNavBackPressStyle())
                    .contentShape(Rectangle())
                    .accessibilityLabel(Tr("返回"))
                    .padding(.leading, useFloating ? 2 : 0)
                }
                if let leftExtra = leftExtra {
                    if useFloating && leftExtraGlass {

                        leftExtra
                            .frame(height: 36)
                            .padding(.horizontal, 6)
                            .background { GlassBackground(shape: Capsule(), shadow: true, seed: 0.55) }
                            .padding(.leading, 6)
                            .opacity(hideChromeExceptBack ? 0 : 1)
                            .allowsHitTesting(!hideChromeExceptBack)
                    } else {
                        leftExtra
                            .frame(height: useFloating ? 36 : L.navH)
                            .padding(.leading, useFloating ? 6 : 0)
                            .opacity(hideChromeExceptBack ? 0 : 1)
                            .allowsHitTesting(!hideChromeExceptBack)
                    }
                }
                Spacer(minLength: 0)
                if useFloating {
                    right
                        .frame(height: 36)
                        .background {
                            if rightGlass {
                                GlassBackground(shape: Capsule(),
                                                shadow: true,
                                                seed: 0.80,
                                                darkEdgeOff: true)
                            }
                        }
                        .padding(.trailing, 10)
                        .opacity(hideChromeExceptBack ? 0 : 1)
                        .allowsHitTesting(!hideChromeExceptBack)
                } else {
                    right
                        .opacity(hideChromeExceptBack ? 0 : 1)
                        .allowsHitTesting(!hideChromeExceptBack)
                }
            }
        }
        .frame(height: L.navH)
        .deviceLandscapeBackDock(
            tab: deviceNavigationTab,
            enabled: usesLandscapeRailBack,
            signature: "\(deviceNavigationTab ?? -1)|\(back == nil ? 0 : 1)",
            action: { back?() }
        )
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
    }

    private var titleText: some View {
        Text(title)
            .font(pf(titleSize, weight))
            .foregroundColor(titleColor ?? C.label)
            .shadow(color: titleOutline ?? .clear, radius: 0.8, x: 0.6, y: 0)
            .shadow(color: titleOutline ?? .clear, radius: 0.8, x: -0.6, y: 0)
            .shadow(color: titleOutline ?? .clear, radius: 0.8, x: 0, y: 0.6)
            .onLongPressGesture { onLongPressTitle?() }
    }

    private var titleSize: CGFloat {
        let base = UIConfig.num("navTitle", 17)
        return title == "发现" ? base - 1 : base
    }

    private var weight: Font.Weight { .semibold }

    private var titleStroke: CGFloat { UIConfig.num("navTitleStroke", 0) }
}

extension NavBar where Right == EmptyView {
    init(title: String,
         back: (() -> Void)? = nil,
         onLongPressTitle: (() -> Void)? = nil,
         titleColor: Color? = nil,
         titleOutline: Color? = nil,
         hideChromeExceptBack: Bool = false,
         titleView: AnyView? = nil,
         leftExtra: AnyView? = nil,
         backGlass: Bool = false,
         floating: Bool = true) {
        self.init(title: title, back: back, onLongPressTitle: onLongPressTitle,
                  titleColor: titleColor,
                  titleOutline: titleOutline,
                  hideChromeExceptBack: hideChromeExceptBack,
                  titleView: titleView, leftExtra: leftExtra,
                  backGlass: backGlass, floating: floating) { EmptyView() }
    }
}

struct SearchBoxCenter: View {
    @Binding var text: String
    var externalFocus: FocusState<Bool>.Binding? = nil
    @FocusState private var localFocus: Bool

    private var focused: Bool { externalFocus?.wrappedValue ?? localFocus }

    private var centered: Bool { text.isEmpty && !focused }

    @ViewBuilder
    private var field: some View {
        let tf = TextField("", text: $text)
            .font(pf(16))
            .foregroundColor(C.label)
            .multilineTextAlignment(centered ? .center : .leading)
        if let externalFocus = externalFocus {
            tf.focused(externalFocus)
        } else {
            tf.focused($localFocus)
        }
    }

    var body: some View {
        HStack(spacing: centered ? 3 : 5) {
            SVGIcon(markup: I.searchSmall, size: 16, color: C.searchIcon)

            ZStack(alignment: centered ? .center : .leading) {
                if text.isEmpty {
                    Text(Tr("搜索"))
                        .font(pf(16))
                        .foregroundColor(C.searchIcon)
                }
                field
            }
            .frame(maxWidth: centered ? 46 : .infinity)
        }
        .frame(maxWidth: .infinity, alignment: centered ? .center : .leading)
        .padding(.leading, centered ? 28 : 9)
        .padding(.trailing, centered ? 18 : 9)
        .frame(height: L.searchBoxH)
        .background(

            GlassBackground(shape: Capsule(style: .continuous),
                            opacity: UIConfig.num("searchGlassAlpha", 0.55),
                            edgeAlpha: UIConfig.num("searchGlassEdge", 0))
        )
    }
}

struct SearchBoxLeft: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: L.v(5, 1.8, 8)) {
            SVGIcon(markup: I.searchBig, size: 16, color: C.searchIcon2)
            ZStack(alignment: .leading) {
                if text.isEmpty {
                    Text(Tr("搜索"))
                        .font(pf(15))
                        .foregroundColor(C.searchIcon2)
                }
                TextField("", text: $text)
                    .font(pf(15))
                    .foregroundColor(C.label)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 18)
        .frame(height: L.searchBoxH)
        .background(

            GlassBackground(shape: Capsule(style: .continuous),
                            opacity: UIConfig.num("searchGlassAlpha", 0.55),
                            edgeAlpha: UIConfig.num("searchGlassEdge", 0))
        )
    }
}

struct MenuRow: View {
    let icon: String
    var iconColor: Color = C.green

    var padLeading: CGFloat = 18
    let title: String
    var detail: String = ""
    var showArrow: Bool = true
    var badge: Bool = false
    var thumb: String = ""
    var onTap: (() -> Void)? = nil

    var clearBg: Bool = false

    var iconTile: Bool = false

    var sf: String = ""

    var body: some View {
        Button {
            onTap?()
        } label: {
            HStack(spacing: L.menuGap) {

                if iconTile {
                    if icon.hasPrefix("world:") {
                        StarOrbitWorldIcon(
                            action: String(icon.dropFirst(6)),
                            label: title,
                            size: L.menuIcon
                        )
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(iconColor)
                            if !sf.isEmpty {
                                Image(systemName: sf)
                                    .font(.system(size: L.menuIcon * 0.60, weight: .semibold))
                                    .foregroundColor(.white)
                            } else {
                                SVGIcon(markup: icon, size: L.menuIcon * 0.78, color: .white)
                            }
                        }
                        .frame(width: L.menuIcon, height: L.menuIcon)
                    }
                } else if !sf.isEmpty {
                    Image(systemName: sf)
                        .font(.system(size: L.menuIcon * 0.82, weight: .regular))
                        .foregroundColor(iconColor)
                        .frame(width: L.menuIcon, height: L.menuIcon)
                } else if UIConfig.num("menuIconAnim", 0) > 0,
                          icon.hasPrefix("anim:"),
                   let kind = MenuIconKind(rawValue: String(icon.dropFirst(5))) {
                    AnimatedMenuIcon(kind: kind, size: L.menuIcon)
                        .frame(width: L.menuIcon, height: L.menuIcon)
                } else {
                    SVGIcon(markup: icon, size: L.menuIcon * 1.13, color: iconColor)
                        .frame(width: L.menuIcon, height: L.menuIcon)
                }

                Text(title)
                    .font(pf(L.menuTextSize))
                    .foregroundColor(C.label)

                Spacer(minLength: 0)

                if !detail.isEmpty {
                    Text(detail).font(pf(15)).foregroundColor(C.subLabel)
                }
                if !thumb.isEmpty {
                    ZStack(alignment: .topTrailing) {
                        RemoteImage(path: thumb)
                            .frame(width: 32, height: 32)
                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                        if badge {
                            Circle().fill(ChatNotificationVisual.color)
                                .frame(width: 9, height: 9)
                                .offset(x: 4.5, y: -4.5)
                        }
                    }
                    .frame(width: 32, height: 32)
                    .padding(.trailing, -8)
                }
                if showArrow {
                    Chevron(size: 9, line: 1.6)
                        .padding(.trailing, 3)
                }
            }
            .padding(.leading, padLeading)
            .padding(.trailing, L.menuPadR)
            .frame(height: L.menuH)
            .background(clearBg ? Color.clear : C.cardBg)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
    }
}

struct MenuPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .overlay {
                Color.primary
                    .opacity(configuration.isPressed ? 0.045 : 0)
                    .allowsHitTesting(false)
            }
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.993,
                opacity: 0.94
            )
    }
}

private struct SystemNavBackPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.94,
                opacity: 0.78
            )
    }
}

enum ChatInfoLayout {
    static let pageInset: CGFloat = 16
    static let contentInset: CGFloat = 16
    static let cardRadius: CGFloat = 18
    static let cardBottomSpacing: CGFloat = 12
    static let rowMinHeight: CGFloat = 52
    static let iconTileSize: CGFloat = 30
    static let dividerInset: CGFloat = 58
    static let heroAvatarSize: CGFloat = 76
    static let heroAvatarRadius: CGFloat = 38
}

enum ChatInfoCardTone {
    case standard
    case group
    case direct
}

enum ChatInfoCardTint {
    static var group: Color { C.cardBg }
    static var direct: Color { C.cardBg }
}

private struct ChatInfoCardToneKey: EnvironmentKey {
    static let defaultValue: ChatInfoCardTone = .standard
}

extension EnvironmentValues {
    var chatInfoCardTone: ChatInfoCardTone {
        get { self[ChatInfoCardToneKey.self] }
        set { self[ChatInfoCardToneKey.self] = newValue }
    }
}

struct GroupCard<Content: View>: View {
    let content: Content
    @Environment(\.colorScheme) private var scheme
    @Environment(\.chatInfoCardTone) private var tone

    var glass: Bool = false

    var bg: Color? = nil
    init(glass: Bool = false, bg: Color? = nil, @ViewBuilder content: () -> Content) {
        self.glass = glass
        self.bg = bg
        self.content = content()
    }

    var body: some View {
        let themedCard = tone != .standard
        let radius: CGFloat = themedCard
            ? ChatInfoLayout.cardRadius
            : (scheme == .dark ? 14 : 0)
        if glass && scheme != .dark {
            VStack(spacing: 0) { content }
                .background {
                    ZStack {
                        GlassBackground(shape: RoundedRectangle(cornerRadius: 16, style: .continuous),
                                        opacity: UIConfig.num("meGlassAlpha", 0.62),
                                        edgeAlpha: UIConfig.num("meGlassEdge", 0.55),
                                        shadow: true,
                                        seed: 0.42,
                                        native: true)
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(C.cardBg.opacity(0.42))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, UIConfig.num("meGlassInset", 12))
                .padding(.bottom, 10)
        } else {
            VStack(spacing: 0) { content }
                .background(bg ?? resolvedBackground)
                .clipShape(RoundedRectangle(cornerRadius: radius,
                                            style: .continuous))
                .overlay {
                    if themedCard || scheme == .dark {
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .stroke(Color.primary.opacity(scheme == .dark ? 0.10 : 0.065),
                                    lineWidth: 0.7)
                    }
                }
                .padding(.horizontal, themedCard ? 0 : (scheme == .dark ? 12 : 0))
                .padding(.bottom, themedCard
                    ? ChatInfoLayout.cardBottomSpacing
                    : (scheme == .dark ? 8 : 0))
        }
    }

    private var resolvedBackground: Color {
        guard scheme == .dark else { return C.cardBg }
        switch tone {
        case .group: return ChatInfoCardTint.group
        case .direct: return ChatInfoCardTint.direct
        case .standard: return C.cardBg
        }
    }
}

struct GroupGap: View {

    var bg: Color? = nil
    var body: some View {

        ZStack(alignment: .bottom) {
            HairLine()
            Rectangle().fill(bg ?? C.pageBg).frame(height: L.groupGap)
            HairLine()
        }
    }
}
