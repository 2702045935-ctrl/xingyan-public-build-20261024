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
    "@Environment(\\.colorScheme) private var scheme" in VIEW
    and "private var pageBg: Color { C.pageBg }" in VIEW
    and "private var cardBg: Color { C.cardBg }" in VIEW
    and "private var ink: Color { C.label }" in VIEW
    and "private var subInk: Color { C.subLabel }" in VIEW
    and "private var gameWorldBackdrop: some View" in VIEW
    and "NativeMediaGlassSurface(" in VIEW
    and ".ultraThinMaterial" not in VIEW,
    "the game lobby must follow Apple Games' adaptive system canvas, "
    "semantic ink and native glass navigation",
)
require(
    ".frame(height: 300)" in VIEW
    and "private var activeHero: MiniApp?" in VIEW
    and ".blur(" not in VIEW
    and "private var banner: some View" in VIEW
    and "private func bannerCard(_ g: MiniApp)" in VIEW
    and "private var recentRow" in VIEW
    and "private var rankEntry" in VIEW
    and "private var hallDirectoryHeader" in VIEW
    and "private func gameWorldShelf(index: Int," in VIEW
    and "private func appleSectionHeader(" in VIEW
    and "private func appleGameArtwork(" in VIEW
    and "private func appleGameTile(_ game: MiniApp)" in VIEW
    and "private func appleRankCard(" in VIEW
    and "LazyHStack(alignment: .top, spacing: 14)" in VIEW
    and "LazyHStack(spacing: 12)" in VIEW
    and 'Text(Tr("编辑精选"))' in VIEW
    and 'Tr("继续游玩")' in VIEW
    and 'Text(Tr("排行榜"))' in VIEW
    and 'Text(Tr("探索游戏"))' in VIEW
    and 'Text(Tr("游戏"))' in VIEW,
    "the lobby must use Apple Games' editorial hero, continue-playing rail, "
    "top-charts shelf and category shelves",
)
require(
    "private func gameIntro(_ game: MiniApp) -> String" in VIEW
    and "private func recentIntro(_ game: MiniApp) -> String" in VIEW
    and "private func shelfIntro(title: String, games: [MiniApp]) -> String" in VIEW
    and ": group + \" · \" + Tr(\"轻点查看游戏介绍\")" in VIEW
    and "为你挑选的 \\(games.count) 款游戏 · 点按看介绍，长按直接试玩" in VIEW
    and "Text(gameIntro(g))" in VIEW
    and "Text(gameIntro(game))" in VIEW,
    "every featured card and shelf must carry a readable introduction or "
    "Editorial fallback instead of leaving descriptions blank",
)
require(
    "Color.white.opacity(scheme == .dark ? 0.15 : 0.24)" in VIEW
    and "RadialGradient(" in VIEW
    and "Color.white.opacity(scheme == .dark ? 0.38 : 0.66)" in VIEW
    and "Color.white.opacity(scheme == .dark ? 0.34 : 0.74)" in VIEW
    and ".allowsHitTesting(false)" in VIEW
    and "RadialGradient(\n                colors: [\n                    Color.white.opacity(scheme == .dark ? 0.045 : 0.34)"
    in VIEW,
    "Apple Games light effects must stay static and layered through top light, "
    "ambient cover light and a crisp specular card edge",
)
require(
    "static let action = Color(hex: 0x9366FF)" in DETAIL
    and "colors: [GameVisual.action, GameVisual.actionDepth]" in DETAIL
    and 'Text(Tr("开始游戏"))' in DETAIL
    and "GameVisual.action.opacity(0.32)" in DETAIL,
    "every start-game action must keep the approved high-brightness purple",
)
require(
    "GameRuntimeWarmup.warm()" in VIEW
    and "navigationDestination(isPresented: $showDetail)" in VIEW
    and "fullScreenCover(item: $playingGame)" in VIEW
    and "GameStressFixture.isActive" in VIEW
    and "private var stressPosterGrid: some View" in VIEW
    and "ForEach(0..<GameStressFixture.count, id: \\.self)" in VIEW,
    "the Apple Games redesign must keep the runtime, detail route and stress "
    "path fully functional",
)
require(
    "python3 tools/verify-games-immersive.py" in WORKFLOW,
    "Apple Games lobby regression must run in the iOS gate",
)

print("games-immersive: passed")
