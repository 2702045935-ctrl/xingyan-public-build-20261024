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
        and "unreadFill.backgroundColor = ChatNotificationVisual.ui" in ROW
        and "unreadLabel.backgroundColor = UIColor.systemBlue" not in ROW,
        "unread counts must use one branded pink notification language")
for key, light, dark in (
    ("pageBg", "0xF8F8FA", "0x191919"),
    ("navBg", "0xF7F7FA", "0x191919"),
    ("tabBg", "0xF7F7FA", "0x151517"),
    ("chrome", "0xF7F7FA", "0x151517"),
    ("chatRowBg", "0xFFFFFF", "0x191919"),
    ("chatsTopBg", "0xF2F2F7", "0x191919"),
    ("chatsPageBg", "0xF2F2F7", "0x191919"),
    ("chatsRowBg", "0xFFFFFF", "0x191919"),
    ("contactsBg", "0xF2F2F7", "0x191919"),
    ("discoverBg", "0xF2F2F7", "0x191919"),
    ("momentsBg", "0xF2F2F7", "0x151517"),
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
    'UIConfig.fixedDark("lineColor", 0xE2E2E7, 0x2C2C2E)' in CORE
    and 'UIConfig.fixedDark("navLineColor", 0xD8D8DE, 0x2C2C2E)' in CORE
    and "static let iconInk = Color.dyn(0x3C3C43, 0xAEAEB2)" in CHATS
    and "fill(C.fieldBg)" in CHATS
    and "static let selectedChipFill = Color.dyn(0x17191C, 0x0A84FF)" in CHATS
    and "static let selectedChipInk = Color.dyn(0xFFFFFF, 0xFFFFFF)" in CHATS,
    "dark mode must follow Messages' black canvas, neutral raised surfaces and weakest separators",
)
require(
    "struct NativeTabDockGlassSurface: View" in TAB
    and "NativeTabDockGlassSurface(surface: surface)" in TAB
    and ".fill(.ultraThinMaterial)" in TAB
    and "let tintOpacity: Double = scheme == .dark ? 0.28 : 0.08" in TAB
    and "surface.opacity(tintOpacity)" in TAB
    and "TabGlassBackdrop" not in TAB
    and "UIVisualEffectView" not in TAB,
    "the dock must use the shared restrained native material",
)
require(
    "private enum NativeTabBarVisual" in TAB
    and "static var normalInk: Color { Color.dyn(0x74787F, 0x8E8E93) }" in TAB
    and "static var selectedInk: Color { Color.dyn(0x000000, 0x0A84FF) }" in TAB
    and "bar.tintColor = UIColor(NativeTabBarVisual.selectedInk)" in TAB
    and "let selectedIcon = UIColor(NativeTabBarVisual.selectedInk)" in TAB
    and "itemAppearance.normal.iconColor" not in TAB
    and "bar.unselectedItemTintColor" not in TAB
    and "private func glyphStyle" not in TAB
    and ": NativeTabBarVisual.normalInk)" in TAB
    and "private struct SelectedChatMouths" not in TAB
    and "private struct SelectedWorldOrbitMotion" not in TAB
    and "private struct RaisedVideoDockSurface" not in TAB
    and "appearance.inlineLayoutAppearance" in TAB
    and "appearance.compactInlineLayoutAppearance" in TAB
    and ".withRenderingMode(.alwaysTemplate)" in TAB
    and "messageIconWithEyes" not in TAB
    and "worldIconWithOrbit" not in TAB
    and "circularAvatar(avatar, selected: selected)" in TAB
    and "private enum NativeTabGlyph" in TAB,
    "tab icons must share one flat template tint hierarchy while retaining "
    "the custom Xingyan glyph family",
)
require(
    "private var momentsIsDark: Bool {\n        AppCanvas.isDark(" in DISCOVER
    and "private var momentsBackground: Color {\n"
        "        if !isNearbyIslandFeed, let occasion = festivalOccasion {\n"
        "            return occasion.theme.canvas(dark: momentsIsDark)\n"
        "        }\n"
        "        return C.momentsBg\n"
        "    }" in DISCOVER
    and "backgroundColor = UIColor(C.momentsBg)" in MOMENT_ROW
    and "contentView.backgroundColor = UIColor(C.momentsBg)" in MOMENT_ROW
    and "feedSurfaceOverride ?? UIColor(C.momentsBg)" in MOMENT_ROW
    and "momentsBackground.ignoresSafeArea()" in DISCOVER
    and "(isNearbyIslandFeed ? Color.clear : momentsBackground)"
        "\n                .ignoresSafeArea(edges: .horizontal)" in DISCOVER
    and "if isNearbyIslandFeed {\n                NearbyIslandBackdrop"
    in DISCOVER
    and "if !landscape {\n"
        "                ScrollActiveGlassMask(\n"
        "                    base: momentsBackground,\n"
        "                    active: solid\n"
        "                )" in DISCOVER,
    "the standard moments canvas, feed and scroll mask must share the "
    "deeper #151517 dark surface while the explicit nearby island scope "
    "uses its own ocean scene; active festival themes may replace the "
    "standard canvas and feed surface; landscape omits only the portrait "
    "top mask",
)
require(
    "private var rootTabBackdrop: Color" in MAIN_TAB
    and ".background(rootTabBackdrop.ignoresSafeArea())" in MAIN_TAB
    and ".background(contactsBackdrop.ignoresSafeArea())" in CONTACTS
    and "if let occasion = festivalOccasion {\n"
        "            return occasion.theme.rowSurface(dark: usesDarkContacts)\n"
        "        }\n"
        "        return usesDarkContacts ? Color(hex: 0x101012) : C.chatsRowBg"
    in CONTACTS
    and "private var contactsSearchFill: Color" in CONTACTS
    and "return usesDarkContacts ? Color(hex: 0x101012) : Color(hex: 0xEEF0F4)" in CONTACTS
    and "usesDarkContacts ? Color(hex: 0x101012) : C.chatsRowBg" in CONTACTS
    and "contactsTopHeader" in CONTACTS
    and "NativeTopGlassMask(\n                                active: contactsTopScrolled > 0,\n                                base: contactsCanvas,"
    in CONTACTS
    and "NativeScrollEdgeElementBridge(" in CONTACTS
    and "AppCanvas.color(appearance: app.appearance, scheme: scheme)" in CHATS
    and "chatsIsDark\n            ? Color(hex: 0x101012)\n"
        "            : Color(uiColor: .systemGroupedBackground)" in CHATS
    and "NativeTopGlassMask" not in CHATS
    and "NativeScrollEdgeElementBridge(" not in CHATS
    and "showsNativeTopEdgeEffect" not in CHATS
    and "NativeTopBlurMask(" in CHATS
    and "private var chatsSearchFill: Color {\n        chatsIsDark\n            ? Color(hex: 0x101012)\n"
        "            : Color(uiColor: .secondarySystemBackground)"
    in CHATS,
    "root tab pages keep the native tab bar while the conversation canvas uses its deeper dark surface",
)
def relative_luminance(rgb: int) -> float:
    channels = [((rgb >> shift) & 0xFF) / 255 for shift in (16, 8, 0)]
    linear = [
        channel / 12.92
        if channel <= 0.04045
        else ((channel + 0.055) / 1.055) ** 2.4
        for channel in channels
    ]
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


def contrast(foreground: int, background: int) -> float:
    a, b = sorted(
        (relative_luminance(foreground), relative_luminance(background)),
        reverse=True,
    )
    return (a + 0.05) / (b + 0.05)


require(
    relative_luminance(0xE2E2E7)
    < relative_luminance(0xE9E9EE)
    < relative_luminance(0xECECF1)
    < relative_luminance(0xF2F2F7)
    < relative_luminance(0xF7F7FA)
    < relative_luminance(0xF8F8FA)
    < relative_luminance(0xFFFFFF),
    "light neutrals must keep a clean surface ladder from divider and "
    "control through cool-white canvas, chrome and raised card",
)
require(
    contrast(0x17191C, 0xFFFFFF) > contrast(0x62666D, 0xFFFFFF)
    and contrast(0x62666D, 0xFFFFFF) > contrast(0x72767D, 0xFFFFFF)
    and contrast(0x72767D, 0xFFFFFF) > contrast(0x888C93, 0xFFFFFF)
    and contrast(0x888C93, 0xFFFFFF) >= 3.0,
    "light typography must keep four legible levels from primary ink "
    "through time and placeholder ink",
)

print("dark-neutral-palette: passed")
