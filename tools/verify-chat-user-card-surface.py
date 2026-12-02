#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MEDIA = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8")
CONTACT = (ROOT / "Sources" / "CardWechat.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat user card verification failed: " + message)


require(
    "struct UserCardBubble: View" in MEDIA
    and "tint: scheme == .dark ? Color.white.opacity(0.012)" in MEDIA
    and "Color.black.opacity(0.008)" in MEDIA
    and "tint: scheme == .dark ? C.green.opacity(0.045)" not in MEDIA,
    "received identity cards must keep a neutral glass surface without a green glow",
)
require(
    "private var contactBackdrop: some View" in CONTACT
    and "Color.white.opacity(scheme == .dark ? 0.045 : 0.34)" in CONTACT
    and "RadialGradient(colors: [green.opacity(scheme == .dark ? 0.09 : 0.12)" not in CONTACT,
    "the profile-card backdrop must be neutral instead of casting green ambient light",
)

print("chat-user-card-surface: passed")
