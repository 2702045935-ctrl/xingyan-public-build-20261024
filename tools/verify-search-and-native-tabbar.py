#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
TAB = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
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
    ".padding(.horizontal, 12)" in search_block,
    "conversation search field must use the tighter 12pt side inset",
)
require(
    "appearance.configureWithDefaultBackground()" in TAB
    and "appearance.backgroundEffect = UIBlurEffect(" in TAB
    and "style: .systemChromeMaterial" in TAB
    and "withAlphaComponent(0.88)" in TAB
    and "bar.isOpaque = false" in TAB
    and "bar.isTranslucent = true" in TAB
    and "bar.backgroundColor = .clear" in TAB
    and "FloatingNativeTabBar" not in TAB
    and "static let floatingHeight" not in TAB
    and "appearance.configureWithOpaqueBackground()" not in TAB,
    "tab bar must use the fixed system material mask instead of an opaque dock",
)
require(
    "chatsIsDark ? Color(hex: 0x151517) : chatsTopFill" in CHATS
    and "base: chatsChromeFill" in CHATS,
    "dark conversation chrome must use the near-row blue-black",
)
require(
    "NativeTabBar(selection:" in MAIN
    and "FloatingNativeTabBar" not in MAIN
    and ".offset(y: L.safeBottom)" in MAIN
    and ".ignoresSafeArea(edges: .bottom)" in MAIN,
    "the root dock must stay a standard native bottom bar",
)
require(
    "configuration.isLight ? .medium : .regular" in ROW
    and "titleLabel.layer.shadowOpacity = configuration.isLight ? 0 : 0.22" in ROW
    and "UIColor(hex: 0xFAFAFC)" in CHATS,
    "only dark conversation names may use the lighter optical weight",
)
require(
    "isDark ? UIColor(hex: 0x66666B) : .tertiaryLabel" in CHATS,
    "dark conversation timestamps must use the softer secondary tone",
)
require(
    ".font(systemTextFont(\n                                    17,\n                                    .semibold," in CHATS
    and "chatsIsDark ? Color(hex: 0xFAFAFC) : ChatListVisual.ink" in CHATS
    and "Color.black.opacity(0.22)" in CHATS,
    "official conversation names must share the dark optical treatment",
)
require(
    "configuration.showsOfficialMark\n                ? .semibold" in ROW,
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
