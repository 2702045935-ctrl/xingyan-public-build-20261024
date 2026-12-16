#!/usr/bin/env python3
from __future__ import annotations

from pathlib import Path
import shutil

from PIL import Image, ImageChops, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
SIZE = 1024


def rgb(value: str) -> tuple[int, int, int]:
    value = value.lstrip("#")
    return tuple(
        int(value[index:index + 2], 16) for index in (0, 2, 4)
    )


def background(top: str, bottom: str, glow: str) -> Image.Image:
    mask = Image.linear_gradient("L").rotate(
        32, resample=Image.Resampling.BICUBIC
    ).resize((SIZE, SIZE), Image.Resampling.BICUBIC)
    canvas = Image.composite(
        Image.new("RGB", (SIZE, SIZE), rgb(bottom)),
        Image.new("RGB", (SIZE, SIZE), rgb(top)),
        mask,
    )

    radial = Image.radial_gradient("L").resize(
        (SIZE, SIZE), Image.Resampling.BICUBIC
    )
    radial = ImageChops.invert(radial)
    radial = radial.point(lambda value: int(value * 0.22))
    canvas = Image.composite(
        Image.new("RGB", (SIZE, SIZE), rgb(glow)),
        canvas,
        radial,
    )

    vignette = Image.radial_gradient("L").resize(
        (SIZE, SIZE), Image.Resampling.BICUBIC
    ).point(lambda value: int(value * 0.13))
    canvas = Image.composite(
        Image.new("RGB", (SIZE, SIZE), (0, 28, 72)),
        canvas,
        vignette,
    )

    grain = Image.effect_noise((SIZE, SIZE), 1.4).convert("RGB")
    canvas = Image.blend(canvas, grain, 0.006)
    canvas = canvas.convert("RGBA")

    sunlight = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ImageDraw.Draw(sunlight).ellipse(
        (40, -140, 780, 600),
        fill=(255, 242, 184, 58),
    )
    canvas = Image.alpha_composite(
        canvas,
        sunlight.filter(ImageFilter.GaussianBlur(170)),
    )

    coolDepth = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ImageDraw.Draw(coolDepth).ellipse(
        (610, 590, 1140, 1120),
        fill=(8, 66, 170, 30),
    )
    return Image.alpha_composite(
        canvas,
        coolDepth.filter(ImageFilter.GaussianBlur(180)),
    )


def glass_rim(image: Image.Image, alpha: int) -> Image.Image:
    overlay = Image.new("RGBA", image.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    inset = 18
    draw.rounded_rectangle(
        (inset, inset, SIZE - inset, SIZE - inset),
        radius=212,
        outline=(255, 255, 255, min(255, alpha + 38)),
        width=4,
    )
    draw.arc(
        (36, 28, SIZE - 36, SIZE - 72),
        start=202,
        end=318,
        fill=(255, 246, 199, min(255, alpha + 54)),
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
    sheen = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ImageDraw.Draw(sheen).ellipse(
        (-140, -220, 640, 520),
        fill=(255, 255, 255, 24),
    )
    canvas = Image.alpha_composite(
        canvas,
        sheen.filter(ImageFilter.GaussianBlur(135)),
    )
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
    light = compose("#58E0B2", "#1677D9", "#FFD96A", 96)
    dark = compose("#168C83", "#0E337D", "#E8B44C", 64)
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

    preview = Image.new("RGBA", (1180, 420), (245, 247, 250, 255))
    for index, icon in enumerate((light, dark, tinted)):
        tile = icon.resize((340, 340), Image.Resampling.LANCZOS)
        preview.alpha_composite(tile, (55 + index * 375, 40))
    save(preview, "app-icon-liquid-glass-preview-20261203.png")

    print("Built liquid glass icon assets")


if __name__ == "__main__":
    main()
