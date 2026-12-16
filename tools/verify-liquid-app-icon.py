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
PACKAGE = (ROOT / "tools" / "build-liquid-icon-package.py").read_text(
    encoding="utf-8"
)
ASSETS = (ROOT / "tools" / "build-liquid-icon-assets.py").read_text(
    encoding="utf-8"
)
GENERATOR = (ROOT / "tools" / "generate-star-orbit-icon.py").read_text(
    encoding="utf-8"
)
INFO = (ROOT / "Info.plist").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("liquid app icon verification failed: " + message)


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
    and "AppIcon.icon" in PREPARER,
    "the build must consume committed liquid-glass rasters and produce an Icon Composer package",
)
require(
    "tools/build-liquid-icon-package.py" in PREPARER
    and "tools/build-liquid-icon-assets.py" not in PREPARER
    and (ROOT / "tools" / "build-liquid-icon-assets.py").is_file(),
    "raster generation stays reproducible without adding build-machine dependencies",
)
require(
    'p3("#42E6BE")' in PACKAGE
    and 'p3("#1763E7")' in PACKAGE
    and 'p3("#108B8B")' in PACKAGE
    and 'p3("#0A2D78")' in PACKAGE
    and 'compose("#42E6BE", "#1763E7", "#FFE078", 94)' in ASSETS
    and 'compose("#108B8B", "#0A2D78", "#EDBC58", 66)' in ASSETS
    and "(8, 102, 126)" in GENERATOR
    and "(2, 36, 62)" in GENERATOR
    and "(255, 219, 114, 238)" in GENERATOR,
    "the liquid icon must keep the sunny aqua-to-sky palette, warm sunlight "
    "accents and expressive deep-teal eyes",
)
require(
    "star_mask(star_size, 705, 325)" in GENERATOR
    and "(806, 1004, 1006, 1266)" in GENERATOR
    and "(1042, 1004, 1242, 1266)" in GENERATOR
    and "radius=212" not in ASSETS
    and 'save(light, "app-icon-starorbit-1024.png")' in ASSETS
    and '("icon-1024.png", 1024)' in ASSETS,
    "the app icon must keep one plump, readable star silhouette and eyes at "
    "60pt, avoid a fake inner frame, and propagate one asset to web/PWA icons",
)
for name in (
    "app-icon-liquid-orbit-1024.png",
    "app-icon-liquid-star-shadow-1024.png",
    "app-icon-liquid-star-1024.png",
    "app-icon-liquid-accents-1024.png",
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
        group.get("lighting") == "individual"
        and group.get("specular") is True
        and group.get("shadow", {}).get("kind") == "layer-color"
        and group.get("shadow", {}).get("opacity") == 0.34,
        "system specular lighting and depth shadow must stay enabled",
    )
    require(
        group.get("blur-material") == 0.22
        and group.get("translucency", {}).get("value") == 0.86,
        "the shared icon material must stay liquid, refractive and translucent",
    )
    require(
        len(group.get("layers", [])) == 4
        and manifest.get("fill-specializations", [])[0].get("appearance") == "dark"
        and manifest.get("fill-specializations", [])[1].get("appearance") == "tinted",
        "orbit, floating star shadow, star body, detail, dark and tinted variants must be packaged",
    )
    for layer in group["layers"]:
        require(
            (package / "Assets" / layer["image-name"]).is_file(),
            f"missing icon layer {layer['image-name']}",
        )

print("liquid-app-icon: passed")
