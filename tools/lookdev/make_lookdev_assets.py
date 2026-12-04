"""Build the lookdev diorama ground from the project's own 16x16 tiles.

Output:
  scenes/lookdev/assets/ground.png       480x270 base ground (grass + path + pond)
  scenes/lookdev/assets/pond_water.png   150x100 transparent water overlay for the shader

Run from the project root:
  python tools/lookdev/make_lookdev_assets.py
"""

from __future__ import annotations

import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
TILES = ROOT / "graphics" / "tilesets"
OUT = ROOT / "scenes" / "lookdev" / "assets"

W, H = 480, 270
S = 16


def tile(sheet: Image.Image, x: int, y: int) -> Image.Image:
    return sheet.crop((x * S, y * S, (x + 1) * S, (y + 1) * S))


def build_ground() -> None:
    grass = Image.open(TILES / "grass.png").convert("RGBA")
    soil = Image.open(TILES / "soil.png").convert("RGBA")
    water = Image.open(TILES / "water.png").convert("RGBA")

    # Row 4, columns 0-3 are the only fully opaque grass tiles (no cut-out corners).
    grass_pool = [tile(grass, x, 4) for x in range(0, 4)]
    soil_pool = [tile(soil, x, 4) for x in range(4, 10)]
    water_pool = [tile(water, x, 0) for x in range(4)]

    def varied(src: list[Image.Image], rng: random.Random) -> Image.Image:
        """Pick a tile and break obvious repetition with flips/rotations."""
        t = rng.choice(src).copy()
        if rng.random() < 0.5:
            t = t.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        if rng.random() < 0.5:
            t = t.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
        if rng.random() < 0.25:
            t = t.rotate(90 * rng.randrange(1, 4))
        return t

    rng = random.Random(20261204)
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
    path = [(0, 250), (55, 228), (120, 210), (178, 196), (235, 202),
            (295, 182), (350, 170), (420, 164), (479, 160)]
    md.line(path, fill=255, width=32, joint="curve")
    md.ellipse((116, 138, 196, 204), fill=255)          # camp clearing
    md.ellipse((322, 8, 478, 114), fill=255)            # pond bank
    mask = mask.filter(ImageFilter.GaussianBlur(1.2))
    base = Image.composite(soil_layer, base, mask)

    water_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for y in range(0, H, S):
        for x in range(0, W, S):
            water_layer.alpha_composite(rng.choice(water_pool), (x, y))
    water_mask = Image.new("L", (W, H), 0)
    wd = ImageDraw.Draw(water_mask)
    wd.ellipse((332, 16, 468, 104), fill=255)
    water_mask = water_mask.filter(ImageFilter.GaussianBlur(1.0))
    base = Image.composite(water_layer, base, water_mask)

    # Baked contact darkening around the pond and under the future tree line.
    shade = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shade)
    sd.ellipse((326, 10, 474, 110), fill=(10, 16, 18, 90))
    sd.ellipse((338, 22, 462, 98), fill=(0, 0, 0, 0))
    shade = shade.filter(ImageFilter.GaussianBlur(3.0))
    base.alpha_composite(shade)

    # Low-frequency colour drift: breaks the tile grid without adding assets.
    drift = Image.effect_noise((60, 34), 42).resize((W, H), Image.Resampling.BILINEAR)
    dark = Image.new("RGBA", (W, H), (28, 44, 20, 0))
    dark.putalpha(drift.point(lambda v: int(v * 0.22)))
    base.alpha_composite(dark)
    warm = Image.new("RGBA", (W, H), (96, 82, 34, 0))
    warm.putalpha(drift.point(lambda v: int((255 - v) * 0.12)))
    base.alpha_composite(warm)

    # A few baked grass tufts make the flat fill read as ground cover.
    tufts = [tile(grass, x, 3) for x in range(0, 4)]
    for _ in range(40):
        x = rng.randrange(0, W - S)
        y = rng.randrange(0, H - S)
        base.alpha_composite(rng.choice(tufts), (x, y))

    # Pull the raw lime/orange atlas toward a muted, paintable base.
    base = ImageEnhance.Color(base).enhance(0.55)
    base = ImageEnhance.Brightness(base).enhance(0.82)
    base = ImageEnhance.Contrast(base).enhance(1.10)

    OUT.mkdir(parents=True, exist_ok=True)
    base.save(OUT / "ground.png")


def build_pond_overlay() -> None:
    water = Image.open(TILES / "water.png").convert("RGBA")
    pool = [tile(water, x, 0) for x in range(4)]
    rng = random.Random(99)

    ow, oh = 150, 100
    layer = Image.new("RGBA", (ow, oh), (0, 0, 0, 0))
    for y in range(0, oh, S):
        for x in range(0, ow, S):
            layer.alpha_composite(rng.choice(pool), (x, y))

    mask = Image.new("L", (ow, oh), 0)
    md = ImageDraw.Draw(mask)
    md.ellipse((4, 4, ow - 6, oh - 6), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(0.6))
    layer.putalpha(mask)

    # Foam/edge light so the water reads against the bank.
    edge = Image.new("RGBA", (ow, oh), (0, 0, 0, 0))
    ed = ImageDraw.Draw(edge)
    ed.ellipse((4, 4, ow - 6, oh - 6), outline=(150, 236, 240, 110), width=2)
    edge = edge.filter(ImageFilter.GaussianBlur(0.6))
    layer.alpha_composite(edge)

    layer.save(OUT / "pond_water.png")


if __name__ == "__main__":
    build_ground()
    build_pond_overlay()
    print("wrote", OUT / "ground.png")
    print("wrote", OUT / "pond_water.png")
