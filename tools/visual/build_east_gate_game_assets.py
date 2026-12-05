"""Generate the in-game east gate visual assets (1x, nearest-filtered)."""

from __future__ import annotations

import os
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_east_gate_concept as q

ROOT = q.ROOT
OUT = os.path.join(ROOT, "scenes", "visual", "assets", "east_gate")
os.makedirs(OUT, exist_ok=True)


def render_gate(open_gate=False):
    im = Image.new("RGBA", (q.CW, q.CH), (0, 0, 0, 0))
    q.palisade(im, open_gate)
    return im.crop((q.MX + 630, q.MY + 16, q.MX + 840, q.MY + 380))


def render_return():
    im = Image.new("RGBA", (q.CW, q.CH), (0, 0, 0, 0))
    q.return_gate(im)
    return im.crop((q.MX + 10, q.MY + 110, q.MX + 100, q.MY + 200))


def barricade():
    im = Image.new("RGBA", (96, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([2, 24, 94, 30], fill=(70, 48, 32, 255))
    d.rectangle([2, 24, 94, 26], fill=(104, 76, 48, 255))
    for i in range(5):
        x = 8 + i * 19
        d.polygon([(x - 5, 27), (x + 5, 27), (x, 4)], fill=(74, 52, 36, 255))
        d.line([(x, 6), (x + 6, 1)], fill=(144, 110, 72, 255), width=2)
    d.rectangle([8, 20, 10, 36], fill=(50, 36, 26, 255))
    d.rectangle([84, 20, 86, 36], fill=(50, 36, 26, 255))
    return im


def chevaux():
    im = Image.new("RGBA", (64, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.line([(6, 34), (58, 6)], fill=(64, 46, 32, 255), width=5)
    d.line([(6, 6), (58, 34)], fill=(64, 46, 32, 255), width=5)
    d.line([(10, 30), (54, 8)], fill=(104, 76, 48, 255), width=2)
    for x, y in ((4, 32), (58, 4), (4, 4), (58, 32)):
        d.polygon([(x - 3, y + 3), (x + 3, y - 3), (x + 6, y - 6)], fill=(150, 118, 78, 255))
    d.rectangle([4, 34, 60, 38], fill=(40, 30, 22, 150))
    return im


def shield_rack():
    im = Image.new("RGBA", (46, 42), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([6, 8, 9, 40], fill=(66, 48, 32, 255))
    d.rectangle([36, 8, 39, 40], fill=(66, 48, 32, 255))
    d.rectangle([6, 8, 39, 11], fill=(100, 74, 48, 255))
    d.rectangle([7, 30, 38, 33], fill=(80, 58, 40, 255))
    for i, cx in enumerate((14, 23, 32)):
        cy = 19 if i != 1 else 21
        d.ellipse([cx - 7, cy - 8, cx + 7, cy + 8], fill=(78, 76, 70, 255), outline=(158, 146, 118, 255), width=1)
        d.ellipse([cx - 4, cy - 4, cx + 4, cy + 4], fill=(142, 120, 84, 255))
        d.line([(cx, cy - 7), (cx, cy + 7)], fill=(66, 60, 52, 255))
    return im


def torch():
    im = Image.new("RGBA", (24, 62), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([10, 26, 14, 60], fill=(64, 46, 32, 255))
    d.rectangle([7, 22, 17, 28], fill=(88, 62, 40, 255))
    d.polygon([(7, 24), (12, 4), (17, 24)], fill=(244, 152, 54, 235))
    d.polygon([(9, 24), (12, 9), (15, 24)], fill=(255, 220, 132, 245))
    d.ellipse([9, 18, 15, 26], fill=(210, 96, 38, 120))
    return im


def brazier():
    im = Image.new("RGBA", (34, 42), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([3, 24, 31, 38], fill=(50, 44, 38, 255))
    d.ellipse([6, 22, 28, 32], fill=(82, 70, 56, 255))
    d.polygon([(8, 24), (17, 2), (26, 24)], fill=(236, 126, 44, 235))
    d.polygon([(12, 24), (17, 8), (22, 24)], fill=(255, 214, 128, 245))
    for x in (4, 29):
        d.line([(x, 28), (x, 38)], fill=(58, 46, 34, 255), width=2)
    return im


def ground():
    im, _ = q.ground()
    q.tree_band(im)
    return q.dusk(im)


def main():
    ground().convert("RGB").save(os.path.join(OUT, "east_gate_ground.png"))
    render_gate(False).save(os.path.join(OUT, "gate_closed.png"))
    render_gate(True).save(os.path.join(OUT, "gate_open.png"))
    render_return().save(os.path.join(OUT, "return_gate.png"))
    barricade().save(os.path.join(OUT, "barricade.png"))
    chevaux().save(os.path.join(OUT, "chevaux.png"))
    shield_rack().save(os.path.join(OUT, "shield_rack.png"))
    torch().save(os.path.join(OUT, "torch.png"))
    brazier().save(os.path.join(OUT, "brazier.png"))
    print("east gate game assets saved ->", OUT)


if __name__ == "__main__":
    main()
