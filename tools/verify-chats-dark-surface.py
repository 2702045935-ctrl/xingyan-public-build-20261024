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
    and "private var chatsPageFill: Color {\n        AppCanvas.color(" in CHATS
    and "private var chatsTopFill: Color" in CHATS
    and "private var chatsTopFill: Color {\n        Color(uiColor: .systemBackground)" in CHATS
    and "private var chatsHeaderBackdrop: some View" in CHATS
    and "chatsHeaderBackdropFill\n"
        "                .frame(height: L.safeTop + chatsHeaderH + chatsSearchH + 16)" in CHATS
    and "NativeTopGlassMask(\n                                    active: chatTopScrolled > 0,\n                                    base: chatsChromeFill,\n                                    messagesStyle: true,\n                                    baseFrosted: true\n                                )" in CHATS
    and "chatsHeaderBackdrop\n\n                NativeChatList(" in CHATS
    and "NativeChatList(\n                    items: entries" in CHATS
    and "secondarySystemBackground" not in CHATS
    and "base: chatsChromeFill" in CHATS
    and ".background(chatsTopFill.ignoresSafeArea(edges: .horizontal))" in CHATS
    and ".background(chatsTopFill.ignoresSafeArea())" in CHATS
    and "private var chatsRowFill: Color" in CHATS
    and "Color(uiColor: .secondarySystemFill)" in CHATS
    and "private var chatsRowFill: Color {\n        Color(uiColor: .systemBackground)" in CHATS
    and "let rowBg = UIColor.systemBackground" in CHATS
    and "AppInfo.isIPhoneAir" not in CHATS,
    "iOS 27 messages must use dynamic system backgrounds for white light "
    "and pure black dark surfaces",
)
require(
    "showsDivider: isDark" in CHATS
    and "dividerColor: .separator" in CHATS
    and "chatsRule ?" not in CHATS
    and ".fill(isDark ? Color.clear : ChatListVisual.rule)" not in CHATS
    and "dividerLeading: CGFloat = 78" in ROW,
    "light chat rows stay clean without separators while dark rows keep "
    "the restrained 78pt-grid divider",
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
    "private var chatsSearchFill: Color {\n        Color(uiColor: .secondarySystemFill)" in CHATS
    and "private var chatsSearchBorder: Color {\n        .clear" in CHATS
    and "private var chatsSearchInk: Color {\n        Color(uiColor: .secondaryLabel)" in CHATS
    and "0x121212" not in CHATS
    and "darkSearchFill" not in CHATS
    and ".stroke(chatsSearchBorder, lineWidth: 0.5)" in CHATS,
    "iOS 27 search must use the native secondarySystemFill capsule",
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
    "UIColor.secondaryLabel" in CHATS
    and "let rowBg = UIColor.systemBackground" in CHATS
    and "let timeColor = UIColor.tertiaryLabel" in CHATS
    and "static let conversationPreviewInk = Color(uiColor: .secondaryLabel)" in CHATS
    and "static let timeInk = Color(uiColor: .tertiaryLabel)" in CHATS
    and "let titleColor: UIColor = .label" in CHATS,
    "chat-list title, preview and time must use the Apple Messages hierarchy",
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
    "static let ink = Color(uiColor: .label)" in CHATS
    and "static let previewInk = Color(uiColor: .secondaryLabel)" in CHATS
    and "static let timeInk = Color(uiColor: .tertiaryLabel)" in CHATS
    and "let rowBg = UIColor.systemBackground" in CHATS,
    "conversation colors must use the native iOS dynamic label hierarchy",
)
require(
    "private var chatTopControlInk: Color" in CHATS
    and "chatsIsDark ? Color.white : ChatListVisual.iconInk" in CHATS
    and "NativeNavMenuButton(" in CHATS
    and 'symbol: "square.and.pencil"' in CHATS
    and "tint: UIColor(chatTopControlInk)" in CHATS,
    "dark conversation compose control must use highlight white",
)
require(
    "static let avatarSize: CGFloat = 50" in CHATS
    and "static let avatarGap: CGFloat = 12" in CHATS
    and "max(74, (74 + (combinedScale - 1) * 34).rounded())" in ROW
    and "titleLabel.font = NativeChatRowMetrics.titleEmphasisFont" in ROW
    and "font(titleFontSize, weight: .semibold, textStyle: .headline)" in ROW
    and "textStyle: .headline" in ROW,
    "conversation rows must use the compact avatar grid and one iMessage "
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
