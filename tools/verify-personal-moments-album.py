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
    and "if mineOnly {\n                        personalAlbumShelf" in VIEW,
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
    "headerHeight: L.coverH\n                + personalAlbumHeaderHeight" in VIEW
    and "collapseOffset: L.coverH\n                + personalAlbumHeaderHeight" in VIEW,
    "the album shelf must be measured by the virtual feed header",
)
require(
    "python3 tools/verify-personal-moments-album.py" in WORKFLOW,
    "personal moments album regression must run in the iOS gate",
)

print("personal-moments-album: passed")
