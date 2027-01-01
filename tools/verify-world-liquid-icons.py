#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(encoding="utf-8")
MUSIC = (
    ROOT / "Modules" / "MusicFeature" / "MusicShare.swift"
).read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("world native icon verification failed: " + message)


icon_start = WORLD.index("private struct StarWorldRouteIcon: View")
icon_end = WORLD.index("private enum StarWorldRoute", icon_start)
ICON = WORLD[icon_start:icon_end]
require(
    "private var iconShape: RoundedRectangle" in ICON
    and "RoundedRectangle(cornerRadius: size * 0.235, style: .continuous)" in ICON
    and "iconShape.fill(tint)" in ICON
    and "Image(systemName: symbol)" in ICON
    and ".symbolRenderingMode(.monochrome)" in ICON
    and ".foregroundStyle(.white)" in ICON
    and ".frame(width: size, height: size)" in ICON
    and ".clipShape(iconShape)" in ICON
    and "StarWorldRouteIconSurface(" not in WORLD
    and "RemoteImage(path: preview" not in ICON
    and "LinearGradient(" not in ICON
    and "RadialGradient(" not in ICON
    and ".shadow(" not in ICON
    and "var glyphScale: CGFloat = 0.48" in ICON,
    "world entries must use one Apple Settings-style white filled glyph on "
    "a flat tinted rounded tile without glossy preview artwork",
)
require(
    "musicPlayer.current?.cover" in WORLD
    and "musicLibrary.recents.first?.cover" in WORLD
    and "seedCachedPreviews()" in WORLD
    and "API.shared.cachedMiniApps()" in WORLD
    and "API.shared.cachedMusicTracks()" in WORLD
    and "if active && musicPlayer.playing" in WORLD
    and "if item == .music {" in WORLD
    and 'Image(systemName: "waveform")' in WORLD
    and ".overlay(alignment: .trailing)" not in WORLD
    and "DragGesture(minimumDistance: 12)" not in WORLD
    and "showingMusicPlayer" not in WORLD
    and "private func preferredGamePreview(" in WORLD
    and "GameRecentStore.ids" in WORLD
    and "next[.live] = room.cover" in WORLD
    and "next[.news] = news.cover" in WORLD
    and "nextText[.music] = track.title + \" · \" + track.artistText" in WORLD
    and "mall.products.first(where:" in WORLD,
    "native world entries must keep content previews and destination "
    "telemetry inside the system list, with playing state as a native inline "
    "waveform instead of a floating custom tile",
)
require(
    "private var portraitWorldList: some View {\n        List {" in WORLD
    and ".listStyle(.insetGrouped)" in WORLD
    and ".scrollContentBackground(.hidden)" in WORLD
    and "private func worldListLink(_ item: StarWorldRoute)" in WORLD
    and "private func worldListRow(_ item: StarWorldRoute)" in WORLD
    and "worldListLink(item)" in WORLD
    and WORLD.count("NativeMediaGlassSurface(") == 1
    and "private func landscapeWorldDivider(" in WORLD
    and "landscapeWorldDivider(" in WORLD
    and "circular: item == .music" not in WORLD
    and "spinning: item == .music" not in WORLD,
    "the world page must keep its native inset-grouped portrait list, use "
    "monochrome system icons in the landscape ranked directory and reserve "
    "the only Liquid Glass surface for the draggable landscape divider",
)
require(
    WORLD.count("if item == .music {") >= 2
    and "case .music:\n            ListenView(\n" in WORLD
    and "hidesLandscapeBackButton: usesLandscapeRailBack" in WORLD
    and "ListenView(onLeave: { dismiss() })" not in WORLD
    and "if sendMode {\n            libraryBody" in MUSIC
    and "playerOnlyBody" in MUSIC
    and "private var sendMode = false" in MUSIC,
    "the main music row must enter the full player directly while send mode keeps picking",
)
require(
    "python3 tools/verify-world-liquid-icons.py" in WORKFLOW,
    "world icon regression must run in the iOS gate",
)

print("world-icon-performance: passed")
