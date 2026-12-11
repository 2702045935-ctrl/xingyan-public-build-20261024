#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
TEEN = (ROOT / "Sources" / "TeenCare.swift").read_text(encoding="utf-8")
GUARD = (ROOT / "Sources" / "TeenGameGuard.swift").read_text(encoding="utf-8")
GAMES = (ROOT / "Sources" / "GamesPageView.swift").read_text(encoding="utf-8")
SIDEBAR = (ROOT / "Sources" / "AccountSidebarView.swift").read_text(
    encoding="utf-8"
)
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("teen game control verification failed: " + message)


require(
    "struct TeenLimits: Codable" in API
    and "struct TeenUsage: Codable" in API
    and "var locked: Bool?" in API
    and "func teenUsage(minutes: Int) async throws -> TeenStatus" in API
    and "if let limits { body[\"limits\"] = limits }" in API,
    "the client must expose server-backed teen limits, usage and lock state",
)
require(
    "case games(Bool)" in TEEN
    and "case limit(Int)" in TEEN
    and 'Toggle(Tr("允许玩游戏")' in TEEN
    and 'Text(Tr("游戏管理"))' in TEEN
    and 'limits: ["dailyMinutes": minutes]' in TEEN
    and 'scopes: ["games": allowed ? 1 : 0]' in TEEN,
    "a guardian must be able to allow or block games and set the daily limit",
)
require(
    "final class TeenGameGuard" in GUARD
    and "func begin() async" in GUARD
    and 'value.scopes ?? [:])["games"] == 0' in GUARD
    and "value.locked == true" in GUARD
    and "API.shared.teenUsage(minutes: 1)" in GUARD
    and "Task.sleep(nanoseconds: 60_000_000_000)" in GUARD
    and "struct TeenGameBlockedView" in GUARD,
    "the game runtime must enforce access, quota and curfew and report usage",
)
require(
    "@StateObject private var teenGuard = TeenGameGuard()" in GAMES
    and "await teenGuard.begin()" in GAMES
    and "TeenGameBlockedView(" in GAMES
    and "box.shutdown()" in GAMES
    and "GameWebPage(game: game)" in GAMES
    and "GameWebPage(game: game)" in SIDEBAR
    and "GameWebPage(game: game)" in MAIN,
    "every game entry path must pass through the guarded native runtime",
)
require(
    "python3 tools/verify-teen-game-control.py" in WORKFLOW,
    "teen game control must stay in the iOS gate",
)

print("teen-game-control: passed")
