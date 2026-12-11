#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
TAB = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
APPEARANCE = TAB[
    TAB.index("private func applyColors"):
    TAB.index("private func refresh", TAB.index("private func applyColors"))
]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
NAV = (ROOT / "Sources" / "NavGlass.swift").read_text(encoding="utf-8")
MAIN_TAB = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
MOMENT_ROW = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("dark neutral palette verification failed: " + message)


require(ROW.count("private static func previewTokenColor") == 1
        and ROW.count("private static func previewKindColor") == 1
        and "previewTokenColor(token," in ROW
        and "previewKindColor(kind," in ROW,
        "message-type preview tokens must stay neutral in both light and dark chat lists")
require("unreadLabel.backgroundColor = .clear" in ROW
        and "ChatNotificationVisual.ui.cgColor" in ROW
        and "unreadLabel.backgroundColor = UIColor.systemBlue" not in ROW,
        "unread counts must use one branded pink notification language")
for key, light, dark in (
    ("pageBg", "0xF2F2F7", "0x191919"),
    ("navBg", "0xF5F6F4", "0x191919"),
    ("tabBg", "0xF5F6F4", "0x151517"),
    ("chatRowBg", "0xFFFFFF", "0x191919"),
    ("chatsTopBg", "0xF4F6F3", "0x191919"),
    ("chatsPageBg", "0xF2F4F1", "0x191919"),
    ("chatsRowBg", "0xFAFBF9", "0x191919"),
    ("contactsBg", "0xF2F4F1", "0x191919"),
    ("discoverBg", "0xF2F4F1", "0x191919"),
    ("momentsBg", "0xF2F4F1", "0x151517"),
):
    require(
        f'UIConfig.fixedDark("{key}", {light}, {dark})' in CORE,
        f"{key} must share the #191919 dark application canvas",
    )
require(
    "private var fallback: some View {\n        Rectangle()\n            .fill(C.navBg)"
    in NAV,
    "the dark native chrome fallback must use the app-wide navigation canvas",
)
require(
    'UIConfig.fixedDark("lineColor", 0xDDE2DD, 0x2C2C2E)' in CORE
    and 'UIConfig.fixedDark("navLineColor", 0xD9DED9, 0x2C2C2E)' in CORE
    and "static let iconInk = Color.dyn(0x3C3C43, 0xAEAEB2)" in CHATS
    and "Color.dyn(0xEDEDED, 0x2C2C2E)" in CHATS
    and "static let selectedChipFill = Color.dyn(0x171A18, 0x0A84FF)" in CHATS
    and "static let selectedChipInk = Color.dyn(0xF7F9F6, 0xFFFFFF)" in CHATS,
    "dark mode must follow Messages' black canvas, neutral raised surfaces and weakest separators",
)
require(
    "bar.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light" in TAB
    and "appearance.configureWithOpaqueBackground()" in TAB
    and "appearance.backgroundEffect = nil" in TAB
    and "appearance.backgroundColor = UIColor(themed)" in TAB
    and "bar.isOpaque = true" in TAB
    and "bar.isTranslucent = false" in TAB
    and "bar.backgroundColor = .clear" in TAB
    and "configureWithDefaultBackground()" not in TAB
    and "UIBlurEffect(" not in APPEARANCE
    and "systemChromeMaterialDark" not in APPEARANCE
    and "hex: 0x111114" not in APPEARANCE
    and "UIVisualEffectView" not in TAB
    and "TabGlassBackdrop" not in TAB
    and "systemUltraThinMaterialDark" not in APPEARANCE,
    "the restored tab bar must use the standard fixed opaque dock without glass",
)
require(
    "private enum NativeTabBarVisual" in TAB
    and "static var normalInk: Color { Color.dyn(0x757D78, 0x8E8E93) }" in TAB
    and "static var normalGlyphInk: Color { Color.dyn(0x111111, 0xF2F2F7) }" in TAB
    and "static var selectedInk: Color { Color.dyn(0x117A58, 0x42C693) }" in TAB
    and "let normalIcon = UIColor(NativeTabBarVisual.normalGlyphInk)" in TAB
    and "let selectedIcon = UIColor(NativeTabBarVisual.selectedInk)" in TAB
    and "private func glyphStyle(_ selected: Bool) -> AnyShapeStyle" in TAB
    and "Color(hex: 0xFFFFFF)" in TAB
    and "Color(hex: 0x080808)" in TAB
    and ": NativeTabBarVisual.normalGlyphInk)" in TAB
    and "private struct SelectedChatMouths: View" in TAB
    and "if index == 0 && selected" in TAB
    and ".blendMode(.destinationOut)" in TAB
    and ".repeatForever(autoreverses: true)" in TAB
    and "appearance.inlineLayoutAppearance" in TAB
    and "appearance.compactInlineLayoutAppearance" in TAB
    and ".withRenderingMode(.alwaysTemplate)" in TAB
    and "messageIconWithEyes" not in TAB
    and "worldIconWithOrbit" not in TAB
    and "circularAvatar(avatar, selected: selected)" in TAB
    and "ring.lineWidth = NativeTabGlyph.selectedRingStroke" in TAB,
    "tab icons must share one template tint hierarchy in every layout",
)
require(
    "private var momentsIsDark: Bool {\n        AppCanvas.isDark(" in DISCOVER
    and "private var momentsBackground: Color {\n        C.momentsBg\n    }" in DISCOVER
    and "backgroundColor = UIColor(C.momentsBg)" in MOMENT_ROW
    and "contentView.backgroundColor = UIColor(C.momentsBg)" in MOMENT_ROW
    and "momentsBackground.ignoresSafeArea()" in DISCOVER
    and ".background(momentsBackground)" in DISCOVER
    and "ScrollActiveGlassMask(base: momentsBackground" in DISCOVER,
    "the moments canvas, feed and scroll mask must share the deeper "
    "#151517 dark surface",
)
require(
    ".background(C.pageBg.ignoresSafeArea())" in MAIN_TAB
    and ".background(contactsCanvas.ignoresSafeArea())" in CONTACTS
    and "private var contactsRowFill: Color {\n        usesDarkContacts\n            ? C.chatRowBg\n            : Color(uiColor: .secondarySystemGroupedBackground)" in CONTACTS
    and "usesDarkContacts ? C.searchBg : Color(uiColor: .tertiarySystemFill)"
    in CONTACTS
    and "private var contactsCanvas: Color {\n        AppCanvas.color(" in CONTACTS
    and "base: contactsCanvas,\n                                baseFrosted: usesDarkContacts,\n                                matchesBaseSurface: true"
    in CONTACTS
    and "private var chatsPageFill: Color {\n        AppCanvas.color(" in CHATS
    and "if chatsIsDark {\n                chatsChromeFill\n" in CHATS
    and "base: chatsChromeFill" in CHATS
    and "private var chatsHeaderBackdrop: some View" in CHATS
    and "chatsIsDark\n            ? C.chatRowBg" in CHATS,
    "root tab pages must share the same app canvas without changing the native tab bar",
)

print("dark-neutral-palette: passed")
