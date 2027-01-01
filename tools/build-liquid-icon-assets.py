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
        0.32,
    )
    canvas = radial_bloom(
        canvas,
        (0.82, 0.84),
        0.54,
        (38, 9, 98),
        0.36,
    )
    canvas = radial_bloom(
        canvas,
        (0.45, 0.40),
        0.40,
        (255, 196, 248),
        0.12,
    )

    radial = Image.radial_gradient("L").resize(
        (SIZE, SIZE), Image.Resampling.BICUBIC
    )
    vignette = radial.point(lambda value: int(value * 0.24))
    canvas = Image.composite(
        Image.new("RGB", (SIZE, SIZE), (0, 0, 0)),
        canvas,
        vignette,
    )

    grain = Image.effect_noise((SIZE, SIZE), 1.6).convert("RGB")
    canvas = Image.blend(canvas, grain, 0.008)
    return canvas.convert("RGBA")


def glass_rim(image: Image.Image, alpha: int) -> Image.Image:
    overlay = Image.new("RGBA", image.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    inset = 18
    draw.rounded_rectangle(
        (inset, inset, SIZE - inset, SIZE - inset),
        radius=212,
        outline=(48, 8, 112, 58),
        width=7,
    )
    draw.rounded_rectangle(
        (inset + 3, inset + 3, SIZE - inset - 3, SIZE - inset - 3),
        radius=209,
        outline=(250, 232, 255, alpha),
        width=4,
    )
    draw.arc(
        (31, 24, SIZE - 31, SIZE - 67),
        start=200,
        end=320,
        fill=(247, 224, 255, min(255, alpha + 52)),
        width=9,
    )
    draw.arc(
        (48, 42, SIZE - 48, SIZE - 54),
        start=27,
        end=145,
        fill=(65, 15, 126, min(255, alpha + 5)),
        width=5,
    )
    overlay = overlay.filter(ImageFilter.GaussianBlur(0.8))
    inner_glint = Image.new("RGBA", image.size, (0, 0, 0, 0))
    inner_draw = ImageDraw.Draw(inner_glint)
    inner_draw.arc(
        (37, 31, SIZE - 37, SIZE - 79),
        start=207,
        end=286,
        fill=(255, 255, 255, min(255, alpha + 78)),
        width=3,
    )
    inner_glint = inner_glint.filter(ImageFilter.GaussianBlur(1.2))
    overlay = Image.alpha_composite(overlay, inner_glint)
    return Image.alpha_composite(image, overlay.filter(
        ImageFilter.GaussianBlur(0.35)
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
    light = compose("#D68AFF", "#7430FF", "#F1D8FF", 84)
    dark = compose("#7438D8", "#230C5E", "#B477FF", 64)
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
