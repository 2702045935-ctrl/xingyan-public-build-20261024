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
    ".padding(.horizontal, 16)" in search_block
    and "Capsule()" in search_block
    and "frame(height: chatsSearchH)" in search_block,
    "iOS 27 conversation search must use the 16pt capsule inset",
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
    "chatsIsDark ? Color(hex: 0x191A1D) : chatsTopFill" in CHATS
    and "base: chatsChromeFill" in CHATS,
    "dark conversation chrome must use the iOS 27 #191A1D surface",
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
    and "let usesOriginalArtwork = index == 4 && hasAvatarImage" in TAB
    and "index == 3 ? .alwaysOriginal : .alwaysTemplate" not in TAB,
    "the World tab must use the native iOS globe SF Symbol pair and follow "
    "the same template tinting as the rest of the system dock",
)
require(
    "private let unreadDot = UIView()" in ROW
    and "unreadDot.backgroundColor = .systemBlue" in ROW
    and "unreadLabel.isHidden = true" in ROW
    and "unreadFill.isHidden = true" in ROW
    and "previewTrailingReserve = 0" in ROW
    and "static let unreadDotLeading: CGFloat = 7.5" in ROW
    and "static let unreadDotSize: CGFloat = 11" in ROW
    and "unreadDot.leadingAnchor.constraint(" in ROW
    and "unreadDot.centerYAnchor.constraint(equalTo: avatarView.centerYAnchor)" in ROW,
    "iOS 27 unread conversations must use one 11pt blue dot centered to the "
    "left of the avatar without shortening the preview",
)
require(
    "let timeColor: UIColor = .secondaryLabel" in CHATS
    and "let previewColor: UIColor = .secondaryLabel" in CHATS,
    "conversation previews and timestamps must use the native iOS secondary "
    "label tone in both appearances",
)
require(
    ".foregroundStyle(ChatListVisual.ink)" in CHATS
    and "Color.black.opacity(0.22)" not in CHATS,
    "official conversation names must share the same clean system label ink "
    "without a text shadow",
)
require(
    "let emphasized = configuration.unread > 0" in ROW
    and "titleLabel.font = resolvedTitleFont" in ROW
    and "? NativeChatRowMetrics.titleEmphasisFont" in ROW
    and ": NativeChatRowMetrics.titleFont" in ROW,
    "native conversation names must use regular weight for read rows and "
    "semibold weight for unread rows",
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
    and 'Image(systemName: "checkmark.seal.fill")' in CHATS[
        CHATS.index("private var payOfficialConversationRow"):
        CHATS.index("private var weatherConversationRow")
    ],
    "built-in official rows must retain their own business colors",
)

print("search-native-tabbar: passed")
