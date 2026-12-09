#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
VIEW = (ROOT / "Sources" / "MiscPages.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("note performance verification failed: " + message)


require(
    "struct FavoriteItem: Decodable, Identifiable, Hashable, Sendable" in API
    and "var title: String?" in API
    and "var pinned: Bool?" in API
    and "var at: String?" in API
    and "func favorites() async -> [[String: Any]]" not in API,
    "favorites must use a strongly typed, sendable client model",
)
require(
    "@State private var items: [API.FavoriteItem] = []" in VIEW
    and "private struct FavoriteDisplaySnapshot" in VIEW
    and "private struct FavoriteDateGroup" in VIEW
    and "private func refreshDisplay(debounced: Bool)" in VIEW
    and "Task.sleep(nanoseconds: 120_000_000)" in VIEW
    and "displayGeneration" in VIEW
    and "display.pinned" in VIEW
    and "display.groups" in VIEW,
    "search and grouping must be cached, debounced and generation-safe",
)
require(
    "items[index].pinned = on" in VIEW
    and "items.removeAll { $0.id == id }" in VIEW
    and "func favoriteActions(_ item: API.FavoriteItem" in VIEW
    and "user.favorites.length >= 300" in SERVER,
    "pin/delete must update locals incrementally inside the bounded 300-note domain",
)
require(
    "python3 tools/verify-note-performance.py" in WORKFLOW,
    "note performance regression must stay in the iOS gate",
)

print("note-performance: passed")
