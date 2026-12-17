"""Concept prop masters for Red Ash Coast map detail polish.

Run: python -B pixel-art/coast_details/build.py
Outputs 1x masters + 4x previews to pixel-art/coast_details/props/ and preview strips.
"""
from __future__ import annotations

import os
import sys

sys.dont_write_bytecode = True
SKILL_SCRIPTS = r"C:/Users/Lenovo/.claude/skills/pixel-art-studio/scripts"
sys.path.insert(0, SKILL_SCRIPTS)
from pixelstudio import Sprite  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "props")
os.makedirs(OUT, exist_ok=True)


def new(w: int, h: int) -> Sprite:
    return Sprite(w, h)


def shadow(s: Sprite, x0: int, y0: int, x1: int, y1: int) -> None:
    s.ellipse(x0, y0, x1, y1, (12, 10, 10, 90))


# palette (matches existing coast prop sprites)
BONE_HI = (232, 218, 186)
BONE_L = (213, 198, 166)
BONE_M = (190, 178, 150)
BONE_S = (151, 140, 118)
BONE_D = (94, 86, 72)

WOOD_D = (48, 36, 24)
WOOD_M = (72, 53, 35)
WOOD_L = (104, 78, 50)
WOOD_HI = (138, 108, 70)

ROPE_L = (170, 140, 88)
ROPE_M = (128, 102, 62)
ROPE_D = (78, 60, 38)

CLOTH_RED = (132, 42, 36)
CLOTH_D = (86, 28, 26)
CLOTH_HI = (178, 70, 48)

BASALT_D = (34, 34, 42)
BASALT_M = (56, 56, 64)
BASALT_L = (76, 76, 86)
BASALT_HI = (106, 106, 116)

OBS_0 = (24, 22, 34)
OBS_1 = (40, 36, 58)
OBS_2 = (68, 62, 92)
OBS_3 = (116, 108, 146)

EMBER_D = (122, 42, 20)
EMBER_M = (214, 84, 28)
EMBER_L = (246, 150, 56)
EMBER_HI = (255, 220, 128)

FOAM_HI = (224, 236, 228)
FOAM_L = (189, 206, 200)
FOAM_M = (135, 169, 166)
FOAM_D = (72, 112, 116)
FOAM_DD = (42, 78, 83)

ASH_HI = (176, 168, 152)
ASH_L = (148, 142, 130)
ASH_M = (112, 108, 102)
ASH_D = (76, 72, 72)

SALT_HI = (212, 204, 182)
SALT_L = (180, 172, 152)
SALT_M = (142, 134, 120)
SALT_D = (96, 88, 80)
SHELL = (222, 204, 178)


def bone_waypost() -> Sprite:
    s = new(28, 46)
    shadow(s, 3, 40, 25, 45)
    # sand mound base
    s.ellipse(4, 39, 24, 45, ASH_M)
    s.ellipse(6, 39, 20, 43, ASH_L)
    for x, y, c in [(8, 40, ASH_HI), (16, 42, ASH_D), (21, 41, ASH_L)]:
        s.px(x, y, c)
    # main driftwood post tilted
    s.polygon([(11, 42), (16, 42), (18, 9), (14, 8)], WOOD_M)
    s.line(14, 40, 16, 10, WOOD_L)
    s.line(12, 41, 14, 11, WOOD_D)
    s.line(16, 30, 17, 18, WOOD_HI)
    for x, y in [(14, 25), (15, 31), (15, 16), (12, 35)]:
        s.px(x, y, WOOD_D)
    # bone crosspiece / finial
    s.polygon([(4, 15), (24, 12), (25, 16), (5, 19)], BONE_M)
    s.line(5, 15, 23, 12, BONE_L)
    s.line(5, 19, 24, 16, BONE_S)
    s.px(23, 12, BONE_HI)
    s.px(4, 15, BONE_HI)
    s.px(10, 16, BONE_S)
    s.px(18, 14, BONE_S)
    # skull / bone tip above crosspiece
    s.ellipse(12, 4, 20, 11, BONE_M)
    s.ellipse(13, 4, 18, 8, BONE_L)
    s.px(14, 4, BONE_HI)
    s.px(13, 9, BONE_D)
    s.px(15, 10, BONE_D)
    s.px(17, 8, BONE_D)
    # red cloth strips tied below crosspiece
    s.line(11, 20, 18, 21, CLOTH_RED)
    s.polygon([(12, 21), (15, 21), (13, 31), (10, 29)], CLOTH_RED)
    s.line(12, 23, 11, 29, CLOTH_D)
    s.px(12, 22, CLOTH_HI)
    s.polygon([(16, 21), (18, 21), (21, 27), (18, 28)], CLOTH_RED)
    s.px(19, 24, CLOTH_HI)
    s.px(19, 28, CLOTH_D)
    # rope wraps
    for y in (19, 22, 25):
        s.line(10, y, 19, y - 1, ROPE_M)
        s.px(10, y, ROPE_L)
        s.px(19, y - 1, ROPE_D)
    s.line(9, 24, 7, 29, ROPE_D)
    s.px(7, 30, ROPE_M)
    return s


def rope_post() -> Sprite:
    s = new(20, 38)
    shadow(s, 2, 32, 18, 37)
    s.ellipse(3, 32, 16, 36, ASH_M)
    # post
    s.rect(7, 8, 12, 34, WOOD_M)
    s.rect(7, 8, 8, 34, WOOD_L)
    s.rect(11, 8, 12, 34, WOOD_D)
    s.px(8, 9, WOOD_HI)
    s.px(9, 10, WOOD_D)
    s.px(10, 22, WOOD_D)
    s.px(9, 28, WOOD_HI)
    # bevelled top
    s.rect(8, 6, 11, 8, WOOD_L)
    s.px(8, 6, WOOD_HI)
    s.px(11, 6, WOOD_M)
    # rope coil around middle
    for y in (13, 15, 17, 19):
        s.line(6, y, 13, y, ROPE_M)
        s.px(6, y, ROPE_L)
        s.px(13, y, ROPE_D)
        s.line(7, y - 1, 12, y - 1, ROPE_L)
    # hanging rope loop / tail
    s.line(13, 17, 17, 24, ROPE_M)
    s.line(17, 24, 15, 30, ROPE_D)
    s.px(18, 23, ROPE_L)
    s.px(16, 27, ROPE_M)
    # small red cloth knot at top
    s.line(8, 10, 12, 11, CLOTH_RED)
    s.polygon([(11, 11), (13, 11), (15, 17), (12, 16)], CLOTH_RED)
    s.px(13, 13, CLOTH_HI)
    s.px(13, 17, CLOTH_D)
    # base pebbles
    for x, y, c in [(4, 34, ASH_L), (16, 35, ASH_D), (15, 33, ASH_L)]:
        s.px(x, y, c)
    return s


def rib_bones() -> Sprite:
    s = new(46, 28)
    shadow(s, 2, 21, 44, 27)
    # sand mound
    s.ellipse(3, 19, 42, 26, ASH_M)
    s.ellipse(6, 18, 34, 24, ASH_L)
    s.line(8, 19, 22, 18, ASH_HI)
    for x, y, c in [(38, 24, ASH_D), (14, 24, ASH_D), (30, 23, ASH_HI)]:
        s.px(x, y, c)
    # spine/vertebrae low arc
    s.polygon([(5, 19), (10, 16), (24, 15), (38, 17), (41, 20), (34, 21), (20, 19), (9, 21)], BONE_M)
    s.line(10, 16, 24, 15, BONE_L)
    s.line(24, 15, 37, 17, BONE_L)
    s.line(12, 20, 32, 20, BONE_S)
    for x in (13, 18, 23, 28, 33):
        s.px(x, 17, BONE_S)
        s.px(x + 1, 18, BONE_D)
    # rib arcs sticking up: three clear curved ribs, varying height
    for x0, topx, topy, x1 in [(8, 4, 9, 11), (17, 13, 4, 22), (27, 24, 6, 33)]:
        pts = [(x0, 17), ((x0 + topx) // 2, topy + 5), (topx, topy), (topx + 3, topy + 2), ((x1 + topx) // 2 + 1, topy + 6), (x1, 18)]
        for i in range(len(pts) - 1):
            s.line(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], BONE_M)
            s.line(pts[i][0], pts[i][1] + 1, pts[i + 1][0], pts[i + 1][1] + 1, BONE_S)
        s.px(topx, topy, BONE_HI)
        s.px(topx + 1, topy + 1, BONE_L)
        s.px(x0 + 1, 16, BONE_L)
        s.px(x1 - 1, 17, BONE_L)
    # broken rib tip & small shells
    s.line(37, 16, 41, 13, BONE_S)
    s.px(42, 12, BONE_M)
    for x, y in [(24, 25), (7, 23)]:
        s.px(x, y, SHELL)
        s.px(x + 1, y, BONE_S)
    return s


def ash_drift() -> Sprite:
    s = new(44, 22)
    # wind-swept ash bank: asymmetric tail to the right, no face-like symmetry
    s.polygon([(3, 17), (2, 12), (7, 9), (14, 8), (24, 7), (33, 9), (41, 14), (38, 18), (28, 19), (12, 19)], (52, 48, 46, 95))
    s.polygon([(4, 16), (4, 11), (9, 9), (16, 8), (25, 7), (33, 10), (39, 14), (36, 17), (26, 18), (12, 18)], ASH_M)
    s.polygon([(6, 12), (11, 9), (18, 8), (25, 8), (31, 10), (26, 12), (17, 13), (9, 14)], ASH_L)
    s.line(9, 10, 17, 8, ASH_HI)
    s.line(20, 9, 26, 9, ASH_HI)
    # wind streaks and layered tail
    for x0, y0, ln, c in [(5, 14, 7, ASH_L), (14, 15, 9, ASH_D), (25, 12, 8, ASH_L), (29, 15, 8, ASH_D), (22, 17, 7, ASH_D)]:
        s.line(x0, y0, x0 + ln, y0, c)
    for x, y, c in [(11, 11, ASH_HI), (21, 13, ASH_HI), (34, 13, ASH_L), (38, 15, ASH_M), (6, 16, ASH_D), (18, 16, ASH_M)]:
        s.px(x, y, c)
    # charred twigs and small charcoal chunks
    s.line(13, 9, 10, 3, WOOD_D)
    s.line(14, 9, 17, 4, WOOD_M)
    s.px(9, 2, WOOD_M)
    s.line(31, 13, 36, 8, WOOD_D)
    s.px(37, 7, WOOD_M)
    for x, y, c in [(22, 14, WOOD_D), (23, 14, WOOD_M), (7, 15, WOOD_D), (28, 16, WOOD_D)]:
        s.px(x, y, c)
    # single ember fleck off-center
    s.px(26, 15, EMBER_D)
    s.px(27, 15, EMBER_M)
    return s


def salt_patch() -> Sprite:
    s = new(44, 20)
    # irregular broken salt crust rather than one clean oval
    s.polygon([(2, 13), (4, 8), (10, 5), (19, 4), (28, 6), (35, 5), (41, 9), (40, 14), (34, 17), (24, 16), (15, 18), (7, 17)], (38, 34, 32, 85))
    s.polygon([(3, 13), (5, 9), (11, 6), (19, 5), (28, 7), (35, 6), (39, 10), (38, 13), (32, 15), (24, 14), (16, 16), (8, 15)], SALT_M)
    s.polygon([(6, 11), (11, 7), (19, 6), (27, 8), (32, 8), (34, 10), (26, 11), (18, 11), (11, 13)], SALT_L)
    s.line(11, 8, 18, 6, SALT_HI)
    s.line(21, 7, 27, 8, SALT_HI)
    s.line(30, 9, 33, 9, SALT_HI)
    # cracks
    for pts in [[(7, 10), (13, 11), (19, 9), (26, 11), (33, 10)], [(12, 14), (18, 13), (24, 15), (31, 13), (36, 14)]]:
        for i in range(len(pts) - 1):
            s.line(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], SALT_D)
    # detached flakes around edge
    for x, y, c in [(4, 17, SALT_M), (6, 18, SALT_D), (37, 16, SALT_L), (39, 17, SALT_D), (25, 18, SALT_M), (17, 17, SALT_L), (11, 16, SALT_M)]:
        s.px(x, y, c)
    for x, y, c in [(20, 11, SALT_D), (21, 12, SALT_D), (28, 15, SALT_D), (9, 13, SALT_D)]:
        s.px(x, y, c)
    # small shells on the crust
    for x, y in [(34, 11), (8, 8)]:
        s.px(x, y, SHELL)
        s.px(x + 1, y, (186, 160, 138))
    return s


def foam_strip(frame: int = 0) -> Sprite:
    s = new(64, 16)
    # wet teal base band
    s.rect(0, 10, 63, 15, FOAM_DD)
    s.rect(0, 11, 63, 15, FOAM_D)
    s.rect(0, 13, 63, 15, FOAM_DD)
    # undulating foam line, shifted by frame for 2-frame surf loop
    shift = 0 if frame == 0 else 3
    y_base = 8
    for x in range(64):
        wave = int(round(sin_wave(x + shift) * 1.6))
        y = y_base + wave
        if wave > 0:
            s.px(x, y, FOAM_HI)
            s.px(x, y + 1, FOAM_L)
            s.px(x, y + 2, FOAM_M)
        else:
            s.px(x, y + 1, FOAM_L)
            s.px(x, y + 2, FOAM_M)
        if (x + shift * 2) % 13 in (4, 5, 6):
            s.px(x, y - 1, FOAM_HI)
        if (x + shift) % 17 == 2:
            s.px(x, y + 3, FOAM_L)
        if (x + shift) % 19 == 9:
            s.px(x, 12, FOAM_M)
    # few floating bubbles
    for cx, cy in [(8, 6), (25, 5), (43, 7), (57, 6)]:
        bx = (cx + shift * 2) % 62
        s.px(bx, cy, FOAM_HI)
        s.px(bx + 1, cy, FOAM_L)
    return s


def sin_wave(x: float) -> float:
    import math
    return math.sin(x * 0.16) * 0.65 + math.sin(x * 0.37 + 1.2) * 0.35


def obsidian_shard() -> Sprite:
    s = new(32, 38)
    shadow(s, 3, 32, 29, 37)
    # base rubble/sand
    s.ellipse(3, 31, 29, 37, ASH_M)
    s.ellipse(6, 31, 22, 35, ASH_L)
    s.px(10, 32, ASH_HI)
    # main shard
    s.polygon([(10, 34), (8, 18), (13, 5), (17, 2), (21, 12), (22, 34)], OBS_1)
    s.polygon([(12, 33), (10, 19), (14, 8), (17, 5), (17, 33)], OBS_2)
    s.line(13, 7, 15, 4, OBS_3)
    s.line(11, 19, 13, 9, OBS_3)
    s.polygon([(21, 34), (20, 19), (24, 8), (27, 15), (26, 34)], OBS_1)
    s.line(23, 12, 24, 8, OBS_2)
    s.polygon([(4, 35), (3, 25), (7, 20), (10, 28), (9, 35)], OBS_1)
    s.line(6, 23, 7, 21, OBS_2)
    # ember cracks on main shard
    s.line(15, 15, 17, 21, EMBER_D)
    s.line(17, 21, 16, 27, EMBER_M)
    s.line(16, 27, 18, 31, EMBER_D)
    s.px(15, 16, EMBER_L)
    s.px(17, 22, EMBER_L)
    s.px(16, 27, EMBER_L)
    s.px(17, 30, EMBER_M)
    s.px(23, 24, EMBER_D)
    s.px(24, 25, EMBER_M)
    # highlights & chips
    for x, y, c in [(10, 15, OBS_3), (9, 27, OBS_2), (22, 18, OBS_2), (25, 22, OBS_3), (5, 29, OBS_2)]:
        s.px(x, y, c)
    # dry sand bits at base
    for x, y, c in [(3, 34, ASH_D), (28, 35, ASH_L), (18, 35, ASH_D)]:
        s.px(x, y, c)
    return s


def rune_slab() -> Sprite:
    s = new(38, 30)
    shadow(s, 2, 24, 36, 29)
    # sand/ash mound
    s.ellipse(2, 23, 36, 29, ASH_M)
    s.ellipse(5, 22, 27, 26, ASH_L)
    # broken slab leaning
    s.polygon([(7, 26), (8, 10), (14, 5), (27, 7), (30, 13), (29, 26)], BASALT_D)
    s.polygon([(9, 25), (10, 11), (15, 7), (26, 9), (28, 14), (27, 25)], BASALT_M)
    # lit top edge & broken corner
    s.line(10, 11, 15, 7, BASALT_L)
    s.line(15, 7, 26, 9, BASALT_L)
    s.line(26, 9, 28, 14, BASALT_HI)
    s.polygon([(27, 7), (33, 9), (30, 13)], BASALT_D)
    s.line(28, 8, 32, 9, BASALT_M)
    # cracks
    s.line(21, 11, 19, 17, BASALT_D)
    s.line(19, 17, 22, 21, BASALT_D)
    s.line(12, 20, 15, 24, BASALT_D)
    # glowing rune
    s.line(16, 12, 16, 22, EMBER_M)
    s.line(16, 12, 19, 14, EMBER_L)
    s.line(16, 17, 19, 15, EMBER_L)
    s.line(16, 17, 19, 19, EMBER_M)
    s.line(16, 22, 19, 21, EMBER_D)
    s.px(16, 14, EMBER_HI)
    s.px(16, 17, EMBER_HI)
    s.px(17, 13, EMBER_L)
    # ash & pebbles
    for x, y, c in [(5, 25, ASH_HI), (12, 27, ASH_D), (31, 26, ASH_L), (24, 27, ASH_D)]:
        s.px(x, y, c)
    return s


def dead_salt_bush() -> Sprite:
    s = new(32, 26)
    shadow(s, 2, 21, 29, 25)
    s.ellipse(4, 20, 27, 25, ASH_M)
    s.ellipse(7, 20, 20, 23, ASH_L)
    branches = [
        [(15, 22), (14, 15), (11, 9), (8, 5)],
        [(16, 18), (19, 12), (20, 6)],
        [(15, 19), (21, 16), (25, 11)],
        [(14, 16), (9, 14), (5, 11)],
        [(18, 14), (23, 9), (27, 7)],
        [(12, 12), (12, 7)],
        [(18, 18), (23, 18), (27, 16)],
    ]
    for pts in branches:
        for i in range(len(pts) - 1):
            s.line(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], WOOD_M if i == 0 else BONE_S)
    # salt crystals on tips
    for x, y, c in [(8, 5, SALT_HI), (20, 6, SALT_HI), (27, 7, SALT_HI), (5, 11, SALT_L), (12, 7, SALT_HI),
                    (25, 11, SALT_L), (27, 16, SALT_L), (10, 10, SALT_L), (22, 9, SALT_L)]:
        s.px(x, y, c)
    for x, y, c in [(11, 12, WOOD_D), (19, 14, WOOD_D), (15, 15, WOOD_D), (21, 17, WOOD_D), (14, 12, BONE_M), (17, 11, BONE_M)]:
        s.px(x, y, c)
    return s


PROPS = [
    ("bone_waypost", bone_waypost),
    ("rope_post", rope_post),
    ("rib_bones", rib_bones),
    ("ash_drift", ash_drift),
    ("salt_patch", salt_patch),
    ("foam_strip_a", lambda: foam_strip(0)),
    ("foam_strip_b", lambda: foam_strip(1)),
    ("obsidian_shard", obsidian_shard),
    ("rune_slab", rune_slab),
    ("dead_salt_bush", dead_salt_bush),
]


def build_all() -> None:
    for name, fn in PROPS:
        sp = fn()
        sp.save_png(os.path.join(OUT, name + ".png"), scale=1)
        sp.save_png(os.path.join(OUT, name + "_4x.png"), scale=4)
    # preview strip on bg colors matching coast ground/sand
    bgs = {"rib_bones": (70, 58, 48), "ash_drift": (76, 66, 56), "salt_patch": (86, 74, 60),
           "foam_strip_a": (42, 78, 83), "foam_strip_b": (42, 78, 83),
           "bone_waypost": (78, 66, 54), "rope_post": (78, 66, 54),
           "obsidian_shard": (76, 66, 56), "rune_slab": (76, 66, 56), "dead_salt_bush": (84, 72, 58)}
    pad, gap = 14, 20
    total_w = sum(fn().w for _, fn in PROPS) + gap * (len(PROPS) - 1) + pad * 2
    max_h = max(fn().h for _, fn in PROPS) + pad * 2
    sheet = Sprite(total_w, max_h)
    sheet.rect(0, 0, total_w - 1, max_h - 1, (66, 56, 46))
    x = pad
    for name, fn in PROPS:
        sp = fn()
        bg = bgs.get(name, (66, 56, 46))
        im = sp.composite(1)
        y = max_h - pad - sp.h
        for yy in range(sp.h):
            for xx in range(sp.w):
                c = im.getpixel((xx, yy))
                if c[3] > 0:
                    a = c[3] / 255.0
                    r = int(c[0] * a + bg[0] * (1 - a))
                    g = int(c[1] * a + bg[1] * (1 - a))
                    b = int(c[2] * a + bg[2] * (1 - a))
                    sheet.px(x + xx, y + yy, (r, g, b, 255))
        x += sp.w + gap
    sheet.save_png(os.path.join(HERE, "preview_coast.png"), scale=4, bg=None)
    print("done")


if __name__ == "__main__":
    build_all()
