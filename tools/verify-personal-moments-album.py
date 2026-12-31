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
    and "mineOnly ? 214 : 0" in VIEW
    and "private var personalAlbumPhotos: [String]" in VIEW
    and "private var personalAlbumPhotoCount: Int" in VIEW
    and "private var personalLikeCount: Int" in VIEW
    and "private var personalAlbumShelf: some View" in VIEW
    and "if mineOnly {\n                            personalAlbumShelf" in VIEW,
    "the personal moments header must stay isolated to my-page moments",
)
require(
    "private final class MomentPersonalStatsCache" in VIEW
    and "private struct MomentPersonalStats" in VIEW
    and "private var personalAlbumStats: MomentPersonalStats" in VIEW
    and "personalStatsCache.stats(signature: signature)" in VIEW
    and "personalStatsRevision &+= 1" in VIEW,
    "personal Moments must cache photo, like and subtitle summaries instead "
    "of rescanning the entire loaded timeline on every header redraw",
)
require(
    "static func personalMoment(at index: Int, owner: User?) -> Moment?"
    in (ROOT / "Sources" / "MomentStressFixture.swift").read_text(encoding="utf-8")
    and "MomentStressFixture.personalMoment(\n                            at: index,\n                            owner: app.me\n                        )"
    in VIEW
    and "MomentStressFixture.isActive\n            ? MomentStressFixture.count\n            : displayedMoments.count"
    in VIEW,
    "personal Moments million-row stress must stay virtual, owned by the "
    "current user and free of a materialized timeline array",
)
require(
    'Text(Tr("我的生活圈"))' in VIEW
    and 'Text(Tr("发布"))' in VIEW
    and 'title: Tr("动态")' in VIEW
    and 'title: Tr("照片")' in VIEW
    and 'title: Tr("获赞")' in VIEW
    and 'Text(Tr("精选"))' in VIEW
    and "private func personalStatPill(" in VIEW
    and "private func personalPhotoTile(" in VIEW
    and "ForEach(1..<4, id: \\.self)" in VIEW
    and "C.cardBg.opacity" in VIEW
    and "C.subLabel.opacity(0.34)" in VIEW,
    "personal moments must add compact summary metrics, a quick publish "
    "action and a featured editorial photo strip without adding heavy cards",
)
require(
    "let portraitHeaderHeight = L.coverH\n            + personalAlbumHeaderHeight" in VIEW
    and "let portraitCollapseOffset = L.coverH\n            + personalAlbumHeaderHeight\n            - 52" in VIEW
    and "headerHeight: feedHeaderHeight" in VIEW
    and "collapseOffset: collapseOffset" in VIEW
    and "private func landscapeMomentProfileRail(\n"
        "        width: CGFloat\n"
        "    ) -> some View" in VIEW
    and "private func landscapeAlbumStrip(\n"
        "        width: CGFloat\n"
        "    ) -> some View" in VIEW,
    "the album shelf must be measured by the portrait virtual feed header "
    "and move into the iPad-style landscape profile rail",
)
require(
    "python3 tools/verify-personal-moments-album.py" in WORKFLOW,
    "personal moments album regression must run in the iOS gate",
)

print("personal-moments-album: passed")
