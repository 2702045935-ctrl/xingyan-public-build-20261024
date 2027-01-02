#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
SEARCH = (ROOT / "Sources" / "SearchPage.swift").read_text(encoding="utf-8")
GLASS = (ROOT / "Sources" / "NavGlass.swift").read_text(encoding="utf-8")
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
search_control = CHATS[
    CHATS.index("private struct IOS27ConversationSearchControl"):
    CHATS.index("private enum StressChatWindow")
]
landscape_search = CHATS[
    CHATS.index("private func landscapeFloatingSearch("):
    CHATS.index("private func refreshPayOfficialPreview")
]
require(
    "IOS27SearchControlMetrics.expandedMinWidth" in search_block
    and "L.width - 32" in search_block
    and "width: restingWidth" in search_block
    and "IOS27ConversationSearchControl(" in search_block
    and "presentation: .compact" in search_block
    and "private var chatsExpandedSearchBar" in search_block
    and "presentation: .expanded" in search_block
    and "private var chatsPinnedSearchOverlay" in search_block
    and "chatSearchPinned" in search_block
    and "RoundedRectangle(cornerRadius: 9" not in search_block
    and "frame(height: chatsSearchH)" in search_block
    and "IOS27ConversationSearchControl(" in landscape_search
    and "presentation: .prominent" in landscape_search
    and "presentation: IOS27SearchPresentation" in search_control
    and "NativeMediaGlassSurface(" in search_control
    and "Capsule(style: .continuous)" in search_control
    and "liquid: true" in search_control
    and "size: presentation.iconSize" in search_control
    and "size: presentation.textSize" in search_control
    and "weight: presentation.textWeight" in search_control
    and "height: presentation.height" in search_control
    and "clear: presentation.usesClearGlass" in search_control
    and "ChatSearchPressStyle()" in search_control
    and "static let compactHeight: CGFloat = 44" in GLASS
    and "static let expandedHeight: CGFloat = 48" in GLASS
    and "static let compactMinWidth: CGFloat = 184" in GLASS
    and "static let compactMaxWidth: CGFloat = 264" in GLASS
    and "static let expandedMinWidth: CGFloat = 280" in GLASS
    and "enum IOS27SearchPresentation" in GLASS
    and "case compact" in GLASS
    and "case expanded" in GLASS
    and "case prominent" in GLASS
    and "static let prominentHeight: CGFloat = 50" in GLASS,
    "conversation search must sit on the Messages content grid as a full-width "
    "resting bar below the large title, expand into the pinned bar after "
    "scrolling, and use the prominent glass field when focused or landscape",
)
search_header = SEARCH[
    SEARCH.index("private var xhsSearchHeader"):
    SEARCH.index("private var searchVoiceDock", SEARCH.index("private var xhsSearchHeader"))
]
require(
    "IOS27SearchPresentation.prominent.iconSize" in search_header
    and "IOS27SearchPresentation.prominent.textSize" in search_header
    and "IOS27SearchPresentation.prominent.horizontalPadding" in search_header
    and "IOS27SearchPresentation.prominent.height" in search_header
    and "NativeMediaGlassSurface(" in search_header
    and "Capsule(style: .continuous)" in search_header
    and "clear: true" in search_header
    and "liquid: true" in search_header
    and "RoundedRectangle(cornerRadius: 11" not in search_header
    and "xhsField" not in search_header
    and "frame(minWidth: 44, minHeight: 44)" in search_header
    and 'accessibilityLabel(Tr("取消"))' in search_header,
    "the focused search page must expand into the large 50pt native glass "
    "field with clear-button integration instead of the old solid field",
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
    "chatsIsDark\n            ? Color(hex: 0x101012)\n"
        "            : Color(uiColor: .systemGroupedBackground)" in CHATS
    and "NativeScrollEdgeElementBridge(" not in CHATS
    and "showsNativeTopEdgeEffect" not in CHATS,
    "dark conversation chrome must unify on #101012 without a deforming scroll edge",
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
        "                    .padding(.leading, rootTabBarLeadingInset)\n"
        "                    .padding(.trailing, rootTabBarTrailingInset)\n"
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
    and "private var dockShape: RoundedRectangle" in SOLID
    and ".frame(height: Self.standardHeight)\n"
        "            .clipShape(dockShape)" in SOLID,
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
    'return selected ? "globe.americas.fill" : "globe.americas"' in TAB
    and "UIImage(\n            systemName: name," in TAB
    and "withRenderingMode(.alwaysTemplate)" in TAB
    and 'let name = selected ? "message.fill" : "message"' in SOLID
    and "let usesOriginalArtwork = index == 4 && hasAvatarImage" in SOLID
    and "NativeTabBubbleArtwork" not in TAB
    and "index == 3 ? .alwaysOriginal : .alwaysTemplate" not in TAB,
    "the World and Messages tabs must use native SF Symbol outline/fill pairs "
    "with template tinting while only the real profile avatar uses original artwork",
)
require(
    "private let unreadDot = UIView()" in ROW
    and "unreadDot.backgroundColor = ChatNotificationVisual.ui" in ROW
    and "unreadLabel.isHidden = true" in ROW
    and "unreadFill.isHidden = true" in ROW
    and "previewTrailingReserve = 0" in ROW
    and "unreadDot.layer.cornerRadius = ChatBadgeMetrics.dot / 2"
    in ROW
    and "unreadDot.layer.borderWidth = 0" in ROW
    and "unreadDot.leadingAnchor.constraint(\n"
        "                equalTo: foreground.leadingAnchor,\n"
        "                constant: 8\n"
        "            )" in ROW
    and "unreadDot.centerYAnchor.constraint(\n"
        "                equalTo: avatarView.centerYAnchor\n"
        "            )" in ROW
    and "unreadDot.widthAnchor.constraint(\n"
        "                equalToConstant: ChatBadgeMetrics.dot\n"
        "            )" in ROW,
    "unread conversations must use the unified iOS blue dot in the dedicated "
    "leading gutter, vertically centered to the left of each avatar",
)
require(
    "isDark\n"
    "            ? UIColor(hex: 0x4D4D50)\n"
    "            : .secondaryLabel" in CHATS,
    "conversation timestamps must preserve dark secondary tone and use "
    "iMessage's system-secondary gray in light mode",
)
require(
    ".font(systemTextFont(\n                                17,\n                                .semibold," in CHATS
    and "chatsIsDark ? Color(hex: 0xFAFAFC) : ChatListVisual.ink" in CHATS
    and "Color.black.opacity(0.22)" in CHATS,
    "official conversation names must share the dark optical treatment",
)
require(
    "titleLabel.font = NativeChatRowMetrics.titleEmphasisFont" in ROW,
    "native conversation names must use one iMessage semibold title weight",
)
require(
    "Color(hex: 0x2BCB8B)" in (ROOT / "Sources" / "OfficialMark.swift").read_text(encoding="utf-8")
    and "Color(hex: 0x23C789)" in CHATS,
    "official verification iconography must use the refined highlight green",
)
require(
    "showsOfficialMark: false" in CHATS
    and "titleRow.addArrangedSubview(officialBadge)" in ROW
    and "final class NativeOfficialBadgeView" in (
        ROOT / "Sources" / "NativeOfficialBadgeView.swift"
    ).read_text(encoding="utf-8"),
    "normal iMessage conversation rows must not append an official mark",
)
require(
    "OfficialVerifiedV(size: 14)" not in CHATS
    and 'Image(systemName: "checkmark.seal.fill")' not in CHATS[
        CHATS.index("private var payOfficialConversationRow"):
        CHATS.index("private var weatherConversationRow")
    ],
    "built-in official rows must stay clean without an appended seal",
)

print("search-native-tabbar: passed")
