#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("settings search glass verification failed: " + message)


require(
    'NavBar(title: Tr("设置"), back: { dismiss() })\n'
    "            ZStack(alignment: .top)"
    in ME
    and ".safeAreaInset(edge: .top, spacing: 0)" in ME
    and "Color.clear.frame(height: 52)" in ME
    and "settingsSearchBar\n                    .padding(.horizontal, 14)"
    in ME
    and "searchResultList\n                        .background(C.pageBg)\n"
        "                        .padding(.top, 54)"
    in ME,
    "settings search must float inside the content layer instead of "
    "becoming a top navigation strip",
)
require(
    "GlassBackground(shape: Capsule(style: .continuous)" in ME
    and ".frame(height: 38)" in ME
    and ".padding(.horizontal, 12)" in ME
    and "Image(systemName: \"xmark.circle.fill\")" in ME
    and "native: true" in ME,
    "the floating settings search must use one precise native glass capsule",
)
require(
    "python3 tools/verify-settings-search-glass.py" in WORKFLOW,
    "the settings glass search regression must stay in the iOS gate",
)

print("settings-search-glass: passed")
