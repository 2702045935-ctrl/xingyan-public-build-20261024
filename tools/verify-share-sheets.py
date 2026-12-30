#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SHARE = (ROOT / "Sources" / "ShareSheet.swift").read_text(encoding="utf-8")
VIDEO = (
    ROOT / "Modules" / "VideoFeature" / "VideoShareSheet.swift"
).read_text(encoding="utf-8")
MALL = (ROOT / "Sources" / "MallDeep.swift").read_text(encoding="utf-8")
ACTIONS = (ROOT / "Sources" / "MessageActions.swift").read_text(
    encoding="utf-8"
)
CARD = (ROOT / "Sources" / "CardShareView.swift").read_text(encoding="utf-8")
MUSIC = (
    ROOT / "Modules" / "MusicFeature" / "MusicShare.swift"
).read_text(encoding="utf-8")
MUSIC_SUPPORT = (
    ROOT / "Modules" / "MusicFeature" / "MusicFeatureSupport.swift"
).read_text(encoding="utf-8")
MUSIC_HOST = (ROOT / "Sources" / "MusicFeatureHost.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("share sheet verification failed: " + message)


require(
    "struct ShareSheet: UIViewControllerRepresentable" not in SHARE
    and "struct ShareSheet: View" in SHARE,
    "the shared outbound surface must be the app-owned sheet, not a raw activity controller",
)
for token in ("分享到", "ShareTopBar", "ShareSectionHeader", "ShareActionRow",
              "SharePreviewCard", "更多", "取消"):
    require(token in SHARE, f"shared create-group hierarchy is missing {token}")
require(
    "private var shareRows" in SHARE
    and "private var quickRows" in SHARE
    and "ShareActionRow(" in SHARE
    and 'ShareTopBar(title: "分享到")' in SHARE
    and 'ShareSectionHeader(title: "分享")' in SHARE
    and 'ShareSectionHeader(title: "其他")' in SHARE
    and "static func chrome(_ scheme: ColorScheme) -> Color" in SHARE
    and "ShareSheetTheme.rule" in SHARE
    and "LazyVGrid(" not in SHARE
    and 'title: "发送给朋友"' in SHARE
    and "GroupInviteVisual.accent" in SHARE
    and "Color(hex: 0xFF2442)" not in SHARE
    and "Color(hex: 0xF2B43A)" not in SHARE,
    "the primary share sheet must use the create-group quiet grouped-row "
    "hierarchy instead of a saturated icon grid",
)
require(
    "struct SystemShareSheet: UIViewControllerRepresentable" in SHARE
    and "UIActivityViewController(activityItems: items" in SHARE
    and "presentSystemShare()" in SHARE,
    "system apps must remain available through the explicit More action",
)
require(
    "SharePreviewCard" in VIDEO
    and "VideoShareTopBar(" in VIDEO
    and "VideoShareSectionHeader(" in VIDEO
    and "VideoShareActionRow(" in VIDEO
    and "private struct VideoShareActionRow: View" in VIDEO
    and "LazyVGrid(" not in VIDEO
    and "ShareActionTile(" not in VIDEO
    and 'title: "转发给朋友"' in VIDEO
    and "VideoShareRecipientRail" not in VIDEO,
    "video external sharing must use the same quiet grouped-row hierarchy "
    "as the create-group page",
)
require(
    "SharePreviewCard" in MALL
    and "ShareTopBar(" in MALL
    and "ShareSectionHeader(" in MALL
    and "ShareActionRow(" in MALL
    and "LazyVGrid(" not in MALL[
        MALL.index("struct DDShareSheet"):
        MALL.index("struct DDOrderDetailView")
    ]
    and "SystemShareSheet(items:" in MALL,
    "mall product sharing must use the shared create-group row hierarchy",
)
require(
    "private var cardTopBar" in CARD
    and "private var cardSearch" in CARD
    and "private var selectedStrip" in CARD
    and "SelectionCheck(" in CARD
    and "ShareActionGroup {" in CARD
    and "NativeMediaGlassSurface(" in CARD
    and "CheckmarkVisual.blue" in CARD
    and 'Text(Tr("取消"))' in CARD
    and "Text(picked.isEmpty" in CARD
    and '? Tr("发送")' in CARD
    and "private var pageChrome: Color { C.chrome }" in CARD
    and "private var searchFill: Color { C.fieldBg }" in CARD
    and "private var pageRule: Color { C.hairline }" in CARD
    and 'NavBar(title: Tr("发送名片")' not in CARD,
    "contact-card sharing must use the group-invite list language",
)
require(
    "struct ForwardPickerView: View" in ACTIONS
    and "private var pickerTopBar" in ACTIONS
    and "private var pickerSearch" in ACTIONS
    and "private var selectedChatsStrip" in ACTIONS
    and "SelectionCheck(" in ACTIONS
    and "NativeMediaGlassSurface(" in ACTIONS
    and "shareGroupedSurface()" in ACTIONS
    and "CheckmarkVisual.blue" in ACTIONS
    and "private func chatRow(" in ACTIONS
    and "private func sendSelected()" in ACTIONS
    and "withTaskGroup(of: (Int, Int).self)" in ACTIONS
    and 'Text(Tr("取消"))' in ACTIONS
    and "Text(picked.isEmpty" in ACTIONS
    and '? Tr("发送")' in ACTIONS
    and "private var pageChrome: Color { C.chrome }" in ACTIONS
    and "private var searchFill: Color { C.fieldBg }" in ACTIONS
    and "private var pageRule: Color { C.hairline }" in ACTIONS
    and ".frame(height: 62)" in ACTIONS
    and "@State private var picked: Set<String> = []" in ACTIONS,
    "the shared forward picker must use a real multi-select group-invite hierarchy",
)
require(
    'MusicForwardItem(kind: "music", content: musicCardJSON)' in MUSIC
    and "MusicForwardSheet(items:" in MUSIC
    and "public struct MusicForwardSheet: View" in MUSIC_SUPPORT
    and "func makeMusicForwardPicker(" in MUSIC_SUPPORT
    and "host.makeMusicForwardPicker(" in MUSIC_SUPPORT
    and "func makeMusicForwardPicker(" in MUSIC_HOST
    and "ForwardPickerView(items: payload, onSent: onComplete)" in MUSIC_HOST
    and "音乐卡已准备好，可转发到聊天" not in MUSIC_SUPPORT
    and "struct ForwardPickerView: View" not in MUSIC_SUPPORT,
    "music sharing must route through the host's real multi-select conversation picker",
)
FORWARD = VIDEO.split(
    "public struct VideoForwardPicker: View",
    1,
)[1].split(
    "private struct VideoForwardSelectionMark",
    1,
)[0]
require(
    "@State private var picked: Set<String> = []" in FORWARD
    and "private var selectedStrip: some View" in FORWARD
    and "private func forwardContactRow(" in FORWARD
    and "VideoForwardSelectionMark(" in FORWARD
    and "private func sendSelected()" in FORWARD
    and "withTaskGroup(of: (Int, Int).self)" in FORWARD
    and 'Tr("选择朋友")' in FORWARD
    and 'kind: "video"' in FORWARD
    and "private var pageChrome: Color { C.chrome }" in FORWARD
    and "private var searchFill: Color { C.fieldBg }" in FORWARD
    and "private var pageRule: Color { C.hairline }" in FORWARD
    and "videoForwardGroupedSurface()" in VIDEO
    and "VideoForwardGlassBar()" in FORWARD
    and "Color(uiColor: .systemBlue)" in FORWARD
    and "VideoShareRecipientRail" not in VIDEO
    and "轻触好友即可发送" not in FORWARD
    and "StarForwardHero(" not in FORWARD
    and "NativeMediaGlassSurface" not in FORWARD,
    "video forwarding must use real multi-select contacts and the group-invite visual language",
)
require(
    "struct ShareActionGroup<Content: View>: View" in SHARE
    and "func shareGroupedSurface()" in SHARE
    and "NativeMediaGlassSurface(" in SHARE
    and "ShareActionGroup {" in SHARE
    and "ShareActionGroup {" in VIDEO
    and "ShareActionGroup {" in MALL
    and "VideoShareActionGroup {" in VIDEO
    and "showsDivider: Bool = true" in SHARE
    and "showsDivider" in VIDEO,
    "every share surface must use the Apple glass top bar, grouped inset "
    "action cards, clean internal dividers and one shared press language",
)
require(
    "return readableShareText(text)" in SHARE
    and 'fetchedLinkTitle ?? Tr("网页内容")' in SHARE
    and "private func loadLinkMetadata() async" in SHARE
    and "og:title" in SHARE
    and "private func linkTitle(from html: String) -> String?" in SHARE
    and "URLSession.shared.data(for: request)" in SHARE
    and 'raw.lowercased().hasPrefix("http")' in SHARE,
    "share previews must load page metadata and never expose a raw URL as the title",
)
require(
    "static func pageBackdrop(_ scheme: ColorScheme) -> some View" in SHARE
    and "ShareSheetTheme.pageBackdrop(scheme)" in SHARE
    and "ShareSheetTheme.pageBackdrop(scheme)" in VIDEO
    and "ShareSheetTheme.pageBackdrop(scheme)" in MALL
    and "presentationDragIndicator(.hidden)" in SHARE
    and "presentationDetents([.fraction(0.64), .large])" in SHARE
    and "struct ShareGlassPressStyle: ButtonStyle" in SHARE
    and "xPressFeedback(" in SHARE,
    "every share sheet must use the same quiet canvas, press feedback and compact detent",
)
require(
    ".ddLight()" not in MALL[
        MALL.index("struct DDShareSheet"):
        MALL.index("struct DDOrderDetailView")
    ],
    "the mall share sheet must support the app's dark appearance",
)

print("share-sheets: passed")
