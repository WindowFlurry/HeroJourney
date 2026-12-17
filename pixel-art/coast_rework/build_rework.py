"""Red Ash Coast visual-rework concept art (1x pixel masters + after-mockups).

Run: python -B pixel-art/coast_rework/build_rework.py
Outputs: pixel-art/coast_rework/assets/*.png (1x masters & 2x mockups)
"""
from __future__ import annotations

import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "assets")
os.makedirs(OUT, exist_ok=True)

# palette ------------------------------------------------------------------
INK = (12, 10, 12)
W0 = (29, 21, 17)
W1 = (45, 31, 22)
W2 = (66, 45, 30)
W3 = (92, 64, 42)
W4 = (124, 88, 54)
W5 = (158, 114, 70)
W6 = (198, 152, 96)
WOOD_RAMP = [W0, W1, W2, W3, W4, W5, W6]

STONE0 = (30, 28, 36)
STONE1 = (43, 41, 52)
STONE2 = (58, 55, 68)
STONE3 = (76, 73, 88)
STONE4 = (98, 94, 108)
STONE5 = (128, 122, 132)

BONE0 = (82, 74, 62)
BONE1 = (124, 112, 94)
BONE2 = (164, 150, 126)
BONE3 = (202, 188, 160)
BONE4 = (232, 220, 190)

ROPE0 = (78, 56, 34)
ROPE1 = (122, 92, 54)
ROPE2 = (168, 132, 80)
ROPE3 = (208, 174, 114)

CANVAS0 = (72, 66, 60)
CANVAS1 = (108, 100, 88)
CANVAS2 = (144, 134, 114)
CANVAS3 = (180, 168, 142)
CANVAS4 = (212, 200, 170)

EMBER0 = (96, 32, 16)
EMBER1 = (158, 54, 22)
EMBER2 = (224, 96, 32)
EMBER3 = (248, 148, 54)
EMBER4 = (255, 202, 106)
EMBER5 = (255, 240, 178)

GLASS_C = (36, 76, 74)
GLASS_L = (96, 164, 152)
GLASS_H = (182, 232, 214)

SEA_RAMP = [(12, 34, 42), (17, 46, 54), (24, 60, 68), (34, 78, 85), (49, 102, 104), (78, 136, 132)]
SAND_RAMP = [(34, 28, 26), (47, 38, 33), (62, 50, 40), (79, 63, 49), (98, 78, 59), (118, 94, 70)]
ASH_RAMP = [(28, 24, 23), (38, 32, 29), (50, 42, 37), (64, 53, 45), (80, 66, 55), (98, 82, 66)]
BASALT_RAMP = [(24, 22, 30), (31, 29, 40), (40, 37, 51), (52, 48, 64), (67, 62, 78), (86, 80, 94)]


def new(w: int, h: int) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im, "RGBA")


def scale_poly(poly, center, s):
    cx, cy = center
    return [(cx + (x - cx) * s, cy + (y - cy) * s) for x, y in poly]


def masked_layer(size, mask_poly, paint_fn):
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer, "RGBA")
    paint_fn(d, layer)
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).polygon([(int(x), int(y)) for x, y in mask_poly], fill=255)
    a = ImageChops.multiply(layer.getchannel("A"), mask)
    layer.putalpha(a)
    return layer


def noise_array(w, h, rng, gw, gh, resample=Image.BICUBIC):
    g = np.array([[rng.random() for _ in range(gw)] for _ in range(gh)], dtype=np.float32)
    im = Image.fromarray(np.uint8(g * 255), "L").resize((w, h), resample)
    return np.asarray(im, dtype=np.float32) / 255.0


# ===========================================================================
# refined sprites
# ===========================================================================

def shipwreck_refined() -> Image.Image:
    W, H = 320, 176
    im, d = new(W, H)
    rng = random.Random(140)

    outer = [(8, 92), (18, 70), (44, 50), (88, 34), (146, 26), (208, 28), (260, 42), (296, 62),
             (312, 86), (306, 110), (280, 132), (232, 148), (166, 156), (98, 152), (48, 138), (18, 118)]
    center = (160, 92)

    # hull silhouette + shadow rim
    d.polygon(outer, fill=W1)
    # hull planking layer masked to hull
    def paint_hull(d2, layer):
        for i, y in enumerate(range(28, 160, 9)):
            col = [W2, W1, W2, W3, W2, W1][i % 6]
            d2.line([(0, y + 2), (320, y - 4)], fill=col, width=3)
            d2.line([(0, y + 5), (320, y - 1)], fill=W0, width=1)
        # lit upper-left rim
        d2.line([(16, 86), (24, 68), (48, 51), (90, 37), (146, 30), (206, 32), (258, 46)], fill=W4, width=3)
        d2.line([(24, 66), (48, 49), (90, 35), (146, 28)], fill=W5, width=1)
        # shade lower-right
        d2.line([(304, 108), (278, 130), (232, 145), (166, 153), (100, 149)], fill=W0, width=4)
        # hull seams
        for x in range(24, 300, 26):
            d2.line([(x, 40), (x + 8, 150)], fill=W0, width=1)
        # barnacles & weathering
        for _ in range(70):
            x = rng.randint(12, 306); y = rng.randint(60, 152)
            d2.point((x, y), fill=rng.choice([BONE1, BONE2, W4, W0]))
        # seaweed strands along lower hull
        for _ in range(12):
            x = rng.randint(40, 280); y = rng.randint(124, 150)
            ln = rng.randint(4, 12)
            d2.line([(x, y), (x + rng.randint(-2, 2), y + ln)], fill=rng.choice([(38, 64, 42), (52, 82, 50)]))
    hull_layer = masked_layer((W, H), outer, paint_hull)
    im.alpha_composite(hull_layer)

    # rim highlight outline
    d.line(outer + [outer[0]], fill=INK, width=2)
    # deck
    deck = scale_poly(outer, center, 0.80)
    deck = [(x, y - 2) for x, y in deck]

    def paint_deck(d2, layer):
        d2.polygon(deck, fill=W0)
        for i, y in enumerate(range(34, 150, 7)):
            c1 = [W1, W2, W1, W3][i % 4]
            pts = [(x, y + int(math.sin(x * 0.025 + i) * 2.2)) for x in range(20, 305, 8)]
            d2.line(pts, fill=c1, width=3)
            d2.line([(px, py + 2) for px, py in pts], fill=(22, 15, 12), width=1)
        # grain dashes
        for _ in range(160):
            x = rng.randint(30, 292); y = rng.randint(40, 140)
            d2.line([(x, y), (x + rng.randint(2, 7), y)], fill=rng.choice([W0, W3, W4]))
        # deck edge shadow
        d2.line(deck + [deck[0]], fill=INK, width=2)
        d2.line([(p[0], p[1] + 2) for p in deck], fill=W0, width=1)
    deck_layer = masked_layer((W, H), outer, paint_deck)
    im.alpha_composite(deck_layer)

    # broken hold: jagged dark hole with exposed ribs
    hole = [(118, 66), (142, 56), (172, 62), (198, 56), (224, 70), (242, 86), (236, 108),
            (212, 120), (184, 114), (158, 124), (132, 114), (112, 96), (106, 78)]
    d.polygon(hole, fill=(13, 11, 13))
    d.line(hole + [hole[0]], fill=INK, width=2)
    # bilge shadow & lower hold planks
    d.polygon(scale_poly(hole, (175, 90), 0.82), fill=(22, 15, 15))
    for i in range(5):
        y = 82 + i * 8
        d.line([(128 + i * 4, y), (222 - i * 2, y - 2)], fill=(34, 23, 19))
    # exposed ribs curving across hole
    for i in range(7):
        x_top = 128 + i * 16
        x_bot = 122 + i * 17
        pts = []
        for t in range(13):
            u = t / 12.0
            x = x_top + (x_bot - x_top) * u + math.sin(u * math.pi) * (-6 if i < 4 else 6)
            y = 58 + u * 58
            pts.append((x, y))
        d.line(pts, fill=W0, width=5)
        d.line([(px - 1, py) for px, py in pts], fill=BONE1, width=2)
        d.line([(px - 2, py + 1) for px, py in pts], fill=BONE2, width=1)
    # crossbeam
    d.line([(122, 94), (238, 90)], fill=W0, width=5)
    d.line([(122, 93), (238, 89)], fill=W3, width=2)
    # splintered edge boards
    for _ in range(26):
        side = rng.choice(hole)
        ang = rng.uniform(-1.2, 1.2)
        ln = rng.randint(3, 9)
        x2 = side[0] + math.cos(ang) * ln; y2 = side[1] + math.sin(ang) * ln * 0.6
        pts = [side, (side[0] + (x2 - side[0]) * 0.5, side[1] - 1 + rng.uniform(-1, 1)), (x2, y2)]
        d.line(pts, fill=rng.choice([W4, W3, W5]), width=1)

    # stern cabin (left) with warm lit windows
    cabin_roof = [(20, 62), (38, 42), (78, 38), (96, 52), (100, 76), (78, 90), (34, 88)]
    d.polygon(cabin_roof, fill=W1)
    d.polygon([(26, 60), (42, 45), (76, 42), (90, 54), (62, 66), (32, 70)], fill=W3)
    for i in range(4):
        y = 48 + i * 7
        d.line([(36, y + 12), (84, y + 4)], fill=[W2, W4, W2, W0][i], width=2)
    d.line([(20, 62), (38, 42), (78, 38), (96, 52)], fill=W5, width=2)
    d.line([(20, 62), (34, 88), (78, 90), (100, 76)], fill=W0, width=2)
    # cabin wall front
    d.polygon([(34, 88), (44, 92), (54, 88), (54, 108), (34, 106)], fill=W2)
    d.line([(34, 106), (54, 108)], fill=W0, width=2)
    # windows glowing
    for wx, wy, ww, wh in [(46, 66, 14, 12), (70, 58, 10, 10)]:
        d.rectangle([wx - 2, wy - 2, wx + ww + 2, wy + wh + 2], fill=INK)
        d.rectangle([wx, wy, wx + ww, wy + wh], fill=EMBER1)
        d.rectangle([wx + 2, wy + 2, wx + ww - 2, wy + wh - 2], fill=EMBER3)
        d.rectangle([wx + 3, wy + 3, wx + ww - 5, wy + wh - 5], fill=EMBER4)
        d.line([(wx + ww // 2, wy), (wx + ww // 2, wy + wh)], fill=INK)
        d.line([(wx, wy + wh // 2), (wx + ww, wy + wh // 2)], fill=INK)
    # lantern by the door
    d.line([(60, 52), (60, 66)], fill=W0)
    d.rectangle([56, 66, 64, 76], fill=INK)
    d.rectangle([58, 68, 62, 74], fill=EMBER4)
    d.point((59, 69), fill=EMBER5)

    # bow (right) broken railing & bowsprit
    bow_rail = [(234, 38), (266, 46), (296, 62), (310, 82)]
    for i in range(5):
        u = i / 4.0
        x = 232 + (308 - 232) * u
        y = 38 + (82 - 38) * u + math.sin(u * math.pi) * -10
        d.line([(x, y + 12), (x, y - 8)], fill=W0, width=4)
        d.line([(x, y + 10), (x - 1, y - 8)], fill=W4, width=1)
    d.line([(232, 40), (252, 30), (280, 38), (304, 56), (314, 78)], fill=W0, width=4)
    d.line([(232, 39), (252, 29), (280, 37), (304, 55)], fill=W5, width=2)
    # bowsprit broken
    d.line([(292, 70), (316, 42)], fill=W0, width=5)
    d.line([(292, 69), (316, 41)], fill=W4, width=2)
    d.line([(308, 52), (318, 50)], fill=W3, width=2)

    # broken mast + tattered sail
    mast_pts = [(118, 116), (100, 20)]
    d.line(mast_pts, fill=W0, width=8)
    d.line([(115, 116), (97, 20)], fill=W3, width=4)
    d.line([(112, 116), (94, 22)], fill=W5, width=1)
    # mast split top
    d.line([(100, 20), (92, 6)], fill=W0, width=4)
    d.line([(100, 22), (108, 8)], fill=W2, width=3)
    d.point((91, 5), fill=W1); d.point((109, 7), fill=W4)
    # sail: draped ragged cloth from mast to right
    sail = [(100, 24), (124, 20), (168, 28), (204, 46), (228, 68), (214, 82), (188, 76),
            (176, 94), (160, 86), (146, 98), (132, 86), (118, 80), (108, 66), (102, 46)]
    d.polygon(sail, fill=CANVAS2)
    # cloth folds & shading
    d.polygon([(104, 28), (126, 24), (162, 32), (128, 44), (112, 60), (106, 44)], fill=CANVAS3)
    d.polygon([(130, 52), (176, 40), (206, 54), (188, 72), (160, 80), (142, 88), (128, 72)], fill=CANVAS1)
    d.line([(106, 28), (128, 40), (118, 62), (132, 84)], fill=CANVAS0, width=2)
    d.line([(140, 30), (166, 46), (150, 76)], fill=CANVAS0, width=2)
    d.line([(172, 40), (196, 52), (184, 72)], fill=CANVAS0, width=2)
    d.line([(100, 24), (124, 20), (168, 28), (204, 46), (228, 68)], fill=CANVAS4, width=1)
    # holes / tears in sail
    for x, y, rr in [(136, 52, 5), (180, 62, 4), (118, 56, 3), (158, 36, 3)]:
        d.ellipse([x - rr, y - rr * 0.8, x + rr, y + rr * 0.8], fill=(18, 14, 16))
        d.arc([x - rr, y - rr * 0.8, x + rr, y + rr * 0.8], 180, 320, fill=CANVAS1)
    # tattered edge strips
    for x, y, ln in [(176, 94, 8), (146, 98, 7), (214, 82, 9), (108, 66, 6)]:
        d.line([(x, y), (x + rng.randint(-2, 2), y + ln)], fill=CANVAS2)
    # rope rigging
    for p0, p1 in [((98, 22), (50, 56)), ((98, 24), (154, 36)), ((118, 100), (62, 76)), ((102, 26), (240, 40))]:
        pts = []
        for t in range(16):
            u = t / 15.0
            x = p0[0] + (p1[0] - p0[0]) * u
            y = p0[1] + (p1[1] - p0[1]) * u + math.sin(u * math.pi) * 6
            pts.append((x, y))
        d.line(pts, fill=ROPE1, width=2)
        d.line(pts, fill=ROPE2 if rng.random() < 0.5 else ROPE1, width=1)

    # deck clutter: rope coil, barrel, crate, loose plank
    d.ellipse([58, 106, 78, 120], outline=INK, width=4)
    d.ellipse([60, 107, 76, 119], outline=ROPE2, width=2)
    d.ellipse([64, 110, 72, 116], outline=ROPE1, width=1)
    d.rectangle([250, 86, 266, 104], fill=W1, outline=INK)
    d.rectangle([252, 88, 264, 102], fill=W3)
    d.line([(252, 95), (264, 95)], fill=W0, width=2)
    d.line([(258, 88), (258, 102)], fill=W4, width=1)
    d.line([(236, 114), (268, 106)], fill=W4, width=4)
    d.line([(236, 116), (268, 108)], fill=W0, width=2)

    # final ink outline emphasis on top silhouette
    d.line([(18, 70), (44, 50), (88, 34), (146, 26), (208, 28), (260, 42), (296, 62)], fill=INK, width=1)
    return im


def lighthouse_refined() -> Image.Image:
    W, H = 96, 144
    im, d = new(W, H)
    cx = 48
    # base rock plinth
    d.polygon([(18, 140), (22, 126), (34, 120), (62, 120), (76, 126), (80, 140)], fill=STONE1)
    d.polygon([(24, 126), (36, 121), (60, 121), (74, 126), (66, 132), (34, 132)], fill=STONE3)
    d.line([(26, 127), (36, 123), (60, 123), (72, 127)], fill=STONE4)
    for x, y in [(22, 136), (78, 136), (30, 138), (68, 138), (48, 139)]:
        d.point((x, y), fill=STONE0)
    # tower body (tapered)
    d.polygon([(30, 126), (36, 42), (60, 42), (66, 126)], fill=STONE1)
    # lit side (left) and shade (right)
    d.polygon([(32, 124), (37, 44), (46, 44), (44, 124)], fill=STONE3)
    d.line([(37, 44), (32, 122)], fill=STONE4)
    d.polygon([(54, 44), (60, 42), (66, 126), (58, 126)], fill=STONE0)
    # masonry bands & block joints
    for i, y in enumerate(range(50, 122, 12)):
        half_w = int(15 + (y - 42) * (18 - 15) / 84)
        d.line([(cx - half_w, y), (cx + half_w, y)], fill=STONE0, width=2)
        d.line([(cx - half_w, y - 1), (cx + half_w, y - 1)], fill=STONE2, width=1)
        for x in range(cx - half_w + 4 + (i % 2) * 5, cx + half_w - 2, 10):
            d.line([(x, y - 8), (x, y - 2)], fill=STONE0)
        # random blocks lighter
        for _ in range(3):
            bx = cx - half_w + 4 + random.Random(i * 31 + _).randint(0, max(1, half_w * 2 - 12))
            by = y - random.Random(i * 17 + _).randint(6, 10)
            d.rectangle([bx, by, bx + 6, by + 4], fill=STONE2)
    # ridge highlight & cracks
    d.line([(37, 46), (36, 92)], fill=STONE5, width=1)
    for x0, y0, x1, y1 in [(40, 60, 44, 72), (50, 88, 54, 102), (42, 104, 40, 116), (55, 54, 57, 66)]:
        d.line([(x0, y0), (x1, y1)], fill=STONE0)
        d.line([(x0 + 1, y0), (x1 + 1, y1)], fill=STONE2)
    # door with warm light edge
    d.rounded_rectangle([38, 104, 58, 128], radius=5, fill=W1)
    d.arc([38, 104, 58, 128], 180, 360, fill=W3, width=2)
    d.rectangle([42, 113, 54, 127], fill=W2)
    d.rectangle([43, 114, 53, 126], fill=EMBER1)
    d.rectangle([45, 116, 51, 124], fill=EMBER3)
    d.rectangle([46, 117, 50, 122], fill=EMBER4)
    d.line([(48, 114), (48, 126)], fill=INK)
    d.rectangle([36, 127, 60, 130], fill=STONE2)
    d.line([(37, 127), (59, 127)], fill=STONE4)
    # windows
    for wx, wy, w, h in [(43, 70, 10, 14), (44, 92, 8, 10)]:
        d.rounded_rectangle([wx - 2, wy - 2, wx + w + 2, wy + h + 2], radius=3, fill=INK)
        d.rounded_rectangle([wx, wy, wx + w, wy + h], radius=2, fill=EMBER1)
        d.rectangle([wx + 2, wy + 2, wx + w - 2, wy + h - 2], fill=EMBER3)
        d.rectangle([wx + 3, wy + 3, wx + w - 4, wy + h - 4], fill=EMBER5)
        d.line([(wx + w // 2, wy), (wx + w // 2, wy + h)], fill=INK)
        d.line([(wx, wy + h // 2), (wx + w, wy + h // 2)], fill=INK)
    # gallery platform at top
    d.polygon([(26, 42), (30, 36), (66, 36), (70, 42)], fill=STONE2)
    d.rectangle([24, 42, 72, 47], fill=STONE1)
    d.line([(25, 42), (71, 42)], fill=STONE4)
    d.line([(26, 46), (70, 46)], fill=STONE0)
    # railing posts
    for x in (26, 35, 45, 56, 65, 70):
        d.line([(x, 34), (x, 42)], fill=INK)
        d.line([(x, 34), (x, 41)], fill=STONE3)
    d.line([(26, 34), (70, 34)], fill=INK)
    d.line([(26, 33), (70, 33)], fill=STONE4)
    # lantern room (glass) with bright core
    d.rectangle([34, 16, 62, 34], fill=INK)
    d.rectangle([36, 18, 60, 32], fill=GLASS_C)
    d.rectangle([38, 20, 58, 32], fill=EMBER1)
    d.rectangle([40, 22, 56, 32], fill=EMBER2)
    d.rectangle([43, 24, 53, 32], fill=EMBER3)
    d.rectangle([46, 25, 50, 31], fill=EMBER5)
    # glass panes & mullions
    for x in (40, 48, 56):
        d.line([(x, 18), (x, 32)], fill=GLASS_C)
    d.line([(36, 25), (60, 25)], fill=GLASS_C)
    d.line([(37, 19), (41, 19)], fill=GLASS_H)
    # roof cap
    d.polygon([(30, 16), (48, 4), (66, 16)], fill=W1)
    d.polygon([(33, 15), (48, 6), (56, 11)], fill=W3)
    d.line([(30, 16), (66, 16)], fill=INK)
    d.line([(33, 14), (48, 5)], fill=W4)
    d.line([(48, 4), (48, 0)], fill=INK)
    d.point((48, 0), fill=W5)
    # tiny weather vane
    d.line([(48, 2), (54, 1)], fill=ROPE1)
    # base moss/ash & rust streaks
    for _ in range(26):
        x = random.Random(_ + 9).randint(28, 68); y = random.Random(_ + 13).randint(112, 130)
        d.point((x, y), fill=random.Random(_ + 2).choice([STONE0, STONE2, (72, 54, 38)]))
    # warm streaks under windows
    d.line([(45, 85), (44, 94)], fill=(118, 62, 32))
    d.line([(44, 122), (42, 129)], fill=EMBER1)
    return im


def keeper_hut_refined() -> Image.Image:
    W, H = 112, 88
    im, d = new(W, H)
    rng = random.Random(41)
    # stone foundation
    d.rectangle([8, 70, 104, 84], fill=STONE1)
    d.rectangle([12, 72, 100, 80], fill=STONE2)
    for x in range(14, 100, 10):
        d.line([(x, 72), (x, 80)], fill=STONE0)
    d.line([(10, 82), (102, 82)], fill=INK, width=2)
    # walls
    d.polygon([(14, 44), (92, 44), (98, 76), (10, 76)], fill=STONE2)
    d.polygon([(16, 48), (38, 48), (36, 74), (14, 74)], fill=STONE3)
    d.polygon([(66, 48), (92, 48), (96, 74), (68, 74)], fill=STONE1)
    # stone block joints
    for y in range(52, 76, 8):
        d.line([(12, y), (96, y)], fill=STONE0)
        for x in range(16 + (y // 8 % 2) * 6, 94, 14):
            d.line([(x, y - 7), (x, y)], fill=STONE0)
        for _ in range(4):
            bx = rng.randint(14, 86); by = y - rng.randint(3, 6)
            d.rectangle([bx, by, bx + 5, by + 3], fill=rng.choice([STONE2, STONE3, STONE4]))
    # patches & cracks
    for x0, y0, x1, y1 in [(24, 56, 28, 64), (74, 62, 78, 70), (58, 54, 60, 60)]:
        d.line([(x0, y0), (x1, y1)], fill=STONE0)
    # roof (crooked, layered shingles)
    roof_poly = [(2, 46), (18, 20), (44, 8), (72, 10), (98, 24), (110, 46), (92, 50), (10, 50)]
    d.polygon(roof_poly, fill=W1)
    roof_hi = [(8, 44), (22, 23), (45, 12), (70, 14), (94, 27), (102, 43), (66, 36), (30, 36)]
    d.polygon(roof_hi, fill=W3)
    d.polygon([(44, 10), (70, 14), (94, 27), (100, 40), (62, 30), (42, 22)], fill=W2)
    # shingle rows
    for i, y in enumerate(range(22, 47, 6)):
        d.line([(14 + i * 3, y + 5), (102 - i * 2, y - 1)], fill=W0, width=2)
        d.line([(16 + i * 3, y + 3), (98 - i * 2, y - 3)], fill=W4 if i % 2 == 0 else W3, width=1)
    for x in range(18, 98, 9):
        d.line([(x, 24 + (x % 5)), (x + 2, 46)], fill=W0)
    d.line([(2, 46), (18, 20), (44, 8), (72, 10), (98, 24), (110, 46)], fill=INK, width=2)
    d.line([(18, 20), (44, 8), (72, 10)], fill=W5)
    d.line([(10, 46), (102, 44)], fill=W5)
    d.polygon([(2, 46), (10, 50), (92, 50), (110, 46), (102, 42), (10, 42)], fill=W0)
    d.line([(10, 44), (102, 42)], fill=W4)
    # crooked chimney
    d.polygon([(76, 6), (88, 4), (90, 24), (78, 24)], fill=STONE1)
    d.rectangle([75, 3, 89, 8], fill=STONE3)
    d.line([(76, 6), (78, 24)], fill=STONE4)
    d.line([(77, 8), (79, 22)], fill=STONE0)
    # door
    d.rounded_rectangle([44, 54, 62, 78], radius=5, fill=W1)
    d.rectangle([47, 58, 59, 77], fill=W2)
    d.rectangle([48, 59, 58, 76], fill=W3)
    d.line([(48, 59), (58, 59)], fill=W5)
    for y in (64, 70, 75):
        d.line([(48, y), (58, y)], fill=W1)
    d.point((55, 68), fill=ROPE3)
    d.rectangle([42, 78, 64, 81], fill=STONE3)
    # warm windows
    for wx, wy, ww, wh in [(20, 55, 13, 12), (74, 56, 11, 11)]:
        d.rectangle([wx - 2, wy - 2, wx + ww + 2, wy + wh + 2], fill=INK)
        d.rectangle([wx, wy, wx + ww, wy + wh], fill=EMBER1)
        d.rectangle([wx + 2, wy + 2, wx + ww - 2, wy + wh - 2], fill=EMBER3)
        d.rectangle([wx + 3, wy + 3, wx + ww - 4, wy + wh - 4], fill=EMBER5)
        d.line([(wx + ww // 2, wy), (wx + ww // 2, wy + wh)], fill=INK)
        d.line([(wx, wy + wh // 2), (wx + ww, wy + wh // 2)], fill=INK)
    # side barrels/crates
    d.rectangle([90, 60, 104, 80], fill=W1, outline=INK)
    d.rectangle([92, 62, 102, 78], fill=W3)
    d.line([(92, 68), (102, 68)], fill=W0, width=2)
    d.line([(92, 74), (102, 74)], fill=W0, width=2)
    d.rectangle([4, 64, 14, 80], fill=W1, outline=INK)
    d.rectangle([5, 66, 13, 78], fill=W2)
    d.line([(5, 71), (13, 71)], fill=W4)
    # moss & ash at wall foot
    for _ in range(22):
        x = rng.randint(12, 98); y = rng.randint(74, 82)
        d.point((x, y), fill=rng.choice([(62, 82, 58), STONE0, STONE3]))
    return im


def cave_mouth_refined() -> Image.Image:
    W, H = 140, 104
    im, d = new(W, H)
    rng = random.Random(57)
    # outer basalt rock arch
    d.polygon([(2, 100), (0, 62), (12, 36), (34, 16), (66, 6), (94, 10), (120, 26), (136, 54), (140, 100)], fill=STONE1)
    d.polygon([(8, 98), (8, 64), (18, 40), (38, 22), (66, 12), (92, 16), (114, 32), (130, 58), (132, 98)], fill=STONE2)
    # inner wall ring
    d.polygon([(24, 99), (22, 66), (30, 46), (48, 30), (68, 24), (88, 28), (108, 44), (118, 68), (118, 99)], fill=STONE3)
    # cave opening deep (world gap x370..410 => sprite x50..90)
    d.polygon([(50, 100), (50, 70), (54, 54), (60, 46), (70, 42), (78, 44), (86, 52), (90, 68), (90, 100)], fill=(15, 14, 18))
    d.polygon([(54, 100), (54, 72), (60, 56), (70, 50), (80, 56), (86, 70), (86, 100)], fill=(9, 9, 12))
    # rock facets & highlights
    facets = [
        ([(2, 62), (12, 36), (34, 16), (38, 22), (18, 40), (8, 64)], STONE3),
        ([(0, 62), (4, 90), (12, 96), (8, 64)], STONE3),
        ([(120, 26), (136, 54), (140, 100), (130, 100), (132, 58), (114, 32)], STONE0),
        ([(34, 16), (66, 6), (72, 12), (40, 22)], STONE4),
        ([(94, 10), (120, 26), (114, 32), (88, 18)], STONE3),
        ([(24, 60), (20, 99), (28, 99), (32, 68), (40, 52)], STONE2),
        ([(116, 68), (120, 99), (112, 99), (110, 72)], STONE0),
    ]
    for poly, col in facets:
        d.polygon(poly, fill=col)
    d.line([(2, 62), (12, 36), (34, 16), (66, 6), (94, 10), (120, 26), (136, 54)], fill=STONE4, width=2)
    d.line([(34, 16), (66, 6), (94, 10)], fill=STONE5)
    # strata cracks
    for _ in range(22):
        x = rng.randint(4, 134); y = rng.randint(14, 96)
        if 48 <= x <= 92 and 40 <= y <= 98:
            continue
        ln = rng.randint(4, 12)
        d.line([(x, y), (x + rng.randint(-4, 4), y + ln)], fill=STONE0)
        d.point((x + 1, y + 1), fill=STONE3)
    # stalactites at top rim
    for x, ln in [(40, 12), (50, 8), (60, 15), (74, 10), (86, 13), (96, 7)]:
        d.polygon([(x - 3, 38 if x < 60 else 42), (x + 3, 38 if x < 60 else 42), (x, 38 + ln)], fill=STONE2)
        d.line([(x - 2, 40), (x, 36 + ln)], fill=STONE3)
    # cyan crystals inside & on rock
    for cx, cy, sc in [(60, 78, 0.62), (80, 72, 0.56), (70, 88, 0.5), (28, 52, 0.7), (108, 56, 0.6)]:
        cw = int(5 * sc) + 2
        d.polygon([(cx, cy - 12 * sc), (cx + cw, cy), (cx + cw - 1, cy + 7 * sc), (cx - cw + 1, cy + 7 * sc), (cx - cw, cy)], fill=GLASS_C)
        d.polygon([(cx, cy - 10 * sc), (cx + cw - 2, cy), (cx, cy + 4 * sc)], fill=GLASS_L)
        d.line([(cx, cy - 9 * sc), (cx, cy + 4 * sc)], fill=GLASS_H)
        d.point((cx + 1, cy - 4 * sc), fill=(232, 250, 240))
    # ancient carved runes on arch
    for rx, ry in [(24, 46), (118, 46), (66, 14)]:
        d.line([(rx, ry), (rx, ry + 9)], fill=EMBER1)
        d.line([(rx - 3, ry + 3), (rx + 3, ry + 4)], fill=EMBER2)
        d.point((rx, ry + 1), fill=EMBER3)
        d.point((rx + 1, ry + 6), fill=EMBER1)
    # wet glints & barnacles
    for _ in range(30):
        x = rng.randint(6, 132); y = rng.randint(30, 96)
        if 34 <= x <= 106 and 46 <= y <= 96:
            continue
        d.point((x, y), fill=rng.choice([BONE1, BONE2, STONE5, GLASS_L]))
    # base sand/ash mound with bones & shells
    d.polygon([(0, 100), (6, 94), (26, 92), (46, 96), (74, 94), (104, 95), (128, 93), (140, 100)], fill=ASH_RAMP[2])
    d.polygon([(10, 98), (30, 95), (54, 98), (78, 96), (110, 98), (128, 96), (140, 100), (0, 100)], fill=ASH_RAMP[3])
    for x, y, col in [(16, 97, ASH_RAMP[4]), (38, 96, BONE2), (58, 98, ASH_RAMP[4]), (92, 97, BONE1), (118, 96, ASH_RAMP[4])]:
        d.point((x, y), fill=col)
    # dry salt bush bits
    for x0, x1 in [(12, 20), (122, 114)]:
        d.line([(x0, 96), (x1, 88)], fill=ROPE0)
        d.point((x1, 87), fill=BONE2)
    return im


# ===========================================================================
# scene helpers
# ===========================================================================

def value_field(w, h, seed, gw=40, gh=24, contrast=1.6):
    rng = random.Random(seed)
    n1 = noise_array(w, h, rng, gw, gh, Image.BICUBIC)
    n2 = noise_array(w, h, rng, max(8, gw * 2), max(8, gh * 2), Image.NEAREST)
    n3 = noise_array(w, h, rng, w, h, Image.NEAREST) * 0.18
    v = (n1 * 0.50 + n2 * 0.32 + n3) * contrast
    # subtle 2x2 ordered dither to break banding into pixel clusters
    yy, xx = np.mgrid[0:h, 0:w]
    v += (((xx + yy * 2) % 4) / 4.0 - 0.375) * 0.06
    return np.clip(v, 0, 0.999)


def ramp_image(w, h, ramps):
    """ramps: list of (mask_array 0..1, color ramp list). Higher priority later."""
    v = value_field(w, h, seed=1)
    out = np.zeros((h, w, 3), dtype=np.uint8)
    assigned = np.zeros((h, w), dtype=bool)
    base_gw = max(40, w // 12)
    base_gh = max(24, h // 12)
    for mask, ramp, seed in ramps:
        dither_edge = value_field(w, h, seed=seed + 100, gw=max(40, w // 2), gh=max(24, h // 2), contrast=1.0)
        mask = (mask + (dither_edge - 0.5) * 0.45) > 0.5
        vv = np.clip(value_field(w, h, seed=seed, gw=base_gw, gh=base_gh) * 0.85 + (mask.astype(np.float32) - 0.5) * 0.24, 0, 0.999)
        done = np.zeros((h, w), dtype=bool)
        for idx in range(len(ramp)):
            lo = idx / len(ramp)
            hi = (idx + 1) / len(ramp)
            sel = mask & (vv >= lo) & (vv < hi) & (~done)
            out[sel] = ramp[idx]
            done |= sel
    return Image.fromarray(out, "RGB").convert("RGBA")


def add_glow(arr, cx, cy, radius, color, strength=1.0, power=1.6):
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / radius
    g = np.clip(1.0 - d, 0, 1) ** power * strength
    for i in range(3):
        arr[:, :, i] = np.clip(arr[:, :, i] + g * color[i], 0, 255)


def add_cone(arr, origin, direction_deg, half_angle_deg, length, color, strength=0.6):
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dx = xx - origin[0]; dy = yy - origin[1]
    dist = np.sqrt(dx * dx + dy * dy) + 1e-5
    ang = np.degrees(np.arctan2(dy, dx))
    da = np.abs((ang - direction_deg + 180) % 360 - 180)
    mask = np.clip(1.0 - da / half_angle_deg, 0, 1) * np.clip(1.0 - dist / length, 0, 1) ** 1.3
    mask *= (dist < length)
    for i in range(3):
        arr[:, :, i] = np.clip(arr[:, :, i] + mask * color[i] * strength, 0, 255)


def add_vignette(arr, strength=0.5, power=2.2):
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = (xx - w / 2) / (w / 2)
    ny = (yy - h / 2) / (h / 2)
    r = np.sqrt(nx * nx + ny * ny) / 1.414
    v = 1.0 - np.clip(r ** power * strength, 0, 0.85)
    for i in range(3):
        arr[:, :, i] *= v


def paste_sprite(arr, sprite, x, y, alpha=1.0):
    """Composite RGBA sprite onto float RGB array; x,y = top-left."""
    h, w = arr.shape[:2]
    sw, sh = sprite.size
    for sy in range(sh):
        ty = y + sy
        if ty < 0 or ty >= h:
            continue
        for sx in range(sw):
            tx = x + sx
            if tx < 0 or tx >= w:
                continue
            r, g, b, a = sprite.getpixel((sx, sy))
            if a == 0:
                continue
            f = (a / 255.0) * alpha
            arr[ty, tx, 0] = arr[ty, tx, 0] * (1 - f) + r * f
            arr[ty, tx, 1] = arr[ty, tx, 1] * (1 - f) + g * f
            arr[ty, tx, 2] = arr[ty, tx, 2] * (1 - f) + b * f


def paste_sprite_img(base_img, sprite, x, y):
    base_img.alpha_composite(sprite, (x, y))


def soft_shadow(arr, cx, cy, rx, ry, strength=0.55, soft=0.6):
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2
    m = np.clip(1.0 - d, 0, 1) ** soft * strength
    for i in range(3):
        arr[:, :, i] *= (1.0 - m)


def load_prop(name):
    return Image.open(os.path.join(os.path.dirname(HERE), "coast_details", "props", name + ".png")).convert("RGBA")


def tint_sprite(im, tint):
    r, g, b, a = im.split()
    r = r.point(lambda v: int(min(255, v * tint[0])))
    g = g.point(lambda v: int(min(255, v * tint[1])))
    b = b.point(lambda v: int(min(255, v * tint[2])))
    return Image.merge("RGBA", (r, g, b, a))


def draw_particles(img, pts):
    d = ImageDraw.Draw(img, "RGBA")
    for x, y, col, rr in pts:
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=col)


def fog_blobs(img, rng, n, color, alpha_range, y_min, y_max):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer, "RGBA")
    w, h = img.size
    for _ in range(n):
        cx = rng.uniform(0, w); cy = rng.uniform(y_min, y_max)
        rx = rng.uniform(40, 110); ry = rng.uniform(10, 26)
        a = rng.randint(*alpha_range)
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=color + (a,))
    layer = layer.filter(ImageFilter.GaussianBlur(8))
    img.alpha_composite(layer)


# ===========================================================================
# after-mockup: wreck bay
# ===========================================================================

def make_wreck_scene() -> Image.Image:
    W, H = 480, 270
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    rng = random.Random(120)

    # region masks (dither-friendly thresholds)
    shelf = np.clip((72 + np.sin(xx * 0.035) * 9 + np.sin(yy * 0.12) * 4 - yy) / 22.0 + 0.5, 0, 1)
    ash = np.clip(1.0 - np.abs(yy - 78 - np.sin(xx * 0.03) * 12) / 34.0, 0, 1)
    waterline = 230 + np.sin(xx * 0.045) * 8 + np.sin(xx * 0.11 + 1.3) * 3
    water = np.clip((yy - waterline) / 6.0 + 0.5, 0, 1)
    wet = np.clip((yy - (waterline - 22)) / 22.0, 0, 1)
    puddle1 = np.clip(1.0 - (((xx - 86) / 52.0) ** 2 + ((yy - 214) / 13.0) ** 2), 0, 1) * 3.0
    puddle2 = np.clip(1.0 - (((xx - 392) / 64.0) ** 2 + ((yy - 206) / 15.0) ** 2), 0, 1) * 3.0
    water = np.clip(np.maximum(water, np.maximum(np.clip(puddle1, 0, 1), np.clip(puddle2, 0, 1))), 0, 1)

    base = ramp_image(W, H, [
        (np.ones((H, W)), SAND_RAMP, 11),
        (ash * 0.9, ASH_RAMP, 12),
        (shelf, BASALT_RAMP, 13),
        (wet * 0.95, [(31, 32, 33), (42, 42, 39), (56, 52, 46), (71, 63, 53), (87, 76, 62)], 15),
        (water, [(14, 40, 48), (20, 54, 62), (28, 70, 78), (39, 90, 96), (56, 116, 116), (86, 148, 140)], 14),
    ])
    arr = np.asarray(base.convert("RGB"), dtype=np.float32).copy()

    # ------------------------------------------------------------------ ground hand details
    img = Image.fromarray(np.uint8(arr), "RGB").convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")
    # basalt shelf cracks & rubble at top
    for _ in range(10):
        x = rng.randint(0, W); y = rng.randint(4, 56)
        pts = [(x, y)]
        for _i in range(rng.randint(2, 4)):
            x += rng.randint(-22, 22); y += rng.randint(-6, 8)
            pts.append((x, y))
        d.line(pts, fill=(20, 18, 26), width=1)
        d.line([(px + 1, py + 1) for px, py in pts[:2]], fill=(70, 65, 82))
    for _ in range(16):
        x = rng.randint(8, W - 8); y = rng.randint(60, 90)
        rr = rng.randint(1, 3)
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=rng.choice([(45, 40, 52), (62, 56, 70), ASH_RAMP[1]]))
    # wet sand ripples and tide streaks
    for i in range(7):
        y0 = 118 + i * 15
        pts = []
        for x in range(-10, W + 10, 12):
            pts.append((x, y0 + math.sin(x * 0.028 + i * 0.9) * 5 + rng.uniform(-1, 1)))
        col = rng.choice([(99, 80, 61, 110), (44, 35, 30, 130), (120, 98, 74, 80)])
        d.line(pts, fill=col, width=1)
    # wet sheen around waterline
    for _ in range(40):
        x = rng.randint(0, W); y = rng.randint(214, 236)
        d.line([(x, y), (x + rng.randint(4, 14), y)], fill=(96, 90, 76, 80))
    # foam edge along waterline
    for x in range(W):
        wy = int(230 + math.sin(x * 0.045) * 8 + math.sin(x * 0.11 + 1.3) * 3)
        if rng.random() < 0.72:
            col = rng.choice([(180, 206, 196, 210), (204, 224, 210, 190), (138, 166, 162, 200)])
            d.point((x, wy + rng.randint(-1, 1)), fill=col)
        if rng.random() < 0.22:
            d.point((x, wy + rng.randint(2, 5)), fill=(118, 154, 152, 170))
    # puddles ripples & reflections
    for cx, cy, rx, ry in [(86, 214, 40, 8), (392, 206, 52, 10)]:
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], outline=(152, 190, 184, 90), width=1)
        d.line([(cx - rx * 0.55, cy - 1), (cx + rx * 0.15, cy - 1)], fill=(178, 212, 204, 120), width=1)
    # seaweed clumps & shells
    for cx, cy, col in [(60, 234, (32, 58, 38)), (112, 244, (40, 70, 44)), (410, 226, (34, 60, 40)),
                        (348, 248, (46, 78, 48)), (430, 186, (38, 64, 42)), (22, 196, (36, 60, 40))]:
        for _ in range(rng.randint(4, 8)):
            x0 = cx + rng.randint(-14, 14); y0 = cy + rng.randint(-4, 4)
            pts = [(x0, y0), (x0 + rng.randint(-6, 6), y0 + rng.randint(2, 5)), (x0 + rng.randint(-10, 10), y0 + rng.randint(5, 9))]
            d.line(pts, fill=col, width=2)
            d.point((pts[1][0], pts[1][1] - 1), fill=(74, 106, 66))
    for _ in range(22):
        x = rng.randint(30, 450); y = rng.randint(168, 230)
        d.point((x, y), fill=rng.choice([(206, 190, 164), (170, 152, 132), (120, 104, 88)]))
    # pebbles
    for _ in range(55):
        x = rng.randint(6, 474); y = rng.randint(96, 236)
        rr = rng.randint(1, 3)
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=rng.choice([(44, 37, 34), (64, 53, 46), (86, 70, 58)]))
        d.point((x - rr + 1, y - rr + 1), fill=(102, 86, 70))

    base_img = img
    arr = np.asarray(base_img.convert("RGB"), dtype=np.float32).copy()

    # ------------------------------------------------------------------ ship + props shadow + sprites
    ship = shipwreck_refined()
    ship.save(os.path.join(OUT, "shipwreck_refined.png"))
    ship_x = int(240 - ship.width / 2)
    ship_y = int(198 - ship.height)
    soft_shadow(arr, 248, 198, 178, 42, strength=0.55, soft=0.8)
    soft_shadow(arr, 236, 194, 140, 26, strength=0.35, soft=0.8)
    paste_sprite(arr, ship, ship_x, ship_y)
    base_img = Image.fromarray(np.uint8(np.clip(arr, 0, 255)), "RGB").convert("RGBA")

    # foreground debris (small refined props)
    d = ImageDraw.Draw(base_img, "RGBA")
    # anchor lying left
    ax, ay = 66, 180
    d.ellipse([ax + 10, ay - 8, ax + 26, ay + 8], outline=(34, 30, 28), width=4)
    d.ellipse([ax + 12, ay - 6, ax + 24, ay + 6], outline=(78, 70, 62), width=2)
    d.line([(ax + 18, ay - 22), (ax + 18, ay + 26)], fill=(28, 24, 22), width=5)
    d.line([(ax + 17, ay - 22), (ax + 17, ay + 25)], fill=(96, 86, 76), width=2)
    d.line([(ax - 2, ay + 14), (ax + 18, ay + 28), (ax + 40, ay + 14)], fill=(28, 24, 22), width=5)
    d.line([(ax, ay + 13), (ax + 18, ay + 25), (ax + 38, ay + 13)], fill=(112, 100, 86), width=2)
    d.line([(ax + 2, ay - 18), (ax + 34, ay - 18)], fill=(86, 78, 68), width=3)
    # barrel near bow
    bx, by = 400, 180
    d.rectangle([bx, by, bx + 22, by + 26], fill=(40, 28, 20), outline=INK, width=2)
    d.rectangle([bx + 2, by + 2, bx + 20, by + 24], fill=(78, 54, 36))
    d.rectangle([bx + 4, by + 3, bx + 10, by + 23], fill=(106, 76, 48))
    d.line([(bx, by + 7), (bx + 22, by + 7)], fill=(30, 22, 18), width=2)
    d.line([(bx, by + 19), (bx + 22, by + 19)], fill=(30, 22, 18), width=2)
    d.line([(bx + 2, by + 8), (bx + 20, by + 8)], fill=(128, 96, 60), width=1)
    # broken crate right-bottom
    cx, cy = 306, 204
    d.polygon([(cx, cy), (cx + 30, cy - 6), (cx + 36, cy + 16), (cx + 4, cy + 24)], fill=(38, 28, 20))
    d.polygon([(cx + 2, cy + 2), (cx + 28, cy - 3), (cx + 32, cy + 14), (cx + 6, cy + 20)], fill=(76, 54, 36))
    d.line([(cx + 4, cy + 3), (cx + 28, cy - 1)], fill=(112, 82, 52), width=1)
    d.line([(cx + 2, cy + 6), (cx + 28, cy + 14)], fill=(44, 32, 22), width=2)
    # broken planks foreground left
    for x0, y0, x1, y1, col in [(24, 246, 76, 238, (42, 30, 22)), (30, 250, 82, 242, (86, 60, 40)),
                                (130, 252, 174, 248, (46, 32, 24)), (132, 255, 176, 251, (104, 74, 46))]:
        d.line([(x0, y0), (x1, y1)], fill=INK, width=4)
        d.line([(x0, y0 - 1), (x1, y1 - 1)], fill=col, width=2)
    # rope line near anchor to ship
    pts = [(88, 196), (110, 194), (150, 198), (186, 192)]
    d.line(pts, fill=ROPE0, width=3)
    d.line([(p[0], p[1] - 1) for p in pts], fill=ROPE2, width=1)

    # retained new decoration props, sparse
    for name, wx, wy, tint in [
        ("bone_waypost", 30, 152, (0.90, 0.84, 0.76)),
        ("dead_salt_bush", 52, 222, (0.86, 0.82, 0.74)),
        ("rib_bones", 430, 230, (0.90, 0.84, 0.74)),
        ("salt_patch", 124, 232, (0.80, 0.82, 0.80)),
    ]:
        sp = tint_sprite(load_prop(name), tint)
        base_img.alpha_composite(sp, (int(wx - sp.width / 2), int(wy - sp.height)))
    # foam strip along bottom waterline
    foam = tint_sprite(load_prop("foam_strip_a"), (0.92, 0.96, 0.94))
    for i in range(8):
        fx = i * 64 - 12
        base_img.alpha_composite(foam, (fx, 234))

    arr = np.asarray(base_img.convert("RGB"), dtype=np.float32).copy()
    # ------------------------------------------------------------------ lighting
    # moon/dusk cool ambient rim from top-right
    add_cone(arr, (470, 0), 150, 130, 360, (90, 128, 156), 0.14)
    # warm light from cabin windows/door + lantern
    add_glow(arr, ship_x + 62, ship_y + 82, 120, (255, 150, 70), 0.55, 1.8)
    add_glow(arr, ship_x + 62, ship_y + 74, 44, (255, 190, 110), 0.65, 1.5)
    add_glow(arr, ship_x + 60, ship_y + 72, 12, (255, 232, 170), 0.6, 1.2)
    add_glow(arr, ship_x + 202, ship_y + 54, 70, (255, 136, 62), 0.22, 2.0)
    # warm reflection on wet sand & water below ship
    add_glow(arr, 150, 228, 70, (255, 146, 70), 0.26, 2.2)
    add_glow(arr, 330, 224, 80, (255, 130, 60), 0.16, 2.2)
    # cyan/teal water sheen
    add_glow(arr, 70, 252, 120, (70, 150, 160), 0.22, 1.8)
    add_glow(arr, 420, 250, 120, (70, 150, 160), 0.20, 1.8)
    add_vignette(arr, 0.48, 2.2)
    img = Image.fromarray(np.uint8(np.clip(arr, 0, 255)), "RGB").convert("RGBA")
    fog_blobs(img, rng, 4, (188, 200, 190), (8, 16), 190, 258)

    # floating ember/ash particles
    pts = []
    for _ in range(26):
        x = rng.uniform(20, 460); y = rng.uniform(60, 240)
        if rng.random() < 0.45:
            pts.append((x, y, (250, 150 + rng.randint(0, 60), 70, rng.randint(140, 230)), rng.choice([1, 1, 2])))
        else:
            pts.append((x, y, (190, 196, 186, rng.randint(90, 150)), 1))
    draw_particles(img, pts)
    return img.convert("RGB")


# ===========================================================================
# after-mockup: lighthouse camp
# ===========================================================================

def make_lighthouse_scene() -> Image.Image:
    W, H = 480, 270
    rng = random.Random(240)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)

    # plateau basalt with ash patches; stone plaza around lighthouse/camp
    plaza = np.clip(1.0 - (((xx - 236) / 180.0) ** 2 + ((yy - 168) / 88.0) ** 2), 0, 1) * 2.4
    patrol = np.clip(1.0 - (((xx - 314) / 88.0) ** 2 + ((yy - 206) / 56.0) ** 2), 0, 1) * 2.2
    ash = np.clip(1.0 - (((xx - 120) / 110.0) ** 2 + ((yy - 90) / 60.0) ** 2), 0, 1) * 1.6
    water = np.clip((yy - (242 + np.sin(xx * 0.06) * 8)) / 7.0 + 0.5, 0, 1)
    base = ramp_image(W, H, [
        (np.ones((H, W)), BASALT_RAMP, 21),
        (np.clip(ash, 0, 2) * 0.8, ASH_RAMP, 22),
        (np.clip(np.maximum(plaza, patrol), 0, 2) * 0.8, [(58, 52, 50), (78, 70, 66), (100, 88, 78),
                                                          (124, 108, 92), (150, 132, 108), (178, 158, 130)], 23),
        (water, SEA_RAMP, 24),
    ])
    arr = np.asarray(base.convert("RGB"), dtype=np.float32).copy()
    img = Image.fromarray(np.uint8(arr), "RGB").convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")

    # coherent flagstone courtyard (staggered large slabs inside an organic oval)
    slab_palette = [(84, 74, 66), (98, 86, 74), (114, 100, 84), (130, 114, 94), (148, 130, 106), (166, 146, 118)]
    row = 0
    for sy in range(98, 244, 19):
        row += 1
        off = 17 if row % 2 else 0
        for sx in range(46 + off, 448, 37):
            cx_s = sx + 18; cy_s = sy + 9
            if ((cx_s - 236) / 186.0) ** 2 + ((cy_s - 166) / 92.0) ** 2 > 1.0:
                continue
            jx = rng.randint(-3, 3); jy = rng.randint(-2, 2)
            pts = [(sx + jx + 2, sy + jy), (sx + 34 + jx, sy - 1 + jy),
                   (sx + 35 + jx, sy + 16 + jy), (sx + 3 + jx, sy + 18 + jy)]
            shade = rng.choice(slab_palette)
            d.polygon(pts, fill=shade, outline=(34, 30, 32))
            d.line([pts[0], pts[1]], fill=(min(255, shade[0] + 34), min(255, shade[1] + 30), min(255, shade[2] + 24)), width=1)
            # cracks / wear on some slabs
            if rng.random() < 0.3:
                mx = sx + rng.randint(10, 26); my = sy + rng.randint(3, 12)
                d.line([(mx, my), (mx + rng.randint(-5, 5), my + rng.randint(3, 6))], fill=(46, 40, 38))
            if rng.random() < 0.2:
                d.point((sx + rng.randint(5, 28), sy + rng.randint(3, 14)), fill=(74, 84, 64))
    # moss / ash between slabs
    for _ in range(36):
        x = rng.randint(60, 420); y = rng.randint(100, 238)
        if ((x - 236) / 186.0) ** 2 + ((y - 166) / 92.0) ** 2 > 1.0:
            continue
        d.point((x, y), fill=rng.choice([(58, 70, 54), (90, 82, 68), (44, 38, 34)]))
    # stone doorstep before lighthouse
    for i, y in enumerate(range(154, 170, 5)):
        wdt = 26 - i * 3
        d.rectangle([240 - wdt, y, 240 + wdt, y + 4], fill=(120, 108, 96), outline=(42, 38, 40))
        d.line([(240 - wdt + 1, y), (240 + wdt - 1, y)], fill=(158, 140, 116))
    # cracks & pebbles on basalt
    for _ in range(12):
        x = rng.randint(0, W); y = rng.randint(0, 120)
        pts = [(x, y)]
        for _i in range(3):
            x += rng.randint(-18, 18); y += rng.randint(-8, 8); pts.append((x, y))
        d.line(pts, fill=(18, 16, 22), width=1)
        d.line([(px + 1, py + 1) for px, py in pts], fill=(66, 61, 78, 120))
    # shoreline wet edge at bottom
    for x in range(W):
        wy = int(242 + math.sin(x * 0.06) * 8)
        if rng.random() < 0.66:
            d.point((x, wy + rng.randint(-1, 1)), fill=rng.choice([(185, 208, 198, 210), (140, 168, 162, 190)]))
    for _ in range(50):
        x = rng.randint(4, 476); y = rng.randint(64, 248)
        rr = rng.randint(1, 2)
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=rng.choice([(40, 37, 46), (60, 55, 68), (88, 80, 76)]))
    # small dead grass tufts
    for cx, cy in [(58, 118), (410, 128), (88, 190), (370, 96), (440, 208)]:
        for _ in range(4):
            x0 = cx + rng.randint(-6, 6); y0 = cy + rng.randint(-2, 2)
            d.line([(x0, y0), (x0 + rng.randint(-4, 4), y0 - rng.randint(4, 8))], fill=(86, 80, 62))

    # structures
    light = lighthouse_refined()
    hut = keeper_hut_refined()
    light.save(os.path.join(OUT, "lighthouse_refined.png"))
    hut.save(os.path.join(OUT, "keeper_hut_refined.png"))
    arr = np.asarray(img.convert("RGB"), dtype=np.float32).copy()
    # shadows cast down-right from a high-left key
    soft_shadow(arr, 262, 168, 64, 18, strength=0.55, soft=0.7)
    soft_shadow(arr, 160, 165, 66, 18, strength=0.52, soft=0.7)
    soft_shadow(arr, 240, 168, 48, 10, strength=0.55, soft=0.6)
    soft_shadow(arr, 140, 164, 52, 10, strength=0.55, soft=0.6)
    paste_sprite(arr, light, 240 - light.width // 2, 166 - light.height)
    paste_sprite(arr, hut, 140 - hut.width // 2, 162 - hut.height)
    base_img = Image.fromarray(np.uint8(np.clip(arr, 0, 255)), "RGB").convert("RGBA")
    d = ImageDraw.Draw(base_img, "RGBA")

    # checkpoint altar & candles at world (780,860) -> scene (320,215)
    ax, ay = 320, 222
    d.rectangle([ax - 22, ay - 6, ax + 22, ay + 6], fill=(34, 32, 38), outline=INK)
    d.rectangle([ax - 18, ay - 4, ax + 18, ay + 2], fill=(68, 64, 72))
    d.rectangle([ax - 12, ay - 18, ax + 12, ay - 6], fill=(52, 48, 56), outline=INK)
    d.rectangle([ax - 9, ay - 16, ax + 9, ay - 8], fill=(88, 82, 92))
    d.line([(ax, ay - 15), (ax, ay - 9)], fill=EMBER3)
    d.line([(ax - 4, ay - 12), (ax + 4, ay - 12)], fill=EMBER2)
    for cx, cy in [(ax - 26, ay + 2), (ax + 26, ay + 2), (ax, ay - 28)]:
        d.rectangle([cx - 2, cy - 7, cx + 2, cy + 4], fill=(196, 180, 146), outline=(92, 84, 70))
        d.rectangle([cx - 1, cy - 11, cx + 1, cy - 7], fill=EMBER3)
        d.point((cx, cy - 10), fill=EMBER5)
    # lantern posts foreground
    for lx, ly in [(38, 236), (432, 190), (360, 240)]:
        d.rectangle([lx - 2, ly - 36, lx + 2, ly], fill=(34, 28, 24), outline=INK)
        d.rectangle([lx - 5, ly - 46, lx + 5, ly - 34], fill=(44, 38, 32), outline=INK)
        d.rectangle([lx - 3, ly - 44, lx + 3, ly - 36], fill=EMBER2)
        d.rectangle([lx - 1, ly - 42, lx + 1, ly - 38], fill=EMBER5)
        d.line([(lx - 6, ly), (lx + 6, ly)], fill=(48, 42, 36), width=2)
    # retained sparse new props
    for name, wx, wy, tint in [
        ("rope_post", 24, 210, (0.9, 0.82, 0.74)),
        ("ash_drift", 84, 234, (0.82, 0.78, 0.74)),
        ("rune_slab", 420, 216, (0.88, 0.82, 0.76)),
        ("dead_salt_bush", 372, 108, (0.84, 0.8, 0.74)),
    ]:
        sp = tint_sprite(load_prop(name), tint)
        base_img.alpha_composite(sp, (int(wx - sp.width / 2), int(wy - sp.height)))
    # soft light pools additively
    arr = np.asarray(base_img.convert("RGB"), dtype=np.float32).copy()
    # beacon + windows
    beacon_x, beacon_y = 240, 166 - light.height + 27
    add_glow(arr, beacon_x, beacon_y, 150, (255, 188, 96), 0.75, 1.8)
    add_glow(arr, beacon_x, beacon_y, 34, (255, 236, 180), 0.9, 1.4)
    add_cone(arr, (beacon_x + 8, beacon_y - 4), -18, 16, 310, (255, 220, 140), 0.55)
    add_cone(arr, (beacon_x + 8, beacon_y - 4), 14, 22, 260, (255, 204, 120), 0.25)
    # beam flare over sea/ground
    add_glow(arr, beacon_x + 188, beacon_y + 54, 110, (255, 214, 140), 0.22, 2.0)
    # lighthouse door/window warm light spill
    add_glow(arr, 240, 150, 52, (255, 160, 80), 0.45, 1.8)
    add_glow(arr, 140, 114, 70, (255, 160, 84), 0.42, 1.9)  # hut windows/door
    add_glow(arr, 140, 150, 30, (255, 176, 96), 0.38, 1.8)
    # checkpoint candles
    add_glow(arr, ax, ay - 8, 78, (255, 140, 62), 0.55, 1.8)
    add_glow(arr, ax, ay - 14, 22, (255, 204, 120), 0.65, 1.5)
    # lantern posts
    for lx, ly in [(38, 236), (432, 190), (360, 240)]:
        add_glow(arr, lx, ly - 40, 46, (255, 160, 78), 0.52, 1.8)
        add_glow(arr, lx, ly - 40, 9, (255, 224, 156), 0.7, 1.3)
    # cool dusk bounce from sea edge
    add_glow(arr, 240, 268, 180, (70, 144, 158), 0.24, 1.8)
    add_vignette(arr, 0.48, 2.2)
    img = Image.fromarray(np.uint8(np.clip(arr, 0, 255)), "RGB").convert("RGBA")
    fog_blobs(img, rng, 4, (196, 200, 188), (8, 16), 185, 258)
    pts = []
    for _ in range(30):
        x = rng.uniform(10, 470); y = rng.uniform(40, 240)
        if rng.random() < 0.5:
            pts.append((x, y, (255, 176 + rng.randint(0, 50), 80, rng.randint(150, 235)), rng.choice([1, 2])))
        else:
            pts.append((x, y, (196, 204, 190, rng.randint(80, 140)), 1))
    draw_particles(img, pts)
    return img.convert("RGB")


def main() -> None:
    ship_scene = make_wreck_scene()
    ship_scene.save(os.path.join(OUT, "after_wreck_1x.png"))
    ship_scene.resize((960, 540), Image.NEAREST).save(os.path.join(OUT, "after_wreck_2x.png"))
    light_scene = make_lighthouse_scene()
    light_scene.save(os.path.join(OUT, "after_lighthouse_1x.png"))
    light_scene.resize((960, 540), Image.NEAREST).save(os.path.join(OUT, "after_lighthouse_2x.png"))
    cave = cave_mouth_refined()
    cave.save(os.path.join(OUT, "cave_mouth_refined.png"))
    print("assets written to", OUT)


if __name__ == "__main__":
    main()
