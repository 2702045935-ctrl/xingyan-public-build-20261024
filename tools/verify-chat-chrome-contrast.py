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
    and "private struct ChatHeaderGlassGroup" in CHAT
    and "var prominent = false" in CHAT
    and "showsEdge: true,\n                    clear: !prominent" in CHAT
    and "lightInk: topBarUsesLightInk,\n                    prominent: true" in CHAT
    and "tint: scheme == .dark\n                        ? Color.black.opacity(prominent ? 0.36 : 0.29)" in CHAT
    and "Color(hex: 0x111813).opacity(0.09)" in CHAT
    and "ChatTopGlassBackdrop" not in CHAT
    and "ChatImmersiveEdgeMask" not in CHAT
    and "ChatMaterialGrainOverlay()" not in CHAT,
    "chat header controls must float on one native clear glass surface",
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
    and "return AnyView(whatsAppChatHeader)" in CHAT
    and ".environment(\\.colorScheme, lightInk ? .dark : .light)" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "ChatFrostedEdgeMask(edge: .bottom" not in CHAT,
    "the chat header must use native control fills and the Messages-style top rail",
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
    "private struct ChatHeaderGlassGroup" in CHAT
    and "private var whatsAppChatHeader: some View" in CHAT
    and "if let back = navBackAction" in CHAT
    and "Image(systemName: \"video\")" in CHAT
    and "Image(systemName: \"phone\")" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and ".glassEffect(" not in CHAT,
    "chat header must restore the original back, title, call and menu controls",
)
require(
    "? Color.white.opacity(0.88)\n            : Color(hex: 0x343A3E)" in CHAT
    and "NativeMediaGlassSurface(" in CHAT
    and "struct ChatEmojiPanelMaterial" in PANELS
    and "clear: true" in PANELS
    and "composerUtilityInk.opacity(0.78)" in CHAT,
    "composer controls must use contrast-selected ink on one clear native glass bar",
)
header = CHAT.split("private var whatsAppChatHeader: some View", 1)[1].split(
    "private var chatTopNavigation: AnyView", 1
)[0]
require(
    "return ChatHeaderNavigationLayout(" in header
    and "spacing: ChatChromeMetrics.headerSpacing" in header
    and "centerMaxWidth: ChatChromeMetrics.headerCenterMaxWidth" in header
    and "private struct ChatHeaderNavigationLayout: Layout" in CHAT
    and "let idealCenterX = (size.width - center.width) / 2" in CHAT
    and "let minimumCenterX = leading.width + spacing" in CHAT
    and "let maximumCenterX = size.width - trailing.width" in CHAT
    and "- spacing - center.width" in CHAT
    and "let groupCount = isGroup && liveGroupMemberCount > 0" in header
    and "groupMemberCountCopy(groupCount)" in header
    and 'let title = cleanedTitle.isEmpty ? Tr("会话") : cleanedTitle' in header
    and "Text(title)" in header
    and ".minimumScaleFactor(0.88)" in header
    and "Text(whatsAppChatSubtitle)" in header
    and ".minimumScaleFactor(0.86)" in header
    and ".monospacedDigit()" in header
    and "if loadingAllGroupHistory {\n            return Tr(\"正在同步全部消息…\")"
    in CHAT
    and "ChatHeaderMoreGlyph(ink: adaptiveTopInk)" in header
    and header.count("ChatHeaderGlassGroup") == 3
    and "Spacer(minLength:" not in header
    and "ZStack {" not in header
    and ".frame(maxWidth: 220)" not in header
    and ".frame(maxWidth: 126)" not in header,
    "the chat header must follow the native navigation-bar collision layout: "
    "centre the identity whenever possible, preserve 8pt control gaps and "
    "44pt side rails, keep the member count on the subtitle line and use "
    "overflow dots",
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
