# -*- coding: utf-8 -*-
"""NPC front-view design sheets for HeroJourney (赤冠之龙).

Art source of truth: rerun this script to regenerate every PNG.
Style: chibi pixel art matching the in-game player sprite palette
(warm saturated colors, soft dark selout, 48x64 design grid).
"""
import os
import shutil
import sys

SKILL = r"C:/Users/Lenovo/.claude/skills/pixel-art-studio/scripts"
sys.path.insert(0, SKILL)
from pixelstudio import Sprite, hex2rgba  # noqa: E402

from PIL import Image, ImageDraw, ImageFont, ImageFilter  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
EXPORT = os.path.normpath(os.path.join(HERE, "..", "..", "docs", "visual", "concept", "npc_front"))
W, H = 48, 64

FONT_R = r"C:/Windows/Fonts/msyh.ttc"
FONT_B = r"C:/Windows/Fonts/msyhbd.ttc"

INK = (46, 41, 34)
MUTED = (122, 105, 82)
FAINT = (158, 139, 112)
PAPER = (246, 239, 226)
BORDER = (214, 197, 168)
DOT = (236, 226, 208)

# ---------------------------------------------------------------- palettes
MIRA = [
    "#252031",  # 0 outline
    "#202C49",  # 1 navy dark
    "#33496F",  # 2 navy
    "#4C66A0",  # 3 navy light
    "#F2B63C",  # 4 gold
    "#B57C25",  # 5 gold dark
    "#F4E7CE",  # 6 cream
    "#D6C0A0",  # 7 cream shade
    "#5A2A24",  # 8 hair dark
    "#8C4030",  # 9 hair
    "#B55E3F",  # 10 hair light
    "#F6AD8A",  # 11 skin
    "#D9916C",  # 12 skin shade
    "#45302A",  # 13 boot leather
    "#2B2433",  # 14 eye
]
(MOUT, MNAVY_D, MNAVY, MNAVY_L, MGOLD, MGOLD_D, MCREAM, MCREAM_S,
 MHAIR_D, MHAIR, MHAIR_L, MSKIN, MSKIN_S, MBOOT, MEYE) = MIRA

GARETH = [
    "#2E2720",  # 0 outline
    "#4A525E",  # 1 steel dark
    "#8D99A8",  # 2 steel
    "#D3DBE4",  # 3 steel light
    "#3E1A1E",  # 4 oxblood dark
    "#7C2E33",  # 5 oxblood
    "#D9A441",  # 6 gold
    "#7A7368",  # 7 hair dark
    "#C9C2B4",  # 8 hair
    "#EFE9DC",  # 9 hair light
    "#E8AE86",  # 10 skin
    "#B87A57",  # 11 skin shade
    "#5A3B28",  # 12 leather
    "#2B2433",  # 13 eye
]
(GOUT, GSTEEL_D, GSTEEL, GSTEEL_L, GOX_D, GOX, GGOLD,
 GHAIR_D, GHAIR, GHAIR_L, GSKIN, GSKIN_S, GLEATHER, GEYE) = GARETH

ELAINE = [
    "#15171F",  # 0 outline
    "#242834",  # 1 habit dark
    "#3A4050",  # 2 habit
    "#545C70",  # 3 habit light
    "#EDEAE2",  # 4 white
    "#B9B6AE",  # 5 white shade
    "#F0C3A6",  # 6 skin
    "#C9906F",  # 7 skin shade
    "#FFC85A",  # 8 amber
    "#D98A2E",  # 9 amber dark
    "#C9A24E",  # 10 gold
    "#2A2422",  # 11 boot
    "#241F2A",  # 12 eye
    "#FFF3C8",  # 13 flame core
]
(EOUT, EHABIT_D, EHABIT, EHABIT_L, EWHITE, EWHITE_D, ESKIN, ESKIN_S,
 EAMBER, EAMBER_D, EGOLD, EBOOT, EEYE, EFLAME) = ELAINE


# ---------------------------------------------------------------- characters
def draw_mira():
    s = Sprite(W, H, palette=MIRA)

    # back hair (bob silhouette)
    s.ellipse(12, 8, 36, 33, MHAIR_D)
    s.rect(12, 26, 16, 36, MHAIR_D)
    s.rect(32, 26, 36, 36, MHAIR_D)
    s.polygon([(12, 33), (15, 36), (13, 40), (11, 36)], MHAIR_D)
    s.polygon([(36, 33), (33, 36), (35, 40), (37, 36)], MHAIR_D)

    # neck
    s.rect(21, 27, 27, 35, MSKIN_S)
    s.rect(22, 27, 26, 32, MSKIN)

    # face
    s.ellipse(15, 11, 33, 31, MSKIN)
    s.rect(12, 20, 14, 25, MSKIN)
    s.rect(34, 20, 36, 25, MSKIN)
    s.px(13, 24, MSKIN_S)
    s.px(35, 24, MSKIN_S)
    s.ellipse(18, 13, 34, 32, MSKIN_S, only=MSKIN)

    # eyes + nose + smile
    s.rect(18, 22, 20, 24, MEYE)
    s.rect(27, 22, 29, 24, MEYE)
    s.px(18, 24, MSKIN)
    s.px(20, 24, MSKIN)
    s.px(27, 24, MSKIN)
    s.px(29, 24, MSKIN)
    s.px(18, 22, MCREAM)
    s.px(27, 22, MCREAM)
    s.px(24, 26, MSKIN_S)
    s.px(17, 26, MSKIN_S)
    s.px(31, 26, MSKIN_S)
    s.px(22, 28, MHAIR_D)
    s.px(23, 29, MHAIR_D)
    s.px(24, 29, MHAIR_D)
    s.px(25, 28, MHAIR_D)

    # hair front: rounded cap + side-swept fringe
    s.ellipse(13, 8, 35, 19, MHAIR)
    s.polygon([(13, 16), (18, 17), (21, 21), (18, 22), (15, 20)], MHAIR)
    s.polygon([(35, 15), (31, 17), (29, 20), (32, 21), (35, 19)], MHAIR)
    # side locks
    s.polygon([(12, 17), (16, 19), (15, 33), (12, 32)], MHAIR)
    s.polygon([(36, 17), (32, 19), (33, 33), (36, 32)], MHAIR)
    # hair shading + highlight
    s.rect(13, 17, 15, 22, MHAIR_D, only=MHAIR)
    s.rect(33, 17, 35, 22, MHAIR_D, only=MHAIR)
    s.rect(13, 28, 14, 32, MHAIR_D, only=MHAIR)
    s.rect(34, 28, 35, 32, MHAIR_D, only=MHAIR)
    s.px(16, 10, MHAIR_L)
    s.px(17, 9, MHAIR_L)
    s.px(19, 8, MHAIR_L)
    s.px(22, 8, MHAIR_L)
    s.px(25, 8, MHAIR_L)
    s.px(15, 12, MHAIR_L)
    s.px(16, 11, MHAIR_L)
    s.rect(14, 33, 15, 35, MHAIR_D, only=MHAIR)
    s.rect(33, 33, 34, 35, MHAIR_D, only=MHAIR)
    # brows sit below the fringe
    s.rect(17, 20, 20, 20, MHAIR_D)
    s.rect(27, 20, 30, 20, MHAIR_D)

    # arms: puffed short sleeves, bare forearms, attached to the torso
    s.ellipse(10, 31, 17, 39, MCREAM)
    s.ellipse(31, 31, 38, 39, MCREAM)
    s.rect(11, 36, 14, 46, MSKIN)
    s.rect(34, 36, 37, 46, MSKIN)
    s.rect(13, 37, 14, 46, MSKIN_S, only=MSKIN)
    s.rect(36, 37, 37, 46, MSKIN_S, only=MSKIN)

    # cream blouse
    s.polygon([(15, 31), (33, 31), (33, 42), (31, 47), (17, 47), (15, 42)], MCREAM)
    s.ellipse(21, 33, 35, 49, MCREAM_S, only=MCREAM)

    # navy vest panels
    s.polygon([(15, 31), (21, 31), (21, 46), (15, 45)], MNAVY)
    s.polygon([(27, 31), (33, 31), (33, 45), (27, 46)], MNAVY)
    s.polygon([(19, 32), (21, 32), (21, 46), (19, 46)], MNAVY_D, only=MNAVY)
    s.polygon([(27, 32), (29, 32), (29, 46), (27, 46)], MNAVY_D, only=MNAVY)
    s.rect(15, 32, 16, 44, MNAVY_L, only=MNAVY)
    s.rect(27, 32, 28, 44, MNAVY_L, only=MNAVY)

    # collar + guild brooch + buttons
    s.line(22, 31, 24, 36, MNAVY_D)
    s.line(26, 31, 24, 36, MNAVY_D)
    s.px(23, 32, MCREAM)
    s.px(25, 32, MCREAM)
    s.rect(19, 35, 20, 36, MGOLD)
    s.px(19, 36, MGOLD_D)
    s.px(24, 38, MGOLD)
    s.px(24, 42, MGOLD)

    # belt + skirt
    s.rect(17, 44, 31, 46, MNAVY_D)
    s.rect(23, 44, 25, 46, MGOLD)
    s.px(24, 45, MGOLD_D)
    s.polygon([(17, 46), (31, 46), (35, 53), (13, 53)], MNAVY)
    s.polygon([(26, 46), (31, 46), (35, 53), (28, 53)], MNAVY_D, only=MNAVY)
    s.polygon([(17, 46), (21, 46), (18, 53), (14, 53)], MNAVY_L, only=MNAVY)
    s.rect(14, 52, 34, 52, MGOLD_D)

    # boots
    s.polygon([(16, 53), (21, 53), (22, 57), (20, 58), (16, 58)], MBOOT)
    s.polygon([(26, 53), (31, 53), (32, 58), (28, 58), (26, 57)], MBOOT)
    s.px(17, 54, MHAIR_D)
    s.px(27, 54, MHAIR_D)

    # right hand
    s.rect(34, 45, 37, 49, MSKIN)
    s.rect(37, 46, 37, 49, MSKIN_S, only=MSKIN)

    # ledger held at the left hip
    s.rect(6, 43, 18, 52, MBOOT)
    s.rect(7, 44, 17, 51, MHAIR_D)
    s.rect(17, 44, 18, 51, MCREAM)
    s.rect(17, 44, 17, 51, MCREAM_S)
    s.rect(7, 47, 16, 47, MGOLD_D)
    s.rect(13, 49, 15, 50, MGOLD)
    # left hand on the ledger
    s.rect(11, 41, 16, 44, MSKIN)
    s.rect(15, 41, 16, 44, MSKIN_S, only=MSKIN)
    s.px(12, 43, MSKIN_S)
    s.px(14, 44, MSKIN_S)

    s.outline(MOUT, where="inside")
    return s


def draw_gareth():
    s = Sprite(W, H, palette=GARETH)

    # back hair: nape and temple tufts only (he is balding)
    s.ellipse(12, 13, 36, 34, GHAIR_D)
    s.rect(12, 20, 15, 31, GHAIR_D)
    s.rect(33, 20, 36, 31, GHAIR_D)
    # temple hair: drawn behind the face so it hugs the head without a seam
    s.ellipse(12, 13, 18, 28, GHAIR)
    s.ellipse(30, 13, 36, 28, GHAIR)
    s.ellipse(12, 13, 15, 19, GHAIR_L, only=GHAIR)
    s.rect(12, 22, 14, 27, GHAIR_D, only=GHAIR)
    s.rect(34, 22, 36, 27, GHAIR_D, only=GHAIR)

    # torso: oxblood under-tunic
    s.polygon([(16, 31), (32, 31), (33, 49), (31, 53), (17, 53), (15, 49)], GOX)
    s.polygon([(26, 32), (32, 32), (33, 49), (31, 53), (26, 53)], GOX_D, only=GOX)

    # steel cuirass
    s.polygon([(16, 33), (32, 33), (33, 44), (31, 48), (17, 48), (15, 44)], GSTEEL)
    s.polygon([(27, 33), (32, 33), (33, 44), (31, 48), (27, 48)], GSTEEL_D, only=GSTEEL)
    s.polygon([(16, 33), (19, 33), (19, 47), (17, 47), (15, 44)], GSTEEL_L, only=GSTEEL)
    s.line(24, 34, 24, 43, GSTEEL_D)
    s.line(18, 36, 22, 36, GSTEEL_D)
    s.line(26, 36, 30, 36, GSTEEL_D)

    # rivets on the breastplate
    s.px(18, 39, GGOLD)
    s.px(30, 39, GGOLD)

    # belt + tabard
    s.rect(16, 44, 32, 46, GLEATHER)
    s.rect(23, 44, 25, 46, GGOLD)
    s.polygon([(21, 46), (28, 46), (28, 53), (25, 55), (21, 53)], GOX)
    s.polygon([(26, 46), (28, 46), (28, 53), (26, 54)], GOX_D, only=GOX)
    s.rect(21, 52, 27, 52, GGOLD)
    s.polygon([(22, 53), (26, 53), (24, 55)], GGOLD)
    # gold deer on the tabard
    s.px(21, 47, GGOLD)
    s.px(26, 47, GGOLD)
    s.px(22, 47, GGOLD)
    s.px(25, 47, GGOLD)
    s.rect(23, 47, 24, 49, GGOLD)
    s.px(24, 50, GGOLD)

    # pauldrons overlap the shoulders — no floating plates
    s.circle(14, 34, 5, GSTEEL, fill=True)
    s.circle(34, 34, 5, GSTEEL, fill=True)
    s.circle(12, 32, 2, GSTEEL_L, fill=True, only=GSTEEL)
    s.circle(36, 32, 2, GSTEEL_L, fill=True, only=GSTEEL)
    s.circle(14, 36, 2, GSTEEL_D, fill=True, only=GSTEEL)
    s.circle(34, 36, 2, GSTEEL_D, fill=True, only=GSTEEL)
    s.rect(10, 37, 18, 37, GSTEEL_D, only=GSTEEL)
    s.rect(30, 37, 38, 37, GSTEEL_D, only=GSTEEL)

    # right arm (hanging)
    s.rect(33, 37, 37, 47, GOX)
    s.rect(36, 38, 37, 46, GOX_D, only=GOX)
    s.rect(33, 46, 37, 50, GSTEEL)
    s.rect(34, 47, 37, 49, GSTEEL_D, only=GSTEEL)
    s.rect(33, 50, 36, 52, GSTEEL)
    s.rect(33, 50, 33, 52, GSTEEL_L)
    s.rect(34, 51, 36, 51, GSTEEL_D)

    # left arm bent down to the sword
    s.polygon([(12, 37), (16, 37), (14, 43), (10, 44), (8, 40)], GOX)
    s.polygon([(13, 38), (16, 38), (14, 43), (13, 43)], GOX_D, only=GOX)
    s.rect(8, 39, 12, 43, GSTEEL)
    s.rect(8, 39, 8, 43, GSTEEL_L)

    # sword (viewer left, point down)
    s.circle(7, 37, 2, GGOLD, fill=True)       # pommel
    s.rect(6, 39, 8, 44, GLEATHER)             # grip
    s.rect(4, 44, 10, 45, GSTEEL)              # crossguard
    s.rect(4, 44, 10, 44, GSTEEL_L)
    s.polygon([(5, 46), (9, 46), (10, 55), (7, 57), (4, 55)], GLEATHER)
    s.rect(5, 47, 5, 54, GOX_D)
    s.rect(5, 55, 9, 56, GSTEEL)
    s.px(7, 56, GSTEEL_L)
    # gauntlet hand gripping the sword
    s.rect(7, 41, 11, 44, GSTEEL)
    s.rect(7, 41, 7, 44, GSTEEL_L)
    s.rect(10, 41, 11, 44, GSTEEL_D, only=GSTEEL)

    # legs + greaves
    s.rect(17, 49, 21, 54, GLEATHER)
    s.rect(27, 49, 31, 54, GLEATHER)
    s.polygon([(16, 54), (22, 54), (23, 58), (16, 58)], GSTEEL)
    s.polygon([(26, 54), (32, 54), (32, 58), (25, 58)], GSTEEL)
    s.rect(16, 55, 17, 58, GSTEEL_L)
    s.rect(26, 55, 27, 58, GSTEEL_L)
    s.rect(16, 57, 23, 58, GSTEEL_D)
    s.rect(25, 57, 32, 58, GSTEEL_D)

    # neck
    s.rect(21, 27, 27, 35, GSKIN_S)
    s.rect(22, 27, 26, 32, GSKIN)

    # face
    s.ellipse(15, 11, 33, 31, GSKIN)
    s.ellipse(18, 13, 34, 32, GSKIN_S, only=GSKIN)
    s.rect(12, 20, 14, 25, GSKIN)
    s.rect(34, 20, 36, 25, GSKIN)
    s.px(13, 24, GSKIN_S)
    s.px(35, 24, GSKIN_S)

    # eyes (narrowed, weathered) + bushy brows
    s.rect(18, 17, 22, 18, GHAIR)
    s.rect(26, 17, 30, 18, GHAIR)
    s.px(18, 19, GHAIR_D)
    s.px(22, 19, GHAIR_D)
    s.px(26, 19, GHAIR_D)
    s.px(30, 19, GHAIR_D)
    s.rect(19, 21, 20, 22, GEYE)
    s.rect(28, 21, 29, 22, GEYE)
    s.px(19, 21, GHAIR_L)
    s.px(28, 21, GHAIR_L)
    s.px(24, 24, GSKIN_S)
    s.px(23, 25, GSKIN_S)

    # beard: shorter, ends above the emblem
    s.polygon([(13, 22), (17, 24), (20, 26), (24, 27), (28, 26), (31, 24),
               (35, 22), (35, 28), (33, 32), (30, 36), (27, 37), (24, 37),
               (21, 36), (18, 32), (15, 28)], GHAIR)
    s.polygon([(22, 27), (30, 27), (33, 32), (30, 36), (27, 37), (24, 37),
               (24, 29)], GHAIR_D, only=GHAIR)
    s.px(15, 23, GHAIR_L)
    s.px(16, 24, GHAIR_L)
    s.px(17, 25, GHAIR_L)
    s.px(19, 24, GHAIR_L)
    # moustache: mid gray with a dark under-edge, mouth hidden
    s.rect(18, 26, 22, 26, GHAIR)
    s.rect(26, 26, 30, 26, GHAIR)
    s.rect(18, 27, 22, 27, GHAIR_D)
    s.rect(26, 27, 30, 27, GHAIR_D)
    s.px(24, 27, GHAIR_D)

    s.outline(GOUT, where="inside")
    return s


def draw_elaine():
    s = Sprite(W, H, palette=ELAINE)

    # veil behind the shoulders
    s.ellipse(10, 8, 38, 37, EHABIT_D)
    s.polygon([(12, 26), (9, 39), (11, 41), (14, 33)], EHABIT_D)
    s.polygon([(36, 26), (39, 39), (37, 41), (34, 33)], EHABIT_D)

    # robe
    s.polygon([(15, 31), (33, 31), (37, 56), (11, 56)], EHABIT)
    s.polygon([(27, 32), (33, 32), (37, 55), (28, 55)], EHABIT_D, only=EHABIT)
    s.polygon([(14, 32), (18, 32), (15, 55), (11, 55)], EHABIT_L, only=EHABIT)
    s.line(21, 45, 20, 54, EHABIT_D)
    s.line(28, 45, 29, 54, EHABIT_D)
    s.rect(11, 55, 37, 55, EHABIT_D)

    # shoulder mantle
    s.polygon([(10, 34), (13, 29), (35, 29), (38, 34), (36, 42), (12, 42)], EHABIT)
    s.polygon([(30, 30), (35, 29), (38, 34), (36, 42), (31, 42)], EHABIT_D, only=EHABIT)
    s.polygon([(12, 33), (16, 31), (20, 31), (17, 41), (12, 41)], EHABIT_L, only=EHABIT)
    s.line(10, 34, 12, 42, EHABIT_D)
    s.line(38, 34, 36, 42, EHABIT_D)

    # hood: rounded, no hard spike
    s.ellipse(11, 7, 37, 35, EHABIT_D)
    s.ellipse(19, 4, 29, 14, EHABIT_D)
    s.ellipse(13, 11, 35, 34, EHABIT)
    s.ellipse(15, 13, 33, 32, EWHITE)
    s.ellipse(31, 20, 33, 30, EWHITE_D, only=EWHITE)
    s.ellipse(16, 29, 32, 32, EWHITE_D, only=EWHITE)
    s.ellipse(17, 15, 31, 30, ESKIN)
    s.ellipse(19, 17, 32, 31, ESKIN_S, only=ESKIN)
    s.rect(16, 15, 17, 27, EWHITE)
    s.rect(31, 16, 32, 27, EWHITE_D)

    # face: calm, downcast eyes, no heavy brows
    s.rect(19, 22, 21, 22, EEYE)
    s.rect(27, 22, 29, 22, EEYE)
    s.px(18, 23, EEYE)
    s.px(30, 23, EEYE)
    s.px(24, 24, ESKIN_S)
    s.px(23, 27, ESKIN_S)
    s.px(24, 27, ESKIN_S)
    s.px(20, 25, ESKIN_S)
    s.px(28, 25, ESKIN_S)

    # cross pendant
    s.px(24, 34, EGOLD)
    s.px(24, 35, EGOLD)
    s.px(24, 36, EGOLD)
    s.px(23, 35, EGOLD)
    s.px(25, 35, EGOLD)

    # rope belt + small knot
    s.rect(15, 43, 33, 43, EGOLD)
    s.px(15, 44, EGOLD)
    s.px(16, 45, EGOLD)
    s.px(15, 46, EGOLD)
    s.px(14, 47, EAMBER_D)

    # left arm (viewer left, resting)
    s.polygon([(11, 34), (15, 35), (14, 45), (11, 44)], EHABIT)
    s.rect(11, 43, 14, 46, ESKIN)
    s.rect(11, 43, 14, 43, EWHITE)
    s.px(13, 45, ESKIN_S)

    # right arm raised, holding the lantern
    s.polygon([(32, 36), (35, 34), (39, 33), (42, 36), (39, 40), (33, 40)], EHABIT)
    s.polygon([(38, 34), (42, 36), (39, 39), (36, 39)], EHABIT_D, only=EHABIT)
    s.rect(37, 35, 40, 36, EWHITE)     # cuff
    s.rect(38, 36, 41, 39, ESKIN)      # hand
    s.px(40, 38, ESKIN_S)

    # lantern: dark frame, amber panes, handle and finial
    s.rect(39, 39, 41, 40, EHABIT_D)   # handle
    s.rect(37, 40, 43, 41, EGOLD)      # top cap
    s.rect(37, 41, 43, 49, EHABIT_D)   # frame body
    s.rect(38, 42, 42, 48, EAMBER)     # glass
    s.rect(40, 42, 40, 48, EHABIT_D)   # vertical mullion
    s.rect(38, 45, 42, 45, EHABIT_D)   # crossbar
    s.px(39, 43, EFLAME)
    s.px(41, 44, EFLAME)
    s.px(39, 47, EFLAME)
    s.px(41, 46, EFLAME)
    s.rect(37, 49, 43, 50, EGOLD)      # base
    s.px(40, 51, EGOLD)                # finial

    # boots
    s.polygon([(17, 56), (22, 56), (22, 58), (16, 58)], EBOOT)
    s.polygon([(26, 56), (31, 56), (32, 58), (26, 58)], EBOOT)
    s.px(17, 56, EHABIT_L)
    s.px(26, 56, EHABIT_L)

    s.outline(EOUT, where="inside")
    return s


# ---------------------------------------------------------------- stages
def stage_sprite(plate, ring, shadow, glow=None, palette=None):
    s = Sprite(W, H, palette=palette)
    # solid pixel rings (outline ellipses leave gaps at this size)
    s.ellipse(2, 9, 46, 58, ring)
    s.ellipse(3, 10, 45, 57, plate)
    s.ellipse(7, 14, 41, 53, ring)
    s.ellipse(8, 15, 40, 52, plate)
    s.ellipse(13, 51, 35, 58, shadow)
    if glow:
        s.ellipse(30, 26, 48, 50, glow)
        s.ellipse(32, 28, 46, 48, glow)
    return s


STAGE = {
    "mira": dict(plate="#DFE8F6", ring="#BFCFE8", shadow="#CBD5E4", glow=None),
    "gareth": dict(plate="#F0E6D0", ring="#DCCBA8", shadow="#DFD0B2", glow=None),
    "elaine": dict(plate="#E4E5EC", ring="#C6C9D6", shadow="#D2D3DD", glow=None),
}

META = {
    "mira": dict(
        index="01",
        name_cn="米拉",
        name_en="MIRA",
        role="公会接待员 · 白鹿镇冒险者公会",
        short_role="白鹿镇 · 公会接待员",
        accent=(70, 96, 140),
        palette=MIRA,
        notes=[
            "深蓝公会马甲，米白衬衣，金色鹿徽",
            "赤褐色齐肩短发，侧分刘海",
            "左臂抱着登记簿，随时记录冒险者等级",
            "神态干练友善，永远比你先一步知道任务",
        ],
    ),
    "gareth": dict(
        index="02",
        name_cn="加雷斯爵士",
        name_en="SIR GARETH",
        role="灰杉村 · 退役银誓骑士 · 引路人",
        short_role="灰杉村 · 银誓骑士",
        accent=(122, 74, 58),
        palette=GARETH,
        notes=[
            "银灰鬓发与浓密胡须，饱经风霜",
            "旧银甲与暗红罩袍，腰前鎏金鹿徽",
            "右手扶着磨损的佩剑，寸步不离",
            "身形宽厚，像村口那棵老橡树",
        ],
    ),
    "elaine": dict(
        index="03",
        name_cn="伊莲",
        name_en="ELAINE",
        role="失誓修道院 · 守墓修女",
        short_role="失誓修道院 · 守墓修女",
        accent=(72, 78, 96),
        palette=ELAINE,
        notes=[
            "兜帽长袍与白色头巾，只露出一张脸",
            "暗蓝灰布料，暖黄守墓灯是唯一暖色",
            "低垂的眼、提灯的手，安静而疲惫",
            "护送时灯不灭，她就还在",
        ],
    ),
}


# ---------------------------------------------------------------- sheet text
def font(size, bold=False):
    try:
        return ImageFont.truetype(FONT_B if bold else FONT_R, size)
    except OSError:
        return ImageFont.load_default()


def tracked(d, x, y, text, f, fill, gap=0):
    for ch in text:
        d.text((x, y), ch, font=f, fill=fill)
        x += d.textlength(ch, font=f) + gap
    return x


def text_w(d, text, f, gap=0):
    return sum(d.textlength(ch, font=f) for ch in text) + gap * max(0, len(text) - 1)


def wrap_cn(text, f, maxw):
    d = ImageDraw.Draw(Image.new("RGBA", (4, 4)))
    lines, cur = [], ""
    for ch in text:
        if d.textlength(cur + ch, font=f) <= maxw:
            cur += ch
        else:
            lines.append(cur)
            cur = ch
    if cur:
        lines.append(cur)
    return lines


def paper(w, h):
    img = Image.new("RGBA", (w, h), PAPER + (255,))
    d = ImageDraw.Draw(img)
    for y in range(18, h - 18, 24):
        for x in range(18, w - 18, 24):
            d.point((x, y), fill=DOT + (255,))
    d.rectangle([20, 20, w - 21, h - 21], outline=BORDER + (255,), width=1)
    d.rectangle([24, 24, w - 25, h - 25], outline=(232, 222, 204, 255), width=1)
    # corner ticks
    for cx, cy, dx, dy in ((20, 20, 1, 1), (w - 21, 20, -1, 1),
                           (20, h - 21, 1, -1), (w - 21, h - 21, -1, -1)):
        d.line([(cx, cy), (cx + 14 * dx, cy)], fill=BORDER + (255,), width=2)
        d.line([(cx, cy), (cx, cy + 14 * dy)], fill=BORDER + (255,), width=2)
    return img


def figure(sprite, slug, scale):
    stage = stage_sprite(**STAGE[slug])
    stage_png = stage.composite(1)
    char_png = sprite.composite(1)
    comp = Image.alpha_composite(stage_png, char_png)
    return comp.resize((W * scale, H * scale), Image.NEAREST)


def compose_sheet(sprite, slug):
    m = META[slug]
    w, h = 900, 700
    img = paper(w, h)
    d = ImageDraw.Draw(img)

    # header
    tracked(d, 48, 34, "勇者之旅 · 赤冠之龙", font(13), FAINT + (255,), 1)
    tracked(d, 48, 54, "NPC 正面设定 / FRONT VIEW", font(11), FAINT + (255,), 1)
    right = "NPC-%s / 03" % m["index"]
    d.text((852 - text_w(d, right, font(11)), 36), right, font=font(11), fill=FAINT + (255,))
    d.line([(48, 84), (852, 84)], fill=BORDER + (255,), width=1)

    # figure
    img.alpha_composite(figure(sprite, slug, 8), (48, 104))

    # right column
    x = 490
    d.text((x, 108), m["name_cn"], font=font(40, True), fill=INK + (255,))
    tracked(d, x + 2, 164, m["name_en"], font(15, True), m["accent"] + (255,), 3)
    d.text((x, 190), m["role"], font=font(15), fill=MUTED + (255,))
    d.line([(x, 222), (852, 222)], fill=BORDER + (255,), width=1)

    # palette
    tracked(d, x, 238, "配色 / PALETTE", font(11), FAINT + (255,), 1)
    cols = m["palette"]
    per_row, cw, ch, gap_x, pitch = 6, 34, 34, 11, 52
    for i, c in enumerate(cols):
        r, cidx = divmod(i, per_row)
        px_ = x + cidx * (cw + gap_x)
        py_ = 256 + r * pitch
        d.rectangle([px_, py_, px_ + cw - 1, py_ + ch - 1], fill=hex2rgba(c)[:3] + (255,))
        d.rectangle([px_, py_, px_ + cw - 1, py_ + ch - 1], outline=(58, 47, 36, 255), width=1)
        d.text((px_, py_ + ch + 2), c.upper(), font=font(8), fill=MUTED + (255,))

    # notes
    ny = 444
    tracked(d, x, 420, "设计要点 / NOTES", font(11), FAINT + (255,), 1)
    f = font(13)
    for note in m["notes"]:
        d.rectangle([x + 1, ny + 6, x + 4, ny + 9], fill=m["accent"] + (255,))
        lines = wrap_cn(note, f, 344)
        for ln in lines:
            d.text((x + 12, ny), ln, font=f, fill=INK + (255,))
            ny += 19
        ny += 5

    # footer
    foot = "1x 原图 48 × 64 px　·　显示 8×　·　仅正面视图"
    d.text(((w - text_w(d, foot, font(10))) / 2, 656), foot, font=font(10), fill=FAINT + (255,))

    path = os.path.join(HERE, "npc_front_%s.png" % slug)
    img.convert("RGB").save(path)
    os.makedirs(EXPORT, exist_ok=True)
    shutil.copyfile(path, os.path.join(EXPORT, os.path.basename(path)))
    print("sheet ->", path)
    return img


def compose_contact(sheet_sprites):
    w, h = 1400, 760
    img = paper(w, h)
    d = ImageDraw.Draw(img)
    tracked(d, 64, 40, "NPC 正面设定总览", font(30, True), INK + (255,), 1)
    tracked(d, 64, 86, "《勇者之旅 · 赤冠之龙》　灰杉村 → 白鹿镇 → 失誓修道院", font(12), MUTED + (255,), 1)
    right = "FRONT VIEW ONLY · 3 CHARACTERS"
    d.text((1336 - text_w(d, right, font(11)), 48), right, font=font(11), fill=FAINT + (255,))
    d.line([(64, 116), (1336, 116)], fill=BORDER + (255,), width=1)

    centers = (236, 700, 1164)
    for cx, slug in zip(centers, ("mira", "gareth", "elaine")):
        m = META[slug]
        fig = figure(sheet_sprites[slug], slug, 6)
        img.alpha_composite(fig, (cx - fig.width // 2, 150))

        name = m["name_cn"]
        d.text((cx - text_w(d, name, font(24, True)) / 2, 556), name, font=font(24, True), fill=INK + (255,))
        en = m["name_en"]
        tracked(d, cx - text_w(d, en, font(11, True), 2) / 2, 592, en, font(11, True), m["accent"] + (255,), 2)
        role = m["short_role"]
        d.text((cx - text_w(d, role, font(12)) / 2, 614), role, font=font(12), fill=MUTED + (255,))

        # palette strip
        strip = m["palette"][1:]
        bw = 16
        total = bw * len(strip)
        for i, c in enumerate(strip):
            d.rectangle([cx - total // 2 + i * bw, 646, cx - total // 2 + i * bw + bw - 1, 653],
                        fill=hex2rgba(c)[:3] + (255,))
        d.rectangle([cx - total // 2, 646, cx - total // 2 + total - 1, 653], outline=(70, 58, 44, 255), width=1)

    for dx in (466, 932):
        d.line([(dx, 150), (dx, 640)], fill=DOT + (255,), width=1)

    foot = "仅正面视图　·　角色原尺寸 48 × 64 px　·　总览 6× 显示"
    d.text(((w - text_w(d, foot, font(10))) / 2, 716), foot, font=font(10), fill=FAINT + (255,))
    out = os.path.join(HERE, "npc_front_all.png")
    img.convert("RGB").save(out)
    os.makedirs(EXPORT, exist_ok=True)
    shutil.copyfile(out, os.path.join(EXPORT, os.path.basename(out)))
    print("contact ->", out)


def main():
    builders = {"mira": draw_mira, "gareth": draw_gareth, "elaine": draw_elaine}
    sprites = {}
    for slug, fn in builders.items():
        s = fn()
        sprites[slug] = s
        s.save_png(os.path.join(HERE, "sprite_%s_1x.png" % slug), scale=1)
        s.preview(os.path.join(HERE, "preview_%s.png" % slug), scale=10, bg="#F6EFE2")
        s.save_silhouette(os.path.join(HERE, "silhouette_%s.png" % slug), scale=8)
        s.zoom(os.path.join(HERE, "zoom_%s.png" % slug), 8, 6, 40, 34, scale=14)
        print(slug, "colors:", len(s.used_colors()))

    for slug in builders:
        compose_sheet(sprites[slug], slug)
    compose_contact(sprites)
    print("done")


if __name__ == "__main__":
    main()
