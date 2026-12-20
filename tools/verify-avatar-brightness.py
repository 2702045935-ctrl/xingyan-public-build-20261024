#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("avatar brightness verification failed: " + message)


require(
    "enum AvatarImageTone" not in CORE
    and 'CIFilter(name: "CIColorControls")' not in CORE
    and ".saturation(1.045)" not in CORE
    and ".brightness(0.010)" not in CORE
    and ".contrast(1.012)" not in CORE
    and ".saturation(" not in CORE[CORE.index("struct Avatar: View"):CORE.index("struct AvatarSphereFinish: View")],
    "avatars must keep the source photo's natural WhatsApp colour without "
    "per-image Core Image grading or SwiftUI colour filters",
)
require(
    '#wechat-tone' not in ROW
    and "AvatarImageTone.enhanced(source)" not in ROW
    and "NativeAvatarTonePipeline" not in ROW
    and "ImageStore.shared.putAvatar(thumbnailKey, source)" in ROW
    and "ImageStore.shared.putAvatar(cacheKey, source)" in ROW
    and "ImageStore.shared.loadImage(\n                path,\n                maxSide: 150\n            )"
    in ROW
    and "ImageStore.shared.put(toneKey, image)" not in ROW,
    "native avatars must load once through the shared image pipeline and "
    "publish the clean source image immediately without a tone job",
)
require(
    "python3 tools/verify-avatar-brightness.py" in WORKFLOW,
    "avatar brightness regression must run in the iOS gate",
)

print("avatar-brightness: passed")
