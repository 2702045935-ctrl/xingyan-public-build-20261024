#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
INFO = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat info layout verification failed: " + message)


require(
    "enum ChatInfoLayout" in MAIN
    and "static let pageInset: CGFloat = 16" in MAIN
    and "static let contentInset: CGFloat = 16" in MAIN
    and "static let cardRadius: CGFloat = 18" in MAIN
    and "static let rowMinHeight: CGFloat = 52" in MAIN
    and "static let iconTileSize: CGFloat = 30" in MAIN
    and "static let dividerInset: CGFloat = 58" in MAIN
    and "static let heroAvatarSize: CGFloat = 76" in MAIN
    and "static let heroAvatarRadius: CGFloat = 38" in MAIN
    and "ChatInfoLayout.cardRadius" in MAIN
    and "ChatInfoLayout.cardBottomSpacing" in MAIN,
    "chat info must share one central system metrics contract",
)
require(
    "NativeStaticItem(id: \"chat-settings-title\"" in INFO
    and "NativeStaticItem(id: \"tools-title\"" in INFO
    and 'ChatInfoSectionTitle(index: "03", text: Tr("群工具"))' in INFO
    and "private var directInfoNativeItems" in INFO,
    "chat info must use stable native section grouping",
)
console = INFO[
    INFO.index("private struct InfoConsoleSurface"):
    INFO.index("private struct InfoConsoleButton")
]
require(
    "private struct InfoConsoleSurface: View" in INFO
    and "private struct InfoSignalAvatar<Content: View>: View" in INFO
    and "private struct InfoConsoleButton: View" in INFO
    and "InfoConsoleSurface()" in INFO
    and "InfoSignalAvatar(" in INFO
    and "InfoConsoleButton(" in INFO
    and "clipShape(Circle())" in INFO
    and "Color(uiColor: .systemBlue)" in INFO
    and ".trim(from: 0.06, to: 0.34)" not in console
    and "withAnimation(.easeOut(duration: 0.42))" not in console
    and "RadialGradient(" not in console
    and "Text(index)" not in INFO
    and "design: .monospaced" not in INFO,
    "chat info must use clean iMessage system tiles, a flat circular avatar "
    "and unnumbered section groups",
)
require(
    "ChatInfoLayout.heroAvatarSize" in INFO
    and "ChatInfoLayout.heroAvatarRadius" in INFO
    and "Image(systemName: \"qrcode\")" in INFO
    and "private var headCard" in INFO
    and "private var peerCard" in INFO
    and "ZStack(alignment: .topTrailing)" in INFO
    and "VStack(spacing: 10)" in INFO
    and "22,\n                            .semibold" in INFO
    and "multilineTextAlignment(.center)" in INFO
    and "NativeUltraThinFrostedSurface(\n"
        "                                shape: AnyShape(Circle()),\n"
        "                                showsEdge: true" in INFO
    and "NativeUltraThinFrostedSurface(\n"
        "                        shape: AnyShape(Circle()),\n"
        "                        showsEdge: true" in INFO
    and "GroupAvatarMosaic(" in INFO
    and "sphereIntensity: 0" in INFO,
    "group and direct identity headers must use one centered iOS 27 identity "
    "hero, compact flat avatar geometry and native frosted icon controls",
)
require(
    INFO.count(".padding(.horizontal, ChatInfoLayout.pageInset)") >= 16
    and "infoCard.padding(.horizontal, ChatInfoLayout.pageInset)" in INFO
    and "switchCard.padding(.horizontal, ChatInfoLayout.pageInset)" in INFO
    and "toolCard.padding(.horizontal, ChatInfoLayout.pageInset)" in INFO,
    "direct and group sections must share the same 16pt page gutter",
)
require(
    ".padding(.horizontal, ChatInfoLayout.contentInset)" in INFO
    and ".padding(.top, 16)" in INFO
    and "ChatInfoLayout.rowMinHeight" in INFO
    and "ChatInfoLayout.iconTileSize" in INFO
    and "ChatInfoLayout.dividerInset" in INFO
    and INFO.count("ChatInfoDivider(inset: ChatInfoLayout.dividerInset)") >= 12
    and "private struct ChatInfoDivider: View" in INFO
    and "var inset: CGFloat = ChatInfoLayout.contentInset" in INFO,
    "section headers, rows, icon tiles and dividers must share one baseline grid",
)
require(
    "private func memberActionTile(" in INFO
    and "symbol: \"ellipsis\"" in INFO
    and "symbol: \"plus\"" in INFO
    and "ChatInfoLayout.cardRadius" in INFO,
    "member actions and grouped cards must share one tile and radius language",
)
require(
    "private struct ChatInfoDangerRow" in INFO
    and ".frame(height: ChatInfoLayout.rowMinHeight)" in INFO
    and "buttonStyle(MenuPressStyle())" in INFO,
    "destructive actions must stay isolated on the same row rhythm",
)
require(
    "聊天主题" not in INFO
    and "ChatThemePickerView" not in INFO
    and "showGroupTheme" not in INFO
    and "showChatTheme" not in INFO,
    "chat info must expose only wallpaper controls after theme retirement",
)
require(
    "python3 tools/verify-chat-info-layout.py" in WORKFLOW,
    "chat info visual hierarchy regression must run in the iOS gate",
)

print("chat-info-layout: passed")
