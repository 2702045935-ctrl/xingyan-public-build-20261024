#!/usr/bin/env python3
from __future__ import annotations

from pathlib import Path
import shutil

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
SIZE = 1024


def rgb(value: str) -> tuple[int, int, int]:
    value = value.lstrip("#")
    return tuple(
        int(value[index:index + 2], 16) for index in (0, 2, 4)
    )


def gradient_stops(
    stops: tuple[tuple[float, tuple[int, int, int]], ...],
) -> Image.Image:
    y, x = np.mgrid[0:SIZE, 0:SIZE]
    t = np.clip((x * 0.36 + y * 0.64) / max(1, SIZE - 1), 0, 1)
    t = t * t * (3 - 2 * t)
    positions = [position for position, _ in stops]
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.uint8)
    for channel in range(3):
        values = [color[channel] for _, color in stops]
        arr[..., channel] = np.interp(t, positions, values).astype(np.uint8)
    return Image.fromarray(arr, "RGB")


def background(
    stops: tuple[tuple[float, tuple[int, int, int]], ...],
    glow: str,
) -> Image.Image:
    canvas = gradient_stops(stops)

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
        (0.22, 0.14),
        0.58,
        rgb(glow),
        0.30,
    )
    canvas = radial_bloom(
        canvas,
        (0.64, 0.50),
        0.44,
        (64, 170, 255),
        0.15,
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
        (0.10, 0.86),
        0.44,
        (58, 42, 194),
        0.16,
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


def compose_from_base(
    background_image: Image.Image,
    *layer_names: str
) -> Image.Image:
    canvas = background_image.convert("RGBA")
    for name in layer_names:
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
    # One refined blue optical gradient: deep indigo base, saturated Apple
    # blue crown, icy cyan shoulder and a deep cobalt falloff. It keeps the
    # icon unmistakably blue while adding depth without rainbow decoration.
    light_stops = (
        (0.00, (20, 30, 156)),
        (0.34, (7, 97, 255)),
        (0.68, (15, 176, 255)),
        (1.00, (4, 44, 176)),
    )
    dark_stops = (
        (0.00, (16, 24, 140)),
        (0.34, (7, 94, 255)),
        (0.68, (23, 184, 255)),
        (1.00, (3, 34, 150)),
    )
    light_base = background(light_stops, "#80E8FF")
    dark_base = background(dark_stops, "#78E0FF")
    light_base.convert("RGBA").save(
        ROOT / "app-icon-liquid-glass-base-1024.png",
        "PNG",
        optimize=True,
    )

    light = compose_from_base(
        light_base,
        "app-icon-liquid-star-shadow-1024.png",
        "app-icon-liquid-star-1024.png",
        "app-icon-liquid-star-eyes-1024.png"
    )
    dark = compose_from_base(
        dark_base,
        "app-icon-liquid-star-shadow-1024.png",
        "app-icon-liquid-star-1024.png",
        "app-icon-liquid-star-eyes-1024.png"
    )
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
