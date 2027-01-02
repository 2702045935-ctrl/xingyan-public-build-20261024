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
    "light_stops = (" in ASSET_BUILD
    and "(0.00, (20, 30, 156))" in ASSET_BUILD
    and "(0.34, (7, 97, 255))" in ASSET_BUILD
    and "(0.68, (15, 176, 255))" in ASSET_BUILD
    and "(1.00, (4, 44, 176))" in ASSET_BUILD
    and "(0.00, (16, 24, 140))" in ASSET_BUILD
    and "(0.68, (23, 184, 255))" in ASSET_BUILD
    and '(1.00, (3, 34, 150))' in ASSET_BUILD
    and 'light_base = background(light_stops, "#80E8FF")' in ASSET_BUILD
    and 'dark_base = background(dark_stops, "#78E0FF")' in ASSET_BUILD
    and "np.interp(t, positions, values)" in ASSET_BUILD
    and 'app-icon-liquid-glass-base-1024.png' in ASSET_BUILD
    and '"00-glass-base.png", "Tinted Glass Base", True' in PACKAGE_BUILD
    and "#20312B" not in ASSET_BUILD
    and "#101A17" not in ASSET_BUILD
    and 'p3("#0761FF")' in PACKAGE_BUILD
    and 'p3("#042CB0")' in PACKAGE_BUILD
    and 'p3("#075EFF")' in PACKAGE_BUILD
    and 'p3("#032296")' in PACKAGE_BUILD
    and 'p3("#141E9C")' not in PACKAGE_BUILD
    and 'p3("#0FB0FF")' not in PACKAGE_BUILD
    and 'p3("#10188C")' not in PACKAGE_BUILD
    and 'p3("#17B8FF")' not in PACKAGE_BUILD
    and "stops: tuple[tuple[float, tuple[int, int, int]], ...] = (" in GENERATOR
    and "(0.0, (20, 30, 156))" in GENERATOR
    and "(0.68, (15, 176, 255))" in GENERATOR
    and "premium_gradient(\n        SIZE,\n        stops,\n    )" in GENERATOR
    and 'clear_layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))'
    in GENERATOR
    and "def build_star_eyes() -> Image.Image:" in GENERATOR
    and "def build_star_glasses() -> Image.Image:" in GENERATOR
    and "def liquid_eye_mask(" in GENERATOR
    and "eye_mask = liquid_eye_mask(" in GENERATOR
    and "eye_light = eye_light.filter(ImageFilter.GaussianBlur(1.25))"
    in GENERATOR
    and "eye_bounce = eye_bounce.filter(ImageFilter.GaussianBlur(2.0))"
    in GENERATOR
    and "fill=(214, 248, 255, 224)" in GENERATOR
    and "fill=(56, 183, 255, 84)" in GENERATOR
    and "lens_boxes = (" in GENERATOR
    and "outline=(62, 174, 255, 234)" in GENERATOR
    and "outline=(244, 253, 255, 248)" in GENERATOR
    and "fill=(4, 27, 92, 188)" in GENERATOR
    and "return Image.alpha_composite(face, build_star_glasses())" in GENERATOR
    and "resample=Image.Resampling.BICUBIC" in GENERATOR
    and "icon = build_icon(layers=(clear_layer, shadow, star, eyes))"
    in GENERATOR
    and "app-icon-liquid-orbit-1024.png" not in ASSET_BUILD
    and "app-icon-liquid-accents-1024.png" not in ASSET_BUILD,
    "the Icon Composer package must use legal two-color system fills over a "
    "premium four-stop blue glass raster, with a dimensional main star, "
    "thoughtful upward gaze and frosted glass spectacles instead of orbit "
    "rings or extra accents",
)
require(
    "def linear_field(" in GENERATOR
    and "def radial_light(" in GENERATOR
    and "def mask_ring(" in GENERATOR
    and "shade_strength = linear_field(" in GENERATOR
    and "caustic_light = radial_light(" in GENERATOR
    and "lower_caustic = radial_light(" in GENERATOR
    and "optical_core = radial_light(" in GENERATOR
    and "rear_refraction = radial_light(" in GENERATOR
    and "bevel_reef = ImageChops.subtract(" in GENERATOR
    and "depth_band = ImageChops.subtract(" in GENERATOR
    and "fold_points = [" in GENERATOR
    and "fold_glow = fold_glow.filter(ImageFilter.GaussianBlur(14))" in GENERATOR
    and "fold_core = fold_core.filter(ImageFilter.GaussianBlur(2.6))" in GENERATOR
    and "Keep the raster star opaque white" in GENERATOR
    and "star_colour.putalpha(star_mask_image)" in GENERATOR
    and "(60, 146, 226)" in GENERATOR
    and "(235, 249, 255)" in GENERATOR
    and "rim_mask = mask_ring(" in GENERATOR
    and "transmitted_cobalt = radial_light(" in GENERATOR
    and "inner_rim_mask = ImageChops.subtract(" in GENERATOR
    and "spectral_bounce = radial_light(" in GENERATOR
    and "(247, 252, 255)" in GENERATOR
    and "(126, 178, 236)" in GENERATOR
    and "(204, 236, 255)" in GENERATOR
    and "(222, 246, 255)" in GENERATOR
    and "(142, 216, 255)" in GENERATOR
    and "(92, 202, 255)" in GENERATOR
    and "prism_aqua =" not in GENERATOR
    and "prism_violet =" not in GENERATOR
    and "prism_rose =" not in GENERATOR
    and "violet_rim =" not in GENERATOR
    and "(2, 32, 142)" in ASSET_BUILD
    and "(143, 228, 255)" not in ASSET_BUILD
    and "(64, 170, 255)" in ASSET_BUILD
    and "(38, 9, 98)" not in ASSET_BUILD
    and "(216, 182, 255)" not in ASSET_BUILD
    and "(255, 196, 248)" not in ASSET_BUILD,
    "the Liquid Glass main star must stay white and translucent, with "
    "sculpted white optical core, upper-left bevel reef, only a thin cool "
    "lower-right edge depth, pale ice refraction, a restrained white "
    "specular fold and crisp rim instead of colored dispersion",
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
    "app-icon-liquid-glass-base-1024.png",
    "app-icon-liquid-star-shadow-1024.png",
    "app-icon-liquid-star-1024.png",
    "app-icon-liquid-star-eyes-1024.png",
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
        == [
            p3("#0761FF"),
            p3("#042CB0"),
        ],
        "the icon package fill must stay within Icon Composer's legal "
        "two-color bright-blue to cobalt range",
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
        == [
            p3("#075EFF"),
            p3("#032296"),
        ],
        "the dark icon package fill must keep the same legal two-color "
        "bright-blue to deep-cobalt hierarchy",
    )
    require(
        group.get("lighting") == "individual"
        and group.get("specular") is True
        and group.get("shadow", {}).get("kind") == "layer-color"
        and group.get("shadow", {}).get("opacity") == 0.64,
        "system specular lighting and depth shadow must stay enabled",
    )
    require(
        group.get("blur-material") == 0.38
        and group.get("translucency", {}).get("value") == 0.88,
        "the shared icon material must stay liquid, refractive and translucent",
    )
    require(
        len(group.get("layers", [])) == 4
        and manifest.get("fill-specializations", [])[0].get("appearance") == "dark"
        and manifest.get("fill-specializations", [])[1].get("appearance") == "tinted",
        "the icon must package the full-bleed tinted glass base, main star "
        "shadow, main star glass body and liquid star eyes, with dark and "
        "tinted background specializations",
    )
    require(
        {layer.get("name") for layer in group.get("layers", [])}
        == {"Tinted Glass Base", "Star Shadow", "Star Body", "Star Eyes"},
        "the app icon must not contain orbit, decorative detail or "
        "additional accent layers beyond the two expressive liquid eyes on "
        "the seamless tinted glass base and main star",
    )
    require(
        any(
            layer.get("name") == "Tinted Glass Base"
            and layer.get("glass") is True
            for layer in group.get("layers", [])
        ),
        "the full-bleed background layer must use the same native Liquid "
        "Glass material as the Contacts add button",
    )
    require(
        any(
            layer.get("name") == "Star Eyes"
            and layer.get("glass") is True
            for layer in group.get("layers", [])
        ),
        "the two star eyes must use native Liquid Glass material with "
        "specular and lower transmitted highlights",
    )
    for layer in group["layers"]:
        require(
            (package / "Assets" / layer["image-name"]).is_file(),
            f"missing icon layer {layer['image-name']}",
        )

print("liquid-app-icon: passed")
