#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("cover immediate-refresh verification failed: " + message)


require(
    "@State private var coverPreview: UIImage?" in DISCOVER
    and "coverPreview = image" in DISCOVER
    and DISCOVER.index("coverPreview = image")
    < DISCOVER.index("stageLocalImagePreview(image, prefix: \"local-cover\")"),
    "the cropped cover must render locally before async work starts",
)
require(
    "if let coverPreview {\n"
    "                Image(uiImage: coverPreview)\n"
    "                    .resizable()\n"
    "                    .scaledToFill()" in DISCOVER,
    "the visible cover must prefer the local preview",
)
change_start = DISCOVER.index("    private func changeCover(")
change_end = DISCOVER.index("    private func selectCoverVideo(", change_start)
change_block = DISCOVER[change_start:change_end]
video_start = change_end
video_end = DISCOVER.index("    private func setCoverVideoOverride(", video_start)
video_block = DISCOVER[video_start:video_end]
require(
    "coverMutationGeneration += 1" in change_block
    and 'me.momentCoverVideo = ""' in change_block
    and "coverPreview = image" in change_block
    and "guard generation == coverMutationGeneration else { return }"
    in change_block,
    "choosing an image must clear the old video and invalidate stale uploads",
)
require(
    "coverMutationGeneration += 1" in video_block
    and "coverPreview = nil" in video_block
    and "clearCoverOverride()" in video_block
    and "guard generation == coverMutationGeneration else { return }"
    in video_block,
    "choosing a video must release an older image override and invalidate stale uploads",
)
require(
    "if coverPreview != nil\n"
    "            || (coverEditable && !coverOverride.isEmpty)" in DISCOVER
    and "poster: cover" in DISCOVER
    and "posterImage: coverPreview" in DISCOVER
    and "private struct MomentCoverPlayerLayerView: UIViewRepresentable" in DISCOVER
    and "videoReady ? 1 : 0" in DISCOVER,
    "a chosen image must take precedence while video covers keep a poster until first frame",
)
require(
    "python3 tools/verify-cover-immediate.py" in WORKFLOW,
    "cover immediate-refresh regression must run in the iOS gate",
)

print("cover-immediate: passed")
