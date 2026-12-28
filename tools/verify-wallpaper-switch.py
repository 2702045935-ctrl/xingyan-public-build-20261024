#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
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
    and "        false\n" in THEME
    and "let key = legacyKey(chatId)" in THEME
    and "UserDefaults.standard.removeObject(forKey: key)" in THEME
    and "ChatDefaultWallpaper(preset: ChatTheme.preset)" in CHAT,
    "retired theme selections must be cleared and must never override the "
    "chat's local, synced or global wallpaper",
)
require(
    "private var backgroundEffect: ChatBackgroundEffect" in CHAT
    and "chatBg.effect(chatId: chat.id)" in CHAT
    and "private var wallpaperReadabilityVeil: some View" in CHAT
    and "let original = resolvedBackgroundEffect == .original" in CHAT
    and "let midpoint = max(" in CHAT
    and "let darkVeil = original" in CHAT
    and "let lightVeil = original" in CHAT
    and "wallpaperEffectOverlay" in CHAT
    and "Color.black.opacity(darkVeil)" in CHAT
    and "Color.white.opacity(lightVeil)" in CHAT
    and "case .auto, .original:\n                wallpaperReadabilityVeil" in CHAT,
    "original wallpapers must receive a static tone-aware contrast veil while "
    "blurred wallpapers keep their existing restrained readability layer",
)
require(
    "private var scheme: ColorScheme {\n"
    "        wallpaperAppearanceScheme ?? resolvedSystemScheme\n"
    "    }" in CHAT
    and "private var resolvedSystemScheme: ColorScheme" in CHAT
    and "AppCanvas.isDark(appearance: app.appearance, scheme: systemScheme)" in CHAT
    and "private var wallpaperAppearanceScheme: ColorScheme?" in CHAT
    and "guard !path.isEmpty else { return nil }" in CHAT
    and "case .auto, .blackBlur, .whiteBlur:\n            return nil" in CHAT
    and 'case "solid:black", "solid:white":\n            return nil' in CHAT
    and "backgroundLuminancePath == path" in CHAT
    and "ChatWallpaperMemoryCache.shared.luminance(for: path)" in CHAT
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
        "    }" in CHAT
    and "backgroundLuminancePath = path" in CHAT,
    "automatic, legacy blur and solid surfaces must follow the app theme, "
    "while wallpaper-level ink resolves independently from the sampled top, "
    "middle and bottom luminance for guaranteed contrast",
)
require(
    "case \"solid:white\", \"solid:black\":\n"
    "        return dark ? Color(hex: 0x151517) : Color(hex: 0xF7F7F6)"
    in BACKGROUND
    and 'case "solid:black", "solid:white":\n            return currentScheme'
    in BACKGROUND,
    "solid black and solid white wallpapers must resolve to the active theme "
    "in chat and in the picker preview instead of locking one room dark",
)
require(
    "enum ChatWallpaperTone" in SCENE
    and "static func samples(" in SCENE
    and "func luminance(for path: String) -> Double?" in SCENE
    and "func putLuminance(_ value: Double, for path: String)" in SCENE
    and "cacheWallpaperLuminance(image, path: path)" in BACKGROUND
    and "ChatWallpaperMemoryCache.shared.putLuminance(" in BACKGROUND
    and "private var previewAppearanceScheme: ColorScheme" in BACKGROUND
    and "let currentScheme = AppCanvas.isDark(" in BACKGROUND
    and "case .auto, .blackBlur, .whiteBlur:\n            return currentScheme"
    in BACKGROUND
    and "ChatWallpaperTone.prefersDark(for: luminance)" in BACKGROUND
    and ".environment(\\.colorScheme, appearance)" in BACKGROUND,
    "selected wallpapers must pre-sample their tone off the main thread so "
    "the picker preview and first chat frame already open in the correct "
    "appearance",
)
require(
    "var usesLightSystemInk = false" in CELL
    and "let systemLight = !clearGlass && model.usesLightSystemInk" in CELL
    and "timeLabel.textColor = adaptiveSecondary" in CELL
    and "asrLabel.backgroundColor = clearGlass" in CELL
    and "senderNameUsesLightInk ? \"system-light\" : \"system-dark\"" in CHAT
    and "model.usesLightSystemInk = senderNameUsesLightInk" in CHAT
    and "private var systemPrimaryInk: Color" in CHAT
    and "private var systemSurface: Color" in CHAT
    and ".foregroundColor(systemPrimaryInk.opacity(0.92))" in CHAT,
    "every wallpaper-level chat label must follow the sampled backdrop "
    "luminance in both native and SwiftUI rows, including timestamps, "
    "sender names, receipts, transcription and system notices",
)
require(
    "switch self {\n"
    "        case .auto, .blackBlur, .whiteBlur:\n"
    "            return scheme == .dark ? .blackBlur : .whiteBlur\n"
    "        case .original:\n"
    "            return .original\n"
    "        }" in BACKGROUND
    and "static let selectableCases: [ChatBackgroundEffect] = [.auto, .original]"
    in BACKGROUND
    and "case .blackBlur, .whiteBlur:\n            return .auto" in BACKGROUND
    and "store.effect(chatId: chatId)" in BACKGROUND
    and "func resetEffects()" in BACKGROUND
    and "if path == \"auto\" {\n            store.resetEffects()" in BACKGROUND
    and "ChatBgStore.shared.setEffect(.auto, chatId: chatId)" in BACKGROUND,
    "wallpaper blur and every legacy black/white override must resolve from "
    "the live app appearance, leaving only automatic and original as choices",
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
    and "ForEach(ChatBackgroundEffect.selectableCases)" in BACKGROUND
    and "wallpaperSwatch(item)" in BACKGROUND,
    "the wallpaper picker must use one native grouped form for every entry "
    "point: preview, source rows, compact swatches, effect menu and photo picker",
)
require(
    "case aurora" not in THEME
    and "case porcelain" not in THEME
    and "case olive" not in THEME
    and "case champagne" not in THEME
    and "ForEach(ChatAppearancePreset.allCases)" not in THEME,
    "the wallpaper pipeline must not retain the retired color-theme catalog",
)
require(
    "var canvas: Color { Color.dyn(0xF7F7F6, 0x151517) }" in THEME
    and "case whatsapp" in THEME
    and "ChatThemeBackdrop(preset: preset ?? .whatsapp)" in SCENE
    and "private func whatsappScene(size: CGSize) -> some View" in SCENE
    and "Color(hex: 0x151517)" in SCENE
    and "0xEFEAE2" not in THEME,
    "the basic chat theme must use the soft chat white and 151517 dark "
    "canvas instead of a flat fallback",
)
require(
    "Color(hex: 0xF7F7F6)" in SCENE
    and "Color(hex: 0xF5F5F4)" in SCENE
    and "Color(hex: 0xC6C6CB).opacity(0.11)" in SCENE
    and "Color(hex: 0xAAAAAF).opacity(0.032)" in SCENE
    and "Color(hex: 0x25D366).opacity(dark ? 0.040 : 0.044)" not in SCENE
    and "ChatPaperFiber" not in SCENE
    and "Color.white.opacity(dark ? 0.024 : 0.035)" in SCENE
    and "if resolved == .blackBlur {\n                    ChatMaterialGrainOverlay()" in SCENE
    and "if scheme == .dark {\n                ChatMaterialGrainOverlay()" in SCENE,
    "light wallpapers must stay clear without paper-fibre, grain or a white "
    "wash while explicit blur and the approved dark treatment keep their depth",
)
require(
    "if ChatTheme.usesClearGlass {\n                ChatLiquidGlassBackdrop("
    not in CHAT
    and "if usesLiquidGlassTheme {" not in BACKGROUND
    and "usesLiquidGlassTheme" not in BACKGROUND
    and "chatTheme.selected() == .liquidGlass" not in SIDEBAR
    and "chatTheme.selected() == .liquidGlass" not in SCENE
    and "ChatThemePickerView" not in THEME,
    "retired liquid-glass branches must not intercept the wallpaper pipeline "
    "in chat, picker or sidebar",
)
require(
    "python3 tools/verify-wallpaper-switch.py" in WORKFLOW,
    "wallpaper-off regression must stay in the iOS gate",
)

print("wallpaper-switch: passed")
