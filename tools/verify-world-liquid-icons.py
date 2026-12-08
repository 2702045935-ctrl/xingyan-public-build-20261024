#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(encoding="utf-8")
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
MUSIC = (ROOT / "Sources" / "MusicShare.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("world liquid icon verification failed: " + message)


require(
    "private struct StarWorldRouteIconSurface: View" in WORLD
    and "private struct StarWorldRouteIcon: View" in WORLD
    and "LinearGradient(" in WORLD
    and "RadialGradient(" in WORLD
    and "var nativeGlass = false" in WORLD
    and "if nativeGlass && !reduceTransparency" in WORLD,
    "world list icons must use static layered color surfaces by default",
)
require(
    "center: UnitPoint(x: 0.24, y: 0.16)" in WORLD,
    "icon surface must place one off-axis specular highlight",
)
require(
    "shape.stroke(" in WORLD and ".clipShape(shape)" in WORLD,
    "icon surface must carry an inner bevelled rim",
)
require(
    ".shadow(color: .white.opacity(preview.isEmpty ? 0.16 : 0.08)" in WORLD,
    "the glyph must keep a restrained top light edge",
)
require(
    ".init(color: .white.opacity(0.24), location: 0)" in WORLD,
    "preview artwork must receive an Apple-icon style glass sheen",
)
require(
    "RemoteImage(path: preview, mode: .fill, maxSide: 180)" in WORLD
    and "Image(systemName: symbol)\n"
        "                .font(.system(size: size * 0.54" in WORLD
    and WORLD.index("Image(systemName: symbol)") < WORLD.index("RemoteImage(path: preview")
    and "musicPlayer.current?.cover" in WORLD
    and "musicLibrary.recents.first?.cover" in WORLD
    and "if musicPlayer.playing,\n               let cover = musicPlayer.current?.cover" in WORLD
    and "circular: item == .music" in WORLD
    and "spinning: item == .music && musicPlayer.playing" in WORLD
    and ".linear(duration: 9)" in WORLD
    and ".repeatForever(autoreverses: false)" in WORLD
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
    "world icons must reveal real content from each destination",
)
require(
    "preview: previewPath(item)" in WORLD
    and "if preview.isEmpty {\n                if nativeGlass && !reduceTransparency" in WORLD
    and "StarWorldRouteIconSurface(" in WORLD
    and "NativeMediaGlassSurface(\n                        shape: shape," in WORLD
    and WORLD.count("nativeGlass: true") == 1
    and "spinning: true,\n                    nativeGlass: true" in WORLD
    and "C.controlSurface.opacity(preview.isEmpty ? 1 : 0.28)" not in WORLD
    and ".background(\n                        item.tint," not in WORLD,
    "only the floating now-playing control may keep native glass",
)
require(
    "if item == .music {" in WORLD
    and "NavigationLink {\n                ListenView(onLeave: { dismiss() })" in WORLD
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
    "private func worldEntryGroupSection(" in DISCOVER
    and "private func worldEntryGroupsCard(" in DISCOVER
    and "LazyVGrid(columns: worldColumns, spacing: 16)" in DISCOVER
    and DISCOVER.count("GridItem(.flexible(), spacing: 8)") == 4
    and "worldEntryGroupsCard(worldEntryGroups)" in DISCOVER
    and "ForEach(groups.indices, id: \\.self)" in DISCOVER
    and ".fill(worldHairline)" in DISCOVER
    and ".padding(.horizontal, 16)" in DISCOVER
    and "worldFlatRow(item)" not in DISCOVER[
        DISCOVER.index("worldEntryGroupsCard(worldEntryGroups)"):
        DISCOVER.index("Color.clear\n                            .frame(height: max(24")
    ],
    "world entries must use one clean four-column grouped surface with quiet section rules",
)

print("world-icon-performance: passed")
