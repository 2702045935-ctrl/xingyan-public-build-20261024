#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
NATIVE_LIST = (ROOT / "Sources" / "NativeStaticList.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat chrome contrast verification failed: " + message)


require(
    "private struct NativeChatFrostedEdgeMaterial" not in CHAT
    and "private struct ChatFrostedEdgeMask" not in CHAT
    and "ChatFrostedEdgeMask(edge: .bottom" not in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "private struct ChatHeaderGlassGroup" not in CHAT
    and "NativeFrostedHeaderMaterial(chrome: prominent)" not in CHAT
    and "private var messagesChatHeader: some View" in CHAT
    and "return ZStack(alignment: .top)" in CHAT
    and "messagesChatAvatar" in CHAT
    and "foregroundStyle(adaptiveTopAccent)" in CHAT
    and "Image(systemName: \"ellipsis\")" in CHAT
    and "adaptiveTopGlyphShadow" not in CHAT
    and "adaptiveTopOutline" not in CHAT
    and ".shadow(color: adaptiveTopGlyphShadow" not in CHAT
    and "ChatTopGlassBackdrop" not in CHAT
    and "ChatImmersiveEdgeMask" not in CHAT
    and "ChatMaterialGrainOverlay()" not in CHAT,
    "the Messages-style header must use direct native controls on the "
    "transparent canvas instead of the retired floating glass capsules",
)
require(
    "private var composerPlusButton: some View" in CHAT
    and "shape: AnyShape(composerDockShape)" in CHAT
    and "interactive: true" in CHAT
    and "shape: AnyShape(Circle())" in CHAT
    and "ChatEmojiPanelMaterial" in (
        ROOT / "Sources" / "Panels.swift"
    ).read_text(encoding="utf-8")
    and "showsEdge: true" in (
        ROOT / "Sources" / "Panels.swift"
    ).read_text(encoding="utf-8")
    and "scheme == .dark" in (
        ROOT / "Sources" / "Panels.swift"
    ).read_text(encoding="utf-8")
    and "NativeComposerFrostedMaterial()" not in CHAT
    and "if panel != .none && !(panel == .emoji && emojiPanelExpanded)"
    not in CHAT,
    "the Messages-style input dock and standalone plus control must float "
    "on matching wallpaper-aware ultra-thin frosted surfaces",
)
require(
    "private var chatTopNavigation: AnyView" in CHAT
    and "return AnyView(messagesChatHeader)" in CHAT
    and "ChatTheme.usesClearGlass ? .light : scheme" in CHAT
    and ".background {\n"
        "                NativeUltraThinFrostedSurface(showsEdge: false)\n"
        "                    .ignoresSafeArea(edges: .top)\n"
        "            }" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "ChatFrostedEdgeMask(edge: .bottom" not in CHAT,
    "the chat page must route to the Messages-style header and its single "
    "ultra-thin frosted layer must cover the status-bar time region",
)
require(
    "private var wallpaperAppearanceScheme: ColorScheme?" in CHAT
    and "return Self.prefersLightInk(for: luminance) ? .dark : .light" in CHAT
    and "private var wallpaperContrastUsesLightInk: Bool?" in CHAT
    and "private var wallpaperTopContrastUsesLightInk: Bool?" in CHAT
    and "private var wallpaperBottomContrastUsesLightInk: Bool?" in CHAT
    and "private var senderNameUsesLightInk: Bool {\n"
        "        wallpaperContrastUsesLightInk ?? (scheme == .dark)\n"
        "    }" in CHAT
    and "private var composerUsesLightInk: Bool {\n"
        "        wallpaperBottomContrastUsesLightInk ?? (scheme == .dark)\n"
        "    }" in CHAT
    and "private var topBarUsesLightInk: Bool {\n"
        "        wallpaperTopContrastUsesLightInk ?? (scheme == .dark)\n"
        "    }" in CHAT,
    "wallpaper luminance must drive sender, top and composer ink "
    "independently so every wallpaper region keeps system contrast",
)
require(
    "private var messagesChatHeader: some View" in CHAT
    and "if let back = navBackAction" in CHAT
    and "Image(systemName: \"video\")" in CHAT
    and "Image(systemName: \"phone\")" in CHAT
    and "ChatHeaderMoreGlyph(ink: adaptiveTopInk)" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and ".glassEffect(" not in CHAT,
    "the Messages header must keep back, centered identity, calls and the "
    "native overflow menu without a glass effect wrapper",
)
require(
    "? Color.white.opacity(0.88)\n            : Color(hex: 0x343A3E)" in CHAT
    and "NativeMediaGlassSurface(" in CHAT
    and "struct ChatEmojiPanelMaterial" in PANELS
    and "NativeUltraThinFrostedSurface(" in PANELS
    and "composerUtilityInk.opacity(0.78)" in CHAT,
    "composer controls must use contrast-selected ink on one ultra-thin "
    "frosted native bar",
)
header = CHAT.split("private var messagesChatHeader: some View", 1)[1].split(
    "private var chatTopNavigation: AnyView", 1
)[0]
require(
    "return ZStack(alignment: .top)" in header
    and "messagesChatAvatar" in header
    and "if let badge = leftUnreadBadge" in header
    and "adaptiveTopAccent" in header
    and "ChatChromeMetrics.messagesHeaderMinHeight" in header
    and "let groupCount = isGroup && liveGroupMemberCount > 0" in header
    and "groupMemberCountCopy(groupCount)" in header
    and 'let title = cleanedTitle.isEmpty ? Tr("会话") : cleanedTitle' in header
    and "Text(title)" in header
    and ".minimumScaleFactor(0.88)" in header
    and "Text(messagesChatSubtitle)" in header
    and ".minimumScaleFactor(0.86)" in header
    and ".monospacedDigit()" in header
    and "if loadingAllGroupHistory {\n            return Tr(\"正在同步全部消息…\")"
    in CHAT
    and "ChatHeaderMoreGlyph(ink: adaptiveTopInk)" in header
    and "ChatHeaderGlassGroup" not in header
    and "ChatHeaderNavigationLayout" not in CHAT
    and "HStack(spacing: 0)" in header
    and "Spacer(minLength: 0)" in header
    and "leftUnreadBadge" in header,
    "the Messages header must reproduce the compact top action row with a "
    "centered 50pt identity stack, blue back count and native overflow glyph",
)
require(
    "python3 tools/verify-chat-chrome-contrast.py" in WORKFLOW,
    "chat chrome contrast regression must run in the iOS gate",
)
require(
    "static let timeInk = Color.dyn(0x62666D, 0xAEAEB2)" in CHAT
    and CELL.count("UIColor(ChatTheme.secondary)") >= 8
    and "let systemLight = !clearGlass && model.usesLightSystemInk" in CELL
    and "timeLabel.textColor = adaptiveSecondary" in CELL
    and "timeLabel.textColor = clearGlass\n"
        "            ? UIColor(hex: 0x0A0B0C).withAlphaComponent(0.52)\n"
        "            : (dark\n"
        "                ? UIColor.white.withAlphaComponent(0.78)\n"
        "                : UIColor(hex: 0x60666D))" in CELL
    and "let materialDark = ChatTheme.usesClearGlass" in CELL
    and "model?.usesLightSystemInk" in CELL
    and "secondaryLabel" not in CELL
    and "tertiaryLabel" not in CELL,
    "chat timestamps, delivery states, sender names and secondary card copy "
    "must use the readable theme secondary ink instead of faint system labels",
)

print("chat-chrome-contrast: passed")
