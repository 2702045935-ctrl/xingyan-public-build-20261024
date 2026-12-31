#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
FESTIVAL = (ROOT / "Sources" / "FestivalSystem.swift").read_text(
    encoding="utf-8"
)
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
PRIVACY = (ROOT / "Sources" / "PrivacyView.swift").read_text(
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
    and "greg.timeZone = .current" in FESTIVAL
    and "month == 2, day == 14" in FESTIVAL
    and "month == 12, (24...26).contains(day)" in FESTIVAL
    and "UIApplication.significantTimeChangeNotification" in FESTIVAL
    and "Notification.Name.NSCalendarDayChanged" in FESTIVAL,
    "Valentine's Day and Christmas must resolve from the device calendar "
    "and refresh when the day changes",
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
    "kind == .valentine || kind == .christmas" in FESTIVAL
    and "func conversationTitle(dark: Bool) -> Color" in FESTIVAL
    and "func conversationPreview(dark: Bool) -> Color" in FESTIVAL
    and "func conversationTime(dark: Bool) -> Color" in FESTIVAL
    and "case .valentine:" in FESTIVAL
    and "case .christmas:" in FESTIVAL
    and "minimumInterval: 1 / 15" in FESTIVAL
    and "paused: reduceMotion" in FESTIVAL
    and "mode == .conversation ? 11 : 17" in FESTIVAL
    and "mode == .conversation ? 16 : 24" in FESTIVAL,
    "the two festival themes need dedicated restrained palettes, text "
    "hierarchy and low-cost motion",
)
require(
    "struct FestivalEmblem: View" in FESTIVAL
    and "struct FestivalGreetingOverlay: View" in FESTIVAL
    and "struct FestivalBlessingCard: View" in FESTIVAL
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
    and "current.theme.isSignatureHoliday" in CHATS
    and "FestivalAtmosphereBackdrop(" in CHATS
    and "FestivalGreetingOverlay(" in CHATS
    and 'festival.claimGreeting(' in CHATS
    and "festivalOccasion?.theme.rowSurface(dark: chatsIsDark)" in CHATS
    and "if let theme = festivalTheme" in CHATS
    and "theme.conversationPreview(dark: isDark)" in CHATS
    and "theme.conversationTime(dark: isDark)" in CHATS,
    "the conversation page must switch its canvas and row hierarchy, "
    "show the festival atmosphere and deliver the account-scoped greeting",
)
require(
    "@StateObject private var festival = FestivalCenter.shared" in ME
    and "private var festivalOccasion: FestivalOccasion?" in ME
    and "current.theme.isSignatureHoliday" in ME
    and "FestivalAtmosphereBackdrop(" in ME
    and "FestivalGreetingOverlay(" in ME
    and "FestivalBlessingCard(occasion: occasion)" in ME
    and "occasion.theme.canvas(dark: scheme == .dark)" in ME
    and "private var meCardBackground: some View" in ME
    and "meCardStroke" in ME
    and "festival.claimGreeting(" in ME,
    "the Me page must change its canvas, cards, ambient layer and greeting "
    "while preserving the existing native hierarchy",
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
    and "kind: .valentine" in PRIVACY
    and "kind: .christmas" in PRIVACY
    and "预览不会消耗真实节日祝福" in PRIVACY
    and '"节日主题管理"' in (
        ROOT / "Sources" / "L10n.swift"
    ).read_text(encoding="utf-8"),
    "administrators must be able to preview Valentine's Day and Christmas "
    "from appearance settings without consuming or persisting a real "
    "festival greeting for normal accounts",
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
    and contrast(0xAEC8BC, 0x121B17) >= 7.0,
    "festival conversation preview and timestamp colors must stay readable "
    "in both appearances without becoming loud",
)

print("festival-system: passed")
