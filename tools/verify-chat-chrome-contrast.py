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
    and "Image(systemName: \"video\")" in CHAT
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
    "on matching wallpaper-aware clear native glass surfaces",
)
require(
    "private var chatTopNavigation: AnyView" in CHAT
    and "return AnyView(messagesChatHeader)" in CHAT
    and "ChatTheme.usesClearGlass ? .light : scheme" in CHAT
    and ".background {\n"
        "                if L.width <= L.height {\n"
        "                    NativeTopBlurMask(\n"
        "                        active: selectMode\n"
        "                            || chatHeaderBlurProgress > 0.001,\n"
        "                        progress: selectMode\n"
        "                            ? 1\n"
        "                            : CGFloat(chatHeaderBlurProgress),\n"
        "                        sameBaseVeil: false\n"
        "                    )\n"
        "                        .ignoresSafeArea(edges: .top)\n"
        "                }\n"
        "            }" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "ChatFrostedEdgeMask(edge: .bottom" not in CHAT,
    "the chat page must route to the native Messages-style header with a "
    "progressive scroll-driven blur that reaches the top safe area in "
    "portrait while landscape keeps compact glass controls only",
)
require(
    "private var wallpaperAppearanceScheme: ColorScheme?" in CHAT
    and "return Self.prefersLightInk(for: luminance) ? .dark : .light" in CHAT
    and "private var composerUsesLightInk: Bool {\n        scheme == .dark\n    }" in CHAT
    and "private var topBarUsesLightInk: Bool {\n        scheme == .dark\n    }" in CHAT,
    "one sampled wallpaper appearance must drive the whole chat chrome so "
    "the top rail, bubbles, system ink and composer never split themes",
)
require(
    "private var messagesChatHeader: some View" in CHAT
    and "if let back = navBackAction" in CHAT
    and "Image(systemName: \"video\")" in CHAT
    and 'systemImage: "phone"' in CHAT
    and "startRealCall(video: true)" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and ".glassEffect(" not in CHAT,
    "the iMessage header must keep glass back and video controls with "
    "secondary actions in a native context menu",
)
require(
    "? Color.white.opacity(0.88)\n            : Color(uiColor: .secondaryLabel)" in CHAT
    and "NativeMediaGlassSurface(" in CHAT
    and "struct ChatEmojiPanelMaterial" in PANELS
    and "NativeUltraThinFrostedSurface(" in PANELS
    and "composerUtilityInk.opacity(0.78)" in CHAT,
    "composer controls must use contrast-selected ink on one native iOS 27 glass bar",
)
header = CHAT.split("private var messagesChatHeader: some View", 1)[1].split(
    "private var chatTopNavigation: AnyView", 1
)[0]
require(
    "return ZStack(alignment: .top)" in header
    and "messagesChatAvatar" in header
    and "messagesBackUnreadControl(action: back)" in header
    and "adaptiveTopAccent" in header
    and "ChatChromeMetrics.messagesHeaderMinHeight" in header
    and "let groupCount = isGroup && liveGroupMemberCount > 0" in header
    and "groupMemberCountCopy(groupCount)" in header
    and 'let title = cleanedTitle.isEmpty ? Tr("会话") : cleanedTitle' in header
    and "Text(title)" in header
    and "Image(systemName: \"video\")" in header
    and "foregroundStyle(adaptiveTopAccent)" in header
    and "NativeUltraThinFrostedSurface(" in header
    and "showsEdge: true" in header
    and "if isPeerTyping" in header
    and "ChatHeaderMoreGlyph(ink: adaptiveTopInk)" not in header
    and "messagesIdentityGlass(" in header
    and "shape: AnyShape(\n"
        "                                Capsule(style: .continuous)\n"
        "                            )" in header
    and "Text(messagesChatSubtitle)" not in header
    and "ChatHeaderGlassGroup" not in header
    and "ChatHeaderNavigationLayout" not in CHAT
    and "HStack(spacing: 0)" in header
    and "Spacer(minLength: 0)" in header,
    "the native iOS 27 Messages header must use monochrome glass back/video "
    "controls and one centered 48pt portrait above a separate interactive glass "
    "name capsule with 15pt name and typing state",
)
require(
    "python3 tools/verify-chat-chrome-contrast.py" in WORKFLOW,
    "chat chrome contrast regression must run in the iOS gate",
)
unread = CHAT.split("private func messagesBackUnreadControl(", 1)[1].split(
    "private func showTime(",
    1,
)[0]
require(
    "HStack(spacing: 0)" in unread
    and "Image(systemName: \"chevron.left\")" in unread
    and "Text(UnreadBadgeText.value(count))" in unread
    and "messagesIdentityGlass(" in unread
    and "Capsule(style: .continuous)" in unread
    and ".appleNumericTextTransition()" in unread
    and "if #available(iOS 17.0, *)" in CHAT
    and ".contentTransition(.numericText())" in CHAT
    and "ChatHeaderButtonStyle(ink: adaptiveTopInk)" in unread
    and "clearVisibleUnreadProgress()" in unread
    and "scrollTick += 1" in unread
    and "value: count" in unread,
    "chat back and unread count must share one adaptive Messages glass "
    "capsule with an iOS 17+ numeric spring transition and an iOS 16-safe "
    "fallback while preserving both the back action and real jump-to-unread "
    "behavior",
)
require(
    "static let timeInk = Color.dyn(0x62666D, 0xAEAEB2)" in CHAT
    and CELL.count("UIColor(ChatTheme.secondary)") >= 8
    and "let systemLight = !clearGlass && model.usesLightSystemInk" in CELL
    and "timeLabel.textColor = adaptiveSecondary" in CELL
    and "timeLabel.textColor = clearGlass\n"
        "            ? UIColor(hex: 0x0A0B0C).withAlphaComponent(0.52)\n"
        "            : (dark\n"
        "                ? UIColor.white.withAlphaComponent(0.94)\n"
        "                : UIColor(hex: 0x24282E))" in CELL
    and "let materialDark = ChatTheme.usesClearGlass" in CELL
    and "model?.usesLightSystemInk" in CELL
    and "secondaryLabel" not in CELL
    and "tertiaryLabel" not in CELL,
    "chat timestamps, delivery states, sender names and secondary card copy "
    "must use the readable theme secondary ink instead of faint system labels",
)

print("chat-chrome-contrast: passed")
