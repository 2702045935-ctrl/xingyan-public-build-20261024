#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
RUNTIME = (ROOT / "Sources" / "GameRuntime.swift").read_text(encoding="utf-8")
GAMES = (ROOT / "Sources" / "GamesPageView.swift").read_text(encoding="utf-8")
MINIAPPS = "\n".join(
    path.read_text(encoding="utf-8")
    for path in sorted((ROOT / "Modules" / "MiniAppFeature").glob("*.swift"))
)
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(encoding="utf-8")
PUSH = (ROOT / "Sources" / "PushCenter.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("game-runtime verification failed: " + message)


require(
    "WKProcessPool" in RUNTIME
    and "GameRuntimeWarmup" in RUNTIME
    and "withThrowingTaskGroup" in RUNTIME
    and "delaysContentTouches = false" in RUNTIME
    and "devicePixelRatio" in RUNTIME
    and "powerPreference" in RUNTIME
    and "desynchronized" in RUNTIME,
    "the web runtime must reuse its process, prewarm, bound image load and cap render cost",
)
require(
    "GameRuntimeConfiguration.make(gameViewport: true)" in GAMES
    and "GameRuntimeConfiguration.configure(v)" in GAMES
    and "GameRuntimeWarmup.warm()" in GAMES
    and "GameRuntimeAssets.download(" in GAMES
    and 'scheme == "https"' in GAMES
    and 'Tr("网页游戏必须使用 HTTPS")' in GAMES
    and "v.load(URLRequest(url: remoteURL))" in GAMES
    and "gamePerformanceJS" not in GAMES,
    "game pages must use the shared runtime and bounded asset loader",
)
require(
    "static func setGameLandscape(_ requesterID: String, enabled: Bool)" in PUSH
    and 'updateLandscapeRequest("game:" + requesterID, enabled: enabled)' in PUSH
    and "@State private var landscapeRequesterID = UUID().uuidString" in GAMES
    and "PushCenter.setGameLandscape(\n"
        "                    landscapeRequesterID,\n"
        "                    enabled: true\n"
        "                )" in GAMES
    and "PushCenter.setGameLandscape(\n"
        "                    landscapeRequesterID,\n"
        "                    enabled: false\n"
        "                )" in GAMES
    and "window.__chrisGameViewportSync" in GAMES
    and "var lastViewportSize = CGSize.zero" in (ROOT / "Sources" / "FriendRank.swift").read_text(encoding="utf-8")
    and "static let viewport = \"\"\"" in RUNTIME
    and "viewport-fit=cover" in RUNTIME
    and "window.dispatchEvent(new Event('resize'))" in RUNTIME
    and "max-width:100vw;max-height:100vh" in RUNTIME
    and "chris-game-fullscreen-stage" in RUNTIME
    and "object-fit:contain!important" in RUNTIME
    and "object-fit:fill!important" not in RUNTIME
    and "#unity-container,#unity-canvas" in RUNTIME
    and "iframe{width:100%;height:100%;border:0}" in RUNTIME
    and "window.dispatchEvent(new Event('orientationchange'))" in RUNTIME
    and "window.visualViewport.dispatchEvent(new Event('resize'))" in RUNTIME
    and "Math.min(window.innerWidth, window.innerHeight) >= 600" in RUNTIME
    and "window.addEventListener(\n"
        "        'resize',\n"
        "        window.__chrisGameFullscreenStage" in RUNTIME,
    "every game must share a landscape requester, refresh its viewport after "
    "rotation, and expand its stage and app root edge-to-edge on phone "
    "landscape and an unfolded Duo while preserving canvas aspect, source "
    "resolution and unwrapped game input areas",
)
require(
    "@State private var chromeVisible = true" in GAMES
    and "scheduleGameChromeHide(after:" in GAMES
    and "Task.sleep(" in GAMES
    and "if chromeVisible {\n                miniCapsule" in GAMES
    and "if localIndex != nil && chromeVisible" in GAMES
    and "chrisGameInteraction" in GAMES
    and "onInteraction: revealGameChrome" in GAMES
    and "onInteraction: (() -> Void)?" in (
        ROOT / "Sources" / "FriendRank.swift"
    ).read_text(encoding="utf-8"),
    "game-center web games must fade native chrome and reveal it on page touch",
)
require(
    "isElementFullscreenEnabled = true" in RUNTIME
    and "WKContentRuleListStore" in RUNTIME
    and '"url-filter": "^http://"' in RUNTIME
    and "GameRuntimeSecurity.install(on:" in GAMES
    and "private var gameWebSafeAreaEdges: Edge.Set" in GAMES
    and "L.width > L.height ? [.horizontal, .top] : .all" in GAMES
    and ".ignoresSafeArea(edges: gameWebSafeAreaEdges)" in GAMES
    and "restoreFittedStage" in RUNTIME
    and "fitOverflowingStage" in RUNTIME
    and "window.__chrisGameFitStage" in RUNTIME
    and "target.dataset.chrisFit = '1'" in RUNTIME
    and "target.style.transformOrigin = 'top left'" in RUNTIME
    and "final class RankBridge: NSObject, WKScriptMessageHandler,\n                        WKNavigationDelegate, WKUIDelegate" in (
        ROOT / "Sources" / "FriendRank.swift"
    ).read_text(encoding="utf-8")
    and "requestMediaCapturePermissionFor" in (
        ROOT / "Sources" / "FriendRank.swift"
    ).read_text(encoding="utf-8")
    and "createWebViewWith" in (
        ROOT / "Sources" / "FriendRank.swift"
    ).read_text(encoding="utf-8")
    and "allowsLocalContent" in (
        ROOT / "Sources" / "FriendRank.swift"
    ).read_text(encoding="utf-8")
    and "confirmLeaveGame" in (
        ROOT / "Sources" / "FriendRank.swift"
    ).read_text(encoding="utf-8")
    and "var gameID = \"\"" in (
        ROOT / "Sources" / "FriendRank.swift"
    ).read_text(encoding="utf-8")
    and "let game = gameID" in (
        ROOT / "Sources" / "FriendRank.swift"
    ).read_text(encoding="utf-8"),
    "direct web games must support fullscreen, popups and media permissions, "
    "while phone landscape respects the bottom home-indicator safe area and "
    "proportionally fits legacy fixed-size stages inside the visible viewport",
)
rank_source = (ROOT / "Sources" / "FriendRank.swift").read_text(encoding="utf-8")
require(
    "func chrisRankJs(game: String)" in rank_source
    and "TOKEN" not in rank_source
    and "Authorization': 'Bearer" not in rank_source
    and "b.gameID = gameID" in GAMES
    and "context.coordinator.rank.gameID = gameID" in MINIAPPS
    and "chrisRankJs(game: game.id, token:" not in GAMES
    and "chrisRankJs(game: app.id, token:" not in MINIAPPS,
    "remote games must never receive account credentials or direct API fallbacks",
)
require(
    "GameRuntimeConfiguration.make()" in MINIAPPS
    and "GameRuntimeConfiguration.configure(v)" in MINIAPPS
    and "GameRuntimeWarmup.warm()" in MINIAPPS
    and "MiniAppPackageStore.shared.prepare" in MINIAPPS
    and "MiniNativeRuntimeView" in MINIAPPS,
    "mini apps must keep the warm WebKit compatibility path while native "
    "manifests use the versioned package store and native runtime",
)
require(
    not (ROOT / "Sources" / "StarWorld3D.swift").exists()
    and not (ROOT / "Sources" / "StarWorldUSDZScene.swift").exists()
    and "SceneKit" not in WORLD
    and "StarWorldSystemView: View" in WORLD,
    "the retired world scene must be removed while games retain the web runtime",
)
require(
    "python3 tools/verify-game-runtime.py" in WORKFLOW,
    "the game runtime performance gate must run in the iOS build workflow",
)

print("game-runtime: passed")
