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
SIDEBAR = (ROOT / "Sources" / "AccountSidebarView.swift").read_text(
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
    and "ChatThemeStore.shared.prefersBundledBackground(" in CHAT
    and "func prefersBundledBackground(chatId: String) -> Bool" in THEME
    and "return UserDefaults.standard.object(forKey: key(id)) != nil" in THEME
    and "ChatDefaultWallpaper(preset: ChatTheme.preset)" in CHAT,
    "an explicitly selected theme must show its bundled background before "
    "legacy wallpapers, while choosing a wallpaper clears that selection and "
    "restores local, synced and global wallpaper resolution",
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
    "var body: some View {\n        standardBody\n    }" in BACKGROUND
    and "private var standardBody: some View {\n        Form {" in BACKGROUND
    and ".listStyle(.insetGrouped)" in BACKGROUND
    and 'navigationTitle(Tr(inChat || modal ? "更换壁纸" : "聊天背景"))'
    in BACKGROUND
    and "if inChat || modal {\n            premiumBody" not in BACKGROUND
    and "Picker(\n                    Tr(\"壁纸效果\")" in BACKGROUND
    and ".pickerStyle(.menu)" in BACKGROUND
    and "ForEach(ChatBackgroundEffect.allCases)" in BACKGROUND
    and "wallpaperSwatch(item)" in BACKGROUND,
    "the wallpaper picker must use one native grouped form for every entry "
    "point: preview, source rows, compact swatches, effect menu and photo picker",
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
    and "case .whatsapp: return Color.dyn(0xF8FAFC, 0x0B0C0F)" in THEME
    and "ChatThemeBackdrop(preset: preset ?? .whatsapp)" in SCENE
    and "private func whatsappScene(size: CGSize) -> some View" in SCENE
    and "Color(hex: 0x07080A)" in SCENE
    and "0xEFEAE2" not in THEME,
    "the basic black-and-white theme must use the luminous white/black "
    "canvas instead of a flat fallback",
)
require(
    "Color(hex: 0xFFFFFF)" in SCENE
    and "Color(hex: 0xFAFCFD)" in SCENE
    and "Color(hex: 0xEDF2F6)" in SCENE
    and "Color(hex: 0xB9C9D7).opacity(0.22)" in SCENE
    and "Color(hex: 0x91A8BE).opacity(0.075)" in SCENE
    and "Color(hex: 0x25D366).opacity(dark ? 0.040 : 0.044)" not in SCENE
    and "ChatPaperFiber" not in SCENE
    and "Color.white.opacity(dark ? 0.024 : 0.035)" in SCENE
    and "if resolved == .blackBlur {\n                    ChatMaterialGrainOverlay()" in SCENE
    and "if scheme == .dark {\n                ChatMaterialGrainOverlay()" in SCENE,
    "light wallpapers must stay clear without paper-fibre, grain or a white "
    "wash while explicit blur and the approved dark treatment keep their depth",
)
require(
    "func liquidGlassImage(path: String" in SCENE
    and "private static func renderLiquidGlass(" in SCENE
    and "wallpaper-liquid-glass:" in SCENE
    and '"inputBiasVector": CIVector(x: 0.46, y: 0.48,' in SCENE
    and '"inputRVector": CIVector(x: 0.52, y: 0, z: 0, w: 0)' in SCENE
    and "kCIInputSaturationKey: 0.52" in SCENE
    and "struct ChatLiquidGlassWallpaperImage: View" in SCENE
    and "struct ChatLiquidGlassBackdrop: View" in SCENE
    and "if path.isEmpty || chatBackgroundSolidColor(path) != nil" in SCENE
    and "if ChatTheme.usesClearGlass {\n                ChatLiquidGlassBackdrop(path: backgroundPath)"
    in CHAT
    and "@ObservedObject private var chatTheme = ChatThemeStore.shared" in BACKGROUND
    and "if usesLiquidGlassTheme {\n                ChatLiquidGlassBackdrop(path: immersivePath)"
    in BACKGROUND
    and "if usesLiquidGlassTheme {\n            ChatLiquidGlassBackdrop(path: path)"
    in BACKGROUND
    and "if chatTheme.selected() == .liquidGlass {\n            ChatLiquidGlassBackdrop("
    in SIDEBAR,
    "only the liquid-glass theme may normalize arbitrary wallpapers into a "
    "cached high-luminance cool-neutral optical substrate for its clear "
    "bubbles and near-black ink; chat, picker, preview and sidebar must agree",
)
require(
    "python3 tools/verify-wallpaper-switch.py" in WORKFLOW,
    "wallpaper-off regression must stay in the iOS gate",
)

print("wallpaper-switch: passed")
