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
    'UIConfig.fixedDark("pageBg", 0xF2F4F1, 0x000000)',
    'UIConfig.fixedDark("cardBg", 0xFAFBF9, 0x1C1C1E)',
    'UIConfig.fixedDark("chatsRowBg", 0xFAFBF9, 0x000000)',
    'UIConfig.fixedDark("previewColor", 0x626B66, 0xAEAEB2)',
    'UIConfig.fixedDark("timeColor", 0x858D88, 0x8E8E93)',
    'UIConfig.fixedDark("lineColor", 0xDDE2DD, 0x2C2C2E)',
):
    require(token in CORE, "missing shared Apple Messages dark token: " + token)

require(
    "chatsIsDark\n            ? C.pageBg" in CHATS
    and "chatsTopFill.opacity(0.90)" in CHATS
    and "chatTopScrolled > 0 ? 0.90 : 0" in CHATS
    and "private var chatsHeaderBackdrop: some View" in CHATS
    and "chatsIsDark\n            ? C.chatRowBg" in CHATS
    and "Color(uiColor: .systemGroupedBackground)" in CHATS
    and "Color(uiColor: .secondarySystemGroupedBackground)" in CHATS
    and "let previewColor = isDark ? UIColor(hex: 0x9C9CA1) : .secondaryLabel" in CHATS
    and "let timeColor = isDark ? UIColor(hex: 0x85858A) : .tertiaryLabel" in CHATS,
    "conversation surfaces must share the Apple Messages dark hierarchy",
)
require(
    "NativeChatRowMetrics.font(16.5, weight: .medium, textStyle: .headline)" in ROW
    and "titleRow.transform = CGAffineTransform(translationX: 0, y: -1)" in ROW,
    "conversation title must use the shared Apple nickname optical rhythm",
)
require(
    "glassEffect(" not in NAV
    and NAV.count("UIBlurEffect(") == 3
    and NAV.count("UIGlassEffect(") == 1
    and "struct NativeComposerFrostedMaterial" in NAV
    and ".systemUltraThinMaterialDark" in NAV
    and "NativeMediaGlassSurface(shape: shape, interactive: interactive)" in NAV,
    "custom glass must be removed while native masks, composer frost and media glass remain",
)
require(
    "NativeGlassHeaderMaterial(forcedDark: lightInk)" not in CHAT
    and "private struct ChatHeaderGlassGroup" in CHAT
    and "capsule.fill(Color(uiColor: .tertiarySystemFill))" in CHAT
    and "capsule.stroke(C.hairline.opacity(0.72)" in CHAT
    and "NativeTopGlassMask(active: true" in CHAT
    and "base: chatTopMaskBase" in CHAT
    and "messagesStyle: true" in CHAT
    and "NativeComposerFrostedMaterial()" in NAV
    and "ChatFrostedEdgeMask" not in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "ChatFrostedEdgeMask(edge: .bottom, base: chatBottomMaskBase)" not in CHAT
    and "Color.white.opacity(effectiveDark ? 0.055 : 0.13)" not in CHAT
    and "Color.black.opacity(effectiveDark ? 0.10 : 0.018)" not in CHAT,
    "restored chat chrome must use Messages-style native material",
)
require(
    "Color.dyn(0x757D78, 0x8E8E93)" in TAB
    and "Color.dyn(0x117A58, 0x42C693)" in TAB,
    "tab icons must share the neutral Apple hierarchy and jade accent",
)
require(
    "Color(uiColor: .systemGroupedBackground)" in CONTACTS
    and "Color(uiColor: .secondarySystemGroupedBackground)" in CONTACTS
    and "private var sheetBg: Color { C.cardBg }" in CONTACTS
    and "private var pageChrome: Color { C.pageBg }" in PROFILE
    and ".background(C.pageBg)" in MISC
    and "private var xhsCanvas: Color {\n        C.pageBg" in SEARCH
    and "static let page     = C.pageBg" in MALL
    and "static let card     = C.cardBg" in MALL
    and "static func page(_ scheme: ColorScheme) -> Color {\n        C.pageBg"
    in SHARE,
    "contacts, settings, world, search, mall and share must share the same surface system",
)
require(
    "private struct AccountSidebarFlowLight" not in SIDEBAR
    and "NativeMediaGlassSurface(" not in SIDEBAR
    and "if scheme == .dark {\n                Color.black" in SIDEBAR
    and "NativeGlassHeaderMaterial(forcedDark: false)" in SIDEBAR
    and "Rectangle().fill(panelColorGlow)" in SIDEBAR,
    "dark sidebar must stay pure black and light must keep native material",
)
require(
    "Color.clear\n                        .frame(height: L.safeTop + chatsHeaderH + chatsSearchH)"
    in CHATS
    and "id: \"search\",\n                kind: .search" in CHATS
    and "chatsSearchBar\n                    if chatFilterVisible" not in CHATS
    and "chatTopHeader\n                        .background" in CHATS,
    "search must stay in the list so it enters the mask only while scrolling",
)
require(
    "python3 tools/verify-daylight-jade.py" in WORKFLOW,
    "the visual system regression must run in the iOS gate",
)

print("daylight-jade: passed")
