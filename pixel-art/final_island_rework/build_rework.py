"""Final boss island (Ember Crown / Valos) visual-rework concept art.

Run: python -B pixel-art/final_island_rework/build_rework.py
Outputs 1x masters and 2x after-mockups to pixel-art/final_island_rework/assets/.
"""
from __future__ import annotations

import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(HERE, "assets")
os.makedirs(OUT, exist_ok=True)
sys.path.insert(0, os.path.join(ROOT, "pixel-art", "coast_rework"))
import build_rework as cr  # noqa: E402

# palette -------------------------------------------------------------------
INK = (10, 8, 14)
OBS0 = (13, 10, 18)
OBS1 = (22, 17, 30)
OBS2 = (34, 26, 48)
OBS3 = (52, 40, 72)
OBS4 = (78, 60, 106)
OBS5 = (112, 88, 150)
OBS6 = (158, 132, 196)

ROCK0 = (18, 14, 19)
ROCK1 = (27, 22, 27)
ROCK2 = (40, 32, 36)
ROCK3 = (56, 44, 46)
ROCK4 = (76, 60, 58)
ROCK5 = (102, 82, 74)

LAVA_D = (94, 22, 14)
LAVA_R = (172, 42, 16)
LAVA_O = (234, 92, 24)
LAVA_Y = (255, 164, 56)
LAVA_C = (255, 224, 128)
LAVA_H = (255, 246, 196)

BONE_D = (66, 57, 50)
BONE_M = (108, 94, 78)
BONE_L = (152, 134, 108)
BONE_HI = (198, 180, 146)
BONE_H2 = (232, 216, 182)

SEA0 = (6, 10, 16)
SEA1 = (10, 18, 26)
SEA2 = (16, 30, 40)
SEA3 = (26, 48, 58)
FOAM = (96, 132, 136)

VOLC_RAMP = [(11, 9, 14), (17, 13, 19), (24, 18, 24), (32, 25, 30), (43, 33, 36), (58, 44, 42)]
ASH_RAMP = [(24, 20, 21), (34, 28, 27), (47, 38, 34), (61, 49, 42), (78, 62, 51)]
SEA_RAMP = [(6, 7, 13), (10, 11, 19), (15, 18, 27), (21, 28, 37), (29, 42, 50), (44, 62, 68)]
LAVA_RAMP = [LAVA_D, LAVA_R, LAVA_O, LAVA_Y, LAVA_C]


def new(w, h):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im, "RGBA")


def make_pillar() -> Image.Image:
    W, H = 64, 144
    im, d = new(W, H)
    rng = random.Random(501)
    # base rubble
    d.polygon([(2, 130), (8, 118), (18, 122), (26, 114), (38, 116), (48, 122), (60, 114), (63, 132), (56, 142), (8, 142)], fill=ROCK1)
    d.polygon([(4, 130), (10, 121), (18, 125), (26, 117), (38, 119), (48, 125), (60, 117), (61, 131), (48, 138), (16, 138)], fill=ROCK2)
    for x, y, c in [(10, 126, ROCK3), (24, 121, ROCK4), (44, 124, ROCK3), (54, 121, ROCK4), (32, 134, ROCK1), (50, 136, ROCK1),
                    (8, 136, ROCK0), (20, 132, ROCK3), (40, 140, ROCK0)]:
        d.point((x, y), fill=c)
    # outer spire silhouette
    outer = [(30, 4), (36, 18), (43, 30), (49, 26), (56, 48), (60, 72), (58, 112), (52, 128), (42, 139),
             (22, 139), (12, 125), (8, 98), (12, 62), (8, 44), (16, 36), (20, 16)]
    d.polygon(outer, fill=OBS1)
    # left lit plane
    d.polygon([(30, 4), (33, 22), (28, 58), (26, 96), (24, 138), (22, 139), (12, 125), (8, 98), (12, 62), (8, 44), (16, 36), (20, 16)], fill=OBS2)
    d.polygon([(30, 4), (32, 24), (24, 62), (18, 96), (16, 122), (12, 98), (14, 64), (12, 46), (20, 36), (22, 18)], fill=OBS3)
    # right dark planes
    d.polygon([(36, 18), (43, 30), (49, 26), (56, 48), (60, 72), (58, 112), (52, 128), (42, 139), (28, 139), (32, 96), (34, 56)], fill=OBS1)
    d.polygon([(36, 18), (43, 30), (49, 26), (54, 48), (52, 74), (42, 68), (36, 46)], fill=OBS2)
    d.polygon([(46, 74), (58, 78), (58, 112), (52, 128), (40, 138), (36, 104)], fill=OBS0)
    # secondary shard on right
    d.polygon([(48, 88), (52, 58), (58, 56), (61, 102), (54, 122), (46, 118)], fill=OBS1)
    d.line([(52, 60), (58, 58), (60, 100)], fill=OBS3)
    # ridges & highlights
    d.line([(30, 4), (34, 20), (36, 44), (34, 70)], fill=OBS5)
    d.line([(31, 6), (35, 20)], fill=OBS6)
    d.line([(22, 18), (16, 36), (12, 44)], fill=OBS4)
    d.line([(20, 40), (14, 62), (12, 86)], fill=OBS4)
    d.line([(49, 27), (54, 48), (56, 62)], fill=OBS3)
    d.line([(43, 30), (46, 52), (44, 76)], fill=OBS2)
    # cracks / facets dark lines
    for pts in [[(26, 24), (22, 46), (26, 62)], [(48, 40), (44, 58), (46, 86)], [(30, 74), (36, 96), (32, 116)],
                [(16, 88), (20, 104), (16, 118)], [(50, 98), (46, 114), (50, 128)]]:
        d.line(pts, fill=OBS0)
    # ember magma veins rising from base
    for pts, cols in [
        ([(28, 134), (30, 114), (26, 98), (29, 82)], [LAVA_D, LAVA_R, LAVA_O, LAVA_Y]),
        ([(20, 132), (22, 118), (19, 106)], [LAVA_D, LAVA_R, LAVA_O]),
        ([(44, 132), (40, 116), (43, 104)], [LAVA_D, LAVA_R, LAVA_O]),
    ]:
        d.line(pts, fill=cols[0], width=3)
        d.line([(p[0] + 1, p[1]) for p in pts], fill=cols[1], width=2)
        d.line([(p[0] + 1, p[1]) for p in pts], fill=cols[2], width=1)
    d.point((29, 84), fill=LAVA_Y)
    d.point((29, 83), fill=LAVA_C)
    # small crystals on base
    for x, y, c, h in [(10, 128, OBS3, 8), (52, 126, OBS2, 9), (40, 132, OBS3, 6)]:
        d.polygon([(x, y - h), (x + 4, y - 2), (x + 2, y + 2), (x - 2, y + 1)], fill=c)
        d.line([(x, y - h), (x - 1, y - 2)], fill=OBS4)
    # top glint
    d.point((30, 5), fill=OBS6)
    return im


def make_shard() -> Image.Image:
    W, H = 52, 70
    im, d = new(W, H)
    # base rubble
    d.ellipse([3, 53, 49, 68], fill=ROCK1)
    d.ellipse([7, 54, 40, 64], fill=ROCK2)
    for x, y, c in [(10, 58, ROCK3), (28, 56, ROCK4), (42, 61, ROCK1), (18, 64, ROCK0), (36, 65, ROCK3)]:
        d.point((x, y), fill=c)
    # main shard
    d.polygon([(22, 6), (30, 16), (38, 44), (36, 62), (24, 66), (14, 54), (12, 32)], fill=OBS1)
    d.polygon([(22, 6), (26, 22), (22, 42), (20, 64), (14, 54), (12, 32)], fill=OBS2)
    d.polygon([(22, 6), (24, 24), (18, 42), (16, 54), (13, 34)], fill=OBS3)
    d.line([(22, 6), (27, 18), (30, 34)], fill=OBS5)
    d.line([(22, 8), (25, 18)], fill=OBS6)
    # left shard
    d.polygon([(9, 34), (15, 26), (20, 48), (18, 62), (8, 57), (5, 46)], fill=OBS1)
    d.polygon([(9, 34), (13, 30), (14, 48), (12, 58), (7, 50)], fill=OBS2)
    d.line([(9, 34), (14, 28), (17, 42)], fill=OBS4)
    # right small shard
    d.polygon([(35, 38), (42, 30), (48, 44), (48, 58), (38, 63), (33, 52)], fill=OBS0)
    d.polygon([(35, 38), (40, 34), (42, 46), (39, 58), (34, 52)], fill=OBS2)
    d.line([(42, 30), (46, 44)], fill=OBS4)
    # cracks & embers
    d.line([(24, 44), (28, 52), (24, 60)], fill=LAVA_D)
    d.line([(25, 45), (28, 52), (25, 59)], fill=LAVA_R)
    d.point((26, 52), fill=LAVA_O)
    d.point((17, 46), fill=LAVA_D)
    d.point((16, 47), fill=LAVA_R)
    for pts in [[(24, 20), (20, 34)], [(36, 44), (34, 56)], [(16, 36), (18, 48)]]:
        d.line(pts, fill=OBS0)
    return im


def make_dragon_skull() -> Image.Image:
    W, H = 176, 124
    im, d = new(W, H)
    rng = random.Random(71)
    # ash / bone litter base
    d.ellipse([8, 98, 170, 122], fill=ASH_RAMP[2])
    d.ellipse([16, 100, 152, 118], fill=ASH_RAMP[3])
    d.line([(26, 104), (72, 101), (118, 106)], fill=ASH_RAMP[4])
    for x, y, c in [(22, 110, ASH_RAMP[1]), (54, 116, ASH_RAMP[4]), (96, 114, BONE_M), (130, 114, ASH_RAMP[4]), (156, 108, ASH_RAMP[2])]:
        d.point((x, y), fill=c)
    # back horns
    d.polygon([(30, 42), (16, 22), (4, 4), (10, 2), (26, 18), (46, 30)], fill=BONE_D)
    d.polygon([(32, 40), (20, 24), (8, 6), (12, 6), (28, 20), (44, 30)], fill=BONE_M)
    d.line([(10, 3), (24, 18), (38, 28)], fill=BONE_L)
    d.polygon([(56, 18), (50, 2), (60, 0), (70, 12), (86, 18)], fill=BONE_D)
    d.line([(55, 4), (64, 4), (76, 14)], fill=BONE_M)
    # cranium
    cran = [(18, 86), (20, 54), (34, 28), (60, 14), (92, 14), (116, 28), (126, 52), (118, 78), (96, 96), (62, 102), (34, 98)]
    d.polygon(cran, fill=BONE_D)
    d.polygon([(24, 82), (26, 56), (38, 32), (60, 19), (90, 19), (110, 30), (118, 52), (106, 62), (76, 58), (48, 66), (36, 86)], fill=BONE_M)
    d.polygon([(38, 34), (60, 20), (88, 19), (104, 26), (76, 34), (52, 46), (34, 62)], fill=BONE_L)
    d.line([(42, 31), (60, 21), (84, 20)], fill=BONE_HI)
    d.line([(52, 24), (70, 20), (86, 22)], fill=BONE_H2)
    # cheek / temple shadow
    d.polygon([(30, 78), (46, 70), (72, 68), (96, 76), (104, 92), (72, 100), (40, 95)], fill=BONE_D)
    d.line([(46, 68), (74, 64), (98, 72)], fill=BONE_M)
    # eye socket with ember glow
    d.polygon([(64, 48), (82, 40), (98, 48), (98, 62), (82, 70), (66, 64)], fill=INK)
    d.ellipse([72, 48, 92, 64], fill=(36, 16, 14))
    d.ellipse([77, 51, 87, 60], fill=LAVA_D)
    d.ellipse([79, 52, 85, 58], fill=LAVA_R)
    d.ellipse([80, 53, 84, 57], fill=LAVA_O)
    d.point((82, 55), fill=LAVA_Y)
    d.arc([64, 40, 100, 72], 190, 330, fill=BONE_M, width=3)
    # brow ridge & nasal bridge
    d.line([(58, 42), (78, 34), (102, 40)], fill=BONE_L, width=3)
    d.line([(60, 45), (80, 38), (100, 44)], fill=BONE_HI, width=1)
    # snout / upper jaw
    snout = [(112, 54), (138, 54), (160, 62), (172, 76), (166, 92), (144, 98), (116, 94), (102, 82)]
    d.polygon(snout, fill=BONE_D)
    d.polygon([(114, 58), (138, 58), (156, 65), (164, 76), (150, 80), (118, 76)], fill=BONE_M)
    d.line([(116, 58), (140, 58), (156, 66), (162, 76)], fill=BONE_L)
    d.line([(124, 60), (142, 61), (154, 68)], fill=BONE_HI)
    # nostril
    d.polygon([(150, 66), (158, 68), (158, 74), (150, 73)], fill=INK)
    d.point((154, 69), fill=LAVA_D)
    # upper teeth
    for i, x in enumerate(range(118, 166, 9)):
        h = 6 if i % 3 else 9
        d.polygon([(x, 92), (x + 5, 92), (x + 2 + rng.randint(-1, 1), 92 + h)], fill=BONE_L if i % 2 else BONE_HI)
        d.line([(x + 1, 92), (x + 2, 92 + h - 2)], fill=BONE_H2)
    # lower jaw (broken)
    jaw = [(48, 98), (76, 104), (114, 102), (140, 104), (148, 112), (128, 118), (92, 116), (58, 112), (40, 106)]
    d.polygon(jaw, fill=BONE_D)
    d.polygon([(54, 102), (80, 106), (116, 104), (138, 106), (142, 111), (112, 112), (74, 110)], fill=BONE_M)
    d.line([(58, 102), (86, 106), (116, 104)], fill=BONE_L)
    # lower teeth
    for i, x in enumerate(range(104, 140, 9)):
        d.polygon([(x, 104), (x + 5, 104), (x + 2, 98)], fill=BONE_M if i % 2 else BONE_L)
    # jaw hinge shadow / broken edge
    d.line([(40, 92), (48, 100), (44, 108)], fill=INK, width=2)
    # cracks & plate seams
    for pts in [[(46, 26), (52, 44), (48, 60)], [(80, 24), (86, 38)], [(36, 70), (44, 82), (60, 88)],
                [(106, 36), (112, 50)], [(128, 80), (134, 90)], [(26, 60), (32, 70)]]:
        d.line(pts, fill=BONE_D)
        d.line([(p[0] + 1, p[1]) for p in pts], fill=BONE_M)
    # burnt dark patches
    for _ in range(18):
        x = rng.randint(26, 150); y = rng.randint(22, 96)
        d.point((x, y), fill=rng.choice([BONE_D, (52, 44, 40), (86, 72, 62)]))
    # ember rim light along lower/right edges
    d.line([(116, 94), (144, 97), (164, 91)], fill=(214, 104, 44), width=2)
    d.line([(58, 112), (94, 116), (130, 117)], fill=(160, 72, 36), width=2)
    d.line([(166, 78), (170, 82)], fill=LAVA_O)
    # cool violet rim on top-left
    d.line([(34, 28), (60, 14), (92, 14)], fill=OBS4, width=1)
    d.line([(36, 30), (50, 22)], fill=OBS5, width=1)
    # loose small bone pieces
    d.line([(12, 106), (28, 110)], fill=BONE_M, width=3)
    d.line([(13, 105), (27, 109)], fill=BONE_L, width=1)
    d.ellipse([156, 100, 164, 106], fill=BONE_M)
    d.point((159, 101), fill=BONE_HI)
    return im


def make_ribcage() -> Image.Image:
    W, H = 168, 106
    im, d = new(W, H)
    rng = random.Random(88)
    # ash base & inner magma glow
    d.ellipse([4, 78, 164, 104], fill=ASH_RAMP[2])
    d.ellipse([10, 82, 150, 100], fill=ASH_RAMP[3])
    d.ellipse([32, 76, 136, 98], fill=(54, 24, 20))
    d.ellipse([46, 80, 124, 96], fill=(110, 32, 16))
    d.ellipse([60, 84, 110, 94], fill=LAVA_R)
    d.ellipse([72, 86, 98, 92], fill=LAVA_O)
    d.line([(78, 89), (92, 89)], fill=LAVA_Y)
    d.point((84, 89), fill=LAVA_C)
    # spine (vertebrae) curving along bottom
    spine_pts = [(16, 92), (44, 88), (78, 92), (112, 88), (150, 94)]
    d.line(spine_pts, fill=BONE_D, width=9)
    d.line([(18, 90), (44, 86), (78, 90), (112, 86), (148, 92)], fill=BONE_M, width=5)
    d.line([(22, 88), (44, 85), (78, 88)], fill=BONE_L, width=1)
    for i, x in enumerate(range(22, 150, 11)):
        y = 88 + int(math.sin(i * 1.3) * 2)
        d.rectangle([x, y - 6, x + 5, y + 5], fill=BONE_D, outline=INK)
        d.rectangle([x + 1, y - 5, x + 4, y + 2], fill=BONE_M)
        d.point((x + 1, y - 4), fill=BONE_HI)
    # big rib arcs: alternate left/right sweeping up
    ribs = [
        (30, 82, 42, 36, 60, 14, 78, 22),
        (58, 84, 70, 32, 92, 12, 112, 24),
        (88, 84, 100, 30, 122, 14, 140, 34),
        (112, 84, 124, 44, 142, 30, 150, 52),
    ]
    for x0, y0, cx1, cy1, cx2, cy2, x1, y1 in ribs:
        pts = []
        for t in range(25):
            u = t / 24.0
            x = (1 - u) ** 3 * x0 + 3 * (1 - u) ** 2 * u * cx1 + 3 * (1 - u) * u * u * cx2 + u ** 3 * x1
            y = (1 - u) ** 3 * y0 + 3 * (1 - u) ** 2 * u * cy1 + 3 * (1 - u) * u * u * cy2 + u ** 3 * y1
            pts.append((x, y))
        d.line(pts, fill=INK, width=10)
        d.line(pts, fill=BONE_M, width=7)
        d.line([(p[0] - 2, p[1] - 1) for p in pts], fill=BONE_L, width=3)
        d.line([(p[0] - 3, p[1] - 2) for p in pts[:12]], fill=BONE_HI, width=1)
        d.line([(p[0] + 2, p[1] + 2) for p in pts], fill=BONE_D, width=2)
        # ember underlight on inner lower part
        d.line([(p[0] + 2, p[1] + 3) for p in pts[-7:]], fill=(176, 78, 36), width=2)
        d.line([(p[0] + 2, p[1] + 4) for p in pts[-5:]], fill=LAVA_O, width=1)
    # broken rib stubs on right
    for x, y, ex, ey in [(146, 78, 160, 66), (134, 68, 142, 52), (152, 88, 164, 82)]:
        d.line([(x, y), (ex, ey)], fill=INK, width=6)
        d.line([(x, y), (ex, ey)], fill=BONE_M, width=3)
        d.line([(x, y - 1), (ex, ey - 1)], fill=BONE_L, width=1)
    # cracks & charred bits
    for _ in range(26):
        x = rng.randint(20, 150); y = rng.randint(18, 82)
        d.point((x, y), fill=rng.choice([BONE_D, (52, 44, 40), BONE_D]))
    # small crimson crystal heart glow between ribs
    d.polygon([(78, 72), (86, 60), (94, 72), (90, 84), (80, 84)], fill=(96, 28, 40))
    d.polygon([(82, 72), (86, 64), (90, 72), (88, 80), (82, 80)], fill=(176, 52, 72))
    d.line([(86, 64), (88, 74), (86, 82)], fill=(240, 120, 132))
    # cool violet top rim on ribs
    d.line([(62, 16), (76, 12), (90, 15)], fill=OBS4, width=1)
    return im


def make_lava_vent() -> Image.Image:
    W, H = 52, 40
    im, d = new(W, H)
    rng = random.Random(33)
    # dark rock rim
    d.polygon([(4, 26), (10, 14), (20, 8), (34, 8), (44, 14), (48, 26), (42, 34), (30, 38), (18, 36), (8, 32)], fill=ROCK1)
    d.polygon([(8, 26), (13, 16), (22, 11), (34, 11), (42, 17), (45, 26), (40, 32), (30, 35), (19, 33), (10, 30)], fill=ROCK2)
    # crack line molten
    crack = [(4, 28), (12, 24), (18, 27), (26, 20), (34, 24), (42, 18), (49, 20)]
    d.line(crack, fill=ROCK0, width=7)
    d.line(crack, fill=LAVA_D, width=5)
    d.line([(p[0], p[1] - 1) for p in crack], fill=LAVA_R, width=3)
    d.line([(p[0], p[1] - 1) for p in crack[1:-1]], fill=LAVA_O, width=2)
    d.line([(p[0], p[1] - 1) for p in crack[2:-2]], fill=LAVA_Y, width=1)
    # side crack
    d.line([(20, 34), (24, 28), (22, 24)], fill=LAVA_D, width=3)
    d.line([(20, 34), (24, 28)], fill=LAVA_R, width=1)
    # rock glints & ash
    for x, y, c in [(10, 16, ROCK3), (20, 10, ROCK4), (36, 10, ROCK3), (46, 22, ROCK3), (14, 32, ROCK0), (38, 36, ROCK0)]:
        d.point((x, y), fill=c)
    # embers
    for x, y, c in [(27, 14, LAVA_O), (33, 12, LAVA_Y), (16, 20, LAVA_R), (40, 30, LAVA_O)]:
        d.point((x, y), fill=c)
    return im


def make_brazier() -> Image.Image:
    W, H = 32, 46
    im, d = new(W, H)
    # base pedestal
    d.polygon([(6, 42), (10, 34), (22, 34), (26, 42), (22, 44), (10, 44)], fill=ROCK2)
    d.polygon([(8, 41), (11, 35), (21, 35), (24, 41), (20, 42), (12, 42)], fill=ROCK3)
    d.line([(10, 35), (21, 35)], fill=ROCK4)
    # stem / horn supports
    d.rectangle([13, 26, 18, 35], fill=OBS1)
    d.line([(14, 27), (14, 34)], fill=OBS3)
    d.polygon([(8, 30), (12, 26), (14, 30), (12, 34)], fill=OBS2)
    d.polygon([(24, 30), (20, 26), (18, 30), (20, 34)], fill=OBS2)
    d.line([(9, 29), (12, 27)], fill=OBS4)
    d.line([(23, 29), (20, 27)], fill=OBS4)
    # bowl rim
    d.polygon([(5, 18), (8, 14), (23, 14), (27, 18), (24, 25), (8, 25)], fill=OBS1)
    d.polygon([(7, 18), (10, 16), (21, 16), (24, 18), (22, 23), (10, 23)], fill=OBS2)
    d.line([(8, 15), (23, 15)], fill=OBS5)
    d.line([(9, 14), (17, 14)], fill=OBS6)
    d.line([(8, 24), (24, 24)], fill=OBS0)
    # embers
    d.ellipse([8, 10, 24, 18], fill=LAVA_D)
    d.ellipse([10, 10, 22, 17], fill=LAVA_R)
    d.ellipse([12, 10, 20, 16], fill=LAVA_O)
    d.ellipse([14, 11, 18, 15], fill=LAVA_Y)
    d.line([(13, 12), (17, 12)], fill=LAVA_C)
    # small flame
    d.polygon([(16, 2), (20, 8), (18, 12), (14, 12), (12, 8)], fill=LAVA_R)
    d.polygon([(16, 4), (19, 9), (16, 12), (14, 10)], fill=LAVA_O)
    d.line([(16, 6), (16, 11)], fill=LAVA_C)
    # sparks
    for x, y, c in [(9, 6, LAVA_O), (24, 8, LAVA_R), (21, 3, LAVA_Y)]:
        d.point((x, y), fill=c)
    return im


# ===========================================================================
# after mockups 480x270
# ===========================================================================

def player_frame():
    sheet = Image.open(os.path.join(ROOT, "graphics", "characters", "player_warrior.png")).convert("RGBA")
    return sheet.crop((0, 0, 48, 48))


def draw_lava_crack(d, pts, rng, width=7):
    d.line(pts, fill=(16, 12, 18), width=width + 4)
    d.line(pts, fill=LAVA_D, width=width)
    d.line([(p[0], p[1] - 1) for p in pts], fill=LAVA_R, width=max(2, width - 2))
    d.line([(p[0], p[1] - 1) for p in pts], fill=LAVA_O, width=max(1, width - 4))
    if width >= 6:
        d.line([(p[0], p[1] - 1) for p in pts[1:-1]], fill=LAVA_Y, width=1)
    for _ in range(max(2, len(pts) // 2)):
        i = rng.randrange(len(pts) - 1)
        a, b = pts[i], pts[i + 1]
        t = rng.random()
        x = a[0] + (b[0] - a[0]) * t + rng.choice([-1, 1]) * rng.randint(3, 9)
        y = a[1] + (b[1] - a[1]) * t + rng.choice([-1, 1]) * rng.randint(2, 6)
        d.line([(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t), (x, y)], fill=LAVA_R, width=2)
        d.point((x, y), fill=LAVA_Y)


def paste_tinted(arr, sprite, x, y, tint=(0.92, 0.84, 0.78)):
    h, w = arr.shape[:2]
    sw, sh = sprite.size
    px = sprite.load()
    for sy in range(sh):
        ty = y + sy
        if ty < 0 or ty >= h:
            continue
        for sx in range(sw):
            tx = x + sx
            if tx < 0 or tx >= w:
                continue
            r, g, b, a = px[sx, sy]
            if a == 0:
                continue
            f = a / 255.0
            arr[ty, tx, 0] = arr[ty, tx, 0] * (1 - f) + r * tint[0] * f
            arr[ty, tx, 1] = arr[ty, tx, 1] * (1 - f) + g * tint[1] * f
            arr[ty, tx, 2] = arr[ty, tx, 2] * (1 - f) + b * tint[2] * f


def build_arena_scene(pillar, shard, skull, ribcage, brazier, player, vent):
    W, H = 480, 270
    rng = random.Random(901)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    # central heat halo mask & ash patches
    heat = np.clip(1.0 - (np.sqrt((xx - 240) ** 2 + ((yy - 138) * 1.25) ** 2) - 70.0) / 95.0, 0, 1)
    ash = np.clip(1.0 - (((xx - 110) / 110.0) ** 2 + ((yy - 220) / 46.0) ** 2), 0, 1) + \
          np.clip(1.0 - (((xx - 380) / 100.0) ** 2 + ((yy - 60) / 40.0) ** 2), 0, 1)
    base = cr.ramp_image(W, H, [
        (np.ones((H, W)), VOLC_RAMP, 501),
        (np.clip(ash * 0.9, 0, 1), ASH_RAMP, 502),
        (heat * 0.85, [(26, 17, 19), (40, 25, 23), (60, 33, 25), (86, 41, 25), (116, 53, 27)], 503),
    ])
    arr = np.asarray(base.convert("RGB"), dtype=np.float32).copy()
    img = Image.fromarray(np.uint8(arr), "RGB").convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")

    # ground debris & cracks (outer)
    for _ in range(70):
        x = rng.randint(0, W); y = rng.randint(0, H)
        rr = rng.choice([1, 1, 2])
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=rng.choice([(30, 24, 32), (44, 34, 40), (22, 18, 26), (58, 46, 46)]))
    for _ in range(16):
        x = rng.randint(10, W - 10); y = rng.randint(10, H - 10)
        if math.hypot(x - 240, y - 138) < 78:
            continue
        pts = [(x, y)]
        for _i in range(rng.randint(2, 4)):
            x += rng.randint(-20, 20); y += rng.randint(-9, 9); pts.append((x, y))
        d.line(pts, fill=(12, 10, 15), width=2)
        d.line([(p[0] + 1, p[1] + 1) for p in pts], fill=(54, 42, 48, 120), width=1)
    # radiating jagged lava cracks
    for ang_deg, ln, wdt in [(-160, 92, 6), (-120, 105, 7), (-70, 82, 5), (-25, 100, 7), (15, 95, 6),
                             (55, 90, 7), (105, 95, 6), (150, 88, 5)]:
        ang = math.radians(ang_deg)
        pts = []
        r = 58.0
        while r < 58 + ln:
            a = ang + rng.uniform(-0.16, 0.16)
            pts.append((240 + math.cos(a) * r, 138 + math.sin(a) * r * 0.74))
            r += rng.uniform(12, 20)
        draw_lava_crack(d, pts, rng, wdt)
    # jagged obsidian rocks framing corners
    for cx, cy, scale in [(20, 20, 1.0), (460, 30, 1.1), (24, 250, 0.95), (458, 244, 1.05), (120, 14, 0.72), (350, 16, 0.7)]:
        pts = [(cx - 38 * scale, cy + 20 * scale), (cx - 26 * scale, cy - 16 * scale), (cx - 8 * scale, cy - 10 * scale),
               (cx + 2 * scale, cy - 30 * scale), (cx + 16 * scale, cy - 14 * scale), (cx + 34 * scale, cy - 18 * scale),
               (cx + 42 * scale, cy + 16 * scale), (cx + 10 * scale, cy + 26 * scale)]
        d.polygon(pts, fill=OBS1)
        d.polygon([(cx - 24 * scale, cy + 14 * scale), (cx - 18 * scale, cy - 8 * scale), (cx - 6 * scale, cy - 4 * scale),
                   (cx + 2 * scale, cy - 22 * scale), (cx + 10 * scale, cy - 6 * scale), (cx + 22 * scale, cy - 4 * scale),
                   (cx + 28 * scale, cy + 14 * scale)], fill=OBS1)
        d.line([(cx + 2 * scale, cy - 28 * scale), (cx + 6 * scale, cy - 6 * scale), (cx - 2 * scale, cy + 12 * scale)], fill=OBS3)
        d.line([(cx + 2 * scale, cy - 28 * scale), (cx + 5 * scale, cy - 10 * scale)], fill=OBS4)

    # central magma caldera (layered organic)
    cx, cy = 240, 138
    # dark obsidian rim ring
    rim_pts = []
    for i in range(40):
        a = math.tau * i / 40.0
        rr = 1.0 + 0.12 * math.sin(a * 5 + 0.7) + 0.06 * math.sin(a * 9 + 1.3)
        rim_pts.append((cx + math.cos(a) * 84 * rr, cy + math.sin(a) * 58 * rr))
    d.polygon(rim_pts, fill=OBS0)
    d.line(rim_pts + [rim_pts[0]], fill=OBS2, width=3)
    # obsidian rim facets & broken rune slabs
    for i in range(18):
        a = math.tau * i / 18.0 + 0.08
        r0 = 78; r1 = 92 + rng.randint(-3, 4)
        p0 = (cx + math.cos(a) * r0, cy + math.sin(a) * r0 * 0.68)
        p1 = (cx + math.cos(a + 0.10) * r1, cy + math.sin(a + 0.10) * r1 * 0.68)
        p2 = (cx + math.cos(a - 0.08) * r1, cy + math.sin(a - 0.08) * r1 * 0.68)
        d.polygon([p0, p1, p2], fill=rng.choice([OBS1, OBS2, OBS0]))
        if i % 3 == 0:
            d.line([p0, p1], fill=OBS4)
        if i % 4 == 0:
            d.point((p1[0], p1[1]), fill=LAVA_O)
    # molten lake rings
    for rx, ry, col in [(66, 44, (58, 18, 16)), (60, 39, LAVA_D), (54, 34, LAVA_R), (46, 29, LAVA_O),
                        (36, 22, LAVA_Y), (24, 14, LAVA_C)]:
        pts = []
        for i in range(30):
            a = math.tau * i / 30.0
            rr = 1.0 + 0.10 * math.sin(a * 4 + rx) + 0.05 * math.sin(a * 7 + 1)
            pts.append((cx + math.cos(a) * rx * rr, cy + math.sin(a) * ry * rr))
        d.polygon(pts, fill=col)
    # dark crust islands on lava surface
    for px, py, rx, ry in [(216, 128, 14, 6), (262, 146, 12, 5), (246, 112, 8, 4), (272, 122, 6, 3), (204, 148, 7, 3)]:
        d.polygon([(px - rx, py), (px - rx * 0.4, py - ry), (px + rx * 0.5, py - ry * 0.7), (px + rx, py + ry * 0.2),
                   (px + rx * 0.3, py + ry), (px - rx * 0.6, py + ry * 0.8)], fill=(32, 18, 20))
        d.line([(px - rx * 0.4, py - ry * 0.6), (px + rx * 0.4, py - ry * 0.4)], fill=(88, 38, 26))
    # bright fissure strokes on molten lake
    for pts in [[(212, 136), (228, 132), (238, 140)], [(250, 138), (262, 134), (272, 140)],
                [(232, 118), (240, 126), (248, 120)], [(226, 156), (238, 150), (250, 154)]]:
        d.line(pts, fill=LAVA_C, width=2)
        d.point(pts[1], fill=LAVA_H)
    # obsidian spikes around rim
    for i in range(10):
        a = math.tau * i / 10.0 + 0.32
        bx = cx + math.cos(a) * 74; by = cy + math.sin(a) * 49
        h = rng.randint(10, 22)
        d.polygon([(bx - 5, by + 2), (bx + rng.randint(-3, 4), by - h), (bx + 6, by + 2)], fill=OBS1)
        d.line([(bx, by - h + 2), (bx - 2, by)], fill=OBS3)

    arr = np.asarray(img.convert("RGB"), dtype=np.float32).copy()
    # shadows outward from caldera
    cr.soft_shadow(arr, 104, 178, 58, 20, 0.50, 0.7)
    cr.soft_shadow(arr, 386, 176, 62, 20, 0.50, 0.7)
    cr.soft_shadow(arr, 90, 236, 66, 18, 0.45, 0.8)
    cr.soft_shadow(arr, 396, 232, 66, 18, 0.45, 0.8)
    cr.soft_shadow(arr, 120, 70, 30, 12, 0.4, 0.7)
    cr.soft_shadow(arr, 366, 66, 30, 12, 0.4, 0.7)
    # paste props
    paste_tinted(arr, ribcage, 52, 182, (0.92, 0.84, 0.78))
    paste_tinted(arr, skull, 312, 168, (0.92, 0.84, 0.78))
    paste_tinted(arr, pillar, 68, 48, (0.92, 0.84, 0.80))
    paste_tinted(arr, pillar, 352, 42, (0.92, 0.84, 0.80))
    paste_tinted(arr, shard, 130, 190, (0.9, 0.82, 0.78))
    paste_tinted(arr, shard, 300, 192, (0.9, 0.82, 0.78))
    paste_tinted(arr, brazier, 112, 58, (0.95, 0.86, 0.8))
    paste_tinted(arr, brazier, 356, 56, (0.95, 0.86, 0.8))
    paste_tinted(arr, vent, 60, 226, (0.9, 0.82, 0.78))
    paste_tinted(arr, vent, 390, 218, (0.9, 0.82, 0.78))
    paste_tinted(arr, player, 216, 196, (0.95, 0.9, 0.85))

    # lighting
    cr.add_glow(arr, 240, 138, 170, (255, 120, 42), 0.42, 1.7)
    cr.add_glow(arr, 240, 138, 86, (255, 168, 72), 0.55, 1.5)
    cr.add_glow(arr, 240, 138, 36, (255, 232, 156), 0.65, 1.3)
    for bx, by in [(120, 68), (364, 66), (74, 232), (404, 224)]:
        cr.add_glow(arr, bx, by, 56, (255, 128, 54), 0.42, 1.8)
        cr.add_glow(arr, bx, by, 12, (255, 210, 120), 0.55, 1.3)
    # cool violet ambient from upper corners
    cr.add_glow(arr, 60, 0, 220, (96, 82, 150), 0.18, 1.8)
    cr.add_glow(arr, 430, 10, 200, (84, 72, 136), 0.16, 1.8)
    cr.add_vignette(arr, 0.5, 2.2)
    img = Image.fromarray(np.uint8(np.clip(arr, 0, 255)), "RGB").convert("RGBA")
    cr.fog_blobs(img, rng, 4, (172, 150, 140), (8, 16), 150, 250)
    # embers / ash
    pts = []
    for _ in range(55):
        x = rng.uniform(10, 470); y = rng.uniform(30, 250)
        if rng.random() < 0.55:
            pts.append((x, y, (255, 150 + rng.randint(0, 70), 60, rng.randint(150, 235)), rng.choice([1, 1, 2])))
        else:
            pts.append((x, y, (196, 186, 170, rng.randint(80, 140)), 1))
    cr.draw_particles(img, pts)
    return img.convert("RGB")


def build_edge_scene(pillar, shard, skull, ribcage, brazier, player, vent):
    W, H = 480, 270
    rng = random.Random(902)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    # island bottom rim around y~206 with jagged cliff
    rim = 206 + np.sin(xx * 0.035) * 8 + np.sin(xx * 0.11 + 0.6) * 4
    land = np.clip((rim - yy) / 4.0 + 0.5, 0, 1)
    cliff = np.clip((rim - yy) / 22.0 + 0.5, 0, 1) * (1 - np.clip((rim - 22 - yy) / 6.0 + 0.5, 0, 1))
    sea = np.clip((yy - rim) / 5.0 + 0.5, 0, 1)
    ash = np.clip(1.0 - (((xx - 240) / 120.0) ** 2 + ((yy - 178) / 40.0) ** 2), 0, 1) * 1.6
    base = cr.ramp_image(W, H, [
        (np.ones((H, W)), SEA_RAMP, 601),
        (land, VOLC_RAMP, 602),
        (np.clip(ash, 0, 1), ASH_RAMP, 603),
        (cliff, [(20, 16, 22), (30, 23, 32), (42, 32, 44), (58, 44, 58), (78, 60, 76)], 604),
    ])
    arr = np.asarray(base.convert("RGB"), dtype=np.float32).copy()
    img = Image.fromarray(np.uint8(arr), "RGB").convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")

    # jagged cliff edge silhouette & sea foam
    edge_pts = [(0, 0)]
    for x in range(0, W + 1, 4):
        ry = int(rim[0, min(x, W - 1)]) if x < W else int(rim[0, W - 1])
        edge_pts.append((x, ry + rng.randint(-2, 2)))
    # draw obsidian teeth on cliff lip
    for x in range(10, W, 27):
        ry = int(rim[0, min(x, W - 1)])
        h = rng.randint(4, 10)
        wdt = rng.randint(7, 12)
        d.polygon([(x - wdt, ry + 4), (x - 2, ry - h), (x + wdt, ry + 5)], fill=rng.choice([OBS1, (24, 19, 32), (34, 26, 42)]))
        d.line([(x - 2, ry - h + 2), (x - 4, ry - 1)], fill=OBS3)
        d.line([(x - wdt + 2, ry + 3), (x - 4, ry + 2)], fill=OBS2)
    # cliff strata lines
    for x in range(0, W, 12):
        ry = int(rim[0, min(x, W - 1)])
        d.line([(x, ry + 3), (x + rng.randint(-3, 3), ry + rng.randint(10, 22))], fill=(14, 11, 18, 170), width=1)
    # sea foam at cliff base
    for x in range(0, W, 2):
        ry = int(rim[0, min(x, W - 1)]) + rng.randint(0, 3)
        if rng.random() < 0.7:
            d.point((x, ry + 8 + rng.randint(-2, 2)), fill=rng.choice([(120, 150, 146, 190), (86, 116, 120, 170), (170, 190, 180, 150)]))
    # river of lava flowing to sea at center-left & right
    for cxx, pts in [(104, [(92, 212), (98, 196), (106, 176), (112, 154), (106, 130)]),
                     (386, [(394, 212), (386, 194), (378, 172), (370, 148), (374, 120)])]:
        draw_lava_crack(d, pts, rng, 7)
    # ground cracks & rocks
    for _ in range(60):
        x = rng.randint(8, W - 8); y = rng.randint(20, 200)
        rr = rng.choice([1, 2])
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=rng.choice([(28, 22, 28), (42, 32, 36), (22, 18, 24), (54, 42, 42)]))
    for _ in range(10):
        x = rng.randint(20, 460); y = rng.randint(30, 190)
        pts = [(x, y)]
        for _i in range(rng.randint(2, 3)):
            x += rng.randint(-16, 16); y += rng.randint(-8, 8); pts.append((x, y))
        d.line(pts, fill=(13, 10, 15), width=2)
        d.line([(p[0] + 1, p[1] + 1) for p in pts], fill=(60, 46, 52, 120), width=1)
    # stair / approach path from rim up toward arena
    for i, (y0, half) in enumerate([(204, 34), (192, 31), (180, 28), (168, 24), (156, 21), (144, 17), (132, 14)]):
        d.polygon([(240 - half, y0), (240 + half, y0 - 2), (240 + half - 2, y0 - 10), (240 - half + 2, y0 - 9)], fill=(48, 38, 40, 220))
        d.line([(240 - half + 2, y0 - 9), (240 + half - 2, y0 - 10)], fill=(92, 70, 60, 180), width=1)
        for x in range(int(240 - half + 6), int(240 + half - 4), 13):
            d.line([(x + (i % 2) * 4, y0 - 8), (x + 2 + (i % 2) * 4, y0)], fill=(32, 26, 28, 160))

    arr = np.asarray(img.convert("RGB"), dtype=np.float32).copy()
    # shadows outward from braziers/sides
    cr.soft_shadow(arr, 100, 166, 44, 16, 0.5, 0.7)
    cr.soft_shadow(arr, 386, 160, 44, 16, 0.5, 0.7)
    cr.soft_shadow(arr, 178, 226, 34, 14, 0.45, 0.7)
    cr.soft_shadow(arr, 322, 222, 34, 14, 0.45, 0.7)
    cr.soft_shadow(arr, 258, 190, 40, 14, 0.45, 0.8)
    # props
    paste_tinted(arr, pillar, 64, 64, (0.9, 0.84, 0.84))
    paste_tinted(arr, pillar, 354, 58, (0.9, 0.84, 0.84))
    paste_tinted(arr, shard, 158, 178, (0.88, 0.82, 0.8))
    paste_tinted(arr, shard, 310, 172, (0.88, 0.82, 0.8))
    paste_tinted(arr, brazier, 116, 126, (0.94, 0.86, 0.82))
    paste_tinted(arr, brazier, 348, 124, (0.94, 0.86, 0.82))
    paste_tinted(arr, ribcage, 184, 58, (0.86, 0.8, 0.78))
    paste_tinted(arr, vent, 30, 186, (0.88, 0.82, 0.78))
    paste_tinted(arr, vent, 426, 176, (0.88, 0.82, 0.78))
    paste_tinted(arr, player, 220, 186, (0.94, 0.9, 0.86))

    # lighting: brazier glow, lava streams, cool sea/moon rim
    for bx, by in [(124, 138), (356, 136)]:
        cr.add_glow(arr, bx, by, 86, (255, 126, 52), 0.46, 1.8)
        cr.add_glow(arr, bx, by, 18, (255, 216, 128), 0.60, 1.3)
    cr.add_glow(arr, 104, 196, 80, (255, 108, 36), 0.34, 1.8)
    cr.add_glow(arr, 384, 194, 80, (255, 108, 36), 0.34, 1.8)
    cr.add_glow(arr, 240, 240, 130, (255, 96, 40), 0.20, 2.0)
    cr.add_glow(arr, 240, 0, 200, (96, 82, 156), 0.20, 1.8)
    cr.add_glow(arr, 240, 268, 200, (50, 108, 130), 0.22, 1.9)
    cr.add_vignette(arr, 0.5, 2.2)
    img = Image.fromarray(np.uint8(np.clip(arr, 0, 255)), "RGB").convert("RGBA")
    cr.fog_blobs(img, rng, 4, (152, 154, 164), (8, 16), 180, 260)
    pts = []
    for _ in range(50):
        x = rng.uniform(10, 470); y = rng.uniform(30, 250)
        if rng.random() < 0.55:
            pts.append((x, y, (255, 150 + rng.randint(0, 70), 60, rng.randint(150, 235)), rng.choice([1, 1, 2])))
        else:
            pts.append((x, y, (196, 186, 170, rng.randint(80, 140)), 1))
    cr.draw_particles(img, pts)
    return img.convert("RGB")


def main():
    pillar = make_pillar()
    shard = make_shard()
    skull = make_dragon_skull()
    ribcage = make_ribcage()
    vent = make_lava_vent()
    brazier = make_brazier()
    player = player_frame()
    for name, sp in [("obsidian_pillar_refined", pillar), ("obsidian_shard_refined", shard),
                     ("dragon_skull_refined", skull), ("ribcage_refined", ribcage),
                     ("lava_vent_refined", vent), ("brazier_refined", brazier)]:
        sp.save(os.path.join(OUT, name + ".png"))
        sp.resize((sp.width * 3, sp.height * 3), Image.NEAREST).save(os.path.join(OUT, name + "_3x.png"))
    arena = build_arena_scene(pillar, shard, skull, ribcage, brazier, player, vent)
    arena.save(os.path.join(OUT, "after_arena_1x.png"))
    arena.resize((960, 540), Image.NEAREST).save(os.path.join(OUT, "after_arena_2x.png"))
    edge = build_edge_scene(pillar, shard, skull, ribcage, brazier, player, vent)
    edge.save(os.path.join(OUT, "after_edge_1x.png"))
    edge.resize((960, 540), Image.NEAREST).save(os.path.join(OUT, "after_edge_2x.png"))
    # asset preview strip
    strip = Image.new("RGBA", (920, 190), (38, 31, 34, 255))
    x = 16
    for sp in [pillar, shard, skull, ribcage, vent, brazier]:
        strip.alpha_composite(sp, (x, 30))
        x += sp.width + 18
    strip.resize((strip.width * 2, strip.height * 2), Image.NEAREST).save(os.path.join(OUT, "preview_assets_2x.png"))
    print("final island rework assets written", OUT)


if __name__ == "__main__":
    main()
