#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
NATIVE_LIST = (ROOT / "Sources" / "NativeChatList.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("dark chat surface verification failed: " + message)


require(
    "AppCanvas.isDark(appearance: app.appearance, scheme: scheme)" in CHATS
    and "enum ChatListLightPalette" in CHATS
    and "static let canvas = UIColor(hex: 0xF4F3F8)" in CHATS
    and "static let chrome = UIColor(hex: 0xFAF9FC)" in CHATS
    and "static let row = UIColor(hex: 0xFFFFFF)" in CHATS
    and "static let divider = UIColor(hex: 0xE7E6ED)" in CHATS
    and "private var chatsPageFill: Color {\n        if chatsIsDark {\n            return AppCanvas.color("
    not in CHATS
    and "private var chatsPageFill: Color {\n        if chatsIsDark {\n            return Color(hex: 0x151517)"
    in CHATS
    and "return ChatListVisual.pearlCanvas" in CHATS
    and "private var chatsTopFill: Color" in CHATS
    and "if chatsIsDark {\n            return Color(hex: 0x191919)\n        }\n        return ChatListVisual.pearlChrome"
    in CHATS
    and "chatsIsDark ? Color(hex: 0x191919) : chatsTopFill" in CHATS
    and "private var chatsTopRule: Color {\n        chatsIsDark\n            ? Color(hex: 0x2A2C31)\n            : chatsRule.opacity(0.50)\n    }"
    in CHATS
    and "private var chatsHeaderBackdrop: some View" in CHATS
    and "VStack(spacing: 0) {\n            chatsChromeFill\n                .frame(height: L.safeTop + chatsHeaderH + chatsSearchH + 16)" in CHATS
    and "NativeTopGlassMask(\n                                    active: chatTopScrolled > 0,\n                                    base: chatsChromeFill,\n                                    messagesStyle: true,\n                                    baseFrosted: true,\n                                    matchesBaseSurface: true\n                                )" in CHATS
    and "chatsHeaderBackdrop\n\n                NativeChatList(" in CHATS
    and "NativeChatList(\n                    items: entries" in CHATS
    and "secondarySystemBackground" not in CHATS
    and "base: chatsChromeFill" in CHATS
    and ".background(chatsTopFill.ignoresSafeArea(edges: .horizontal))" in CHATS
    and ".background((chatsIsDark ? chatsRowFill : chatsPageFill).ignoresSafeArea())" in CHATS
    and ".background(chatsRowFill)\n        .accessibilityElement(children: .combine)" in CHATS
    and "private var chatsRowFill: Color" in CHATS
    and "private var chatsSearchFill: Color {\n        chatsRowFill\n    }"
    in CHATS
    and "private var chatsRowFill: Color {\n        chatsIsDark\n            ? Color(hex: 0x151517)\n            : ChatListVisual.pearlRow" in CHATS
    and "let rowBg = isDark\n            ? UIColor(hex: 0x151517)\n            : ChatListLightPalette.row" in CHATS
    and 'UIConfig.fixedDark("chatsRowBg", 0xFFFFFF, 0x191919)' in CORE
    and "AppInfo.isIPhoneAir" not in CHATS,
    "dark chrome must use #191919 while rows and unfilled list space keep "
    "#151517; light chrome uses the cool pearl canvas, brighter chrome, "
    "pure-white rows, pearl dividers and a row-white search field",
)
require(
    "officialConversationRow" in CHATS
    and "payOfficialConversationRow" in CHATS
    and "digestConversationRow" in CHATS
    and "weatherConversationRow" in CHATS
    and CHATS.count(".background(chatsRowFill)") >= 4,
    "built-in official, payment, digest and weather rows must share the "
    "same cold-charcoal row surface as native conversations",
)
require(
    "showsDivider: true" in CHATS
    and "dividerColor: isDark\n                ? UIColor(hex: 0x32343A)" in CHATS
    and "chatsRule ?" not in CHATS
    and ".fill(isDark ? Color.clear : ChatListVisual.rule)" not in CHATS
    and "dividerLeading: CGFloat = 77" in ROW,
    "dark chat rows must align the hairline with the 77pt text grid",
)
require(
    'divider.isHidden = !configuration.showsDivider' in ROW,
    "native row cells must apply the divider visibility configuration",
)
require(
    "table.topEdgeEffect.style = .hard" in NATIVE_LIST
    and "table.topEdgeEffect.isHidden = true" in NATIVE_LIST
    and "scrollView.topEdgeEffect.isHidden = hidden" not in NATIVE_LIST
    and "dark: chatsIsDark" in CHATS,
    "the chat surface must keep the native scroll edge permanently hidden",
)
require(
    "previewLabel.attributedText = nil" in ROW
    and "titleLabel.text = nil" in ROW
    and "foreground.layer.isOpaque = opaque" in ROW
    and "contentView.isOpaque = true" in ROW
    and "rowGradient" not in ROW,
    "reused native rows must clear old text and render on an opaque surface",
)
require(
    "private var chatsSearchFill: Color {\n        chatsRowFill\n    }"
    in CHATS
    and "chatsIsDark\n            ? Color(hex: 0x8E8E93)\n"
        "            : Color(uiColor: ChatListLightPalette.searchInk)" in CHATS
    and "chatsIsDark\n            ? C.hairline.opacity(0.38)\n"
        "            : Color(uiColor: ChatListLightPalette.searchBorder)" in CHATS
    and "0x121212" not in CHATS
    and "C.searchBg" not in CHATS
    and ".stroke(chatsSearchBorder, lineWidth: 0.5)" in CHATS,
    "dark search must share the exact conversation-row surface",
)
require(
    '"\\(chatsIsDark)-\\(scheme)-\\(Lang.code)' in CHATS
    and "if context.coordinator.dark != dark" in NATIVE_LIST
    and "context.coordinator.refreshVisibleRowsAfterThemeChange()" in NATIVE_LIST
    and "let cell = table.cellForRow(at: indexPath)" in NATIVE_LIST
    and "nativeCell.configure(configuration)" in NATIVE_LIST
    and "cell.contentConfiguration = UIHostingConfiguration" in NATIVE_LIST
    and "table.reloadRows" not in NATIVE_LIST,
    "native and hosted rows must repaint together without a table update transaction",
)
require(
    "if snapshot.list.isEmpty {\n                    VStack" not in CHATS
    and "private var chatListEmptyState" in CHATS
    and "private var chatListEmptyTitle" in CHATS
    and "private var chatListEmptyDetail" in CHATS
    and ".background(OrbitTheme.canvas)" not in CHATS,
    "empty and filtered chat lists must stay inside the native list surface",
)
require(
    "private var unreadClearedState" in CHATS
    and 'sessionCopy(zh: "未读消息已清零"' in CHATS
    and 'sessionCopy(zh: "新的未读会话会出现在这里"' in CHATS
    and "chooseFilter(.all)" in CHATS
    and "return chatFilter == .unread && keyword.isEmpty" in CHATS
    and "app.loadError == nil ? 248 : 96" in CHATS,
    "the unread empty state must use the production all-clear hierarchy",
)
require(
    "isDark ? UIColor(hex: 0x9EA1A8) : ChatListLightPalette.preview" in CHATS
    and "let timeColor = isDark ? UIColor(hex: 0x61656C) : ChatListLightPalette.time" in CHATS
    and "static let conversationPreviewInk = Color.dyn(0x8B8E98, 0x9C9CA1)" in CHATS
    and "static let timeInk = Color.dyn(0xADAFB9, 0x4D4D50)" in CHATS
    and "let titleColor: UIColor = isDark\n            ? UIColor(hex: 0xF1F2F4)\n            : ChatListLightPalette.title"
    in CHATS,
    "chat-list title uses cool ink while preview and time keep the pearl "
    "three-level hierarchy",
)
require(
    0xF2F2F4 > 0x9C9CA1 > 0x4D4D50 > 0,
    "dark title, preview and time must remain strictly ordered with time weakest",
)
require(
    0xF1F2F4 > 0x9EA1A8 > 0x61656C > 0,
    "lunar conversation rows must preserve the three-level text hierarchy",
)
require(
    0x17191F < 0x8B8E98 < 0xADAFB9,
    "light title, preview and time must remain strictly ordered with time weakest",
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
    contrast(0x17191F, 0xFFFFFF) > contrast(0x8B8E98, 0xFFFFFF) * 2
    and contrast(0x8B8E98, 0xFFFFFF) > contrast(0xADAFB9, 0xFFFFFF) * 1.25,
    "light conversation text must keep a measured three-level contrast "
    "hierarchy on the pearl conversation row",
)
require(
    contrast(0xF1F2F4, 0x151517) > contrast(0x9EA1A8, 0x151517) * 2
    and contrast(0x9EA1A8, 0x151517) > contrast(0x61656C, 0x151517) * 1.25,
    "lunar conversation text must keep a measured three-level hierarchy on #151517",
)
require(
    "private var chatTopControlInk: Color" in CHATS
    and "chatsIsDark ? Color.white : ChatListVisual.iconInk" in CHATS
    and ".foregroundStyle(chatTopControlInk.opacity(" in CHATS
    and "tint: UIColor(chatTopControlInk)" in CHATS,
    "dark conversation search and menu controls must use highlight white",
)
require(
    "static let avatarSize = NativeChatRowMetrics.avatarSize" in CHATS
    and "static let avatarGap = NativeChatRowMetrics.avatarGap" in CHATS
    and "return max(baseRowHeight, textStack + rowVerticalPadding * 2)" in ROW
    and "let emphasisFont = configuration.isLight" in ROW
    and "let regularFont = configuration.isLight" in ROW
    and "titleLabel.font = (configuration.showsOfficialMark || hasUnreadSignal)\n"
        "            ? emphasisFont\n"
        "            : regularFont" in ROW
    and "static var lightTitleFont: UIFont" in ROW
    and "static var lightTitleEmphasisFont: UIFont" in ROW
    and "textStyle: .headline" in ROW,
    "conversation rows must keep the WeChat 55pt avatar grid and one "
    "regular/semibold title hierarchy across light and dark",
)
require(
    "private enum OfficialRowVisual" in CHATS
    and "static let officialAvatar = Color(hex: 0x118D6A)" in CHATS
    and "static let weatherAvatar = Color(hex: 0x2E9BEC)" in CHATS
    and "OfficialRowVisual.weatherSun" in CHATS
    and "PayVisual.tint.opacity(0.20)" not in CHATS
    and ".foregroundStyle(OfficialAccountVisual.name)\n                                .lineLimit(1)" not in CHATS
    and "OfficialAccountVisual.name" not in CHATS
    and CHATS.count(".foregroundStyle(ChatListVisual.ink)") >= 2,
    "official and payment rows must use flat WhatsApp avatars and the "
    "normal conversation ink hierarchy without decorative gradients",
)
require(
    "if pullDown > 0.5 || floorUp {" in CHATS
    and ".background {\n                            chatsTopFill\n"
    in CHATS,
    "the pull-to-refresh reveal must use the list canvas instead of "
    "splitting the page into two dark tones",
)
require(
    "ambientChatAvatarPath" not in CHATS
    and "AvatarAmbientCornerGlow(" not in CHATS
    and "AvatarAmbientColorWarmup.prepare(" not in CHATS,
    "the conversation top mask must stay on the clean base surface without "
    "avatar colour sampling or corner glow",
)

print("chats-dark-surface: passed")
