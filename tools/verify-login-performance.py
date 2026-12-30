#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
LOGIN = (ROOT / "Sources" / "HarmonyLoginView.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
STARTUP = (ROOT / "Sources" / "AppStartupView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("login-performance verification failed: " + message)


for source, name in ((LOGIN, "HarmonyLoginView"), (STARTUP, "AppStartupView")):
    require(
        "TimelineView" not in source,
        name + " must not install a per-frame timeline",
    )
    require(
        "repeatForever" not in source,
        name + " must not run a perpetual animation",
    )
    require(
        ".blur(" not in source,
        name + " must avoid live blur passes",
    )

require(
    'Image("LaunchLogo")' in STARTUP
    and "private struct StartupLaunchHalo" in STARTUP
    and "private struct StartupLaunchPulse" in STARTUP
    and "private struct StartupLaunchGleam" in STARTUP
    and 'RemoteImage(' not in STARTUP,
    "startup must use the native launch emblem with lightweight local geometry",
)
require(
    "reduceMotion" in LOGIN and "reduceMotion" in STARTUP,
    "login motions must respect Reduce Motion",
)
require(
    "private var brandAura" in LOGIN
    and "private func primaryLoginCapsule(" in LOGIN
    and 'title: Tr("微信登录")' in LOGIN
    and 'title: Tr("通过 Apple 登录")' in LOGIN
    and 'title: Tr("手机号登录")' in LOGIN
    and 'Button(Tr("账号密码登录"))' in LOGIN
    and "static let lightCanvas = Color(hex: 0xF6F2EA)" in CORE
    and "static let darkCanvas = Color(hex: 0x151517)" in CORE,
    "the native login page must match the approved light/dark brand design",
)
require(
    "static let loginGreen = Color(hex: 0x07C160)" in CORE
    and "static let seaBlue = Color(hex: 0x0A84FF)" in CORE
    and "private var loginGreen: Color { LoginTheme.loginGreen }" in LOGIN
    and "private var seaBlue: Color { LoginTheme.seaBlue }" in LOGIN
    and "? seaBlue" in LOGIN
    and "0x18BF79" not in LOGIN,
    "login colors must use only the approved highlight green and sea blue",
)
require(
    "if let v = l.accent" not in CORE
    and "if let v = l.accent2" not in CORE
    and "if let v = l.bg" not in CORE
    and "if let v = l.darkBg" not in CORE,
    "server branding must not override the approved login palette",
)
require(
    "AppleSignInCoordinator" in LOGIN
    and "startAppleLogin()" in LOGIN
    and "private var inlinePasswordPanel" in LOGIN
    and "inlinePassword = true" in LOGIN
    and "submitInlinePassword()" in LOGIN,
    "Apple registration and account-password login must be functional in place",
)
require(
    "private var heroIdentity" in LOGIN
    and "Avatar(" in LOGIN
    and 'UIImage(named: "LaunchLogo")' in LOGIN,
    "saved accounts must show the account avatar with a local brand fallback",
)
require(
    "static let height: CGFloat = 44" in LOGIN
    and ".background(cardFill, in: Capsule())" in LOGIN,
    "primary login capsules must use the approved compact 44pt system scale",
)
require(
    "minHeight: 44" in APP
    and ".background(LoginTheme.accent, in: Capsule())" in APP,
    "login submission controls must use the same 44pt capsule",
)
require(
    "python3 tools/verify-login-performance.py" in WORKFLOW,
    "the iOS workflow must enforce login performance",
)

print("login-performance: passed")
