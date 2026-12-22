#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
NATIVE = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
MOSAIC = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("three-member group avatar verification failed: " + message)


require(
    "GroupMosaicGeometry.usesDiagonalOverlap(count) ? 1 : 0" not in NATIVE
    and "tileViews.forEach {" in NATIVE
    and "imageView.layer.borderWidth = 0" in NATIVE
    and "layer.borderColor = tileBorder.cgColor" in NATIVE,
    "native group avatars must use clean borderless WhatsApp-style tiles",
)
require(
    "} else if users.count == 2 || users.count == 3 {" in PROFILE
    and "GroupMosaicGeometry.frames(" in PROFILE
    and "Color.dyn(0xE2E2E7, 0x222528)" not in PROFILE,
    "group creation preview must match the clean overlapping two/three-tile design",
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
    and "AvatarSphereFinish(" not in MOSAIC
    and "AvatarSystemEdge" not in MOSAIC
    and "private final class NativeGroupSphereOverlayView: UIView" not in NATIVE
    and "sphereOverlay" not in NATIVE
    and "tileContainer.layer.borderWidth = 0" in NATIVE
    and "layer.shadowOpacity = 0" in NATIVE
    and "Color.dyn(0xD1D7DB, 0x3B4A54)" in MOSAIC,
    "conversation group avatars must use flat WhatsApp mosaic tiles without "
    "spherical gloss, rim light, border or shadow",
)
server_builder = SERVER[
    SERVER.index("function buildGroupAvatar(chat)"):
    SERVER.index("function refreshGroupAvatar(chat)")
]
require(
    "const DEFAULT_GROUP_AVATAR = ''" in SERVER
    and "const LEGACY_PUBLIC_GROUP_AVATAR = 'https://mail.xingyanmail.site/xy/api/group-default-avatar'" in SERVER
    and "const LEGACY_EMBEDDED_GROUP_AVATAR = 'data:image/png;base64," in SERVER
    and "function visibleChatAvatar(chat)" in SERVER
    and "chat.avatar = DEFAULT_GROUP_AVATAR" in server_builder
    and "ffmpegExe()" not in server_builder
    and "-filter_complex" not in server_builder
    and "parts[0] === 'group-default-avatar'" in SERVER
    and (ROOT / "server" / "public" / "group-default.png").is_file(),
    "the server must leave default group avatars empty so clients render "
    "WhatsApp-style member mosaics",
)

print("group-avatar-three: passed")
