#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
NATIVE_LIST = (ROOT / "Sources" / "NativeChatList.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("dark chat surface verification failed: " + message)


require(
    "chatsIsDark\n            ? C.pageBg\n            : Color(uiColor: .systemGroupedBackground)" in CHATS
    and "private var chatsTopFill: Color" in CHATS
    and "private var chatsHeaderBackdrop: some View" in CHATS
    and "if chatsIsDark {\n                chatsTopFill" in CHATS
    and "NativeTopGlassMask(\n                                    active: chatTopScrolled > 0,\n                                    base: chatsTopFill,\n                                    messagesStyle: true,\n                                    baseFrosted: true\n                                )" in CHATS
    and "chatsHeaderBackdrop\n\n                NativeChatList(" in CHATS
    and "secondarySystemBackground" not in CHATS
    and "base: chatsTopFill" in CHATS
    and ".background(chatsTopFill.ignoresSafeArea(edges: .horizontal))" in CHATS
    and ".background(chatsTopFill.ignoresSafeArea())" in CHATS
    and "private var chatsRowFill: Color" in CHATS
    and "Color(uiColor: .secondarySystemGroupedBackground)" in CHATS
    and "chatsIsDark\n            ? C.chatRowBg" in CHATS
    and "let rowBg = isDark\n            ? UIColor(C.chatRowBg)\n            : UIColor.secondarySystemGroupedBackground" in CHATS
    and "AppInfo.isIPhoneAir" not in CHATS,
    "dark masks must stay equal to the black row canvas without glow",
)
require(
    "showsDivider: true" in CHATS
    and "dividerColor: isDark\n                ? UIColor(C.hairline)" in CHATS
    and ".fill(ChatListVisual.rule)" in CHATS
    and ".fill(isDark ? Color.clear : ChatListVisual.rule)" not in CHATS
    and "dividerLeading: CGFloat = 77" in ROW,
    "dark chat rows must use a subtle 77pt structural hairline",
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
    "chatsIsDark\n            ? C.searchBg" in CHATS
    and "red: 0.46,\n                    green: 0.46,\n                    blue: 0.49,\n                    alpha: 0.12" in CHATS
    and "Color(uiColor: .secondaryLabel)" in CHATS
    and "chatsIsDark\n            ? C.hairline.opacity(0.38)\n            : Color.black.opacity(0.025)" in CHATS
    and "0x121212" not in CHATS
    and "darkSearchFill" not in CHATS
    and ".stroke(chatsSearchBorder, lineWidth: 0.5)" in CHATS,
    "dark search must be the only lifted control on one continuous black canvas",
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
    "let previewColor = isDark ? UIColor(hex: 0x9C9CA1) : .secondaryLabel" in CHATS
    and "let timeColor = isDark ? UIColor(hex: 0x747479) : .tertiaryLabel" in CHATS
    and "static let conversationPreviewInk = Color.dyn(0x8E8E93, 0x9C9CA1)" in CHATS
    and "static let timeInk = Color.dyn(0xC7C7CC, 0x747479)" in CHATS
    and "let titleColor: UIColor = chat.showsOfficialMark" in CHATS
    and "(isDark ? UIColor(hex: 0xF2F2F4) : .label)" in CHATS,
    "chat-list title, preview and time must use the Apple Messages hierarchy",
)
require(
    0xF2F2F4 > 0x9C9CA1 > 0x747479 > 0,
    "dark title, preview and time must remain strictly ordered with time weakest",
)
require(
    0x000000 < 0x8E8E93 < 0xC7C7CC,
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
    contrast(0x000000, 0xFFFFFF) > contrast(0x8E8E93, 0xFFFFFF) * 2
    and contrast(0x8E8E93, 0xFFFFFF) > contrast(0xC7C7CC, 0xFFFFFF) * 1.25,
    "light conversation text must keep a measured three-level contrast hierarchy",
)
require(
    contrast(0xF2F2F4, 0x000000) > contrast(0x9C9CA1, 0x000000) * 2
    and contrast(0x9C9CA1, 0x000000) > contrast(0x747479, 0x000000) * 1.25,
    "dark conversation text must keep a measured three-level contrast hierarchy",
)
require(
    "static let avatarSize: CGFloat = 48" in CHATS
    and "static let avatarGap: CGFloat = 12" in CHATS
    and "max(72, (72 + (combinedScale - 1) * 34).rounded())" in ROW
    and "weight: .medium, textStyle: .headline" in ROW,
    "conversation rows must use the tighter avatar grid and one medium title weight",
)
require(
    "private enum OfficialRowVisual" in CHATS
    and "Color(hex: 0x1FAE79)" in CHATS
    and "Color(hex: 0x0E805E)" in CHATS
    and "Color(hex: 0x64D2FF)" in CHATS
    and "Color(hex: 0x2E9BEC)" in CHATS
    and "OfficialRowVisual.weatherSun" in CHATS
    and "PayVisual.tint.opacity(0.20)" in CHATS
    and "UIColor(hex: isDark ? 0x42C693 : 0x137D5B)" in CHATS
    and ".foregroundStyle(OfficialAccountVisual.name)\n                                .lineLimit(1)" not in CHATS
    and CHATS.count(
        ".foregroundStyle(ChatListVisual.ink)\n                                .lineLimit(1)"
    ) >= 2,
    "official and payment rows must use the normal conversation ink hierarchy",
)

print("chats-dark-surface: passed")
