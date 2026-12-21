#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
NATIVE = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
MOSAIC = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("WhatsApp group avatar verification failed: " + message)


mosaic = MOSAIC[
    MOSAIC.index("struct GroupAvatarMosaic: View"):
    MOSAIC.index("struct QQAvatarFrame: View", MOSAIC.index("struct GroupAvatarMosaic: View"))
]
require(
    "struct GroupAvatarMosaic: View" in MOSAIC
    and 'fallbackIcon: "person.3.fill"' in mosaic
    and "fetchedMembers" not in mosaic
    and "RemoteImage(" not in mosaic
    and "memberIds.prefix" not in mosaic
    and "ZStack(alignment: .topLeading)" not in mosaic,
    "groups without a custom icon must use WhatsApp's single default group avatar",
)
require(
    "private struct GroupCreationAvatar: View" in PROFILE
    and "var image: UIImage? = nil" in PROFILE
    and 'fallbackIcon: "person.3.fill"' in PROFILE
    and "GroupCreationAvatar(\n                                size: 112" in PROFILE
    and "GroupMosaicGeometry.frames(" not in PROFILE
    and "Color.dyn(0xE2E2E7, 0x222528)" not in PROFILE,
    "group creation must show one editable group icon or the neutral default group avatar",
)
require(
    "let shown = Array(paths.prefix(1))" in NATIVE
    and "memberCount = 1" in NATIVE
    and "NativeGroupAvatarCache.shared.paths(" not in NATIVE
    and "memberIds.prefix(" not in NATIVE[NATIVE.index("final class NativeChatAvatarView"):],
    "native conversation avatars must render one custom icon or one default group icon",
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
    and "Color.dyn(0xD1D7DB, 0x3B4A54)" in MOSAIC
    and 'fallbackIcon: "person.3.fill"' in mosaic,
    "default group avatars must stay flat and neutral like WhatsApp",
)
server_builder = SERVER[
    SERVER.index("function buildGroupAvatar(chat)"):
    SERVER.index("function refreshGroupAvatar(chat)")
]
require(
    "function visibleChatAvatar(chat)" in SERVER
    and "chat.avatar = ''" in server_builder
    and "ffmpegExe()" not in server_builder
    and "-filter_complex" not in server_builder
    and "if (body.avatar !== undefined)" in SERVER
    and "avatar: visibleChatAvatar(chat)" in SERVER,
    "the server must stop generating member mosaics and expose only a single group icon",
)

print("whatsapp-group-avatar: passed")
