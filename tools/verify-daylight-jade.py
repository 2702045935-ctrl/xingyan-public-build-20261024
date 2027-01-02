#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
NAV = (ROOT / "Sources" / "NavGlass.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
TAB = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
MISC = (ROOT / "Sources" / "MiscPages.swift").read_text(encoding="utf-8")
SEARCH = (ROOT / "Sources" / "SearchPage.swift").read_text(encoding="utf-8")
MALL = (ROOT / "Sources" / "MallNative.swift").read_text(encoding="utf-8")
SHARE = (ROOT / "Sources" / "ShareSheet.swift").read_text(encoding="utf-8")
SIDEBAR = (ROOT / "Sources" / "AccountSidebarView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("daylight-jade verification failed: " + message)


for token in (
    'UIConfig.fixedDark("pageBg", 0xF8F8FA, 0x191919)',
    'UIConfig.fixedDark("cardBg", 0xFFFFFF, 0x1C1C1E)',
    'UIConfig.fixedDark("chatsRowBg", 0xFFFFFF, 0x191919)',
    'UIConfig.fixedDark("previewColor", 0x62666D, 0xAEAEB2)',
    'UIConfig.fixedDark("timeColor", 0x888C93, 0x8E8E93)',
    'UIConfig.fixedDark("lineColor", 0xE2E2E7, 0x2C2C2E)',
):
    require(token in CORE, "missing shared Apple Messages dark token: " + token)

require(
    "chatsIsDark\n            ? Color(hex: 0x101012)\n"
        "            : Color(uiColor: .systemGroupedBackground)" in CHATS
    and "NativeScrollEdgeElementBridge(" not in CHATS
    and "showsNativeTopEdgeEffect" not in CHATS
    and "NativeTopBlurMask(" in CHATS
    and "private var chatsHeaderBackdrop: some View" in CHATS
    and "private var chatsSearchFill: Color {\n        chatsIsDark\n            ? Color(hex: 0x101012)\n"
        "            : Color(uiColor: .secondarySystemBackground)"
    in CHATS
    and "? UIColor(hex: isDark ? 0x42D98B : 0x1F8F5F)" in CHATS
    and "isDark ? UIColor(hex: 0x9C9CA1) : .secondaryLabel" in CHATS
    and "let timeColor = isDark\n"
        "            ? UIColor(hex: 0x4D4D50)\n"
        "            : .secondaryLabel" in CHATS,
    "conversation surfaces must keep the deeper #101012 hierarchy and the "
    "restrained ballpoint-pen light preview with the existing time hierarchy",
)
require(
    "static var titleFont: UIFont" in ROW
    and "font(titleFontSize, weight: .regular, textStyle: .headline)" in ROW
    and "font(titleFontSize, weight: .semibold, textStyle: .headline)" in ROW
    and "textStyle: .headline" in ROW,
    "conversation title must use the WhatsApp regular/semibold optical "
    "rhythm",
)
require(
    "glassEffect(" not in NAV
    and NAV.count("UIBlurEffect(") == 5
    and NAV.count("UIGlassEffect(") == 1
    and "if liquid, #available(iOS 26.0, *)" in NAV
    and "struct NativeComposerFrostedMaterial" in NAV
    and "struct NativeTopBlurMask" in NAV
    and ".systemUltraThinMaterialDark" in NAV
    and "NativeMediaGlassSurface(\n            shape: shape,\n            interactive: interactive"
    in NAV,
    "custom glass must be removed while native masks, composer frost and media glass remain",
)
require(
    "NativeGlassHeaderMaterial(forcedDark: lightInk)" not in CHAT
    and "private var messagesChatHeader: some View" in CHAT
    and "ChatHeaderGlassGroup" not in CHAT
    and "NativeMediaGlassSurface(" in CHAT
    and "clear: true" in CHAT
    and "showsEdge: true" in CHAT
    and "NativeComposerFrostedMaterial()" not in CHAT
    and "ChatFrostedEdgeMask" not in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "ChatFrostedEdgeMask(edge: .bottom, base: chatBottomMaskBase)" not in CHAT
    and "Color.white.opacity(effectiveDark ? 0.055 : 0.13)" not in CHAT
    and "Color.black.opacity(effectiveDark ? 0.10 : 0.018)" not in CHAT,
    "the transparent Messages header and single glass input capsule must "
    "keep the shared native material without restoring the retired capsules",
)
require(
    "Color.dyn(0x74787F, 0x8E8E93)" in TAB
    and "static var selectedInk: Color { Color.dyn(0x000000, 0x0A84FF) }" in TAB
    and "static let jadeHighlight = Color.dyn(0x0A8F6A, 0x42D49D)"
    in (ROOT / "Sources" / "OrbitTheme.swift").read_text(encoding="utf-8"),
    "tab icons must share the neutral Apple hierarchy and jade accent",
)
require(
    "Color(uiColor: .secondarySystemGroupedBackground)" in CONTACTS
    and "private var sheetBg: Color { C.cardBg }" in CONTACTS
    and "private var pageChrome: Color { C.pageBg }" in PROFILE
    and ".background(C.pageBg)" in MISC
    and "private var xhsCanvas: Color {\n        contactsOnly ? Color.dyn(0xF2F2F7, 0x151517) : C.pageBg" in SEARCH
    and "static let page     = C.pageBg" in MALL
    and "static let card     = C.cardBg" in MALL
    and "static func page(_ scheme: ColorScheme) -> Color {\n        C.pageBg"
    in SHARE,
    "contacts, settings, world, search, mall and share must share the same surface system",
)
require(
    "private struct AccountSidebarFlowLight" not in SIDEBAR
    and "NativeMediaGlassSurface(" not in SIDEBAR
    and "NativeFrostedHeaderMaterial(chrome: false)" in SIDEBAR
    and "if scheme == .dark {\n                    Color.black" not in SIDEBAR
    and "panelColorGlow" not in SIDEBAR
    and SIDEBAR.count("ScrollView(showsIndicators: false)") >= 2
    and "private var recentActivityGroup: some View" in SIDEBAR
    and "private func actionGroup<Content: View>" in SIDEBAR,
    "the sidebar must use one native frosted material and stable grouped "
    "sections in both appearances",
)
require(
    "Color.clear\n                        .frame(height: L.safeTop + chatsHeaderH + chatsSearchH)"
    not in CHATS
    and "Color.clear\n                        .frame(height: L.safeTop + chatsHeaderH)"
    in CHATS
    and "private var chatsExpandedSearchBar: some View" in CHATS
    and "private var chatsPinnedSearchOverlay: some View" in CHATS
    and "chatsPinnedSearchOverlay" in CHATS
    and "chatSearchPinned" in CHATS
    and "id: \"search\",\n                kind: .search" in CHATS
    and "chatsSearchBar\n                    if chatFilterVisible" not in CHATS
    and "chatTopHeader\n                        .background" in CHATS,
    "the compact search must stay in the list at rest and promote to the "
    "expanded bar below the mask only while scrolling",
)
require(
    "python3 tools/verify-daylight-jade.py" in WORKFLOW,
    "the visual system regression must run in the iOS gate",
)

print("daylight-jade: passed")
