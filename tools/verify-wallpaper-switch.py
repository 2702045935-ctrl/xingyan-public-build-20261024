#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
INFO = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
THEME = (ROOT / "Sources" / "ChatThemes.swift").read_text(encoding="utf-8")
SCENE = (ROOT / "Sources" / "ChatWallpaperEffect.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("wallpaper-off verification failed: " + message)


require(
    "private var backgroundPath: String" in CHAT
    and "壁纸入口暂时下线" in CHAT
    and "return \"\"" in CHAT
    and "ChatDefaultWallpaper(preset: ChatTheme.preset)" in CHAT,
    "themes must own the whole chat canvas while wallpaper overrides stay disabled",
)
require(
    "showGroupBg" not in INFO
    and "showChatBg" not in INFO
    and "ChatBackgroundSheet(" not in INFO
    and "设置当前聊天背景" not in INFO,
    "group and direct chat info must not expose the removed wallpaper feature",
)
require(
    "case aurora" in THEME
    and "case porcelain" in THEME
    and "case olive" in THEME
    and "case champagne" in THEME
    and "ForEach(ChatAppearancePreset.allCases)" in THEME,
    "removing wallpapers must leave the expanded complete-theme catalog available",
)
require(
    'case .whatsapp: return Tr("黑白")' in THEME
    and "case .whatsapp: return Color.dyn(0xFFFFFF, 0x000000)" in THEME
    and "Color(hex: 0xFFFFFF), Color(hex: 0xF8F9F8)" in SCENE
    and "Color(hex: 0x000000), Color(hex: 0x050706)" in SCENE
    and "0xEFEAE2" not in THEME,
    "the default light and dark chat canvas must stay pure white and black",
)
require(
    "python3 tools/verify-wallpaper-switch.py" in WORKFLOW,
    "wallpaper-off regression must stay in the iOS gate",
)

print("wallpaper-off: passed")
