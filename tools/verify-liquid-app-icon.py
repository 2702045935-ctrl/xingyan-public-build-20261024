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
    'p3("#58E0B2")' in PACKAGE
    and 'p3("#1677D9")' in PACKAGE
    and 'p3("#168C83")' in PACKAGE
    and 'p3("#0E337D")' in PACKAGE
    and 'compose("#58E0B2", "#1677D9", "#FFD96A", 96)' in ASSETS
    and 'compose("#168C83", "#0E337D", "#E8B44C", 64)' in ASSETS
    and "(4, 92, 111, 255)" in GENERATOR
    and "(255, 213, 105, 232)" in GENERATOR,
    "the liquid icon must keep the sunny aqua-to-sky palette, warm sunlight "
    "accents and deep-teal eye detail",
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
        and group.get("shadow", {}).get("opacity") == 0.36,
        "system specular lighting and depth shadow must stay enabled",
    )
    require(
        group.get("blur-material") == 0.30
        and group.get("translucency", {}).get("value") == 0.82,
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
