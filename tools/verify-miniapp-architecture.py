#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MINI_DIR = ROOT / "Modules" / "MiniAppFeature"
MINI = "\n".join(
    path.read_text(encoding="utf-8")
    for path in sorted(MINI_DIR.glob("*.swift"))
)
HOST = (ROOT / "Sources" / "MiniAppFeatureHost.swift").read_text(
    encoding="utf-8"
)
TAB = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
RUNTIME = (ROOT / "Sources" / "GameRuntime.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
DOC = (ROOT / "docs" / "ON_DEMAND_MODULES.md").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("mini-app architecture verification failed: " + message)


require(
    (MINI_DIR / "MiniApps.swift").is_file()
    and (MINI_DIR / "MiniAppFeatureSupport.swift").is_file()
    and not (ROOT / "Sources" / "MiniApps.swift").exists()
    and "public protocol MiniAppFeatureHost" in MINI
    and "public enum MiniAppFeature" in MINI
    and "public struct MiniAppCatalogView" in MINI
    and "AppState" not in MINI
    and "@EnvironmentObject" not in MINI
    and "XingyanMiniAppFeature.MiniAppCatalogView" in HOST
    and "final class MiniAppFeatureHostAdapter" in HOST
    and "struct MiniAppRuntimeHostView" in HOST
    and "XingyanMiniAppFeature.MiniAppRuntimeView(app: app)" in HOST
    and "if game.isGame" in TAB
    and "MiniAppRuntimeHostView(app: game)" in TAB
    and "module-name XingyanMiniAppFeature" in WORKFLOW
    and "Modules/MiniAppFeature/*.swift" in WORKFLOW
    and "-lXingyanMiniAppFeature" in WORKFLOW,
    "mini apps must compile as XingyanMiniAppFeature with one explicit host "
    "adapter instead of living inside Sources",
)
require(
    "miniAppWxBridge(base: API.shared.base)" in MINI
    and "func miniAppWxBridge(base: String)" in MINI
    and "miniAppWxBridge(token:" not in MINI,
    "the web runtime must never receive the account bearer token",
)
require(
    'name: "wxRequest"' in MINI
    and "window.webkit.messageHandlers.wxRequest.postMessage" in MINI
    and "window.__chrisRequestResolve" in MINI
    and "allowedAPIURL(rawURL)" in MINI
    and '["authorization", "cookie", "host", "content-length"]' in MINI,
    "wx.request must use the native same-origin request broker",
)
require(
    "DirectOnlySessionDelegate" in MINI
    and "willPerformHTTPRedirection" in MINI
    and "completionHandler(nil)" in MINI
    and "configuration.httpCookieAcceptPolicy = .never" in MINI,
    "mini-app requests must not follow redirects or share browser cookies",
)
require(
    "const MINIAPPS_LIMIT = 20000" in SERVER
    and "slice(0, MINIAPPS_LIMIT)" in SERVER
    and "function miniAppCatalogPage" in SERVER
    and "上限为 20,000 个入口" in DOC
    and "每页最多 60 项" in DOC
    and "同一时间只运行一个" in DOC,
    "the paginated catalog and bounded runtime capacity must remain explicit",
)
require(
    "actor MiniAppPackageStore" in MINI
    and "MiniAppPackageStore.shared.prepare" in MINI
    and "prepareSubpackage" in MINI
    and "refreshInBackground" in MINI
    and "versions" in MINI
    and "current.json" in MINI
    and "SHA256.hash" in MINI
    and "Caches" not in MINI
    and "staging-" in MINI,
    "mini-app packages must use atomic versioned caching, checksum validation, "
    "background refresh and on-demand subpackages outside the IPA",
)
require(
    "import JavaScriptCore" in MINI
    and "protocol MiniNativeBridgeExport: JSExport" in MINI
    and "JSContext()" in MINI
    and "struct MiniNativeNode" in MINI
    and "struct MiniNativeRuntimeView" in MINI
    and "public struct MiniAppRuntimeView" in MINI
    and "struct MiniNativeNodeView" in MINI
    and "struct MiniNativeStyleModifier" in MINI
    and "window.App = function" in MINI
    and "options.success" in MINI
    and "bridge.request(" in MINI
    and "MiniNativeBridge" in MINI,
    "new mini apps must execute through the in-app native runtime with "
    "JavaScriptCore, native component rendering and a real native bridge",
)
require(
    "public struct MiniAppCatalogPage" in MINI
    and "miniAppsPage(" in MINI
    and "api/miniapps?page=" in (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
    and "nextPage = 2" in MINI
    and "loadMoreIfNeeded" in MINI
    and "MiniAppAppleCardPressStyle" in MINI,
    "the catalog must page in the server and the mini-app share card must use "
    "the unified Apple grouped-card treatment",
)
require(
    "public init(from decoder: Decoder) throws" in MINI
    and "self.hasMore = try container.decodeIfPresent(" in MINI
    and "?? false" in MINI
    and "self.total = try container.decodeIfPresent(" in MINI,
    "catalog pages must tolerate legacy cells that return only an items array",
)
require(
    "static func dismantleUIView(_ webView: WKWebView," in MINI
    and "coordinator.shutdown()" in MINI
    and "controller?.removeAllScriptMessageHandlers()" in MINI
    and ".onDisappear {\n            box.shutdown()" in MINI,
    "closing a lightweight mini-app must tear down its web process links",
)
require(
    "allowsInlineMediaPlayback = true" in RUNTIME
    and "processPool" in RUNTIME
    and "websiteDataStore = .default()" in RUNTIME,
    "the shared WebKit runtime contract must stay visible for the next isolation phase",
)
require(
    "游戏使用原生 Metal/SpriteKit" in DOC
    and "不能把 WKWebView/H5 当作正式游戏引擎" in DOC
    and "现有 H5 游戏只保留兼容入口" in DOC
    and "最低稳定 60 FPS" in DOC
    and "不能只看平均 FPS" in DOC,
    "games and lightweight mini-apps must use separate runtimes",
)

print("miniapp-architecture: passed")
