#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CELL = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(
    encoding="utf-8"
)
VIEW = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
COMMENTS = (ROOT / "Sources" / "MomentCommentsSheet.swift").read_text(
    encoding="utf-8"
)
EN = (ROOT / "Sources" / "L10n.swift").read_text(encoding="utf-8")
RU = (ROOT / "Sources" / "L10nRussian.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment avatar viewer verification failed: " + message)


require(
    "var openAvatarImage: ((String) -> Void)? = nil" in CELL
    and "action: #selector(openAvatarImage)" in CELL
    and "@objc private func openAvatarImage()" in CELL
    and "let resolved = direct.isEmpty" in CELL
    and "actions.avatarPathFor(authorId)" in CELL
    and "let open = actions.openAvatarImage" in CELL
    and "action: #selector(openAuthor)" in CELL,
    "tapping a moment avatar must open the resolved full photo while tapping "
    "the author name keeps opening the profile",
)
require(
    VIEW.count("@State private var avatarViewerPath: String?") >= 2
    and VIEW.count("openAvatarImage: { path in") >= 2
    and VIEW.count("avatarViewerPath = path") >= 2
    and VIEW.count("PhotoPager(\n                    paths: [path],") >= 2
    and VIEW.count("showActions: false") >= 2
    and VIEW.count(".swipeBack(viewerMoment == nil)") >= 2,
    "all Moments surfaces need one full-screen zoomable avatar viewer that "
    "does not change the existing photo-reader swipe-back contract",
)
require(
    "@State private var avatarViewerPath: String?" in COMMENTS
    and "openCommentAvatar(item)" in COMMENTS
    and "private func openCommentAvatar(" in COMMENTS
    and "PhotoPager(\n                    paths: [path]," in COMMENTS
    and "showActions: false" in COMMENTS
    and 'accessibilityLabel(Tr("查看头像"))' in COMMENTS
    and '"查看头像": "View profile photo"' in EN
    and '"查看头像": "Открыть фото профиля"' in RU,
    "comment avatars must share the same full-screen avatar viewer with "
    "accessible localized labels",
)
require(
    "python3 tools/verify-moment-avatar-viewer.py" in WORKFLOW,
    "moment avatar viewer regression must run in the iOS gate",
)

print("moment-avatar-viewer: passed")
