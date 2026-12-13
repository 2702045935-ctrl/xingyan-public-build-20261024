#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONFIG = (ROOT / "Sources" / "StressTestConfiguration.swift").read_text(encoding="utf-8")
FIXTURE = (ROOT / "Sources" / "ExperienceStressFixture.swift").read_text(encoding="utf-8")
GAMES = (ROOT / "Sources" / "GamesPageView.swift").read_text(encoding="utf-8")
GAME_GRID = (ROOT / "Sources" / "NativeGameHallGrid.swift").read_text(
    encoding="utf-8"
)
MUSIC = (ROOT / "Modules" / "MusicFeature" / "MusicLibrary.swift").read_text(
    encoding="utf-8"
)
MUSIC_HOME = (ROOT / "Modules" / "MusicFeature" / "MusicShare.swift").read_text(
    encoding="utf-8"
)
MUSIC_FIXTURE = (
    ROOT / "Modules" / "MusicFeature" / "MusicFeatureSupport.swift"
).read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("experience stress verification failed: " + message)


require(
    'value("XINGYAN_GAME_STRESS")' in CONFIG
    and 'value("XINGYAN_MUSIC_STRESS")' in CONFIG
    and 'object(forInfoDictionaryKey: key)' in CONFIG
    and 'profile == "media-100000"' in CONFIG
    and 'profile == "full-100000" || mediaCatalogPressure ? 100_000 : 0' in CONFIG
    and "enum GameStressFixture" in FIXTURE
    and "enum MusicStressFixture" in MUSIC_FIXTURE
    and "StressAvatarFixture.path(index % 24)" in FIXTURE
    and 'id: "stress-music-\\(safe)"' in MUSIC_FIXTURE,
    "game and music pressure sources must be deterministic and local",
)
require(
    "static let preview = (0..<previewCount)" not in FIXTURE
    and "static let preview: [MiniApp] = (0..<previewCount).compactMap(game(at:))" in FIXTURE
    and "static let preview: [MusicTrack] = (0..<previewCount).map(track(at:))"
    in MUSIC_FIXTURE,
    "large catalogs must retain only a bounded preview",
)
require(
    "if GameStressFixture.isActive {\n            games = GameStressFixture.preview" in GAMES
    and "NativeGameHallGrid(" in GAMES
    and "count: GameStressFixture.count" in GAMES
    and "ForEach(0..<GameStressFixture.count, id: \\.self)" not in GAMES
    and "final class NativeGameHallCell: UICollectionViewCell" in GAME_GRID
    and "UICollectionViewCompositionalLayout" in GAME_GRID
    and "UICollectionViewDataSourcePrefetching" in GAME_GRID
    and "numberOfItemsInSection" in GAME_GRID
    and "Tr(\"压力夹\")" in GAMES,
    "the 300k game stress catalog must use a native reused collection grid "
    "with random-access items instead of SwiftUI view identities",
)
require(
    "struct MusicStressSongList: View" in MUSIC
    and "ForEach(0..<count, id: \\.self)" in MUSIC
    and "MusicStressSongList(count: MusicStressFixture.count" in MUSIC_HOME
    and "if MusicStressFixture.isActive {\n            tracks = MusicStressFixture.preview" in MUSIC_HOME,
    "the music list must consume its large catalog lazily and skip network loading",
)
require(
    "python3 tools/verify-experience-stress.py" in WORKFLOW,
    "experience pressure regression must run in the iOS gate",
)

print("experience-stress: passed")
