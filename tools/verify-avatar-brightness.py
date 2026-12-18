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
    "enum AvatarImageTone" in CORE
    and "private static let context = CIContext(" in CORE
    and 'CIFilter(name: "CIColorControls")' in CORE
    and "filter.setValue(1.045, forKey: kCIInputSaturationKey)" in CORE
    and "filter.setValue(0.010, forKey: kCIInputBrightnessKey)" in CORE
    and "filter.setValue(1.012, forKey: kCIInputContrastKey)" in CORE
    and ".saturation(1.045)" in CORE
    and ".brightness(0.010)" in CORE
    and ".contrast(1.012)" in CORE,
    "avatars must stay bright and saturated without lifting text layers",
)
require(
    '#wechat-tone' in ROW
    and "AvatarImageTone.enhanced(source)" in ROW
    and "NativeAvatarTonePipeline.shared.image(" in ROW
    and "ImageStore.shared.putAvatar(thumbnailKey, source)" in ROW
    and "ImageStore.shared.putAvatar(cacheKey, source)" in ROW
    and "ImageStore.shared.loadImage(\n                path,\n                maxSide: 150\n            )"
    in ROW
    and "ImageStore.shared.put(toneKey, image)" in ROW,
    "native avatars must load through the shared image pipeline, publish "
    "the raw image first, then apply coalesced tone enhancement",
)
require(
    "python3 tools/verify-avatar-brightness.py" in WORKFLOW,
    "avatar brightness regression must run in the iOS gate",
)

print("avatar-brightness: passed")
