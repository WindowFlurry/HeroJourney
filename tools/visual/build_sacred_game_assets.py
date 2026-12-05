"""Build in-game assets for 101 Sacred Path and the Sacred Valley."""

from __future__ import annotations

import math
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_sacred_concepts as s
import build_sacred_valley as v

c = s.c
OUT = os.path.join(s.ROOT, "scenes", "visual", "assets", "sacred")
os.makedirs(OUT, exist_ok=True)
P = s.P
MX, MY, CW, CH = s.MX, s.MY, s.CW, s.CH

# Lighter than the concept mockup: the Mood preset + post will cool/darken it.
ROCK_A = (72, 84, 98)
ROCK_B = (92, 104, 118)
ROCK_C = (116, 128, 140)
PINE = [(40, 54, 50), (52, 70, 60), (64, 84, 72)]
PATH_101 = ((126, 122, 114), (100, 100, 98), (152, 146, 134))
STONE = (126, 132, 138)
STONE_DARK = (86, 94, 104)
STONE_LIGHT = (160, 162, 156)
WATER_DARK = (24, 54, 66)
WATER = (42, 84, 94)
WATER_LIGHT = (126, 190, 194)
GOLD = (238, 198, 112)


def save(im, name):
    im.save(os.path.join(OUT, name))
    print(name, im.size)


def path_mask(pts, width):
    return s.path_mask(pts, width)


def ground_101():
    random.seed(101)
    im = Image.new("RGBA", (CW, CH), (88, 100, 86, 255))
    c.build_ground(im)
    pts = [
        P(480, 610), P(480, 520), P(468, 480), P(500, 440), P(482, 402),
        P(470, 360), P(492, 322), P(474, 286), P(466, 250), P(486, 214),
        P(470, 178), P(482, 142), P(478, 104), P(480, 58), P(480, 0),
    ]
    m = path_mask(pts, 44)
    s.ground_decor(im, 101, 430, m)
    s.mountain_backdrop(im, P(480, 188)[0], P(480, 188)[1], 1.05, (108, 132, 160), 0.30)
    # cliffs and north shoulders, deliberately open (no collision by request)
    s.rock_mass(im, [P(0, 0), P(382, 0), P(400, 84), P(350, 140), P(300, 190), P(255, 220), P(0, 220)], 71, (ROCK_A, ROCK_B, ROCK_C))
    s.rock_mass(im, [P(960, 0), P(578, 0), P(560, 84), P(610, 140), P(660, 190), P(705, 220), P(960, 220)], 72, (ROCK_A, ROCK_B, ROCK_C))
    s.cliff(im, "left", -100, 640, 238, 270, 11, (ROCK_A, ROCK_B, ROCK_C))
    s.cliff(im, "right", -100, 640, 730, 700, 12, (ROCK_A, ROCK_B, ROCK_C))
    # cold stone path
    s.paint_path(im, m, PATH_101, 101, stones=True)
    # stream bed; the animated water sprite will sit over it
    sm = Image.new("L", (CW, CH), 0)
    sd = ImageDraw.Draw(sm)
    stream_pts = [P(180, 228), P(310, 234), P(430, 226), P(540, 234), P(660, 228), P(790, 236)]
    sd.line(stream_pts, fill=255, width=32, joint="curve")
    for x, y in stream_pts:
        sd.ellipse([x - 16, y - 16, x + 16, y + 16], fill=255)
    im.paste(Image.new("RGBA", im.size, WATER_DARK + (255,)), (0, 0), sm)
    # stream rocks
    for x, y in [(230, 214), (330, 248), (620, 212), (720, 250), (760, 216)]:
        c.paste(im, c.crop_cell(c.assets["deco"], random.randint(0, 3), 1, 16, 16), P(x, y)[0], P(x, y)[1], anchor="center", tint=(140, 154, 160))
    # mild cool tone; Mood handles the final grade
    im = s.cold_tint(im, (0.93, 0.97, 1.0), 0.78, 1.01, 1.0, (20, 40, 60, 8), 0.10, 0.005)
    save(im, "sacred_path_ground.png")


def ground_valley():
    random.seed(2026)
    im = Image.new("RGBA", (CW, CH), (84, 98, 90, 255))
    c.build_ground(im)
    main = [P(480, 610), P(480, 540), P(478, 470), P(482, 410), P(480, 350), P(480, 320)]
    loop = [P(480, 340), P(560, 392), P(660, 396), P(730, 352), P(760, 300)]
    m = path_mask(main, 48)
    m = ImageChops.lighter(m, path_mask(loop, 38))
    plaza = Image.new("L", (CW, CH), 0)
    ImageDraw.Draw(plaza).ellipse([P(480 - 96, 320 - 64)[0], P(480 - 96, 320 - 64)[1], P(480 + 96, 320 + 64)[0], P(480 + 96, 320 + 64)[1]], fill=255)
    m = ImageChops.lighter(m, plaza)
    s.ground_decor(im, 202, 360, m)
    # bowl cliffs
    s.rock_mass(im, [P(0, 0), P(960, 0), P(960, 170), P(860, 160), P(820, 120), P(760, 160), P(640, 126), P(560, 158), P(440, 126), P(360, 158), P(280, 126), P(200, 166), P(0, 170)], 201, (ROCK_A, ROCK_B, ROCK_C))
    s.cliff(im, "left", -100, 640, 168, 205, 202, (ROCK_A, ROCK_B, ROCK_C))
    s.cliff(im, "right", -100, 640, 792, 760, 203, (ROCK_A, ROCK_B, ROCK_C))
    s.rock_mass(im, [P(0, 338), P(330, 382), P(360, 430), P(334, 490), P(280, 550), P(0, 640)], 204, (ROCK_A, ROCK_B, ROCK_C))
    s.rock_mass(im, [P(960, 338), P(630, 382), P(600, 430), P(626, 490), P(680, 550), P(960, 640)], 205, (ROCK_A, ROCK_B, ROCK_C))
    v.paving(im, m, 202)
    # pool rim / bed, no water yet
    cx, cy, rx, ry = 620, 290, 150, 84
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse([P(cx - rx, cy - ry)[0], P(cx - rx, cy - ry)[1], P(cx + rx, cy + ry)[0], P(cx + rx, cy + ry)[1]], fill=(20, 44, 56, 255))
    for i in range(34):
        ang = i / 34 * math.tau
        x = P(cx + math.cos(ang) * (rx + 6), cy + math.sin(ang) * (ry + 5))[0]
        y = P(cx + math.cos(ang) * (rx + 6), cy + math.sin(ang) * (ry + 5))[1]
        d.ellipse([x - 4, y - 2, x + 4, y + 2], fill=random.choice([STONE, STONE_DARK, (146, 150, 152)]) + (255,))
    # profession dais, stone ring, altar platform
    v.dais(im)
    for i in range(18):
        ang = i / 18 * math.tau
        x = 620 + math.cos(ang) * 172
        y = 290 + math.sin(ang) * 100
        d.ellipse([P(x - 5, y - 3)[0], P(x - 5, y - 3)[1], P(x + 5, y + 3)[0], P(x + 5, y + 3)[1]], fill=random.choice([STONE, STONE_DARK, (142, 148, 150)]) + (255,))
    ax, ay = P(760, 296)
    d.ellipse([ax - 58, ay - 8, ax + 58, ay + 12], fill=(54, 66, 80, 255))
    d.ellipse([ax - 52, ay - 6, ax + 52, ay + 7], fill=(82, 94, 108, 255))
    # waterfall cliff notch back
    d.polygon([P(820 - 44, 250 - 140), P(820 - 34, 250 - 120), P(820 - 38, 250 - 64), P(820 - 30, 250 - 14), P(820 - 44, 250 + 4), P(820 + 44, 250 + 4), P(820 + 32, 250 - 16), P(820 + 36, 250 - 78), P(820 + 30, 250 - 122), P(820 + 44, 250 - 142)], fill=(42, 54, 68, 255))
    im = s.cold_tint(im, (0.92, 0.96, 1.0), 0.76, 1.01, 1.0, (18, 36, 58, 10), 0.10, 0.005)
    save(im, "sacred_valley_ground.png")


# ---------------------------------------------------------------- sprites
def gate_101():
    im = Image.new("RGBA", (124, 112), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    # ground shadow
    d.ellipse([12, 96, 112, 108], fill=(20, 24, 30, 70))
    for ox in (18, 94):
        d.rectangle([ox, 40, ox + 13, 100], fill=ROCK_B + (255,))
        d.rectangle([ox + 2, 42, ox + 5, 98], fill=ROCK_C + (255,))
        for ry in range(46, 96, 9):
            d.line([(ox, ry), (ox + 13, ry)], fill=ROCK_A + (255,))
        d.rectangle([ox - 2, 97, ox + 15, 101], fill=(54, 64, 76, 255))
    d.rectangle([8, 36, 116, 46], fill=(58, 48, 40, 255))
    d.polygon([(4, 36), (62, 16), (120, 36), (112, 44), (12, 44)], fill=(47, 39, 33, 255))
    d.line([(8, 36), (62, 18), (116, 36)], fill=(92, 74, 58, 255), width=2)
    # blank sign board; the game adds the clear label
    d.rectangle([30, 44, 94, 60], fill=(90, 68, 46, 255), outline=(42, 32, 24, 255), width=2)
    for ox in (38, 86):
        d.line([(ox, 44), (ox, 60)], fill=(64, 46, 32, 255))
    for ox in (42, 82):
        d.line([(ox, 50), (ox, 66)], fill=(178, 156, 116, 255))
        d.polygon([(ox - 2, 66), (ox + 2, 66), (ox, 71)], fill=(204, 178, 118, 255))
    for i in range(3):
        d.rectangle([34 - i * 4, 101 + i * 2, 90 + i * 4, 103 + i * 2], fill=(102, 106, 112, 255))
    save(im, "gate_101.png")


def stone_lantern():
    im = Image.new("RGBA", (30, 50), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse([4, 42, 26, 49], fill=(20, 24, 30, 70))
    d.rectangle([11, 34, 19, 45], fill=(106, 114, 124, 255))
    d.rectangle([8, 22, 22, 34], fill=(92, 100, 112, 255))
    d.rectangle([7, 18, 23, 22], fill=(120, 126, 132, 255))
    d.polygon([(4, 18), (15, 10), (26, 18)], fill=(74, 82, 94, 255))
    d.rectangle([11, 24, 19, 30], fill=(230, 190, 106, 255))
    d.ellipse([12, 25, 18, 29], fill=(255, 222, 140, 255))
    save(im, "stone_lantern.png")


def stele_101():
    im = Image.new("RGBA", (80, 100), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse([14, 82, 66, 96], fill=(20, 24, 30, 70))
    d.rectangle([16, 82, 64, 92], fill=(88, 94, 100, 255))
    d.rectangle([20, 78, 60, 84], fill=(108, 114, 118, 255))
    d.polygon([(22, 78), (22, 30), (28, 20), (52, 20), (58, 30), (58, 78)], fill=(68, 78, 90, 255))
    d.polygon([(26, 74), (26, 32), (31, 24), (49, 24), (54, 32), (54, 74)], fill=(88, 98, 110, 255))
    for i in range(3):
        d.line([(34, 46 + i * 7), (46, 46 + i * 7)], fill=(152, 166, 172, 255))
    d.ellipse([24, 22, 34, 28], fill=(54, 74, 60, 230))
    d.ellipse([44, 20, 54, 26], fill=(60, 80, 64, 220))
    save(im, "stele_101.png")


def bridge_101():
    im = Image.new("RGBA", (110, 62), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse([10, 44, 100, 58], fill=(18, 24, 30, 65))
    d.rectangle([8, 26, 102, 46], fill=(88, 96, 104, 255))
    d.rectangle([12, 30, 98, 42], fill=(124, 130, 134, 255))
    d.ellipse([24, 40, 86, 56], fill=(20, 40, 48, 255))
    for i in range(6):
        d.line([(16 + i * 15, 30), (16 + i * 15, 42)], fill=(72, 80, 88, 255))
    for ox in (9, 95):
        d.rectangle([ox, 20, ox + 5, 42], fill=(62, 70, 78, 255))
    d.line([(10, 23), (100, 23)], fill=(70, 78, 86, 255), width=2)
    for i in range(3):
        d.ellipse([26 + i * 20, 27, 33 + i * 20, 30], fill=(52, 78, 60, 190))
    save(im, "bridge_101.png")


def threshold_101():
    im = Image.new("RGBA", (110, 54), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse([10, 42, 100, 52], fill=(18, 24, 30, 65))
    for ox in (18, 82):
        d.rectangle([ox, 18, ox + 10, 44], fill=(70, 80, 92, 255))
        d.rectangle([ox + 2, 20, ox + 4, 42], fill=(100, 110, 120, 255))
    d.rectangle([10, 14, 100, 20], fill=(56, 66, 78, 255))
    d.line([(14, 15), (96, 15)], fill=(118, 128, 138, 255), width=1)
    save(im, "threshold_101.png")


def dead_tree():
    im = Image.new("RGBA", (44, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse([12, 54, 34, 61], fill=(18, 24, 28, 55))
    d.rectangle([20, 22, 23, 57], fill=(60, 60, 58, 255))
    for i, (bx, by, dx, dy) in enumerate([(21, 46, -10, -12), (22, 36, 11, -14), (21, 28, -7, -10), (22, 24, 6, -9)]):
        d.line([(bx, by), (bx + dx, by + dy)], fill=(58, 58, 56, 255), width=1)
        d.line([(bx + dx, by + dy), (bx + dx + dx // 2, by + dy - 5)], fill=(58, 58, 56, 255), width=1)
    save(im, "dead_tree.png")


def leaf_texture():
    im = Image.new("RGBA", (6, 5), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(1, 4), (4, 0), (5, 3), (2, 4)], fill=(166, 112, 60, 235))
    save(im, "leaf.png")


def stream_water():
    im = Image.new("RGBA", (600, 84), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    pts = [(0, 44), (80, 50), (160, 40), (240, 48), (320, 40), (400, 49), (480, 41), (600, 48)]
    d.line(pts, fill=(40, 82, 92, 255), width=30, joint="curve")
    for x in range(0, 600, 5):
        y = 44 + math.sin(x * 0.04) * 4
        d.line([(x, y - 6), (x + 3, y - 6)], fill=(90, 150, 154, 120), width=1)
        d.line([(x, y + 5), (x + 2, y + 5)], fill=(50, 110, 118, 110), width=1)
    # alpha only inside the band
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).line(pts, fill=255, width=32, joint="curve")
    im.putalpha(mask)
    save(im, "sacred_path_stream.png")


def pool_ripples():
    im = Image.new("RGBA", (320, 180), (0, 0, 0, 0))
    mask = Image.new("L", (320, 180), 0)
    ImageDraw.Draw(mask).ellipse([10, 6, 310, 174], fill=255)
    lay = Image.new("RGBA", (320, 180), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay, "RGBA")
    rnd = random.Random(610)
    for i in range(8):
        y0 = 34 + i * 14 + rnd.randint(-3, 3)
        pts = [(x, y0 + math.sin(x * 0.04 + i) * 3) for x in range(18, 302, 4)]
        d.line(pts, fill=rnd.choice([(92, 168, 176), (124, 198, 202), (64, 128, 140)]) + (rnd.randint(28, 60),), width=1)
    for _ in range(20):
        x = rnd.randint(30, 290)
        y = rnd.randint(30, 150)
        d.line([(x, y), (x + rnd.randint(8, 30), y)], fill=(150, 210, 210, rnd.randint(20, 50)), width=1)
    # gold reflection of the profession stone
    for y in range(38, 150):
        t = (y - 38) / 112
        w = int(3 + 5 * t)
        d.line([(42 - w, y), (42 + w, y)], fill=(238, 204, 126, int(15 + 22 * t)), width=1)
    lay.putalpha(ImageChops.multiply(lay.getchannel("A"), mask))
    im.alpha_composite(lay)
    save(im, "valley_pool_ripples.png")


def oracle_beam():
    im = Image.new("RGBA", (84, 224), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    for y in range(224):
        t = y / 223
        w = int(12 + 28 * t)
        a = int(15 + 55 * t)
        d.rectangle([42 - w, y, 42 + w, y + 1], fill=(255, 222, 142, a))
    im = im.filter(ImageFilter.GaussianBlur(7))
    d = ImageDraw.Draw(im, "RGBA")
    for y in range(224):
        t = y / 223
        w = max(1, int(4 + 7 * t))
        d.line([(42 - w, y), (42 + w, y)], fill=(255, 240, 186, int(40 + 90 * t)), width=1)
    save(im, "oracle_beam.png")


def profession_monolith():
    im = Image.new("RGBA", (96, 140), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse([16, 126, 80, 138], fill=(18, 24, 30, 65))
    d.rectangle([18, 116, 78, 130], fill=(64, 76, 92, 255))
    d.polygon([(24, 116), (22, 36), (32, 20), (62, 20), (74, 36), (72, 116)], fill=(46, 60, 78, 255))
    d.polygon([(30, 112), (28, 40), (36, 26), (58, 26), (68, 40), (66, 112)], fill=(64, 80, 98, 255))
    d.polygon([(36, 108), (34, 44), (40, 32), (54, 32), (60, 44), (58, 108)], fill=(82, 98, 116, 255))
    for i, yy in enumerate([92, 74, 56, 38]):
        d.line([(42, yy), (54, yy)], fill=(118, 148, 158, 220))
    d.line([(46, 100), (50, 86)], fill=(202, 218, 222, 225))
    d.line([(42, 80), (54, 80)], fill=(202, 218, 222, 225))
    d.line([(48, 72), (48, 60)], fill=(202, 218, 222, 225))
    d.ellipse([44, 54, 52, 62], fill=(222, 194, 112, 230))
    d.line([(68, 106), (62, 64), (66, 44)], fill=(30, 42, 56, 200))
    d.ellipse([24, 30, 38, 38], fill=(46, 68, 56, 220))
    d.ellipse([58, 24, 70, 32], fill=(50, 72, 58, 210))
    save(im, "profession_monolith.png")


def profession_variants():
    variants = [
        ("warrior", (228, 164, 86), (68, 78, 92), "warrior"),
        ("ranger", (126, 200, 132), (62, 82, 78), "ranger"),
        ("mage", (118, 176, 230), (60, 74, 100), "mage"),
    ]
    for name, accent, body, glyph in variants:
        im = Image.new("RGBA", (96, 140), (0, 0, 0, 0))
        d = ImageDraw.Draw(im, "RGBA")
        d.ellipse([16, 126, 80, 138], fill=(18, 24, 30, 65))
        d.rectangle([18, 116, 78, 130], fill=(body[0] - 6, body[1] - 6, body[2] - 4, 255))
        d.polygon([(24, 116), (22, 36), (32, 20), (62, 20), (74, 36), (72, 116)], fill=(body[0] - 18, body[1] - 16, body[2] - 14, 255))
        d.polygon([(30, 112), (28, 40), (36, 26), (58, 26), (68, 40), (66, 112)], fill=body + (255,))
        d.polygon([(36, 108), (34, 44), (40, 32), (54, 32), (60, 44), (58, 108)], fill=(body[0] + 16, body[1] + 16, body[2] + 16, 255))
        for i, yy in enumerate([92, 74, 56, 38]):
            d.line([(42, yy), (54, yy)], fill=accent + (210,))
        if glyph == "warrior":
            d.line([(48, 102), (48, 62)], fill=(224, 216, 196, 235), width=2)
            d.line([(42, 84), (54, 84)], fill=accent + (235,), width=2)
            d.polygon([(45, 58), (51, 58), (48, 52)], fill=(240, 226, 190, 235))
        elif glyph == "ranger":
            d.arc([38, 58, 58, 100], 300, 60, fill=(220, 216, 190, 235), width=2)
            d.line([(48, 62), (48, 104)], fill=accent + (235,), width=1)
            d.polygon([(48, 58), (44, 66), (52, 66)], fill=(240, 226, 190, 235))
        else:
            d.line([(48, 104), (48, 58)], fill=(220, 216, 196, 235), width=2)
            d.polygon([(48, 52), (42, 62), (48, 72), (54, 62)], fill=accent + (240,))
            d.point((48, 62), fill=(255, 250, 224, 255))
        d.ellipse([44, 26, 52, 34], fill=accent + (240,))
        d.ellipse([24, 30, 36, 37], fill=(46, 68, 56, 220))
        d.ellipse([58, 24, 70, 31], fill=(50, 72, 58, 210))
        save(im, f"profession_{name}.png")
    # platform base for the two side stones
    im = Image.new("RGBA", (88, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse([6, 16, 82, 29], fill=(66, 78, 94, 255))
    d.ellipse([10, 18, 78, 27], fill=(92, 102, 114, 255))
    d.ellipse([18, 20, 70, 25], fill=(72, 84, 98, 255))
    d.line([(14, 24), (74, 24)], fill=(130, 136, 140, 190), width=1)
    save(im, "profession_base.png")


def standing_stone():
    for suffix, seed in (("a", 1), ("b", 2)):
        im = Image.new("RGBA", (58, 118), (0, 0, 0, 0))
        d = ImageDraw.Draw(im, "RGBA")
        d.ellipse([8, 106, 50, 116], fill=(18, 24, 30, 60))
        d.rectangle([12, 98, 46, 110], fill=(64, 76, 92, 255))
        d.polygon([(18, 104), (20, 32), (28, 16), (40, 18), (44, 32), (42, 104)], fill=(46, 58, 74, 255))
        d.polygon([(22, 100), (24, 36), (30, 22), (38, 24), (40, 36), (38, 100)], fill=(62, 76, 94, 255))
        for i in range(3):
            d.line([(28, 44 + i * 14), (36, 42 + i * 14)], fill=(122, 162, 168, 220))
            d.point((35, 40 + i * 14), fill=(204, 212, 200, 220))
        d.ellipse([22, 26, 32, 33], fill=(48, 70, 58, 210))
        if seed == 2:
            d.polygon([(20, 36), (34, 26), (40, 34), (34, 50), (22, 48)], fill=(40, 52, 68, 255))
        save(im, f"standing_stone_{suffix}.png")


def altar_stone():
    im = Image.new("RGBA", (124, 76), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse([8, 60, 116, 74], fill=(18, 24, 30, 65))
    d.ellipse([16, 52, 108, 66], fill=(74, 86, 102, 255))
    d.rectangle([34, 28, 90, 54], fill=(84, 96, 110, 255))
    d.rectangle([40, 20, 84, 30], fill=(110, 118, 126, 255))
    d.rectangle([48, 14, 76, 22], fill=(60, 72, 86, 255))
    d.rectangle([52, 32, 72, 42], fill=(42, 56, 72, 255))
    for i in range(3):
        d.line([(38, 58 + i * 3), (86, 58 + i * 3)], fill=(132, 136, 136, 190))
    save(im, "altar_stone.png")


def waterfall_frames():
    frames = []
    for f in range(3):
        im = Image.new("RGBA", (72, 156), (0, 0, 0, 0))
        d = ImageDraw.Draw(im, "RGBA")
        rnd = random.Random(400 + f)
        for i in range(10):
            bx = 18 + i * 3.5
            pts = []
            for yy in range(8, 150, 3):
                xx = bx + math.sin((yy + f * 9) * 0.12 + i * 1.3) * 2.0
                pts.append((xx, yy))
            col = rnd.choice([(120, 186, 194), (160, 214, 218), (206, 236, 234)])
            d.line(pts, fill=col + (rnd.randint(100, 190),), width=rnd.choice([1, 1, 2]))
        for _ in range(28):
            fx = 10 + rnd.randint(0, 52)
            fy = 134 + rnd.randint(0, 18)
            rr = rnd.randint(1, 4)
            d.ellipse([fx - rr, fy - 2, fx + rr, fy + 2], fill=(200, 230, 230, rnd.randint(70, 170)))
        frames.append(im)
    sheet = Image.new("RGBA", (72 * 3, 156), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        sheet.alpha_composite(fr, (i * 72, 0))
    save(sheet, "waterfall_sheet.png")


if __name__ == "__main__":
    ground_101()
    ground_valley()
    gate_101()
    stone_lantern()
    stele_101()
    bridge_101()
    threshold_101()
    dead_tree()
    leaf_texture()
    stream_water()
    pool_ripples()
    oracle_beam()
    profession_monolith()
    profession_variants()
    standing_stone()
    altar_stone()
    waterfall_frames()
    print("sacred assets written to", OUT)
