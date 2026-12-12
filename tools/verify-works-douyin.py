#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MISC = (ROOT / "Sources" / "MiscPages.swift").read_text(encoding="utf-8")
EDIT = (ROOT / "Sources" / "ProfileEditNew.swift").read_text(encoding="utf-8")
FEED = (ROOT / "Modules" / "VideoFeature" / "FeedView.swift").read_text(
    encoding="utf-8"
)
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("works page verification failed: " + message)


require("var createdAt: String?" in FEED,
        "feed items must decode their creation time")
require("struct WorksView: View" in MISC,
        "works profile view must remain in place")
require("private let cols = Array(" in MISC
        and "count: 2" in MISC
        and "private var heroWork: FeedItem?" in MISC
        and "private func heroWorkCard(" in MISC
        and 'Text(Tr("更多作品"))' in MISC
        and ".aspectRatio(3.0 / 4.0" in MISC,
        "works must use a featured work plus an adaptive two-column grid")
require("private var profileCover: String" in MISC
        and "private var coverBanner: some View" in MISC,
        "works profile must have the Douyin-style cover and overlapping avatar")
require("RoundedRectangle(cornerRadius: 28, style: .continuous)" in MISC
        and ".padding(.top, 6)" in MISC
        and ".safeAreaInset(edge: .bottom, spacing: 0)" in MISC
        and "worksCanvas.ignoresSafeArea(edges: .bottom)" in MISC
    and ".frame(height: 236)" in MISC
        and "private var topBar" not in MISC
        and ".swipeBack { dismiss() }" in MISC,
        "works content must keep rounded corners while its tabs sit inside "
        "the bottom safe area")
require(
    "lineWidth: 0.75" in MISC
    and "Color(hex: 0x9A6BFF)" in MISC
    and 'Image(systemName: "plus")' in MISC
    and ".offset(x: 2, y: 2)" in MISC
    and "@State private var showPublisher = false" in MISC
    and "ChannelsView(openPublisherOnAppear: true)" in MISC,
    "the works avatar must have a fine ring and an attached purple add button",
)
require(
    "private var worksCanvas: Color" in MISC
    and "scheme == .dark ? Color(hex: 0x151517) : C.pageBg" in MISC
    and ".background(worksCanvas.ignoresSafeArea())" in MISC
    and ".background(worksCanvas)" in MISC,
    "the works page lower canvas must use the requested 151517 dark surface",
)
require(
    "profileIntroSection" in MISC
    and 'Tr("点击添加个人介绍")' in MISC
    and ".lineLimit(2)" in MISC
    and "minHeight: 36" in MISC
    and "profileIntroSection\n\n            socialMetricsBar" in MISC,
    "the works profile must reserve a Douyin-style personal intro above "
    "the social metrics",
)
require(
    'Text(Tr("编辑主页"))' in MISC
    and "@State private var showProfileEdit = false" in MISC
    and "ProfileEditView()" in MISC
    and "showProfileEdit = true" in MISC
    and ".background(C.fieldBg, in: Capsule())" in MISC
    and ".padding(.top, 8)" in MISC
    and ".layoutPriority(2)" in MISC
    and ".padding(.top, -50)" in MISC,
    "the works identity row must expose a compact system edit-profile action",
)
require(
    "private var editTopBar" in EDIT
    and "private var editHero" in EDIT
    and "private var editPrimaryCard" in EDIT
    and "private var editDetailsCard" in EDIT
    and "private var editContactCard" in EDIT
    and "TextField(\n                        Tr(\"介绍一下自己\")" in EDIT
    and ".toolbar(.hidden, for: .navigationBar)" in EDIT,
    "edit profile must use the Douyin-style fixed save bar, cover/avatar "
    "hero, and grouped information hierarchy",
)
require("@State private var showCoverPicker" in MISC
        and "PhotosPicker(limit: 1)" in MISC
        and 'updateMeChecked(["momentCover": url])' in MISC
        and 'Tr("更换背景")' in MISC,
        "works cover must be replaceable from the page and persist through momentCover")
require("let entries: [(String, Int)]" in MISC
        and "pinnedViews: [.sectionHeaders]" not in MISC
        and ".safeAreaInset(edge: .bottom, spacing: 0) {\n            tabs" in MISC
        and "metric(entry.1)" in MISC
        and "@Namespace private var worksTabsNS" in MISC
        and "matchedGeometryEffect(" in MISC
        and "id: \"works-tab-indicator\"" in MISC
        and ".monospacedDigit()" in MISC
        and "weight: tab == i ? .semibold : .regular" in MISC,
        "works, likes and private tabs must use the system-style measured "
        "segmented hierarchy")
require("isPrivate($0)" in MISC and "tag.contains(\"draft\")" in MISC,
        "private and draft works must not leak into the public works tab")
require("mineFromAll" in MISC and "$0.author?.id == myId" in MISC,
        "the works page must recover the signed-in user's posts from the feed")
require("errorState" in MISC and "loadError" in MISC,
        "failed works requests must show a retry state instead of a blank page")
require(
    all(f'Tr("{label}")' in MISC for label in ["作品", "获赞", "互关", "关注", "粉丝"])
    and "private var socialMetricsBar" in MISC
    and "metric(social?.works ?? works.count)" in MISC
    and "metric(social?.mutual ?? 0)" in MISC
    and "metric(social?.followers ?? 0)" in MISC
    and ".monospacedDigit()" in MISC
    and "frame(width: 0.5, height: 24)" in MISC
    and "API.shared.feedSocial(" in MISC,
    "works profile must show a measured works, likes, mutual, following and follower bar",
)
require(
    "FeedWorkThumbnail(item: w)" in MISC
    and "MediaTool.firstFrame(url)" in MISC
    and "ImageStore.shared.put(cacheKey, image)" in MISC,
    "works without a generated cover must show and cache the video's first frame",
)
require(".navigationBarTitleDisplayMode(.large)" in ME
        and ".listStyle(.insetGrouped)" in ME,
        "works profile header typography must stay aligned with the native profile page")
require('if item.action == "favorites" { return Tr("备忘录") }' in ME,
        "the Me page entry must be labelled Notes, not Favorites")
require('.navigationTitle(Tr("备忘录"))' in MISC
        and '.confirmationDialog(Tr("添加备忘录")' in MISC,
        "the Notes destination must not fall back to the Favorites title")
require(
    ".swipeActions(edge: .leading, allowsFullSwipe: false)" in MISC
    and ".swipeActions(edge: .trailing, allowsFullSwipe: true)" in MISC
    and ".tint(C.green)" in MISC
    and 'Label(Tr("删除"), systemImage: "trash.fill")' in MISC,
    "Notes rows must use Apple Notes gestures: swipe right to pin and swipe left to delete",
)
print("works-douyin: passed")
