#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("personal moments album verification failed: " + message)


require(
    "private var personalAlbumHeaderHeight: CGFloat" in VIEW
    and "mineOnly ? 142 : 0" in VIEW
    and "private var personalAlbumPhotos: [String]" in VIEW
    and "private var personalAlbumPhotoCount: Int" in VIEW
    and "private var personalAlbumShelf: some View" in VIEW
    and "if mineOnly {\n                            personalAlbumShelf" in VIEW,
    "the personal moments header must stay isolated to my-page moments",
)
require(
    'Text(Tr("我的生活圈"))' in VIEW
    and 'Text(Tr("条动态"))' in VIEW
    and 'Text(Tr("张照片"))' in VIEW
    and "ForEach(0..<4, id: \\.self)" in VIEW
    and ".background(C.cardBg)" in VIEW
    and "C.subLabel.opacity(0.34)" in VIEW,
    "the album hierarchy must remain quiet, low contrast and image led",
)
require(
    "let portraitHeaderHeight = L.coverH\n            + personalAlbumHeaderHeight" in VIEW
    and "let portraitCollapseOffset = L.coverH\n            + personalAlbumHeaderHeight\n            - 52" in VIEW
    and "headerHeight: feedHeaderHeight" in VIEW
    and "collapseOffset: collapseOffset" in VIEW
    and "private var landscapeMomentProfileRail: some View" in VIEW
    and "private var landscapeAlbumStrip: some View" in VIEW,
    "the album shelf must be measured by the portrait virtual feed header "
    "and move into the iPad-style landscape profile rail",
)
require(
    "python3 tools/verify-personal-moments-album.py" in WORKFLOW,
    "personal moments album regression must run in the iOS gate",
)

print("personal-moments-album: passed")
