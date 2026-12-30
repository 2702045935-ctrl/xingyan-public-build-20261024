#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MODULES = {
    "performance": ROOT / "Modules" / "PerformanceModule" / "PerformanceModule.swift",
    "music": ROOT / "Modules" / "MusicLyricsModule" / "MusicLyricsModule.swift",
    "nearby": ROOT / "Modules" / "NearbyModule" / "NearbyModule.swift",
    "streaming": ROOT / "Modules" / "StreamingCore" / "StreamingCore.swift",
}
SOURCES = {
    "core": (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8"),
    "api": (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8"),
    "music": (ROOT / "Modules" / "MusicFeature" / "MusicShare.swift").read_text(encoding="utf-8"),
    "music_host": (ROOT / "Sources" / "MusicFeatureHost.swift").read_text(encoding="utf-8"),
    "video_host": (ROOT / "Sources" / "VideoFeatureHost.swift").read_text(encoding="utf-8"),
    "nearby": (ROOT / "Sources" / "NearbyPageView.swift").read_text(encoding="utf-8"),
}
MAC = (ROOT / "mac-build.sh").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("module-isolation verification failed: " + message)


for name, path in MODULES.items():
    require(path.is_file(), f"missing {name} module source")
    text = path.read_text(encoding="utf-8")
    require("import SwiftUI" not in text and "import UIKit" not in text,
            f"{name} module must not depend on a UI framework")
    require("AppState" not in text and "API.shared" not in text,
            f"{name} module must not depend on application singleton state")

PERFORMANCE = MODULES["performance"].read_text(encoding="utf-8")
LYRICS = MODULES["music"].read_text(encoding="utf-8")
NEARBY = MODULES["nearby"].read_text(encoding="utf-8")
require(
    "public enum DecodedImageCost" in PERFORMANCE
    and "public enum ModuleResourceQueue" in PERFORMANCE
    and "DispatchQueue(" in PERFORMANCE,
    "performance module must own decoded-image accounting and off-main queue policy",
)
require(
    "public final class LyricCacheCore" in LYRICS
    and "public enum LyricParser" in LYRICS
    and "NSRegularExpression" in LYRICS,
    "lyrics parsing and bounded caching must live in the lyrics module",
)
require(
    "public enum NearbyGeoCore" in NEARBY
    and "distanceKm(" in NEARBY
    and "bearing(" in NEARBY
    and "projected(" in NEARBY,
    "nearby geo math and privacy projection must live in the nearby module",
)
STREAMING = MODULES["streaming"].read_text(encoding="utf-8")
require(
    "public enum StreamPlay" in STREAMING
    and "public actor VideoPlaybackCache" in STREAMING
    and "XingyanStreamingCore" in MAC
    and "-lXingyanStreamingCore" in MAC,
    "music and video must share one bounded authenticated streaming module",
)
MUSIC_FEATURE = ROOT / "Modules" / "MusicFeature"
MUSIC_FEATURE_FILES = {
    path.name: path.read_text(encoding="utf-8")
    for path in MUSIC_FEATURE.glob("*.swift")
}
MUSIC_FEATURE_TEXT = "\n".join(MUSIC_FEATURE_FILES.values())
require(
    "public protocol MusicFeatureHost" in MUSIC_FEATURE_TEXT
    and "public enum MusicFeature" in MUSIC_FEATURE_TEXT
    and "final class MusicPlayer" in MUSIC_FEATURE_TEXT
    and "public final class MusicLibrary" in MUSIC_FEATURE_TEXT
    and "SystemMusicKernel" in MUSIC_FEATURE_TEXT
    and "AppState" not in MUSIC_FEATURE_TEXT
    and "CallCenter" not in MUSIC_FEATURE_TEXT,
    "music playback, persistence, recommendation and UI must compile behind "
    "MusicFeatureHost without app singleton dependencies",
)
VIDEO_FEATURE = ROOT / "Modules" / "VideoFeature"
VIDEO_FEATURE_TEXT = "\n".join(
    path.read_text(encoding="utf-8")
    for path in VIDEO_FEATURE.glob("*.swift")
)
require(
    "public protocol VideoFeatureHost" in VIDEO_FEATURE_TEXT
    and "public enum VideoFeature" in VIDEO_FEATURE_TEXT
    and "final class PlayerPool" in VIDEO_FEATURE_TEXT
    and "final class VideoPlaybackPolicy" in VIDEO_FEATURE_TEXT
    and "@EnvironmentObject var app: AppState" not in VIDEO_FEATURE_TEXT
    and "CallCenter" not in VIDEO_FEATURE_TEXT
    and "MusicPlayer" not in VIDEO_FEATURE_TEXT,
    "video feed, playback pool, preload and sharing UI must compile behind "
    "VideoFeatureHost without app singleton dependencies",
)
MINI_APP_FEATURE = ROOT / "Modules" / "MiniAppFeature"
MINI_APP_TEXT = "\n".join(
    path.read_text(encoding="utf-8")
    for path in MINI_APP_FEATURE.glob("*.swift")
)
MINI_APP_HOST = (ROOT / "Sources" / "MiniAppFeatureHost.swift").read_text(
    encoding="utf-8"
)
ASSISTANT_FEATURE = ROOT / "Modules" / "XingyanAssistantFeature"
ASSISTANT_TEXT = "\n".join(
    path.read_text(encoding="utf-8")
    for path in sorted(ASSISTANT_FEATURE.glob("*.swift"))
)
ASSISTANT_HOST = (
    ROOT / "Sources" / "XiaoxingAssistantHostView.swift"
).read_text(encoding="utf-8")
require(
    "public protocol MiniAppFeatureHost" in MINI_APP_TEXT
    and "public enum MiniAppFeature" in MINI_APP_TEXT
    and "public struct MiniAppCatalogView" in MINI_APP_TEXT
    and "public func miniAppFileList" in MINI_APP_TEXT
    and "final class DirectOnlySessionDelegate" in MINI_APP_TEXT
    and "AppState" not in MINI_APP_TEXT
    and "@EnvironmentObject" not in MINI_APP_TEXT
    and "import XingyanMiniAppFeature" in MINI_APP_HOST
    and "final class MiniAppFeatureHostAdapter" in MINI_APP_HOST
    and "XingyanMiniAppFeature.MiniAppCatalogView" in MINI_APP_HOST
    and "MiniAppFeature.attach(MiniAppFeatureHostAdapter.shared)" in (
        ROOT / "Sources" / "App.swift"
    ).read_text(encoding="utf-8"),
    "mini-app catalog, sharing and web runtime must compile behind "
    "MiniAppFeatureHost without AppState dependencies",
)
require(
    (ASSISTANT_FEATURE / "XiaoxingAssistantView.swift").is_file()
    and (ASSISTANT_FEATURE / "AssistantSupport.swift").is_file()
    and "public struct XiaoxingAssistantView: View" in ASSISTANT_TEXT
    and "accountId: String" in ASSISTANT_TEXT
    and "private let onToast: (String) -> Void" in ASSISTANT_TEXT
    and "AppState" not in ASSISTANT_TEXT
    and "API.shared" not in ASSISTANT_TEXT
    and "@EnvironmentObject" not in ASSISTANT_TEXT
    and "import XingyanAssistantFeature" in ASSISTANT_HOST
    and "XiaoxingAssistantView(\n            accountId: app.me?.id ?? \"\"" in ASSISTANT_HOST
    and "onClose: { dismiss() }" in ASSISTANT_HOST
    and ".swipeBack { dismiss() }" in ASSISTANT_HOST
    and ".hidesTabBar()" in ASSISTANT_HOST,
    "the assistant must compile as an isolated feature module behind a "
    "narrow account/close/toast host adapter",
)

require(
    "import XingyanPerformanceCore" in SOURCES["core"]
    and "DecodedImageCost.bytes(" in SOURCES["core"],
    "the app must consume the performance module instead of owning image-cost math",
)
require(
    "import XingyanMusicLyricsCore" in SOURCES["music"]
    and "LyricParser.parse(" in SOURCES["music"]
    and "LyricCacheCore.shared.lines(" in SOURCES["music"],
    "the app must consume the lyrics module parser and bounded cache",
)
require(
    "public func prewarm(" in LYRICS
    and 'label: "xingyan.music.lyrics.parse"' in LYRICS
    and "LyricCacheCore.shared.prewarm(" in SOURCES["music"],
    "timed lyrics must prewarm on the module utility queue",
)
require(
    "import XingyanNearbyCore" in SOURCES["api"]
    and "NearbyGeoCore.approximateDistance(" in SOURCES["api"]
    and "NearbyGeoCore.projected(" in SOURCES["nearby"],
    "the app must consume the nearby module for distance and map projection",
)

for build in (MAC, WORKFLOW):
    require(
        "XingyanPerformanceCore:Modules/PerformanceModule/PerformanceModule.swift" in build
        and "XingyanMusicLyricsCore:Modules/MusicLyricsModule/MusicLyricsModule.swift" in build
        and "XingyanNearbyCore:Modules/NearbyModule/NearbyModule.swift" in build
        and "-lXingyanPerformanceCore" in build
        and "-lXingyanMusicLyricsCore" in build
        and "-lXingyanNearbyCore" in build,
        "every module must be built as a static module and linked explicitly",
    )
    require(
        "module-name XingyanMusicFeature" in build
        and "Modules/MusicFeature/*.swift" in build
        and "-lXingyanMusicFeature" in build,
        "the complete music feature must be separately compiled and linked",
    )
    require(
        "module-name XingyanVideoFeature" in build
        and "Modules/VideoFeature/*.swift" in build
        and "-lXingyanVideoFeature" in build,
        "the complete video feature must be separately compiled and linked",
    )
    require(
        "module-name XingyanMiniAppFeature" in build
        and "Modules/MiniAppFeature/*.swift" in build
        and "-lXingyanMiniAppFeature" in build,
        "the complete mini-app feature must be separately compiled and linked",
    )
    require(
        "module-name XingyanAssistantFeature" in build
        and "Modules/XingyanAssistantFeature/*.swift" in build
        and "-lXingyanAssistantFeature" in build,
        "the complete Xiaoxing Assistant feature must be separately compiled "
        "and linked",
    )
    require(
        "module-name XingyanStreamingCore" in build
        and "Modules/StreamingCore/*.swift" in build
        and "-lXingyanStreamingCore" in build,
        "the shared streaming module must be separately compiled and linked",
    )
require(
    "import XingyanNearbyCore" in SOURCES["nearby"]
    and "NearbyGeoCore.projected(" in SOURCES["nearby"],
    "nearby UI must consume the independent nearby module",
)
require(
    "import XingyanMusicFeature" in SOURCES["music_host"]
    and "final class MusicFeatureHostAdapter: MusicFeatureHost"
        in SOURCES["music_host"]
    and "MusicFeature.attach(MusicFeatureHostAdapter.shared)" in (
        ROOT / "Sources" / "App.swift"
    ).read_text(encoding="utf-8"),
    "the host app must consume the music module through one explicit adapter",
)
require(
    "import XingyanVideoFeature" in SOURCES["video_host"]
    and "final class VideoFeatureHostAdapter: VideoFeatureHost"
        in SOURCES["video_host"]
    and "VideoFeature.attach(VideoFeatureHostAdapter.shared)" in (
        ROOT / "Sources" / "App.swift"
    ).read_text(encoding="utf-8"),
    "the host app must consume the video module through one explicit adapter",
)
require(
    "python3 tools/verify-module-isolation.py" in WORKFLOW,
    "module-isolation regression must run in the iOS gate",
)

print("module-isolation: passed")
