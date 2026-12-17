#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
INFO = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
THEME = (ROOT / "Sources" / "ChatThemes.swift").read_text(encoding="utf-8")
SCENE = (ROOT / "Sources" / "ChatWallpaperEffect.swift").read_text(encoding="utf-8")
BACKGROUND = (ROOT / "Sources" / "ChatBackgroundSheet.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("wallpaper-switch verification failed: " + message)


require(
    "private var backgroundPath: String" in CHAT
    and "壁纸入口暂时下线" not in CHAT
    and "let local = ChatBgStore.shared.get(chat.id)" in CHAT
    and "effectiveGlobalChatBackground(app.me?.chatBackground)" in CHAT
    and "ChatDefaultWallpaper(preset: ChatTheme.preset)" in CHAT,
    "custom wallpapers must resolve per chat, then global, then fall back to "
    "the complete theme canvas",
)
require(
    "private var backgroundEffect: ChatBackgroundEffect" in CHAT
    and "chatBg.effect(chatId: chat.id)" in CHAT
    and "private var wallpaperReadabilityVeil: some View" in CHAT
    and "let darkVeil = dark" in CHAT
    and "let lightVeil = dark" in CHAT
    and "wallpaperEffectOverlay" in CHAT
    and "Color.black.opacity(darkVeil)" in CHAT
    and "Color.white.opacity(lightVeil)" in CHAT,
    "wallpaper effects must follow the user's light/dark choice and keep a "
    "static readability veil over every image",
)
require(
    "self == .auto ? .original : self" in BACKGROUND
    and "store.effect(chatId: chatId)" in BACKGROUND,
    "automatic wallpaper rendering must preserve the original image and keep "
    "the picker preview on the same user-selected effect",
)
require(
    "case aurora" in THEME
    and "case porcelain" in THEME
    and "case olive" in THEME
    and "case champagne" in THEME
    and "ForEach(ChatAppearancePreset.allCases)" in THEME,
    "enabling wallpapers must keep the complete theme catalog available",
)
require(
    'case .whatsapp: return Tr("黑白")' in THEME
    and "case .whatsapp: return Color.dyn(0xFFFFFF, 0x151517)" in THEME
    and "preset == .whatsapp && scheme == .dark" in SCENE
    and "Color(hex: 0x151517)" in SCENE
    and "0xEFEAE2" not in THEME,
    "the default light canvas stays white and the dark canvas stays #151517",
)
require(
    "python3 tools/verify-wallpaper-switch.py" in WORKFLOW,
    "wallpaper-off regression must stay in the iOS gate",
)

print("wallpaper-switch: passed")
