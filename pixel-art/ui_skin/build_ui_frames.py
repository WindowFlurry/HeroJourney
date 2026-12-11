# -*- coding: utf-8 -*-
"""Pixel UI skin for HeroJourney: 9-patch frames, buttons, keycaps, slots.

Outputs to graphics/ui/. Run from the project root:
  python pixel-art/ui_skin/build_ui_frames.py
"""
import os
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "graphics", "ui"))
os.makedirs(OUT, exist_ok=True)

INK = (10, 7, 5, 255)
GOLD_D = (122, 85, 39, 255)
GOLD = (196, 149, 69, 255)
GOLD_L = (242, 210, 138, 255)
FILL = (27, 21, 16, 255)
FILL2 = (33, 26, 19, 255)
FILL_DEEP = (18, 13, 9, 255)
BTN = (42, 32, 21, 255)
BTN_H = (58, 42, 24, 255)
BTN_P = (25, 18, 13, 255)
SLOT = (34, 26, 19, 255)


def fill(img, color):
    img.paste(color, (0, 0, img.width, img.height))


def dither(img, box, base, alt, step=4):
    x0, y0, x1, y1 = box
    d = ImageDraw.Draw(img)
    for y in range(y0, y1):
        for x in range(x0, x1):
            if (x + y) % step == 0:
                img.putpixel((x, y), alt)


def bevel_border(img, size, outer, gold, light, dark, corner=True):
    d = ImageDraw.Draw(img)
    n = size - 1
    # outer dark outline
    d.rectangle([0, 0, n, n], outline=outer, width=1)
    # top/left light, bottom/right main gold
    d.line([(1, 1), (n - 1, 1)], fill=light)
    d.line([(1, 1), (1, n - 1)], fill=light)
    d.line([(1, n - 1), (n - 1, n - 1)], fill=gold)
    d.line([(n - 1, 1), (n - 1, n - 1)], fill=gold)
    # inner shadow on bottom/right
    d.line([(2, n - 2), (n - 2, n - 2)], fill=dark)
    d.line([(n - 2, 2), (n - 2, n - 2)], fill=dark)
    if corner:
        d.point((2, 2), fill=light)
        d.point((n - 3, 2), fill=gold)
        d.point((2, n - 3), fill=gold)
        d.point((n - 3, n - 3), fill=dark)


def frame(size=16, corner=True, base=FILL, alt=FILL2):
    img = Image.new("RGBA", (size, size), base)
    bevel_border(img, size, INK, GOLD, GOLD_L, (74, 50, 24, 255), corner=corner)
    return img


def button(base, border, hover=False, pressed=False):
    size = 12
    img = Image.new("RGBA", (size, size), base)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, size - 1, size - 1], outline=INK, width=1)
    d.line([(1, 1), (size - 2, 1)], fill=GOLD_L if hover else GOLD)
    d.line([(1, 1), (1, size - 2)], fill=GOLD_L if hover else GOLD)
    d.line([(1, size - 2), (size - 2, size - 2)], fill=border)
    d.line([(size - 2, 1), (size - 2, size - 2)], fill=border)
    if pressed:
        d.line([(2, size - 3), (size - 3, size - 3)], fill=(12, 8, 5, 255))
        d.line([(size - 3, 2), (size - 3, size - 3)], fill=(12, 8, 5, 255))
    return img


def keycap():
    size = 10
    img = Image.new("RGBA", (size, size), INK)
    d = ImageDraw.Draw(img)
    d.rectangle([1, 1, size - 2, size - 2], fill=(23, 17, 12, 255))
    d.line([(1, 1), (size - 2, 1)], fill=GOLD_L)
    d.line([(1, 1), (1, size - 2)], fill=GOLD)
    d.line([(1, size - 2), (size - 2, size - 2)], fill=GOLD_D)
    d.line([(size - 2, 1), (size - 2, size - 2)], fill=GOLD_D)
    d.point((2, size - 3), fill=(8, 5, 3, 255))
    return img


def nine_patch(src, w, h, margin):
    """Render a 9-patch sample for preview only (nearest, stretch edges)."""
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    m = margin
    sw, sh = src.size
    # corners
    out.paste(src.crop((0, 0, m, m)), (0, 0))
    out.paste(src.crop((sw - m, 0, sw, m)), (w - m, 0))
    out.paste(src.crop((0, sh - m, m, sh)), (0, h - m))
    out.paste(src.crop((sw - m, sh - m, sw, sh)), (w - m, h - m))
    # edges stretched
    top = src.crop((m, 0, sw - m, m)).resize((w - 2 * m, m), Image.NEAREST)
    bot = src.crop((m, sh - m, sw - m, sh)).resize((w - 2 * m, m), Image.NEAREST)
    left = src.crop((0, m, m, sh - m)).resize((m, h - 2 * m), Image.NEAREST)
    right = src.crop((sw - m, m, sw, sh - m)).resize((m, h - 2 * m), Image.NEAREST)
    out.paste(top, (m, 0))
    out.paste(bot, (m, h - m))
    out.paste(left, (0, m))
    out.paste(right, (w - m, m))
    center = src.crop((m, m, sw - m, sh - m)).resize((w - 2 * m, h - 2 * m), Image.NEAREST)
    out.paste(center, (m, m))
    return out


def main():
    f = frame()
    slim = frame(12, corner=False, base=FILL_DEEP, alt=FILL)
    slot = frame(12, corner=False, base=SLOT, alt=FILL2)
    b = button(BTN, GOLD_D)
    bh = button(BTN_H, GOLD, hover=True)
    bp = button(BTN_P, GOLD_D, pressed=True)
    k = keycap()

    f.save(os.path.join(OUT, "ui_frame.png"))
    slim.save(os.path.join(OUT, "ui_frame_slim.png"))
    slot.save(os.path.join(OUT, "ui_slot.png"))
    b.save(os.path.join(OUT, "ui_button.png"))
    bh.save(os.path.join(OUT, "ui_button_hover.png"))
    bp.save(os.path.join(OUT, "ui_button_pressed.png"))
    k.save(os.path.join(OUT, "ui_keycap.png"))

    # preview at 8x: textures + sample 9-patch usage
    scale = 8
    samples = [
        nine_patch(f, 320, 44, 3),
        nine_patch(f, 60, 22, 3),
        nine_patch(slim, 110, 20, 3),
        nine_patch(slot, 23, 28, 3),
        nine_patch(b, 80, 24, 3),
        nine_patch(bh, 80, 24, 3),
        nine_patch(k, 14, 14, 2),
    ]
    gap = 8
    W = max(s.width for s in samples) * scale
    H = sum(s.height * scale + gap for s in samples)
    sheet = Image.new("RGB", (W, H), (52, 42, 32))
    y = 0
    for s in samples:
        sheet.paste(s.resize((s.width * scale, s.height * scale), Image.NEAREST), (0, y))
        y += s.height * scale + gap
    sheet.save(os.path.join(HERE, "preview_ui_skin.png"))
    print("ui skin ->", OUT)
    print("preview ->", os.path.join(HERE, "preview_ui_skin.png"))


if __name__ == "__main__":
    main()
