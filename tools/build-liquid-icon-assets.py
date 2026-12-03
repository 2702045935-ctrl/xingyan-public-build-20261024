#!/usr/bin/env python3
from __future__ import annotations

from pathlib import Path
import shutil

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
SIZE = 1024


def rgb(value: str) -> np.ndarray:
    value = value.lstrip("#")
    return np.array(
        [int(value[index:index + 2], 16) for index in (0, 2, 4)],
        dtype=np.float32,
    )


def background(top: str, bottom: str, glow: str) -> Image.Image:
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    diagonal = np.clip((x * 0.28 + y * 0.72) / (SIZE - 1), 0, 1)
    start = rgb(top)
    end = rgb(bottom)
    pixels = start[None, None, :] * (1 - diagonal[..., None]) \
        + end[None, None, :] * diagonal[..., None]

    dx = (x - SIZE * 0.70) / (SIZE * 0.74)
    dy = (y - SIZE * 0.20) / (SIZE * 0.74)
    radial = np.clip(1 - np.sqrt(dx * dx + dy * dy), 0, 1) ** 2.1
    pixels += rgb(glow)[None, None, :] * radial[..., None] * 0.28

    edge = np.minimum(
        np.minimum(x, SIZE - 1 - x),
        np.minimum(y, SIZE - 1 - y),
    ) / (SIZE * 0.52)
    vignette = np.clip(edge, 0, 1)[..., None] ** 0.65
    pixels *= 0.68 + 0.32 * vignette

    rng = np.random.default_rng(20261203)
    grain = rng.normal(0, 1.05, (SIZE, SIZE, 1))
    pixels = np.clip(pixels + grain, 0, 255).astype(np.uint8)
    return Image.fromarray(pixels, "RGB").convert("RGBA")


def glass_rim(image: Image.Image, alpha: int) -> Image.Image:
    overlay = Image.new("RGBA", image.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    inset = 18
    draw.rounded_rectangle(
        (inset, inset, SIZE - inset, SIZE - inset),
        radius=212,
        outline=(255, 255, 255, alpha),
        width=5,
    )
    draw.arc(
        (36, 28, SIZE - 36, SIZE - 72),
        start=202,
        end=318,
        fill=(191, 255, 235, min(255, alpha + 36)),
        width=8,
    )
    return Image.alpha_composite(image, overlay.filter(
        ImageFilter.GaussianBlur(0.45)
    ))


def compose(top: str, bottom: str, glow: str, rim_alpha: int) -> Image.Image:
    canvas = background(top, bottom, glow)
    for name in (
        "app-icon-liquid-orbit-1024.png",
        "app-icon-liquid-star-shadow-1024.png",
        "app-icon-liquid-star-1024.png",
        "app-icon-liquid-accents-1024.png",
    ):
        layer = Image.open(ROOT / name).convert("RGBA")
        canvas = Image.alpha_composite(canvas, layer)
    return glass_rim(canvas, rim_alpha)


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
    light = compose("#20312B", "#050807", "#21A87B", 74)
    dark = compose("#101A17", "#000000", "#167E5D", 54)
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

    preview = Image.new("RGBA", (1180, 420), (236, 240, 237, 255))
    for index, icon in enumerate((light, dark, tinted)):
        tile = icon.resize((340, 340), Image.Resampling.LANCZOS)
        preview.alpha_composite(tile, (55 + index * 375, 40))
    save(preview, "app-icon-liquid-glass-preview-20261203.png")

    print("Built liquid glass icon assets")


if __name__ == "__main__":
    main()
