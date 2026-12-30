#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MUSIC = (
    ROOT / "Modules" / "MusicFeature" / "MusicShare.swift"
).read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
FLOATING = (ROOT / "Sources" / "FloatingChatPiP.swift").read_text(
    encoding="utf-8"
)
ROLLING = (ROOT / "Sources" / "RollingNumber.swift").read_text(encoding="utf-8")
PIP = (
    ROOT / "Modules" / "VideoFeature" / "PiPPlayer.swift"
).read_text(encoding="utf-8")
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("next-version verification failed: " + message)


require(
    "@FocusState private var musicSearchFocused: Bool" in MUSIC
    and "private var musicSearchBar: some View" in MUSIC
    and 'prompt: Text(Tr("搜索歌曲、歌手或分类"))' in MUSIC
    and "tokens.allSatisfy" in MUSIC
    and "private var musicSearchEmpty: some View" in MUSIC
    and "var onSearch: (() -> Void)? = nil" in MUSIC
    and "onSearch: openMusicLibrarySearch" in MUSIC
    and "MusicAdminSearchModifier" not in MUSIC,
    "music search must be a first-class search field for every user",
)
require(
    "private struct MusicArtTimeline: View" in MUSIC
    and "Canvas(opaque: false, rendersAsynchronously: true)" in MUSIC
    and "context.drawLayer" in MUSIC
    and ".shadow(color: glow.opacity(0.72)" in MUSIC
    and "onCommit: { value in\n                    player.seek(value)" in MUSIC
    and MUSIC.count("NativeMediaGlassSurface(") == 1
    and "shape: AnyShape(shape)" in MUSIC,
    "music progress and actions must use the artwork timeline while keeping "
    "native liquid glass limited to the search field",
)
require(
    "private var resultText: String" in CHAT
    and "private var durationText: String?" in CHAT
    and "private var directionSymbol: String" in CHAT
    and "phone.arrow.up.right.fill" in CHAT
    and '.accessibilityValue(\n            durationText.map { Tr("通话时长 ") + $0 } ?? resultText'
    in CHAT,
    "call records must preserve type, direction, duration, outcome and redial",
)
require(
    "struct RollingValueText: View" in ROLLING
    and "withAnimation(.spring(response: 0.30, dampingFraction: 0.86))" in ROLLING
    and (
        "RollingValueText(" in (
            ROOT / "Sources" / "AccountSidebarView.swift"
        ).read_text(encoding="utf-8")
        or "unread.roll" in (
            ROOT / "Sources" / "NativeChatRowCell.swift"
        ).read_text(encoding="utf-8")
    )
    and "RollingValueText(" in (
        ROOT / "Modules" / "VideoFeature" / "FeedView.swift"
    ).read_text(encoding="utf-8"),
    "unread and social counters must keep one rolling-number language",
)
require(
    "let size = CGSize(width: 152, height: 86)" in FLOATING
    and "NativeMediaGlassSurface(" in FLOATING
    and "path: chat.avatar ?? \"\"" in FLOATING
    and "Text(chat.name)" in FLOATING
    and "app.floatingChatExpanded = true" in FLOATING,
    "the floating conversation preview must use the native glass card",
)
require(
    "canStartPictureInPictureAutomaticallyFromInline = true" in PIP
    and "restoreUserInterfaceForPictureInPictureStopWithCompletionHandler" in PIP
    and "AVPictureInPictureController(playerLayer:" in PIP,
    "supported video content must retain a native system PiP path",
)
require(
    "RoundedRectangle(cornerRadius: size * 0.235, style: .continuous)" in WORLD
    and "iconShape.fill(tint)" in WORLD
    and ".symbolRenderingMode(.monochrome)" in WORLD
    and "private var momentsRow" in WORLD
    and "worldListRow(.moments)" not in WORLD
    and "StarWorldMomentPreviewMosaic" in WORLD
    and "static let limit = 6" in WORLD
    and "private enum StarWorldMomentPreviewMetrics" in WORLD
    and "private struct StarWorldRowPreview: View" in WORLD
    and "paths: worldRowPreviewPaths(item)" in WORLD,
    "the World entry icons must stay one flat native tile family while the "
    "moments row shows the six-photo preview mosaic and every other "
    "destination renders a real-content preview",
)
require(
    "python3 tools/verify-next-version-bundle.py" in WORKFLOW,
    "the complete next-version bundle must be checked in the iOS gate",
)

print("next-version-bundle: passed")
