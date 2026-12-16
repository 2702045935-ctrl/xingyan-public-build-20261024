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
        raise SystemExit("world liquid icon verification failed: " + message)


require(
    "private struct StarWorldRouteIconSurface: View" in WORLD
    and "private struct StarWorldRouteIcon: View" in WORLD
    and "private var iconShape: RoundedRectangle" in WORLD
    and "RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)" in WORLD
    and "LinearGradient(" in WORLD
    and "RadialGradient(" in WORLD
    and "shape.fill(tint)" in WORLD
    and "var glyphScale: CGFloat = 0.48" in WORLD,
    "world entries must share one Apple-style app-icon master",
)
require(
    "center: UnitPoint(x: 0.24, y: 0.16)" in WORLD,
    "app-icon surface must place one fixed off-axis specular highlight",
)
require(
    "shape.stroke(" in WORLD and ".clipShape(shape)" in WORLD,
    "app-icon surface must carry a bevelled Apple-style rim",
)
require(
    ".shadow(color: .white.opacity(preview.isEmpty ? 0.18 : 0.10)" in WORLD,
    "the glyph must keep a restrained top light edge",
)
require(
    ".init(color: Color.white.opacity(0.10), location: 0)" in WORLD,
    "preview artwork must receive the shared Apple-icon material",
)
require(
    "RemoteImage(path: preview, mode: .fill, maxSide: 180)" in WORLD
    and "Image(systemName: symbol)\n"
        "                .font(.system(size: size * glyphScale" in WORLD
    and WORLD.index("RemoteImage(path: preview") < WORLD.index("Image(systemName: symbol)")
    and "musicPlayer.current?.cover" in WORLD
    and "musicLibrary.recents.first?.cover" in WORLD
    and "if musicPlayer.playing,\n               let cover = musicPlayer.current?.cover" in WORLD
    and "seedCachedPreviews()" in WORLD
    and "API.shared.cachedMiniApps()" in WORLD
    and "API.shared.cachedMusicTracks()" in WORLD
    and ".overlay(alignment: .trailing)" in WORLD
    and "if musicPlayer.playing" in WORLD
    and "openMiniMusicPlayer()" in WORLD
    and "MusicSheet.shared.open(track)" in WORLD
    and "showingMusicPlayer" not in WORLD
    and "DragGesture(minimumDistance: 12)" in WORLD
    and "$0.isGame && !($0.cover ?? \"\").isEmpty" in WORLD
    and "next[.live] = room.cover" in WORLD
    and "next[.news] = news.cover" in WORLD
    and "nextText[.music] = track.title + \" · \" + track.artistText" in WORLD
    and "mall.products.first(where:" in WORLD,
    "Apple app icons must still reveal real content from each destination",
)
require(
    "preview: previewPath(item)" in WORLD
    and "if preview.isEmpty {\n                StarWorldRouteIconSurface(" in WORLD
    and "StarWorldRouteIconSurface(" in WORLD
    and "NativeMediaGlassSurface" not in WORLD
    and "circular: item == .music" not in WORLD
    and "spinning: item == .music" not in WORLD,
    "every world entry must use the same square app-icon language",
)
require(
    "if item == .music {" in WORLD
    and "case .music: ListenView()" in WORLD
    and "ListenView(onLeave: { dismiss() })" not in WORLD
    and "if sendMode {\n            libraryBody" in MUSIC
    and "} else {\n            playerOnlyBody" in MUSIC
    and "sendMode || player.current == nil" not in MUSIC,
    "the main music row must enter the full player directly while send mode keeps picking",
)
require(
    "python3 tools/verify-world-liquid-icons.py" in WORKFLOW,
    "world liquid icon regression must run in the iOS gate",
)
require(
    "private struct StarWorldGroupSurface<Content: View>: View" in WORLD
    and "worldGridSection(" in WORLD
    and "worldGroupRule" in WORLD
    and "LazyVGrid(columns: worldColumns, spacing: 16)" in WORLD
    and WORLD.count("GridItem(.flexible(), spacing: 8)") == 4
    and "worldGridLink(item)" in WORLD
    and "private func worldGridTile(" in WORLD,
    "the active world page must use one clean four-column grouped surface",
)

print("world-icon-performance: passed")
