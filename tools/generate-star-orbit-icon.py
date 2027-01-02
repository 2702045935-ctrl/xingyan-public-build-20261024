from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps


ROOT = Path(__file__).resolve().parents[1]
SIZE = 2048
CENTER = SIZE / 2


def diagonal_gradient(
    size: int,
    top: tuple[int, int, int],
    bottom: tuple[int, int, int],
) -> Image.Image:
    y, x = np.mgrid[0:size, 0:size]
    t = np.clip((x * 0.36 + y * 0.64) / (size - 1), 0, 1)
    t = t * t * (3 - 2 * t)
    arr = np.zeros((size, size, 3), dtype=np.uint8)
    for channel in range(3):
        arr[..., channel] = (
            top[channel] + (bottom[channel] - top[channel]) * t
        ).astype(np.uint8)
    return Image.fromarray(arr, "RGB")


def premium_gradient(
    size: int,
    stops: tuple[tuple[float, tuple[int, int, int]], ...],
) -> Image.Image:
    """Four-stop optical blue field used by the liquid-glass icon."""
    y, x = np.mgrid[0:size, 0:size]
    t = np.clip((x * 0.36 + y * 0.64) / max(1, size - 1), 0, 1)
    t = t * t * (3 - 2 * t)
    positions = [position for position, _ in stops]
    arr = np.zeros((size, size, 3), dtype=np.uint8)
    for channel in range(3):
        values = [color[channel] for _, color in stops]
        arr[..., channel] = np.interp(t, positions, values).astype(np.uint8)
    return Image.fromarray(arr, "RGB")


def linear_field(
    size: int,
    low: float,
    high: float,
    start: tuple[float, float] = (0.15, 0.05),
    end: tuple[float, float] = (0.86, 0.96),
) -> Image.Image:
    y, x = np.mgrid[0:size, 0:size]
    nx = x / max(1, size - 1)
    ny = y / max(1, size - 1)
    dx = end[0] - start[0]
    dy = end[1] - start[1]
    t = np.clip(
        ((nx - start[0]) * dx + (ny - start[1]) * dy)
        / max(1e-6, dx * dx + dy * dy),
        0,
        1,
    )
    t = t * t * (3 - 2 * t)
    values = np.clip(low + (high - low) * t, 0, 255).astype(np.uint8)
    return Image.fromarray(values, "L")


def colored_mask(
    mask: Image.Image,
    color: tuple[int, int, int],
    opacity: float = 1.0,
) -> Image.Image:
    layer = Image.new("RGBA", mask.size, (*color, 0))
    alpha = mask
    if opacity != 1.0:
        alpha = mask.point(lambda value: int(value * opacity))
    layer.putalpha(alpha)
    return layer


def erode(mask: Image.Image, passes: int = 4) -> Image.Image:
    output = mask
    for _ in range(passes):
        output = output.filter(ImageFilter.MinFilter(9))
    return output


def mask_ring(mask: Image.Image, passes: int = 4) -> Image.Image:
    return ImageChops.subtract(mask, erode(mask, passes=passes))


def liquid_eye_mask(
    size: int,
    specs: tuple[tuple[float, float, float, float, float, float], ...],
) -> Image.Image:
    """Soft-edged superellipse lenses with subtle opposing tilt."""
    y, x = np.mgrid[0:size, 0:size]
    alpha = np.zeros((size, size), dtype=np.float32)
    for cx, cy, rx, ry, power, angle in specs:
        radians = np.deg2rad(angle)
        dx = x - cx
        dy = y - cy
        local_x = dx * np.cos(radians) + dy * np.sin(radians)
        local_y = -dx * np.sin(radians) + dy * np.cos(radians)
        distance = (
            np.abs(local_x / rx) ** power
            + np.abs(local_y / ry) ** power
        )
        coverage = np.clip((1.0 - distance) * 34.0, 0.0, 1.0) * 255.0
        alpha = np.maximum(alpha, coverage)
    return Image.fromarray(alpha.astype(np.uint8), "L")


def radial_light(
    size: int,
    center: tuple[float, float],
    radius: float,
    color: tuple[int, int, int],
    strength: float,
) -> Image.Image:
    y, x = np.mgrid[0:size, 0:size]
    distance = np.sqrt(
        (x - center[0] * size) ** 2 + (y - center[1] * size) ** 2
    )
    falloff = np.clip(1 - distance / max(1, radius * size), 0, 1)
    falloff = falloff * falloff * (3 - 2 * falloff)
    alpha = np.clip(falloff * strength, 0, 255).astype(np.uint8)
    return Image.fromarray(
        np.dstack(
            [
                np.full((size, size), color[0], dtype=np.uint8),
                np.full((size, size), color[1], dtype=np.uint8),
                np.full((size, size), color[2], dtype=np.uint8),
                alpha,
            ]
        ),
        "RGBA",
    )


def star_mask(size: int, outer: float, inner: float) -> Image.Image:
    """Four-point star with softly curved arms, centered on a transparent canvas."""
    center = size / 2
    points = [
        (center, center - outer),
        (center + inner, center - inner * 0.95),
        (center + outer * 0.84, center),
        (center + inner, center + inner * 0.95),
        (center, center + outer),
        (center - inner, center + inner * 0.95),
        (center - outer * 0.84, center),
        (center - inner, center - inner * 0.95),
    ]

    def catmull_rom(p0, p1, p2, p3, t: float):
        t2, t3 = t * t, t * t * t
        return (
            0.5
            * (
                2 * p1[0]
                + (-p0[0] + p2[0]) * t
                + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2
                + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3
            ),
            0.5
            * (
                2 * p1[1]
                + (-p0[1] + p2[1]) * t
                + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2
                + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3
            ),
        )

    curve = []
    for index in range(len(points)):
        p0 = points[(index - 1) % len(points)]
        p1 = points[index]
        p2 = points[(index + 1) % len(points)]
        p3 = points[(index + 2) % len(points)]
        for step in range(32):
            curve.append(catmull_rom(p0, p1, p2, p3, step / 32))

    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).polygon(curve, fill=255)
    return mask


def add_vignette(image: Image.Image) -> Image.Image:
    radial = Image.radial_gradient("L").resize((SIZE, SIZE), Image.Resampling.BICUBIC)
    edge_alpha = ImageOps.invert(radial).point(lambda value: int(value * 0.14))
    shade = Image.new("RGBA", (SIZE, SIZE), (0, 20, 74, 255))
    shade.putalpha(edge_alpha)
    return Image.alpha_composite(image, shade)


def _legacy_build_icon(
    top: tuple[int, int, int] = (90, 184, 255),
    bottom: tuple[int, int, int] = (10, 108, 255),
) -> Image.Image:
    background = diagonal_gradient(
        SIZE,
        top,
        bottom,
    ).convert("RGBA")
    background = add_vignette(background)

    # Diffuse top-left light gives the green material depth without a glossy bevel.
    ambient = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ambient_draw = ImageDraw.Draw(ambient)
    ambient_draw.ellipse((190, 110, 1640, 1560), fill=(120, 211, 255, 66))
    ambient = ambient.filter(ImageFilter.GaussianBlur(250))
    background = Image.alpha_composite(background, ambient)

    # The orbit is deliberately restrained so the mark stays legible at 60 pt.
    orbit = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    orbit_draw = ImageDraw.Draw(orbit)
    orbit_draw.ellipse(
        (326, 704, 1722, 1344),
        outline=(236, 249, 255, 128),
        width=23,
    )
    orbit = orbit.rotate(-25, resample=Image.Resampling.BICUBIC, center=(CENTER, CENTER))
    orbit = orbit.filter(ImageFilter.GaussianBlur(0.55))
    background = Image.alpha_composite(background, orbit)

    accent_orbit = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    accent_draw = ImageDraw.Draw(accent_orbit)
    accent_draw.arc(
        (420, 760, 1628, 1302),
        198,
        337,
        fill=(255, 226, 163, 146),
        width=18,
    )
    accent_orbit = accent_orbit.rotate(
        -25,
        resample=Image.Resampling.BICUBIC,
        center=(CENTER, CENTER),
    )
    background = Image.alpha_composite(background, accent_orbit)

    star_size = 1536
    mask = star_mask(star_size, 650, 192)
    star = Image.new("RGBA", (star_size, star_size), (0, 0, 0, 0))
    star_fill = diagonal_gradient(
        star_size,
        (255, 255, 255),
        (222, 244, 255),
    ).convert("RGBA")
    star_fill.putalpha(mask)
    star.alpha_composite(star_fill)
    star = star.resize((SIZE, SIZE), Image.Resampling.LANCZOS)

    shadow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    shadow.paste((0, 20, 74, 112), (0, 0), star.getchannel("A"))
    shadow = shadow.filter(ImageFilter.GaussianBlur(58))
    shadow = ImageChops.offset(shadow, 8, 36)
    background = Image.alpha_composite(background, shadow)

    contact = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    contact.paste((0, 12, 48, 90), (0, 0), star.getchannel("A"))
    contact = contact.filter(ImageFilter.GaussianBlur(18))
    contact = ImageChops.offset(contact, 3, 15)
    background = Image.alpha_composite(background, contact)
    background = Image.alpha_composite(background, star)

    # One soft clipped highlight keeps the star from looking like flat vector art.
    highlight = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    highlight_draw = ImageDraw.Draw(highlight)
    highlight_draw.ellipse((700, 250, 1280, 830), fill=(255, 255, 255, 36))
    highlight.putalpha(
        ImageChops.multiply(highlight.getchannel("A"), star.getchannel("A"))
    )
    background = Image.alpha_composite(background, highlight)

    detail = ImageDraw.Draw(background)
    # Two restrained eyes sit inside the widest part of the star.
    detail.rounded_rectangle(
        (954, 974, 998, 1042),
        radius=22,
        fill=(6, 55, 138, 255),
    )
    detail.rounded_rectangle(
        (1050, 974, 1094, 1042),
        radius=22,
        fill=(6, 55, 138, 255),
    )
    detail.ellipse((1514, 500, 1590, 576), fill=(255, 255, 252, 244))
    detail.ellipse((1488, 474, 1616, 602), outline=(236, 249, 255, 48), width=8)
    detail.ellipse((486, 1416, 542, 1472), fill=(194, 244, 255, 228))

    rim = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ImageDraw.Draw(rim).rounded_rectangle(
        (4, 4, SIZE - 5, SIZE - 5),
        radius=446,
        outline=(255, 232, 255, 42),
        width=5,
    )
    return Image.alpha_composite(background, rim).convert("RGB")


def _legacy_build_liquid_layers() -> tuple[
    Image.Image,
    Image.Image,
    Image.Image,
    Image.Image,
]:
    orbit_halo = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    orbit_halo_draw = ImageDraw.Draw(orbit_halo)
    orbit_halo_draw.ellipse(
        (326, 704, 1722, 1344),
        outline=(232, 248, 255, 54),
        width=42,
    )
    orbit_halo_draw.arc(
        (420, 760, 1628, 1302),
        198,
        337,
        fill=(255, 226, 164, 72),
        width=34,
    )
    orbit_halo = orbit_halo.filter(ImageFilter.GaussianBlur(14))

    orbit_core = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    orbit_draw = ImageDraw.Draw(orbit_core)
    orbit_draw.ellipse(
        (326, 704, 1722, 1344),
        outline=(248, 252, 255, 222),
        width=14,
    )
    orbit_draw.arc(
        (420, 760, 1628, 1302),
        198,
        337,
        fill=(255, 235, 186, 242),
        width=14,
    )
    orbit = Image.alpha_composite(orbit_halo, orbit_core)
    orbit = orbit.rotate(
        -25,
        resample=Image.Resampling.BICUBIC,
        center=(CENTER, CENTER),
    )

    star_size = 1536
    mask = star_mask(star_size, 650, 192)
    star = Image.new("RGBA", (star_size, star_size), (0, 0, 0, 0))
    star_fill = diagonal_gradient(
        star_size,
        (255, 255, 255),
        (214, 237, 255),
    ).convert("RGBA")
    star_fill.putalpha(mask)
    star.alpha_composite(star_fill)
    star = star.resize((SIZE, SIZE), Image.Resampling.LANCZOS)

    shadow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    shadow.paste((0, 18, 64, 138), (0, 0), star.getchannel("A"))
    shadow = shadow.filter(ImageFilter.GaussianBlur(52))
    shadow = ImageChops.offset(shadow, 8, 34)

    accents = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    detail = ImageDraw.Draw(accents)
    detail.rounded_rectangle(
        (954, 974, 998, 1042),
        radius=22,
        fill=(6, 55, 138, 255),
    )
    detail.rounded_rectangle(
        (1050, 974, 1094, 1042),
        radius=22,
        fill=(6, 55, 138, 255),
    )
    detail.ellipse((1514, 500, 1590, 576), fill=(255, 255, 252, 255))
    detail.ellipse((486, 1416, 542, 1472), fill=(194, 244, 255, 255))

    glass_glow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ImageDraw.Draw(glass_glow).ellipse(
        (590, 230, 1320, 960),
        fill=(255, 255, 255, 64),
    )
    glass_glow = glass_glow.filter(ImageFilter.GaussianBlur(34))
    glass_glow.putalpha(
        ImageChops.multiply(
            glass_glow.getchannel("A"),
            star.getchannel("A"),
        )
    )
    accents = Image.alpha_composite(glass_glow, accents)

    def downsample(layer: Image.Image) -> Image.Image:
        return layer.resize((1024, 1024), Image.Resampling.LANCZOS)

    return downsample(orbit), downsample(shadow), downsample(star), downsample(accents)


def build_star_glasses() -> Image.Image:
    """A pair of restrained liquid-glass glasses with an asymmetric tilt."""
    lens_boxes = (
        (912, 934, 1022, 1074, 44),
        (1026, 928, 1136, 1068, 44),
    )
    lens_mask = Image.new("L", (SIZE, SIZE), 0)
    lens_mask_draw = ImageDraw.Draw(lens_mask)
    for left, top, right, bottom, radius in lens_boxes:
        lens_mask_draw.rounded_rectangle(
            (left, top, right, bottom),
            radius=radius,
            fill=255,
        )

    glasses = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    lens_tint = diagonal_gradient(
        SIZE,
        (238, 252, 255),
        (62, 166, 255),
    ).convert("RGBA")
    lens_tint.putalpha(
        lens_mask.point(lambda value: int(value * 0.14))
    )
    glasses = Image.alpha_composite(glasses, lens_tint)

    glare = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    glare_draw = ImageDraw.Draw(glare)
    glare_draw.line(
        ((937, 979), (968, 951)),
        fill=(255, 255, 255, 152),
        width=11,
    )
    glare_draw.line(
        ((1050, 973), (1078, 947)),
        fill=(255, 255, 255, 136),
        width=10,
    )
    glare = glare.filter(ImageFilter.GaussianBlur(2.2))
    glare.putalpha(
        ImageChops.multiply(glare.getchannel("A"), lens_mask)
    )
    glasses = Image.alpha_composite(glasses, glare)

    contact = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    contact_draw = ImageDraw.Draw(contact)
    for left, top, right, bottom, radius in lens_boxes:
        contact_draw.rounded_rectangle(
            (left - 4, top - 4, right + 4, bottom + 4),
            radius=radius + 4,
            outline=(0, 37, 124, 154),
            width=28,
        )
    contact_draw.line(
        ((1005, 994), (1044, 994)),
        fill=(0, 37, 124, 154),
        width=24,
    )
    contact = contact.filter(ImageFilter.GaussianBlur(5.2))
    glasses = Image.alpha_composite(glasses, contact)

    rim = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    rim_draw = ImageDraw.Draw(rim)
    for left, top, right, bottom, radius in lens_boxes:
        rim_draw.rounded_rectangle(
            (left - 1, top - 1, right + 1, bottom + 1),
            radius=radius + 1,
            outline=(62, 174, 255, 234),
            width=24,
        )
    rim_draw.arc(
        (1002, 966, 1046, 1016),
        200,
        340,
        fill=(62, 174, 255, 234),
        width=20,
    )
    rim_draw.line(
        ((914, 980), (829, 968)),
        fill=(62, 174, 255, 228),
        width=20,
    )
    rim_draw.line(
        ((1134, 974), (1219, 986)),
        fill=(62, 174, 255, 228),
        width=20,
    )
    glasses = Image.alpha_composite(glasses, rim)

    specular = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    specular_draw = ImageDraw.Draw(specular)
    for left, top, right, bottom, radius in lens_boxes:
        specular_draw.rounded_rectangle(
            (left, top, right, bottom),
            radius=radius,
            outline=(244, 253, 255, 248),
            width=10,
        )
    specular_draw.arc(
        (1003, 966, 1045, 1014),
        204,
        336,
        fill=(244, 253, 255, 244),
        width=7,
    )
    specular_draw.line(
        ((916, 975), (833, 963)),
        fill=(244, 253, 255, 244),
        width=8,
    )
    specular_draw.line(
        ((1132, 969), (1215, 981)),
        fill=(244, 253, 255, 244),
        width=8,
    )
    specular_draw.arc(
        (928, 950, 1002, 1024),
        192,
        252,
        fill=(255, 255, 255, 224),
        width=7,
    )
    specular_draw.arc(
        (1042, 944, 1116, 1018),
        194,
        250,
        fill=(255, 255, 255, 214),
        width=7,
    )
    for hinge_x, hinge_y in ((914, 980), (1134, 974)):
        specular_draw.ellipse(
            (hinge_x - 8, hinge_y - 8, hinge_x + 8, hinge_y + 8),
            fill=(230, 251, 255, 244),
        )
    glasses = Image.alpha_composite(glasses, specular)
    return glasses.rotate(
        -2.0,
        resample=Image.Resampling.BICUBIC,
        center=(1024, 1000),
    )


def build_star_eyes() -> Image.Image:
    """Thoughtful glassy eyes behind a light, handcrafted pair of glasses."""
    eye_mask = liquid_eye_mask(
        SIZE,
        (
            (970.0, 1002.0, 40.0, 51.0, 2.45, -5.0),
            (1077.0, 1000.0, 39.0, 49.0, 2.55, 4.0),
        ),
    )

    eye_lens = diagonal_gradient(
        SIZE,
        (13, 105, 224),
        (1, 22, 80),
    ).convert("RGBA")
    eye_lens.putalpha(eye_mask)
    eyes = colored_mask(
        eye_mask.filter(ImageFilter.GaussianBlur(10)),
        (46, 162, 255),
        0.18,
    )
    eyes = Image.alpha_composite(eyes, eye_lens)

    gaze = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    gaze_draw = ImageDraw.Draw(gaze)
    gaze_draw.ellipse(
        (974, 974, 996, 1002),
        fill=(4, 27, 92, 188),
    )
    gaze_draw.ellipse(
        (1080, 970, 1102, 998),
        fill=(4, 27, 92, 188),
    )
    gaze = gaze.filter(ImageFilter.GaussianBlur(2.8))
    gaze.putalpha(
        ImageChops.multiply(gaze.getchannel("A"), eye_mask)
    )
    eyes = Image.alpha_composite(eyes, gaze)

    eye_light = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    eye_light_draw = ImageDraw.Draw(eye_light)
    eye_light_draw.ellipse(
        (941, 960, 962, 1000),
        fill=(214, 248, 255, 224),
    )
    eye_light_draw.ellipse(
        (1049, 966, 1068, 1002),
        fill=(214, 248, 255, 214),
    )
    eye_light = eye_light.filter(ImageFilter.GaussianBlur(1.25))
    eyes = Image.alpha_composite(eyes, eye_light)

    eye_spark = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    eye_spark_draw = ImageDraw.Draw(eye_spark)
    eye_spark_draw.ellipse(
        (978, 978, 987, 989),
        fill=(216, 248, 255, 214),
    )
    eye_spark_draw.ellipse(
        (1084, 974, 1093, 985),
        fill=(216, 248, 255, 208),
    )
    eyes = Image.alpha_composite(eyes, eye_spark)

    eye_bounce = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    eye_bounce_draw = ImageDraw.Draw(eye_bounce)
    eye_bounce_draw.ellipse(
        (944, 1024, 996, 1048),
        fill=(56, 183, 255, 84),
    )
    eye_bounce_draw.ellipse(
        (1052, 1027, 1102, 1048),
        fill=(56, 183, 255, 78),
    )
    eye_bounce.putalpha(
        ImageChops.multiply(
            eye_bounce.getchannel("A"),
            eye_mask,
        )
    )
    eye_bounce = eye_bounce.filter(ImageFilter.GaussianBlur(2.0))
    eyes = Image.alpha_composite(eyes, eye_bounce)

    eye_rim = ImageChops.multiply(
        mask_ring(eye_mask, passes=2),
        linear_field(
            SIZE,
            12,
            96,
            start=(0.14, 0.02),
            end=(0.88, 0.98),
        ),
    )
    face = Image.alpha_composite(
        eyes,
        colored_mask(eye_rim, (132, 232, 255), 0.42),
    )
    return Image.alpha_composite(face, build_star_glasses())


def build_liquid_layers() -> tuple[
    Image.Image,
    Image.Image,
    Image.Image,
    Image.Image,
]:
    orbit_box = (326, 704, 1722, 1344)
    orbit_mask = Image.new("L", (SIZE, SIZE), 0)
    orbit_draw = ImageDraw.Draw(orbit_mask)
    orbit_draw.ellipse(orbit_box, outline=255, width=18)
    orbit_soft = orbit_mask.filter(ImageFilter.GaussianBlur(18))

    orbit = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    orbit = Image.alpha_composite(
        orbit,
        colored_mask(orbit_soft, (65, 187, 255), 0.40),
    )
    orbit_shadow = ImageChops.offset(
        colored_mask(orbit_mask.filter(ImageFilter.GaussianBlur(14)), (0, 28, 92), 0.42),
        8,
        22,
    )
    orbit = Image.alpha_composite(orbit, orbit_shadow)

    orbit_refraction = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    orbit_refraction_draw = ImageDraw.Draw(orbit_refraction)
    orbit_refraction_draw.ellipse(
        (338, 716, 1710, 1332),
        outline=(226, 248, 255, 82),
        width=34,
    )
    orbit_refraction = orbit_refraction.filter(ImageFilter.GaussianBlur(9))
    orbit = Image.alpha_composite(orbit, orbit_refraction)

    orbit_core = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    orbit_core_draw = ImageDraw.Draw(orbit_core)
    orbit_core_draw.ellipse(
        orbit_box,
        outline=(247, 253, 255, 228),
        width=11,
    )
    orbit_core_draw.ellipse(
        (344, 722, 1704, 1326),
        outline=(151, 227, 255, 96),
        width=3,
    )
    orbit_core = orbit_core.filter(ImageFilter.GaussianBlur(0.55))
    orbit = Image.alpha_composite(orbit, orbit_core)

    warm_halo = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    warm_halo_draw = ImageDraw.Draw(warm_halo)
    warm_halo_draw.arc(
        (420, 760, 1628, 1302),
        198,
        292,
        fill=(160, 225, 255, 108),
        width=32,
    )
    warm_halo = warm_halo.filter(ImageFilter.GaussianBlur(13))
    warm_core = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ImageDraw.Draw(warm_core).arc(
        (420, 760, 1628, 1302),
        198,
        292,
        fill=(235, 249, 255, 235),
        width=11,
    )
    orbit = Image.alpha_composite(orbit, warm_halo)
    orbit = Image.alpha_composite(orbit, warm_core)

    # A narrow dark channel underneath the bright rail gives the ring real
    # thickness instead of reading as a flat white outline at Home Screen size.
    orbit_channel = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    orbit_channel_draw = ImageDraw.Draw(orbit_channel)
    orbit_channel_draw.ellipse(
        (338, 716, 1710, 1332),
        outline=(0, 48, 144, 128),
        width=8,
    )
    orbit_channel = orbit_channel.filter(ImageFilter.GaussianBlur(2.2))
    orbit = Image.alpha_composite(orbit, orbit_channel)

    orbit_specular = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    orbit_specular_draw = ImageDraw.Draw(orbit_specular)
    orbit_specular_draw.arc(
        (332, 710, 1716, 1338),
        304,
        354,
        fill=(255, 255, 255, 236),
        width=8,
    )
    orbit_specular = orbit_specular.filter(ImageFilter.GaussianBlur(1.1))
    orbit = Image.alpha_composite(orbit, orbit_specular)
    orbit = orbit.rotate(
        -25,
        resample=Image.Resampling.BICUBIC,
        center=(CENTER, CENTER),
    )

    star_size = 1536
    star_mask_image = star_mask(star_size, 650, 192)
    star_colour = diagonal_gradient(
        star_size,
        (255, 255, 255),
        (247, 252, 255),
    ).convert("RGBA")
    # Keep the raster star opaque white; Icon Composer supplies the final
    # system translucency and refraction instead of pre-tinting its body blue.
    star_colour.putalpha(star_mask_image)

    shade_strength = linear_field(
        star_size,
        4,
        174,
        start=(0.22, 0.08),
        end=(0.90, 0.98),
    )
    lower_shade = colored_mask(
        ImageChops.multiply(star_mask_image, shade_strength),
        (126, 178, 236),
        0.10,
    )
    star_colour = Image.alpha_composite(star_colour, lower_shade)

    rim_strength = linear_field(
        star_size,
        42,
        220,
        start=(0.16, 0.02),
        end=(0.88, 0.98),
    )

    transmitted_cobalt = radial_light(
        star_size,
        (0.58, 0.62),
        0.40,
        (204, 236, 255),
        42,
    )
    transmitted_cobalt.putalpha(
        ImageChops.multiply(
            transmitted_cobalt.getchannel("A"),
            star_mask_image,
        )
    )
    star_colour = Image.alpha_composite(
        star_colour,
        transmitted_cobalt,
    )

    caustic_light = radial_light(
        star_size,
        (0.36, 0.28),
        0.30,
        (255, 255, 255),
        204,
    )
    caustic_light.putalpha(
        ImageChops.multiply(
            caustic_light.getchannel("A"),
            star_mask_image,
        )
    )
    star_colour = Image.alpha_composite(star_colour, caustic_light)

    # A tighter optical core keeps the broad caustic from reading flat at
    # Home Screen scale while staying inside the translucent white star.
    optical_core = radial_light(
        star_size,
        (0.40, 0.34),
        0.17,
        (255, 255, 255),
        138,
    )
    optical_core.putalpha(
        ImageChops.multiply(
            optical_core.getchannel("A"),
            erode(star_mask_image, passes=2),
        )
    )
    star_colour = Image.alpha_composite(star_colour, optical_core)

    inner_sweep = Image.new("RGBA", (star_size, star_size), (0, 0, 0, 0))
    sweep_draw = ImageDraw.Draw(inner_sweep)
    sweep_draw.arc(
        (310, 410, 1280, 1240),
        188,
        272,
        fill=(236, 250, 255, 154),
        width=44,
    )
    inner_sweep = inner_sweep.filter(ImageFilter.GaussianBlur(18))
    inner_sweep.putalpha(
        ImageChops.multiply(
            inner_sweep.getchannel("A"),
            star_mask_image,
        )
    )
    star_colour = Image.alpha_composite(star_colour, inner_sweep)

    lower_caustic = radial_light(
        star_size,
        (0.60, 0.67),
        0.22,
        (222, 246, 255),
        98,
    )
    lower_caustic.putalpha(
        ImageChops.multiply(
            lower_caustic.getchannel("A"),
            erode(star_mask_image, passes=1),
        )
    )
    star_colour = Image.alpha_composite(star_colour, lower_caustic)

    rear_refraction = radial_light(
        star_size,
        (0.64, 0.71),
        0.28,
        (235, 249, 255),
        46,
    )
    rear_refraction.putalpha(
        ImageChops.multiply(
            rear_refraction.getchannel("A"),
            erode(star_mask_image, passes=3),
        )
    )
    star_colour = Image.alpha_composite(
        star_colour,
        rear_refraction,
    )

    inner_mask = erode(star_mask_image, passes=2)
    bevel_reef = ImageChops.subtract(
        inner_mask,
        ImageChops.offset(inner_mask, 18, 24),
    )
    bevel_reef = ImageChops.multiply(bevel_reef, rim_strength)
    bevel_reef = bevel_reef.filter(ImageFilter.GaussianBlur(2.4))
    star_colour = Image.alpha_composite(
        star_colour,
        colored_mask(bevel_reef, (255, 255, 255), 0.64),
    )

    depth_band = ImageChops.subtract(
        inner_mask,
        ImageChops.offset(inner_mask, -16, -20),
    )
    depth_band = ImageChops.multiply(
        depth_band,
        ImageOps.invert(rim_strength),
    )
    depth_band = depth_band.filter(ImageFilter.GaussianBlur(3.2))
    star_colour = Image.alpha_composite(
        star_colour,
        colored_mask(depth_band, (60, 146, 226), 0.14),
    )

    # One soft, hand-shaped specular fold runs down the upper-left arm.
    # Both passes are clipped by the star mask so no outline or orbit returns.
    fold_points = [
        (764, 304),
        (742, 366),
        (704, 430),
        (650, 486),
        (578, 535),
        (500, 578),
    ]
    fold_glow = Image.new("RGBA", (star_size, star_size), (0, 0, 0, 0))
    fold_draw = ImageDraw.Draw(fold_glow)
    fold_draw.line(
        fold_points,
        fill=(246, 253, 255, 112),
        width=36,
        joint="curve",
    )
    fold_glow = fold_glow.filter(ImageFilter.GaussianBlur(14))
    fold_glow.putalpha(
        ImageChops.multiply(
            fold_glow.getchannel("A"),
            star_mask_image,
        )
    )
    star_colour = Image.alpha_composite(star_colour, fold_glow)

    fold_core = Image.new("RGBA", (star_size, star_size), (0, 0, 0, 0))
    fold_core_draw = ImageDraw.Draw(fold_core)
    fold_core_draw.line(
        fold_points,
        fill=(255, 255, 255, 204),
        width=10,
        joint="curve",
    )
    fold_core = fold_core.filter(ImageFilter.GaussianBlur(2.6))
    fold_core.putalpha(
        ImageChops.multiply(
            fold_core.getchannel("A"),
            erode(star_mask_image, passes=1),
        )
    )
    star_colour = Image.alpha_composite(star_colour, fold_core)

    rim_mask = mask_ring(star_mask_image, passes=4)
    inner_rim_mask = ImageChops.subtract(
        erode(star_mask_image, passes=2),
        erode(star_mask_image, passes=7),
    )
    inner_edge_shadow = colored_mask(
        ImageChops.multiply(
            inner_rim_mask,
            ImageOps.invert(rim_strength),
        ),
        (0, 74, 174),
        0.26,
    )
    star_colour = Image.alpha_composite(
        star_colour,
        inner_edge_shadow,
    )
    bright_rim = colored_mask(
        ImageChops.multiply(rim_mask, rim_strength),
        (255, 255, 255),
        0.98,
    )
    cool_rim = colored_mask(
        ImageChops.multiply(
            rim_mask,
            ImageOps.invert(rim_strength),
        ),
        (142, 216, 255),
        0.50,
    )
    star_colour = Image.alpha_composite(star_colour, cool_rim)
    star_colour = Image.alpha_composite(star_colour, bright_rim)
    star = star_colour.resize(
        (SIZE, SIZE),
        Image.Resampling.LANCZOS,
    )

    shadow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    shadow.paste(
        (0, 12, 62, 178),
        (0, 0),
        star.getchannel("A"),
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(50))
    shadow = ImageChops.offset(shadow, 8, 32)
    contact = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    contact.paste(
        (0, 6, 42, 132),
        (0, 0),
        star.getchannel("A"),
    )
    contact = contact.filter(ImageFilter.GaussianBlur(17))
    contact = ImageChops.offset(contact, 3, 14)
    shadow = Image.alpha_composite(shadow, contact)
    spectral_bounce = radial_light(
        SIZE,
        (0.60, 0.68),
        0.36,
        (92, 202, 255),
        106,
    )
    spectral_bounce.putalpha(
        ImageChops.multiply(
            spectral_bounce.getchannel("A"),
            ImageOps.invert(star.getchannel("A")).point(
                lambda value: int(value * 0.78)
            ),
        )
    )
    shadow = Image.alpha_composite(shadow, spectral_bounce)

    accents = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    glass_glow = radial_light(
        SIZE,
        (0.44, 0.29),
        0.28,
        (255, 255, 255),
        88,
    )
    glass_glow.putalpha(
        ImageChops.multiply(
            glass_glow.getchannel("A"),
            star.getchannel("A"),
        )
    )
    accents = Image.alpha_composite(accents, glass_glow)

    accents = Image.alpha_composite(accents, build_star_eyes())

    glint_size = 148
    glint_mask = star_mask(glint_size, 64, 18)
    glint = colored_mask(glint_mask, (255, 255, 250), 0.98)
    glint = glint.resize(
        (126, 126),
        Image.Resampling.LANCZOS,
    )
    glint_halo = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    glint_halo_draw = ImageDraw.Draw(glint_halo)
    glint_halo_draw.ellipse(
        (1486, 478, 1626, 618),
        outline=(213, 244, 255, 92),
        width=8,
    )
    glint_halo = glint_halo.filter(ImageFilter.GaussianBlur(5))
    accents = Image.alpha_composite(accents, glint_halo)
    accents.alpha_composite(glint, dest=(1510, 502))

    speck = radial_light(
        SIZE,
        (0.251, 0.704),
        0.028,
        (211, 248, 255),
        245,
    )
    accents = Image.alpha_composite(accents, speck)

    front_arc = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    front_draw = ImageDraw.Draw(front_arc)
    front_draw.arc(
        (350, 728, 1698, 1320),
        14,
        53,
        fill=(246, 253, 255, 156),
        width=13,
    )
    front_arc = front_arc.filter(ImageFilter.GaussianBlur(0.8))
    front_arc = front_arc.rotate(
        -25,
        resample=Image.Resampling.BICUBIC,
        center=(CENTER, CENTER),
    )
    accents = Image.alpha_composite(accents, front_arc)

    def downsample(layer: Image.Image) -> Image.Image:
        return layer.resize(
            (1024, 1024),
            Image.Resampling.LANCZOS,
        )

    return (
        downsample(orbit),
        downsample(shadow),
        downsample(star),
        downsample(accents),
    )


def build_icon(
    stops: tuple[tuple[float, tuple[int, int, int]], ...] = (
        (0.0, (20, 30, 156)),
        (0.34, (7, 97, 255)),
        (0.68, (15, 176, 255)),
        (1.0, (4, 44, 176)),
    ),
    layers: tuple[
        Image.Image,
        Image.Image,
        Image.Image,
        Image.Image,
    ] | None = None,
) -> Image.Image:
    background = premium_gradient(
        SIZE,
        stops,
    ).convert("RGBA")
    background = add_vignette(background)
    background = Image.alpha_composite(
        background,
        radial_light(
            SIZE,
            (0.23, 0.16),
            0.62,
            (126, 220, 255),
            82,
        ),
    )
    background = Image.alpha_composite(
        background,
        radial_light(
            SIZE,
            (0.82, 0.80),
            0.52,
            (2, 30, 140),
            86,
        ),
    )
    background = Image.alpha_composite(
        background,
        radial_light(
            SIZE,
            (0.10, 0.86),
            0.44,
            (58, 42, 194),
            34,
        ),
    )

    if layers is None:
        layers = build_liquid_layers()
    source = tuple(
        layer.resize((SIZE, SIZE), Image.Resampling.BICUBIC)
        for layer in layers
    )
    for layer in source:
        background = Image.alpha_composite(background, layer)
    return background.convert("RGB")


def main() -> None:
    orbit, shadow, star, accents = build_liquid_layers()
    clear_layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    eyes = build_star_eyes().resize(
        (1024, 1024),
        Image.Resampling.LANCZOS,
    )
    icon = build_icon(layers=(clear_layer, shadow, star, eyes))
    icon.resize((1024, 1024), Image.Resampling.LANCZOS).save(
        ROOT / "app-icon-starorbit-1024.png",
        optimize=True,
    )
    icon.resize((120, 120), Image.Resampling.LANCZOS).save(
        ROOT / "AppIcon60x60@2x.png",
        optimize=True,
    )
    icon.resize((180, 180), Image.Resampling.LANCZOS).save(
        ROOT / "AppIcon60x60@3x.png",
        optimize=True,
    )

    orbit.save(ROOT / "app-icon-liquid-orbit-1024.png", optimize=True)
    shadow.save(ROOT / "app-icon-liquid-star-shadow-1024.png", optimize=True)
    star.save(ROOT / "app-icon-liquid-star-1024.png", optimize=True)
    eyes.save(ROOT / "app-icon-liquid-star-eyes-1024.png", optimize=True)
    accents.save(ROOT / "app-icon-liquid-accents-1024.png", optimize=True)


if __name__ == "__main__":
    main()
