#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
LOOK = (ROOT / "Sources" / "LookView.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("look performance verification failed: " + message)


require(
    "LazyVStack(spacing: 0" in LOOK
    and "@State private var tab = 1" in LOOK
    and "@State private var visibleLimit = 100" in LOOK
    and "articles.prefix(visibleLimit).enumerated()" in LOOK
    and "articleCard(row.element, rank: row.offset + 1)" in LOOK
    and "Text(\"\\(rank)\")" in LOOK,
    "look feed must open the ranked 100-item editorial stream by default",
)
require(
    "private struct LookArticleCard: View" in LOOK
    and "RemoteImage(path: cover, mode: .fill, maxSide: 240)" in LOOK
    and "maxSide: 480" not in LOOK,
    "article cards must be isolated and decode covers at thumbnail resolution",
)
require(
    "@State private var categories: [String] = []" in LOOK
    and "categories = Array(" in LOOK
    and "Set(" in LOOK
    and "visibleLimit = 100" in LOOK,
    "categories and recommendation surfaces must be cached rather than "
    "recomputed during every view update",
)
require(
    "private static func cachedFeed()" in LOOK
    and "lookaround-cache-v1.json" in LOOK
    and "nanoseconds: 6_000_000_000" in LOOK
    and "loadFailed = true" in LOOK
    and "const cachedNews = [];" in SERVER
    and "articlePool.length < 12" in SERVER
    and "data.items.length >= 12" in SERVER,
    "look must show cached editorial content immediately and avoid an "
    "unbounded loading state when the curated feed is empty",
)
require(
    "python3 tools/verify-look-performance.py" in WORKFLOW,
    "look performance regression must run in the iOS gate",
)

print("look-performance: passed")
