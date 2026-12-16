"""Build the pilgrim wayside set pieces for 130 Oath Pilgrim Road.

Outputs two 1x pixel-art sprites into scenes/visual/assets/route_130/:
- pilgrim_waystation.png : a small roofed wayside shelter (路亭) with lantern.
- pilgrim_relics.png    : a pilgrim cairn, staff with oath ribbons, tablet and candle.
"""

from __future__ import annotations

import os
import sys

from PIL import Image, ImageChops, ImageDraw

sys.dont_write_bytecode = True

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "scenes", "visual", "assets", "route_130")
os.makedirs(OUT, exist_ok=True)


def _shadow(d: ImageDraw.ImageDraw, box: tuple[int, int, int, int]) -> None:
    d.ellipse(box, fill=(12, 16, 15, 95))


def pilgrim_waystation() -> Image.Image:
    w, h = 88, 100
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")

    _shadow(d, (6, 88, 82, 98))

    # Low stone platform steps.
    d.rectangle([8, 89, 80, 94], fill=(70, 76, 76, 255))
    d.line([(9, 89), (79, 89)], fill=(108, 112, 104, 255))
    d.rectangle([12, 85, 76, 90], fill=(94, 98, 94, 255))
    d.line([(13, 85), (75, 85)], fill=(130, 132, 122, 255))
    for cx, cy in ((20, 87), (54, 88), (67, 86)):
        d.point((cx, cy), fill=(62, 66, 66, 255))
        d.point((cx + 1, cy + 1), fill=(62, 66, 66, 255))

    # Stone parapet behind the bench.
    d.rectangle([20, 70, 68, 86], fill=(58, 62, 62, 255))
    for sx in (28, 36, 44, 52, 60):
        d.line([(sx, 72), (sx, 84)], fill=(44, 48, 50, 255))
    d.line([(24, 78), (32, 79)], fill=(46, 50, 52, 255))
    d.line([(50, 76), (58, 77)], fill=(46, 50, 52, 255))
    d.rectangle([18, 68, 70, 72], fill=(86, 90, 86, 255))
    d.line([(19, 68), (69, 68)], fill=(116, 118, 108, 255))

    # Wooden bench in front of the parapet.
    d.rectangle([24, 65, 27, 86], fill=(60, 48, 38, 255))
    d.rectangle([61, 65, 64, 86], fill=(60, 48, 38, 255))
    d.rectangle([22, 60, 66, 65], fill=(104, 80, 54, 255))
    d.line([(23, 60), (65, 60)], fill=(134, 106, 70, 255))
    d.line([(23, 65), (65, 65)], fill=(64, 50, 38, 255))
    d.line([(34, 62), (52, 62)], fill=(88, 68, 48, 255))

    # Wooden pillars on stone plinths.
    for px in (16, 64):
        d.rectangle([px, 34, px + 7, 86], fill=(56, 44, 36, 255))
        d.rectangle([px + 1, 34, px + 3, 86], fill=(98, 76, 52, 255))
        d.rectangle([px + 6, 34, px + 7, 86], fill=(42, 34, 30, 255))
        for ky in (48, 66, 78):
            d.point((px + 5, ky), fill=(42, 34, 30, 255))
        d.rounded_rectangle([px - 3, 81, px + 10, 90], radius=2, fill=(86, 90, 86, 255))
        d.line([(px - 2, 82), (px + 9, 82)], fill=(122, 124, 114, 255))
        d.line([(px - 2, 89), (px + 9, 89)], fill=(60, 64, 64, 255))

    # Tied cloth ribbons on the left pillar.
    d.rectangle([15, 42, 24, 44], fill=(142, 78, 66, 255))
    d.polygon([(17, 44), (20, 44), (16, 55), (14, 54)], fill=(150, 84, 70, 255))
    d.polygon([(21, 44), (23, 44), (24, 52), (22, 53)], fill=(184, 148, 90, 255))
    d.point((18, 56), fill=(116, 62, 54, 255))
    d.point((23, 54), fill=(138, 108, 66, 255))

    # Paneled roof built on its own layer, then clipped to the roof shape.
    roof_poly = [
        (2, 33), (8, 27), (18, 15), (28, 8), (44, 5), (60, 8),
        (70, 15), (80, 27), (86, 33), (78, 36), (66, 34), (44, 36),
        (22, 34), (10, 36),
    ]
    roof = Image.new("RGBA", (w, h), (54, 58, 62, 255))
    rd = ImageDraw.Draw(roof, "RGBA")
    rows = [(8, 10), (12, 20), (17, 25), (22, 29), (27, 33), (32, 40)]
    for idx, (yy, half) in enumerate(rows):
        col = (42, 46, 52, 255) if idx % 2 == 0 else (78, 82, 82, 255)
        rd.line([(44 - half, yy), (44 + half, yy)], fill=col)
    for idx, (yy, half) in enumerate(rows):
        step = 7 + (idx % 2)
        for xx in range(44 - half + step, 44 + half, step * 2):
            rd.line([(xx, yy + 1), (xx, yy + 4)], fill=(40, 44, 50, 255))
    # Hip ridges from the apex down to both eaves.
    rd.line([(44, 5), (14, 30)], fill=(40, 44, 50, 255), width=2)
    rd.line([(44, 5), (74, 30)], fill=(40, 44, 50, 255), width=2)
    rd.line([(30, 5), (58, 5)], fill=(90, 94, 92, 255), width=2)
    rd.rectangle([27, 3, 29, 6], fill=(84, 88, 86, 255))
    rd.rectangle([59, 3, 61, 6], fill=(84, 88, 86, 255))
    # Eave highlight and dark underside.
    rd.line([(10, 35), (22, 33), (44, 35), (66, 33), (78, 35)], fill=(70, 74, 76, 255))
    rd.line([(10, 36), (22, 34), (44, 36), (66, 34), (78, 36)], fill=(36, 38, 42, 255))
    # Moss patches on weathered tiles.
    for mx, my in ((12, 24), (13, 25), (15, 26), (72, 24), (73, 25), (20, 16), (21, 17)):
        rd.point((mx, my), fill=(86, 98, 74, 255))
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).polygon(roof_poly, fill=255)
    roof_alpha = ImageChops.multiply(roof.getchannel("A"), mask)
    im.paste(roof, (0, 0), roof_alpha)
    d = ImageDraw.Draw(im, "RGBA")
    d.line([(11, 37), (44, 38), (77, 37)], fill=(36, 32, 30, 210))

    # Hanging lantern under the roof.
    d.line([(44, 38), (44, 47)], fill=(66, 54, 42, 255))
    d.rectangle([40, 46, 49, 48], fill=(60, 46, 36, 255))
    d.rounded_rectangle([41, 48, 48, 60], radius=2, fill=(214, 152, 80, 255))
    d.rounded_rectangle([43, 50, 46, 57], radius=1, fill=(250, 218, 140, 255))
    d.rectangle([40, 59, 49, 61], fill=(60, 46, 36, 255))
    d.line([(44, 61), (44, 67)], fill=(190, 150, 86, 255))
    d.point((43, 67), fill=(190, 150, 86, 255))
    d.point((45, 68), fill=(150, 114, 66, 255))
    return im


def pilgrim_relics() -> Image.Image:
    w, h = 68, 66
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")

    _shadow(d, (4, 56, 64, 65))

    # Carved oath tablet behind the staff.
    d.rounded_rectangle([54, 34, 65, 58], radius=4, fill=(92, 98, 94, 255))
    d.rounded_rectangle([56, 35, 62, 57], radius=3, fill=(120, 124, 114, 255))
    d.line([(59, 39), (59, 54)], fill=(64, 70, 68, 255))
    d.line([(56, 44), (62, 44)], fill=(64, 70, 68, 255))
    d.line([(57, 50), (61, 48)], fill=(64, 70, 68, 255))
    d.line([(61, 38), (62, 42)], fill=(64, 70, 68, 255))
    d.line([(55, 56), (64, 56)], fill=(66, 72, 70, 255))

    # Cairn: five stacked flat stones.
    d.rounded_rectangle([10, 44, 38, 56], radius=4, fill=(94, 100, 96, 255))
    d.line([(12, 45), (35, 45)], fill=(136, 140, 128, 255))
    d.line([(11, 54), (36, 54)], fill=(66, 72, 72, 255))
    d.rounded_rectangle([13, 36, 35, 46], radius=4, fill=(108, 112, 104, 255))
    d.line([(15, 37), (32, 37)], fill=(146, 148, 134, 255))
    d.line([(14, 44), (33, 44)], fill=(76, 82, 80, 255))
    d.rounded_rectangle([17, 29, 31, 38], radius=3, fill=(90, 96, 94, 255))
    d.line([(19, 30), (29, 30)], fill=(126, 130, 120, 255))
    d.rounded_rectangle([20, 22, 28, 31], radius=3, fill=(114, 118, 108, 255))
    d.line([(22, 23), (26, 23)], fill=(150, 152, 138, 255))
    # Cracks and moss.
    for x, y in ((17, 48), (18, 49), (18, 50), (29, 41), (30, 41), (24, 34)):
        d.point((x, y), fill=(62, 68, 68, 255))
    for x, y in ((12, 51), (13, 52), (14, 51), (16, 42), (17, 43), (9, 53)):
        d.point((x, y), fill=(76, 90, 70, 255))
    d.line([(8, 55), (11, 56)], fill=(72, 80, 76, 255))

    # Rolled pilgrim scroll and offering bowl at the base.
    d.rounded_rectangle([4, 52, 18, 58], radius=2, fill=(172, 162, 128, 255))
    d.line([(6, 53), (16, 53)], fill=(206, 196, 158, 255))
    d.line([(5, 57), (17, 57)], fill=(118, 110, 88, 255))
    d.rectangle([10, 52, 12, 58], fill=(142, 78, 66, 255))
    d.rectangle([20, 53, 33, 57], fill=(68, 72, 74, 255))
    d.line([(20, 53), (33, 53)], fill=(118, 122, 118, 255))
    for px, py in ((23, 52), (26, 52), (29, 52), (25, 51)):
        d.point((px, py), fill=(206, 172, 96, 255))

    # Pilgrim staff with brass ring and crooked head.
    d.line([(46, 58), (50, 13)], fill=(50, 42, 36, 255), width=4)
    d.line([(46, 57), (50, 14)], fill=(112, 88, 58, 255), width=2)
    d.line([(45, 55), (49, 16)], fill=(146, 116, 76, 255), width=1)
    d.line([(50, 13), (51, 9), (55, 8), (58, 11), (57, 15), (54, 16)], fill=(50, 42, 36, 255), width=3)
    d.line([(50, 12), (51, 9), (55, 8), (57, 11)], fill=(120, 94, 62, 255), width=1)
    d.ellipse([48, 14, 52, 18], outline=(188, 152, 86, 255), width=1)

    # Oath ribbons tied below the ring, drifting to the right.
    d.rectangle([47, 18, 53, 22], fill=(90, 58, 48, 255))
    d.polygon([(51, 18), (61, 20), (67, 16), (66, 22), (61, 26), (56, 23), (51, 22)], fill=(148, 80, 68, 255))
    d.line([(57, 21), (64, 18)], fill=(176, 104, 88, 255))
    d.polygon([(50, 22), (58, 26), (65, 26), (63, 31), (57, 30), (51, 26)], fill=(184, 148, 90, 255))
    d.line([(56, 28), (62, 28)], fill=(142, 112, 70, 255))
    d.polygon([(49, 25), (54, 31), (60, 36), (56, 37), (51, 33), (46, 28)], fill=(92, 122, 116, 255))
    d.line([(52, 32), (56, 35)], fill=(68, 94, 90, 255))

    # Votive candle on a small dish in front.
    d.rectangle([33, 56, 43, 59], fill=(62, 66, 68, 255))
    d.line([(33, 56), (43, 56)], fill=(108, 112, 108, 255))
    d.rectangle([36, 47, 41, 56], fill=(200, 188, 154, 255))
    d.line([(40, 48), (40, 55)], fill=(152, 142, 118, 255))
    d.line([(36, 48), (41, 48)], fill=(222, 210, 172, 255))
    d.point((36, 50), fill=(226, 214, 178, 255))
    d.line([(38, 44), (38, 47)], fill=(60, 50, 40, 255))
    d.rectangle([37, 41, 40, 45], fill=(232, 140, 60, 255))
    d.rectangle([38, 42, 39, 44], fill=(255, 232, 164, 255))
    return im


def main() -> None:
    way = pilgrim_waystation()
    way.save(os.path.join(OUT, "pilgrim_waystation.png"))
    relics = pilgrim_relics()
    relics.save(os.path.join(OUT, "pilgrim_relics.png"))
    print("route130 setpieces saved:", way.size, relics.size)


if __name__ == "__main__":
    main()
