#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SIDEBAR = (ROOT / "Sources" / "AccountSidebarView.swift").read_text(
    encoding="utf-8"
)
EN = (ROOT / "Sources" / "L10nEnglishSupplement.swift").read_text(
    encoding="utf-8"
)
RU = (ROOT / "Sources" / "L10nRussian.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)
TOPBAR = SIDEBAR.split("private var topBar: some View", 1)[1].split(
    "private func categoryGlyph", 1
)[0]
SWITCH = SIDEBAR.split("private struct SidebarThemeSwitch: View", 1)[1].split(
    "struct AccountSidebarOverlay: View", 1
)[0]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("sidebar theme switch verification failed: " + message)


require(
    "private struct SidebarThemeSwitch: View" in SIDEBAR
    and "@EnvironmentObject private var app: AppState" in SWITCH
    and 'app.setAppearance(isDark ? "light" : "dark")' in SWITCH
    and "UIImpactFeedbackGenerator(style: .light)" in SWITCH
    and '"moon.stars.fill" : "sun.max.fill"' in SWITCH
    and "Image(systemName: symbolName)" in SWITCH
    and "@ViewBuilder\n    private var activeSymbol" in SWITCH
    and ".contentTransition(.symbolEffect(.replace))" in SWITCH
    and ".symbolEffect(.bounce, value: isDark)" in SWITCH
    and "RadialGradient(" in SWITCH
    and "LinearGradient(" in SWITCH
    and "Capsule(style: .continuous)" in SWITCH
    and "private var orbOffset: CGFloat" in SWITCH
    and "isDark ? 10 : -10" in SWITCH
    and ".offset(x: orbOffset)" in SWITCH
    and ".frame(width: 56, height: 36)" in SWITCH
    and "HStack(spacing: 0)" not in SWITCH
    and ".interactiveSpring(" in SWITCH
    and "withAnimation(" not in SWITCH,
    "the sidebar must expose one celestial switch whose single orb morphs "
    "between the active sun and moon symbols with native motion",
)
require(
    "SidebarThemeSwitch()" in TOPBAR
    and TOPBAR.index("SidebarThemeSwitch()") < TOPBAR.index("Button(action: onClose)"),
    "the celestial appearance switch must sit in the fixed sidebar header before close",
)
require(
    '.accessibilityLabel(Tr("深浅模式"))' in SWITCH
    and '.accessibilityValue(isDark ? Tr("深色") : Tr("浅色"))' in SWITCH
    and '"深浅模式":' in EN
    and '"深浅模式":' in RU
    and '"双击切换外观":' in EN
    and '"双击切换外观":' in RU,
    "the sidebar switch must expose localized accessible light and dark state",
)
require(
    "python3 tools/verify-sidebar-theme-switch.py" in WORKFLOW,
    "the sidebar sun/moon switch regression must run in the iOS gate",
)

print("sidebar-theme-switch: passed")
