#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("world group hierarchy verification failed: " + message)


require(
    "private struct StarWorldGroupSurface<Content: View>: View" in WORLD
    and "RoundedRectangle(cornerRadius: 18, style: .continuous)" in WORLD
    and "scheme == .dark\n                        ? C.hairline\n                        : Color.black.opacity(0.045)" in WORLD
    and "scheme == .dark ? 0.12 : 0.035" in WORLD,
    "world cards must use one restrained native surface instead of stacked heavy chrome",
)
require(
    "private func worldGridSection(" in WORLD
    and "title: Tr(\"内容与现场\")" in WORLD
    and "title: Tr(\"发现\")" in WORLD
    and "title: Tr(\"服务与工具\")" in WORLD
    and "Text(title)\n                .font(systemTextFont(13, .semibold, relativeTo: .subheadline))" in WORLD,
    "group labels must stay quiet and free of repeated counters",
)
require(
    "StarWorldGroupSurface {" in WORLD
    and "VStack(spacing: 0)" in WORLD
    and "worldGroupRule" in WORLD
    and "private var worldGroupRule: some View" in WORLD
    and "LazyVGrid(columns: worldColumns, spacing: 16)" in WORLD
    and WORLD.count("GridItem(.flexible(), spacing: 8)") == 4,
    "all world groups must share one card with lightweight separators",
)
require(
    "private var momentsRow: some View" in WORLD
    and "StarWorldRouteIcon(\n                        symbol: StarWorldRoute.moments.symbol" in WORLD
    and "worldGridLink(item)" in WORLD
    and "private func worldGridTile(" in WORLD,
    "the live timeline and app entries must keep their distinct hierarchy",
)
require(
    "python3 tools/verify-world-group-hierarchy.py" in WORKFLOW,
    "world group hierarchy regression must run in the iOS gate",
)

print("world-group-hierarchy: passed")
