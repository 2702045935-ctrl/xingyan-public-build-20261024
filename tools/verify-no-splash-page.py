#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
STARTUP = (ROOT / "Sources" / "AppStartupView.swift").read_text(encoding="utf-8")
LIFE = (ROOT / "Sources" / "AppLifecycleMotion.swift").read_text(
    encoding="utf-8"
)
INFO = (ROOT / "Info.plist").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)
MAC_BUILD = (ROOT / "mac-build.sh").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("branded-splash verification failed: " + message)


require(
    "AppStartupView" in APP
    and "startupFinished" in APP
    and "AppStartupView(ready: !app.booting)" in APP,
    "the branded SwiftUI startup surface must cover boot and fade into the app",
)
require(
    'Image("LaunchLogo")' in STARTUP
    and "StartupLaunchHalo" in STARTUP
    and "StartupLaunchPulse" in STARTUP
    and "StartupLaunchGleam" in STARTUP
    and "Color.black" in STARTUP
    and "private static let experienceEnabled = true" in STARTUP
    and "entered" in STARTUP
    and "settled" in STARTUP
    and "sweeping" in STARTUP
    and "pulsing" in STARTUP
    and "TimelineView" not in STARTUP
    and "repeatForever" not in STARTUP
    and ".blur(" not in STARTUP
    and "AppBackgroundTransitionCoordinator.shared.start()" in STARTUP
    and "onFinished()" in STARTUP
    and "420_000_000" in STARTUP
    and "2_000_000_000" in STARTUP,
    "the launch surface must keep the native emblem continuous with one "
    "restrained X-style lift, annular pulse, monochrome gleam and clean fade",
)
require(
    "@MainActor\nfinal class AppBackgroundTransitionCoordinator" in LIFE
    and "UIApplication.willResignActiveNotification" in LIFE
    and "UIApplication.didBecomeActiveNotification" in LIFE
    and "final class AppBackgroundCurtainView: UIView" in LIFE
    and "UIBlurEffect(style: .systemUltraThinMaterialDark)" in LIFE
    and "UIBlurEffect(style: .systemThinMaterialDark)" not in LIFE
    and "UIImage(named: \"LaunchLogo\")" not in LIFE
    and "glassCard" not in LIFE
    and "emblem" not in LIFE
    and "setEmblemScale" not in LIFE
    and ".curveEaseInOut" in LIFE
    and "UIAccessibility.isReduceMotionEnabled" in LIFE,
    "the offscreen transition must be one reversible native frosted veil "
    "with no star emblem, glass card, icon shadow or extra scale animation, "
    "without stealing iOS's system app-switcher zoom",
)
require(
    "<key>UILaunchScreen</key>" in INFO
    and "<key>UIColorName</key><string>LaunchBg</string>" in INFO
    and "<key>UIImageName</key><string>LaunchLogo</string>" in INFO,
    "the native launch surface must include the centered LaunchLogo brand asset",
)
require(
    all((ROOT / name).is_file() for name in (
        "LaunchLogo.png",
        "LaunchLogo@2x.png",
        "LaunchLogo@3x.png",
    )),
    "all launch logo scales must exist",
)
require(
    "LaunchLogo.imageset" in WORKFLOW
    and "LaunchLogo.imageset" in MAC_BUILD
    and "cp LaunchLogo.png Assets.xcassets/LaunchLogo.imageset/LaunchLogo.png" in WORKFLOW
    and "cp LaunchLogo.png Assets.xcassets/LaunchLogo.imageset/LaunchLogo.png" in MAC_BUILD
    and "python3 tools/verify-no-splash-page.py" in WORKFLOW,
    "both build pipelines must package the branded launch asset",
)

print("branded-splash: passed")
