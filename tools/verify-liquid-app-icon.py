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
    'compose("#D68AFF", "#7430FF", "#F1D8FF", 84)' in ASSET_BUILD
    and 'compose("#7438D8", "#230C5E", "#B477FF", 64)' in ASSET_BUILD
    and "#20312B" not in ASSET_BUILD
    and "#101A17" not in ASSET_BUILD
    and 'p3("#D68AFF")' in PACKAGE_BUILD
    and 'p3("#7430FF")' in PACKAGE_BUILD
    and 'p3("#7438D8")' in PACKAGE_BUILD
    and 'p3("#230C5E")' in PACKAGE_BUILD
    and "top: tuple[int, int, int] = (214, 138, 255)" in GENERATOR
    and "bottom: tuple[int, int, int] = (116, 48, 255)" in GENERATOR
    and 'clear_layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))'
    in GENERATOR
    and "icon = build_icon(layers=(clear_layer, shadow, star, clear_layer))"
    in GENERATOR
    and "app-icon-liquid-orbit-1024.png" not in ASSET_BUILD
    and "app-icon-liquid-accents-1024.png" not in ASSET_BUILD,
    "the Liquid Glass app icon must use the approved high-luminance violet "
    "light and dark backgrounds with one clean dimensional main star instead "
    "of orbit rings, decorative accents or retired blue/green canvases",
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
    and "(72, 202, 255)" not in GENERATOR
    and "(13, 105, 224)" not in GENERATOR
    and "(184, 132, 255)" in GENERATOR
    and "(255, 135, 231)" not in GENERATOR
    and "(72, 28, 166)" in GENERATOR
    and "(2, 36, 132)" not in ASSET_BUILD
    and "(143, 228, 255)" not in ASSET_BUILD
    and "(216, 182, 255)" in ASSET_BUILD
    and "(255, 196, 248)" not in ASSET_BUILD,
    "the Liquid Glass main star must keep transmitted violet body depth, "
    "inner meniscus shadow, caustics and crisp glass highlights while the "
    "canvas stays inside one clean violet system without pink, cyan or "
    "rainbow accents",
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
        == [p3("#D68AFF"), p3("#7430FF")],
        "the light Liquid Glass icon fill must run from bright orchid violet "
        "to electric purple",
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
        == [p3("#7438D8"), p3("#230C5E")],
        "the dark Liquid Glass icon fill must remain a deep readable violet",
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
