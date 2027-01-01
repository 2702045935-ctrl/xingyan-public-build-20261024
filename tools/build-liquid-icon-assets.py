#!/usr/bin/env python3
from __future__ import annotations

from pathlib import Path
import shutil

from PIL import Image, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
SIZE = 1024


def rgb(value: str) -> tuple[int, int, int]:
    value = value.lstrip("#")
    return tuple(
        int(value[index:index + 2], 16) for index in (0, 2, 4)
    )


def background(top: str, bottom: str, glow: str) -> Image.Image:
    mask = Image.linear_gradient("L").rotate(
        34, resample=Image.Resampling.BICUBIC
    ).resize((SIZE, SIZE), Image.Resampling.BICUBIC)
    canvas = Image.composite(
        Image.new("RGB", (SIZE, SIZE), rgb(bottom)),
        Image.new("RGB", (SIZE, SIZE), rgb(top)),
        mask,
    )

    def radial_bloom(
        source: Image.Image,
        center: tuple[float, float],
        radius: float,
        color: tuple[int, int, int],
        strength: float,
    ) -> Image.Image:
        mask = Image.new("L", (SIZE, SIZE), 0)
        cx = center[0] * SIZE
        cy = center[1] * SIZE
        extent = radius * SIZE
        ImageDraw.Draw(mask).ellipse(
            (
                cx - extent,
                cy - extent,
                cx + extent,
                cy + extent,
            ),
            fill=255,
        )
        mask = mask.filter(
            ImageFilter.GaussianBlur(max(1, extent * 0.54))
        )
        mask = mask.point(lambda value: int(value * strength))
        return Image.composite(
            Image.new("RGB", (SIZE, SIZE), color),
            source,
            mask,
        )

    canvas = radial_bloom(
        canvas,
        (0.27, 0.17),
        0.56,
        rgb(glow),
        0.28,
    )
    canvas = radial_bloom(
        canvas,
        (0.82, 0.84),
        0.54,
        (2, 32, 142),
        0.38,
    )
    canvas = radial_bloom(
        canvas,
        (0.45, 0.40),
        0.40,
        (64, 170, 255),
        0.10,
    )

    radial = Image.radial_gradient("L").resize(
        (SIZE, SIZE), Image.Resampling.BICUBIC
    )
    vignette = radial.point(lambda value: int(value * 0.22))
    canvas = Image.composite(
        Image.new("RGB", (SIZE, SIZE), (0, 0, 0)),
        canvas,
        vignette,
    )

    grain = Image.effect_noise((SIZE, SIZE), 1.6).convert("RGB")
    canvas = Image.blend(canvas, grain, 0.008)
    return canvas.convert("RGBA")


def compose(top: str, bottom: str, glow: str, rim_alpha: int) -> Image.Image:
    canvas = background(top, bottom, glow)
    for name in (
        "app-icon-liquid-star-shadow-1024.png",
        "app-icon-liquid-star-1024.png",
    ):
        layer = Image.open(ROOT / name).convert("RGBA")
        canvas = Image.alpha_composite(canvas, layer)
    return canvas


def backup(path: Path) -> None:
    if not path.exists():
        return
    target = path.with_name(path.stem + ".pre-liquid-v7" + path.suffix)
    if not target.exists():
        shutil.copy2(path, target)


def save(image: Image.Image, name: str) -> None:
    path = ROOT / name
    backup(path)
    image.convert("RGB").save(path, "PNG", optimize=True)


def main() -> None:
    # Match the tinted Liquid Glass used by the Contacts add button:
    # UIColor.dyn(0x0052D9, 0x0A62E8). The bright crown and deep base stay
    # inside that exact blue family instead of introducing a separate cyan.
    light = compose("#0A62E8", "#0052D9", "#66B8FF", 84)
    dark = compose("#0A62E8", "#0052D9", "#5AB4FF", 64)
    tinted = light.convert("L").convert("RGBA")

    save(light, "app-icon-liquid-glass-1024.png")
    save(dark, "app-icon-liquid-glass-dark-1024.png")
    save(tinted, "app-icon-liquid-glass-tinted-1024.png")
    save(light, "app-icon-starorbit-glass-1024.png")
    save(dark, "app-icon-starorbit-glass-dark-1024.png")
    save(tinted, "app-icon-starorbit-glass-tinted-1024.png")

    save(
        light.resize((120, 120), Image.Resampling.LANCZOS),
        "AppIcon60x60@2x.png",
    )
    save(
        light.resize((180, 180), Image.Resampling.LANCZOS),
        "AppIcon60x60@3x.png",
    )

    preview = Image.new("RGBA", (1180, 420), (236, 241, 248, 255))
    for index, icon in enumerate((light, dark, tinted)):
        tile = icon.resize((340, 340), Image.Resampling.LANCZOS)
        preview.alpha_composite(tile, (55 + index * 375, 40))
    save(preview, "app-icon-liquid-glass-preview-20261203.png")

    print("Built liquid glass icon assets")


if __name__ == "__main__":
    main()
