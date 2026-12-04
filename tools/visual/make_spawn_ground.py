"""Rebuild the birch spawn area as a dusk forest clearing.

Canvas covers world x[-300, 500], y[-350, 150].
The campfire sits at world (120, -48) -> canvas (420, 302).
The pond sits at world (300, -130) -> canvas (600, 220).

Run from the project root:
  python tools/visual/make_spawn_ground.py
"""

from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
TILES = ROOT / "graphics" / "tilesets"
OUT = ROOT / "scenes" / "visual" / "assets"
S = 16
W, H = 800, 500


def tile(sheet: Image.Image, x: int, y: int) -> Image.Image:
    return sheet.crop((x * S, y * S, (x + 1) * S, (y + 1) * S))


def varied(src: list[Image.Image], rng: random.Random) -> Image.Image:
    t = rng.choice(src).copy()
    if rng.random() < 0.5:
        t = t.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    if rng.random() < 0.5:
        t = t.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
    return t


def build() -> None:
    grass = Image.open(TILES / "grass.png").convert("RGBA")
    soil = Image.open(TILES / "soil.png").convert("RGBA")
    water = Image.open(TILES / "water.png").convert("RGBA")

    grass_pool = [tile(grass, x, 4) for x in range(0, 4)]
    soil_pool = [tile(soil, x, 4) for x in range(4, 10)]
    water_pool = [tile(water, x, 0) for x in range(4)]

    rng = random.Random(20261206)
    base = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for y in range(0, H, S):
        for x in range(0, W, S):
            base.alpha_composite(varied(grass_pool, rng), (x, y))

    soil_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for y in range(0, H, S):
        for x in range(0, W, S):
            soil_layer.alpha_composite(varied(soil_pool, rng), (x, y))

    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    path = [(100, 500), (180, 430), (300, 370), (388, 325),
            (470, 300), (560, 295), (640, 290)]
    md.line(path, fill=255, width=26, joint="curve")
    md.ellipse((355, 265, 485, 350), fill=255)          # camp clearing
    md.ellipse((525, 158, 675, 282), fill=255)          # pond bank
    soil_layer = ImageEnhance.Color(soil_layer).enhance(0.50)
    soil_layer = ImageEnhance.Brightness(soil_layer).enhance(0.78)
    mask = mask.filter(ImageFilter.GaussianBlur(1.2))
    base = Image.composite(soil_layer, base, mask)

    water_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for y in range(0, H, S):
        for x in range(0, W, S):
            water_layer.alpha_composite(varied(water_pool, rng), (x, y))
    water_mask = Image.new("L", (W, H), 0)
    wd = ImageDraw.Draw(water_mask)
    wd.ellipse((538, 172, 662, 268), fill=255)
    water_mask = water_mask.filter(ImageFilter.GaussianBlur(1.0))
    base = Image.composite(water_layer, base, water_mask)

    # Pond contact darkening.
    shade = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shade)
    sd.ellipse((520, 152, 680, 288), fill=(8, 14, 14, 80))
    sd.ellipse((542, 176, 658, 264), fill=(0, 0, 0, 0))
    shade = shade.filter(ImageFilter.GaussianBlur(3.0))
    base.alpha_composite(shade)

    # Low-frequency colour drift.
    drift = Image.effect_noise((80, 50), 42).resize((W, H), Image.Resampling.BILINEAR)
    dark = Image.new("RGBA", (W, H), (26, 40, 18, 0))
    dark.putalpha(drift.point(lambda v: int(v * 0.20)))
    base.alpha_composite(dark)
    warm = Image.new("RGBA", (W, H), (96, 82, 34, 0))
    warm.putalpha(drift.point(lambda v: int((255 - v) * 0.10)))
    base.alpha_composite(warm)

    # Scatter baked tufts and stones over the grass to break the 16px grid.
    decor = Image.open(TILES / "decoration.png").convert("RGBA")
    tufts = [tile(decor, x, 0) for x in range(4)]
    rocks = [tile(decor, x, 1) for x in range(4)]
    for _ in range(180):
        x, y = rng.randrange(8, W - 24), rng.randrange(8, H - 24)
        if mask.getpixel((x, y)) > 30:
            continue
        if water_mask.getpixel((x, y)) > 30:
            continue
        t = rng.choice(tufts) if rng.random() < 0.82 else rng.choice(rocks)
        base.alpha_composite(t, (x, y))

    # Fine per-pixel grain.
    px = base.load()
    for y in range(H):
        for x in range(W):
            r, g, b, a = px[x, y]
            n = rng.randint(-4, 4)
            px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), a)

    base = ImageEnhance.Color(base).enhance(0.62)
    base = ImageEnhance.Brightness(base).enhance(0.86)
    base = ImageEnhance.Contrast(base).enhance(1.06)

    # Soft edges so the overlay blends into the original island ground.
    alpha = Image.new("L", (W, H), 255)
    ap = alpha.load()
    fade = 40
    for y in range(H):
        for x in range(W):
            a = min(x, y, W - 1 - x, H - 1 - y, fade) * 255 // fade
            ap[x, y] = max(0, min(255, a))
    base.putalpha(Image.composite(base.getchannel("A"), Image.new("L", (W, H), 0), alpha))

    OUT.mkdir(parents=True, exist_ok=True)
    base.save(OUT / "spawn_ground.png")


if __name__ == "__main__":
    build()
    print("wrote", OUT / "spawn_ground.png")
