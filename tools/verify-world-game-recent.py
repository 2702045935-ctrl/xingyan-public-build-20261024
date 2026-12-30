#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(
    encoding="utf-8"
)
GAMES = (ROOT / "Sources" / "GamesPageView.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("world game recent preview failed: " + message)


require(
    "static let chrisGameRecentChanged" in GAMES
    and "NotificationCenter.default.post(" in GAMES
    and "name: .chrisGameRecentChanged" in GAMES
    and "UserDefaults.standard.set(Array(next.prefix(8)), forKey: key)"
    in GAMES,
    "recording a played game must persist the recent order and publish a "
    "change notification",
)

require(
    "private func preferredGamePreview(from apps: [MiniApp]) -> MiniApp?"
    in WORLD
    and "let games = apps.filter(\\.isGame)" in WORLD
    and "for id in GameRecentStore.ids" in WORLD
    and "games.first(where: { $0.id == id })" in WORLD
    and "private func applyPreferredGamePreview(" in WORLD
    and "from: apps + API.shared.cachedMiniApps(kind: \"game\"),\n"
        "            to: &next" in WORLD
    and "applyPreferredGamePreview(\n            from: cached," in WORLD
    and "nextText[.games] = game.name" in WORLD
    and "next[.games] = reference" in WORLD
    and "next.removeValue(forKey: .games)" in WORLD
    and "for: .chrisGameRecentChanged" in WORLD
    and "refreshRecentGamePreview()" in WORLD,
    "the World game preview must resolve the most recently played game, "
    "fall back safely when it has no image, and refresh live after gameplay",
)

require(
    "python3 tools/verify-world-game-recent.py" in WORKFLOW,
    "recent world game preview regression must run in the iOS gate",
)

print("world-game-recent: passed")
