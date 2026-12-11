#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "GamesPageView.swift").read_text(encoding="utf-8")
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
    ".frame(height: 418)" in VIEW
    and "UnevenRoundedRectangle(" in VIEW
    and "private var activeHero: MiniApp?" in VIEW
    and ".blur(radius: 42)" in VIEW
    and ".scrollTransition(.interactive, axis: .vertical)" in VIEW
    and ".scrollTargetBehavior(.viewAligned)" in VIEW
    and "Image(systemName: \"play.fill\")" in VIEW
    and "private var recentRow" in VIEW
    and "private var rankEntry" in VIEW
    and "private func gameWorldShelf(title: String, games: [MiniApp])" in VIEW
    and "LazyHStack(spacing: 12)" in VIEW
    and "MiniAppArtwork(app: g, preferIcon: true" in VIEW
    and "MiniAppArtwork(app: game, preferIcon: true" not in VIEW
    and "private func posterCard(_ g: MiniApp)" in VIEW,
    "the immersive world must use a full-bleed active cover, shelf hierarchy "
    "and preserve recent games plus ranking",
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
