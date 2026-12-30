#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
NATIVE = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(
    encoding="utf-8"
)
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("avatar 9.5 verification failed: " + message)


require(
    "tileContainer.backgroundColor = .clear" in NATIVE
    and "private let placeholderSurface = CAGradientLayer()" in NATIVE
    and "placeholderSurface.colors = dark" in NATIVE
    and "placeholderSurface.isHidden = showsMosaic" in NATIVE
    and "private func placeholderColor(_ dark: Bool)" in NATIVE
    and "let monogramSize = max(9, min(23, avatarSide * 0.42))" in NATIVE
    and "UIImage.SymbolConfiguration(" in NATIVE
    and "weight: .medium" in NATIVE,
    "missing-photo avatars must use one quiet tonal surface, optically "
    "weighted monogram/group glyphs and clean antialiased circular geometry",
)
require(
    "applyPhotoFinish(" in NATIVE
    and "imageView.layer.borderWidth = 0.4" in NATIVE
    and "imageView.layer.borderWidth = 0.32" in NATIVE
    and "imageView.layer.borderWidth = 0.8" in NATIVE
    and "imageView.backgroundColor = .clear" in NATIVE
    and "ImageStore.shared.putAvatar(thumbnailKey, source)" in NATIVE
    and "AvatarImageTone" not in NATIVE,
    "real photos must keep the clean natural source pixels with only a "
    "sub-pixel optical rim, while two/three-member overlap gets a restrained seam",
)
require(
    "return 1.6" in CORE
    and "return shortSide * 0.5" in CORE
    and "let preferred: CGFloat = avatarSide >= 76" in CORE
    and "shortSide * 0.22" in CORE
    and ".background(Color.clear)" in CORE,
    "shared group mosaic geometry must use circular two/three-member tiles, "
    "softer rounded grid tiles and transparent seams",
)
require(
    "python3 tools/verify-avatar-95.py" in WORKFLOW,
    "the 9.5 avatar refinement must be part of the iOS build gate",
)

print("avatar-95: passed")
