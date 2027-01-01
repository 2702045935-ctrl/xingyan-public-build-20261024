#!/usr/bin/env python3
from pathlib import Path
import json
import struct
import subprocess
import sys
import tempfile


ROOT = Path(__file__).resolve().parents[1]
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)
PREPARER = (ROOT / "tools" / "prepare-liquid-icon.sh").read_text(encoding="utf-8")
PACKAGE_BUILD = (ROOT / "tools" / "build-liquid-icon-package.py").read_text(
    encoding="utf-8"
)
ASSET_BUILD = (ROOT / "tools" / "build-liquid-icon-assets.py").read_text(
    encoding="utf-8"
)
GENERATOR = (ROOT / "tools" / "generate-star-orbit-icon.py").read_text(
    encoding="utf-8"
)
INFO = (ROOT / "Info.plist").read_text(encoding="utf-8")
ICON_BUILDER = GENERATOR[
    GENERATOR.index("def build_icon("):
    GENERATOR.index("def main()")
]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("liquid app icon verification failed: " + message)


def p3(hex_value: str) -> str:
    value = hex_value.lstrip("#")
    channels = [
        int(value[index:index + 2], 16) / 255
        for index in (0, 2, 4)
    ]
    return (
        "display-p3:"
        + ",".join(f"{channel:.5f}" for channel in channels)
        + ",1.00000"
    )


require(
    "<key>CFBundleIconName</key>" in INFO
    and "<string>AppIcon</string>" in INFO,
    "the bundle must select the AppIcon asset catalog instead of only loose PNGs",
)
require(
    "bash tools/prepare-liquid-icon.sh ." in WORKFLOW
    and "xcrun actool AppIcon.icon Assets.xcassets" in WORKFLOW
    and "--app-icon AppIcon" in WORKFLOW
    and "--include-all-app-icons" in WORKFLOW,
    "Xcode 26 must compile the layered iOS icon catalog and all generated sizes",
)
require(
    "tools/build-liquid-icon-package.py" in PREPARER
    and "tools/build-liquid-icon-assets.py" not in PREPARER
    and (ROOT / "tools" / "build-liquid-icon-assets.py").is_file()
    and "AppIcon.icon" in PREPARER,
    "the build must consume committed liquid-glass rasters and produce an Icon Composer package",
)
require(
    'compose("#5AB8FF", "#0A6CFF", "#D6EEFF", 84)' in ASSET_BUILD
    and 'compose("#1464D8", "#06306F", "#70B8FF", 64)' in ASSET_BUILD
    and "#20312B" not in ASSET_BUILD
    and "#101A17" not in ASSET_BUILD
    and 'p3("#5AB8FF")' in PACKAGE_BUILD
    and 'p3("#0A6CFF")' in PACKAGE_BUILD
    and 'p3("#1464D8")' in PACKAGE_BUILD
    and 'p3("#06306F")' in PACKAGE_BUILD
    and "top: tuple[int, int, int] = (90, 184, 255)" in GENERATOR
    and "bottom: tuple[int, int, int] = (10, 108, 255)" in GENERATOR
    and 'clear_layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))'
    in GENERATOR
    and "icon = build_icon(layers=(clear_layer, shadow, star, clear_layer))"
    in GENERATOR
    and "app-icon-liquid-orbit-1024.png" not in ASSET_BUILD
    and "app-icon-liquid-accents-1024.png" not in ASSET_BUILD,
    "the Liquid Glass app icon must use a clean high-luminance Apple-blue "
    "light and deep Apple-blue dark background with one dimensional main "
    "star instead of orbit rings, decorative accents or green canvases",
)
require(
    "def linear_field(" in GENERATOR
    and "def radial_light(" in GENERATOR
    and "def mask_ring(" in GENERATOR
    and "shade_strength = linear_field(" in GENERATOR
    and "caustic_light = radial_light(" in GENERATOR
    and "rim_mask = mask_ring(" in GENERATOR
    and "transmitted_cobalt = radial_light(" in GENERATOR
    and "inner_rim_mask = ImageChops.subtract(" in GENERATOR
    and "spectral_bounce = radial_light(" in GENERATOR
    and "(13, 105, 224)" in GENERATOR
    and "(18, 132, 255)" in GENERATOR
    and "(190, 228, 255)" in GENERATOR
    and "(0, 55, 148)" in GENERATOR
    and "(255, 135, 231)" not in GENERATOR
    and "(184, 132, 255)" not in GENERATOR
    and "(2, 36, 132)" in ASSET_BUILD
    and "(143, 228, 255)" not in ASSET_BUILD
    and "(132, 212, 255)" in ASSET_BUILD
    and "(38, 9, 98)" not in ASSET_BUILD
    and "(216, 182, 255)" not in ASSET_BUILD
    and "(255, 196, 248)" not in ASSET_BUILD,
    "the Liquid Glass main star must keep transmitted blue-glass body depth, "
    "inner meniscus shadow, caustics and crisp glass highlights while the "
    "canvas stays inside one clean Apple-blue system without pink, orange "
    "or rainbow accents",
)
require(
    "def radial_bloom(" in ASSET_BUILD
    and "def glass_rim(" not in ASSET_BUILD
    and "return glass_rim(" not in ASSET_BUILD
    and "outline=(48, 8, 112, 58)" not in ASSET_BUILD
    and "ImageDraw.Draw(rim)" not in ICON_BUILDER
    and "rounded_rectangle(" not in ICON_BUILDER
    and 'return background.convert("RGB")' in ICON_BUILDER,
    "the flattened Home Screen icon and layered package must keep one "
    "seamless liquid-glass canvas without an orbit square, inset border, "
    "glass surround rim or extra decorative frame",
)
for name in (
    "app-icon-liquid-star-shadow-1024.png",
    "app-icon-liquid-star-1024.png",
):
    data = (ROOT / name).read_bytes()
    require(data.startswith(b"\x89PNG\r\n\x1a\n"), f"{name} must be PNG")
    width, height = struct.unpack(">II", data[16:24])
    require((width, height) == (1024, 1024), f"{name} must be 1024x1024")
    require(data[25] in (4, 6), f"{name} must contain alpha")

for name, expected in (
    ("app-icon-liquid-glass-1024.png", (1024, 1024)),
    ("app-icon-liquid-glass-dark-1024.png", (1024, 1024)),
    ("AppIcon60x60@2x.png", (120, 120)),
    ("AppIcon60x60@3x.png", (180, 180)),
):
    data = (ROOT / name).read_bytes()
    require(data.startswith(b"\x89PNG\r\n\x1a\n"), f"{name} must be PNG")
    width, height = struct.unpack(">II", data[16:24])
    require((width, height) == expected, f"{name} has the wrong dimensions")
    require(data[25] == 2, f"{name} must be opaque RGB")

require(
    (ROOT / "app-icon-liquid-glass-preview-20261203.png").is_file(),
    "liquid light, dark and tinted previews must be generated",
)

with tempfile.TemporaryDirectory() as temp:
    subprocess.run(
        [
            sys.executable,
            str(ROOT / "tools" / "build-liquid-icon-package.py"),
            "--output",
            temp,
        ],
        check=True,
        stdout=subprocess.DEVNULL,
    )
    package = Path(temp) / "AppIcon.icon"
    manifest = json.loads((package / "icon.json").read_text(encoding="utf-8"))
    require(len(manifest.get("groups", [])) == 1, "one composed icon group is required")
    group = manifest["groups"][0]
    require(
        manifest.get("fill", {}).get("linear-gradient")
        == [p3("#5AB8FF"), p3("#0A6CFF")],
        "the light Liquid Glass icon fill must run from bright Apple blue "
        "to saturated Apple blue",
    )
    specializations = manifest.get("fill-specializations", [])
    dark_fill = next(
        (
            item.get("value", {})
            for item in specializations
            if item.get("appearance") == "dark"
        ),
        {},
    )
    require(
        dark_fill.get("linear-gradient")
        == [p3("#1464D8"), p3("#06306F")],
        "the dark Liquid Glass icon fill must remain a deep readable Apple blue",
    )
    require(
        group.get("lighting") == "individual"
        and group.get("specular") is True
        and group.get("shadow", {}).get("kind") == "layer-color",
        "system specular lighting and depth shadow must stay enabled",
    )
    require(
        group.get("blur-material") == 0.38
        and group.get("translucency", {}).get("value") == 0.88,
        "the shared icon material must stay liquid, refractive and translucent",
    )
    require(
        len(group.get("layers", [])) == 2
        and manifest.get("fill-specializations", [])[0].get("appearance") == "dark"
        and manifest.get("fill-specializations", [])[1].get("appearance") == "tinted",
        "only the main star shadow and main star glass body may be packaged, "
        "with dark and tinted background specializations",
    )
    require(
        {layer.get("name") for layer in group.get("layers", [])}
        == {"Star Shadow", "Star Body"},
        "the app icon must not contain orbit, decorative detail, eyes or "
        "additional accent layers",
    )
    for layer in group["layers"]:
        require(
            (package / "Assets" / layer["image-name"]).is_file(),
            f"missing icon layer {layer['image-name']}",
        )

print("liquid-app-icon: passed")
