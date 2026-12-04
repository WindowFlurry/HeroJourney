"""Draw a light birch-wood camp gate to replace the placeholder gate art.

Output:
  scenes/visual/assets/gate_birch_closed.png  48x28
  scenes/visual/assets/gate_birch_open.png    48x28
"""

from __future__ import annotations

import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "scenes" / "visual" / "assets"

W, H = 48, 28
DARK = (38, 27, 17, 255)
WOOD = (70, 50, 31, 255)
LIGHT = (108, 80, 49, 255)
BIRCH = (158, 146, 122, 255)


def draw_post(d: ImageDraw.ImageDraw, x: int) -> None:
    d.rectangle([x, 6, x + 4, H - 1], fill=WOOD, outline=DARK)
    d.line([x + 1, 8, x + 1, H - 3], fill=LIGHT)
    for y in range(10, H - 3, 7):
        d.line([x + 2, y, x + 3, y], fill=BIRCH)


def draw_beam(d: ImageDraw.ImageDraw, x0: int, x1: int, y: int) -> None:
    d.rectangle([x0, y, x1, y + 4], fill=WOOD, outline=DARK)
    d.line([x0 + 1, y + 1, x1 - 1, y + 1], fill=LIGHT)


def build(open_gate: bool) -> None:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_post(d, 2)
    draw_post(d, 41)
    draw_beam(d, 0, W - 1, 2)
    if open_gate:
        draw_beam(d, 5, 14, 11)
        draw_beam(d, 34, 42, 11)
    else:
        draw_beam(d, 5, 42, 10)
        draw_beam(d, 5, 42, 19)
    # Worn pixels.
    rng = random.Random(11 if open_gate else 7)
    for _ in range(40):
        x, y = rng.randrange(W), rng.randrange(H)
        r, g, b, a = img.getpixel((x, y))
        if a == 0:
            continue
        n = rng.randint(-12, 12)
        img.putpixel((x, y), (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), a))
    name = "gate_birch_open.png" if open_gate else "gate_birch_closed.png"
    OUT.mkdir(parents=True, exist_ok=True)
    img.save(OUT / name)


if __name__ == "__main__":
    build(False)
    build(True)
    print("wrote", OUT / "gate_birch_closed.png")
    print("wrote", OUT / "gate_birch_open.png")
