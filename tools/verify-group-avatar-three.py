#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
NATIVE = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
MOSAIC = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("three-member group avatar verification failed: " + message)


require(
    "GroupMosaicGeometry.usesDiagonalOverlap(count) ? 1 : 0" in NATIVE
    and "tileViews.forEach {" in NATIVE
    and "layer.borderColor = tileBorder.cgColor" in NATIVE,
    "native two- and three-member group avatars must use overlapping tiles",
)
require(
    "} else if users.count == 2 || users.count == 3 {" in PROFILE
    and "GroupMosaicGeometry.frames(" in PROFILE
    and ".stroke(\n                                Color.dyn(0xE2E2E7, 0x222528)" in PROFILE,
    "group creation preview must match the overlapping two/three-tile design",
)
require(
    "static func usesDiagonalOverlap(_ count: Int) -> Bool" in MOSAIC
    and "let sideRatio: CGFloat = count == 2 ? 0.62 : 0.53" in MOSAIC
    and "CGPoint(x: 0.35, y: 0.35)" in MOSAIC
    and "CGPoint(x: 0.65, y: 0.65)" in MOSAIC
    and "CGPoint(x: 0.29, y: 0.29)" in MOSAIC
    and "CGPoint(x: 0.69, y: 0.47)" in MOSAIC
    and "CGPoint(x: 0.44, y: 0.73)" in MOSAIC,
    "shared mosaic must use diagonal overlap for two and three members only",
)
require(
    "struct AvatarSphereFinish: View" in MOSAIC
    and "RadialGradient(" in MOSAIC
    and "center: UnitPoint(x: 0.31, y: 0.24)" in MOSAIC
    and "let compactScale: Double = side <= 52 ? 0.68" in MOSAIC
    and "static func tileGap(for avatarSide: CGFloat)" in MOSAIC
    and "static func tileCornerRadius(" in MOSAIC
    and "AvatarSphereFinish(" in MOSAIC
    and "private final class NativeGroupSphereOverlayView: UIView" in NATIVE
    and "highlight.type = .radial" in NATIVE
    and "sphereOverlay.isHidden = !group" in NATIVE
    and "sphereOverlay.setDark(dark)" in NATIVE,
    "group avatars must share one static spherical lighting material "
    "without touching personal avatars",
)

print("group-avatar-three: passed")
