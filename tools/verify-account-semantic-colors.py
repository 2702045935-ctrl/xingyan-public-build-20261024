#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ORBIT = (ROOT / "Sources" / "OrbitTheme.swift").read_text(encoding="utf-8")
SWITCH = (ROOT / "Sources" / "SwitchAccountView.swift").read_text(
    encoding="utf-8"
)
SIDEBAR = (ROOT / "Sources" / "AccountSidebarView.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("account semantic colors verification failed: " + message)


require(
    "enum AppSemanticColor" in ORBIT
    and "static var accent: Color { OrbitTheme.jade }" in ORBIT
    and "static var accentDeep: Color { OrbitTheme.jadeDeep }" in ORBIT
    and "static var highlight: Color { OrbitTheme.jadeHighlight }" in ORBIT
    and "static var accentSoft: Color { OrbitTheme.jadeSoft }" in ORBIT
    and "static var positive: Color { OrbitTheme.jade }" in ORBIT
    and "static var warning: Color { OrbitTheme.gold }" in ORBIT
    and "static var danger: Color { C.red }" in ORBIT
    and "static var primaryText: Color { OrbitTheme.ink }" in ORBIT
    and "static var secondaryText: Color { OrbitTheme.secondary }" in ORBIT
    and "static var tertiaryText: Color { OrbitTheme.tertiary }" in ORBIT
    and "static var divider: Color { OrbitTheme.divider }" in ORBIT
    and "static var surface: Color { OrbitTheme.raised }" in ORBIT,
    "the app must expose one shared meaning for accent, positive, warning, "
    "danger, text and surfaces",
)

require(
    "private var switchAccent: Color { AppSemanticColor.highlight }" in SWITCH
    and "AppCanvas.color(appearance: app.appearance, scheme: scheme)" in SWITCH
    and "private var accountCardFill: Color {\n        AppSemanticColor.surface"
    in SWITCH
    and "AppSemanticColor.danger" in SWITCH
    and "private func accountAccent(_: Int) -> Color {\n        AppSemanticColor.accent"
    in SWITCH
    and "0x25D366" not in SWITCH
    and "CheckmarkVisual.blue" not in SWITCH
    and "Color.accentColor" not in SWITCH
    and "C.red" not in SWITCH,
    "the account switcher must use the shared jade selection, red danger and "
    "global canvas/surface tokens instead of local WhatsApp blue/green values",
)
require(
    "private var switchingOverlay: some View" in SWITCH
    and "ProgressView()\n                        .controlSize(.regular)\n                        .tint(switchAccent)"
    in SWITCH
    and '.accessibilityLabel(Tr("正在切换…"))' in SWITCH
    and ".interactiveDismissDisabled(!busy.isEmpty)" in SWITCH,
    "account switching must expose one native jade progress indicator and "
    "block overlapping switch actions while busy",
)

require(
    "private var primaryInk: Color { AppSemanticColor.primaryText }" in SIDEBAR
    and "private var secondaryInk: Color { AppSemanticColor.secondaryText }"
    in SIDEBAR
    and "private var tertiaryInk: Color { AppSemanticColor.tertiaryText }"
    in SIDEBAR
    and "private var rule: Color { AppSemanticColor.divider }" in SIDEBAR
    and "private var accent: Color { AppSemanticColor.highlight }" in SIDEBAR
    and "private var danger: Color { AppSemanticColor.danger }" in SIDEBAR
    and all(
        token not in SIDEBAR
        for token in (
            "0x0F8B65",
            "0x36CA95",
            "0xFF3B30",
            "0xFF453A",
            "0x6C5CE7",
            "0x24B8A6",
            "0x5A45FF",
            "0xFFB65C",
            "0xD96C4B",
            "0xFF9F43",
            "0x2979FF",
            "0x19A7CE",
            "0x2D8CFF",
            "0xFFC76B",
        )
    )
    and "private enum AccountSidebarAtmosphere" in SIDEBAR
    and "AccountSidebarAtmosphere.game" in SIDEBAR
    and "AccountSidebarAtmosphere.music" in SIDEBAR
    and "AccountSidebarAtmosphere.miniApp" in SIDEBAR
    and "blur(radius: 34)" not in SIDEBAR,
    "the sidebar must share semantic text, divider, accent and danger tokens "
    "while keeping category colour only in the compact artwork and glyphs",
)
require(
    "NativeFrostedHeaderMaterial(chrome: false)" in SIDEBAR
    and "if scheme == .dark {\n                    Color.black" not in SIDEBAR
    and "sidebarWallpaperGhost" in SIDEBAR
    and ".saturation(scheme == .dark ? 0.34 : 0.54)" in SIDEBAR
    and "Color.dyn(0xF7F5F2, 0x151517)" in SIDEBAR
    and "Color.dyn(0xFFFFFC, 0x1E1F22)" in SIDEBAR
    and "private var cardStroke: Color" in SIDEBAR,
    "semantic colour unification must use one native translucent material "
    "base while preserving lunar/soft-white surfaces, elevated cards and "
    "the wallpaper as only a restrained depth layer",
)
require(
    "python3 tools/verify-account-semantic-colors.py" in WORKFLOW,
    "account semantic color regression must run in the iOS gate",
)

print("account-semantic-colors: passed")
