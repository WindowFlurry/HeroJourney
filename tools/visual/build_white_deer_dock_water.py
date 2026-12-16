"""Build the animated water mask for the White Deer Town dock.

The dock pool is baked into white_deer_ground.png. This script cuts out the
open-water pixels (leaving the pier, boat and shoreline foam visible) so the
runtime can lay water.gdshader over that area.
"""

from __future__ import annotations

import os
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.dont_write_bytecode = True

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GROUND = os.path.join(ROOT, "scenes", "visual", "assets", "white_deer", "white_deer_ground.png")
OUT = os.path.join(ROOT, "scenes", "visual", "assets", "white_deer", "dock_water_mask.png")

GROUND_OFFSET = (320, 270)
# World-space rect covered by the overlay (matches _add_dock_water()).
RECT = (744, 424, 968, 556)
WATER_POLYGON = [
    (756, 452), (766, 440), (792, 432), (824, 428), (856, 430), (890, 438),
    (922, 448), (946, 462), (954, 478), (954, 548), (756, 548),
]
# Output colour chosen so water.gdshader lands on the baked pool's teal.
WATER_MASK_RGB = (139, 204, 206)


def build() -> None:
    x0, y0, x1, y1 = RECT
    w, h = x1 - x0, y1 - y0
    ground = Image.open(GROUND).convert("RGB").crop(
        (x0 + GROUND_OFFSET[0], y0 + GROUND_OFFSET[1], x1 + GROUND_OFFSET[0], y1 + GROUND_OFFSET[1])
    )

    poly = Image.new("L", (w, h), 0)
    ImageDraw.Draw(poly).polygon([(x - x0, y - y0) for x, y in WATER_POLYGON], fill=255)
    # Keep the baked pale shoreline rim / foam line visible.
    mask = poly.filter(ImageFilter.MinFilter(3))

    # Remove every wooden pixel (pier, boat, posts and plank lines) plus a
    # one-pixel safety margin so the baked outlines stay crisp.
    wood = Image.new("L", (w, h), 0)
    px = ground.load()
    wpx = wood.load()
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            if r >= b:
                wpx[x, y] = 255
    wood = wood.filter(ImageFilter.MaxFilter(3))
    mpx = mask.load()
    wpx = wood.load()
    for y in range(h):
        for x in range(w):
            if wpx[x, y]:
                mpx[x, y] = 0

    out = Image.new("RGBA", (w, h), WATER_MASK_RGB + (0,))
    opx = out.load()
    for y in range(h):
        for x in range(w):
            if mpx[x, y]:
                opx[x, y] = WATER_MASK_RGB + (255,)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    out.save(OUT)
    print("dock water mask saved:", OUT, out.size)


if __name__ == "__main__":
    build()
