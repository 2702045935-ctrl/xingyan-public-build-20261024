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
    "slice(0, 200)" in SERVER
    and "硬限制为 200 个入口" in DOC
    and "同一时间只运行一个" in DOC,
    "the current catalog and single-runtime capacity must remain explicit",
)
require(
    "GameRuntimeAssets.download" in MINI
    and "Caches" not in MINI
    and "miniapps/\\(app.id)" in MINI,
    "mini-app packages must stay in the on-demand cache, not the IPA",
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
