#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
COVER = (ROOT / "Sources" / "DepthHeroCover.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "ProfileEditNew.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("profile depth cover verification failed: " + message)


require(
    "VNGenerateForegroundInstanceMaskRequest()" in COVER
    and "generateScaledMaskForImage(" in COVER
    and "CIFilter(name: \"CIBlendWithMask\")" in COVER
    and "Task.detached(priority: .userInitiated)" in COVER
    and "private static let cache = NSCache<NSString, UIImage>()" in COVER,
    "the cover must generate and cache a generic subject mask offline",
)
require(
    "UIInterpolatingMotionEffect(" in COVER
    and "horizontal: 7.5, vertical: 4.8" in COVER
    and "contactShadow" in COVER
    and "UIAccessibility.isReduceMotionEnabled" in COVER,
    "the foreground, background and contact shadow need restrained layered "
    "parallax with a reduced-motion fallback",
)
require(
    "DepthHeroCover(" in PROFILE
    and "height: 230" in PROFILE
    and ".frame(height: 230)" in PROFILE
    and ".frame(height: 258, alignment: .top)" in PROFILE
    and ".padding(.horizontal, -16)" in PROFILE
    and ".padding(.top, 190)" in PROFILE,
    "the profile editor hero must be a full-width immersive cover rather "
    "than a small preview card",
)
require(
    "python3 tools/verify-profile-depth-cover.py" in WORKFLOW,
    "profile depth-cover regression must stay in the iOS build gate",
)

print("profile-depth-cover: passed")
