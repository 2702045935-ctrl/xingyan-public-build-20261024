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
    '"favorites", "moments", "cards", "stickers", "works": return 2' in ME,
    "favorites, moments, cards, stickers and works must share the WeChat "
    "content group",
)
require(
    'case "settings": return 4' in ME,
    "settings must have a separate current group",
)
require(
    '"favorites": 10' in ME
    and '"moments": 11' in ME
    and '"cards": 12' in ME
    and '"stickers": 13' in ME
    and '"works": 14' in ME,
    "the WeChat group order must be favorites, moments, cards, stickers, works",
)
require(
    'if item.action == "stickers" { continue }' not in ME
    and '"stickers": 13' in ME,
    "stickers must remain a real Me row in the WeChat content group",
)
require(
    "private var nativeMeList" in ME
    and "nativeMeListContent" in ME
    and "currentMeRows" in ME
    and "meGroupCard(grouped[gi])" in ME,
    "the Me page must render through the iMessage grouped page builder",
)
require(
    "private let quickMeActionKeys" not in ME
    and "private var meQuickActionsCard" not in ME
    and "meQuickActionsCard" not in ME
    and "quickSet.contains" not in ME
    and "case 2: return Tr(\"内容与动态\")" not in ME
    and "case 3: return Tr(\"社交与互动\")" not in ME,
    "the Me page must follow WeChat's vertical hierarchy instead of promoting "
    "a grid of duplicate shortcut tiles or invented section titles",
)
require(
    "return scheme == .dark\n"
    "            ? Color(hex: 0x101012)\n"
    "            : Color(hex: 0xF2F2F7)" in ME,
    "the Me page must use #101012 in dark mode and WhatsApp's grouped "
    "#F2F2F7 canvas in light mode",
)
require(
    "ScrollView(.vertical, showsIndicators: false)" in ME
    and "private var mePageHeader" in ME
    and "private var meProfileCard" in ME
    and "private func meGroupCard" in ME,
    "the Me page must use the iOS 27 iMessage account-page hierarchy",
)
require(
    ".padding(.top, L.safeTop + 12)" in ME
    and ".padding(.bottom, L.tabH + L.safeBottom + 28)" in ME
    and "private func meHeaderGlassButton" in ME
    and "NativeUltraThinFrostedSurface(" in ME,
    "Me content must keep system safe-area rhythm and floating glass controls",
)
require(
    "StarPayMoneyIcon(size: 29)" not in ME
    and "MeLineIcon(symbol: symbol, colors: colors)" in ME
    and 'case "pay", "paycode", "bills": return blue' in ME,
    "the StarPay entry must use the same Apple-style filled tile icon language "
    "as every other Me row",
)
require(
    'case "favorites": return "book.closed.fill"' in ME
    and "NotesBookGlyph(size: 29)" not in ME
    and 'notes: item.action == "favorites"' not in ME,
    "the Notes entry must use the same unified thin-line icon set as the "
    "other Me page entries",
)
require(
    "meSectionHeader" in ME
    and "meGroupCard" in ME
    and "meSectionHeader(meSectionTitle(items))" not in ME
    and "meSectionHeader(Tr(\"管理\"))" in ME,
    "normal WeChat groups must read as clean stacked cards without headings; "
    "only the administrator management block keeps its explicit label",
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
    and "Image(systemName: symbol)" in ME
    and ".font(.system(size: 13.5, weight: .semibold))" in ME
    and ".symbolRenderingMode(.monochrome)" in ME
    and ".foregroundStyle(.white)" in ME
    and ".frame(width: 28, height: 28)" in ME
    and "RoundedRectangle(cornerRadius: 7, style: .continuous)" in ME
    and ".fill(\n                                LinearGradient(" not in ME,
    "the Me page rows must use one Apple Settings-style filled white glyph "
    "on a solid 28pt tinted continuous tile without gradients or glossy coin art",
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
