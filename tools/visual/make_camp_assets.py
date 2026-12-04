"""Build the small visual-dressing assets for the birch camp.

Output:
  scenes/visual/assets/dirt_patch.png   170x110 transparent camp clearing
  scenes/visual/assets/shoreline.png    480x22  thin wet shore edge
  scenes/visual/assets/water_sheet.png  600x180 deep-water backdrop

Run from the project root:
  python tools/visual/make_camp_assets.py
"""

from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
TILES = ROOT / "graphics" / "tilesets"
COAST = ROOT / "graphics" / "coast"
OUT = ROOT / "scenes" / "visual" / "assets"
S = 16


def tile(sheet: Image.Image, x: int, y: int) -> Image.Image:
    return sheet.crop((x * S, y * S, (x + 1) * S, (y + 1) * S))


def make_dirt_patch() -> None:
    w, h = 170, 110
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    rng = random.Random(20261204)
    cx, cy = w / 2.0, h / 2.0
    for y in range(h):
        for x in range(w):
            dx = (x - cx) / 78.0
            dy = (y - cy) / 48.0
            d = math.sqrt(dx * dx + dy * dy)
            a = math.atan2(dy, dx)
            edge = 0.92 + 0.07 * math.sin(a * 5.0 + 1.2) + 0.04 * math.sin(a * 9.0)
            alpha = max(0.0, min(1.0, (1.0 - d / edge) * 3.4)) * 205.0
            n = rng.randint(-9, 9)
            px[x, y] = (84 + n, 66 + n, 48 + n, int(alpha * 0.84))
    # Dry speckles and small stones.
    for _ in range(70):
        x, y = rng.randrange(10, w - 10), rng.randrange(10, h - 10)
        r, g, b, a = px[x, y]
        if a < 40:
            continue
        n = rng.randint(-14, 18)
        px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), a)
    OUT.mkdir(parents=True, exist_ok=True)
    img.save(OUT / "dirt_patch.png")


def make_shoreline() -> None:
    w, h = 480, 10
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    rng = random.Random(77)
    for x in range(w):
        ty = 3 + int(math.sin(x / 43.0) * 1.5 + math.sin(x / 17.0 + 1.3) * 1.0)
        for y in range(ty, min(ty + 5, h)):
            a = 95 - (y - ty) * 14
            draw.point((x, y), fill=(44, 36, 27, max(0, a)))
        draw.point((x, ty), fill=(188, 232, 234, 145))
        if x % 7 == 0:
            draw.point((x, max(0, ty - 1)), fill=(150, 210, 214, 90))
    img = ImageEnhance.Color(img).enhance(0.75)
    img.save(OUT / "shoreline.png")


def make_water_sheet() -> None:
    w, h = 600, 180
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y in range(h):
        t = y / (h - 1)
        r = int(8 + 12 * t)
        g = int(24 + 24 * t)
        b = int(30 + 26 * t)
        for x in range(w):
            px[x, y] = (r, g, b, 255)

    draw = ImageDraw.Draw(img, "RGBA")
    rng = random.Random(31)
    for i in range(34):
        y = rng.randrange(12, h - 18)
        x0 = rng.randrange(0, w - 80)
        length = rng.randrange(30, 150)
        alpha = rng.randrange(10, 30)
        draw.line([(x0, y), (x0 + length, y)], fill=(90, 170, 175, alpha), width=1)
    for _ in range(18):
        x = rng.randrange(6, w - 6)
        y = rng.randrange(10, h - 20)
        draw.point((x, y), fill=(150, 220, 220, 90))

    # Let the bottom fade into the grass instead of drawing a foam line.
    fade_px = img.load()
    for y in range(h - 16, h):
        a = int(255 * (h - 1 - y) / 16.0)
        for x in range(w):
            r, g, b, _ = fade_px[x, y]
            fade_px[x, y] = (r, g, b, a)

    img.save(OUT / "water_sheet.png")


if __name__ == "__main__":
    make_dirt_patch()
    make_shoreline()
    make_water_sheet()
    print("wrote", OUT / "dirt_patch.png")
    print("wrote", OUT / "shoreline.png")
    print("wrote", OUT / "water_sheet.png")
