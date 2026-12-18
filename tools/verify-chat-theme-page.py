#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
THEME = (ROOT / "Sources" / "ChatThemes.swift").read_text(encoding="utf-8")
SCENE = (ROOT / "Sources" / "ChatWallpaperEffect.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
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
    "struct ChatThemePickerView: View" in THEME
    and "List {" in THEME
    and ".listStyle(.insetGrouped)" in THEME
    and ".scrollContentBackground(.hidden)" in THEME
    and ".systemGroupedBackground" in THEME,
    "chat themes must be rebuilt on the native grouped settings hierarchy",
)
require(
    "struct ChatThemeHeroCard: View" in THEME
    and "struct ChatThemePreviewChat: View" in THEME
    and "struct ChatThemeMiniature: View" in THEME
    and "ForEach(ChatAppearancePreset.allCases)" in THEME
    and "listRowSeparator(.hidden)" in THEME
    and "themeRow(preset, isSelected: selected == preset)" in THEME,
    "the page must expose one live preview and system selection rows",
)
require(
    "var bubbleBorder: Color" in THEME
    and "var bubbleSheen: Color" in THEME
    and "preset.bubbleBorder.opacity(0.20)" in THEME
    and "preset.bubbleSheen.opacity(0.10)" in THEME
    and "TimelineView" not in THEME
    and ".blur(" not in THEME,
    "theme depth must use one restrained static edge without animated effects",
)
require(
    "private func whatsappScene(size: CGSize) -> some View" in SCENE
    and "Color(hex: 0xFFFFFF)" in SCENE
    and "Color(hex: 0xFAFCFD)" in SCENE
    and "Color(hex: 0xEDF2F6)" in SCENE
    and "Color(hex: 0x07080A)" in SCENE
    and "Color(hex: 0x0D0F12)" in SCENE
    and "Color(hex: 0x171A1F)" in SCENE
    and "ChatThemeBackdrop(preset: preset ?? .whatsapp)" in SCENE
    and "case .whatsapp: return Color.dyn(0xF8FAFC, 0x0B0C0F)" in THEME
    and "case .whatsapp: return Color.dyn(0xF5F8FB, 0x0C0E11)" in THEME
    and "Color.dyn(0xF8FAFC, 0x0B0C0F)" in BACKGROUND,
    "the default black-and-white chat must share one luminous white and "
    "luminous black scene with its preview and fallback",
)
require(
    "frame(width: 214, height: 408)" not in THEME
    and "Text(\"9:41\")" not in THEME
    and "RoundedRectangle(cornerRadius: 26, style: .continuous)\n                .stroke(Color.black.opacity(0.82), lineWidth: 5)"
    not in THEME,
    "the legacy phone mockup and decorative status bar must be removed",
)
require(
    "private func select(_ preset: ChatAppearancePreset)" in THEME
    and "let hasStoredSelection = store.hasExplicitSelection(" in THEME
    and "guard selected != preset || !hasStoredSelection else { return }" in THEME
    and "store.set(preset, chatId: chatId)" in THEME
    and "UISelectionFeedbackGenerator().selectionChanged()" in THEME
    and "Button(Tr(\"完成\"))" in THEME
    and "store.selected(chatId: chatId)" in THEME,
    "theme selection, persistence, feedback and dismissal must remain "
    "immediate, and the already-visually-selected default must still commit "
    "its bundled background over a saved wallpaper",
)
for raw, title, scene in (
    ("aurora", "极光", "auroraScene(size: size)"),
    ("porcelain", "瓷釉", "porcelainScene(size: size)"),
    ("olive", "橄榄墨", "oliveScene(size: size)"),
    ("champagne", "曜金", "champagneScene(size: size)"),
):
    require(
        f"case {raw}" in THEME
        and f'case .{raw}: return Tr("{title}")' in THEME
        and f"case .{raw}: return Color.dyn(" in THEME
        and f"case .{raw}:" in SCENE
        and scene in SCENE,
        f"dual light/dark premium theme is incomplete: {raw}",
    )
require(
    "case liquidGlass" in THEME
    and 'case .liquidGlass: return Tr("液态玻璃")' in THEME
    and "case .liquidGlass: return .clear" in THEME
    and "case .liquidGlass: return Color(hex: 0x0A0B0C)" in THEME
    and "case .liquidGlass: return Color(hex: 0xF1F4F2)" in THEME
    and "case .liquidGlass:\n            liquidGlassScene(size: size)" in SCENE
    and "private func liquidGlassScene(size: CGSize) -> some View" in SCENE
    and "scheme == .dark && preset != .liquidGlass" in SCENE
    and "static var usesClearGlass: Bool { preset == .liquidGlass }" in CHAT
    and "NativeMediaGlassSurface(\n                    shape: AnyShape(\n                        BubbleShape("
    in CHAT,
    "the liquid-glass theme must be achromatic and fully transparent while "
    "keeping black ink and its own clear fixed-light canvas",
)
require(
    "static var allCases: [ChatAppearancePreset]" in THEME
    and ".whatsapp," in THEME
    and "raw == ChatAppearancePreset.liquidGlass.rawValue" in THEME
    and "UserDefaults.standard.removeObject(forKey: storageKey)" in THEME
    and "let offered = ChatAppearancePreset.allCases.contains(preset)" in THEME
    and ".liquidGlass," not in THEME.split("static var allCases", 1)[1]
        .split("]", 1)[0],
    "liquid glass must stay out of the selectable theme list and old saved "
    "selections must migrate safely to the default theme",
)
liquid_scene_start = SCENE.index("private func liquidGlassScene(size: CGSize)")
liquid_scene_end = SCENE.index(
    "private func whatsappScene(size: CGSize)",
    liquid_scene_start,
)
liquid_scene = SCENE[liquid_scene_start:liquid_scene_end]
require(
    "Color(hex: 0xCDE4EE)" in liquid_scene
    and "Color(hex: 0x7FC4DC)" in liquid_scene
    and "private func liquidRibbon(" in SCENE
    and "private func liquidPane(" in SCENE
    and "context.drawLayer" in SCENE
    and "Color(hex: 0x82C8E2)" in liquid_scene
    and "Color(hex: 0xB2A9E8)" in liquid_scene
    and "Color(hex: 0x111315).opacity(0.68)" in THEME
    and "Color(hex: 0x151719).opacity(0.66)" in THEME
    and "Color(hex: 0x111315).opacity(0.68)" in CHAT
    and "ChatThemeBackdrop(preset: preset)" in THEME
    and ".blur(" not in liquid_scene
    and "TimelineView" not in liquid_scene,
    "the liquid-glass chat and theme preview must share one static optical "
    "glass background with transparent ribbons, glass panes and fine specular "
    "edges, without runtime blur",
)
require(
    CHAT.count("return mine\n            ?") >= 5
    and "        mine\n            ? ChatTheme.mineInk" not in CHAT
    and "        mine\n            ? Color.black.opacity" not in CHAT,
    "liquid-glass bubble and quote color getters must return their conditional "
    "theme values so the native app can compile",
)
require(
    "private let bubbleGlassView = UIVisualEffectView(effect: nil)" in CELL
    and "private var bubbleShowsGlass = false" in CELL
    and "private func applyBubbleGlass(" in CELL
    and "bubbleGlassView.effect = nativeSystemGlassEffect(" in CELL
    and "clear: true,\n                tint: nil,\n                liquid: true"
    in CELL
    and "bubbleLayer.fillColor = UIColor.clear.cgColor" in CELL
    and "let glassActive = ChatTheme.usesClearGlass && bubbleShowsGlass" in CELL
    and "let alreadyConfigured = bubbleShowsGlass" in CELL,
    "every native message bubble must reuse one native clear-glass effect "
    "from the shared glass kernel without per-frame blur work",
)
require(
    "@Environment(\\.colorScheme) private var systemScheme" in CHAT
    and "ChatTheme.usesClearGlass ? .light : systemScheme" in CHAT
    and ".environment(\\.colorScheme, scheme)" in CHAT
    and "AccountSidebarOverlay" in (
        ROOT / "Sources" / "AccountSidebarView.swift"
    ).read_text(encoding="utf-8")
    and "chatTheme.selected() == .liquidGlass ? .light : scheme" in (
        ROOT / "Sources" / "AccountSidebarView.swift"
    ).read_text(encoding="utf-8"),
    "the liquid-glass theme must resolve a fixed light optical canvas across "
    "the chat and sidebar in system dark mode",
)
require(
    "bubbleSheenLayer" not in CELL
    and "bubbleView.layer.shadowOpacity = 0" in CELL
    and "let hidden = timeMaterialView.isHidden" in CELL
    and "timeMaterialView.effect = (hidden || clearGlass || reduced)" in CELL
    and "timeMaterialView.backgroundColor = clearGlass" in CELL
    and "kCIInputSaturationKey: 0.52" in SCENE
    and "CIVector(x: 0.52, y: 0, z: 0, w: 0)" in SCENE
    and "Color.white.opacity(0.12)" in SCENE,
    "liquid-glass surfaces must stay genuinely transparent, text bubbles "
    "must stay flat without sheen or drop shadows, timestamps must not add "
    "a separate blur pill, and the wallpaper substrate must stay clear",
)
require(
    "liquidGlassTheme" in PANELS
    and "chatTheme.selected() == .liquidGlass" in PANELS
    and "tint: liquidGlassTheme\n                ? nil" in PANELS
    and ".environment(\\.colorScheme, liquidGlassTheme ? .light : scheme)"
    in PANELS,
    "composer, emoji and plus glass must use the same untinted clear material "
    "when the liquid-glass theme is active",
)
require(
    "python3 tools/verify-chat-theme-page.py" in WORKFLOW,
    "the rebuilt theme page must stay in the iOS gate",
)

print("chat-theme-page: passed")
