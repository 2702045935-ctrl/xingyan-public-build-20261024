#!/usr/bin/env python3
import re
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SHARE = (ROOT / "Modules" / "MusicFeature" / "MusicShare.swift").read_text(
    encoding="utf-8"
)
BADGE = (ROOT / "Modules" / "MusicFeature" / "MusicQCoverBadge.swift").read_text(
    encoding="utf-8"
)
LIBRARY = (ROOT / "Modules" / "MusicFeature" / "MusicLibrary.swift").read_text(
    encoding="utf-8"
)
BALL = (ROOT / "Modules" / "MusicFeature" / "MiniPlayerBall.swift").read_text(
    encoding="utf-8"
)
SUPPORT = (
    ROOT / "Modules" / "MusicFeature" / "MusicFeatureSupport.swift"
).read_text(encoding="utf-8")
SIDEBAR = (ROOT / "Sources" / "AccountSidebarView.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("music distinct covers verification failed: " + message)


require(
    "public var artworkSeed: String" in SHARE
    and '[title, artistText, id].joined(separator: "|")' in SHARE
    and "public var artworkSeed: String" in LIBRARY
    and "seed: recent.artworkSeed" in SIDEBAR,
    "tracks, recents, friends and cards must expose a stable artwork identity",
)
require(
    "public struct MusicCover: View" in SHARE
    and "private struct MusicGeneratedCover: View" in SHARE
    and "private struct MusicCoverStyle" in SHARE
    and "private enum MusicCoverHash" in SHARE
    and "14_695_981_039_346_656_037" in SHARE
    and "1_099_511_628_211" in SHARE
    and "let palettes: [(UInt32, UInt32, UInt32, UInt32)]" in SHARE
    and "switch style.motif" in SHARE,
    "missing artwork must render deterministic seeded art instead of one shared glyph",
)
require(
    "let highlight: Color" in BADGE
    and "colors: [highlight, primary, secondary]" in BADGE
    and "highlight: palette.highlight" in SHARE
    and "private var ambientPaletteKey: String" in SHARE
    and "return track?.artworkSeed ?? \"music\"" in SHARE
    and "palettes.palette(for: ambientPaletteKey)" in SHARE
    and "let presets: [(UInt32, UInt32, UInt32, UInt32)]" in SHARE
    and "highlight: Color(hex: preset.3)" in SHARE,
    "the cover note and full-player ambience must follow each track's "
    "strong palette",
)
require(
    "placeholder: .clear" in SHARE
    and "var placeholder: Color?" in SUPPORT
    and "self.placeholder = placeholder" in SUPPORT
    and "} else if let placeholder {" in SUPPORT
    and "placeholder\n                } else {" in SUPPORT,
    "remote artwork loading must preserve the seeded fallback underneath",
)

sources = {
    "MusicShare.swift": SHARE,
    "MusicLibrary.swift": LIBRARY,
    "MiniPlayerBall.swift": BALL,
    "AccountSidebarView.swift": SIDEBAR,
}


def music_cover_calls(source: str) -> list[str]:
    calls = []
    for match in re.finditer(r"(?<![A-Za-z0-9_])MusicCover\(", source):
        start = match.start()
        depth = 1
        index = match.end()
        while index < len(source) and depth:
            if source[index] == "(":
                depth += 1
            elif source[index] == ")":
                depth -= 1
            index += 1
        calls.append(source[start:index])
    return calls


for name, source in sources.items():
    calls = music_cover_calls(source)
    require(calls, f"{name} must render music covers")
    for call in calls:
        require(
            "seed:" in call,
            f"every music cover in {name} must receive a per-track seed",
        )

require(
    "MusicCover(path: recent.cover ?? \"\"" in SIDEBAR
    and "seed: recent.artworkSeed" in SIDEBAR,
    "the account drawer must not keep its one-colour music fallback",
)
require(
    "python3 tools/verify-music-distinct-covers.py" in WORKFLOW,
    "distinct cover regression must run in the iOS gate",
)

print("music-distinct-covers: passed")
