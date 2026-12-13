#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CARD = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment video autoplay verification failed: " + message)


require(
    "AVPlayer(url: url)" in CARD
    and "player.isMuted = true" in CARD
    and "AVPlayerLayer(player: player)" in CARD
    and ".AVPlayerItemDidPlayToEndTime" in CARD
    and "player.seek(to: .zero)" in CARD,
    "moment videos must use a muted native AVPlayerLayer rather than a static image",
)
require(
    "item.status != .failed" in CARD
    and "item.status == .readyToPlay" in CARD
    and "startPlaybackWhenReady()" in CARD
    and "playCircle.isHidden = true" in CARD
    and "item.status == .failed" in CARD
    and "playCircle.isHidden = false" in CARD,
    "the visible video must request playback immediately, retry after "
    "readiness, and remove the play overlay only while actually running",
)
require(
    "setPlaybackActive(true)" in (
        ROOT / "Sources" / "NativeMomentFeed.swift"
    ).read_text(encoding="utf-8")
    and "didEndDisplaying cell" in (
        ROOT / "Sources" / "NativeMomentFeed.swift"
    ).read_text(encoding="utf-8")
    and "playImmediately(atRate: 1)" in CARD
    and "player?.pause()" in CARD
    and "setPlaybackActive(false)" in CARD,
    "autoplay must follow native cell visibility and pause when leaving",
)
require(
    "func playbackCandidate(" in CARD
    and "func videoPlaybackCandidate(" in CARD
    and "visibleArea: CGFloat" in CARD
    and "private func activateMostVisibleVideo(in table:" in (
        ROOT / "Sources" / "NativeMomentFeed.swift"
    ).read_text(encoding="utf-8")
    and "scrollViewDidEndDecelerating" in (
        ROOT / "Sources" / "NativeMomentFeed.swift"
    ).read_text(encoding="utf-8")
    and "scrollViewDidEndScrollingAnimation" in (
        ROOT / "Sources" / "NativeMomentFeed.swift"
    ).read_text(encoding="utf-8")
    and "scheduleVideoActivation(in: table" in (
        ROOT / "Sources" / "NativeMomentFeed.swift"
    ).read_text(encoding="utf-8")
    and "best.visibility >= 0.20" in (
        ROOT / "Sources" / "NativeMomentFeed.swift"
    ).read_text(encoding="utf-8")
    and "best.visibleHeight >= 44" in (
        ROOT / "Sources" / "NativeMomentFeed.swift"
    ).read_text(encoding="utf-8")
    and "best.visibleArea >= 44 * 88" in (
        ROOT / "Sources" / "NativeMomentFeed.swift"
    ).read_text(encoding="utf-8"),
    "when scrolling stops, the video with the largest on-screen area must "
    "regain playback ownership without a full-card visibility requirement",
)
require(
    "player.timeControlStatus == .playing" in CARD
    and "self.imageView.isHidden = true" in CARD
    and "self.hasRenderedVideo = true" in CARD
    and "player.automaticallyWaitsToMinimizeStalling = false" in CARD,
    "the inline player must confirm real playback before hiding its cover",
)
require(
    "actions.openVideo(url)" in CARD,
    "tapping an inline video must still open the full-screen player",
)
require(
    "python3 tools/verify-moment-video-autoplay.py" in WORKFLOW,
    "moment video autoplay regression must run in the iOS gate",
)

print("moment-video-autoplay: passed")
