#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
FEED = (ROOT / "Modules" / "VideoFeature" / "FeedView.swift").read_text(
    encoding="utf-8"
)
FEED_BODY_START = FEED.index("struct ChannelsView")
FEED_BODY = FEED[
    FEED.index("var body", FEED_BODY_START):
    FEED.index("private func load()", FEED_BODY_START)
]
PLAYER = (ROOT / "Modules" / "VideoFeature" / "FeedPlayerView.swift").read_text(
    encoding="utf-8"
)
WORKS = (ROOT / "Sources" / "MiscPages.swift").read_text(encoding="utf-8")
MEDIA = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8")
PIP = (ROOT / "Modules" / "VideoFeature" / "PiPPlayer.swift").read_text(
    encoding="utf-8"
)
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE_CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)
SHARE = (ROOT / "Modules" / "VideoFeature" / "VideoShareSheet.swift").read_text(
    encoding="utf-8"
)
FORWARD = SHARE.split(
    "public struct VideoForwardPicker: View",
    1,
)[1].split(
    "private struct VideoForwardSelectionMark",
    1,
)[0]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("video interaction verification failed: " + message)


require(
    "private func commentOverlay(_ item: FeedItem)" in FEED
    and "commentFor?.id == item.id" in FEED
    and "landscapeChrome\n                            ? 1" in FEED
    and "commentsExpanded ? 0.56 : 0.72" in FEED
    and "commentsExpanded.toggle()" in FEED
    and "ScrollView(.vertical" in FEED_BODY
    and "LazyVStack(spacing: 0)" in FEED_BODY
    and ".scrollTargetLayout()" in FEED_BODY
    and ".scrollTargetBehavior(.paging)" in FEED_BODY
    and ".scrollPosition(id:" in FEED_BODY
    and "if #available(iOS 17.0, *)" in FEED_BODY
    and "} else {\n            ScrollView(.vertical" in FEED_BODY
    and "private func videoPager(" in FEED_BODY
    and "private func landscapeFeed(" in FEED_BODY
    and "DragGesture(minimumDistance: 12)" not in FEED_BODY,
    "video paging must use iOS 17 system paging with an iOS 16 scroll fallback",
)
require(
    "private func commentOverlay" in FEED
    and "closeComments()" in FEED
    and "arrow.up.left.and.arrow.down.right" in FEED
    and 'Button { sendComment(item) }' in FEED,
    "comments need explicit expand/collapse controls, gestures and a working composer",
)
require(
    ".font(.system(size: 29, weight: .semibold))" in FEED
    and ".font(.system(size: 29, weight: .semibold))" in PLAYER
    and "seriesTitle" not in FEED
    and "progressTime" not in FEED
    and "onPickEpisode" not in FEED
    and 'railAction(icon: "star.fill"' not in FEED,
    "the simple video page must keep only avatar, like, comment and share "
    "on the primary rail",
)
require(
    "wantsPlayback = true" in (
        ROOT / "Modules" / "VideoFeature" / "VideoPlaybackKernel.swift"
    ).read_text(encoding="utf-8")
    and "current.player.playImmediately(atRate: 1)" in (
        ROOT / "Modules" / "VideoFeature" / "VideoPlaybackKernel.swift"
    ).read_text(encoding="utf-8")
    and 'RemoteImage(path: item.cover ?? "", placeholder: .black)' in FEED,
    "focus changes must explicitly resume the current video and video "
    "covers must never expose a white image placeholder",
)
require(
    "StarForwardHero(" not in FORWARD
    and "StarRouteBackdrop()" not in FORWARD
    and "OrbitTheme" not in FORWARD
    and "NativeMediaGlassSurface" not in FORWARD
    and '@State private var picked: Set<String> = []' in FORWARD
    and "private var selectedStrip: some View" in FORWARD
    and "private func forwardContactRow(" in FORWARD
    and "VideoForwardSelectionMark(" in FORWARD
    and "private func sendSelected()" in FORWARD
    and "withTaskGroup(of: (Int, Int).self)" in FORWARD
    and 'Tr("选择朋友")' in FORWARD
    and 'TextField(Tr("搜索"), text: $q)' in FORWARD
    and "private var pageChrome: Color { C.chrome }" in FORWARD
    and "private var searchFill: Color { C.fieldBg }" in FORWARD
    and "private var pageRule: Color { C.hairline }" in FORWARD
    and "轻触好友即可发送" not in FORWARD,
    "the video forward picker must use the real multi-select "
    "group-invite hierarchy with shared page chrome",
)
require(
    "private func tile(_ w: FeedItem)" in WORKS
    and "Metrics.tileAspectRatio" in WORKS
    and "FeedWorkThumbnail(item: w)" in WORKS
    and "Image(systemName: \"heart.fill\")" in WORKS,
    "works page must keep a TikTok-style cover preview grid",
)
require(
    "onAvatar: { openAuthor(item) }" in FEED
    and "Button(action: onAvatar)" in FEED
    and "Avatar(path: item.author?.avatar ?? \"\", size: 48" in FEED
    and "await VideoFeatureBridge.shared.host?.openAuthor(" in FEED,
    "the 48-point video avatar must open the linked author profile",
)
require(
    "VideoEdgeBlur(edge: .top)" in FEED
    and "VideoEdgeBlur(edge: .bottom)" in FEED
    and "VideoEdgeBlur(edge: .top)" in PLAYER
    and "VideoEdgeBlur(edge: .bottom)" in PLAYER
    and "systemUltraThinMaterialDark" in (
        ROOT / "Modules" / "VideoFeature" / "VideoFeatureSupport.swift"
    ).read_text(encoding="utf-8")
    and "accessibilityReduceTransparency" in (
        ROOT / "Modules" / "VideoFeature" / "VideoFeatureSupport.swift"
    ).read_text(encoding="utf-8"),
    "video media must use subtle top and bottom progressive-native blur "
    "while keeping controls above the blur layer",
)
require(
    "python3 tools/verify-video-interactions.py" in WORKFLOW,
    "video interaction regression must run in the iOS gate",
)
require(
    "func reset()" in PIP
    and "guard layer?.player?.currentItem?.status == .readyToPlay else { return }" in PIP
    and "pip.reset()" in MEDIA,
    "chat video PiP must never open before a frame is ready and must stop on dismissal",
)
require(
    "case .sendingVideo:" in CHAT
    and "model.image = sendingPreview" in CHAT
    and "model.progress = sendProgress" in CHAT
    and "case .sendingFile:" in CHAT
    and "progress: sendingFileTransfer.progress" in CHAT
    and "progressView.progress = Float" in NATIVE_CELL
    and "case .file:" in NATIVE_CELL
    and "struct SendingVideoBubble: View" in MEDIA
    and "var previews: [UIImage] = []" in MEDIA
    and "struct SendingFileBubble: View" in MEDIA
    and ".frame(width: 218)" in MEDIA,
    "pending media and files must use compact local-first native cards",
)

print("video-interactions: passed")
