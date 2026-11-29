#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(encoding="utf-8")
MUSIC = (ROOT / "Sources" / "MusicShare.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("world liquid icon verification failed: " + message)


require(
    "private struct StarWorldLiquidIcon: View" in WORLD
    and "NativeMediaGlassSurface(" in WORLD
    and "interactive: true" in WORLD
    and "shape: shape" in WORLD,
    "world page icons must use the native interactive liquid-glass surface",
)
require(
    "RemoteImage(path: preview, mode: .fill, maxSide: 180)" in WORLD
    and "Image(systemName: symbol)\n"
        "                .font(.system(size: size * 0.52" in WORLD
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
    "world glass icons must reveal real content from each destination",
)
require(
    "preview: previewPath(item)" in WORLD
    and "if preview.isEmpty {\n                if reduceTransparency" in WORLD
    and "shape.fill(C.controlSurface)" in WORLD
    and "NativeMediaGlassSurface(\n                        shape: shape," in WORLD
    and "C.controlSurface.opacity(preview.isEmpty ? 1 : 0.28)" not in WORLD
    and ".background(\n                        item.tint," not in WORLD,
    "world rows must keep native glass for empty icons and leave previews unobscured",
)
require(
    "if item == .music {" in WORLD
    and "NavigationLink {\n                ListenView(onLeave: { dismiss() })" in WORLD
    and "if sendMode || player.current == nil {\n            libraryBody" in MUSIC,
    "the main music row must open the full library when no track is active",
)
require(
    "python3 tools/verify-world-liquid-icons.py" in WORKFLOW,
    "world liquid icon regression must run in the iOS gate",
)

print("world-liquid-icons: passed")
