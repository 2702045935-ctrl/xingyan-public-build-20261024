#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CELL = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(
    encoding="utf-8"
)
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment like avatar verification failed: " + message)


require(
    "private let likeAvatarViews = (0..<3)" in CELL
    and "likeAvatarStack.spacing = -6" in CELL
    and "likeAvatarStack.addArrangedSubview($0)" in CELL
    and "NativeMomentAvatarView(\n            size: 18,\n            ringColor: NativeMomentSocialMetrics.surface\n        )" in CELL
    and "likeAvatarStack.isHidden = visible.isEmpty" in CELL,
    "moment likes must render three overlapping 18pt avatars with a separation ring",
)
require(
    "let currentUser: () -> User?" in CELL
    and "private func displayedLikes(" in CELL
    and "likes.insert(" in CELL
    and "nickname: actions.currentUser()?.name ?? Tr(\"我\")" in CELL
    and "private func refreshLikePresentation(" in CELL
    and "refreshLikePresentation(moment, actions: actions)" in CELL,
    "liking must insert the current user's avatar immediately before the server refresh",
)
require(
    DISCOVER.count("currentUser: { app.me }") >= 2,
    "both moments feeds must provide the current user for optimistic like avatars",
)
require(
    "python3 tools/verify-moment-like-avatars.py" in WORKFLOW,
    "moment like avatar regression must stay in the iOS gate",
)

print("moment-like-avatars: passed")
