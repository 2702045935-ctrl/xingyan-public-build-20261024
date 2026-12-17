import SafariServices
import SwiftUI
import UIKit
import WebKit

@MainActor
private final class BrowserSystemAppearance: ObservableObject {
    @Published var scheme: ColorScheme = BrowserSystemAppearance.current()

    func update(_ style: UIUserInterfaceStyle) {
        guard style == .dark || style == .light else { return }
        scheme = style == .dark ? .dark : .light
    }

    static func current() -> ColorScheme {
        let style = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.screen.traitCollection.userInterfaceStyle
            ?? UIScreen.main.traitCollection.userInterfaceStyle
        return style == .dark ? .dark : .light
    }
}

private final class BrowserTraitTrackingView: UIView {
    var onChange: ((UIUserInterfaceStyle) -> Void)?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        report()
    }

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard previousTraitCollection?.userInterfaceStyle
                != traitCollection.userInterfaceStyle else { return }
        report()
    }

    private func report() {
        let style = window?.windowScene?.screen.traitCollection.userInterfaceStyle
            ?? UIScreen.main.traitCollection.userInterfaceStyle
        DispatchQueue.main.async { [weak self] in
            self?.onChange?(style)
        }
    }
}

private struct BrowserSystemTraitReader: UIViewRepresentable {
    let onChange: (UIUserInterfaceStyle) -> Void

    func makeUIView(context: Context) -> BrowserTraitTrackingView {
        let view = BrowserTraitTrackingView()
        view.isUserInteractionEnabled = false
        view.onChange = onChange
        return view
    }

    func updateUIView(
        _ view: BrowserTraitTrackingView,
        context: Context
    ) {
        view.onChange = onChange
    }
}

enum BrowserVisual {
    static var canvasTop: Color { Color(uiColor: .systemBackground) }
    static var canvasBottom: Color { Color(uiColor: .systemGroupedBackground) }
    static var ink: Color { Color(uiColor: .label) }
    static var secondaryInk: Color { Color(uiColor: .secondaryLabel) }
    static var tertiaryInk: Color { Color(uiColor: .tertiaryLabel) }
    static var surface: Color { Color(uiColor: .secondarySystemGroupedBackground) }
    static var surfaceMuted: Color { Color(uiColor: .tertiarySystemFill) }
    static var hairline: Color { Color(uiColor: .separator) }
    static var accent: Color { Color.dyn(0x14805F, 0x66DFB9) }
    static var accentSoft: Color { accent.opacity(0.12) }
    static var subtleGlow: Color { .clear }
    static var shadow: Color { Color.black.opacity(0.18) }

    static var webBackground: UIColor {
        UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(hex: 0x080B0A)
                : UIColor(hex: 0xF7F9F6)
        }
    }
}

private enum BrowserWebSession {
    static let processPool = WKProcessPool()
    static let privateStore = WKWebsiteDataStore.nonPersistent()
    static let persistentStore = WKWebsiteDataStore.default()

    static func dataStore(privateMode: Bool) -> WKWebsiteDataStore {
        privateMode ? privateStore : persistentStore
    }
}

struct BrowserCanvas: View {
    var body: some View {
        BrowserVisual.canvasBottom
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

private struct BrowserFloatingGlassField<Content: View>: View {
    let active: Bool
    let height: CGFloat
    let content: Content

    init(active: Bool = false,
         height: CGFloat = 50,
         @ViewBuilder content: () -> Content) {
        self.active = active
        self.height = height
        self.content = content()
    }

    var body: some View {
        content
            .padding(.horizontal, 14)
            .frame(height: height)
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(Capsule(style: .continuous)),
                    interactive: false,
                    showsEdge: true
                )
                .overlay {
                    Capsule(style: .continuous)
                        .stroke(
                            active
                                ? BrowserVisual.accent.opacity(0.54)
                                : BrowserVisual.hairline.opacity(0.72),
                            lineWidth: active ? 0.9 : 0.6
                        )
                }
            }
    }
}

struct ScannedWebBrowserView: UIViewControllerRepresentable {
    let url: URL
    let onClose: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onClose: onClose)
    }

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let configuration = SFSafariViewController.Configuration()
        configuration.entersReaderIfAvailable = false
        configuration.barCollapsingEnabled = true

        let browser = SFSafariViewController(
            url: url,
            configuration: configuration
        )
        browser.delegate = context.coordinator
        browser.dismissButtonStyle = .close
        browser.preferredControlTintColor = UIColor(C.green)
        browser.modalPresentationStyle = .fullScreen
        return browser
    }

    func updateUIViewController(
        _ controller: SFSafariViewController,
        context: Context
    ) {}

    final class Coordinator: NSObject, SFSafariViewControllerDelegate {
        private let onClose: () -> Void

        init(onClose: @escaping () -> Void) {
            self.onClose = onClose
        }

        func safariViewControllerDidFinish(
            _ controller: SFSafariViewController
        ) {
            onClose()
        }
    }
}

private struct BrowserTab: Identifiable, Equatable, Codable {
    let id: UUID
    var url: URL?
    var title: String
    var isPrivate: Bool

    init(url: URL? = nil, title: String = Tr("新标签页"),
         isPrivate: Bool = false) {
        id = UUID()
        self.url = url
        self.title = title
        self.isPrivate = isPrivate
    }
}

private struct BrowserSessionSnapshot: Codable {
    var tabs: [BrowserTab]
    var activeTabID: UUID
}

private enum BrowserSessionStore {
    private static let key = "xingyan.browser.session.v1"

    static func load() -> BrowserSessionSnapshot? {
        guard let data = UserDefaults.standard.data(forKey: key),
              let snapshot = try? JSONDecoder().decode(
                BrowserSessionSnapshot.self,
                from: data
              ) else { return nil }
        let tabs = snapshot.tabs.filter { !$0.isPrivate }
        guard !tabs.isEmpty else { return nil }
        let active = tabs.contains(where: {
            $0.id == snapshot.activeTabID
        }) ? snapshot.activeTabID : tabs[0].id
        return BrowserSessionSnapshot(tabs: tabs, activeTabID: active)
    }

    static func save(tabs: [BrowserTab], activeTabID: UUID) {
        let normal = tabs.filter { !$0.isPrivate }
        guard !normal.isEmpty else {
            UserDefaults.standard.removeObject(forKey: key)
            return
        }
        let active = normal.contains(where: {
            $0.id == activeTabID
        }) ? activeTabID : normal[0].id
        guard let data = try? JSONEncoder().encode(
            BrowserSessionSnapshot(tabs: normal, activeTabID: active)
        ) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}

private struct BrowserVisit: Codable, Identifiable, Hashable {
    let id: UUID
    let title: String
    let url: String
    let visitedAt: Date

    var link: URL? { URL(string: url) }
}

private struct BrowserBookmark: Codable, Identifiable, Hashable {
    let id: UUID
    let title: String
    let url: String
    let createdAt: Date

    var link: URL? { URL(string: url) }
}

@MainActor
private final class BrowserDataStore: ObservableObject {
    static let shared = BrowserDataStore()

    @Published private(set) var history: [BrowserVisit] = []
    @Published private(set) var bookmarks: [BrowserBookmark] = []

    private let historyKey = "xingyan.browser.history.v1"
    private let bookmarkKey = "xingyan.browser.bookmarks.v1"
    private var syncTask: Task<Void, Never>?
    private var syncing = false

    init() {
        if let data = UserDefaults.standard.data(forKey: historyKey),
           let values = try? JSONDecoder().decode(
               [BrowserVisit].self,
               from: data
           ) {
            history = values
        }
        if let data = UserDefaults.standard.data(forKey: bookmarkKey),
           let values = try? JSONDecoder().decode(
               [BrowserBookmark].self,
               from: data
           ) {
            bookmarks = values
        }
        scheduleCloudSync(immediate: true)
    }

    func record(url: URL, title: String) {
        guard ["http", "https"].contains(url.scheme?.lowercased() ?? "") else {
            return
        }
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let value = clean.isEmpty ? (url.host ?? url.absoluteString) : clean
        history.removeAll { $0.url == url.absoluteString }
        history.insert(
            BrowserVisit(
                id: UUID(),
                title: value,
                url: url.absoluteString,
                visitedAt: Date()
            ),
            at: 0
        )
        history = Array(history.prefix(200))
        save(history, key: historyKey)
        scheduleCloudSync()
    }

    func toggleBookmark(url: URL, title: String) {
        if isBookmarked(url) {
            bookmarks.removeAll { $0.url == url.absoluteString }
        } else {
            let clean = title.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            bookmarks.insert(
                BrowserBookmark(
                    id: UUID(),
                    title: clean.isEmpty
                        ? (url.host ?? url.absoluteString) : clean,
                    url: url.absoluteString,
                    createdAt: Date()
                ),
                at: 0
            )
        }
        save(bookmarks, key: bookmarkKey)
        scheduleCloudSync()
    }

    func isBookmarked(_ url: URL?) -> Bool {
        guard let url else { return false }
        return bookmarks.contains { $0.url == url.absoluteString }
    }

    func clearHistory() {
        history = []
        UserDefaults.standard.removeObject(forKey: historyKey)
    }

    private func save<T: Encodable>(_ value: T, key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        UserDefaults.standard.set(data, forKey: key)
        UserDefaults.standard.synchronize()
    }

    private func scheduleCloudSync(immediate: Bool = false) {
        syncTask?.cancel()
        syncTask = Task { [weak self] in
            if !immediate {
                try? await Task.sleep(nanoseconds: 850_000_000)
            }
            guard !Task.isCancelled else { return }
            await self?.syncCloud()
        }
    }

    private func syncCloud() async {
        guard !syncing, !API.shared.token.isEmpty else { return }
        syncing = true
        defer { syncing = false }
        let outboundHistory = history.map {
            BrowserCloudEntry(
                title: $0.title,
                url: $0.url,
                at: $0.visitedAt.timeIntervalSince1970
            )
        }
        let outboundBookmarks = bookmarks.map {
            BrowserCloudEntry(
                title: $0.title,
                url: $0.url,
                at: $0.createdAt.timeIntervalSince1970
            )
        }
        guard let cloud = try? await API.shared.syncBrowser(
            history: outboundHistory,
            bookmarks: outboundBookmarks
        ) else { return }

        var visitByURL = Dictionary(
            uniqueKeysWithValues: history.map { ($0.url, $0) }
        )
        for row in cloud.history {
            let value = BrowserVisit(
                id: visitByURL[row.url]?.id ?? UUID(),
                title: row.title,
                url: row.url,
                visitedAt: Date(timeIntervalSince1970: row.at)
            )
            if let old = visitByURL[row.url],
               old.visitedAt > value.visitedAt { continue }
            visitByURL[row.url] = value
        }
        history = Array(
            visitByURL.values
                .sorted { $0.visitedAt > $1.visitedAt }
                .prefix(200)
        )

        var bookmarkByURL = Dictionary(
            uniqueKeysWithValues: bookmarks.map { ($0.url, $0) }
        )
        for row in cloud.bookmarks {
            let value = BrowserBookmark(
                id: bookmarkByURL[row.url]?.id ?? UUID(),
                title: row.title,
                url: row.url,
                createdAt: Date(timeIntervalSince1970: row.at)
            )
            if let old = bookmarkByURL[row.url],
               old.createdAt > value.createdAt { continue }
            bookmarkByURL[row.url] = value
        }
        bookmarks = Array(
            bookmarkByURL.values
                .sorted { $0.createdAt > $1.createdAt }
                .prefix(500)
        )
        save(history, key: historyKey)
        save(bookmarks, key: bookmarkKey)
    }
}

struct InAppBrowserView: View {
    @Environment(\.dismiss) private var dismiss

    let initialURL: String
    @StateObject private var systemAppearance = BrowserSystemAppearance()

    @StateObject private var dataStore = BrowserDataStore.shared
    @StateObject private var downloads = BrowserDownloadStore.shared
    @State private var tabs: [BrowserTab]
    @State private var activeTabID: UUID
    @State private var address: String
    @State private var title = Tr("浏览器")
    @State private var progress: Double = 0
    @State private var loading = false
    @State private var canBack = false
    @State private var canForward = false
    @State private var currentURL: URL?
    @State private var reloadTick = 0
    @State private var showShare = false
    @State private var showMenu = false
    @State private var showTabs = false
    @State private var showFind = false
    @State private var showHistory = false
    @State private var showBookmarks = false
    @State private var showDownloads = false
    @State private var showReader = false
    @State private var gameMode = false
    @State private var readerTitle = ""
    @State private var readerHTML = ""
    @State private var readerText = ""
    @State private var findText = ""
    @State private var desktopMode = false
    @State private var loadError = ""
    @State private var browserNotice = ""
    @State private var browserNoticeTask: Task<Void, Never>?
    @State private var chromeVisible = true
    @State private var chromeHideTask: Task<Void, Never>?
    @FocusState private var editingAddress: Bool
    @State private var addressEditing = false

    init(initialURL: String = "https://m.baidu.com/") {
        self.initialURL = initialURL
        let url = Self.normalizedURL(initialURL)
        let restored = initialURL == "https://m.baidu.com/"
            ? BrowserSessionStore.load()
            : nil
        if let restored {
            let active = restored.tabs.first(where: {
                $0.id == restored.activeTabID
            }) ?? restored.tabs[0]
            _tabs = State(initialValue: restored.tabs)
            _activeTabID = State(initialValue: active.id)
            _address = State(initialValue: active.url?.absoluteString ?? "")
            _currentURL = State(initialValue: active.url)
            _title = State(initialValue: active.title)
        } else {
            let tab = BrowserTab(url: url, title: Tr("浏览器"))
            _tabs = State(initialValue: [tab])
            _activeTabID = State(initialValue: tab.id)
            _address = State(initialValue: url?.absoluteString ?? "")
            _currentURL = State(initialValue: url)
        }
    }

    private var activeTab: BrowserTab {
        tabs.first(where: { $0.id == activeTabID }) ?? tabs[0]
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topTrailing) {
                BrowserWebView(
                    initialURL: activeTab.url,
                    reloadTick: reloadTick,
                    privateMode: activeTab.isPrivate,
                    dark: systemAppearance.scheme == .dark,
                    gameMode: gameMode,
                    title: $title,
                    progress: $progress,
                    loading: $loading,
                    canBack: $canBack,
                    canForward: $canForward,
                    currentURL: $currentURL,
                    address: $address,
                    addressEditing: $addressEditing,
                    loadError: $loadError,
                    onVisit: recordVisit,
                    onNewWindow: { url in
                        openTab(url: url, privateMode: activeTab.isPrivate)
                    },
                    onWebProcessTerminated: {
                        showBrowserNotice(Tr("网页进程已恢复"))
                    },
                    onPlaybackActive: handlePlaybackState,
                    onPageInteraction: handlePageInteraction
                )
                .id("\(activeTabID.uuidString)-\(gameMode)")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()

                if loading {
                    ProgressView(value: progress)
                        .tint(BrowserVisual.accent)
                        .frame(height: 2)
                        .frame(maxWidth: .infinity)
                        .padding(.top, geo.safeAreaInsets.top)
                        .allowsHitTesting(false)
                }

                if shouldShowStartPage {
                    BrowserStartPage(
                        history: dataStore.history,
                        bookmarks: dataStore.bookmarks,
                        onOpen: openURL,
                        onPrivate: { openTab(privateMode: true) },
                        onInteraction: {
                            handlePageInteraction(canvas: false)
                        }
                    )
                    .padding(.top, geo.safeAreaInsets.top)
                    .padding(.bottom, geo.safeAreaInsets.bottom + 76)
                }

                if gameMode && chromeVisible {
                    gameModeControls(top: geo.safeAreaInsets.top)
                        .padding(.horizontal, 10)
                        .transition(.opacity.combined(with: .scale(scale: 0.97)))
                } else if !gameMode && chromeVisible {
                    floatingControls(top: geo.safeAreaInsets.top)
                        .padding(.trailing, 10)
                        .transition(.opacity.combined(with: .scale(scale: 0.97)))
                }

                if showFind && !gameMode {
                    findOverlay(top: geo.safeAreaInsets.top)
                        .padding(.horizontal, 12)
                }

                if !gameMode && chromeVisible {
                    VStack {
                        Spacer()
                        bottomToolbar(bottom: geo.safeAreaInsets.bottom)
                    }
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                if !loadError.isEmpty {
                    browserError
                }

                if !browserNotice.isEmpty {
                    Text(browserNotice)
                        .font(pf(12.5, .medium))
                        .foregroundStyle(BrowserVisual.ink)
                        .padding(.horizontal, 14)
                        .frame(height: 36)
                        .background {
                            BrowserFloatingGlassField(height: 36) {
                                Color.clear
                            }
                        }
                        .padding(.top, geo.safeAreaInsets.top + 56)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                        .allowsHitTesting(false)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { BrowserCanvas() }
        }
        .background { BrowserCanvas() }
        .background {
            BrowserSystemTraitReader { style in
                systemAppearance.update(style)
            }
            .frame(width: 0, height: 0)
        }
        .environment(\.colorScheme, systemAppearance.scheme)
        .preferredColorScheme(systemAppearance.scheme)
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .confirmationDialog(
            title,
            isPresented: $showMenu,
            titleVisibility: .visible
        ) {
            Button(Tr("新建标签页")) { openTab() }
            Button(Tr("新建无痕标签页")) { openTab(privateMode: true) }
            Button(gameMode ? Tr("退出游戏模式") : Tr("进入游戏模式")) {
                gameMode.toggle()
                showFind = false
            }
            Button(Tr("输入网址")) {
                gameMode = false
                DispatchQueue.main.async {
                    editingAddress = true
                }
            }
            Button(Tr("后退")) { BrowserCommands.shared.back() }
                .disabled(!canBack)
            Button(Tr("前进")) { BrowserCommands.shared.forward() }
                .disabled(!canForward)
            Button(Tr("刷新")) { BrowserCommands.shared.reload() }
            Button(Tr("页内查找")) { showFind = true }
            Button(Tr("阅读模式")) { openReader() }
            Button(desktopMode ? Tr("关闭桌面网页") : Tr("请求桌面网页")) {
                desktopMode.toggle()
                BrowserCommands.shared.setDesktopMode(desktopMode)
            }
            if let currentURL {
                Button(dataStore.isBookmarked(currentURL)
                       ? Tr("取消收藏") : Tr("收藏此页")) {
                    dataStore.toggleBookmark(url: currentURL, title: title)
                }
                Button(Tr("复制链接")) {
                    UIPasteboard.general.url = currentURL
                }
                Button(Tr("分享")) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                        showShare = true
                    }
                }
                Button(Tr("用 Safari 打开")) {
                    UIApplication.shared.open(currentURL)
                }
            }
            Button(Tr("历史记录")) { showHistory = true }
            Button(Tr("书签")) { showBookmarks = true }
            Button(Tr("下载")) { showDownloads = true }
            Button(Tr("关闭浏览器"), role: .destructive) { dismiss() }
            Button(Tr("取消"), role: .cancel) { }
        }
        .sheet(isPresented: $showShare) {
            if let currentURL {
                ShareSheet(items: [currentURL])
            }
        }
        .sheet(isPresented: $showTabs) {
            SafariTabsSheet(
                tabs: $tabs,
                active: $activeTabID,
                onSelect: selectTab,
                onClose: closeTab,
                onNew: { openTab() },
                onPrivate: { openTab(privateMode: true) }
            )
        }
        .sheet(isPresented: $showHistory) {
            BrowserHistorySheet(store: dataStore, onOpen: openURL)
        }
        .sheet(isPresented: $showBookmarks) {
            BrowserBookmarksSheet(store: dataStore, onOpen: openURL)
        }
        .sheet(isPresented: $showDownloads) {
            BrowserDownloadsSheet(store: downloads)
        }
        .sheet(isPresented: $showReader) {
            BrowserReaderSheet(
                title: readerTitle,
                html: readerHTML,
                text: readerText
            )
        }
        .onChange(of: tabs) { values in
            BrowserSessionStore.save(
                tabs: values,
                activeTabID: activeTabID
            )
        }
        .onChange(of: activeTabID) { id in
            BrowserSessionStore.save(tabs: tabs, activeTabID: id)
        }
        .onChange(of: editingAddress) { focused in
            addressEditing = focused
            if focused {
                showBrowserChrome()
                showMenu = false
            } else if currentURL != nil {
                scheduleChromeHide(after: 2.4)
            }
        }
        .onChange(of: title) { value in
            updateActiveTab { tab in
                tab.title = value
            }
        }
        .onChange(of: currentURL) { url in
            showBrowserChrome()
            if url != nil, !loading {
                scheduleChromeHide(after: 2.0)
            }
            updateActiveTab { tab in
                tab.url = url
                if let host = url?.host { tab.title = host }
            }
        }
        .onChange(of: loading) { value in
            if value {
                showBrowserChrome()
            } else if currentURL != nil {
                scheduleChromeHide(after: 2.0)
            }
        }
        .onChange(of: gameMode) { active in
            if active {
                scheduleChromeHide(after: 1.6)
            } else {
                showBrowserChrome()
                scheduleChromeHide(after: 2.4)
            }
        }
        .onAppear {
            scheduleChromeHide(after: 3.0)
        }
        .onDisappear {
            browserNoticeTask?.cancel()
            browserNoticeTask = nil
            chromeHideTask?.cancel()
            chromeHideTask = nil
        }
    }

    private var shouldShowStartPage: Bool {
        currentURL == nil && !loading && loadError.isEmpty
    }

    private func handlePlaybackState(_ active: Bool) {
        if active {
            scheduleChromeHide(after: 1.2)
        } else {
            showBrowserChrome()
            if currentURL != nil {
                scheduleChromeHide(after: 2.4)
            }
        }
    }

    private func handlePageInteraction(canvas: Bool) {
        _ = canvas
        if !chromeVisible {
            showBrowserChrome()
        }
        scheduleChromeHide(after: 2.4)
    }

    private func showBrowserChrome() {
        chromeHideTask?.cancel()
        chromeHideTask = nil
        withAnimation(.easeOut(duration: 0.24)) {
            chromeVisible = true
        }
    }

    private func scheduleChromeHide(after delay: TimeInterval = 2.4) {
        chromeHideTask?.cancel()
        chromeHideTask = Task { @MainActor in
            try? await Task.sleep(
                nanoseconds: UInt64(max(0.1, delay) * 1_000_000_000)
            )
            guard !Task.isCancelled else { return }
            guard !showFind,
                  !showMenu,
                  !showShare,
                  !showTabs,
                  !showHistory,
                  !showBookmarks,
                  !showDownloads,
                  !showReader,
                  !editingAddress,
                  !addressEditing else {
                return
            }
            chromeHideTask = nil
            withAnimation(.easeInOut(duration: 0.34)) {
                chromeVisible = false
            }
        }
    }

    private func floatingControls(top: CGFloat) -> some View {
        GameWindowCapsule(
            onMenu: {
                showBrowserChrome()
                showMenu = true
            },
            onClose: { dismiss() }
        )
        .padding(.top, max(6, top + 6))
    }

    private func gameModeControls(top: CGFloat) -> some View {
        HStack {
            BrowserFloatingGlassField(height: 40) {
                HStack(spacing: 8) {
                    Image(systemName: "gamecontroller.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(BrowserVisual.accent)
                    Text(Tr("游戏模式"))
                        .font(pf(12.5, .semibold))
                        .foregroundStyle(BrowserVisual.ink)
                    Button {
                        showBrowserChrome()
                        gameMode = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(BrowserVisual.secondaryInk)
                            .frame(width: 24, height: 24)
                            .background(
                                BrowserVisual.surfaceMuted.opacity(0.74),
                                in: Circle()
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("退出游戏模式"))
                }
            }
            .frame(width: 178)

            Spacer(minLength: 8)

            Button {
                showBrowserChrome()
                showMenu = true
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(BrowserVisual.ink)
                    .frame(width: 40, height: 40)
                    .background {
                        ZStack {
                            NativeMediaGlassSurface(
                                shape: AnyShape(Circle()),
                                interactive: true,
                                showsEdge: false
                            )
                            Circle()
                                .fill(BrowserVisual.surface.opacity(0.36))
                            Circle()
                                .stroke(BrowserVisual.hairline.opacity(0.82),
                                        lineWidth: 0.6)
                        }
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("游戏菜单"))
        }
        .padding(.top, max(4, top + 2))
    }

    private var browserError: some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 30))
                .foregroundColor(BrowserVisual.secondaryInk)
            Text(Tr("网页暂时没准备好"))
                .font(pf(17, .semibold))
                .foregroundColor(BrowserVisual.ink)
            Text(loadError)
                .font(pf(12.5))
                .foregroundColor(BrowserVisual.secondaryInk)
                .multilineTextAlignment(.center)
                .lineLimit(3)
            HStack(spacing: 10) {
                Button(Tr("重试")) {
                    loadError = ""
                    reloadTick += 1
                }
                .buttonStyle(.plain)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .background(Capsule().fill(BrowserVisual.accent))

                if let currentURL {
                    Button(Tr("用 Safari 打开")) {
                        UIApplication.shared.open(currentURL)
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(BrowserVisual.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 42)
                    .background(Capsule().fill(BrowserVisual.surfaceMuted))
                }
            }
        }
        .padding(18)
        .frame(maxWidth: 320)
        .background {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(BrowserVisual.surface)
                .overlay {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(BrowserVisual.hairline.opacity(0.86),
                                lineWidth: 0.7)
                }
                .shadow(color: BrowserVisual.shadow.opacity(0.72),
                        radius: 22, y: 9)
        }
        .padding(.horizontal, 24)
    }

    private func findOverlay(top: CGFloat) -> some View {
        BrowserFloatingGlassField(height: 46) {
            HStack(spacing: 9) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(BrowserVisual.accent)
                TextField(Tr("在页面中查找"), text: $findText)
                    .font(pf(14))
                    .foregroundStyle(BrowserVisual.ink)
                    .tint(BrowserVisual.accent)
                    .submitLabel(.search)
                    .onSubmit {
                        BrowserCommands.shared.find(findText)
                    }
                Button {
                    BrowserCommands.shared.find(findText)
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(BrowserVisual.secondaryInk)
                }
                .buttonStyle(.plain)
                .disabled(findText.isEmpty)

                Button {
                    showFind = false
                    findText = ""
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(BrowserVisual.secondaryInk)
                        .frame(width: 28, height: 28)
                        .background(
                            BrowserVisual.surfaceMuted.opacity(0.8),
                            in: Circle()
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("关闭"))
            }
        }
        .padding(.top, max(58, top + 56))
    }

    private func bottomToolbar(bottom: CGFloat) -> some View {
        BrowserFloatingGlassField(height: 58) {
            HStack(spacing: 7) {
                Button {
                    BrowserCommands.shared.back()
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: 28, height: 34)
                }
                .disabled(!canBack)
                .opacity(canBack ? 1 : 0.34)

                Button {
                    BrowserCommands.shared.forward()
                } label: {
                    Image(systemName: "chevron.right")
                        .frame(width: 28, height: 34)
                }
                .disabled(!canForward)
                .opacity(canForward ? 1 : 0.34)

                HStack(spacing: 6) {
                    Image(systemName: activeTab.isPrivate
                          ? "eye.slash.fill"
                          : (currentURL?.scheme == "https"
                             ? "lock.fill" : "globe"))
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(BrowserVisual.accent)
                    TextField(Tr("搜索或输入网站"), text: $address)
                        .font(pf(12.7, .medium))
                        .foregroundStyle(BrowserVisual.ink)
                        .tint(BrowserVisual.accent)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .submitLabel(.go)
                        .focused($editingAddress)
                        .onSubmit { submitAddress() }
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture {
                    editingAddress = true
                }

                Button {
                    showTabs = true
                } label: {
                    ZStack {
                        Image(systemName: "square.on.square")
                        Text("\(tabs.count)")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(BrowserVisual.accent)
                            .offset(y: 1)
                    }
                    .frame(width: 28, height: 34)
                }
                .accessibilityLabel(Tr("标签页"))

                Button {
                    showMenu = true
                } label: {
                    Image(systemName: "ellipsis")
                        .frame(width: 26, height: 34)
                }
                .accessibilityLabel(Tr("浏览器菜单"))
            }
            .font(.system(size: 16.5, weight: .semibold))
            .foregroundStyle(BrowserVisual.ink)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, max(8, bottom + 4))
    }

    private func submitAddress() {
        guard let url = Self.normalizedURL(address) else { return }
        addressEditing = false
        editingAddress = false
        updateActiveTab { tab in tab.url = url }
        currentURL = url
        address = url.absoluteString
        if !activeTab.isPrivate {
            dataStore.record(
                url: url,
                title: url.host ?? url.absoluteString
            )
        }
        reloadTick += 1
    }

    private func openURL(_ url: URL) {
        updateActiveTab { tab in tab.url = url }
        currentURL = url
        address = url.absoluteString
        if !activeTab.isPrivate {
            dataStore.record(
                url: url,
                title: url.host ?? url.absoluteString
            )
        }
        reloadTick += 1
    }

    private func openTab(url: URL? = nil, privateMode: Bool = false) {
        let tab = BrowserTab(
            url: url,
            title: url?.host ?? (privateMode
                ? Tr("无痕标签页") : Tr("新标签页")),
            isPrivate: privateMode
        )
        tabs.append(tab)
        activeTabID = tab.id
        title = tab.title
        currentURL = tab.url
        address = tab.url?.absoluteString ?? ""
        canBack = false
        canForward = false
        reloadTick += 1
    }

    private func selectTab(_ id: UUID) {
        guard let tab = tabs.first(where: { $0.id == id }) else { return }
        activeTabID = id
        title = tab.title
        currentURL = tab.url
        address = tab.url?.absoluteString ?? ""
        canBack = false
        canForward = false
        showTabs = false
        reloadTick += 1
    }

    private func closeTab(_ id: UUID) {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else {
            return
        }
        tabs.remove(at: index)
        if tabs.isEmpty {
            let tab = BrowserTab()
            tabs = [tab]
            activeTabID = tab.id
        } else if activeTabID == id {
            activeTabID = tabs[max(0, min(index - 1, tabs.count - 1))].id
        }
        title = activeTab.title
        currentURL = activeTab.url
        address = activeTab.url?.absoluteString ?? ""
        reloadTick += 1
    }

    private func updateActiveTab(_ change: (inout BrowserTab) -> Void) {
        guard let index = tabs.firstIndex(where: { $0.id == activeTabID }) else {
            return
        }
        change(&tabs[index])
    }

    private func recordVisit(url: URL, title: String) {
        dataStore.record(url: url, title: title)
        updateActiveTab { tab in
            tab.url = url
            if !title.isEmpty { tab.title = title }
        }
    }

    private func openReader() {
        BrowserCommands.shared.reader { title, html, text in
            readerTitle = title.isEmpty ? self.title : title
            readerHTML = html
            readerText = text
            showReader = true
        }
    }

    private func showBrowserNotice(_ text: String) {
        browserNoticeTask?.cancel()
        withAnimation(.easeOut(duration: 0.18)) {
            browserNotice = text
        }
        browserNoticeTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.20)) {
                browserNotice = ""
            }
        }
    }

    static func normalizedURL(_ raw: String) -> URL? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if let direct = URL(string: text),
           let scheme = direct.scheme?.lowercased(),
           scheme == "http" || scheme == "https" {
            return direct
        }
        let looksLikeHost = text.contains(".") && !text.contains(" ")
        if looksLikeHost, let direct = URL(string: "https://" + text) {
            return direct
        }
        let q = text.addingPercentEncoding(
            withAllowedCharacters: .urlQueryAllowed
        ) ?? text
        return URL(string: "https://m.baidu.com/s?word=" + q)
    }

}

final class BrowserCommands {
    static let shared = BrowserCommands()
    weak var web: WKWebView?

    func back() { web?.goBack() }
    func forward() { web?.goForward() }
    func reload() { web?.reload() }

    func find(_ text: String) {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, let web else { return }
        let configuration = WKFindConfiguration()
        configuration.backwards = false
        configuration.wraps = true
        web.find(value, configuration: configuration) { _ in }
    }

    func setDesktopMode(_ enabled: Bool) {
        web?.customUserAgent = enabled
            ? "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
            : nil
        web?.reload()
    }

    func reader(_ completion: @escaping (String, String, String) -> Void) {
        let script = """
        (() => {
          const selectors = [
            '[itemprop="articleBody"]', 'article', 'main',
            '[role="main"]', '.article-body', '.article-content',
            '.post-content', '.entry-content', '.content'
          ];
          const unique = [];
          const seen = new Set();
          for (const selector of selectors) {
            for (const node of document.querySelectorAll(selector)) {
              if (!seen.has(node) && node instanceof HTMLElement) {
                seen.add(node);
                unique.push(node);
              }
            }
          }
          if (!unique.includes(document.body) && document.body) {
            unique.push(document.body);
          }
          const textLength = node => (node.innerText || '').trim().length;
          const linkLength = node => Array.from(node.querySelectorAll('a'))
            .reduce((sum, a) => sum + (a.innerText || '').trim().length, 0);
          const score = node => {
            const text = textLength(node);
            if (text < 120) return -1;
            const paragraphs = node.querySelectorAll('p').length;
            const headings = node.querySelectorAll('h1,h2,h3').length;
            const links = linkLength(node);
            return text + paragraphs * 140 + headings * 90
              - Math.floor(links * 1.8);
          };
          let best = null;
          let bestScore = -1;
          for (const node of unique) {
            const value = score(node);
            if (value > bestScore) {
              best = node;
              bestScore = value;
            }
          }
          const plain = ((best && best.innerText) || '').trim();
          if (!best || plain.length < 120) {
            return JSON.stringify({
              title: document.title || '',
              html: '',
              text: '',
              reason: 'no-readable-content'
            });
          }
          const clone = best.cloneNode(true);
          clone.querySelectorAll(
            'script,style,noscript,template,nav,aside,footer,header,form,' +
            'button,input,textarea,select,canvas,video,audio,iframe,dialog'
          ).forEach(node => node.remove());
          const allowed = new Set([
            'article','section','div','main','p','h1','h2','h3','h4',
            'blockquote','pre','code','ul','ol','li','figure','figcaption',
            'img','a','strong','em','b','i','hr','br','table','thead',
            'tbody','tr','th','td'
          ]);
          const all = Array.from(clone.querySelectorAll('*'));
          for (const element of all) {
            const tag = element.tagName.toLowerCase();
            if (!allowed.has(tag)) {
              element.replaceWith(...Array.from(element.childNodes));
              continue;
            }
            const imageSource = tag === 'img'
              ? (element.getAttribute('data-src')
                 || element.getAttribute('data-original')
                 || element.getAttribute('src'))
              : '';
            for (const attribute of Array.from(element.attributes)) {
              const name = attribute.name.toLowerCase();
              if (!['href','src','alt','title'].includes(name)) {
                element.removeAttribute(attribute.name);
              }
            }
            if (tag === 'a' && element.getAttribute('href')) {
              try {
                element.setAttribute(
                  'href',
                  new URL(element.getAttribute('href'), location.href).href
                );
                element.setAttribute('target', '_blank');
                element.setAttribute('rel', 'noopener noreferrer');
              } catch (_) {
                element.removeAttribute('href');
              }
            }
            if (tag === 'img') {
              if (!imageSource) {
                element.remove();
                continue;
              }
              try {
                element.setAttribute('src', new URL(imageSource, location.href).href);
                element.setAttribute('loading', 'lazy');
              } catch (_) {
                element.remove();
              }
            }
          }
          return JSON.stringify({
            title: document.title || '',
            html: (clone.innerHTML || '').slice(0, 180000),
            text: plain.slice(0, 60000),
            reason: ''
          });
        })();
        """
        web?.evaluateJavaScript(script) { result, _ in
            guard let raw = result as? String,
                  let data = raw.data(using: .utf8),
                  let object = try? JSONSerialization.jsonObject(
                    with: data
                  ) as? [String: Any] else {
                return
            }
            let title = object["title"] as? String ?? ""
            let text = object["text"] as? String ?? ""
            let html = object["html"] as? String ?? ""
            DispatchQueue.main.async {
                completion(title, html, text)
            }
        }
    }
}

private enum BrowserBridgeMessage {
    static let playback = "xingyanBrowserPlayback"
    static let interaction = "xingyanBrowserInteraction"
}

private enum BrowserPlaybackJavaScript {
    static let bridge = """
    (() => {
      if (window.__xingyanBrowserBridgeV1) return;
      window.__xingyanBrowserBridgeV1 = true;
      const handlers = window.webkit && window.webkit.messageHandlers;
      if (!handlers) return;
      const post = (name, body) => {
        try {
          const handler = handlers[name];
          if (handler) handler.postMessage(body || {});
        } catch (_) {}
      };
      const playing = () => Array.from(
        document.querySelectorAll('video,audio')
      ).some(media => !media.paused && !media.ended && media.readyState >= 2);
      const reportPlayback = () => {
        post('\(BrowserBridgeMessage.playback)', { active: playing() });
      };
      const reportLater = () => setTimeout(reportPlayback, 80);
      document.addEventListener('play', reportPlayback, true);
      document.addEventListener('playing', reportPlayback, true);
      document.addEventListener('pause', reportLater, true);
      document.addEventListener('ended', reportLater, true);
      document.addEventListener('emptied', reportLater, true);
      document.addEventListener('webkitbeginfullscreen', reportPlayback, true);
      document.addEventListener('webkitendfullscreen', reportLater, true);
      document.addEventListener('visibilitychange', reportLater, true);
      document.addEventListener('pointerdown', event => {
        const node = event.target instanceof Element ? event.target : null;
        post('\(BrowserBridgeMessage.interaction)', {
          canvas: !!(node && node.closest('canvas'))
        });
      }, { capture: true, passive: true });
      setTimeout(reportPlayback, 0);
    })();
    """
}

private struct BrowserWebView: UIViewRepresentable {
    let initialURL: URL?
    let reloadTick: Int
    let privateMode: Bool
    let dark: Bool
    let gameMode: Bool
    @Binding var title: String
    @Binding var progress: Double
    @Binding var loading: Bool
    @Binding var canBack: Bool
    @Binding var canForward: Bool
    @Binding var currentURL: URL?
    @Binding var address: String
    @Binding var addressEditing: Bool
    @Binding var loadError: String
    let onVisit: (URL, String) -> Void
    let onNewWindow: (URL) -> Void
    let onWebProcessTerminated: () -> Void
    let onPlaybackActive: (Bool) -> Void
    let onPageInteraction: (Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.preferences.isElementFullscreenEnabled = true
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        config.suppressesIncrementalRendering = false
        config.processPool = BrowserWebSession.processPool
        config.websiteDataStore = BrowserWebSession.dataStore(
            privateMode: privateMode
        )
        config.userContentController.add(
            context.coordinator,
            name: BrowserBridgeMessage.playback
        )
        config.userContentController.add(
            context.coordinator,
            name: BrowserBridgeMessage.interaction
        )
        config.userContentController.addUserScript(
            WKUserScript(
                source: BrowserPlaybackJavaScript.bridge,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: false
            )
        )
        if gameMode {
            config.userContentController.addUserScript(
                WKUserScript(
                    source: GameRuntimeJavaScript.performance,
                    injectionTime: .atDocumentStart,
                    forMainFrameOnly: true
                )
            )
        }

        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = !gameMode
        web.allowsLinkPreview = !gameMode
        web.isMultipleTouchEnabled = gameMode
        web.overrideUserInterfaceStyle = dark ? .dark : .light
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.backgroundColor = BrowserVisual.webBackground
        web.scrollView.isOpaque = false
        web.underPageBackgroundColor = BrowserVisual.webBackground
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.scrollView.keyboardDismissMode = gameMode ? .none : .interactive
        web.scrollView.delaysContentTouches = false
        web.scrollView.canCancelContentTouches = !gameMode
        web.scrollView.isScrollEnabled = !gameMode
        web.scrollView.bounces = !gameMode
        web.scrollView.alwaysBounceVertical = false
        web.scrollView.alwaysBounceHorizontal = false
        web.scrollView.pinchGestureRecognizer?.isEnabled = !gameMode
        web.scrollView.maximumZoomScale = 1
        web.scrollView.minimumZoomScale = 1
        web.scrollView.contentInset.bottom = 0
        web.scrollView.verticalScrollIndicatorInsets.bottom = 0
        web.scrollView.showsVerticalScrollIndicator = !gameMode
        web.scrollView.showsHorizontalScrollIndicator = false
        context.coordinator.web = web
        BrowserCommands.shared.web = web
        context.coordinator.observe(web)
        if let initialURL {
            web.load(URLRequest(url: initialURL))
        }
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        context.coordinator.parent = self
        web.overrideUserInterfaceStyle = dark ? .dark : .light
        web.scrollView.backgroundColor = BrowserVisual.webBackground
        web.underPageBackgroundColor = BrowserVisual.webBackground
        web.isMultipleTouchEnabled = gameMode
        web.scrollView.isScrollEnabled = !gameMode
        web.scrollView.bounces = !gameMode
        web.scrollView.canCancelContentTouches = !gameMode
        web.scrollView.pinchGestureRecognizer?.isEnabled = !gameMode
        web.scrollView.contentInset.bottom = 0
        web.scrollView.verticalScrollIndicatorInsets.bottom = 0
        guard context.coordinator.lastTick != reloadTick else { return }
        context.coordinator.lastTick = reloadTick
        guard let url = InAppBrowserView.normalizedURL(address) else { return }
        if web.url?.absoluteString == url.absoluteString {
            web.reload()
        } else {
            web.load(URLRequest(url: url))
        }
    }

    static func dismantleUIView(_ uiView: WKWebView,
                                coordinator: Coordinator) {
        uiView.configuration.userContentController.removeScriptMessageHandler(
            forName: BrowserBridgeMessage.playback
        )
        uiView.configuration.userContentController.removeScriptMessageHandler(
            forName: BrowserBridgeMessage.interaction
        )
        if BrowserCommands.shared.web === uiView {
            BrowserCommands.shared.web = nil
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate,
                             WKScriptMessageHandler {
        var parent: BrowserWebView
        weak var web: WKWebView?
        var lastTick = 0
        private var recoveredWebProcess = false
        private var observations: [NSKeyValueObservation] = []

        init(_ parent: BrowserWebView) {
            self.parent = parent
        }

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard let body = message.body as? [String: Any] else { return }
            if message.name == BrowserBridgeMessage.playback {
                let active = (body["active"] as? Bool)
                    ?? ((body["active"] as? NSNumber)?.boolValue ?? false)
                DispatchQueue.main.async { [weak self] in
                    self?.parent.onPlaybackActive(active)
                }
            } else if message.name == BrowserBridgeMessage.interaction {
                let canvas = (body["canvas"] as? Bool)
                    ?? ((body["canvas"] as? NSNumber)?.boolValue ?? false)
                DispatchQueue.main.async { [weak self] in
                    self?.parent.onPageInteraction(canvas)
                }
            }
        }

        func observe(_ web: WKWebView) {
            observations.append(
                web.observe(\.estimatedProgress, options: [.new]) {
                    [weak self] view, _ in
                    DispatchQueue.main.async {
                        self?.parent.progress = view.estimatedProgress
                    }
                }
            )
            observations.append(
                web.observe(\.canGoBack, options: [.new]) {
                    [weak self] view, _ in
                    DispatchQueue.main.async {
                        self?.parent.canBack = view.canGoBack
                    }
                }
            )
            observations.append(
                web.observe(\.canGoForward, options: [.new]) {
                    [weak self] view, _ in
                    DispatchQueue.main.async {
                        self?.parent.canForward = view.canGoForward
                    }
                }
            )
            observations.append(
                web.observe(\.url, options: [.new]) { [weak self] view, _ in
                    DispatchQueue.main.async {
                        guard let url = view.url else { return }
                        self?.parent.currentURL = url
                        if self?.parent.addressEditing != true {
                            self?.parent.address = url.absoluteString
                        }
                    }
                }
            )
            observations.append(
                web.observe(\.title, options: [.new]) {
                    [weak self] view, _ in
                    DispatchQueue.main.async {
                        let value = (view.title ?? "")
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        self?.parent.title = value.isEmpty
                            ? Tr("浏览器") : value
                    }
                }
            )
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            let scheme = url.scheme?.lowercased() ?? ""
            if scheme != "http", scheme != "https" {
                if ExternalLinkRouter.prefersNativeCheckout(
                    url,
                    source: webView.url
                ) {
                    UIApplication.shared.open(url)
                }
                // Content pages and social/food discovery remain inside the
                // WebKit session. Only allowlisted native checkout schemes
                // leave the app.
                decisionHandler(.cancel)
                return
            }
            if ExternalLinkRouter.prefersNativeCheckout(
                url,
                source: webView.url
            ) {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            if navigationAction.shouldPerformDownload {
                decisionHandler(.download)
                return
            }
            decisionHandler(.allow)
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationResponse: WKNavigationResponse,
            decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
        ) {
            decisionHandler(
                BrowserDownloadStore.shared.isDownloadable(navigationResponse)
                    ? .download : .allow
            )
        }

        func webView(
            _ webView: WKWebView,
            navigationAction: WKNavigationAction,
            didBecome download: WKDownload
        ) {
            BrowserDownloadStore.shared.track(
                download,
                url: navigationAction.request.url
            )
        }

        func webView(
            _ webView: WKWebView,
            navigationResponse: WKNavigationResponse,
            didBecome download: WKDownload
        ) {
            BrowserDownloadStore.shared.track(
                download,
                url: navigationResponse.response.url
            )
        }

        func webView(
            _ webView: WKWebView,
            didStartProvisionalNavigation navigation: WKNavigation!
        ) {
            parent.loading = true
            parent.progress = max(0.02, parent.progress)
            parent.loadError = ""
        }

        func webView(
            _ webView: WKWebView,
            didFinish navigation: WKNavigation!
        ) {
            parent.loading = false
            parent.progress = 1
            recoveredWebProcess = false
            parent.canBack = webView.canGoBack
            parent.canForward = webView.canGoForward
            if !parent.privateMode, let url = webView.url {
                parent.onVisit(url, webView.title ?? "")
            }
        }

        func webView(
            _ webView: WKWebView,
            didCommit navigation: WKNavigation!
        ) {
            guard !parent.privateMode, let url = webView.url else { return }
            parent.onVisit(url, webView.title ?? "")
        }

        func webView(
            _ webView: WKWebView,
            didFail navigation: WKNavigation!,
            withError error: Error
        ) {
            parent.loading = false
            if (error as NSError).code != NSURLErrorCancelled {
                parent.loadError = error.localizedDescription
            }
        }

        func webView(
            _ webView: WKWebView,
            didFailProvisionalNavigation navigation: WKNavigation!,
            withError error: Error
        ) {
            parent.loading = false
            if (error as NSError).code != NSURLErrorCancelled {
                parent.loadError = error.localizedDescription
            }
        }

        func webView(
            _ webView: WKWebView,
            didReceive challenge: URLAuthenticationChallenge,
            completionHandler: @escaping (
                URLSession.AuthChallengeDisposition,
                URLCredential?
            ) -> Void
        ) {
            completionHandler(.performDefaultHandling, nil)
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            guard !recoveredWebProcess else {
                parent.loadError = "网页进程已退出，请重试"
                return
            }
            recoveredWebProcess = true
            parent.onWebProcessTerminated()
            let target = webView.url
                ?? parent.initialURL
                ?? parent.currentURL
            if let target {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    webView.load(URLRequest(url: target))
                }
            }
        }

        func webView(
            _ webView: WKWebView,
            requestMediaCapturePermissionFor origin: WKSecurityOrigin,
            initiatedByFrame frame: WKFrameInfo,
            type: WKMediaCaptureType,
            decisionHandler: @escaping (WKPermissionDecision) -> Void
        ) {
            // Let iOS present the normal camera/microphone consent prompt.
            // This keeps video calls and WebRTC games inside the browser
            // without silently granting access to any site.
            decisionHandler(.prompt)
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil,
               let url = navigationAction.request.url {
                parent.onNewWindow(url)
            }
            return nil
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptAlertPanelWithMessage message: String,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping () -> Void
        ) {
            let alert = UIAlertController(
                title: webView.url?.host,
                message: message,
                preferredStyle: .alert
            )
            alert.addAction(
                UIAlertAction(title: Tr("知道了"), style: .default) { _ in
                    completionHandler()
                }
            )
            topController()?.present(alert, animated: true)
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptConfirmPanelWithMessage message: String,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping (Bool) -> Void
        ) {
            let alert = UIAlertController(
                title: webView.url?.host,
                message: message,
                preferredStyle: .alert
            )
            alert.addAction(
                UIAlertAction(title: Tr("取消"), style: .cancel) { _ in
                    completionHandler(false)
                }
            )
            alert.addAction(
                UIAlertAction(title: Tr("确定"), style: .default) { _ in
                    completionHandler(true)
                }
            )
            topController()?.present(alert, animated: true)
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptTextInputPanelWithPrompt prompt: String,
            defaultText: String?,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping (String?) -> Void
        ) {
            let alert = UIAlertController(
                title: webView.url?.host,
                message: prompt,
                preferredStyle: .alert
            )
            alert.addTextField { field in
                field.text = defaultText
            }
            alert.addAction(
                UIAlertAction(title: Tr("取消"), style: .cancel) { _ in
                    completionHandler(nil)
                }
            )
            alert.addAction(
                UIAlertAction(title: Tr("确定"), style: .default) { _ in
                    completionHandler(alert.textFields?.first?.text)
                }
            )
            topController()?.present(alert, animated: true)
        }

        private func topController() -> UIViewController? {
            var controller = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first(where: { $0.isKeyWindow })?
                .rootViewController
            while let presented = controller?.presentedViewController {
                controller = presented
            }
            return controller
        }
    }
}

private struct BrowserStartPage: View {
    let history: [BrowserVisit]
    let bookmarks: [BrowserBookmark]
    let onOpen: (URL) -> Void
    let onPrivate: () -> Void
    let onInteraction: () -> Void

    var body: some View {
        ZStack {
            BrowserCanvas()

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 9) {
                        Text("XINGYAN · WEB")
                            .font(.system(size: 10.5, weight: .semibold,
                                          design: .rounded))
                            .tracking(1.45)
                            .foregroundStyle(BrowserVisual.accent)
                        HStack(spacing: 11) {
                            BrowserBrandMark(size: 34)
                            Text(Tr("星言浏览器"))
                                .font(pf(31, .bold))
                                .foregroundStyle(BrowserVisual.ink)
                            Spacer()
                            Button(action: onPrivate) {
                                Image(systemName: "eye.slash.fill")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(BrowserVisual.accent)
                                    .frame(width: 44, height: 44)
                                    .background {
                                        ZStack {
                                            NativeMediaGlassSurface(
                                                shape: AnyShape(Circle()),
                                                interactive: true,
                                                showsEdge: false
                                            )
                                            Circle()
                                                .fill(
                                                    BrowserVisual.surface.opacity(0.38)
                                                )
                                            Circle()
                                                .stroke(
                                                    BrowserVisual.hairline.opacity(0.82),
                                                    lineWidth: 0.7
                                                )
                                        }
                                    }
                                    .shadow(
                                        color: BrowserVisual.shadow.opacity(0.62),
                                        radius: 12,
                                        y: 5
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Tr("无痕浏览"))
                        }
                        Text(Tr("网页、视频、游戏，都留在同一片安静的界面里"))
                            .font(pf(13.5))
                            .foregroundStyle(BrowserVisual.secondaryInk)
                    }

                    if !bookmarks.isEmpty {
                        BrowserStartSection(
                            title: Tr("书签"),
                            rows: bookmarks.prefix(4).map {
                                BrowserStartRow(
                                    title: $0.title,
                                    subtitle: $0.link?.host ?? "",
                                    icon: "bookmark.fill",
                                    url: $0.link
                                )
                            },
                            onOpen: onOpen
                        )
                    }

                    if !history.isEmpty {
                        BrowserStartSection(
                            title: Tr("最近访问"),
                            rows: history.prefix(8).map {
                                BrowserStartRow(
                                    title: $0.title,
                                    subtitle: $0.link?.host ?? "",
                                    icon: "clock",
                                    url: $0.link
                                )
                            },
                            onOpen: onOpen
                        )
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 74)
                .padding(.bottom, 36)
            }
        }
        .contentShape(Rectangle())
        .simultaneousGesture(
            TapGesture().onEnded {
                onInteraction()
            }
        )
    }
}

private struct BrowserBrandMark: View {
    let size: CGFloat
    @Environment(\.colorScheme) private var scheme

    private static let lightOrbit: UIImage? = {
        guard let path = Bundle.main.path(
            forResource: "app-icon-starorbit-glass-1024",
            ofType: "png"
        ) else { return nil }
        return UIImage(contentsOfFile: path)
    }()

    private static let darkOrbit: UIImage? = {
        guard let path = Bundle.main.path(
            forResource: "app-icon-starorbit-glass-dark-1024",
            ofType: "png"
        ) else { return nil }
        return UIImage(contentsOfFile: path)
    }()

    private var orbitIcon: UIImage? {
        scheme == .dark ? (Self.darkOrbit ?? Self.lightOrbit)
                        : Self.lightOrbit
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.28,
                                     style: .continuous)
        Group {
            if let icon = orbitIcon {
                Image(uiImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fill)
                    .frame(width: size, height: size)
                    .clipShape(shape)
            } else {
                ZStack {
                    shape
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0x25423A),
                                         Color(hex: 0x10201D),
                                         Color(hex: 0x090C0D)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Circle()
                        .stroke(Color.white.opacity(0.20), lineWidth: 0.7)
                        .padding(size * 0.17)
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [Color(hex: 0x8CF2CF).opacity(0.92),
                                         Color(hex: 0x4C8BFF).opacity(0.74)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: max(0.8, size * 0.040)
                        )
                        .padding(size * 0.11)
                    Image(systemName: "location.north.fill")
                        .font(.system(size: size * 0.36, weight: .bold))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color.white, Color(hex: 0x8CF2CF)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .rotationEffect(.degrees(-28))
                    LinearGradient(
                        colors: [Color.white.opacity(0.22), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                    .clipShape(shape)
                }
            }
        }
        .frame(width: size, height: size)
        .overlay {
            shape.stroke(Color.white.opacity(0.24), lineWidth: 0.65)
        }
        .shadow(color: Color.black.opacity(0.20), radius: size * 0.12,
                y: size * 0.06)
        .accessibilityLabel(Tr("星言浏览器"))
    }
}

private struct BrowserStartRow: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let icon: String
    let url: URL?
}

private struct BrowserStartSection: View {
    let title: String
    let rows: [BrowserStartRow]
    let onOpen: (URL) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title)
                .font(pf(13.5, .semibold))
                .foregroundStyle(BrowserVisual.secondaryInk)
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.element.id) {
                    index, row in
                    Button {
                        if let url = row.url { onOpen(url) }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: row.icon)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(BrowserVisual.accent)
                                .frame(width: 32, height: 32)
                                .background(
                                    BrowserVisual.accentSoft,
                                    in: Circle()
                                )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(row.title)
                                    .font(pf(14, .medium))
                                    .foregroundStyle(BrowserVisual.ink)
                                    .lineLimit(1)
                                Text(row.subtitle)
                                    .font(pf(11))
                                    .foregroundStyle(BrowserVisual.tertiaryInk)
                                    .lineLimit(1)
                            }
                            Spacer()
                        }
                        .frame(height: 52)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if index < rows.count - 1 {
                        Rectangle()
                            .fill(BrowserVisual.hairline.opacity(0.8))
                            .frame(height: 0.5)
                            .padding(.leading, 44)
                    }
                }
            }
            .padding(.horizontal, 13)
            .background {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(BrowserVisual.surface.opacity(0.80))
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(BrowserVisual.hairline.opacity(0.86),
                                    lineWidth: 0.6)
                    }
                    .shadow(color: BrowserVisual.shadow.opacity(0.32),
                            radius: 14, y: 5)
            }
        }
    }
}

private struct BrowserTabsSheet: View {
    @Binding var tabs: [BrowserTab]
    @Binding var active: UUID
    let onSelect: (UUID) -> Void
    let onClose: (UUID) -> Void
    let onNew: () -> Void
    let onPrivate: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(tabs) { tab in
                    Button {
                        onSelect(tab.id)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: tab.isPrivate
                                  ? "eye.slash.fill" : "globe")
                                .foregroundStyle(tab.id == active
                                                 ? BrowserVisual.accent
                                                 : BrowserVisual.tertiaryInk)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(tab.title)
                                    .font(pf(15, .medium))
                                    .foregroundStyle(BrowserVisual.ink)
                                    .lineLimit(1)
                                Text(tab.url?.host ?? Tr("空白标签页"))
                                    .font(pf(11.5))
                                    .foregroundStyle(BrowserVisual.secondaryInk)
                                    .lineLimit(1)
                            }
                            Spacer()
                            if tab.id == active {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(BrowserVisual.accent)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .swipeActions {
                        Button(role: .destructive) {
                            onClose(tab.id)
                        } label: {
                            Label(Tr("关闭"), systemImage: "xmark")
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background { BrowserCanvas() }
            .navigationTitle(Tr("标签页"))
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: onPrivate) {
                        Image(systemName: "eye.slash")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: onNew) {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

private struct SafariTabsSheet: View {
    @Binding var tabs: [BrowserTab]
    @Binding var active: UUID
    let onSelect: (UUID) -> Void
    let onClose: (UUID) -> Void
    let onNew: () -> Void
    let onPrivate: () -> Void

    @Environment(\.dismiss) private var dismiss

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(tabs) { tab in
                        tabCard(tab)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 96)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(Tr("标签页"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(Tr("完成")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                bottomBar
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func tabCard(_ tab: BrowserTab) -> some View {
        let selected = tab.id == active
        return Button {
            onSelect(tab.id)
            dismiss()
        } label: {
            VStack(spacing: 0) {
                ZStack {
                    LinearGradient(
                        colors: tab.isPrivate
                            ? [Color(hex: 0x34343A), Color(hex: 0x16161A)]
                            : [BrowserVisual.accent.opacity(0.24),
                               Color(uiColor: .secondarySystemGroupedBackground)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "sparkles")
                        .font(.system(size: 82, weight: .ultraLight))
                        .foregroundStyle(BrowserVisual.accent.opacity(0.09))
                        .offset(x: 34, y: 28)
                    Image(systemName: tab.isPrivate
                          ? "eye.slash.fill" : "globe.asia.australia.fill")
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(BrowserVisual.secondaryInk)
                    VStack {
                        HStack {
                            if tab.isPrivate {
                                Label(Tr("无痕"), systemImage: "eye.slash.fill")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 7)
                                    .frame(height: 20)
                                    .background(Color.black.opacity(0.34),
                                                in: Capsule())
                            }
                            Spacer()
                            if selected {
                                Circle()
                                    .fill(BrowserVisual.accent)
                                    .frame(width: 9, height: 9)
                                    .overlay {
                                        Circle()
                                            .stroke(Color.white.opacity(0.72),
                                                    lineWidth: 1)
                                    }
                            }
                        }
                        Spacer()
                    }
                    .padding(8)
                }
                .frame(height: 118)

                VStack(alignment: .leading, spacing: 3) {
                    Text(tab.title.isEmpty ? Tr("空白标签页") : tab.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(BrowserVisual.ink)
                        .lineLimit(1)
                    Text(tab.url?.host ?? Tr("新标签页"))
                        .font(.system(size: 10.5))
                        .foregroundStyle(BrowserVisual.secondaryInk)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .background(BrowserVisual.surface)
            }
            .clipShape(RoundedRectangle(cornerRadius: 18,
                                        style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(
                        selected
                            ? BrowserVisual.accent.opacity(0.72)
                            : BrowserVisual.hairline.opacity(0.70),
                        lineWidth: selected ? 1.2 : 0.6
                    )
            }
            .shadow(color: .black.opacity(selected ? 0.14 : 0.07),
                    radius: selected ? 9 : 5,
                    y: selected ? 4 : 2)
            .overlay(alignment: .topTrailing) {
                Button {
                    onClose(tab.id)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(BrowserVisual.secondaryInk)
                        .frame(width: 24, height: 24)
                        .background(NativeMediaGlassCircleBackground())
                }
                .buttonStyle(.plain)
                .padding(6)
                .accessibilityLabel(Tr("关闭标签页"))
            }
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) {
                onClose(tab.id)
            } label: {
                Label(Tr("关闭标签页"), systemImage: "xmark")
            }
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 18) {
            Button(action: onPrivate) {
                Label(Tr("无痕"), systemImage: "eye.slash")
                    .font(.system(size: 13, weight: .medium))
            }

            Spacer()

            Button(action: onNew) {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(BrowserVisual.accent, in: Circle())
            }
            .accessibilityLabel(Tr("新建标签页"))

            Spacer()

            Text("\(tabs.count)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(BrowserVisual.secondaryInk)
                .frame(minWidth: 32)
        }
        .foregroundStyle(BrowserVisual.ink)
        .padding(.horizontal, 24)
        .frame(height: 58)
        .background(.bar)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(BrowserVisual.hairline.opacity(0.62))
                .frame(height: 0.5)
        }
    }
}

private struct BrowserHistorySheet: View {
    @ObservedObject var store: BrowserDataStore
    let onOpen: (URL) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(store.history) { item in
                Button {
                    if let url = item.link { onOpen(url) }
                    dismiss()
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title)
                            .font(pf(14.5, .medium))
                            .foregroundStyle(BrowserVisual.ink)
                            .lineLimit(1)
                        Text(item.link?.host ?? item.url)
                            .font(pf(11.5))
                            .foregroundStyle(BrowserVisual.secondaryInk)
                            .lineLimit(1)
                    }
                }
                .buttonStyle(.plain)
            }
            .scrollContentBackground(.hidden)
            .background { BrowserCanvas() }
            .overlay {
                if store.history.isEmpty {
                    BrowserEmptyState(
                        icon: "clock",
                        title: Tr("还没有浏览记录")
                    )
                }
            }
            .navigationTitle(Tr("历史记录"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(Tr("清空")) { store.clearHistory() }
                        .disabled(store.history.isEmpty)
                }
            }
        }
    }
}

private struct BrowserEmptyState: View {
    let icon: String
    let title: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 27, weight: .regular))
                .foregroundStyle(BrowserVisual.tertiaryInk)
            Text(title)
                .font(pf(14, .medium))
                .foregroundStyle(BrowserVisual.secondaryInk)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct BrowserBookmarksSheet: View {
    @ObservedObject var store: BrowserDataStore
    let onOpen: (URL) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(store.bookmarks) { item in
                Button {
                    if let url = item.link { onOpen(url) }
                    dismiss()
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title)
                            .font(pf(14.5, .medium))
                            .foregroundStyle(BrowserVisual.ink)
                            .lineLimit(1)
                        Text(item.link?.host ?? item.url)
                            .font(pf(11.5))
                            .foregroundStyle(BrowserVisual.secondaryInk)
                            .lineLimit(1)
                    }
                }
                .buttonStyle(.plain)
            }
            .scrollContentBackground(.hidden)
            .background { BrowserCanvas() }
            .overlay {
                if store.bookmarks.isEmpty {
                    BrowserEmptyState(
                        icon: "bookmark",
                        title: Tr("还没有书签")
                    )
                }
            }
            .navigationTitle(Tr("书签"))
        }
    }
}

private struct BrowserReaderSheet: View {
    let title: String
    let html: String
    let text: String
    @Environment(\.dismiss) private var dismiss

    private var readableHTML: String {
        if !html.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return html
        }
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return ""
        }
        let escaped = text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\n\n", with: "</p><p>")
            .replacingOccurrences(of: "\n", with: "<br>")
        return "<p>\(escaped)</p>"
    }

    var body: some View {
        NavigationStack {
            Group {
                if readableHTML.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 34, weight: .regular))
                            .foregroundStyle(BrowserVisual.tertiaryInk)
                        Text(Tr("此页面没有可阅读正文"))
                            .font(pf(16, .semibold))
                            .foregroundStyle(BrowserVisual.ink)
                        Text(Tr("游戏、视频或纯应用页面保持原样展示"))
                            .font(pf(13))
                            .foregroundStyle(BrowserVisual.secondaryInk)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(28)
                } else {
                    BrowserReaderHTMLView(html: readableHTML)
                        .accessibilityLabel(Text(title))
                }
            }
            .background { BrowserCanvas() }
            .navigationTitle(Tr("阅读模式"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(Tr("完成")) { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

private struct BrowserReaderHTMLView: UIViewRepresentable {
    let html: String

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = false
        config.websiteDataStore = .nonPersistent()
        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.backgroundColor = .clear
        web.scrollView.contentInsetAdjustmentBehavior = .automatic
        context.coordinator.lastHTML = html
        web.loadHTMLString(document(html), baseURL: nil)
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        guard context.coordinator.lastHTML != html else { return }
        context.coordinator.lastHTML = html
        web.loadHTMLString(document(html), baseURL: nil)
    }

    private func document(_ body: String) -> String {
        """
        <!doctype html>
        <html>
        <head>
        <meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
        <style>
        :root {
          color-scheme: light dark;
          --canvas: #f7f9f6;
          --ink: #131816;
          --secondary: #68736d;
          --accent: #14805f;
          --rule: #dce3de;
          --quote: #eef4f0;
        }
        @media (prefers-color-scheme: dark) {
          :root {
            --canvas: #080b0a;
            --ink: #f2f5f3;
            --secondary: #a2aca7;
            --accent: #66dfb9;
            --rule: #2b322e;
            --quote: #151d1a;
          }
        }
        * { box-sizing: border-box; }
        html, body {
          margin: 0;
          background: var(--canvas);
          color: var(--ink);
          -webkit-text-size-adjust: 100%;
        }
        body {
          padding: 20px 22px 64px;
          font: 18px/1.82 -apple-system, BlinkMacSystemFont, "SF Pro Text",
                "PingFang SC", "Hiragino Sans GB", sans-serif;
          letter-spacing: -0.005em;
          overflow-wrap: anywhere;
        }
        h1, h2, h3, h4 {
          color: var(--ink);
          letter-spacing: -0.025em;
          line-height: 1.28;
          margin: 1.45em 0 .62em;
        }
        h1 { font-size: 30px; }
        h2 { font-size: 24px; }
        h3 { font-size: 20px; }
        p, li, blockquote { text-wrap: pretty; }
        p { margin: 0 0 1.05em; }
        a { color: var(--accent); text-decoration-thickness: .06em; }
        img {
          display: block;
          max-width: 100%;
          height: auto;
          margin: 1.2em auto;
          border-radius: 16px;
          background: var(--quote);
        }
        figure { margin: 1.35em 0; }
        figcaption {
          color: var(--secondary);
          font-size: 13px;
          line-height: 1.5;
          text-align: center;
        }
        blockquote {
          margin: 1.2em 0;
          padding: 12px 15px;
          background: var(--quote);
          border-left: 3px solid var(--accent);
          border-radius: 4px 12px 12px 4px;
          color: var(--secondary);
        }
        pre {
          overflow-x: auto;
          padding: 14px;
          background: var(--quote);
          border: 1px solid var(--rule);
          border-radius: 14px;
          font-size: 14px;
          line-height: 1.55;
        }
        code {
          font-family: ui-monospace, "SFMono-Regular", Menlo, monospace;
        }
        hr {
          border: 0;
          border-top: 1px solid var(--rule);
          margin: 2em 0;
        }
        table {
          width: 100%;
          border-collapse: collapse;
          display: block;
          overflow-x: auto;
        }
        th, td {
          padding: 8px 10px;
          border: 1px solid var(--rule);
        }
        ::selection { background: color-mix(in srgb, var(--accent) 28%, transparent); }
        </style>
        </head>
        <body>\(body)</body>
        </html>
        """
    }

    final class Coordinator {
        var lastHTML = ""
    }
}
