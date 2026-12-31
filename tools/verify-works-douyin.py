#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MISC = (ROOT / "Sources" / "MiscPages.swift").read_text(encoding="utf-8")
EDIT = (ROOT / "Sources" / "ProfileEditNew.swift").read_text(encoding="utf-8")
FEED = (ROOT / "Modules" / "VideoFeature" / "FeedView.swift").read_text(
    encoding="utf-8"
)
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("works page verification failed: " + message)


require("var createdAt: String?" in FEED,
        "feed items must decode their creation time")
require("struct WorksView: View" in MISC,
        "works profile view must remain in place")
require("private let cols = Array(" in MISC
        and "count: 3" in MISC
        and "Metrics.gridSpacing" in MISC
        and "Metrics.tileAspectRatio" in MISC
        and "private var heroWork: FeedItem?" not in MISC
        and "private func heroWorkCard(" not in MISC
        and "ForEach(visibleWorks)" in MISC,
        "works must use one uniform three-column cover grid")
require("static let coverHeight: CGFloat = 252" in MISC
        and "static let avatarSize: CGFloat = 84" in MISC
        and "static let avatarOverlap: CGFloat = 54" in MISC
        and "static let tabHeight: CGFloat = 48" in MISC
        and "static let gridSpacing: CGFloat = 8" in MISC
        and "static let gridInset: CGFloat = 12" in MISC
        and "static let tileCornerRadius: CGFloat = 14" in MISC,
        "works hierarchy must use fixed iOS 27 card metrics")
require("private var profileCover: String" in MISC
        and "private var coverBanner: some View" in MISC,
        "works profile must have the Douyin-style cover and overlapping avatar")
require(".frame(height: Metrics.coverHeight)" in MISC
        and ".padding(.top, -Metrics.avatarOverlap)" in MISC
        and "Image(systemName: \"chevron.left\")" in MISC
        and ".frame(width: 44, height: 44)" in MISC
        and "bottomLeadingRadius: 30" in MISC
        and "bottomTrailingRadius: 30" in MISC
        and "Text(\n"
            "                isManagingWorks" in MISC
        and "private var topBar" not in MISC
        and ".swipeBack { dismiss() }" in MISC,
        "works profile must keep a full-bleed rounded hero and one centered "
        "Liquid Glass title control")
require(
    "lineWidth: 1" in MISC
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
    and "profileIntroSection" in MISC
    and "socialMetricsBar" in MISC
    and "cornerRadius: 28" in MISC
    and "veilStrength: 0.20" in MISC,
    "the personal intro must sit inside one floating Apple identity glass card "
    "above a separate measured social metrics surface",
)
require(
    'Text(Tr("编辑主页"))' in MISC
    and "@State private var showProfileEdit = false" in MISC
    and "ProfileEditView()" in MISC
    and "showProfileEdit = true" in MISC
    and "NativeMediaGlassSurface(" in MISC
    and "Capsule(style: .continuous)" in MISC
    and ".padding(.top, 8)" in MISC
    and ".layoutPriority(2)" in MISC
    and ".padding(.top, -Metrics.avatarOverlap)" in MISC,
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
        and 'updateMeChecked(["worksCover": url])' in MISC
        and 'applyMyProfileFields(["worksCover": url])' in MISC
        and "works.first(where:" not in MISC
        and "return app.me?.avatarPath" not in MISC
        and 'let recentWorksCover = localProfileOverrides["worksCover"]' in APP
        and "merged.worksCover = recentWorksCover?.value" in APP
        and 'Tr("更换背景")' in MISC,
        "works cover must persist independently without a work or avatar fallback")
require("let entries: [(String, Int, String)]" in MISC
        and "pinnedViews: [.sectionHeaders]" not in MISC
        and ".safeAreaInset(edge: .bottom, spacing: 0) {\n            tabs" in MISC
        and ".padding(.bottom, max(8, L.safeBottom + 6))" in MISC
        and "metric(entry.1)" in MISC
        and "@Namespace private var worksTabsNS" in MISC
        and "matchedGeometryEffect(" in MISC
        and "id: \"works-tab-indicator\"" in MISC
        and ".monospacedDigit()" in MISC
        and "weight: tab == i ? .semibold : .medium" in MISC
        and "cornerRadius: 28" in MISC,
        "works, likes and private tabs must use one floating Liquid Glass "
        "capsule with icon, count, measured selection and sprung travel")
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
    and "ForEach(Array(items.enumerated()), id: \\.offset) { _, item in" in MISC
    and "API.shared.feedSocial(" in MISC,
    "works profile must show a measured five-column social bar in a floating glass card",
)
require(
    "FeedWorkThumbnail(item: w)" in MISC
    and "MediaTool.firstFrame(" in MISC
    and "let maximumSize = CGSize(width: 420, height: 560)" in MISC
    and 'RemoteImage(path: cover, mode: .fill, maxSide: 420)' in MISC
    and '"feed-thumb-v2:" + item.id' in MISC
    and "ImageStore.shared.put(cacheKey, image)" in MISC,
    "works covers must decode and cache bounded thumbnails for smooth scrolling",
)
require("private var mePageHeader" in ME
        and "systemTextFont(34, .bold, relativeTo: .largeTitle)" in ME
        and "private func meGroupCard" in ME,
        "works profile header typography must stay aligned with the iOS 27 "
        "iMessage account page")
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
