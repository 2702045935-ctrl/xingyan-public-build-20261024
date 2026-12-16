#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
VIDEO_TAB = (
    ROOT / "Modules" / "VideoFeature" / "VideoTabView.swift"
).read_text(encoding="utf-8")
FEED = (
    ROOT / "Modules" / "VideoFeature" / "FeedView.swift"
).read_text(encoding="utf-8")
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
MALL_SKY = (ROOT / "Sources" / "MallFloor.swift").read_text(encoding="utf-8")
JARVIS = (ROOT / "Sources" / "JarvisEyes.swift").read_text(encoding="utf-8")
GROWTH = (ROOT / "Sources" / "Growth.swift").read_text(encoding="utf-8")
MUSIC_PRESENCE = (
    ROOT / "Modules" / "MusicFeature" / "MusicPresenceStore.swift"
).read_text(encoding="utf-8")
MINI_PLAYER = (
    ROOT / "Modules" / "MusicFeature" / "MiniPlayerBall.swift"
).read_text(encoding="utf-8")
MEMBER_CENTER = (
    ROOT / "Sources" / "MemberCenterView.swift"
).read_text(encoding="utf-8")
PERFORMANCE_MODULE = (
    ROOT / "Modules" / "PerformanceModule" / "PerformanceModule.swift"
).read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("tab background-load verification failed: " + message)


require(
    "VideoTabView(\n                        active: tab == 2" in MAIN
    and "StarWorldSystemView(embedded: true, active: tab == 3)" in MAIN,
    "inactive bottom tabs must receive an explicit active state",
)
require(
    "var active: Bool = true" in VIDEO_TAB
    and "ChannelsView(\n            embedded: false,\n            active: active" in VIDEO_TAB
    and "var active = true" in FEED
    and "active: active && i == index" in FEED
    and "preload: active && i == index + 1" in FEED,
    "the video tab must deactivate playback, observers and preload while hidden",
)
require(
    "private func suspendPlaybackSession(release: Bool = false)" in FEED
    and "PlayerPool.shared.releaseAll()" in FEED
    and "VideoFeatureBridge.shared.host?.deactivateVideoAudioSession()" in FEED,
    "leaving the video tab must release decoders and deactivate audio",
)
require(
    "var active = true" in WORLD
    and "if active && musicPlayer.playing" in WORLD
    and ".task(id: active)" in WORLD,
    "hidden world-tab animations and preview refreshes must stop",
)
require(
    "surfaceMotionActive" in CORE
    and MAIN.count(".environment(\\.surfaceMotionActive, ambientMotionAllowed && tab ==") == 1
    and "private func mountedTab<Content: View>" in MAIN
    and "mountedTab(0) { ChatsView() }" in MAIN
    and "mountedTab(4) { MeView() }" in MAIN
    and "let lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled" not in MAIN
    and "lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled" in MAIN
    and "scenePhase == .active" in MAIN
    and "thermalState != .critical" in MAIN
    and ".NSProcessInfoPowerStateDidChange" in MAIN
    and "ProcessInfo.thermalStateDidChangeNotification" in MAIN
    and "paused: paused || !surfaceMotionActive" in MALL_SKY
    and ".task(id: shouldAnimate)" in JARVIS
    and "guard !staticOnly && surfaceMotionActive" not in JARVIS
    and "private var shouldAnimate: Bool { !staticOnly && surfaceMotionActive }" in JARVIS
    and ".onChange(of: surfaceMotionActive)" in CORE
    and ".onChange(of: surfaceMotionActive)" in GROWTH
    and ".onChange(of: surfaceMotionActive)" in MUSIC_PRESENCE
    and ".onChange(of: surfaceMotionActive)" in MEMBER_CENTER
    and "if byUser != next {" in MUSIC_PRESENCE,
    "hidden tabs must stop avatar, level and music ambient animations without unmounting",
)
require(
    "DecodedImageCost.bytes(" in CORE
    and "bytesPerRow * height" in PERFORMANCE_MODULE
    and "didReceiveMemoryWarningNotification" in CORE
    and "func trimForMemoryPressure()" in CORE
    and "cache.removeAll(keepingCapacity: false)" in CORE,
    "image caching must account for decoded Retina pixels and trim on memory pressure",
)
require(
    '@AppStorage("miniBallX")' in MINI_PLAYER
    and '@AppStorage("miniBallY")' in MINI_PLAYER
    and "storedX = Double(nx / w)" in MINI_PLAYER
    and "storedY = Double(ny / h)" in MINI_PLAYER
    and "side = nx < w / 2" not in MINI_PLAYER
    and "v.translation.height > 96" not in MINI_PLAYER,
    "the music orb must keep free normalized coordinates without snapping or drag-to-stop",
)
require(
    "python3 tools/verify-tab-background-load.py" in WORKFLOW,
    "background tab-load regression must run in the iOS gate",
)

print("tab-background-load: passed")
