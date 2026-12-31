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
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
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
    and "wallpaperEffectOverlay" not in CHAT
    and "private var wallpaperReadabilityVeil" not in CHAT
    and "ChatWallpaperEffectImage(" not in CHAT
    and "RemoteImage(path: backgroundPath" in CHAT,
    "wallpaper effects must render original images without any black/white "
    "readability veil or blur treatment",
)
require(
    "private var scheme: ColorScheme {\n"
    "        if festivalOccasion?.kind == .winter {\n"
    "            return .dark\n"
    "        }\n"
    "        return wallpaperAppearanceScheme ?? resolvedSystemScheme\n"
    "    }" in CHAT
    and "private var resolvedSystemScheme: ColorScheme" in CHAT
    and "AppCanvas.isDark(appearance: app.appearance, scheme: systemScheme)" in CHAT
    and "private var wallpaperAppearanceScheme: ColorScheme?" in CHAT
    and "guard !path.isEmpty else { return nil }" in CHAT
    and "switch backgroundEffect" not in CHAT
    and 'case "solid:black", "solid:white":\n            return nil' in CHAT
    and "backgroundLuminancePath == path" in CHAT
    and "ChatWallpaperMemoryCache.shared.luminance(for: path)" in CHAT
    and "return Self.prefersLightInk(for: luminance) ? .dark : .light" in CHAT
    and "private var senderNameUsesLightInk: Bool {\n"
        "        scheme == .dark\n    }" in CHAT
    and "private var composerUsesLightInk: Bool {\n"
        "        scheme == .dark\n    }" in CHAT
    and "private var topBarUsesLightInk: Bool {\n"
        "        scheme == .dark\n    }" in CHAT
    and "backgroundLuminancePath = path" in CHAT,
    "solid black/white and the default canvas must follow the app's explicit "
    "light/dark selection, while every custom photograph must sample its own "
    "luminance to choose contrast-safe system ink",
)
require(
    "case \"solid:white\", \"solid:black\":\n"
    "        return dark ? Color(hex: 0x151517) : Color(hex: 0xFFFFFF)"
    in BACKGROUND
    and 'case "solid:black", "solid:white":\n            return currentScheme'
    in BACKGROUND,
    "solid black and solid white wallpapers must resolve to the active theme "
    "in chat and in the picker preview instead of locking one room dark",
)
require(
    "solid:#0A84FF" in BACKGROUND
    and "solid:#5E5CE6" in BACKGROUND
    and "solid:#BF5AF2" in BACKGROUND
    and "solid:#FF375F" in BACKGROUND
    and '"solid:#"' in BACKGROUND
    and "private var customWallpaperColor: Color" in BACKGROUND
    and "private var customWallpaperPath: String" in BACKGROUND
    and "private var customColorBinding: Binding<Color>" in BACKGROUND
    and "ColorPicker(" in BACKGROUND
    and "Slider(value: value, in: 0...1)" in BACKGROUND
    and "private var wallpaperColorPanel: some View" in BACKGROUND
    and "luminance < 0.46 ? .dark : .light" in CHAT
    and "/^solid:#[0-9A-Fa-f]{6}$/" in SERVER,
    "the wallpaper color panel must provide a full system palette, native "
    "ColorPicker, hue/saturation/brightness controls, custom contrast "
    "sampling and server-side #RRGGBB persistence",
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
    and "case .auto:\n            return currentScheme" in BACKGROUND
    and "ChatWallpaperTone.prefersDark(for: luminance)" in BACKGROUND
    and ".environment(\\.colorScheme, appearance)" in BACKGROUND,
    "selected wallpapers must pre-sample their tone off the main thread so "
    "the picker preview and first chat frame already open in the correct "
    "appearance",
)
require(
    "var usesLightSystemInk = false" in CELL
    and "var usesWallpaperBackdrop = false" in CELL
    and "let systemLight = !clearGlass && model.usesLightSystemInk" in CELL
    and "timeLabel.textColor = adaptiveSecondary" in CELL
    and "nameLabel.backgroundColor = usesBackdrop ? adaptiveBackdrop : .clear" in CELL
    and "systemLabel.backgroundColor = .clear" in CELL
    and "systemLabel.backgroundColor = adaptiveBackdrop" in CELL
    and "wallpaperBackdrop: usesBackdrop" in CELL
    and "nameLabel.contentInsets = usesBackdrop" in CELL
    and "systemLabel.contentInsets = usesBackdrop" in CELL
    and "asrLabel.backgroundColor = clearGlass" in CELL
    and "senderNameUsesLightInk ? \"system-light\" : \"system-dark\"" in CHAT
    and "model.usesLightSystemInk = senderNameUsesLightInk" in CHAT
    and "model.usesWallpaperBackdrop = !usesPlainDefaultChatChrome" in CHAT
    and "usesWallpaperBackdrop: !usesPlainDefaultChatChrome" in CHAT
    and "private var systemPrimaryInk: Color" in CHAT
    and "private var systemSurface: Color" in CHAT
    and ".foregroundColor(systemPrimaryInk.opacity(0.92))" in CHAT,
    "every wallpaper-level chat label must follow the sampled backdrop "
    "luminance and receive a subtle adaptive contrast chip in both native "
    "and SwiftUI rows without a global veil or text outline",
)
require(
    "func resolved(for _: ColorScheme) -> ChatBackgroundEffect {\n        .original\n    }"
    in BACKGROUND
    and "static let selectableCases: [ChatBackgroundEffect] = allCases" in BACKGROUND
    and '"blackBlur", "whiteBlur":\n            return .auto' in BACKGROUND
    and "store.effect(chatId: chatId)" in BACKGROUND
    and "func resetEffects()" in BACKGROUND
    and "if path == \"auto\" {\n            store.resetEffects()" in BACKGROUND
    and "ChatBgStore.shared.setEffect(.auto, chatId: chatId)" in BACKGROUND,
    "wallpaper blur must stay retired; automatic and original must both render "
    "the unfiltered image while legacy blur settings migrate to automatic",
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
    "var canvas: Color { Color.dyn(0xFFFFFF, 0x151517) }" in THEME
    and "case whatsapp" in THEME
    and "ChatThemeBackdrop(preset: preset ?? .whatsapp)" in SCENE
    and "private func whatsappScene(size: CGSize) -> some View" in SCENE
    and "Color(hex: 0x151517)" in SCENE
    and "0xEFEAE2" not in THEME,
    "the basic chat theme must use the soft chat white and 151517 dark "
    "canvas instead of a flat fallback",
)
require(
    "Color(hex: 0xFFFFFF)" in SCENE
    and "Color(hex: 0x151517)" in SCENE
    and "Rectangle()\n"
        "            .fill(dark ? Color(hex: 0x151517) : Color(hex: 0xFFFFFF))"
    in SCENE
    and "Color(hex: 0x25D366).opacity(dark ? 0.040 : 0.044)" not in SCENE
    and "ChatPaperFiber" not in SCENE
    and "ChatMaterialGrainOverlay" not in SCENE
    and "ChatWallpaperToneOverlay" not in SCENE
    and "if scheme == .dark {\n                ChatMaterialGrainOverlay()" not in SCENE
    and "LinearGradient(" not in SCENE.split(
        "private func whatsappScene", 1
    )[1].split("private func auroraScene", 1)[0],
    "the default Messages wallpaper must be one clean adaptive system canvas "
    "with no custom sheen, paper fibre, grain or gradient treatment",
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
