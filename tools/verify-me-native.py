#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
ICONS = (ROOT / "Sources" / "XingyanMeIcons.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("native me page verification failed: " + message)


ROW_ICON = ME.split("private func nativeSettingsIconRow(", 1)[1].split(
    "private func routeKey", 1
)[0]


require(
    "ScrollView(.vertical, showsIndicators: false)" in ME
    and ".toolbar(.hidden, for: .navigationBar)" in ME
    and "private var mePageHeader" in ME
    and "private func meHeaderGlassButton" in ME
    and "NativeUltraThinFrostedSurface(" in ME
    and 'Text(Tr("我的"))' in ME
    and "systemTextFont(34, .bold, relativeTo: .largeTitle)" in ME,
    "the iOS 27 Me page must use the iMessage large-title and glass chrome",
)
for forbidden in [
    ".listRowBackground(C.meCardBg)",
    ".toolbarBackground(.regularMaterial, for: .navigationBar)",
    ".toolbarBackground(scheme == .dark ? .hidden : .visible",
    "private var mePageCanvasColor",
]:
    require(forbidden not in ME, "custom appearance override remains: " + forbidden)
require(
    "private var meProfileCard" in ME
    and "private func meGroupCard" in ME
    and "private func meGroupRow" in ME
    and "private var meManageCard" in ME
    and "private enum MeGroupMetrics" in ME
    and "static let rowHeight: CGFloat = 56" in ME
    and "static let cornerRadius: CGFloat = 12" in ME
    and "static let dividerInset: CGFloat = 56" in ME
    and "static let horizontalPadding: CGFloat = 16" in ME
    and "HairLine(inset: MeGroupMetrics.dividerInset)" in ME
    and ".frame(height: MeGroupMetrics.rowHeight)" in ME
    and ".padding(.horizontal, MeGroupMetrics.horizontalPadding)" in ME
    and ME.count("cornerRadius: MeGroupMetrics.cornerRadius") >= 4
    and "private var meChevron" in ME,
    "the Me page must use a WhatsApp-style grouped-card hierarchy: 12pt "
    "continuous cards, 56pt rows, 16pt row inset and text-aligned dividers",
)
require(
    "path.append(\"profile\")" in ME
    and "size: 68" in ME
    and "radius: 34" in ME
    and "relativeTo: .title2" in ME
    and 'Text("XINGYAN ID · " + username)' in ME
    and "cornerRadius: MeGroupMetrics.cornerRadius" in ME
    and "C.meCardBg" in ME,
    "the account identity card must use the iOS 27 horizontal Apple account "
    "hierarchy inside the same WhatsApp-style 12pt grouped surface",
)
require(
    "private let quickMeActionKeys" in ME
    and "private var quickMeItems" in ME
    and "private var meQuickActionsCard" in ME
    and "private func meQuickActionTile" in ME
    and "quickSet.contains((it.action ?? \"\").lowercased())" in ME
    and "MeLineIcon(" in ME
    and "quickMeActionKeys" in ME,
    "the Me page must promote four high-frequency actions and remove their "
    "duplicates from the grouped list",
)
require(
    "private var currentMeRows: some View" in ME
    and "meProfileCard" in ME
    and "meGroupCard(grouped[gi])" in ME
    and "RoundedRectangle(cornerRadius: 24, style: .continuous)" not in ME,
    "the profile card and sections must render as one iMessage-style page",
)
require(
    "@State private var items: [DiscoverItem] = DiscoverItem.builtinMe" in ME
    and "items = DiscoverItem.builtinMe" in ME,
    "the native me rows must render on frame zero before the network catalog returns",
)
require(
    "private func meSectionHeader" in ME
    and ".tracking(0.24)" in ME
    and ".textCase(.uppercase)" in ME
    and "private enum MeLineGlyph" in ME
    and "private struct MeLineIcon: View" in ME
    and "MeLineIcon(symbol: symbol, colors: colors)" in ME
    and "Image(systemName: symbol)" in ME
    and ".font(.system(size: 13.5, weight: .semibold))" in ME
    and ".symbolRenderingMode(.monochrome)" in ME
    and ".foregroundStyle(.white)" in ME
    and ".frame(width: 28, height: 28)" in ME
    and "private enum MeVisual" in ME
    and "static func colors(for action: String?) -> [Color]" in ME
    and "colors: MeVisual.colors(for: item.action)" in ME
    and "colors: MeVisual.violet" in ME
    and "Color(hexString: item.color" not in ME
    and "LinearGradient(" not in ROW_ICON,
    "me section labels and row symbols must use the unified Apple Settings "
    "filled-glyph tile hierarchy",
)

print("me-native: passed")
