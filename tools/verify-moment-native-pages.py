#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
COMMENTS = (ROOT / "Sources" / "MomentCommentsSheet.swift").read_text(encoding="utf-8")
LIKES = (ROOT / "Sources" / "MomentLikesViews.swift").read_text(encoding="utf-8")
NOTICES = (ROOT / "Sources" / "MomentNoticesView.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment native pages verification failed: " + message)


group_start = DISCOVER.index("struct MomentGroupPage: View")
group = DISCOVER[group_start:DISCOVER.index("struct CoverAdjustSheet: View", group_start)]
require(
    "NativeMomentFeed(" in group
    and "ScrollView {" not in group
    and "LazyVStack" not in group
    and "MomentRow(" not in group,
    "the moment group page must use the native feed with no SwiftUI list fallback",
)
require(
    "struct ColorBall" not in DISCOVER
    and "if pulling {" in DISCOVER
    and "ProgressView()" in DISCOVER
    and "ForEach(0..<5, id: \\.self)" in DISCOVER
    and "Capsule(style: .continuous)" in DISCOVER
    and "pullY / 72" in DISCOVER
    and 'Text(pulling\n                     ? Tr("正在回到现在")' in DISCOVER,
    "Moments pull interaction must use the restrained return-to-now indicator "
    "instead of a colored ball",
)
require(
    "struct MomentRow" not in DISCOVER
    and "struct MomentImageGrid" not in DISCOVER
    and "struct MomentSingleImage" not in DISCOVER,
    "legacy SwiftUI moment row and media grids must be removed",
)
require(
    "ScrollViewReader { proxy in" in COMMENTS
    and "LazyVStack(spacing: 0)" in COMMENTS
    and "comment-bottom-anchor" in COMMENTS
    and "lastCommentCount" in COMMENTS
    and "reduceMotion" in COMMENTS
    and "NativeStaticList(" not in COMMENTS
    and "MomentCommentNativeItem" not in COMMENTS
    and "commentListController" not in COMMENTS
    and "Color.dyn(0xFFFFFF, 0x191919)" in COMMENTS
    and ".background(sheetSurface)" in COMMENTS,
    "moment comments must render only the visible viewport with LazyVStack "
    "instead of synchronously premeasuring every comment row on main thread",
)
context_block = COMMENTS[
    COMMENTS.index("private var commentContextStrip"):
    COMMENTS.index("private var frostedBackground", COMMENTS.index("private var commentContextStrip"))
]
row_block = COMMENTS[
    COMMENTS.index("private func commentRow"):
    COMMENTS.index("private func commentLikeAction", COMMENTS.index("private func commentRow"))
]
composer_block = COMMENTS[
    COMMENTS.index("private var composer"):
    COMMENTS.index("private func send()", COMMENTS.index("private var composer"))
]
require(
    "HStack(alignment: .center, spacing: 10)" in context_block
    and "lineLimit(1)" in context_block
    and "commentLikeAction(item)" in row_block
    and "HStack(spacing: 10) {" in row_block
    and ".onTapGesture { beginReply(item) }" not in row_block
    and "in Capsule(style: .continuous)" not in row_block
    and 'TextField(Tr("说点什么…"), text: $text)' in composer_block
    and "Capsule(style: .continuous).fill(" in composer_block
    and "GlassBackground(" not in composer_block[
        composer_block.index("TextField(Tr(\"说点什么…\")"):
        composer_block.index("Button(action: send)")
    ],
    "the comments drawer must stay quiet and shallow: one compact context "
    "row, one inline metadata/action line and one input capsule",
)
require(
    "NativeStaticList(" in LIKES
    and "MomentLikeNativeItem" in LIKES
    and ".frame(width: 43, height: 43)" in LIKES
    and ".padding(.leading, 22)" in LIKES
    and ".padding(.trailing, 20)" in LIKES
    and "ScrollView {" not in LIKES
    and "LazyVStack" not in LIKES,
    "moment likes must use the measured 43pt avatar and 22/20pt native row hierarchy",
)
require(
    "NativeStaticList(" in NOTICES
    and "MomentNoticeNativeItem" in NOTICES
    and ".frame(width: 43, height: 43)" in NOTICES
    and ".padding(.leading, 22)" in NOTICES
    and ".padding(.trailing, 20)" in NOTICES
    and ".padding(.leading, 76)" in NOTICES
    and "ScrollView {" not in NOTICES
    and "LazyVStack" not in NOTICES,
    "moment notices must use the measured avatar, content column and native list",
)
require(
    "var allowsMore = true" in ROW
    and "let canManage = isMine && actions.allowsMore" in ROW
    and "moreButton.isHidden = !canManage" in ROW
    and "moreButton.isUserInteractionEnabled = canManage" in ROW
    and "private var isPublicMomentFeed: Bool" in DISCOVER
    and "allowsMore: !isPublicMomentFeed" in DISCOVER,
    "the public moments feed must not render per-post three-dot menus, "
    "while personal and group management surfaces retain them",
)
require(
    "python3 tools/verify-moment-native-pages.py" in WORKFLOW,
    "native moment subpage regression must run in the iOS gate",
)

print("moment-native-pages: passed")
