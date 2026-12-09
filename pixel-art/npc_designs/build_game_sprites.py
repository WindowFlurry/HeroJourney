# -*- coding: utf-8 -*-
"""In-game NPC sprites for HeroJourney, derived from the front design sheets.

Outputs:
  graphics/characters/npc_mira.png          48x48, 1 frame
  graphics/characters/npc_gareth.png        48x48, 1 frame
  graphics/characters/npc_elaine_sheet.png  128x48, 4 frames (idle + walk)

The player sprite in this game is ~25x32 inside a 48x48 frame; these
sprites use the same footprint and palette family so they sit next to the
player without a style break.
"""
import os
import sys

SKILL = r"C:/Users/Lenovo/.claude/skills/pixel-art-studio/scripts"
sys.path.insert(0, SKILL)
from pixelstudio import Sprite  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.normpath(os.path.join(HERE, "..", "..", "graphics", "characters"))
LOCAL = os.path.join(HERE, "game")
os.makedirs(LOCAL, exist_ok=True)

W, H = 48, 48

MIRA = [
    "#252031", "#202C49", "#33496F", "#4C66A0", "#F2B63C", "#B57C25",
    "#F4E7CE", "#D6C0A0", "#5A2A24", "#8C4030", "#B55E3F", "#F6AD8A",
    "#D9916C", "#45302A", "#2B2433",
]
(MOUT, MNAVY_D, MNAVY, MNAVY_L, MGOLD, MGOLD_D, MCREAM, MCREAM_S,
 MHAIR_D, MHAIR, MHAIR_L, MSKIN, MSKIN_S, MBOOT, MEYE) = MIRA

GARETH = [
    "#2E2720", "#4A525E", "#8D99A8", "#D3DBE4", "#3E1A1E", "#7C2E33",
    "#D9A441", "#7A7368", "#C9C2B4", "#EFE9DC", "#E8AE86", "#B87A57",
    "#5A3B28", "#2B2433",
]
(GOUT, GSTEEL_D, GSTEEL, GSTEEL_L, GOX_D, GOX, GGOLD,
 GHAIR_D, GHAIR, GHAIR_L, GSKIN, GSKIN_S, GLEATHER, GEYE) = GARETH

ELAINE = [
    "#15171F", "#242834", "#3A4050", "#545C70", "#EDEAE2", "#B9B6AE",
    "#F0C3A6", "#C9906F", "#FFC85A", "#D98A2E", "#C9A24E", "#2A2422",
    "#241F2A", "#FFF3C8",
]
(EOUT, EHABIT_D, EHABIT, EHABIT_L, EWHITE, EWHITE_D, ESKIN, ESKIN_S,
 EAMBER, EAMBER_D, EGOLD, EBOOT, EEYE, EFLAME) = ELAINE


def draw_mira() -> Sprite:
    s = Sprite(W, H, palette=MIRA)

    # back hair
    s.ellipse(13, 6, 35, 26, MHAIR_D)
    s.rect(13, 17, 16, 25, MHAIR_D)
    s.rect(32, 17, 35, 25, MHAIR_D)

    # neck
    s.rect(21, 20, 28, 25, MSKIN_S)
    s.rect(22, 20, 27, 23, MSKIN)

    # face
    s.ellipse(15, 9, 33, 23, MSKIN)
    s.rect(12, 14, 14, 18, MSKIN)
    s.rect(34, 14, 36, 18, MSKIN)
    s.ellipse(18, 11, 34, 24, MSKIN_S, only=MSKIN)

    # hair cap + side locks (short auburn bob)
    s.ellipse(14, 6, 34, 13, MHAIR)
    s.polygon([(13, 11), (17, 12), (15, 25), (12, 24)], MHAIR)
    s.polygon([(35, 11), (31, 12), (33, 25), (36, 24)], MHAIR)
    s.px(16, 14, MHAIR)
    s.px(17, 15, MHAIR)
    s.px(24, 13, MHAIR)
    s.px(25, 14, MHAIR)
    s.px(14, 8, MHAIR_L)
    s.px(16, 7, MHAIR_L)
    s.px(19, 6, MHAIR_L)
    s.rect(32, 19, 34, 24, MHAIR_D, only=MHAIR)

    # face features
    s.rect(17, 16, 18, 17, MEYE)
    s.rect(26, 16, 27, 17, MEYE)
    s.px(17, 16, MCREAM)
    s.px(26, 16, MCREAM)
    s.rect(16, 14, 19, 14, MHAIR_D)
    s.rect(25, 14, 28, 14, MHAIR_D)
    s.px(23, 19, MSKIN_S)
    s.px(21, 21, MHAIR_D)
    s.px(22, 22, MHAIR_D)
    s.px(23, 21, MHAIR_D)
    s.px(16, 20, MSKIN_S)
    s.px(29, 20, MSKIN_S)

    # sleeves + forearms
    s.ellipse(11, 22, 17, 29, MCREAM)
    s.ellipse(31, 22, 37, 29, MCREAM)
    s.ellipse(12, 23, 16, 27, MCREAM_S, only=MCREAM)
    s.ellipse(33, 23, 37, 27, MCREAM_S, only=MCREAM)
    s.rect(12, 27, 15, 33, MSKIN)
    s.rect(33, 27, 36, 33, MSKIN)
    s.rect(14, 28, 15, 33, MSKIN_S, only=MSKIN)
    s.rect(36, 28, 36, 33, MSKIN_S, only=MSKIN)

    # cream blouse
    s.polygon([(15, 22), (33, 22), (33, 32), (31, 35), (17, 35), (15, 32)], MCREAM)
    s.ellipse(20, 24, 35, 36, MCREAM_S, only=MCREAM)

    # navy vest panels
    s.polygon([(15, 22), (21, 22), (21, 34), (15, 33)], MNAVY)
    s.polygon([(27, 22), (33, 22), (33, 33), (27, 34)], MNAVY)
    s.polygon([(19, 23), (21, 23), (21, 34), (19, 34)], MNAVY_D, only=MNAVY)
    s.polygon([(27, 23), (29, 23), (29, 34), (27, 34)], MNAVY_D, only=MNAVY)
    s.rect(15, 23, 16, 31, MNAVY_L, only=MNAVY)
    s.rect(27, 23, 28, 31, MNAVY_L, only=MNAVY)

    # collar, brooch, buttons
    s.line(22, 22, 24, 26, MNAVY_D)
    s.line(26, 22, 24, 26, MNAVY_D)
    s.rect(19, 25, 20, 26, MGOLD)
    s.px(19, 26, MGOLD_D)
    s.px(24, 28, MGOLD)
    s.px(24, 30, MGOLD)

    # belt + skirt
    s.rect(17, 32, 31, 34, MNAVY_D)
    s.rect(23, 32, 25, 34, MGOLD)
    s.px(24, 33, MGOLD_D)
    s.polygon([(17, 34), (31, 34), (35, 39), (13, 39)], MNAVY)
    s.polygon([(26, 34), (31, 34), (35, 39), (28, 39)], MNAVY_D, only=MNAVY)
    s.polygon([(17, 34), (21, 34), (18, 39), (14, 39)], MNAVY_L, only=MNAVY)
    s.rect(14, 38, 34, 38, MGOLD_D)

    # boots
    s.rect(16, 39, 21, 41, MBOOT)
    s.rect(26, 39, 31, 41, MBOOT)
    s.px(17, 39, MHAIR_D)
    s.px(27, 39, MHAIR_D)

    # ledger at the left hip
    s.rect(7, 30, 14, 37, MBOOT)
    s.rect(8, 31, 13, 36, MHAIR_D)
    s.rect(13, 31, 14, 36, MCREAM)
    s.rect(8, 33, 12, 33, MGOLD_D)
    s.px(11, 35, MGOLD)
    # left hand on the ledger
    s.rect(11, 29, 15, 32, MSKIN)
    s.rect(14, 29, 15, 32, MSKIN_S, only=MSKIN)
    # right hand
    s.rect(33, 32, 36, 35, MSKIN)
    s.rect(36, 32, 36, 35, MSKIN_S, only=MSKIN)

    s.outline(MOUT, where="inside")
    return s


def draw_gareth() -> Sprite:
    s = Sprite(W, H, palette=GARETH)

    # nape + temple hair behind the face (bald crown stays clear)
    s.ellipse(12, 13, 36, 29, GHAIR_D)
    s.ellipse(12, 12, 18, 26, GHAIR)
    s.ellipse(30, 12, 36, 26, GHAIR)

    # torso under-tunic
    s.polygon([(16, 23), (32, 23), (33, 36), (31, 38), (17, 38), (15, 36)], GOX)
    s.polygon([(26, 24), (32, 24), (33, 36), (31, 38), (26, 38)], GOX_D, only=GOX)

    # cuirass
    s.polygon([(16, 24), (32, 24), (33, 31), (31, 34), (17, 34), (15, 31)], GSTEEL)
    s.polygon([(27, 24), (32, 24), (33, 31), (31, 34), (27, 34)], GSTEEL_D, only=GSTEEL)
    s.polygon([(16, 24), (19, 24), (19, 33), (17, 33), (15, 31)], GSTEEL_L, only=GSTEEL)
    s.line(24, 25, 24, 32, GSTEEL_D)
    s.px(18, 28, GGOLD)
    s.px(30, 28, GGOLD)

    # belt + tabard + deer crest
    s.rect(16, 31, 32, 33, GLEATHER)
    s.rect(23, 31, 25, 33, GGOLD)
    s.polygon([(21, 33), (28, 33), (28, 38), (25, 40), (21, 38)], GOX)
    s.polygon([(26, 33), (28, 33), (28, 38), (26, 39)], GOX_D, only=GOX)
    s.rect(21, 38, 27, 38, GGOLD)
    s.px(22, 35, GGOLD)
    s.px(26, 35, GGOLD)
    s.rect(23, 35, 25, 36, GGOLD)
    s.px(24, 37, GGOLD)

    # pauldrons
    s.circle(14, 25, 5, GSTEEL, fill=True)
    s.circle(34, 25, 5, GSTEEL, fill=True)
    s.circle(12, 23, 2, GSTEEL_L, fill=True, only=GSTEEL)
    s.circle(36, 23, 2, GSTEEL_L, fill=True, only=GSTEEL)
    s.rect(10, 28, 18, 28, GSTEEL_D, only=GSTEEL)
    s.rect(30, 28, 38, 28, GSTEEL_D, only=GSTEEL)

    # right arm + gauntlet
    s.rect(33, 27, 37, 35, GOX)
    s.rect(36, 28, 37, 34, GOX_D, only=GOX)
    s.rect(33, 34, 37, 37, GSTEEL)
    s.rect(33, 37, 36, 38, GSTEEL_L)

    # left arm bent to the sword
    s.polygon([(12, 27), (16, 27), (14, 32), (9, 33), (8, 30)], GOX)
    s.rect(8, 29, 12, 32, GSTEEL)

    # sword
    s.circle(7, 22, 2, GGOLD, fill=True)
    s.rect(6, 24, 8, 28, GLEATHER)
    s.rect(3, 29, 11, 30, GSTEEL)
    s.rect(3, 29, 11, 29, GSTEEL_L)
    s.polygon([(5, 31), (9, 31), (9, 39), (7, 40), (5, 39)], GLEATHER)
    s.rect(5, 32, 5, 38, GOX_D)
    s.rect(5, 39, 9, 40, GSTEEL)
    s.rect(6, 30, 10, 32, GSTEEL)
    s.rect(6, 30, 6, 32, GSTEEL_L)
    s.rect(9, 30, 10, 32, GSTEEL_D, only=GSTEEL)

    # legs + boots
    s.rect(17, 36, 21, 39, GLEATHER)
    s.rect(27, 36, 31, 39, GLEATHER)
    s.rect(16, 39, 22, 41, GSTEEL)
    s.rect(26, 39, 32, 41, GSTEEL)
    s.rect(16, 39, 17, 40, GSTEEL_L)
    s.rect(26, 39, 27, 40, GSTEEL_L)

    # neck + face
    s.rect(21, 20, 28, 25, GSKIN_S)
    s.rect(22, 20, 27, 23, GSKIN)
    s.ellipse(15, 8, 33, 24, GSKIN)
    s.ellipse(18, 10, 34, 25, GSKIN_S, only=GSKIN)
    s.rect(12, 14, 14, 18, GSKIN)
    s.rect(34, 14, 36, 18, GSKIN)

    # eyes + heavy brows
    s.rect(17, 13, 21, 14, GHAIR)
    s.rect(27, 13, 31, 14, GHAIR)
    s.rect(19, 16, 20, 17, GEYE)
    s.rect(28, 16, 29, 17, GEYE)
    s.px(19, 16, GHAIR_L)
    s.px(28, 16, GHAIR_L)
    s.px(24, 19, GSKIN_S)

    # beard
    s.polygon([(13, 17), (17, 19), (20, 21), (24, 22), (28, 21), (31, 19),
               (35, 17), (35, 23), (33, 26), (30, 29), (27, 30), (24, 30),
               (21, 29), (18, 26), (15, 23)], GHAIR)
    s.polygon([(22, 22), (30, 22), (33, 26), (30, 29), (27, 30), (24, 30),
               (24, 24)], GHAIR_D, only=GHAIR)
    s.px(15, 19, GHAIR_L)
    s.px(16, 20, GHAIR_L)
    s.px(17, 21, GHAIR_L)
    s.rect(18, 19, 22, 20, GHAIR)
    s.rect(26, 19, 30, 20, GHAIR)
    s.rect(18, 20, 22, 20, GHAIR_D)
    s.rect(26, 20, 30, 20, GHAIR_D)
    s.px(24, 21, GHAIR_D)

    s.outline(GOUT, where="inside")
    return s


def draw_elaine() -> Sprite:
    s = Sprite(32, 48, palette=ELAINE)

    # veil behind the shoulders
    s.ellipse(6, 9, 26, 29, EHABIT_D)

    # robe
    s.polygon([(8, 28), (24, 28), (27, 43), (5, 43)], EHABIT)
    s.polygon([(20, 29), (24, 29), (27, 43), (21, 43)], EHABIT_D, only=EHABIT)
    s.polygon([(8, 29), (11, 29), (8, 43), (5, 43)], EHABIT_L, only=EHABIT)
    s.line(13, 34, 12, 42, EHABIT_D)
    s.line(19, 34, 20, 42, EHABIT_D)
    s.rect(5, 42, 27, 42, EHABIT_D)

    # mantle
    s.polygon([(5, 29), (8, 26), (24, 26), (27, 29), (26, 35), (6, 35)], EHABIT)
    s.polygon([(21, 27), (24, 26), (27, 29), (26, 35), (22, 35)], EHABIT_D, only=EHABIT)
    s.polygon([(6, 28), (9, 27), (12, 27), (10, 34), (6, 34)], EHABIT_L, only=EHABIT)
    s.line(5, 29, 6, 35, EHABIT_D)
    s.line(27, 29, 26, 35, EHABIT_D)

    # hood + white coif + face
    s.ellipse(6, 7, 26, 27, EHABIT_D)
    s.ellipse(11, 5, 21, 12, EHABIT_D)
    s.ellipse(8, 11, 24, 26, EHABIT)
    s.ellipse(9, 12, 23, 25, EWHITE)
    s.ellipse(22, 16, 24, 24, EWHITE_D, only=EWHITE)
    s.ellipse(11, 14, 21, 24, ESKIN)
    s.ellipse(13, 16, 22, 25, ESKIN_S, only=ESKIN)
    s.rect(9, 13, 10, 24, EWHITE)
    s.rect(22, 13, 23, 24, EWHITE_D)

    # calm, downcast eyes
    s.rect(12, 19, 14, 19, EEYE)
    s.rect(18, 19, 20, 19, EEYE)
    s.px(11, 20, EEYE)
    s.px(21, 20, EEYE)
    s.px(16, 21, ESKIN_S)
    s.px(15, 23, ESKIN_S)
    s.px(16, 23, ESKIN_S)

    # cross + rope belt
    s.px(16, 28, EGOLD)
    s.px(16, 29, EGOLD)
    s.px(15, 29, EGOLD)
    s.px(17, 29, EGOLD)
    s.rect(8, 35, 24, 35, EGOLD)
    s.px(9, 36, EGOLD)

    # left hand
    s.rect(6, 35, 9, 38, ESKIN)
    s.rect(6, 35, 9, 35, EWHITE)
    s.px(8, 37, ESKIN_S)

    # raised right arm + lantern
    s.polygon([(21, 28), (24, 26), (26, 25), (27, 28), (24, 30), (21, 30)], EHABIT)
    s.rect(23, 22, 26, 25, ESKIN)
    s.rect(23, 22, 26, 22, EWHITE)
    s.px(25, 24, ESKIN_S)
    s.rect(24, 25, 26, 26, EHABIT_D)
    s.rect(22, 26, 29, 27, EGOLD)
    s.rect(22, 27, 29, 36, EHABIT_D)
    s.rect(23, 28, 28, 35, EAMBER)
    s.rect(25, 28, 25, 35, EHABIT_D)
    s.rect(23, 31, 28, 31, EHABIT_D)
    s.px(24, 29, EFLAME)
    s.px(27, 30, EFLAME)
    s.px(24, 33, EFLAME)
    s.rect(22, 36, 29, 37, EGOLD)
    s.px(25, 38, EGOLD)

    # boots
    s.polygon([(9, 42), (14, 42), (14, 43), (8, 43)], EBOOT)
    s.polygon([(17, 42), (22, 42), (23, 43), (16, 43)], EBOOT)
    s.px(9, 42, EHABIT_L)
    s.px(17, 42, EHABIT_L)

    s.outline(EOUT, where="inside")
    return s


def main() -> None:
    os.makedirs(GAME, exist_ok=True)

    mira = draw_mira()
    mira.save_png(os.path.join(GAME, "npc_mira.png"), scale=1)
    mira.preview(os.path.join(LOCAL, "preview_mira.png"), scale=12, bg="#7d8a55")
    mira.save_silhouette(os.path.join(LOCAL, "sil_mira.png"), scale=10)
    mira.zoom(os.path.join(LOCAL, "zoom_mira.png"), 6, 3, 38, 43, scale=12)

    gareth = draw_gareth()
    gareth.save_png(os.path.join(GAME, "npc_gareth.png"), scale=1)
    gareth.preview(os.path.join(LOCAL, "preview_gareth.png"), scale=12, bg="#7d8a55")
    gareth.save_silhouette(os.path.join(LOCAL, "sil_gareth.png"), scale=10)
    gareth.zoom(os.path.join(LOCAL, "zoom_gareth.png"), 2, 3, 40, 43, scale=12)

    elaine = draw_elaine()
    for _ in range(3):
        elaine.add_frame(copy=True)
    elaine.frame(2)
    elaine.shift(0, -1)
    elaine.frame(4)
    elaine.shift(0, -1)
    elaine.set_duration(150, [1, 2, 3, 4])
    elaine.save_spritesheet(os.path.join(GAME, "npc_elaine_sheet.png"),
                            layout="horizontal", scale=1, json_path=None)
    elaine.preview(os.path.join(LOCAL, "preview_elaine.png"), scale=10, bg="#7d8a55", cols=4)
    elaine.zoom(os.path.join(LOCAL, "zoom_elaine.png"), 2, 0, 30, 47, frame=1, scale=12)

    for name, s in (("mira", mira), ("gareth", gareth), ("elaine", elaine)):
        print(name, "colors:", len(s.used_colors()))


if __name__ == "__main__":
    main()
