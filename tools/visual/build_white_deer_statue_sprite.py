"""Build the standalone transparent white-deer statue sprite for White Deer Town.

Source: Seedream 5.5 transparent PNG (concept v3 idle pose, square tall base).
Output: nearest-neighbour downscaled RGBA sprite, ready to replace the baked
deer in white_deer_ground.png. Run with the project's Pillow interpreter:
    py -3.13 tools/visual/build_white_deer_statue_sprite.py
"""

from __future__ import annotations

import os
import sys

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "docs", "visual", "concept", "white_deer_statue", "deer_sprite_raw.png")
OUT_DIR = os.path.join(ROOT, "scenes", "visual", "assets", "white_deer")
OUT = os.path.join(OUT_DIR, "white_deer_statue.png")

# Sprite canvas: tall strip, bottom-aligned anchor like other scenery sprites.
TARGET_H = 160
CANVAS_W = 96
CANVAS_H = 168
PAD = 6

# Project palette (town deer / stone), kept for reference; we do not force-map
# colours so the statue keeps its shading bands.
DEER_LIGHT = (234, 226, 205)
DEER_MID = (214, 206, 186)
DEER_DARK = (186, 178, 158)
STONE_LIGHT = (174, 166, 148)
STONE_MID = (150, 142, 126)
STONE_DARK = (120, 113, 100)


def clean_alpha(im: Image.Image) -> Image.Image:
    """Drop faint edge pixels and de-halo near-white fringe."""
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 16:
                px[x, y] = (0, 0, 0, 0)
            elif a < 200 and r > 235 and g > 232 and b > 220:
                # semi-transparent white fringe: pull RGB toward mid tone
                px[x, y] = (DEER_MID[0], DEER_MID[1], DEER_MID[2], a)
    return im


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    im = Image.open(SRC).convert("RGBA")
    im = clean_alpha(im)

    bbox = im.getbbox()
    im = im.crop(bbox)

    scale = TARGET_H / im.height
    new_w = max(1, round(im.width * scale))
    im = im.resize((new_w, TARGET_H), Image.NEAREST)

    canvas = Image.new("RGBA", (CANVAS_W, CANVAS_H), (0, 0, 0, 0))
    ox = (CANVAS_W - new_w) // 2
    oy = CANVAS_H - TARGET_H - PAD
    canvas.alpha_composite(im, (ox, oy))

    canvas.save(OUT)
    print(f"sprite saved: {OUT} {canvas.size}")

    # Checkerboard preview for visual review (not shipped to res://).
    prev = Image.new("RGBA", canvas.size, (128, 128, 128, 255))
    tile = 8
    for y in range(0, canvas.height, tile):
        for x in range(0, canvas.width, tile):
            if (x // tile + y // tile) % 2 == 0:
                for dy in range(tile):
                    for dx in range(tile):
                        if x + dx < canvas.width and y + dy < canvas.height:
                            prev.putpixel((x + dx, y + dy), (170, 170, 170, 255))
    prev.alpha_composite(canvas)
    prev_path = os.path.join(ROOT, "docs", "visual", "concept", "white_deer_statue", "white_deer_statue_sprite_preview.png")
    prev.convert("RGB").save(prev_path)
    print(f"preview saved: {prev_path}")


if __name__ == "__main__":
    sys.exit(main())
