"""Rebuild the Sacred Valley waterfall sheet with 6 seamless frames.

Replaces the old 3-frame, re-seeded-per-frame waterfall (visible popping).
Streams keep stable columns, dashes and droplets move downward, and all
phases return to the start after 6 frames so the loop is seamless.
"""

from __future__ import annotations

import math
import os
import random
import sys

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "scenes", "visual", "assets", "sacred", "waterfall_sheet.png")

FRAME_W, FRAME_H = 72, 156
FRAMES = 6
TAU = math.tau
PALETTE = [
    (120, 186, 194),
    (160, 214, 218),
    (206, 236, 234),
    (182, 224, 226),
]
SPRAY = (214, 238, 236)


def build() -> None:
    rnd = random.Random(420)
    streams = []
    for i in range(12):
        streams.append({
            "x": 12.0 + i * 4.15 + rnd.uniform(-1.2, 1.2),
            "width": rnd.choice([1, 1, 2]),
            "color": rnd.choice(PALETTE),
            "phase": rnd.uniform(0.0, TAU),
            "speed": rnd.choice([3, 3, 4]),
            "gap": rnd.randint(5, 8),
            "solid": i in (2, 5, 8, 10),
            "sway": rnd.uniform(1.4, 2.4),
        })
    # Droplets loop over a 132 px span (6 frames * 22 px) for seamless motion.
    droplets = []
    for _ in range(16):
        col = rnd.choice(streams)
        droplets.append({
            "x": col["x"] + rnd.uniform(-3.0, 3.0),
            "y0": rnd.uniform(0.0, 132.0),
            "len": rnd.choice([2, 3, 4]),
            "color": rnd.choice([(214, 240, 238), (160, 214, 218)]),
            "alpha": rnd.randint(120, 210),
            "sway": rnd.uniform(1.0, 2.0),
            "phase": rnd.uniform(0.0, TAU),
        })
    # Foam at the foot of the fall: fixed blob pool, gently pulsing.
    foam = []
    for _ in range(26):
        foam.append({
            "x": rnd.uniform(10.0, 62.0),
            "y": rnd.uniform(132.0, 151.0),
            "rx": rnd.uniform(2.0, 5.0),
            "ry": rnd.uniform(1.2, 2.2),
            "phase": rnd.uniform(0.0, TAU),
            "alpha": rnd.randint(60, 160),
        })

    sheet = Image.new("RGBA", (FRAME_W * FRAMES, FRAME_H), (0, 0, 0, 0))
    for f in range(FRAMES):
        im = Image.new("RGBA", (FRAME_W, FRAME_H), (0, 0, 0, 0))
        d = ImageDraw.Draw(im, "RGBA")
        t = f / FRAMES

        for st in streams:
            pts = []
            for yy in range(6, 151):
                if not st["solid"]:
                    period = 18
                    off = (yy - f * st["speed"] + int(st["phase"] * 7)) % period
                    seg_len = period - st["gap"]
                    if off >= seg_len and yy < 130:
                        continue
                wobble = math.sin(yy * 0.10 + st["phase"] + t * TAU * 2.0) * st["sway"]
                pts.append((st["x"] + wobble, float(yy)))
            if len(pts) >= 2:
                alpha = 165 if st["width"] == 2 else 145
                d.line(pts, fill=st["color"] + (alpha,), width=st["width"])

        for drop in droplets:
            yy = 8.0 + ((drop["y0"] + f * 22.0) % 132.0)
            wobble = math.sin(yy * 0.11 + drop["phase"] + t * TAU * 2.0) * drop["sway"]
            xx = drop["x"] + wobble
            d.line([(xx, yy), (xx, yy + drop["len"])], fill=drop["color"] + (drop["alpha"],), width=1)

        # Bright lip at the top of the fall.
        for i, xx in enumerate((20, 27, 36, 45, 53)):
            pulse = 0.5 + 0.5 * math.sin((i / 5.0 + t) * TAU)
            d.line([(xx, 6), (xx + 2, 9)], fill=(226, 244, 242, int(120 + 70 * pulse)), width=1)

        for blob in foam:
            wob = math.sin(blob["phase"] + t * TAU)
            cx = blob["x"] + wob * 1.6
            cy = blob["y"] + math.cos(blob["phase"] + t * TAU) * 0.8
            alpha = int(blob["alpha"] * (0.72 + 0.28 * (0.5 + 0.5 * wob)))
            d.ellipse(
                [cx - blob["rx"], cy - blob["ry"], cx + blob["rx"], cy + blob["ry"]],
                fill=SPRAY + (alpha,),
            )

        sheet.alpha_composite(im, (f * FRAME_W, 0))
    sheet.save(OUT)
    print("waterfall sheet saved:", OUT, sheet.size)


if __name__ == "__main__":
    build()
