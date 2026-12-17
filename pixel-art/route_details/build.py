"""Concept prop masters for 120 Birch Trail and 140 Ash Way roadside details.

Run from repo root:
    python -B pixel-art/route_details/build.py

Writes 1x prop masters to pixel-art/route_details/props/ and 5x preview boards
to pixel-art/route_details/. Concept boards for the Desktop are built by
compose_concept.py from these masters.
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
    s.ellipse(x0, y0, x1, y1, (16, 22, 18, 80))


# ------------------------------------------------------------------ 120 Birch Trail palette
BARK_HI = (236, 231, 212)
BARK_L = (214, 208, 188)
BARK_M = (178, 172, 152)
BARK_S = (134, 130, 114)
BARK_D = (72, 68, 60)

MOSS_D = (52, 74, 48)
MOSS_M = (86, 110, 66)
MOSS_L = (122, 146, 84)
MOSS_HI = (158, 178, 108)

STONE_D = (68, 74, 72)
STONE_M = (104, 110, 102)
STONE_L = (140, 144, 130)
STONE_HI = (172, 174, 154)

WOOD_D = (72, 56, 40)
WOOD_M = (116, 92, 58)
WOOD_L = (154, 126, 82)
WOOD_HI = (190, 160, 106)
RING_D = (118, 96, 68)
RING_L = (190, 168, 128)

MUSH_D = (98, 68, 44)
MUSH_M = (150, 106, 64)
MUSH_L = (196, 152, 92)
MUSH_HI = (226, 202, 154)
STEM_L = (210, 198, 166)
STEM_S = (164, 152, 122)

FLOWER_P = (232, 228, 204)
FLOWER_C = (218, 184, 92)
FLOWER_B = (188, 204, 206)


def fallen_birch_log() -> Sprite:
    s = new(66, 32)
    shadow(s, 3, 23, 62, 31)
    # main trunk silhouette
    s.circle(14, 16, 7, BARK_M)
    s.circle(49, 15, 6, BARK_M)
    s.rect(14, 9, 49, 22, BARK_M)
    # lit top and shaded underside
    s.rect(10, 9, 50, 11, BARK_L)
    s.px(13, 9, BARK_HI)
    s.rect(12, 15, 54, 19, BARK_S)
    s.rect(15, 21, 51, 22, BARK_S)
    s.rect(16, 20, 50, 21, BARK_M)
    # birch lenticel marks
    for x0, y0, ln in [(16, 12, 4), (23, 15, 5), (29, 12, 3), (35, 17, 4), (41, 13, 3), (20, 18, 3), (31, 19, 4), (46, 16, 3)]:
        s.rect(x0, y0, x0 + ln - 1, y0, BARK_D)
    for x0, y0 in [(22, 13), (38, 15), (45, 11)]:
        s.px(x0, y0, BARK_D)
    # broken branch stub
    s.polygon([(28, 10), (27, 3), (30, 2), (32, 9)], BARK_M)
    s.line(28, 3, 27, 9, BARK_L)
    s.px(30, 2, BARK_HI)
    s.line(31, 5, 32, 9, BARK_S)
    s.px(29, 2, BARK_D)
    s.px(30, 3, BARK_D)
    # cut end with rings on the right
    s.ellipse(48, 9, 59, 21, BARK_S)
    s.ellipse(49, 10, 56, 20, RING_L)
    s.ellipse(51, 12, 54, 18, RING_D)
    s.px(51, 14, RING_L)
    s.px(52, 15, RING_L)
    # moss cap clusters on top (dense patches, not stray specks)
    for x0, y0, w in [(14, 8, 5), (22, 7, 4), (32, 8, 5), (39, 9, 4)]:
        s.rect(x0, y0 + 1, x0 + w - 1, y0 + 2, MOSS_D)
        s.rect(x0, y0, x0 + w - 1, y0 + 1, MOSS_M)
        s.line(x0 + 1, y0, x0 + w - 2, y0, MOSS_L)
        s.px(x0 + 1, y0, MOSS_HI)
        s.px(x0 + w - 2, y0, MOSS_HI)
    s.rect(13, 13, 15, 15, MOSS_D)
    s.line(13, 13, 15, 13, MOSS_L)
    s.px(14, 13, MOSS_HI)
    s.px(14, 14, MOSS_M)
    # small shelf mushroom on the shaded side
    s.rect(38, 18, 44, 20, STEM_L)
    s.line(38, 18, 44, 18, STEM_S)
    s.line(39, 19, 43, 19, MUSH_L)
    s.px(44, 17, MUSH_L)
    s.px(45, 18, MUSH_D)
    # small fern sprig and grass tufts at base
    s.line(57, 23, 58, 18, MOSS_M)
    s.line(57, 21, 60, 19, MOSS_L)
    s.line(57, 21, 55, 19, MOSS_L)
    for x, y, c in [(8, 23, MOSS_M), (9, 22, MOSS_L), (10, 22, MOSS_M), (41, 24, MOSS_M), (42, 23, MOSS_L), (55, 23, MOSS_M)]:
        s.px(x, y, c)
    return s


def mushroom_cluster() -> Sprite:
    s = new(24, 20)
    shadow(s, 2, 16, 22, 19)
    # stems
    for x0, y0, x1, y1 in [(5, 10, 7, 16), (10, 7, 13, 16), (16, 11, 18, 16)]:
        s.rect(x0, y0, x1, y1, STEM_L)
        s.rect(x1, y0 + 1, x1, y1, STEM_S)
    # caps
    s.ellipse(1, 6, 10, 11, MUSH_D)
    s.ellipse(2, 5, 9, 9, MUSH_M)
    s.ellipse(3, 5, 8, 7, MUSH_L)
    s.px(4, 5, MUSH_HI)
    s.ellipse(6, 2, 17, 8, MUSH_D)
    s.ellipse(7, 2, 16, 7, MUSH_L)
    s.ellipse(8, 2, 13, 5, MUSH_HI)
    s.rect(7, 8, 16, 8, MUSH_D)
    s.ellipse(13, 7, 22, 12, MUSH_D)
    s.ellipse(14, 7, 21, 10, MUSH_M)
    s.ellipse(15, 7, 19, 9, MUSH_L)
    # cream spots
    for x, y in [(9, 4), (13, 5), (11, 6), (4, 7), (17, 9), (19, 9)]:
        s.px(x, y, MUSH_HI)
    # moss/grass base
    for x, y, c in [(3, 16, MOSS_M), (4, 15, MOSS_L), (9, 15, MOSS_M), (14, 16, MOSS_M), (20, 15, MOSS_L), (21, 16, MOSS_D)]:
        s.px(x, y, c)
    return s


def river_reeds_a() -> Sprite:
    s = new(30, 40)
    # water ripples at base
    s.ellipse(3, 34, 27, 39, (122, 164, 160, 70))
    s.line(5, 36, 12, 36, (186, 214, 206, 95))
    s.line(17, 37, 24, 37, (186, 214, 206, 85))
    # stems & blades
    for x0, y0, x1, y1, c in [
        (8, 34, 6, 10, MOSS_D), (12, 34, 15, 4, MOSS_M), (17, 34, 19, 9, MOSS_D),
        (21, 34, 25, 15, MOSS_M), (5, 34, 2, 20, MOSS_M), (24, 34, 28, 26, MOSS_D),
        (14, 34, 11, 22, MOSS_L),
    ]:
        s.line(x0, y0, x1, y1, c)
        s.line(x0 + 1, y0, x1 + 1, y1, MOSS_D)
    # leaf blades
    s.polygon([(9, 34), (3, 26), (1, 31)], MOSS_M)
    s.line(9, 33, 3, 27, MOSS_L)
    s.polygon([(19, 34), (26, 28), (27, 33)], MOSS_M)
    s.line(20, 33, 25, 29, MOSS_L)
    s.line(16, 30, 22, 21, MOSS_L)
    # cattail heads
    for cx, top in [(15, 4), (7, 9), (25, 14), (19, 9)]:
        s.line(cx, top, cx, top + 6, WOOD_L)
        s.line(cx + 1, top, cx + 1, top + 6, WOOD_D)
        s.px(cx + 1, top - 1, WOOD_HI)
    # dry tips
    s.px(11, 21, (170, 156, 104))
    s.px(27, 25, (170, 156, 104))
    return s


def river_reeds_b() -> Sprite:
    s = new(26, 32)
    s.ellipse(2, 27, 24, 31, (122, 164, 160, 70))
    s.line(4, 29, 10, 29, (186, 214, 206, 90))
    s.line(15, 30, 21, 30, (186, 214, 206, 80))
    for x0, y0, x1, y1, c in [
        (9, 28, 7, 12, MOSS_D), (14, 28, 16, 7, MOSS_M),
        (19, 28, 22, 14, MOSS_D), (5, 28, 3, 19, MOSS_M),
    ]:
        s.line(x0, y0, x1, y1, c)
    s.polygon([(12, 28), (5, 20), (4, 25)], MOSS_M)
    s.line(11, 27, 5, 21, MOSS_L)
    s.polygon([(17, 28), (23, 22), (23, 27)], MOSS_M)
    s.line(18, 27, 22, 23, MOSS_L)
    for cx, top in [(16, 7), (7, 12)]:
        s.line(cx, top, cx, top + 5, WOOD_L)
        s.line(cx + 1, top, cx + 1, top + 5, WOOD_D)
        s.px(cx + 1, top - 1, WOOD_HI)
    s.px(3, 18, (170, 156, 104))
    return s


def mossy_roadside_rock() -> Sprite:
    s = new(30, 24)
    shadow(s, 2, 18, 28, 23)
    # small right stone
    s.ellipse(17, 13, 27, 22, STONE_D)
    s.ellipse(18, 12, 26, 19, STONE_M)
    s.line(19, 12, 24, 12, STONE_L)
    # main boulder
    s.polygon([(3, 21), (2, 14), (6, 8), (13, 5), (20, 8), (23, 14), (22, 21)], STONE_D)
    s.polygon([(4, 20), (4, 14), (8, 9), (13, 7), (19, 9), (21, 14), (20, 20)], STONE_M)
    s.polygon([(6, 12), (9, 8), (14, 6), (18, 8), (12, 9)], STONE_L)
    s.line(7, 11, 11, 8, STONE_HI)
    # cracks & shadow facet
    s.line(14, 11, 12, 16, STONE_D)
    s.line(12, 16, 14, 20, STONE_D)
    s.line(18, 12, 21, 15, STONE_D)
    s.rect(8, 17, 18, 20, STONE_M)
    s.rect(9, 20, 19, 21, STONE_D)
    # moss cap
    for x, y, c in [(5, 13, MOSS_D), (6, 12, MOSS_M), (7, 11, MOSS_L), (8, 10, MOSS_L), (9, 10, MOSS_M),
                    (10, 9, MOSS_M), (11, 8, MOSS_L), (12, 8, MOSS_HI), (13, 9, MOSS_L), (14, 10, MOSS_M),
                    (10, 11, MOSS_D), (12, 11, MOSS_M), (8, 13, MOSS_M), (9, 14, MOSS_D), (15, 11, MOSS_D)]:
        s.px(x, y, c)
    # tiny fern sprig + grass
    s.line(25, 20, 23, 14, MOSS_M)
    s.line(25, 19, 27, 15, MOSS_L)
    s.px(22, 16, MOSS_L)
    s.px(26, 16, MOSS_M)
    s.px(1, 20, MOSS_M)
    s.px(3, 19, MOSS_L)
    return s


def wildflower_patch() -> Sprite:
    s = new(26, 20)
    shadow(s, 3, 16, 23, 19)
    # stems & leaves
    for x0, y0, x1, y1 in [(6, 16, 5, 11), (11, 16, 12, 8), (16, 16, 15, 10), (20, 16, 21, 12), (9, 16, 8, 12)]:
        s.line(x0, y0, x1, y1, MOSS_M)
    for x, y, c in [(4, 15, MOSS_D), (5, 14, MOSS_L), (7, 15, MOSS_M), (9, 15, MOSS_L),
                    (13, 15, MOSS_D), (15, 15, MOSS_M), (18, 15, MOSS_L), (21, 15, MOSS_D),
                    (12, 13, MOSS_M), (16, 13, MOSS_L), (3, 16, MOSS_M), (23, 16, MOSS_M)]:
        s.px(x, y, c)
    # blossoms
    def flower(cx: int, cy: int, petals: tuple, center: tuple) -> None:
        for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
            s.px(cx + dx, cy + dy, petals)
        s.px(cx, cy, center)
        s.px(cx - 1, cy - 1, petals)
    flower(5, 10, FLOWER_P, FLOWER_C)
    flower(12, 7, FLOWER_P, FLOWER_C)
    flower(15, 9, FLOWER_B, FLOWER_C)
    flower(21, 11, FLOWER_P, FLOWER_C)
    flower(8, 12, FLOWER_P, FLOWER_C)
    s.px(17, 12, FLOWER_P)
    s.px(18, 13, FLOWER_B)
    return s


def birch_stump_carved() -> Sprite:
    s = new(28, 26)
    shadow(s, 2, 20, 26, 25)
    # roots
    s.polygon([(4, 23), (1, 19), (5, 18), (8, 20)], BARK_S)
    s.polygon([(23, 23), (27, 19), (24, 18), (20, 20)], BARK_M)
    s.rect(7, 19, 21, 23, BARK_M)
    s.line(8, 22, 20, 22, BARK_S)
    # trunk
    s.polygon([(6, 21), (7, 11), (11, 8), (17, 8), (21, 11), (22, 21)], BARK_L)
    s.rect(6, 14, 8, 21, BARK_M)
    s.rect(20, 11, 22, 21, BARK_S)
    # lenticels
    for x0, y0, ln in [(10, 13, 3), (15, 16, 4), (9, 18, 2), (17, 12, 2), (13, 19, 3)]:
        s.rect(x0, y0, x0 + ln - 1, y0, BARK_D)
    # top cut
    s.ellipse(7, 6, 21, 12, BARK_S)
    s.ellipse(8, 6, 20, 10, RING_L)
    s.ellipse(11, 7, 17, 9, RING_D)
    s.px(14, 8, RING_L)
    # carved trail mark (small arrow-rune) + thin cloth ribbon with knot and tail
    s.line(13, 11, 13, 15, WOOD_D)
    s.line(11, 13, 15, 13, WOOD_D)
    s.px(13, 10, WOOD_D)
    s.px(13, 16, WOOD_D)
    s.line(8, 16, 17, 17, (158, 86, 68))
    s.rect(16, 16, 18, 18, (176, 102, 78))
    s.polygon([(18, 18), (21, 17), (23, 22), (20, 21)], (150, 82, 68))
    s.line(21, 19, 22, 22, (112, 60, 50))
    s.px(19, 21, (106, 56, 48))
    s.px(17, 17, (206, 158, 96))
    # moss on roots
    for x, y, c in [(3, 20, MOSS_D), (4, 19, MOSS_M), (5, 19, MOSS_L), (23, 20, MOSS_M), (24, 19, MOSS_L), (11, 21, MOSS_M), (12, 22, MOSS_D), (10, 20, MOSS_L)]:
        s.px(x, y, c)
    return s


# ------------------------------------------------------------------ 140 Ash Way palette
ASH_0 = (34, 30, 30)
ASH_1 = (54, 46, 42)
ASH_2 = (82, 68, 58)
ASH_3 = (112, 94, 78)
ASH_4 = (138, 124, 106)
ASH_5 = (166, 152, 130)

LAVA_D = (112, 34, 18)
LAVA_R = (188, 58, 24)
LAVA_O = (236, 118, 40)
LAVA_Y = (252, 176, 72)
LAVA_C = (255, 230, 150)

RUST_D = (72, 42, 30)
RUST_M = (114, 66, 42)
RUST_L = (154, 94, 56)

DEAD_D = (54, 42, 36)
DEAD_M = (84, 64, 50)
DEAD_L = (118, 90, 66)
DEAD_HI = (148, 118, 86)


def charred_signpost() -> Sprite:
    s = new(32, 48)
    shadow(s, 4, 43, 28, 47)
    # tilted post
    s.polygon([(11, 45), (15, 45), (21, 8), (17, 7)], ASH_1)
    s.line(15, 43, 20, 9, ASH_2)
    s.line(12, 44, 16, 10, ASH_0)
    s.px(18, 7, ASH_3)
    # ash pile at base
    s.ellipse(7, 42, 25, 46, ASH_3)
    s.ellipse(9, 42, 20, 44, ASH_4)
    s.px(13, 41, ASH_5)
    # main board (tilted, split at right)
    s.polygon([(3, 16), (24, 13), (26, 21), (5, 24)], ASH_1)
    s.polygon([(4, 17), (23, 15), (24, 20), (5, 22)], ASH_2)
    s.line(5, 17, 22, 15, ASH_3)
    s.line(5, 22, 23, 20, ASH_0)
    # split missing corner + nail
    s.polygon([(24, 13), (28, 14), (26, 18), (25, 21)], ASH_1)
    s.px(22, 16, ASH_0)
    s.px(21, 17, RUST_L)
    s.px(20, 18, RUST_M)
    # hanging broken lower sign
    s.polygon([(6, 25), (16, 24), (14, 30), (9, 33), (5, 30)], ASH_1)
    s.line(7, 26, 14, 25, ASH_2)
    s.line(8, 30, 12, 29, ASH_0)
    # charred cracks & glowing embers
    for x, y, c in [(10, 18, ASH_0), (14, 17, ASH_0), (17, 19, ASH_0), (14, 26, ASH_0), (16, 39, LAVA_D),
                    (15, 36, LAVA_R), (13, 28, LAVA_O), (12, 29, LAVA_R), (22, 22, LAVA_D)]:
        s.px(x, y, c)
    s.px(14, 37, LAVA_Y)
    # dead grass tufts
    for x, y, c in [(5, 43, ASH_2), (4, 42, ASH_3), (26, 43, ASH_2), (27, 42, ASH_3)]:
        s.px(x, y, c)
    return s


def ember_cairn() -> Sprite:
    s = new(34, 26)
    shadow(s, 2, 19, 32, 25)
    # pit base
    s.ellipse(4, 12, 30, 23, ASH_0)
    s.ellipse(7, 14, 27, 21, (44, 34, 30))
    # glow core
    s.ellipse(10, 15, 24, 20, LAVA_D)
    s.ellipse(12, 16, 22, 19, LAVA_R)
    s.ellipse(14, 16, 19, 18, LAVA_O)
    s.rect(15, 17, 18, 18, LAVA_Y)
    s.px(16, 17, LAVA_C)
    # charred logs across
    s.line(7, 16, 20, 20, ASH_1)
    s.line(7, 17, 20, 21, ASH_0)
    s.line(25, 16, 13, 21, ASH_1)
    s.line(25, 17, 13, 22, ASH_0)
    s.px(11, 19, LAVA_R)
    s.px(21, 19, LAVA_O)
    # ring of stones
    for cx, cy, rx, ry, col, hi in [
        (6, 16, 3, 2, ASH_2, ASH_3), (11, 13, 3, 2, ASH_2, ASH_4), (18, 12, 4, 2, ASH_2, ASH_3),
        (25, 14, 3, 2, ASH_2, ASH_4), (28, 18, 3, 2, ASH_1, ASH_3), (22, 21, 3, 2, ASH_2, ASH_3),
        (14, 22, 3, 2, ASH_2, ASH_4), (8, 20, 3, 2, ASH_1, ASH_3),
    ]:
        s.ellipse(cx - rx, cy - ry, cx + rx, cy + ry, col)
        s.line(cx - rx + 1, cy - ry + 1, cx + rx - 1, cy - ry + 1, hi)
    # ash spill
    for x, y, c in [(3, 21, ASH_3), (4, 22, ASH_2), (30, 21, ASH_3), (29, 22, ASH_2), (17, 23, ASH_3)]:
        s.px(x, y, c)
    # rising embers
    for x, y, c in [(14, 9, LAVA_O), (19, 7, LAVA_Y), (16, 4, LAVA_R), (22, 10, LAVA_O), (12, 6, LAVA_R)]:
        s.px(x, y, c)
    return s


def scorched_cargo_debris() -> Sprite:
    s = new(44, 30)
    shadow(s, 2, 24, 42, 29)
    # crate body tilted broken, face lit from top-left
    s.polygon([(3, 12), (21, 9), (24, 24), (5, 25)], ASH_1)
    s.polygon([(5, 13), (19, 11), (21, 21), (6, 22)], ASH_2)
    # plank seams and cross brace
    s.line(6, 15, 19, 13, ASH_1)
    s.line(6, 18, 20, 16, ASH_1)
    s.line(6, 21, 20, 19, ASH_1)
    s.line(8, 14, 14, 21, ASH_3)
    s.line(15, 12, 20, 17, ASH_0)
    s.line(5, 13, 18, 11, ASH_3)
    s.rect(4, 13, 5, 14, RUST_M)
    s.px(4, 13, RUST_L)
    s.px(21, 20, RUST_D)
    # open lid leaning, flipped
    s.polygon([(18, 9), (30, 4), (34, 10), (22, 15)], ASH_1)
    s.polygon([(20, 9), (29, 6), (31, 9), (23, 12)], ASH_2)
    s.line(21, 9, 28, 7, ASH_3)
    s.line(23, 11, 30, 9, ASH_0)
    s.px(18, 9, ASH_3)
    # splintered corner & burnt edge
    s.polygon([(3, 12), (1, 16), (4, 18)], ASH_1)
    s.polygon([(1, 16), (2, 20), (4, 18)], ASH_0)
    s.px(4, 24, ASH_0)
    s.px(10, 23, ASH_0)
    s.px(17, 22, ASH_0)
    # spilled barrel on right: broken rim instead of a face-like opening
    s.ellipse(28, 14, 41, 26, ASH_1)
    s.ellipse(30, 15, 39, 24, ASH_2)
    s.rect(31, 16, 38, 17, ASH_3)
    s.line(32, 16, 32, 22, RUST_D)
    s.line(37, 16, 37, 22, RUST_D)
    s.line(30, 19, 39, 19, ASH_0)
    s.line(31, 23, 38, 23, ASH_0)
    s.polygon([(32, 14), (38, 14), (40, 16), (36, 17), (33, 16)], ASH_0)
    s.line(33, 14, 37, 14, ASH_3)
    s.px(31, 15, ASH_1)
    s.px(39, 17, ASH_1)
    # fallen plank shard
    s.polygon([(22, 25), (29, 23), (31, 25), (24, 27)], ASH_2)
    s.line(23, 25, 28, 24, ASH_3)
    # spilled ash/charcoal lumps
    for x, y, c in [(25, 23, ASH_2), (27, 25, ASH_1), (41, 25, ASH_2), (40, 26, ASH_0), (15, 25, ASH_2)]:
        s.px(x, y, c)
    # embers in cracks
    for x, y, c in [(12, 20, LAVA_R), (13, 21, LAVA_O), (8, 16, LAVA_D), (27, 20, LAVA_R), (28, 21, LAVA_Y), (33, 22, LAVA_D)]:
        s.px(x, y, c)
    return s


def charred_stump() -> Sprite:
    s = new(30, 26)
    shadow(s, 2, 20, 28, 25)
    # root flare
    s.polygon([(4, 23), (1, 19), (6, 18), (9, 20)], ASH_1)
    s.polygon([(25, 23), (28, 19), (23, 18), (20, 20)], ASH_1)
    s.rect(7, 19, 22, 23, ASH_1)
    # jagged trunk
    s.polygon([(6, 21), (7, 11), (10, 9), (12, 12), (14, 7), (17, 10), (19, 8), (22, 12), (22, 21)], ASH_1)
    s.polygon([(8, 20), (9, 12), (13, 10), (16, 12), (19, 10), (20, 13), (20, 20)], ASH_2)
    s.line(9, 12, 11, 10, ASH_3)
    s.line(16, 10, 18, 11, ASH_3)
    # charred cracks with glow
    s.line(14, 12, 14, 19, ASH_0)
    s.line(14, 15, 17, 18, ASH_0)
    s.line(11, 14, 11, 20, ASH_0)
    for x, y, c in [(14, 19, LAVA_R), (13, 20, LAVA_D), (15, 18, LAVA_O), (16, 22, LAVA_D), (12, 21, ASH_0)]:
        s.px(x, y, c)
    s.px(15, 19, LAVA_Y)
    # ash ring & pale highlights
    s.ellipse(3, 22, 27, 25, ASH_3)
    s.line(6, 24, 13, 24, ASH_4)
    s.px(19, 23, ASH_4)
    for x, y, c in [(10, 16, ASH_3), (19, 16, ASH_3), (18, 12, ASH_4)]:
        s.px(x, y, c)
    return s


def dead_bramble() -> Sprite:
    s = new(30, 24)
    shadow(s, 2, 19, 27, 23)
    # gnarled main branches and finer twigs
    branches = [
        [(14, 20), (13, 13), (10, 8), (7, 3)],
        [(14, 15), (17, 10), (18, 4)],
        [(14, 17), (19, 14), (24, 9)],
        [(13, 14), (9, 12), (4, 8)],
        [(16, 12), (21, 8), (26, 5)],
        [(11, 10), (11, 5)],
        [(17, 16), (23, 16), (27, 13)],
        [(13, 12), (7, 13), (3, 11)],
        [(16, 10), (20, 5), (22, 3)],
    ]
    for pts in branches:
        for i in range(len(pts) - 1):
            col = DEAD_M if i == 0 else ASH_2
            s.line(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], col)
            if i > 0:
                s.px(pts[i][0], pts[i][1], ASH_3)
    # thorns and ash-dusted tips
    for x, y, c in [(7, 3, ASH_4), (18, 4, ASH_4), (26, 5, ASH_4), (4, 8, ASH_3), (11, 5, ASH_4),
                    (24, 9, ASH_3), (10, 9, ASH_2), (20, 8, ASH_3), (27, 13, ASH_3), (3, 11, ASH_3),
                    (22, 3, ASH_4), (15, 14, ASH_0), (16, 10, ASH_0), (9, 13, DEAD_L), (19, 15, DEAD_L),
                    (21, 16, ASH_3), (24, 15, ASH_0), (5, 10, ASH_0), (12, 9, ASH_0), (8, 11, ASH_0),
                    (18, 12, ASH_2), (25, 7, ASH_2), (6, 6, ASH_3), (13, 15, DEAD_L)]:
        s.px(x, y, c)
    # dry ash mound at base
    for x, y, c in [(10, 20, ASH_3), (11, 21, ASH_2), (12, 20, ASH_4), (14, 20, ASH_3), (15, 21, ASH_2),
                    (17, 20, ASH_3), (18, 21, ASH_1), (13, 22, ASH_1), (16, 22, ASH_2), (8, 21, ASH_1)]:
        s.px(x, y, c)
    return s


def rune_waystone() -> Sprite:
    s = new(28, 40)
    shadow(s, 2, 34, 26, 39)
    # base rubble
    s.ellipse(3, 33, 25, 38, ASH_2)
    s.ellipse(5, 32, 20, 36, ASH_3)
    s.px(8, 32, ASH_4)
    s.px(22, 35, ASH_1)
    # tilted broken slab
    s.polygon([(7, 34), (8, 8), (13, 4), (18, 6), (21, 13), (20, 34)], ASH_1)
    s.polygon([(9, 32), (10, 9), (13, 6), (17, 9), (19, 14), (18, 32)], (72, 64, 62))
    # broken top chip
    s.polygon([(13, 4), (18, 6), (16, 9), (12, 8)], ASH_2)
    # stone highlights / cracks
    s.line(10, 10, 10, 22, (96, 86, 80))
    s.line(14, 7, 15, 12, (96, 86, 80))
    s.line(17, 15, 18, 28, ASH_0)
    s.line(12, 26, 15, 30, ASH_0)
    s.px(11, 18, ASH_3)
    s.px(16, 22, ASH_3)
    # glowing oath runes
    glow = [LAVA_R, LAVA_O, LAVA_Y]
    s.line(13, 12, 13, 26, LAVA_R)
    s.line(13, 12, 15, 14, LAVA_O)
    s.line(13, 18, 16, 16, LAVA_O)
    s.line(13, 18, 16, 20, LAVA_O)
    s.line(13, 24, 16, 26, LAVA_R)
    s.px(13, 14, LAVA_Y)
    s.px(13, 18, LAVA_Y)
    s.px(13, 22, LAVA_Y)
    s.px(14, 13, LAVA_C)
    # faint glow halo pixels
    for x, y, c in [(12, 12, (236, 118, 40, 90)), (16, 18, (236, 118, 40, 90)), (12, 24, (188, 58, 24, 90)), (17, 25, (236, 118, 40, 70))]:
        s.px(x, y, c)
    # ash & tiny dry grass at base
    for x, y, c in [(4, 35, ASH_4), (23, 34, ASH_3), (10, 36, ASH_4), (21, 37, ASH_1)]:
        s.px(x, y, c)
    return s


PROPS_120 = [
    ("fallen_birch_log", fallen_birch_log),
    ("mushroom_cluster", mushroom_cluster),
    ("river_reeds_a", river_reeds_a),
    ("river_reeds_b", river_reeds_b),
    ("mossy_roadside_rock", mossy_roadside_rock),
    ("wildflower_patch", wildflower_patch),
    ("birch_stump_carved", birch_stump_carved),
]
PROPS_140 = [
    ("charred_signpost", charred_signpost),
    ("ember_cairn", ember_cairn),
    ("scorched_cargo_debris", scorched_cargo_debris),
    ("charred_stump", charred_stump),
    ("dead_bramble", dead_bramble),
    ("rune_waystone", rune_waystone),
]


def build_all() -> None:
    for name, fn in PROPS_120 + PROPS_140:
        sp = fn()
        sp.save_png(os.path.join(OUT, name + ".png"), scale=1)
        sp.save_png(os.path.join(OUT, name + "_4x.png"), scale=4)
    # preview strips over route-like background colors
    for label, props, bg in (("preview_120", PROPS_120, (108, 124, 78)), ("preview_140", PROPS_140, (105, 105, 62))):
        imgs = [(n, fn()) for n, fn in props]
        pad = 16
        gap = 24
        total_w = sum(sp.w for _, sp in imgs) + gap * (len(imgs) - 1) + pad * 2
        max_h = max(sp.h for _, sp in imgs) + pad * 2
        sheet = Sprite(total_w, max_h)
        sheet.rect(0, 0, total_w - 1, max_h - 1, bg)
        x = pad
        for _, sp in imgs:
            im = sp.composite(1)
            y = max_h - pad - sp.h
            for yy in range(sp.h):
                for xx in range(sp.w):
                    c = im.getpixel((xx, yy))
                    if c[3] > 0:
                        # composite over background
                        base = sheet.get(x + xx, y + yy)
                        if base is not None:
                            br, bgc, bb, _ = base
                            a = c[3] / 255.0
                            sheet.px(x + xx, y + yy, (int(c[0] * a + br * (1 - a)), int(c[1] * a + bgc * (1 - a)), int(c[2] * a + bb * (1 - a))))
                        else:
                            sheet.px(x + xx, y + yy, c)
            x += sp.w + gap
        sheet.save_png(os.path.join(HERE, label + ".png"), scale=4, bg=None)
    print("done")


if __name__ == "__main__":
    build_all()
