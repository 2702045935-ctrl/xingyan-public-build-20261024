#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
TAB = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
SOLID = TAB[
    TAB.index("struct SolidNativeTabBar"):
    TAB.index("struct NativeTabBar", TAB.index("struct SolidNativeTabBar"))
]
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("search/tabbar verification failed: " + message)


search_block = CHATS[
    CHATS.index("private var chatsSearchBar"):
    CHATS.index("private var chatsHeaderBackdrop", CHATS.index("private var chatsSearchBar"))
]
require(
    ".padding(.leading, max(12, L.safeLeft + 12))" in search_block
    and ".padding(.trailing, max(12, L.safeRight + 12))" in search_block,
    "conversation search field must use the tighter 12pt inset beyond the "
    "live window safe area",
)
require(
    "Capsule(style: .continuous)" in search_block
    and "RoundedRectangle(cornerRadius: 9" not in search_block,
    "conversation search field must use the shared capsule geometry",
)
require(
    "Rectangle()" not in search_block
    and ".opacity(chatTopScrolled > 0 ? 0 : 1)" in CHATS
    and "value: chatTopScrolled" in CHATS,
    "the search divider must live in fixed chrome instead of inside the "
    "reconfigured table row, so pull-to-refresh cannot flash it",
)
require(
    "if #available(iOS 26.0, *) {\n            // Keep the system-drawn Liquid Glass pill"
    in TAB
    and "appearance.configureWithTransparentBackground()" in TAB
    and "bar.standardAppearance = appearance" in TAB
    and "bar.scrollEdgeAppearance = appearance" in TAB
    and "appearance.configureWithOpaqueBackground()" in TAB
    and "appearance.backgroundEffect = nil" in TAB
    and "appearance.backgroundColor = UIColor(themed)" in TAB
    and "bar.isOpaque = true" in TAB
    and "bar.isTranslucent = false" in TAB
    and "bar.isOpaque = false" in TAB
    and "bar.isTranslucent = true" in TAB
    and "bar.selectionIndicatorImage = nil" in TAB
    and "bar.backgroundColor = .clear" in TAB
    and "FloatingNativeTabBar" not in TAB
    and "static let floatingHeight" not in TAB
    and "if scheme == .dark {\n            appearance.selectionIndicatorImage = UIImage()"
    in TAB,
    "iOS 26 and newer must keep the UIKit tab bar's native adaptive Liquid "
    "Glass background and system selection indicator, while earlier fallback "
    "configuration remains explicit",
)
require(
    "chatsIsDark ? Color(hex: 0x17181D) : chatsTopFill" in CHATS
    and "base: chatsChromeFill" in CHATS,
    "dark conversation chrome must stay on the deeper lunar charcoal surface",
)
require(
    "SolidNativeTabBar(selection:" in MAIN
    and "struct SolidNativeTabBar: View" in TAB
    and "UITabBar" not in TAB[
        TAB.index("struct SolidNativeTabBar"):
        TAB.index("struct NativeTabBar", TAB.index("struct SolidNativeTabBar"))
    ]
    and "FloatingNativeTabBar" not in MAIN
    and "if rootTabBarVisible {\n"
        "                rootTabBar\n"
        "                    .padding(.leading, L.safeLeft)\n"
        "                    .padding(.trailing, L.safeRight)\n"
        "                    .persistentSystemOverlays(\n"
        "                        tab == 0 ? .hidden : .automatic\n"
        "                    )\n"
        "                    .statusBarHidden(false)\n"
        "                    .zIndex(20)\n"
        "            }"
    in MAIN
    and ".ignoresSafeArea(edges: [.horizontal, .bottom])" in MAIN
    and "surface: C.tabBg" in MAIN
    and "let surface: Color" in TAB
    and "NativeTabDockGlassSurface(surface: surface)" in TAB
    and "dockBackground\n                .ignoresSafeArea(edges: .bottom)" in SOLID,
    "the root dock must overlay full-height content and keep the intended "
    "glass material on the shared surface",
)
require(
    "private struct SelectedWorldOrbitMotion" not in TAB
    and "TimelineView(" not in SOLID
    and "let selectedWorld = index == 3 && selected" not in TAB
    and ".scaleEffect(selectedWorld ? 0.78 : 1)" not in TAB
    and "cos(phase) * radiusX" not in TAB,
    "the World tab must stay visually still so the custom Earth glyph "
    "does not compete with the dock's quiet hierarchy",
)
require(
    "index == 3 ? .alwaysOriginal : .alwaysTemplate" in TAB
    and "let usesOriginalArtwork = index == 3" in TAB
    and "UIColor(hex: 0x51C7FF)" in TAB
    and "UIColor(hex: 0xA8E168)" in TAB
    and "let northAmerica = landPath" in TAB
    and "let southAmerica = landPath" in TAB
    and "let eurasia = landPath" in TAB
    and "let africa = landPath" in TAB
    and "let australia = landPath" in TAB
    and "drawLinearGradient(" in TAB
    and "drawRadialGradient(" in TAB
    and "UIColor(hex: 0x6CEBC8)" in TAB,
    "the World tab must render a colourful textured Earth with oceans, "
    "continents and clouds, using the existing Xingyan artwork",
)
require(
    "static var titleFont: UIFont" in ROW
    and "font(titleFontSize, weight: .regular, textStyle: .headline)" in ROW
    and "static var titleEmphasisFont: UIFont" in ROW
    and "font(titleFontSize, weight: .medium, textStyle: .headline)" in ROW
    and "static var lightTitleFont: UIFont {\n"
        "        font(titleFontSize, weight: .medium, textStyle: .headline)"
    in ROW
    and "static var lightTitleEmphasisFont: UIFont {\n"
        "        font(titleFontSize, weight: .semibold, textStyle: .headline)"
    in ROW
    and "let emphasisFont = configuration.isLight\n"
        "            ? NativeChatRowMetrics.lightTitleEmphasisFont\n"
        "            : NativeChatRowMetrics.titleEmphasisFont" in ROW
    and "let regularFont = configuration.isLight\n"
        "            ? NativeChatRowMetrics.lightTitleFont\n"
        "            : NativeChatRowMetrics.titleFont" in ROW
    and "titleLabel.font = configuration.showsOfficialMark\n"
        "            ? emphasisFont\n"
        "            : regularFont"
    in ROW
    and "titleLabel.layer.shadowOpacity = 0" in ROW
    and ".kern: -0.16" not in ROW
    and "titleLabel.allowsDefaultTighteningForTruncation = false" in ROW
    and "titleLabel.allowsDefaultTighteningForTruncation = configuration.isLight" in ROW
    and "previewLabel.allowsDefaultTighteningForTruncation = configuration.isLight" in ROW
    and "UIColor(hex: 0xF1F2F4)" in CHATS,
    "light conversation rows must retain the 12/18 medium/semibold optical "
    "hierarchy and default tightening while dark rows keep their lighter "
    "lunar typography",
)
require(
    "let timeColor = isDark\n"
    "            ? UIColor(hex: 0x61656C)\n"
    "            : UIColor(hex: 0x8696A0)" in CHATS,
    "conversation timestamps must keep the dark secondary tone and the "
    "WhatsApp white light tone",
)
require(
    "weight: chatsIsDark ? .medium : .semibold" in CHATS
    and "weight: chatsIsDark ? .regular : .medium" in CHATS
    and "chatsIsDark ? Color(hex: 0xFAFAFC) : ChatListVisual.ink" in CHATS
    and "chatsIsDark ? 0.28 : 0" in CHATS,
    "light and dark conversation rows must keep separate title depth without "
    "changing the light baseline into a shadowed hierarchy",
)
require(
    "configuration.showsOfficialMark\n            ? emphasisFont\n            : regularFont"
    in ROW,
    "native official account names must use the stronger official weight",
)
require(
    "Color(hex: 0x2BCB8B)" in (ROOT / "Sources" / "OfficialMark.swift").read_text(encoding="utf-8")
    and "Color(hex: 0x23C789)" in CHATS,
    "official verification iconography must use the refined highlight green",
)
require(
    "showsOfficialMark: chat.showsOfficialMark" in CHATS
    and "titleRow.addArrangedSubview(officialBadge)" in ROW
    and "final class NativeOfficialBadgeView" in (
        ROOT / "Sources" / "NativeOfficialBadgeView.swift"
    ).read_text(encoding="utf-8"),
    "every native official account row must render the shared verified badge",
)
require(
    "OfficialVerifiedV(size: 14)" not in CHATS
    and 'Image(systemName: "checkmark.seal.fill")' in CHATS[
        CHATS.index("private var payOfficialConversationRow"):
        CHATS.index("private var weatherConversationRow")
    ],
    "built-in official rows must retain their own business colors",
)

print("search-native-tabbar: passed")
