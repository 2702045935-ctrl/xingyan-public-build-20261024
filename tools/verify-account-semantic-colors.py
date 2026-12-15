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
    "private var switchAccent: Color { AppSemanticColor.accent }" in SWITCH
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
    "Color.dyn(0x0F8B65, 0x36CA95)" in SIDEBAR
    and "Color.dyn(0xFF3B30, 0xFF453A)" in SIDEBAR
    and "AppSemanticColor" not in SIDEBAR,
    "the sidebar must stay on its previous palette because only account "
    "switching was requested to adopt the shared semantic colors",
)
require(
    "if scheme == .dark {\n                Color.black" in SIDEBAR,
    "semantic color unification must not change the dark sidebar background",
)
require(
    "python3 tools/verify-account-semantic-colors.py" in WORKFLOW,
    "account semantic color regression must run in the iOS gate",
)

print("account-semantic-colors: passed")
