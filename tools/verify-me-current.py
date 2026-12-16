#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("Me page verification failed: " + message)


require(
    "let g = meGroup(for: it)" in ME,
    "the Me page must use the current functional grouping",
)
require(
    '"favorites", "moments", "works", "cards": return 2' in ME,
    "moments must be grouped into My Content",
)
require(
    'case "settings": return 4' in ME,
    "settings must have a separate current group",
)
require(
    '"favorites": 10' in ME
    and '"moments": 11' in ME
    and '"works": 12' in ME
    and '"cards": 13' in ME,
    "favorites must be first, moments second, then works and cards",
)
require('if item.action == "stickers" { continue }' in ME,
        "stickers must be hidden from the Me page")
require(
    "private var nativeMeList" in ME and "currentMeRows" in ME,
    "the Me page must render through the native list row builder",
)
require(
    "scheme == .dark ? Color(hex: 0x151517) : C.luminousCanvas" in ME,
    "the Me page dark canvas must use the requested conversation background",
)
require(
    ".listStyle(.insetGrouped)" in ME,
    "the Me page must use the native inset-grouped list style",
)
require(
    ".environment(\\.defaultMinListRowHeight, 44)" in ME
    and ".listSectionSpacing(12)" in ME
    and "Color.clear.frame(height: 16)" in ME,
    "Me rows must stay compact while keeping breathing room above the tab bar",
)
require(
    "StarPayMoneyIcon(size: 29)" in ME
    and 'let money = item.action == "pay" || item.action == "paycode"' in ME
    and "struct StarPayMoneyIcon" in (
        ROOT / "Sources" / "StarPayMoneyIcon.swift"
    ).read_text(encoding="utf-8"),
    "the StarPay row must use the dedicated high-saturation gold money icon",
)
require(
    "private struct NotesBookGlyph: View" in ME
    and "notes: item.action == \"favorites\"" in ME
    and "NotesBookGlyph(size: 29)" in ME
    and "Color(hex: 0x42D08B)" in ME
    and "Color(hex: 0xF3EBDD)" in ME
    and "Color(hex: 0x0A5F45)" in ME
    and "Color(hex: 0xFFE08A)" in ME
    and "ForEach(0..<3, id: \\.self)" in ME,
    "the Notes entry must use the detailed cloth-bound book glyph",
)
require(
    "private func meSectionTitle" in ME,
    "native list sections need user-facing headings",
)
require(
    "nativeMeItemRow(item)" in ME,
    "feature rows must stay in native list rows",
)
require(
    "private enum MeLineGlyph" in ME
    and "private struct MeLineIcon: View" in ME
    and "MeLineGlyph.symbol(\n            action: item.action,\n            label: item.label\n        )" in ME
    and "MeLineIcon(symbol: symbol, colors: colors)" in ME
    and "Image(systemName: outlineSymbol)" in ME
    and ".font(.system(size: 20, weight: .regular))" in ME
    and ".symbolRenderingMode(.monochrome)" in ME
    and "Color.primary.opacity(scheme == .dark ? 0.07 : 0.045)" in ME
    and ".fill(\n                                LinearGradient(" not in ME,
    "the Me page rows must use the unified thin-line icon set instead of "
    "colored gradient square icons while preserving the notes book and "
    "StarPay icons",
)
require(
    "nativeStat(value:" not in ME,
    "the old friends/active-days/moments stats strip must be removed",
)
for removed in (
    "orbitMeTop",
    "lightMeRows",
    "darkMeRows",
    "MeCardRowBackground",
):
    require(
        removed not in ME,
        f"the old Me page implementation must be deleted, not hidden: {removed}",
    )

print("me-current: passed")
