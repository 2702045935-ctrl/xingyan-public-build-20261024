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
    and "app.me?.chatBackgrounds?[chat.id]" in CHAT
    and "effectiveGlobalChatBackground(app.me?.chatBackground)" in CHAT
    and "ChatDefaultWallpaper(preset: ChatTheme.preset)" in CHAT,
    "custom wallpapers must resolve local per-chat, then synced per-chat, then "
    "global, then fall back to the complete theme canvas",
)
require(
    "private var backgroundEffect: ChatBackgroundEffect" in CHAT
    and "chatBg.effect(chatId: chat.id)" in CHAT
    and "private var wallpaperReadabilityVeil: some View" in CHAT
    and "let darkVeil = dark" in CHAT
    and "let lightVeil = dark" in CHAT
    and "wallpaperEffectOverlay" in CHAT
    and "Color.black.opacity(darkVeil)" in CHAT
    and "Color.white.opacity(lightVeil)" in CHAT
    and "case .auto, .original:\n                Color.clear" in CHAT,
    "wallpaper effects must follow the user's light/dark choice and keep a "
    "static readability veil only for explicit blur effects while original "
    "wallpapers stay unfiltered",
)
require(
    "self == .auto ? .original : self" in BACKGROUND
    and "store.effect(chatId: chatId)" in BACKGROUND,
    "automatic wallpaper rendering must preserve the original image and keep "
    "the picker preview on the same user-selected effect",
)
require(
    "func canonicalChatBackgroundReference(_ raw: String) -> String" in BACKGROUND
    and 'lower.hasPrefix("http://")' in BACKGROUND
    and 'lower.hasPrefix("https://")' in BACKGROUND
    and 'components.path.range(of: "/uploads/")' in BACKGROUND
    and 'return "/uploads/" + name' in BACKGROUND
    and "let clean = normalizedChatBackground(value)" in BACKGROUND
    and "if clean.isEmpty || clean == \"auto\"" in BACKGROUND,
    "wallpapers must canonicalize signed media URLs before persisting them "
    "and must not keep stale signed references in UserDefaults",
)
require(
    "if path.hasPrefix(\"local-bg-\")" in BACKGROUND
    and "LocalStore.keep(path, data: data)" in BACKGROUND
    and "if let data = image.pngData()" in BACKGROUND
    and '|| path.hasPrefix("/uploads/")' in BACKGROUND
    and "image.resizedJPEG(maxSide: 3200" not in BACKGROUND,
    "the cropped wallpaper must be kept locally as the exact lossless pixel "
    "result for both local and synced references",
)
require(
    INFO.count('title: Tr("更换壁纸")') == 2
    and INFO.count("ChatBackgroundSheet(chatId: chat.id, modal: true)") == 2
    and "showChatBackground = true" in INFO
    and "final class ChatWallpaperMemoryCache" in SCENE
    and "usesWallpaperCache: true" in CHAT
    and "usesWallpaperCache: true" in BACKGROUND
    and "ChatWallpaperMemoryCache.shared.put(path, image)" in BACKGROUND,
    "direct and group chat info must expose per-chat wallpaper selection, "
    "and applied wallpapers must stay pinned for immediate local display",
)
require(
    "private var premiumBody: some View" in BACKGROUND
    and "premiumHeroPreview" in BACKGROUND
    and "premiumQuickActions" in BACKGROUND
    and "premiumSourceCard" in BACKGROUND
    and "premiumEffectGrid" in BACKGROUND
    and 'ForEach(ChatBackgroundEffect.allCases)' in BACKGROUND
    and 'navigationTitle(Tr("更换壁纸"))' in BACKGROUND
    and "NativeMediaGlassSurface(" in BACKGROUND,
    "the in-chat wallpaper picker must use the immersive preview, quick "
    "actions, grouped source card, effect grid and native glass controls",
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
    "Color(hex: 0xFDFDFB)" in SCENE
    and "Color(hex: 0xF8F9F6)" in SCENE
    and "Color(hex: 0xEEF1ED)" in SCENE
    and "Color(hex: 0xD7E7E4).opacity(0.52)" in SCENE
    and "Color(hex: 0x25D366).opacity(dark ? 0.040 : 0.044)" in SCENE
    and "ChatPaperFiber" not in SCENE
    and "Color.white.opacity(dark ? 0.024 : 0.035)" in SCENE
    and "if resolved == .blackBlur {\n                    ChatMaterialGrainOverlay()" in SCENE
    and "if scheme == .dark {\n                    ChatMaterialGrainOverlay()" in SCENE,
    "light wallpapers must stay clear without paper-fibre, grain or a white "
    "wash while explicit blur and the approved dark treatment keep their depth",
)
require(
    "python3 tools/verify-wallpaper-switch.py" in WORKFLOW,
    "wallpaper-off regression must stay in the iOS gate",
)

print("wallpaper-switch: passed")
