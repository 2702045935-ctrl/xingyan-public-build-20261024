#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
FESTIVAL = (ROOT / "Sources" / "FestivalSystem.swift").read_text(
    encoding="utf-8"
)
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
CHAT_DETAIL = (ROOT / "Sources" / "ChatDetailView.swift").read_text(
    encoding="utf-8"
)
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
PRIVACY = (ROOT / "Sources" / "PrivacyView.swift").read_text(
    encoding="utf-8"
)
APPLE_SETTINGS = (
    ROOT / "Sources" / "AppleSettingsView.swift"
).read_text(encoding="utf-8")
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(
    encoding="utf-8"
)
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(
    encoding="utf-8"
)
MOMENTS_FILE = (ROOT / "Sources" / "DiscoverView.swift").read_text(
    encoding="utf-8"
)
MOMENTS_VIEW = MOMENTS_FILE[
    MOMENTS_FILE.index("struct MomentsView"):
    MOMENTS_FILE.index("struct MomentGroup")
]
FEED = (ROOT / "Sources" / "NativeMomentFeed.swift").read_text(
    encoding="utf-8"
)
ROW = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(
    encoding="utf-8"
)
MAIN_TAB = (ROOT / "Sources" / "MainTab.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("festival system verification failed: " + message)


require(
    "Calendar(identifier: .gregorian)" in FESTIVAL
    and "Calendar(identifier: .chinese)" in FESTIVAL
    and "enum FestivalKind: String, CaseIterable" in FESTIVAL
    and "case winter" in FESTIVAL
    and "case .winter:" in FESTIVAL
    and "greg.timeZone = .current" in FESTIVAL
    and "month == 2, day == 14" in FESTIVAL
    and "month == 12, (24...26).contains(day)" in FESTIVAL
    and "UIApplication.significantTimeChangeNotification" in FESTIVAL
    and "Notification.Name.NSCalendarDayChanged" in FESTIVAL,
    "all festival themes must resolve from the device calendar and refresh "
    "when the day changes",
)
require(
    "if month == 12 || month == 1 || month == 2" in FESTIVAL
    and "festivalYear: month <= 2 ? year - 1 : year" in FESTIVAL
    and "kind: kind,\n"
        "                canvasLight: 0xF3F3F4, canvasDark: 0x0B0C0E" in FESTIVAL
    and "石墨夜雪与月光银辉 · 主页和聊天页" in FESTIVAL
    and "mood: .winter" in FESTIVAL
    and "private struct FestivalWinterKingdomArtwork: View" in FESTIVAL
    and "private struct FestivalWinterFrostTexture: View" in FESTIVAL
    and "FestivalWinterFrostTexture(dark: dark)" in FESTIVAL
    and "includeWinterScene: mode == .card" in FESTIVAL
    and "farRidge.closeSubpath()" in FESTIVAL
    and "snowDrift.addCurve(" in FESTIVAL
    and "Color(hex: 0xF4D7A5)" in FESTIVAL
    and "filament.addCurve(" in FESTIVAL
    and "for index in 0..<28" in FESTIVAL
    and "let moonRadius = min(28, max(19, width * 0.056))" in FESTIVAL
    and "layer.clip(to: Path(ellipseIn: moonRect))" in FESTIVAL
    and "private func drawWinterSnow(" in FESTIVAL
    and "let count = mode == .conversation ? 11 : 15" in FESTIVAL
    and "struct FestivalSnowOverlay: View" in FESTIVAL
    and "var count: Int = 16" in FESTIVAL
    and "minimumInterval: 1 / 12" in FESTIVAL
    and "paused: animationsPaused" in FESTIVAL
    and "@Environment(\\.scenePhase) private var scenePhase" in FESTIVAL
    and "private var animationsPaused: Bool {\n"
        "        reduceMotion || scenePhase != .active\n"
        "    }" in FESTIVAL
    and "let total = max(28, count * 2)" in FESTIVAL
    and "for index in 0..<total" in FESTIVAL
    and "pow(Double(fall), 1.22)" in FESTIVAL
    and "let perspective = 1.18 - vertical * 0.78" in FESTIVAL
    and "let heightFade = 1.05 - vertical * 0.58" in FESTIVAL
    and "if index.isMultiple(of: 5), side > 0.72" in FESTIVAL
    and "Color(hex: 0x6C6E74)" in FESTIVAL
    and "Color(hex: dark ? 0xD5D7DB : 0xE0E1E4)" in FESTIVAL
    and "index.isMultiple(of: 5)" in FESTIVAL
    and "for ray in 0..<6" in FESTIVAL
    and "for branch in [" in FESTIVAL
    and "CGFloat(0.46)," in FESTIVAL
    and "CGFloat(0.68)" in FESTIVAL
    and "occasion.kind == .winter" in CHATS
    and "festivalOccasion?.kind == .winter" in CHATS
    and "FestivalSnowOverlay(" in CHATS
    and "count: 10" in CHATS
    and "festivalOccasion?.kind == .winter" in CHAT_DETAIL
    and "FestivalSnowOverlay(" in CHAT_DETAIL
    and "count: 8" in CHAT_DETAIL
    and "festivalOccasion?.kind == .winter" in CONTACTS
    and "FestivalSnowOverlay(" in CONTACTS
    and "festivalOccasion?.kind == .winter" in WORLD
    and "FestivalSnowOverlay(" in WORLD
    and "festivalOccasion?.kind == .winter" in ME
    and "FestivalSnowOverlay(" in ME,
    "winter must run as one restrained graphite moonlit snow theme with no "
    "blue cast, top-heavy low-cost snowfall whose flakes shrink and fade "
    "downward with depth, and the detailed kingdom illustration reserved "
    "for the formal festival card",
)
require(
    "private var chatsPageFill: Color" in CHATS
    and "festivalOccasion?.kind == .winter" not in CONTACTS[
        CONTACTS.index("private var usesDarkContacts"):
        CONTACTS.index("private var festivalOccasion")
    ]
    and "festivalOccasion?.kind == .winter" not in WORLD[
        WORLD.index("private var worldIsDark"):
        WORLD.index("private var festivalOccasion")
    ]
    and "private var chatBackdrop: some View" in CHAT_DETAIL
    and "private var scheme: ColorScheme {\n"
        "        systemScheme\n"
        "    }" in ME
    and "private var scheme: ColorScheme {\n"
        "        systemScheme\n"
        "    }" in MOMENTS_FILE
    and "return current.theme.canvas(\n"
        "                dark: dark\n"
        "            )" in MAIN_TAB
    and "private var effectiveScheme: ColorScheme {\n"
        "        scheme\n"
        "    }" in MAIN_TAB,
    "Contacts, World, Moments, Me and the root dock must follow the current "
    "winter appearance, while the chat pages stay on the restored stable "
    "festival canvas path",
)
require(
    "@StateObject private var festival = FestivalCenter.shared"
    in MOMENTS_VIEW
    and "private var festivalOccasion: FestivalOccasion?" in MOMENTS_VIEW
    and "festivalOccasion?.kind == .winter ? .dark : systemScheme"
    not in MOMENTS_VIEW
    and "var body: some View {\n"
        "        momentsPresented\n"
        "            .environment(\\.colorScheme, scheme)\n"
        "    }" in MOMENTS_VIEW
    and "festivalOccasion?.kind == .winter" not in MOMENTS_VIEW[
        MOMENTS_VIEW.index("private var momentsIsDark"):
        MOMENTS_VIEW.index("private var momentsBackground")
    ]
    and "FestivalAtmosphereBackdrop(" in MOMENTS_VIEW
    and "FestivalSnowOverlay(" in MOMENTS_VIEW
    and "count: 14" in MOMENTS_VIEW
    and "dark: momentsIsDark," in MOMENTS_VIEW
    and "feedSurface: festivalMomentFeedSurface" in MOMENTS_VIEW
    and "socialSurface: festivalMomentSocialSurface" in MOMENTS_VIEW
    and "feedDivider: festivalMomentDivider" in MOMENTS_VIEW
    and "var feedSurface: UIColor? = nil" in FEED
    and "func updateSurfaceStyle(" in FEED
    and "feedSurfaceOverride ?? UIColor(C.momentsBg)" in ROW
    and "socialSurfaceOverride ?? NativeMomentSocialMetrics.surface" in ROW
    and "dividerOverride ?? UIColor(C.hairline)" in ROW
    and "func updateFeedSurfaceStyle(" in ROW,
    "Moments must inherit the active festival and the current light or dark "
    "winter canvas, snow, feed surfaces, social cards and dividers without "
    "changing the native virtualized UITableView feed kernel",
)
require(
    'private let seenKey = "chris.festival.seen.v1"' in FESTIVAL
    and "func claimGreeting(accountID: String) -> FestivalOccasion?" in FESTIVAL
    and 'let item = account + "|" + current.id' in FESTIVAL
    and "guard seen.insert(item).inserted else { return nil }" in FESTIVAL
    and "try? await Task.sleep(nanoseconds: 5_200_000_000)" in FESTIVAL,
    "each account must receive one restrained, auto-dismissing greeting "
    "per festival",
)
require(
    "isSignatureHoliday" not in FESTIVAL
    and "var previewTitle: String" in FESTIVAL
    and "var previewDetail: String" in FESTIVAL
    and "var previewSymbol: String" in FESTIVAL
    and "func conversationTitle(dark: Bool) -> Color" in FESTIVAL
    and "func conversationPreview(dark: Bool) -> Color" in FESTIVAL
    and "func conversationTime(dark: Bool) -> Color" in FESTIVAL
    and "case .valentine:" in FESTIVAL
    and "case .christmas:" in FESTIVAL
    and "case .newYear:\n"
        "            return FestivalTheme(\n"
        "                kind: kind,\n"
        "                canvasLight: 0xFFF1EF, canvasDark: 0x170C0D" in FESTIVAL
    and "washLightB: 0xE44A3F" in FESTIVAL
    and "accentLight: 0xB3262B, accentDark: 0xFF7D72" in FESTIVAL
    and "let count = mode == .card ? 3 : 5" in FESTIVAL
    and "Color(hex: 0xFF5548)" in FESTIVAL
    and "Color(hex: 0xE32932)" in FESTIVAL
    and "Color(hex: 0xFFF2D0)" in FESTIVAL
    and "Color(hex: 0xF4D7A5)" in FESTIVAL
    and "case .winter:\n            return Color(hex: dark ? 0xF4F4F5 : 0x1B1C20)"
    in FESTIVAL
    and "case .winter:\n            return Color(hex: dark ? 0xB8BABF : 0x555860)"
    in FESTIVAL
    and "case .winter:\n            return Color(hex: dark ? 0x8D8F95 : 0x6D7077)"
    in FESTIVAL
    and "scheme == .dark || occasion.kind == .winter" not in FESTIVAL
    and "minimumInterval: 1 / 15" in FESTIVAL
    and "paused: animationsPaused" in FESTIVAL
    and "reduceMotion || !surfaceMotionActive" in FESTIVAL
    and "mode == .conversation ? 11 : 17" in FESTIVAL
    and "mode == .conversation ? 8 : 12" in FESTIVAL
    and "canvasLight: 0xF3F3F4, canvasDark: 0x0B0C0E" in FESTIVAL
    and "rowLight: 0xFFFFFF, rowDark: 0x131416" in FESTIVAL
    and "headerLightA: 0xE3E4E7, headerLightB: 0xF7F7F8" in FESTIVAL
    and "accentLight: 0x5F6168, accentDark: 0xE2E4E7" in FESTIVAL
    and "Color.white.opacity(0.92)" in FESTIVAL
    and "Color(hex: 0xE2E4E8).opacity(0.46)" in FESTIVAL
    and "let count = mode == .conversation ? 11 : 15" in FESTIVAL
    and "for index in 0..<8" in FESTIVAL,
    "every festival theme needs dedicated restrained palettes, text "
    "hierarchy, preview metadata and low-cost motion",
)
require(
    "struct FestivalEmblem: View" in FESTIVAL
    and "struct FestivalGreetingOverlay: View" in FESTIVAL
    and "struct FestivalBlessingCard: View" in FESTIVAL
    and "private struct FestivalGiftPaperGrain: View" in FESTIVAL
    and "@State private var cardPresented = false" in FESTIVAL
    and "@State private var foilSweep: CGFloat" in FESTIVAL
    and "private var foilBorder: LinearGradient" in FESTIVAL
    and "正式节日礼卡" in FESTIVAL
    and "星言 · 敬赠" in FESTIVAL
    and "private struct FestivalAtmosphereBase: View" in FESTIVAL
    and "RadialGradient(" in FESTIVAL
    and "center: .topLeading" in FESTIVAL
    and "center: .bottomTrailing" in FESTIVAL
    and "Color.black.opacity(dark ? 0.18 : 0.025)" in FESTIVAL
    and "drawFloatingPetals" in FESTIVAL
    and "petal.addCurve(" in FESTIVAL
    and "with: .radialGradient(" in FESTIVAL
    and "drawGlow(" in FESTIVAL
    and "occasion.theme.cardSurface(dark: dark)" in FESTIVAL,
    "festival greetings need premium hand-built artwork instead of flat "
    "emoji or a plain banner",
)
require(
    "@StateObject private var festival = FestivalCenter.shared" in CHATS
    and "private var festivalOccasion: FestivalOccasion?" in CHATS
    and "guard !StressChatWindow.isActive,\n              let current = festival.current" in CHATS
    and "FestivalAtmosphereBackdrop(" in CHATS
    and "FestivalGreetingOverlay(" in CHATS
    and 'festival.claimGreeting(' in CHATS
    and "guard chatsIsDark else { return chatsRowFill }" in CHATS
    and "festivalOccasion?.theme.rowSurface(dark: true)" in CHATS
    and "if let theme = festivalTheme, isDark" in CHATS
    and "theme.conversationPreview(dark: true)" in CHATS
    and "theme.conversationTime(dark: true)" in CHATS,
    "the conversation page must switch its canvas and row hierarchy, "
    "show the festival atmosphere and deliver the account-scoped greeting "
    "while every festival leaves the original light conversation row colors "
    "untouched",
)
require(
    "@StateObject private var festival = FestivalCenter.shared" in CHAT_DETAIL
    and "private var festivalOccasion: FestivalOccasion?" in CHAT_DETAIL
    and "private var chatBackdrop: some View" in CHAT_DETAIL
    and "FestivalAtmosphereBackdrop(\n"
        "                        theme: occasion.theme,\n"
        "                        mode: .conversation,\n"
        "                        dark: scheme == .dark\n"
        "                    )" in CHAT_DETAIL
    and "? (scheme == .dark ? 0.82 : 0.78)" in CHAT_DETAIL
    and ": (scheme == .dark ? 0.96 : 0.92)" in CHAT_DETAIL
    and "? (scheme == .dark ? 0.10 : 0.12)" in CHAT_DETAIL
    and ": (scheme == .dark ? 0.15 : 0.18)" in CHAT_DETAIL
    and ".blendMode(.softLight)" in CHAT_DETAIL
    and "ChatDefaultWallpaper(preset: ChatTheme.preset)" in CHAT_DETAIL
    and "RemoteImage(path: backgroundPath," in CHAT_DETAIL,
    "an open conversation must receive a restrained festival backdrop while "
    "preserving custom wallpapers and message contrast",
)
require(
    "@StateObject private var festival = FestivalCenter.shared" in ME
    and "private var festivalOccasion: FestivalOccasion?" in ME
    and "guard let current = festival.current" in ME
    and "FestivalAtmosphereBackdrop(" in ME
    and "FestivalGreetingOverlay(" in ME
    and "FestivalBlessingCard(occasion: occasion)" in ME
    and ME.count(
        "if let occasion = festivalOccasion,\n"
        "           occasion.kind != .winter {"
    ) == 1
    and ME.count(
        "if let occasion = festivalOccasion,\n"
        "               occasion.kind != .winter {"
    ) == 1
    and "occasion.theme.canvas(dark: scheme == .dark)" in ME
    and "private var meCardBackground: some View" in ME
    and "MeGroupMetrics.cornerRadius" in ME
    and "meCardStroke" not in ME
    and "festival.claimGreeting(" in ME,
    "the Me page must change its canvas, cards, ambient layer and greeting "
    "while preserving the native hierarchy, and winter must omit the formal "
    "gift card in both portrait and wide layouts; grouped cards keep the "
    "borderless WhatsApp hierarchy",
)
require(
    "StressChatWindow.isActive" in CHATS[
        CHATS.index("private var festivalOccasion"):
        CHATS.index("private var chatsPageFill")
    ]
    and "NativeChatList(" in CHATS
    and "allowsReorder: !StressChatWindow.isActive" in CHATS
    and "prefetch" not in CHATS[
        CHATS.index("private var festivalOccasion"):
        CHATS.index("private var chatsSearchFill")
    ].lower(),
    "festival decoration must stay out of the stress fixture and must not "
    "alter the list kernel or prefetch path",
)
require(
    "python3 tools/verify-festival-system.py" in WORKFLOW,
    "festival system regression must stay in the iOS static gate",
)
require(
    "@Published private(set) var previewKind: FestivalKind?" in FESTIVAL
    and "static func managementPreview(" in FESTIVAL
    and "func restorePreview(" in FESTIVAL
    and "func activatePreview(" in FESTIVAL
    and "guard previewKind == nil, let current else { return nil }" in FESTIVAL
    and "festival.restorePreview(" in CHATS
    and "festival.restorePreview(" in ME
    and "if app.me?.ops == true {\n                Section {\n"
        "                    festivalPreviewRow(" in PRIVACY
    and "ForEach(FestivalKind.allCases, id: \\.self)" in PRIVACY
    and "title: kind.previewTitle" in PRIVACY
    and "detail: kind.previewDetail" in PRIVACY
    and "return kind.previewSymbol" in PRIVACY
    and "预览不会消耗真实节日祝福" in PRIVACY
    and '"节日主题管理"' in (
        ROOT / "Sources" / "L10n.swift"
    ).read_text(encoding="utf-8"),
    "administrators must be able to preview every festival theme "
    "from appearance settings without consuming or persisting a real "
    "festival greeting for normal accounts",
)
require(
    "@StateObject private var festival = FestivalCenter.shared" in CONTACTS
    and "private var festivalOccasion: FestivalOccasion?" in CONTACTS
    and "occasion.theme.canvas(dark: usesDarkContacts)" in CONTACTS
    and "occasion.theme.rowSurface(dark: usesDarkContacts)" in CONTACTS
    and "FestivalAtmosphereBackdrop(" in CONTACTS
    and ".background(contactsBackdrop.ignoresSafeArea())" in CONTACTS,
    "the Contacts main page must adopt the active festival canvas, row "
    "hierarchy and ambient layer without changing its list kernel",
)
require(
    "@StateObject private var festival = FestivalCenter.shared" in WORLD
    and "private var festivalOccasion: FestivalOccasion?" in WORLD
    and "occasion.theme.canvas(dark: worldIsDark)" in WORLD
    and "FestivalAtmosphereBackdrop(" in WORLD
    and ".background(worldBackdrop.ignoresSafeArea())" in WORLD,
    "the World main page must adopt the active festival canvas and ambient "
    "layer without changing its navigation or list kernel",
)
require(
    "@StateObject private var festival = FestivalCenter.shared" in MAIN_TAB
    and "if tab == 0 {\n"
        "            if let current = festival.current {\n"
        "                return current.theme.rowSurface(dark: dark)\n"
        "            }" in MAIN_TAB
    and "if tab != 2, let current = festival.current" in MAIN_TAB
    and "return current.theme.canvas(\n"
        "                dark: dark\n"
        "            )" in MAIN_TAB
    and "? Color(hex: 0x151517)\n                : Color(hex: 0x101012)" in MAIN_TAB,
    "the conversation root backdrop must continue the active festival row "
    "surface into the bottom safe area so no dark support tray is exposed, "
    "while every other main page keeps the active festival canvas",
)


def relative_luminance(rgb: int) -> float:
    channels = [((rgb >> shift) & 0xFF) / 255 for shift in (16, 8, 0)]
    linear = [
        channel / 12.92
        if channel <= 0.04045
        else ((channel + 0.055) / 1.055) ** 2.4
        for channel in channels
    ]
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


def contrast(foreground: int, background: int) -> float:
    high, low = sorted(
        (relative_luminance(foreground), relative_luminance(background)),
        reverse=True,
    )
    return (high + 0.05) / (low + 0.05)


require(
    contrast(0x86596A, 0xFFFAFB) >= 5.0
    and contrast(0x875E6D, 0xFFFAFB) >= 5.0
    and contrast(0x5D7067, 0xF9FCF9) >= 5.0
    and contrast(0x66786F, 0xF9FCF9) >= 4.5
    and contrast(0xD4B0BC, 0x1B1417) >= 7.0
    and contrast(0xAEC8BC, 0x121B17) >= 7.0
    and contrast(0x82443F, 0xFFF8F6) >= 5.0
    and contrast(0x93635C, 0xFFF8F6) >= 4.5
    and contrast(0xF1B6AE, 0x1D1011) >= 7.0
    and contrast(0xCD9992, 0x1D1011) >= 6.0,
    "festival conversation preview and timestamp colors must stay readable "
    "in both appearances without becoming loud",
)
require(
    "@Published private(set) var winterThemeEnabled = true" in FESTIVAL
    and "chris.festival.winter.enabled." in FESTIVAL
    and "occasion.kind == .winter && !winterThemeEnabled" in FESTIVAL
    and "func setWinterThemeEnabled(" in FESTIVAL
    and "struct FestivalWinterThemeToggle: View" in FESTIVAL
    and "festival.setWinterThemeEnabled(" in FESTIVAL
    and "FestivalWinterThemeToggle()" in APPLE_SETTINGS
    and "FestivalWinterThemeToggle()" in PRIVACY
    and "冬日 冬季 飘雪 下雪 节日主题 雪" in ME,
    "winter must be a per-account user-controlled theme: disabling it must "
    "remove the active winter occasion across every surface and restore the "
    "system appearance, while administrator previews remain independent",
)

print("festival-system: passed")
