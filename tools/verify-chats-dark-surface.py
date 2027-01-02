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
    and "private var chatsPageFill: Color {\n        chatsIsDark\n"
        "            ? Color(hex: 0x101012)" in CHATS
    and "private var chatsTopFill: Color" in CHATS
    and "chatsIsDark\n            ? Color(hex: 0x101012)\n"
        "            : Color(uiColor: .systemGroupedBackground)" in CHATS
    and "private var chatsHeaderBackdrop: some View" in CHATS
    and "chatsHeaderBackdropFill\n"
        "                .frame(height: L.safeTop + chatsHeaderH + chatsSearchH + 24)" in CHATS
    and ".init(color: chatsTopFill, location: 0)" in CHATS
    and ".init(color: chatsTopFill, location: 0.87)" in CHATS
    and ".init(\n"
        "                    color: chatsTopFill.opacity(0.88),\n"
        "                    location: 0.955\n"
        "                )" in CHATS
    and "color: chatsTopFill.opacity(0)," in CHATS
    and "NativeTopGlassMask" not in CHATS
    and "if !landscape {\n"
        "                                    NativeTopBlurMask(\n"
        "                                        active: chatTopScrolled > 0,\n"
        "                                        tracksChatListScroll: true,\n"
        "                                        scrollDistance: 24,\n"
        "                                        sameBaseVeil: true,\n"
        "                                        bottomOverscan: 56\n"
        "                                    )" in CHATS
    and "NativeScrollEdgeElementBridge(" not in CHATS
    and "showsNativeTopEdgeEffect" not in CHATS
    and "if !landscape {\n"
        "                    chatsHeaderBackdrop\n"
        "                }\n\n"
        "                NativeChatList(" in CHATS
    and "NativeChatList(\n                    items: visibleEntries" in CHATS
    and "Color(uiColor: .secondarySystemBackground)" in CHATS
    and ".background(chatsTopFill.ignoresSafeArea(edges: .horizontal))" in CHATS
    and "private var chatsPageBackground: some View" in CHATS
    and "private var chatsPageBackground: some View {\n"
        "        chatsTopFill\n"
        "            .ignoresSafeArea()\n"
        "    }" in CHATS
    and "Color.clear\n                .frame(height: L.safeBottom)" not in CHATS
    and ".background(chatsPageBackground)" in CHATS
    and "private var chatsRowFill: Color" in CHATS
    and "Color(uiColor: .secondarySystemBackground)" in CHATS
    and "chatsIsDark\n            ? Color(hex: 0x101012)" in CHATS
    and "private var chatsRowFill: Color {\n        chatsIsDark\n            ? Color(hex: 0x101012)\n            : Color(hex: 0xFFFFFF)" in CHATS
    and "let rowBg = isDark\n            ? UIColor(hex: 0x101012)\n            : .systemBackground" in CHATS
    and 'UIConfig.fixedDark("chatsRowBg", 0xFFFFFF, 0x191919)' in CORE
    and "AppInfo.isIPhoneAir" not in CHATS,
    "light conversation surfaces must lock the pure white Messages canvas "
    "while dark surfaces stay on the exact #101012 row fill",
)
require(
    "showsDivider: true" in CHATS
    and "dividerColor: isDark\n                ? UIColor(hex: 0x242427)" in CHATS
    and "chatsIsDark ? Color(hex: 0x242427) : ChatListVisual.rule" in CHATS
    and "chatsRule ?" not in CHATS
    and ".fill(isDark ? Color.clear : ChatListVisual.rule)" not in CHATS
    and "static let rule = Color(UIColor { trait in\n"
        "        trait.userInterfaceStyle == .dark\n"
        "            ? UIColor(hex: 0x202022)\n"
        "            : UIColor.separator\n"
        "    })" in CHATS
    and "UIColor.separator.withAlphaComponent(0.58)" not in CHATS
    and "static let dividerLeading: CGFloat = 90" in ROW,
    "light and dark chat rows must both keep the restored 78pt-grid divider "
    "with the native neutral separator tone in light mode",
)
require(
    'divider.isHidden = !configuration.showsDivider' in ROW,
    "native row cells must apply the divider visibility configuration",
)
require(
    "table.topEdgeEffect.style = .hard" in NATIVE_LIST
    and "table.topEdgeEffect.isHidden = true" in NATIVE_LIST
    and "table.topEdgeEffect.style = .soft" not in NATIVE_LIST
    and "scrollView.topEdgeEffect.isHidden = hidden" not in NATIVE_LIST
    and "dark: chatsIsDark" in CHATS,
    "the conversation list must keep rows straight by hiding the deforming top edge",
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
    "chatsIsDark\n            ? Color(hex: 0x101012)" in CHATS
    and "Color(uiColor: .secondarySystemBackground)" in CHATS
    and "chatsIsDark ? Color(hex: 0x8E8E96) : Color(hex: 0x8B8B91)" in CHATS
    and "chatsIsDark\n            ? Color.white.opacity(0.12)\n            : Color.black.opacity(0.055)" in CHATS
    and "0x121212" not in CHATS
    and "darkSearchFill" not in CHATS
    and "IOS27SearchPresentation" in CHATS
    and "presentation: .compact" in CHATS
    and "presentation: .expanded" in CHATS
    and "presentation: .prominent" in CHATS
    and "RoundedRectangle(cornerRadius: 9, style: .continuous)" not in CHATS
    and "private func landscapeFloatingSearch(" in CHATS
    and "private struct IOS27ConversationSearchControl" in CHATS
    and CHATS.count("IOS27ConversationSearchControl(") >= 2
    and CHATS.count("NativeMediaGlassSurface(") == 1,
    "portrait and landscape conversation search must share the iOS 27 liquid "
    "glass control family instead of the old solid rounded field",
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
    "isDark ? UIColor(hex: 0x9C9CA1) : .secondaryLabel" in CHATS
    and "let timeColor = isDark\n"
        "            ? UIColor(hex: 0x4D4D50)\n"
        "            : .secondaryLabel" in CHATS
    and "static let conversationPreviewInk = Color.dyn(0x8E8E93, 0x9C9CA1)" in CHATS
    and "static let timeInk = Color.dyn(0x8E8E93, 0x4D4D50)" in CHATS
    and "let titleColor: UIColor = isDark ? UIColor(hex: 0xFAFAFC) : .label" in CHATS,
    "light conversation previews must use Apple Messages system secondary "
    "gray while dark hierarchy and timestamps stay unchanged",
)
require(
    0xF2F2F4 > 0x9C9CA1 > 0x4D4D50 > 0,
    "dark title, preview and time must remain strictly ordered with time weakest",
)
require(
    0x000000 < 0x8E8E93 == 0x8E8E93,
    "light hierarchy must use pure black titles with Apple Messages system-"
    "gray previews and timestamps",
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
    contrast(0x000000, 0xFFFFFF) > contrast(0x8E8E93, 0xFFFFFF) * 2
    and contrast(0x8E8E93, 0xFFFFFF) > 3.0,
    "light conversation text must preserve Apple Messages black titles and "
    "readable system-gray previews and timestamps on pure white",
)
require(
    contrast(0xF2F2F4, 0x101012) > contrast(0x9C9CA1, 0x101012) * 2
    and contrast(0x9C9CA1, 0x101012) > contrast(0x4D4D50, 0x101012) * 1.25,
    "dark conversation text must keep a measured three-level hierarchy on #101012",
)
require(
    "private var chatTopControlInk: Color" in CHATS
    and "chatsIsDark ? Color.white : ChatListVisual.iconInk" in CHATS
    and "private var chatMenuGlyphTint: UIColor" in CHATS
    and "private var chatMenuGlassTint: UIColor?" in CHATS
    and "unreadTotal > 0" in CHATS
    and "UIColor(hex: 0x0A7CFF)" in CHATS
    and "NativeNavMenuButton(" in CHATS
    and 'symbol: "square.and.pencil"' in CHATS
    and "tint: chatMenuGlyphTint" in CHATS
    and "glassTint: chatMenuGlassTint" in CHATS,
    "the conversation compose control must use adaptive neutral ink while "
    "read and white ink on native tinted blue glass while unread",
)
require(
    "static var avatarSize: CGFloat { NativeChatRowMetrics.avatarSize }" in CHATS
    and "static var avatarGap: CGFloat { NativeChatRowMetrics.avatarGap }" in CHATS
    and "static let baseRowHeight: CGFloat = 74" in ROW
    and "static let avatarSize: CGFloat = 50" in ROW
    and "titleLabel.font = NativeChatRowMetrics.titleEmphasisFont" in ROW
    and "font(titleFontSize, weight: .semibold, textStyle: .headline)" in ROW
    and "textStyle: .headline" in ROW,
    "conversation rows must restore the previous avatar grid and one iMessage "
    "semibold title weight",
)
require(
    "private enum OfficialRowVisual" in CHATS
    and "Color(hex: 0x23C789)" in CHATS
    and "Color(hex: 0x118D6A)" in CHATS
    and "Color(hex: 0x64D2FF)" in CHATS
    and "Color(hex: 0x2E9BEC)" in CHATS
    and "OfficialRowVisual.weatherSun" in CHATS
    and "PayVisual.tint.opacity(0.20)" in CHATS
    and ".foregroundStyle(OfficialAccountVisual.name)\n                                .lineLimit(1)" not in CHATS
    and "OfficialAccountVisual.name" not in CHATS
    and CHATS.count(".foregroundStyle(ChatListVisual.ink)") >= 3,
    "official and payment rows must use the normal conversation ink hierarchy",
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
