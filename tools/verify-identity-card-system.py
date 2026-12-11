#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VISUAL = (ROOT / "Sources" / "XingyanIdentityCard.swift").read_text(
    encoding="utf-8"
)
CHAT = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(
    encoding="utf-8"
)
SHARE = (ROOT / "Sources" / "CardShareView.swift").read_text(
    encoding="utf-8"
)
PROFILE = (ROOT / "Sources" / "CardWechat.swift").read_text(
    encoding="utf-8"
)
QR = (ROOT / "Sources" / "MyQRNew.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("identity card system verification failed: " + message)


require(
    "enum XingyanIdentityVisual" in VISUAL
    and "static let width: CGFloat = ChatMessageSurface.cardWidth" in VISUAL
    and "static let radius: CGFloat = 22" in VISUAL
    and "static let avatarSide: CGFloat = 52" in VISUAL
    and "static var primaryInk: Color { Color.dyn(0x171B19, 0xFFFFFF) }" in VISUAL
    and "static var secondaryInk: Color" in VISUAL
    and "struct XingyanIdentityGlyph" in VISUAL
    and "struct XingyanIdentityCompactCard" in VISUAL,
    "identity cards must share one measured visual component",
)
require(
    "XingyanIdentityCompactCard(" in CHAT
    and "XingyanIdentityCompactCard(" in SHARE
    and "XingyanIdentityVisual.top" in PROFILE
    and "XingyanIdentityGlyph(size: 23)" in PROFILE,
    "chat, sharing and profile identity surfaces must use the same system",
)
require(
    "private var cleanIdentity" in QR
    and "private var cleanQRCard" in QR
    and "private var cleanActionList" in QR
    and "QRCanvas(" in QR
    and "OrbitIdentityMotif" not in QR
    and "RadialGradient" not in QR
    and "LinearGradient" not in QR,
    "My QR must use a quiet system-scale layout with the code as the "
    "single visual focus",
)
require(
    "PremiumGlassCard(radius: 18" not in CHAT
    and "PremiumGlassCard(radius: 20" not in SHARE
    and "XingyanIdentityVisual.chipFill" in PROFILE,
    "identity cards must not fall back to unrelated card geometry",
)
require(
    "private func identitySocialButton(" in PROFILE
    and "API.shared.statusLike(userId)" in PROFILE
    and "API.shared.feedFollow(" in PROFILE
    and "isFollowing" in PROFILE
    and "profileLikes" in PROFILE,
    "identity cards must expose real persisted like and follow actions",
)
require(
    "var isFollowing: Bool?" in (ROOT / "Sources" / "API.swift").read_text(
        encoding="utf-8"
    )
    and "profileLikes" in (ROOT / "server" / "server.js").read_text(
        encoding="utf-8"
    ),
    "identity card actions must be backed by social state from the server",
)
require(
    "python3 tools/verify-identity-card-system.py" in WORKFLOW,
    "identity card system must stay in the iOS build gate",
)

print("identity-card-system: passed")
