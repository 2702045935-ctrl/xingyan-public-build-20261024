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
    "private var portraitWorldList: some View {\n        List {" in WORLD
    and ".listStyle(.insetGrouped)" in WORLD
    and ".scrollContentBackground(.hidden)" in WORLD
    and 'worldListSectionHeader(Tr("内容与现场"))' in WORLD
    and 'worldListSectionHeader(Tr("发现"))' in WORLD
    and 'worldListSectionHeader(Tr("服务与工具"))' in WORLD
    and "private func worldListLink(_ item: StarWorldRoute)" in WORLD
    and "private func worldListRow(_ item: StarWorldRoute)" in WORLD,
    "the world page must use one native inset-grouped list hierarchy in "
    "portrait and landscape with quiet system section headers",
)
require(
    "private var momentsRow: some View" in WORLD
    and "NavigationLink(value: StarWorldRoute.moments)" in WORLD
    and "worldListRow(.moments)" not in WORLD
    and "private struct StarWorldMomentPreviewMosaic: View" in WORLD
    and "StarWorldMomentPreviewMosaic(" in WORLD
    and "static let limit = 6" in WORLD
    and "maxSide: StarWorldMomentPreviewMetrics.maxSide" in WORLD
    and "private struct StarWorldRowPreview: View" in WORLD
    and "paths: worldRowPreviewPaths(item)" in WORLD
    and "worldListLink(item)" in WORLD
    and "if active && musicPlayer.playing" in WORLD
    and 'Image(systemName: "waveform")' in WORLD
    and "Capsule().fill(ChatNotificationVisual.color)" in WORLD,
    "the live timeline keeps a compact six-photo preview mosaic while app "
    "entries share one native row hierarchy with real previews, playing state "
    "and unread counts kept inline",
)
require(
    "python3 tools/verify-world-group-hierarchy.py" in WORKFLOW,
    "world group hierarchy regression must run in the iOS gate",
)

print("world-group-hierarchy: passed")
