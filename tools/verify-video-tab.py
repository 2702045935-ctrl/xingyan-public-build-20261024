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


require("VideoTabView(" in MAIN
        and "active: tab == 2" in MAIN
        and "onExit: { selectTab(lastNonVideoTab) }" in MAIN
        and "&& tab != 2" in MAIN,
        "the video page must be activity-aware, immersive and able to return")
require("(0..<5).contains(next)" in MAIN, "all five tab indexes must route")
require("NativeTabGlyph.image(index: 2, selected: false)" in BAR
        and "NativeTabGlyph.image(index: 2, selected: true)" in BAR
        and "roundedRect: CGRect(x: 2.5, y: 4.5, width: 20, height: 16)"
        in BAR
        and "play.move(to: CGPoint(x: 10.4, y: 9))" in BAR
        and "play.addLine(to: CGPoint(x: 16.2, y: 12.5))" in BAR
        and "surface: C.tabBg," in MAIN
        and "surface: tab == 2 ?" not in MAIN
        and "private struct RaisedVideoDockSurface" not in BAR
        and "RaisedVideoDockSurface(" not in BAR
        and ".offset(y: -7)" not in BAR
        and 'UIImage(systemName: "play.rectangle")' not in BAR,
        "the video tab must use the shared native-weight Xingyan glyph in "
        "the ordinary dock row without a decorative pedestal")
require("ForEach(titles.indices, id: \\.self)" in BAR
        and "[C.tabText0, C.tabText1, C.tabTextVideo, C.tabText2, C.tabText3]"
        in BAR,
        "the native tab bar must expose five items")
require("ChannelsView(" in VIDEO
        and "embedded: false" in VIDEO
        and "active: active" in VIDEO
        and "onBack: onExit" in VIDEO
        and ".ignoresSafeArea()" in FEED
        and ".preferredColorScheme(.dark)" in FEED
        and ".padding(.top, L.safeTop + 2)" in FEED
        and ".padding(.bottom, L.safeBottom + 94)" in FEED
        and ".padding(.bottom, max(style.padBottom ?? 28, L.safeBottom + 30))" in FEED,
        "the video tab must mount the shared full-screen reel with Douyin-positioned controls")
require(
    ".background(Color.black.opacity(0.16), in: Circle())" not in (
        ROOT / "Modules" / "VideoFeature" / "FeedView.swift"
    ).read_text(encoding="utf-8"),
    "video chrome must use plain system controls without decorative black circles",
)
require(
    "showBigPlayer" not in FEED
    and "showBili" not in FEED
    and 'accessibilityLabel(Tr("全屏播放"))' not in FEED
    and 'Tr("B站热门")' not in FEED
    and "Image(systemName: \"ellipsis\")" not in FEED,
    "the main video page must stay focused instead of exposing fullscreen "
    "and auxiliary content modules",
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
