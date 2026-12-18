#!/usr/bin/env python3
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "diagnostics" / "xingyan-tab-glyph-preview.png"
W, H = 1200, 820
BG = (11, 11, 13, 255)
SURFACE = (22, 24, 28, 255)
NORMAL = (142, 142, 147, 255)
SELECTED = (66, 212, 157, 255)
WHITE = (242, 243, 245, 255)
SECONDARY = (156, 156, 161, 255)


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    candidates = [
        Path("C:/Windows/Fonts/msyhbd.ttc" if bold else "C:/Windows/Fonts/msyh.ttc"),
        Path("C:/Windows/Fonts/segoeuib.ttf" if bold else "C:/Windows/Fonts/segoeui.ttf"),
    ]
    for path in candidates:
        if path.exists():
            return ImageFont.truetype(str(path), size)
    return ImageFont.load_default()


def glyph(draw: ImageDraw.ImageDraw, index: int, origin: tuple[int, int],
          side: int, color: tuple[int, int, int, int], selected: bool,
          cut: tuple[int, int, int, int]) -> None:
    ox, oy = origin
    scale = side / 25
    width = max(2, round(1.8 * scale))
    fine = max(1, round(1.55 * scale))

    def p(x: float, y: float) -> tuple[float, float]:
        return ox + x * scale, oy + y * scale

    def box(x: float, y: float, w: float, h: float) -> tuple[float, ...]:
        return ox + x * scale, oy + y * scale, ox + (x + w) * scale, oy + (y + h) * scale

    if index == 0:
        draw.rounded_rectangle(box(2.4, 3.5, 20.2, 15), 4.8 * scale,
                               fill=color if selected else None,
                               outline=None if selected else color, width=width)
        draw.polygon([p(7.1, 18.1), p(5.4, 21), p(10.2, 18.4)],
                     fill=color if selected else BG,
                     outline=None if selected else color)

    elif index == 1:
        if selected:
            draw.ellipse(box(5.2, 4.2, 7.6, 7.6), fill=color)
            draw.ellipse(box(13.2, 5.2, 6.4, 6.4), fill=color)
            draw.arc(box(2.8, 11.0, 12.4, 18.8), 180, 360,
                     fill=color, width=round(4.1 * scale))
            draw.arc(box(13.8, 12.0, 7.4, 13.4), 180, 360,
                     fill=color, width=round(2.25 * scale))
        else:
            draw.ellipse(box(5.2, 4.2, 7.6, 7.6), outline=color, width=width)
            draw.ellipse(box(13.2, 5.2, 6.4, 6.4), outline=color, width=width)
            draw.arc(box(2.8, 10.3, 12.4, 24), 180, 360, fill=color, width=width)
            draw.arc(box(13.8, 10.8, 7.4, 16), 180, 360, fill=color, width=fine)

    elif index == 2:
        draw.rounded_rectangle(box(5.6, 2.3, 13.8, 20.4), 4.6 * scale,
                               fill=color if selected else None,
                               outline=None if selected else color, width=width)
        play = [p(10.3, 8.7), p(10.3, 16.4), p(16.0, 12.5)]
        draw.polygon(play, fill=cut if selected else color)

    elif index == 3:
        draw.ellipse(box(2.7, 2.7, 19.6, 19.6),
                     fill=color if selected else None,
                     outline=None if selected else color, width=width)
        draw.ellipse(box(8.8, 2.8, 7.4, 19.4),
                     outline=cut if selected else color, width=fine)
        draw.arc(box(3.3, 8.3, 18.4, 8.4), 0, 180,
                 fill=cut if selected else color, width=fine)
        draw.ellipse(box(10.7, 10.7, 3.6, 3.6), fill=color)

    else:
        draw.arc(box(1.8, 1.8, 20.4, 20.4), 198, 474,
                 fill=color, width=fine)
        draw.ellipse(box(8.4, 4.2, 8.2, 8.2),
                     fill=color if selected else None,
                     outline=None if selected else color, width=width)
        draw.arc(box(3.6, 12.9, 17.8, 16.4), 180, 360,
                 fill=color, width=round(4.1 * scale) if selected else width)
        draw.ellipse(box(20, 4.8, 2.7, 2.7), fill=color)


def main() -> None:
    img = Image.new("RGBA", (W, H), BG)
    draw = ImageDraw.Draw(img)
    draw.text((70, 50), "XINGYAN  /  STAR-ORBIT TAB GLYPHS",
              font=font(20, True), fill=SELECTED)
    draw.text((70, 92), "原生规格底栏图标预览", font=font(44, True), fill=WHITE)
    draw.text((72, 150), "25 单位光学网格 · 1.8pt SF 光学字重 · 1.55pt 内部结构",
              font=font(20), fill=SECONDARY)

    names = ["会话（系统原样）", "星友", "流光", "星轨", "星我"]
    for row, (title, selected, color) in enumerate([
        ("默认状态", False, NORMAL),
        ("选中状态", True, SELECTED),
    ]):
        y = 230 + row * 245
        draw.text((70, y - 34), title, font=font(18, True), fill=SECONDARY)
        for i in range(5):
            x = 120 + i * 210
            glyph(draw, i, (x, y), 92, color, selected, SURFACE)
            draw.text((x + 46, y + 118), names[i], font=font(18),
                      fill=WHITE if selected else SECONDARY, anchor="mm")

    bar = (45, 725, 1155, 805)
    draw.rounded_rectangle(bar, 26, fill=SURFACE,
                           outline=(255, 255, 255, 24), width=1)
    bar_names = ["会话", "联系人", "视频", "世界", "我的"]
    for i in range(5):
        center_x = 155 + i * 222
        color = SELECTED if i == 2 else NORMAL
        glyph(draw, i, (center_x - 17, 738), 34, color, i == 2, SURFACE)
        draw.text((center_x, 782), bar_names[i], font=font(15),
                  fill=color, anchor="mm")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(OUT, quality=95)
    print(OUT)


if __name__ == "__main__":
    main()
