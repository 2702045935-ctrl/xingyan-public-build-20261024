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
    and 'Text(Tr("星言号") + "："' in ME
    and ".lineLimit(1)\n            }\n            .frame(maxWidth: .infinity" in ME,
    "the profile identity block must match the compact December 1 hierarchy",
)
require(
    "private var currentMeRows: some View {\n        Button {\n            path.append(\"profile\")" in ME
    and ".listRowInsets(EdgeInsets())" in ME
    and ".listRowSeparator(.hidden)" in ME
    and "RoundedRectangle(cornerRadius: 24, style: .continuous)" not in ME,
    "the profile identity block must sit directly on the page like December 1",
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
    and "Image(systemName: symbol)" in ME
    and "LinearGradient(" in ME
    and "private enum MeVisual" in ME
    and "static func colors(for action: String?) -> [Color]" in ME
    and "colors: MeVisual.colors(for: item.action)" in ME
    and "colors: MeVisual.violet" in ME
    and "Color(hexString: item.color" not in ME
    and ".stroke(Color.white.opacity(0.18), lineWidth: 0.5)" in ME,
    "me section labels and row symbols must use the December 1 native hierarchy",
)

print("me-native: passed")
