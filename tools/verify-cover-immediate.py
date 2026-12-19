#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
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
    "else if let coverPreview" in DISCOVER
    and "Image(uiImage: coverPreview)" in DISCOVER
    and ".scaledToFill()" in DISCOVER,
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
    "if coverPreview != nil {\n"
    "            return \"\"\n"
    "        }" in DISCOVER
    and "FileManager.default.fileExists(atPath: coverVideoOverride)" in DISCOVER
    and "poster: cover" in DISCOVER
    and "posterImage: coverPreview" in DISCOVER
    and "private struct MomentCoverPlayerLayerView: UIViewRepresentable" in DISCOVER
    and "MomentCoverPlayerLayerView(\n                    url: resolvedURL,\n                    active: active,\n                    playsAudio: playsAudio\n                )" in DISCOVER
    and "player.automaticallyWaitsToMinimizeStalling = false" in DISCOVER
    and "forName: .AVPlayerItemDidPlayToEndTime" in DISCOVER
    and "coverPoster\n                .opacity(videoReady ? 0 : 1)" in DISCOVER,
    "the player layer must stay renderable while the poster fades above it, "
    "and only a local video override may outrank the server URL",
)
require(
    "let staged = await stageCoverVideo(url)" in video_block
    and "var uploadURL = staged ?? url" in video_block
    and "if await MediaTool.needsCompress(uploadURL)" in video_block
    and "let compressed = await MediaTool.compress(uploadURL" in video_block
    and "uploadStart + value * (0.99 - uploadStart)" in video_block
    and 'app.show((error as? APIError)?.errorDescription' in change_block
    and "image.resizedJPEG(maxSide: 1280, quality: 0.76)" in API
    and "if let primary, let url = try? await uploadData(primary)" in API
    and "private func persistCoverFields(_ fields: [String: Any]) async -> User?" in DISCOVER
    and "try? await API.shared.updateMeChecked(fields)" in DISCOVER
    and "liveTarget = current" in DISCOVER,
    "remote cover persistence must compress large videos and fail without removing local previews",
)
require(
    "python3 tools/verify-cover-immediate.py" in WORKFLOW,
    "cover immediate-refresh regression must run in the iOS gate",
)
require(
    'let recentCover = localProfileOverrides["momentCover"]' in APP
    and "now.timeIntervalSince(hit.at) < 30" in APP
    and "merged.momentCover = recentCover?.value" in APP,
    "a fresh cover must survive stale profile snapshots until the server catches up",
)

print("cover-immediate: passed")
