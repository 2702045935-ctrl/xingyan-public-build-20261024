#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
BAR = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
VIDEO = (ROOT / "Modules" / "VideoFeature" / "VideoTabView.swift").read_text(
    encoding="utf-8"
)
FEED = (ROOT / "Modules" / "VideoFeature" / "FeedView.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("video tab verification failed: " + message)


require("VideoTabView(active: tab == 2)" in MAIN,
        "the video page must be mounted as an activity-aware main tab")
require("(0..<5).contains(next)" in MAIN, "all five tab indexes must route")
require("NativeTabGlyph.image(index: 2, selected: false)" in BAR
        and "NativeTabGlyph.image(index: 2, selected: true)" in BAR
        and "surface: C.tabBg)" in MAIN
        and "surface: tab == 2 ?" not in MAIN
        and "private struct RaisedVideoDockSurface: View" in BAR
        and "RaisedVideoDockSurface(selected: selected" in BAR
        and ".frame(width: 44, height: 38)" in BAR
        and ".offset(y: -7)" in BAR
        and 'UIImage(systemName: "play.rectangle")' not in BAR,
        "the video tab must use the shared native-weight Xingyan glyph in "
        "a raised, full-dock-height pedestal")
require("ForEach(titles.indices, id: \\.self)" in BAR
        and "[C.tabText0, C.tabText1, C.tabTextVideo, C.tabText2, C.tabText3]"
        in BAR,
        "the native tab bar must expose five items")
require("ChannelsView(embedded: true, active: active)" in VIDEO,
        "the video tab must mount the shared full-screen reel instead of a placeholder")
require(
    ".background(Color.black.opacity(0.16), in: Circle())" not in (
        ROOT / "Modules" / "VideoFeature" / "FeedView.swift"
    ).read_text(encoding="utf-8"),
    "video chrome must use plain system controls without decorative black circles",
)
require(
    "arrow.up.left.and.arrow.down.right" in FEED
    and "onIndexChange: { index = $0 }" in (
        ROOT / "Modules" / "VideoFeature" / "FeedView.swift"
    ).read_text(encoding="utf-8")
    and "arrow.down.right.and.arrow.up.left" in (
        ROOT / "Modules" / "VideoFeature" / "FeedPlayerView.swift"
    ).read_text(encoding="utf-8")
    and "onIndexChange?(next)" in (
        ROOT / "Modules" / "VideoFeature" / "FeedPlayerView.swift"
    ).read_text(encoding="utf-8"),
    "video must support reversible large/small playback while preserving the current item",
)
require(
    "ScrollView(.vertical, showsIndicators: false)" in FEED
    and "LazyVStack(spacing: 0)" in FEED
    and ".scrollTargetLayout()" in FEED
    and ".scrollTargetBehavior(.paging)" in FEED
    and ".scrollPosition(id: Binding(" in FEED
    and "private var visible: [Row]" not in FEED
    and "@State private var drag: CGFloat = 0" not in FEED
    and "deadline: .now() + 0.2) { index +=" not in FEED,
    "vertical video paging must use the native paging scroll system without fixed delays",
)

print("video-tab: passed")
