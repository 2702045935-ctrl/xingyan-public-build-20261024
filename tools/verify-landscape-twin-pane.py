#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(
    encoding="utf-8"
)
GAMES = (ROOT / "Sources" / "GamesPageView.swift").read_text(
    encoding="utf-8"
)
MUSIC = (ROOT / "Modules" / "MusicFeature" / "MusicShare.swift").read_text(
    encoding="utf-8"
)
MOMENTS = (ROOT / "Sources" / "DiscoverView.swift").read_text(
    encoding="utf-8"
)
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
VIDEO = (ROOT / "Modules" / "VideoFeature" / "FeedView.swift").read_text(
    encoding="utf-8"
)
VIDEO_SUPPORT = (
    ROOT / "Modules" / "VideoFeature" / "VideoFeatureSupport.swift"
).read_text(encoding="utf-8")
VIDEO_HOST = (ROOT / "Sources" / "VideoFeatureHost.swift").read_text(
    encoding="utf-8"
)
PUSH = (ROOT / "Sources" / "PushCenter.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(
            "landscape twin-pane verification failed: " + message
        )


world_landscape = WORLD[
    WORLD.index("private var landscapeWorldContent"):
    WORLD.index("private func landscapeMomentsCard(")
]
require(
    "GeometryReader { proxy in" in WORLD
    and "let wideBookLayout =" in WORLD
    and "DeviceAdaptiveCapabilities.isBookPhoneViewport(" in WORLD
    and "if wideBookLayout {" in WORLD
    and "landscapeWorldContent" in WORLD
    and "portraitWorldContent" in WORLD
    and "HStack(spacing: 0)" in world_landscape
    and "let paneWidth = max(1, proxy.size.width / 2)" in world_landscape
    and "let paneHeight = max(1, proxy.size.height)" in world_landscape
    and world_landscape.count("ScrollView(.vertical, showsIndicators: false)") == 2
    and world_landscape.count(".frame(width: paneWidth, height: paneHeight)") == 2
    and world_landscape.count("minHeight: paneHeight") == 2
    and "minHeight: groupMinHeight" in world_landscape
    and ".frame(\n                width: proxy.size.width,\n"
        "                height: proxy.size.height\n"
        "            )" in world_landscape
    and ".frame(width: 0.5)" in world_landscape,
    "World must switch from its native portrait list to two independent "
    "full-height equal-width landscape scroll panes that fill the exact "
    "viewport and expand their grouped surfaces without side gaps",
)

require(
    "let landscape =\n"
        "                proxy.size.width > proxy.size.height\n"
        "                || DeviceAdaptiveCapabilities.isBookPhoneViewport("
    in GAMES
    and "if landscape {\n                    landscapeGameContent\n"
        "                } else {\n                    portraitGameContent\n"
        "                }" in GAMES
    and "private var landscapeGameContent: some View" in GAMES
    and GAMES[GAMES.index("private var landscapeGameContent"):
              GAMES.index("@ViewBuilder\n    private var gameStatusContent")].count(
                  ".frame(maxWidth: .infinity, maxHeight: .infinity)"
              ) >= 2
    and ".overlay {\n            Rectangle()\n                .fill(C.hairline.opacity(0.72))"
    in GAMES,
    "Games must split its hero/continue-playing side from the directory "
    "and shelves into two equal landscape panes",
)

music_landscape = MUSIC[
    MUSIC.index("private func landscapePlayer"):
    MUSIC.index("public var body: some View", MUSIC.index(
        "private func landscapePlayer"
    ))
]
require(
    "let halfWidth = max(1, size.width / 2)" in music_landscape
    and "HStack(spacing: 0)" in music_landscape
    and ".frame(\n                    width: halfWidth,\n"
        "                    height: size.height\n                )" in music_landscape
    and ".overlay {\n            Rectangle()\n"
        "                .fill(Color.white.opacity(0.12))" in music_landscape
    and "landscapeControlStrip" in music_landscape,
    "Music player must use an exact 50/50 artwork and lyric/control split",
)

moments_landscape = MOMENTS[
    MOMENTS.index("private var landscapeMomentsTimeline"):
    MOMENTS.index("private func momentNativeFeed", MOMENTS.index(
        "private var landscapeMomentsTimeline"
    ))
]
require(
    "private static let landscapeMomentSplitRatioKey" in MOMENTS
    and "min(0.62, max(0.38, value))" in MOMENTS
    and "private var landscapeMomentsTimeline: some View" in MOMENTS
    and "let available = max(1, proxy.size.width)" in moments_landscape
    and "let railWidth = available\n"
        "                * landscapeMomentSplitRatio" in moments_landscape
    and "landscapeMomentProfileRail(width: railWidth)"
    in moments_landscape
    and ".frame(\n                            width: railWidth,\n"
        "                            alignment: .top\n"
        "                        )\n"
        "                        .frame(\n"
        "                            maxHeight: .infinity,\n"
        "                            alignment: .top\n"
        "                        )" in moments_landscape
    and "width: railWidth,\n"
        "                            maxHeight:" not in moments_landscape
    and "momentNativeFeed(landscape: true)" in moments_landscape
    and "momentsLandscapeDivider(" in moments_landscape
    and "DragGesture(" in moments_landscape,
    "Moments must combine a draggable, persisted 38–62 profile rail with "
    "the native feed on landscape",
)

me_landscape = ME[
    ME.index("private func landscapeMeList"):
    ME.index("private var landscapeProfileColumn")
]
require(
    "HStack(alignment: .top, spacing: 18)" in me_landscape
    and "landscapeProfileColumn\n"
        "                    .frame(maxWidth: .infinity, alignment: .top)"
    in me_landscape
    and "landscapeGroupsArea\n"
        "                    .frame(maxWidth: .infinity, alignment: .top)"
    in me_landscape
    and "proxy.size.width * 0.34" not in ME,
    "Me landscape must use the same equal 50/50 pane distribution as the "
    "other Messages-style landscape screens",
)

require(
    "private func landscapeFeed(\n        _ geo: GeometryProxy\n    ) -> some View"
    in VIDEO
    and "width: geo.size.width / 2" in VIDEO
    and "height: geo.size.height" in VIDEO
    and "landscapeInfoPanel(" in VIDEO
    and "private func landscapeInfoPanel(" in VIDEO
    and "private func videoPager(" in VIDEO
    and "landscapeLayout: landscapeChrome" in VIDEO
    and "var landscapeLayout = false" in VIDEO
    and "flags.showRail != false && !landscapeLayout" in VIDEO
    and "if !landscapeLayout {" in VIDEO
    and "if openPublisherOnAppear" in VIDEO
    and "RemoteImage(\n                    path: cover,\n"
        "                    maxSide: 900," in VIDEO
    and "landscapeAction(" in VIDEO
    and "VideoFeatureBridge.shared.host?\n"
        "                .setVideoLandscape(enabled)" in VIDEO,
    "the center video tab must use half-width video and half-width "
    "editorial actions while keeping native paging and comment overlays",
)
require(
    "@MainActor func setVideoLandscape(_ enabled: Bool)" in VIDEO_SUPPORT
    and "func setVideoLandscape(_ enabled: Bool)" in VIDEO_HOST
    and "PushCenter.setVideoLandscape(enabled)" in VIDEO_HOST
    and "static func setVideoLandscape(_ enabled: Bool)" in PUSH
    and 'updateLandscapeRequest("video", enabled: enabled)' in PUSH,
    "video landscape must be an explicit independent orientation request "
    "so the video tab can rotate without editing the root tab kernel",
)
require(
    "python3 tools/verify-landscape-twin-pane.py" in WORKFLOW,
    "the five-page landscape twin-pane regression must stay in the iOS gate",
)

print("landscape-twin-pane: passed")
