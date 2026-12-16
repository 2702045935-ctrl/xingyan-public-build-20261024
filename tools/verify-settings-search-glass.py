#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SETTINGS = (ROOT / "Sources" / "AppleSettingsView.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("settings search glass verification failed: " + message)


require(
    "private var settingsSearchBar: some View" in SETTINGS
    and ".safeAreaInset(edge: .top, spacing: 0)" in SETTINGS
    and "Color.clear.frame(height: 50)" in SETTINGS
    and ".overlay(alignment: .top)" in SETTINGS
    and "settingsSearchBar\n                .padding(.horizontal, 14)"
    in SETTINGS
    and "if isSearching {" in SETTINGS
    and "ForEach(searchMatches)" in SETTINGS
    and "private var searchMatches: [SettingsSearchEntry]" in SETTINGS,
    "the real settings root search must float inside the content layer "
    "instead of becoming a navigation-bar field, and must filter immediately",
)
require(
    "NativeMediaGlassSurface(" in SETTINGS
    and "shape: AnyShape(Capsule(style: .continuous))" in SETTINGS
    and "showsEdge: true" in SETTINGS
    and ".frame(height: 38)" in SETTINGS
    and ".padding(.horizontal, 12)" in SETTINGS
    and 'Image(systemName: "magnifyingglass")' in SETTINGS
    and 'Image(systemName: "xmark.circle.fill")' in SETTINGS
    and 'TextField(Tr("搜索设置"), text: $searchText)' in SETTINGS
    and "@FocusState private var searchFocused: Bool" in SETTINGS,
    "the floating settings search must use one native adaptive glass capsule "
    "with focused editing and a clear affordance",
)
require(
    "python3 tools/verify-settings-search-glass.py" in WORKFLOW,
    "the settings glass search regression must stay in the iOS gate",
)

print("settings-search-glass: passed")
