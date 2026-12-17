#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
BROWSER = (ROOT / "Sources" / "InAppBrowser.swift").read_text(
    encoding="utf-8"
)
DOWNLOADS = (ROOT / "Sources" / "BrowserDownloads.swift").read_text(
    encoding="utf-8"
)
CLOUD = (ROOT / "Sources" / "BrowserCloudSync.swift").read_text(
    encoding="utf-8"
)
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
BOT = (ROOT / "Sources" / "BotChatView.swift").read_text(encoding="utf-8")
AI = (ROOT / "Sources" / "AIWorkspaceView.swift").read_text(encoding="utf-8")
NEWS = (ROOT / "Sources" / "NewsView.swift").read_text(encoding="utf-8")
ARTICLES = (ROOT / "Sources" / "OfficialAccounts.swift").read_text(
    encoding="utf-8"
)
SEARCH = (ROOT / "Sources" / "SearchAllView.swift").read_text(encoding="utf-8")
SEARCH_PAGE = (ROOT / "Sources" / "SearchPage.swift").read_text(
    encoding="utf-8"
)
SCANNER = (ROOT / "Sources" / "ScannerView.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("browser verification failed: " + message)


require(
    "import WebKit" in BROWSER
    and "WKWebView(frame: .zero, configuration: config)" in BROWSER
    and "allowsBackForwardNavigationGestures = !gameMode" in BROWSER
    and "performDefaultHandling" in BROWSER
    and "ServerTrustPolicy.canAccept" not in BROWSER,
    "browser must use WebKit with normal system certificate handling",
)
require(
    "ExternalLinkRouter.prefersNativeCheckout" in BROWSER
    and "Content pages and social/food discovery remain inside" in BROWSER
    and "decisionHandler(.cancel)" in BROWSER
    and "removeData" not in BROWSER,
    "WEB links must stay in the persistent in-app WebKit session",
)
require(
    "struct InAppBrowserView" in BROWSER
    and "private struct BrowserTab" in BROWSER
    and "BrowserTabsSheet" in BROWSER
    and "static let processPool = WKProcessPool()" in BROWSER
    and "static let privateStore = WKWebsiteDataStore.nonPersistent()" in BROWSER
    and "static let persistentStore = WKWebsiteDataStore.default()" in BROWSER
    and "config.processPool = BrowserWebSession.processPool" in BROWSER
    and "onNewWindow" in BROWSER,
    "browser must provide tabs and isolated private browsing",
)
require(
    ".fullScreenCover(item: $web) { SafariSheet(url: $0.url).ignoresSafeArea() }" in CHAT
    and ".sheet(item: $web) { SafariSheet(url: $0.url) }" in BOT
    and "SafariSheet(url: $0.url)" in AI
    and "SafariSheet(url: w.url).ignoresSafeArea()" in NEWS
    and ".sheet(item: $web) { w in SafariSheet(url: w.url).ignoresSafeArea() }" in ARTICLES
    and "SafariSheet(url: searchBrowserURL)" in SEARCH
    and "InAppBrowserView" not in SEARCH
    and "SafariSheet(url: searchBrowserURL)" in SEARCH_PAGE
    and "InAppBrowserView" not in SEARCH_PAGE
    and "SafariSheet(url: url)" in SCANNER
    and "InAppBrowserView" not in SCANNER
    and "InAppBrowserView(initialURL:" not in CHAT,
    "content and search links must use the original Safari container rather than browser chrome",
)
require(
    "BrowserDataStore" in BROWSER
    and "record(url: URL" in BROWSER
    and "toggleBookmark" in BROWSER
    and "BrowserHistorySheet" in BROWSER
    and "BrowserBookmarksSheet" in BROWSER,
    "browser must persist history and bookmarks",
)
require(
    "static let shared = BrowserDataStore()" in BROWSER
    and "@StateObject private var dataStore = BrowserDataStore.shared" in BROWSER
    and "UserDefaults.standard.synchronize()" in BROWSER
    and "didCommit navigation: WKNavigation!" in BROWSER
    and "dataStore.record(\n                url: url,\n                title: url.host" in BROWSER,
    "history must record user submission, document commit and final title",
)
require(
    "struct BrowserCloudEntry: Codable" in CLOUD
    and "func syncBrowser(history: [BrowserCloudEntry]" in API
    and '"/api/browser/sync"' in API
    and "scheduleCloudSync()" in BROWSER
    and "syncTask?.cancel()" in BROWSER
    and "visitByURL[row.url]" in BROWSER
    and "bookmarkByURL[row.url]" in BROWSER
    and "parts[0] === 'browser' && parts[1] === 'sync'" in SERVER
    and "mergeBrowserSyncRows(history, body.history, 200)" in SERVER
    and "mergeBrowserSyncRows(bookmarks, body.bookmarks, 500)" in SERVER,
    "history and bookmarks must sync through the account with URL+timestamp merge",
)
require(
    "private struct BrowserSessionSnapshot: Codable" in BROWSER
    and "private enum BrowserSessionStore" in BROWSER
    and "BrowserSessionStore.load()" in BROWSER
    and "BrowserSessionStore.save(" in BROWSER
    and 'forResource: "app-icon-starorbit-glass-1024"' in BROWSER
    and 'forResource: "app-icon-starorbit-glass-dark-1024"' in BROWSER
    and "private static let lightOrbit: UIImage?" in BROWSER
    and 'cp app-icon-starorbit-glass-1024.png "$APP/"' in WORKFLOW
    and 'cp app-icon-starorbit-glass-dark-1024.png "$APP/"' in WORKFLOW,
    "browser tabs and the geometric star-orbit brand must recover correctly",
)
require(
    "final class BrowserDownloadStore" in DOWNLOADS
    and "WKDownloadDelegate" in DOWNLOADS
    and "decideDestinationUsing" in DOWNLOADS
    and "didReceiveTotalBytes" in DOWNLOADS
    and "downloadDidFinish" in DOWNLOADS
    and "didFailWithError" in DOWNLOADS
    and "struct BrowserDownloadsSheet" in DOWNLOADS
    and "BrowserDownloadStore.shared.isDownloadable" in BROWSER
    and "navigationAction: WKNavigationAction,\n            didBecome download" in BROWSER,
    "browser downloads must retain progress, destination and shareable files",
)
require(
    "webViewWebContentProcessDidTerminate" in BROWSER
    and "recoveredWebProcess" in BROWSER
    and 'showBrowserNotice(Tr("网页进程已恢复"))' in BROWSER,
    "terminated web processes must be restored without losing the tab",
)
require(
    "WKFindConfiguration" in BROWSER
    and "func reader(" in BROWSER
    and "BrowserReaderSheet" in BROWSER
    and "customUserAgent" in BROWSER,
    "browser must provide find-in-page, reader mode and desktop mode",
)
require(
    '[itemprop="articleBody"]' in BROWSER
    and "clone.querySelectorAll(" in BROWSER
    and "const allowed = new Set([" in BROWSER
    and "element.getAttribute('data-src')" in BROWSER
    and "html: (clone.innerHTML || '').slice(0, 180000)" in BROWSER
    and "private struct BrowserReaderHTMLView" in BROWSER
    and 'Tr("此页面没有可阅读正文")' in BROWSER
    and "prefers-color-scheme: dark" in BROWSER,
    "every readable page must use sanitized rich HTML in the native reader",
)
require(
    "enum BrowserVisual" in BROWSER
    and "struct BrowserCanvas" in BROWSER
    and "private struct BrowserFloatingGlassField" in BROWSER
    and "NativeMediaGlassSurface(" in BROWSER
    and "BrowserVisual.webBackground" in BROWSER
    and ".background(Color.white)" not in BROWSER
    and "web.backgroundColor = .white" not in BROWSER
    and "dark: systemAppearance.scheme == .dark" in BROWSER
    and "BrowserSystemTraitReader" in BROWSER
    and ".preferredColorScheme(systemAppearance.scheme)" in BROWSER,
    "browser chrome must use adaptive light/dark surfaces and floating glass",
)
require(
    "@State private var gameMode = false" in BROWSER
    and "@State private var chromeVisible = true" in BROWSER
    and "if gameMode && chromeVisible {\n                    gameModeControls" in BROWSER
    and "if !gameMode && chromeVisible {\n                    VStack {\n                        Spacer()\n                        bottomToolbar" in BROWSER
    and 'Button(gameMode ? Tr("退出游戏模式") : Tr("进入游戏模式"))' in BROWSER
    and "web.scrollView.isScrollEnabled = !gameMode" in BROWSER
    and "web.isMultipleTouchEnabled = gameMode" in BROWSER
    and "web.scrollView.pinchGestureRecognizer?.isEnabled = !gameMode" in BROWSER
    and "GameRuntimeJavaScript.performance" in BROWSER
    and "config.preferences.isElementFullscreenEnabled = true" in BROWSER,
    "game mode must use full-screen low-latency touch and removable chrome",
)
require(
    "BrowserPlaybackJavaScript.bridge" in BROWSER
    and "forMainFrameOnly: false" in BROWSER
    and "document.addEventListener('play', reportPlayback, true)" in BROWSER
    and "document.addEventListener('pause', reportLater, true)" in BROWSER
    and "document.querySelectorAll('video,audio')" in BROWSER
    and "BrowserBridgeMessage.interaction" in BROWSER
    and "node.closest('canvas')" in BROWSER
    and "WKScriptMessageHandler" in BROWSER
    and "removeScriptMessageHandler" in BROWSER
    and "private func handlePlaybackState(_ active: Bool)" in BROWSER
    and "if active {\n            scheduleChromeHide(after: 1.2)" in BROWSER
    and "scheduleChromeHide(after: 1.2)" in BROWSER
    and "Task.sleep(" in BROWSER
    and "chromeVisible = false" in BROWSER,
    "video playback and canvas game activity must fade browser chrome without polling",
)
require(
    BROWSER.count("web.scrollView.contentInset.bottom = 0") == 2
    and BROWSER.count("web.scrollView.verticalScrollIndicatorInsets.bottom = 0") == 2
    and "web.scrollView.contentInsetAdjustmentBehavior = .never" in BROWSER
    and "web.scrollView.contentInset.bottom = gameMode ? 0 : 82" not in BROWSER
    and ".statusBarHidden(true)" in BROWSER
    and ".persistentSystemOverlays(.hidden)" in BROWSER
    and "BrowserWebView(\n" in BROWSER
    and ".ignoresSafeArea()" in BROWSER,
    "a loaded webpage must fill the complete screen without a reserved "
    "browser-chrome band or safe-area letterbox",
)
require(
    "private func handlePageInteraction(canvas: Bool)" in BROWSER
    and "scheduleChromeHide(after: 2.4)" in BROWSER
    and ".onAppear {\n            scheduleChromeHide(after: 3.0)" in BROWSER
    and "onInteraction: {\n                            handlePageInteraction(canvas: false)" in BROWSER
    and "let onInteraction: () -> Void" in BROWSER
    and ".simultaneousGesture(\n            TapGesture().onEnded {" in BROWSER
    and ".onChange(of: loading)" in BROWSER
    and "scheduleChromeHide(after: 2.0)" in BROWSER
    and "guard currentURL != nil, !shouldShowStartPage else" not in BROWSER,
    "every browser page, including the start page, must auto-hide its chrome "
    "and restore it on any interaction before fading again",
)
require(
    BROWSER.count('TextField(Tr("搜索或输入网站"), text: $address)') == 1
    and "addressOverlay" not in BROWSER
    and "showAddress" not in BROWSER
    and "let onAddress" not in BROWSER
    and 'Button(Tr("输入网址")) {' in BROWSER
    and "gameMode = false\n                DispatchQueue.main.async {\n                    editingAddress = true" in BROWSER,
    "the browser must expose exactly one persistent website input",
)
require(
    "config.allowsAirPlayForMediaPlayback = true" in BROWSER
    and "config.allowsPictureInPictureMediaPlayback = true" in BROWSER
    and "config.mediaTypesRequiringUserActionForPlayback = []" in BROWSER
    and "config.preferences.isElementFullscreenEnabled = true" in BROWSER
    and "config.preferences.javaScriptCanOpenWindowsAutomatically = true" in BROWSER
    and "requestMediaCapturePermissionFor origin" in BROWSER
    and "decisionHandler(.prompt)" in BROWSER,
    "browser must support inline/fullscreen media, popups and consented WebRTC",
)
require(
    "python3 tools/verify-browser.py" in WORKFLOW,
    "browser regression must run in the iOS gate",
)

print("browser: passed")
