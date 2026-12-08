#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("world group hierarchy verification failed: " + message)


require(
    "RoundedRectangle(cornerRadius: 18, style: .continuous)" in DISCOVER
    and "scheme == .dark ? C.hairline : Color.black.opacity(0.045)" in DISCOVER
    and "scheme == .dark ? 0.12 : 0.035" in DISCOVER,
    "world cards must use one restrained native surface instead of stacked heavy chrome",
)
require(
    "private struct WorldSectionHeading: View" in DISCOVER
    and "let count: Int" not in DISCOVER[
        DISCOVER.index("private struct WorldSectionHeading"):
        DISCOVER.index("private struct WorldEntryGroup")
    ]
    and "WorldSectionHeading(title: group.title)" in DISCOVER,
    "group labels must stay quiet and free of repeated counters",
)
require(
    "private func worldEntryGroupsCard(" in DISCOVER
    and "ForEach(groups.indices, id: \\.self)" in DISCOVER
    and "if index < groups.count - 1" in DISCOVER
    and ".fill(worldHairline)" in DISCOVER
    and "worldEntryGroupsCard(worldEntryGroups)" in DISCOVER,
    "all world groups must share one card with lightweight separators",
)
require(
    "worldUpdatesRow(hero)" in DISCOVER
    and "worldShopRow(shop)" in DISCOVER
    and "worldEntryTile(item)" in DISCOVER,
    "the live timeline, featured shop and app entries must keep their distinct hierarchy",
)
require(
    "python3 tools/verify-world-group-hierarchy.py" in WORKFLOW,
    "world group hierarchy regression must run in the iOS gate",
)

print("world-group-hierarchy: passed")
