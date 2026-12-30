#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
LAUNCH = (ROOT / "Sources" / "LaunchCover.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
SETTINGS = (ROOT / "Sources" / "AppleSettingsView.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("launch cover verification failed: " + message)


require(
    "final class LaunchCoverStore" in LAUNCH
    and 'UserDefaults.standard.string(forKey: "chris.launchCover")' in LAUNCH
    and "func start()" in LAUNCH
    and "private static let experienceEnabled = false" in LAUNCH
    and "1_250_000_000" in LAUNCH
    and "struct LaunchCoverOverlay" in LAUNCH
    and "launchCover.visible" in APP,
    "launch covers must use a cached, non-blocking startup overlay",
)
require(
    "struct LaunchCoverSettingsView" in LAUNCH
    and "PhotoPicker" in LAUNCH
    and "API.shared.uploadCover" in LAUNCH
    and "API.shared.setLaunchCover" in LAUNCH
    and 'SettingsIconRow(' in SETTINGS
    and 'Tr("启动页封面")' in SETTINGS
    and "app.me?.ops == true" in SETTINGS,
    "only administrators may choose and replace the app launch cover",
)
require(
    "parts[1] === 'launch-cover'" in SERVER
    and "isOpsUser(user)" in SERVER
    and "db.branding.launchCover" in SERVER
    and "var launchCover: String?" in API
    and "python3 tools/verify-launch-cover.py" in WORKFLOW,
    "launch cover persistence must be admin-only and cached through branding",
)

print("launch-cover: passed")
