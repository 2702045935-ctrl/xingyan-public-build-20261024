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
    and "scheme == .dark ? 0.12 : 0.035" not in WORLD,
    "world cards must use one restrained native surface instead of stacked heavy chrome",
)
require(
    "private var portraitWorldList: some View {\n        List {" in WORLD
    and ".listStyle(.insetGrouped)" in WORLD
    and ".scrollContentBackground(.hidden)" in WORLD
    and 'worldListSectionHeader(Tr("内容与现场"))' in WORLD
    and 'worldListSectionHeader(Tr("发现"))' in WORLD
    and 'worldListSectionHeader(Tr("服务与工具"))' in WORLD
    and "private func worldListLink(_ item: StarWorldRoute)" in WORLD
    and "private func worldListRow(_ item: StarWorldRoute)" in WORLD,
    "portrait world rows must use the same native inset-grouped hierarchy as "
    "Me and Settings, with quiet native section headers",
)
require(
    "private var landscapeWorldContent: some View" in WORLD
    and "StarWorldGroupSurface {" in WORLD
    and "worldGroupRule" in WORLD
    and "LazyVGrid(columns: landscapeWorldColumns, spacing: 11)" in WORLD
    and "private func landscapeWorldGridSection(" in WORLD,
    "landscape world groups must keep one restrained grouped surface with "
    "lightweight separators",
)
require(
    "private var momentsRow: some View" in WORLD
    and "NavigationLink(value: StarWorldRoute.moments)" in WORLD
    and "StarWorldRouteIcon(\n                    symbol: StarWorldRoute.moments.symbol" in WORLD
    and "worldListLink(item)" in WORLD
    and "private func worldGridTile(" in WORLD,
    "the live timeline and app entries must keep their distinct hierarchy",
)
require(
    "python3 tools/verify-world-group-hierarchy.py" in WORKFLOW,
    "world group hierarchy regression must run in the iOS gate",
)

print("world-group-hierarchy: passed")
