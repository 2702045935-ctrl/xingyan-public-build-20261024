#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
THEME = (ROOT / "Sources" / "ChatThemes.swift").read_text(encoding="utf-8")
SCENE = (ROOT / "Sources" / "ChatWallpaperEffect.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
INFO = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
BACKGROUND = (ROOT / "Sources" / "ChatBackgroundSheet.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat theme page verification failed: " + message)


require(
    THEME.count("    case ") == 1
    and "enum ChatAppearancePreset: String" in THEME
    and "case whatsapp" in THEME
    and "private func whatsappScene(size: CGSize) -> some View" in SCENE
    and "whatsappScene(size: size)" in SCENE
    and "switch preset {" not in SCENE,
    "chat appearance must expose only the black-and-white system canvas",
)
require(
    "struct ChatThemePickerView" not in THEME
    and "ChatThemeMiniature" not in THEME
    and "ChatThemePreviewChat" not in THEME
    and "聊天主题" not in INFO
    and "ChatThemePickerView" not in INFO
    and "showGroupTheme" not in INFO
    and "showChatTheme" not in INFO,
    "colored theme picker and decorative previews must be removed from chat info",
)
require(
    "func activate(_ chatId: String)" in THEME
    and "removeLegacySelection(chatId)" in THEME
    and "func refresh(_ chatId: String)" in THEME
    and "let key = legacyKey(chatId)" in THEME
    and "UserDefaults.standard.removeObject(forKey: key)" in THEME
    and "func selected(chatId: String = \"\") -> ChatAppearancePreset" in THEME
    and "        .whatsapp\n" in THEME
    and "func prefersBundledBackground(chatId: String) -> Bool" in THEME
    and "        false\n" in THEME,
    "legacy colored selections must migrate to black-and-white and must not "
    "override wallpapers",
)
require(
    "var canvas: Color { Color.dyn(0xE5E5EA, 0x000000) }" in THEME
    and "var panel: Color { Color.dyn(0xF2F2F7, 0x1C1C1E) }" in THEME
    and "Color(hex: 0xE5E5EA)" in SCENE
    and "Color(hex: 0x000000)" in SCENE
    and "static var usesClearGlass: Bool { false }" in CHAT
    and "ChatDefaultWallpaper(preset: ChatTheme.preset)" in CHAT,
    "the remaining chat appearance must use a clearly separated Apple-style "
    "light gray "
    "canvas so pure-white received bubbles separate without borders, while "
    "dark stays Messages black with no clear-glass branch",
)
require(
    "title: Tr(\"更换壁纸\")" in INFO
    and "ChatBackgroundSheet(chatId: chat.id, modal: true)" in INFO
    and "case blackBlur" not in BACKGROUND
    and "case whiteBlur" not in BACKGROUND
    and "static let selectableCases: [ChatBackgroundEffect] = allCases" in BACKGROUND
    and "func resolved(for _: ColorScheme) -> ChatBackgroundEffect {\n        .original\n    }"
    in BACKGROUND
    and '"blackBlur", "whiteBlur":\n            return .auto' in BACKGROUND,
    "wallpaper selection must keep only Auto and original image; legacy "
    "black/white blur settings must migrate to Auto without blur rendering",
)
require(
    "case liquidGlass" not in THEME
    and "case aurora" not in THEME
    and "case porcelain" not in THEME
    and "case olive" not in THEME
    and "case champagne" not in THEME
    and "ForEach(ChatAppearancePreset.allCases)" not in THEME,
    "the retired color-theme catalog must not return",
)
theme_init_start = CHAT.index("init(chat: Chat,")
theme_init_end = CHAT.index("@EnvironmentObject var app", theme_init_start)
theme_task_start = CHAT.index(".task(id: chat.id)")
require(
    "ChatThemeStore.shared.activate" not in CHAT[
        theme_init_start:theme_init_end
    ]
    and "ChatThemeStore.shared.activate(chat.id)" in CHAT[
        theme_task_start:theme_task_start + 220
    ]
    and "if currentPreset != .whatsapp" in THEME
    and "currentPreset = .whatsapp\n            version &+= 1" in THEME,
    "activating a chat must not publish from view initialization; a fixed "
    "theme only bumps version when the rendered preset actually changes",
)
require(
    "python3 tools/verify-chat-theme-page.py" in WORKFLOW,
    "the retired theme page regression must stay in the iOS gate",
)

print("chat-theme-page: passed")
