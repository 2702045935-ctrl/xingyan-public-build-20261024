#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
STARTUP = (ROOT / "Sources" / "AppStartupView.swift").read_text(encoding="utf-8")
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
    "StartupStarMark(" in STARTUP
    and "StartupStarShape" in STARTUP
    and "private var startupGlasses" in STARTUP
    and "private func blinkLoop() async" in STARTUP
    and "private func glanceLoop() async" in STARTUP
    and "eyeBlink" in STARTUP
    and "Color.black" in STARTUP
    and "aura(" in STARTUP
    and "onFinished()" in STARTUP
    and "private static let experienceEnabled = false" in STARTUP
    and "420_000_000" in STARTUP
    and "2_000_000_000" in STARTUP,
    "the startup surface must render the animated Q star, glasses, blink, "
    "black canvas and colour aura",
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
