#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
GAMES = (ROOT / "Sources" / "GamesPageView.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("game arcade preview verification failed: " + message)


require(
    "@State private var previewGame: MiniApp?" in GAMES
    and "GameWebPage(game: game, previewMode: true)" in GAMES
    and "previewGame = nil" in GAMES
    and "try? await Task.sleep(nanoseconds: 240_000_000)" in GAMES
    and "previewGame = g" in GAMES,
    "the arcade floor must open one temporary live game preview "
    "and transition cleanly into the full game",
)
require(
    "LongPressGesture(minimumDuration: 0.32)" in GAMES
    and "private func appleGameTile(_ game: MiniApp)" in GAMES
    and "private func appleGameArtwork(" in GAMES
    and 'Label(Tr("按住试玩"), systemImage: "play.rectangle.fill")' in GAMES
    and 'Tr("轻点查看介绍，长按直接试玩")' in GAMES
    and "previewGame = game" in GAMES,
    "Apple Games cards must expose an artwork tile, introduction and a "
    "hold-to-preview affordance",
)
require(
    "var previewMode = false" in GAMES
    and "var onEnterPreview: ((MiniApp) -> Void)? = nil" in GAMES
    and "private var previewChrome: some View" in GAMES
    and 'Tr("街机试玩")' in GAMES
    and 'Tr("进入游戏")' in GAMES
    and "box.shutdown()" in GAMES
    and "Self.setGameAudio(!previewMode)" in GAMES,
    "live previews must be clearly labelled, reusable and released "
    "when the preview closes",
)
require(
    "python3 tools/verify-game-arcade-preview.py" in WORKFLOW,
    "game arcade preview regression must run in the iOS gate",
)
require(
    "private func legacyMiniApps(" in API
    and "MiniAppsListPayload" in API
    and "base: API.publicIngressBase" in API
    and "guard phase == .active,\n                  list.isEmpty,\n                  !loading"
    in GAMES
    and "if !fresh.isEmpty || games.isEmpty {" in GAMES,
    "the game hall must fall back across legacy and public catalog "
    "endpoints and refresh when an empty hall returns to foreground",
)

print("game-arcade-preview: passed")
