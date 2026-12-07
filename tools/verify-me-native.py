#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
ICONS = (ROOT / "Sources" / "XingyanMeIcons.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("native me page verification failed: " + message)


require(
    "List {" in ME and ".listStyle(.insetGrouped)" in ME,
    "me page must use the native grouped list",
)
for forbidden in [
    ".scrollContentBackground(.hidden)",
    ".listRowBackground(C.meCardBg)",
    ".toolbarBackground(.regularMaterial, for: .navigationBar)",
    ".toolbarBackground(scheme == .dark ? .hidden : .visible",
    "private var mePageCanvasColor",
]:
    require(forbidden not in ME, "custom appearance override remains: " + forbidden)
require(
    ".navigationBarTitleDisplayMode(.large)" in ME
    and "Section {" in ME
    and ".nicknameStyle(.identity)" in ME,
    "native navigation, section and typography hierarchy are required",
)
require(
    "path.append(\"profile\")" in ME
    and "size: 78" in ME
    and "radius: 39" in ME
    and ".nicknameStyle(.profile)" in ME
    and ".frame(maxWidth: .infinity, alignment: .center)" in ME
    and ".multilineTextAlignment(.center)" in ME
    and "private func meSummary(" in ME
    and "private var summaryDivider" in ME,
    "the profile identity block must use one centered Apple hierarchy with a summary axis",
)
require(
    "Section {\n            Button {\n                path.append(\"profile\")" in ME
    and "RoundedRectangle(cornerRadius: 24, style: .continuous)" not in ME,
    "the profile identity block must sit directly in the native grouped card",
)
require(
    "@State private var items: [DiscoverItem] = DiscoverItem.builtinMe" in ME
    and "items = DiscoverItem.builtinMe" in ME,
    "the native me rows must render on frame zero before the network catalog returns",
)
require(
    "private func meSectionHeader" in ME
    and ".textCase(nil)" in ME
    and ".frame(width: 29, height: 29)" in ME
    and "XingyanMeGlyph(action: action, symbol: symbol)" in ME
    and "Image(systemName: symbol)" not in ME
    and "LinearGradient(" in ME
    and "private enum MeVisual" in ME
    and "static func colors(for action: String?) -> [Color]" in ME
    and "colors: MeVisual.colors(for: item.action)" in ME
    and "colors: MeVisual.violet" in ME
    and "Color(hexString: item.color" not in ME
    and ".stroke(Color.white.opacity(0.18), lineWidth: 0.5)" in ME,
    "me section labels and row symbols must use the refined native hierarchy",
)
require(
    "struct XingyanMeGlyph: View" in ICONS
    and "24" in ICONS
    and "lineWidth: 1.55" in ICONS
    and "lineWidth: 1.25" in ICONS
    and "case pay" in ICONS
    and "case service" in ICONS
    and "case moments" in ICONS
    and "case works" in ICONS
    and "case wallet" in ICONS
    and "case security" in ICONS
    and "case settings" in ICONS
    and "rect(20.0, 3.4, 1.7, 1.7)" in ICONS,
    "Me rows must use Xingyan's own stroke and orbital-node icon family",
)

print("me-native: passed")
