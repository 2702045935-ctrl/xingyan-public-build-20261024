#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "GamesPageView.swift").read_text(encoding="utf-8")
DETAIL = (ROOT / "Sources" / "GameDetail.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("immersive games verification failed: " + message)


require(
    "private var gameWorldBackdrop: some View" in VIEW
    and "private let pageBg = Color(hex: 0x090B12)" in VIEW
    and "private let ink = Color.white.opacity(0.96)" in VIEW
    and ".background(.ultraThinMaterial, in: Circle())" in VIEW
    and ".ultraThinMaterial" in VIEW,
    "the game center must render as a dark world with glass navigation and "
    "atmospheric depth",
)
require(
    ".frame(height: 310)" in VIEW
    and "private var activeHero: MiniApp?" in VIEW
    and ".blur(radius: 42)" in VIEW
    and "Image(systemName: \"play.fill\")" in VIEW
    and "private var recentRow" in VIEW
    and "private var rankEntry" in VIEW
    and "private var hallDirectoryHeader" in VIEW
    and "private func gameWorldShelf(index: Int," in VIEW
    and "LazyVGrid(" in VIEW
    and "private func hallCabinet(_ g: MiniApp)" in VIEW
    and ".frame(maxWidth: .infinity, maxHeight: .infinity)\n                        .scaleEffect(1.28)" in VIEW
    and ".opacity(0.52)" in VIEW
    and "ARCADE FLOOR" in VIEW
    and "Text(Tr(\"游戏大厅\"))" in VIEW
    and "Text(Tr(\"游戏房\"))" in VIEW
    and "Text(Tr(\"今晚主推\"))" in VIEW,
    "the game center must present a hall-stage hierarchy with room grids "
    "and preserve recent games plus ranking",
)
require(
    "static let action = Color(hex: 0x9366FF)" in DETAIL
    and "colors: [GameVisual.action, GameVisual.actionDepth]" in DETAIL
    and "Text(Tr(\"开始游戏\"))" in DETAIL
    and "GameVisual.action.opacity(0.32)" in DETAIL,
    "every start-game action must use the approved high-brightness purple",
)
require(
    "GameRuntimeWarmup.warm()" in VIEW
    and "navigationDestination(isPresented: $showDetail)" in VIEW
    and "fullScreenCover(item: $playingGame)" in VIEW
    and "GameStressFixture.isActive" in VIEW,
    "the visual redesign must keep the runtime, detail route and stress path "
    "fully functional",
)
require(
    "python3 tools/verify-games-immersive.py" in WORKFLOW,
    "immersive game-center regression must run in the iOS gate",
)

print("games-immersive: passed")
