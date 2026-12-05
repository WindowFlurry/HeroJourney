"""Concept art for the Sacred Valley (神谕山谷)."""

from __future__ import annotations

import math
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_sacred_concepts as s

c = s.c
P = s.P
MX, MY, CW, CH = s.MX, s.MY, s.CW, s.CH
OUT = s.OUT

VALLEY_ROCK = (50, 62, 78)
VALLEY_ROCK_LIGHT = (72, 86, 102)
VALLEY_ROCK_HI = (94, 108, 124)
VALLEY_PINE = [(30, 44, 46), (40, 56, 54), (50, 68, 62), (62, 80, 72)]
STONE = (118, 124, 132)
STONE_DARK = (78, 86, 96)
STONE_LIGHT = (152, 154, 150)
MOSS = (48, 72, 58)
WATER_DARK = (18, 42, 54)
WATER = (32, 70, 82)
WATER_LIGHT = (94, 156, 164)
GOLD = (236, 196, 110)
GOLD_LIGHT = (255, 234, 174)
CYAN = (126, 206, 214)
CREAM = (230, 224, 208)


def path_mask(pts, width):
    return s.path_mask(pts, width)


def paving(im, mask, seed):
    rnd = random.Random(seed)
    im.paste(Image.new("RGBA", im.size, (122, 126, 130, 255)), (0, 0), mask)
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for _ in range(1600):
        x, y = rnd.randint(0, CW - 1), rnd.randint(0, CH - 1)
        if mask.getpixel((x, y)) < 128:
            continue
        col = rnd.choice([STONE_DARK, STONE_LIGHT, (136, 140, 144), (108, 114, 122)])
        d.point((x, y), fill=col + (rnd.randint(70, 140),))
    # flagstones
    for _ in range(180):
        x, y = rnd.randint(0, CW - 1), rnd.randint(0, CH - 1)
        if mask.getpixel((x, y)) < 128:
            continue
        w, h = rnd.randint(6, 16), rnd.randint(4, 10)
        col = rnd.choice([(132, 136, 140), (112, 120, 128), (150, 150, 146)])
        d.rounded_rectangle([x, y, x + w, y + h], radius=1, fill=col + (225,))
        d.line([(x + 1, y + 1), (x + w - 1, y + 1)], fill=(170, 172, 168, 170))
    # moss and cracks
    for _ in range(240):
        x, y = rnd.randint(0, CW - 1), rnd.randint(0, CH - 1)
        if mask.getpixel((x, y)) < 128:
            continue
        if rnd.random() < 0.5:
            d.ellipse([x - 2, y - 1, x + 3, y + 1], fill=MOSS + (rnd.randint(70, 150),))
        else:
            d.line([(x, y), (x + rnd.randint(-6, 6), y + rnd.randint(3, 9))], fill=(70, 76, 84, 140), width=1)
    im.alpha_composite(lay)


def pool(im):
    cx, cy = 620, 290
    rx, ry = 150, 84
    # stone rim
    d = ImageDraw.Draw(im, "RGBA")
    for i in range(34):
        ang = i / 34 * math.tau
        x = P(cx + math.cos(ang) * (rx + 6), cy + math.sin(ang) * (ry + 5))[0]
        y = P(cx + math.cos(ang) * (rx + 6), cy + math.sin(ang) * (ry + 5))[1]
        d.ellipse([x - 4, y - 2, x + 4, y + 2], fill=random.choice([STONE, STONE_DARK, (144, 148, 150)]) + (255,))
    # dark teal water
    water = s.pond.resize((rx * 2, ry * 2), Image.NEAREST)
    tx = Image.new("RGBA", water.size, (58, 104, 118))
    rgb = ImageChops.multiply(water.convert("RGB"), tx.convert("RGB")).convert("RGBA")
    rgb.putalpha(water.getchannel("A"))
    mask = Image.new("L", (CW, CH), 0)
    ImageDraw.Draw(mask).ellipse([P(cx - rx, cy - ry)[0], P(cx - rx, cy - ry)[1], P(cx + rx, cy + ry)[0], P(cx + rx, cy + ry)[1]], fill=255)
    lay = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    lay.alpha_composite(rgb, (P(cx - rx, cy - ry)[0], P(cx - rx, cy - ry)[1]))
    im.paste(lay, (0, 0), mask)
    # pale stone lip + reflections of the monoliths
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse([P(cx - rx, cy - ry)[0], P(cx - rx, cy - ry)[1], P(cx + rx, cy + ry)[0], P(cx + rx, cy + ry)[1]], outline=(96, 108, 120, 220), width=2)
    for sx in (550, 700):
        d.line([(P(sx, 238)[0], P(sx, 238)[1]), (P(sx, 350)[0], P(sx, 350)[1])], fill=(24, 52, 64, 70), width=7)
    # ripples
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(lay)
    rnd = random.Random(91)
    for _ in range(70):
        ang = rnd.random() * math.tau
        rr = rnd.uniform(0.2, 0.94)
        x = P(cx + math.cos(ang) * rx * rr, cy + math.sin(ang) * ry * rr)[0]
        y = P(cx + math.cos(ang) * rx * rr, cy + math.sin(ang) * ry * rr)[1]
        ld.line([(x, y), (x + rnd.randint(4, 15), y)], fill=rnd.choice([WATER, WATER_LIGHT]) + (rnd.randint(50, 120),))
    im.alpha_composite(lay)
    # reeds around the rim
    for i in range(18):
        ang = random.random() * math.tau
        x = cx + math.cos(ang) * (rx + 8)
        y = cy + math.sin(ang) * (ry + 8)
        c.paste(im, c.assets["fern"], P(x, y)[0], P(x, y)[1], anchor="center", tint=(120, 156, 148))


def dais(im):
    d = ImageDraw.Draw(im, "RGBA")
    cx, cy = 480, 330
    for i, (rx, ry, col) in enumerate([(66, 24, (70, 80, 92)), (54, 19, (92, 100, 110)), (42, 15, (120, 126, 132))]):
        x0, y0 = P(cx - rx, cy - ry)
        x1, y1 = P(cx + rx, cy + ry)
        d.ellipse([x0, y0, x1, y1], fill=col + (255,))
        d.arc([x0, y0, x1, y1], 180, 360, fill=(168, 172, 174, 190), width=1)
    for i in range(10):
        ang = i / 10 * math.tau
        x, y = P(cx + math.cos(ang) * 60, cy + math.sin(ang) * 23)
        d.ellipse([x - 2, y - 1, x + 2, y + 1], fill=MOSS + (180,))


def profession_stone(im):
    d = ImageDraw.Draw(im, "RGBA")
    x, y = 480, 300
    px, py = P(x, y)
    # shadow and lower block
    s.c.shadow(im, P(x + 3, y + 2)[0], P(x + 3, y + 2)[1], 28, 7, 60)
    d.rectangle([px - 18, py - 8, px + 18, py + 2], fill=(78, 88, 100, 255))
    # monolith body
    d.polygon([(px - 24, py - 6), (px - 21, py - 84), (px - 12, py - 96), (px + 9, py - 96), (px + 20, py - 82), (px + 23, py - 6)], fill=(46, 58, 74, 255))
    d.polygon([(px - 19, py - 10), (px - 16, py - 82), (px - 8, py - 92), (px + 7, py - 92), (px + 16, py - 80), (px + 18, py - 10)], fill=(62, 76, 92, 255))
    d.polygon([(px - 14, py - 14), (px - 11, py - 80), (px - 4, py - 87), (px + 5, py - 87), (px + 12, py - 78), (px + 13, py - 14)], fill=(78, 92, 108, 255))
    # carved channels / profession glyphs
    for i, yy in enumerate([-75, -57, -39, -21]):
        d.line([(px - 8, py + yy), (px + 8, py + yy)], fill=(110, 140, 154, 220), width=1)
    d.line([(px - 2, py - 72), (px + 2, py - 62)], fill=(200, 218, 224, 230), width=1)
    d.line([(px - 4, py - 54), (px + 4, py - 54)], fill=(200, 218, 224, 230), width=1)
    d.line([(px, py - 46), (px, py - 34)], fill=(200, 218, 224, 230), width=1)
    d.ellipse([px - 4, py - 25, px + 4, py - 17], fill=(222, 192, 112, 230))
    # cracks and moss
    d.line([(px + 16, py - 12), (px + 9, py - 56), (px + 13, py - 74)], fill=(30, 40, 50, 190), width=1)
    d.ellipse([px - 22, py - 88, px - 10, py - 80], fill=MOSS + (210,))
    d.ellipse([px + 8, py - 94, px + 20, py - 87], fill=MOSS + (190,))
    # clear stone plaque on the dais front
    d.rectangle([px - 32, py + 38, px + 32, py + 52], fill=(58, 68, 80, 255), outline=(132, 142, 150, 255))
    c.add_text(im, (px, py + 45), "职业石碑", size=9, color=(220, 228, 228), outline=(25, 32, 40), anchor="mm")


def standing_stone(im, x, y, scale=1.28, broken=False):
    s.paste_alpha(im, s.basalt, P(x, y)[0], P(x, y)[1], scale, (190, 204, 218), 1.0, "bottom")
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, P(x + 2, y)[0], P(x + 2, y)[1], 16, 5, 55)
    px, py = P(x, y)
    # base platform
    d.ellipse([px - 18, py - 4, px + 18, py + 3], fill=(70, 82, 96, 255))
    # carved runes
    for i in range(3):
        yy = py - 24 - i * 14
        d.line([(px - 5, yy), (px + 5, yy - 2)], fill=(126, 166, 172, 220), width=1)
        d.point((px + 2, yy - 5), fill=(204, 212, 200, 220))
    d.ellipse([px - 12, py - 68, px - 4, py - 60], fill=MOSS + (180,))
    if broken:
        d.polygon([(px - 11, py - 68), (px + 2, py - 58), (px + 10, py - 66), (px + 6, py - 46), (px - 8, py - 48)], fill=(42, 54, 66, 255))


def altar_scene(im):
    x, y = 760, 296
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, P(x + 3, y + 2)[0], P(x + 3, y + 2)[1], 54, 12, 65)
    px, py = P(x, y)
    # stone platform
    d.ellipse([px - 58, py - 8, px + 58, py + 12], fill=(54, 66, 80, 255))
    d.ellipse([px - 52, py - 6, px + 52, py + 7], fill=(82, 94, 108, 255))
    # stepped stone altar
    d.rectangle([px - 30, py - 8, px + 30, py + 1], fill=(72, 84, 98, 255))
    d.rectangle([px - 26, py - 20, px + 26, py - 8], fill=(90, 102, 116, 255))
    d.rectangle([px - 22, py - 24, px + 22, py - 20], fill=(116, 124, 130, 255))
    d.rectangle([px - 14, py - 27, px + 14, py - 24], fill=(52, 64, 78, 255))
    # candles / small trimmed braziers
    for ox in (-42, 42):
        s.paste_alpha(im, s.brazier, P(x + ox, y - 4)[0], P(x + ox, y - 4)[1], 0.85, (235, 226, 202), 1.0, "bottom")
    for i in range(5):
        cx = x - 18 + i * 9
        d.rectangle([P(cx, y - 12)[0], P(cx, y - 12)[1], P(cx + 1, y - 9)[0], P(cx + 1, y - 9)[1]], fill=(224, 208, 168, 255))
        d.point(P(cx, y - 13), fill=(255, 214, 128, 255))


def waterfall(im):
    x, y = 820, 250
    d = ImageDraw.Draw(im, "RGBA")
    # irregular rock alcove, darker than the surrounding cliff
    d.polygon([P(x - 40, y - 132), P(x - 30, y - 120), P(x - 34, y - 72), P(x - 28, y - 16),
               P(x - 42, y + 4), P(x + 42, y + 4), P(x + 30, y - 14), P(x + 34, y - 76),
               P(x + 28, y - 122), P(x + 40, y - 134)], fill=(34, 44, 58, 255))
    for i in range(18):
        rx = x - 36 + random.randint(0, 72)
        ry = y - 128 + random.randint(0, 120)
        d.ellipse([P(rx, ry)[0], P(rx, ry)[1], P(rx + 3, ry + 2)[0], P(rx + 3, ry + 2)[1]], fill=random.choice([(52, 62, 76), (44, 54, 68), (60, 70, 84)]) + (160,))
    # pale back sheet
    back = Image.new("RGBA", im.size, (0, 0, 0, 0))
    bd = ImageDraw.Draw(back)
    for yy in range(y - 126, y + 2):
        t = (yy - (y - 126)) / 128
        w = int(15 + 7 * (1 - t))
        bd.rectangle([P(x - w, yy)[0], P(x, yy)[1], P(x + w, yy)[0], P(x, yy)[1] + 1], fill=(92, 154, 164, int(35 + 35 * (1 - t))))
    back = back.filter(ImageFilter.GaussianBlur(4))
    im.alpha_composite(back)
    # continuous wavy streaks
    rnd = random.Random(302)
    for i in range(12):
        base_x = x - 20 + i * 3.6
        pts = []
        for yy in range(y - 124, y + 1, 3):
            xx = base_x + math.sin((yy - y) * 0.11 + i * 1.4) * 2.2
            pts.append(P(xx, yy))
        col = rnd.choice([(120, 186, 194), (158, 214, 218), (206, 236, 234)])
        d.line(pts, fill=col + (rnd.randint(100, 190),), width=rnd.choice([1, 1, 2]))
    # central white core
    core = [(P(x + math.sin(yy * 0.09) * 1.5, yy)) for yy in range(y - 120, y + 1, 3)]
    d.line(core, fill=(232, 246, 242, 130), width=3)
    # foam and splash
    for _ in range(48):
        fx = x - 36 + rnd.randint(0, 72)
        fy = y - 4 + rnd.randint(0, 18)
        rr = rnd.randint(1, 4)
        d.ellipse([P(fx - rr, fy - 2)[0], P(fx - rr, fy - 2)[1], P(fx + rr, fy + 2)[0], P(fx + rr, fy + 2)[1]], fill=(200, 230, 230, rnd.randint(70, 180)))
    for rx, ry in [(x - 46, y - 8), (x + 46, y - 4), (x - 34, y + 8), (x + 34, y + 10)]:
        c.paste(im, c.crop_cell(c.assets["deco"], rnd.randint(0, 3), 1, 16, 16), P(rx, ry)[0], P(rx, ry)[1], anchor="center", tint=(112, 130, 142))
    # wet lip / moss
    d.line([(P(x - 30, y - 118)[0], P(x - 30, y - 118)[1]), (P(x + 24, y - 122)[0], P(x + 24, y - 122)[1])], fill=(96, 112, 126, 200), width=2)
    d.ellipse([P(x - 26, y - 124)[0], P(x - 26, y - 124)[1], P(x - 12, y - 118)[0], P(x - 12, y - 118)[1]], fill=(48, 68, 56, 210))
    # short stream into the pool
    d.line([(P(x - 24, y + 6)[0], P(x - 24, y + 6)[1]), (P(x - 68, y + 22)[0], P(x - 68, y + 22)[1])], fill=(60, 122, 134, 180), width=8)


def draw_valley():
    random.seed(2026)
    im = Image.new("RGBA", (CW, CH), (76, 92, 82, 255))
    c.build_ground(im)
    # paths: main axis, plaza, loop south of the pool
    main = [P(480, 610), P(480, 540), P(478, 470), P(482, 410), P(480, 350), P(480, 320)]
    loop = [P(480, 340), P(560, 392), P(660, 396), P(730, 352), P(760, 300)]
    m = path_mask(main, 48)
    m = ImageChops.lighter(m, path_mask(loop, 38))
    plaza = Image.new("L", (CW, CH), 0)
    ImageDraw.Draw(plaza).ellipse([P(480 - 96, 320 - 64)[0], P(480 - 96, 320 - 64)[1], P(480 + 96, 320 + 64)[0], P(480 + 96, 320 + 64)[1]], fill=255)
    m = ImageChops.lighter(m, plaza)
    s.ground_decor(im, 202, 380, m)
    # cliffs form a bowl, leaving the southern entrance open
    s.rock_mass(im, [P(0, 0), P(960, 0), P(960, 170), P(860, 160), P(820, 120), P(760, 160), P(640, 126), P(560, 158), P(440, 126), P(360, 158), P(280, 126), P(200, 166), P(0, 170)], 201, (VALLEY_ROCK, VALLEY_ROCK_LIGHT, VALLEY_ROCK_HI))
    s.cliff(im, "left", -100, 640, 168, 205, 202, (VALLEY_ROCK, VALLEY_ROCK_LIGHT, VALLEY_ROCK_HI))
    s.cliff(im, "right", -100, 640, 792, 760, 203, (VALLEY_ROCK, VALLEY_ROCK_LIGHT, VALLEY_ROCK_HI))
    s.rock_mass(im, [P(0, 338), P(330, 382), P(360, 430), P(334, 490), P(280, 550), P(0, 640)], 204, (VALLEY_ROCK, VALLEY_ROCK_LIGHT, VALLEY_ROCK_HI))
    s.rock_mass(im, [P(960, 338), P(630, 382), P(600, 430), P(626, 490), P(680, 550), P(960, 640)], 205, (VALLEY_ROCK, VALLEY_ROCK_LIGHT, VALLEY_ROCK_HI))
    paving(im, m, 202)
    pool(im)
    # stone ring / flat slabs around the pool
    d = ImageDraw.Draw(im, "RGBA")
    for i in range(18):
        ang = i / 18 * math.tau
        x = 620 + math.cos(ang) * 172
        y = 290 + math.sin(ang) * 100
        d.ellipse([P(x - 5, y - 3)[0], P(x - 5, y - 3)[1], P(x + 5, y + 3)[0], P(x + 5, y + 3)[1]], fill=random.choice([STONE, STONE_DARK, (142, 148, 150)]) + (255,))
    # old pillars
    for x, y, sc in [(424, 210, 1.45), (424, 392, 1.3), (760, 388, 1.2)]:
        s.paste_alpha(im, s.pillar, P(x, y)[0], P(x, y)[1], sc, (188, 202, 216), 1.0, "bottom")
        c.shadow(im, P(x + 2, y)[0], P(x + 2, y)[1], 8, 3, 45)
    dais(im)
    profession_stone(im)
    for x, y, broken in [(550, 180, False), (700, 180, False), (550, 370, True), (700, 370, False), (770, 224, True)]:
        standing_stone(im, x, y, 1.28, broken)
    altar_scene(im)
    waterfall(im)
    # pines and pale birches
    s.pines(im, [(210, 170), (188, 260), (216, 350), (198, 440), (760, 188), (788, 274), (770, 360), (744, 452), (300, 506), (660, 506)], VALLEY_PINE, 1.0, 51)
    c.birch(im, "birch_a", P(392, 470)[0], P(392, 470)[1], 0.9, tint=(176, 196, 208))
    c.birch(im, "birch_c", P(576, 480)[0], P(576, 480)[1], 0.85, tint=(176, 196, 208))
    # cold grade
    im = s.cold_tint(im, (0.72, 0.82, 0.94), 0.50, 1.07, 0.90, (20, 38, 60, 38), 0.40, 0.014)
    # gold oracle beam at the profession stone
    gold_beam(im, 480, 110, 294, 54)
    # rune glows
    for x, y in [(550, 180), (700, 180), (550, 370), (700, 370)]:
        c.glow(im, *P(x, y - 50), 18, (128, 206, 214), 40)
    # altar fire and braziers
    flame(im, 760, 272, 8, 13)
    c.glow(im, *P(760, 270), 32, (255, 178, 82), 110)
    for ox in (-42, 42):
        flame(im, 760 + ox, 290, 5, 8)
        c.glow(im, *P(760 + ox, 288), 18, (255, 164, 74), 75)
    # gold reflection in the pool
    refl = Image.new("RGBA", im.size, (0, 0, 0, 0))
    rd = ImageDraw.Draw(refl)
    for i in range(22):
        x = 526 + random.randint(-10, 10)
        y = 248 + i * 4
        rd.line([(P(x, y)[0], P(x, y)[1]), (P(x + 5, y)[0], P(x + 5, y)[1])], fill=(238, 204, 126, 48), width=2)
    refl = refl.filter(ImageFilter.GaussianBlur(3))
    im.alpha_composite(refl)
    # waterfall mist and pool glints
    for x, y, sx, sy, a in [(820, 250, 0.55, 0.38, 0.14), (650, 330, 0.7, 0.28, 0.08)]:
        fog = s.fog_cloud.resize((int(s.fog_cloud.width * sx), int(s.fog_cloud.height * sy)), Image.BILINEAR)
        fog.putalpha(fog.getchannel("A").point(lambda v: int(v * a)))
        im.alpha_composite(fog, (P(x, y)[0] - fog.width // 2, P(x, y)[1] - fog.height // 2))
    gl = Image.new("RGBA", im.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(gl)
    for _ in range(60):
        ang = random.random() * math.tau
        rr = random.uniform(0.15, 0.9)
        gx = 620 + math.cos(ang) * 140 * rr
        gy = 290 + math.sin(ang) * 78 * rr
        gd.point(P(gx, gy), fill=random.choice([CYAN, CREAM, GOLD_LIGHT]) + (random.randint(60, 150),))
    im.alpha_composite(gl)
    # cold mist
    for x, y, sx, sy, a in [(620, 330, 1.35, 0.45, 0.10), (470, 430, 1.1, 0.4, 0.08), (820, 260, 0.8, 0.4, 0.09)]:
        fog = s.fog_cloud.resize((int(s.fog_cloud.width * sx), int(s.fog_cloud.height * sy)), Image.BILINEAR)
        fog.putalpha(fog.getchannel("A").point(lambda v: int(v * a)))
        im.alpha_composite(fog, (P(x, y)[0] - fog.width // 2, P(x, y)[1] - fog.height // 2))
    # gold dust
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(lay)
    rnd = random.Random(121)
    for _ in range(120):
        x = rnd.randint(P(380, 0)[0], P(760, 0)[0])
        y = rnd.randint(P(0, 120)[1], P(0, 380)[1])
        ld.point((x, y), fill=rnd.choice([GOLD_LIGHT, CYAN, CREAM]) + (rnd.randint(80, 190),))
    im.alpha_composite(lay)
    # labels
    c.add_text(im, P(480, 56), "神谕山谷", size=12, color=(218, 226, 226), outline=(22, 30, 38), anchor="mm")
    c.add_text(im, P(480, 522), "↓ 101 神谕山径", size=9, color=(208, 218, 224), outline=(22, 30, 38), anchor="mm")
    return im


def gold_beam(im, x, top, bottom, width):
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for y in range(top, bottom):
        t = (y - top) / max(1, bottom - top)
        w = int(width * (0.35 + 0.65 * t))
        a = int(18 + 40 * t)
        d.rectangle([P(x - w, y)[0], P(x, y)[1], P(x + w, y)[0], P(x, y)[1] + 1], fill=(255, 220, 146, a))
    lay = lay.filter(ImageFilter.GaussianBlur(9))
    im.alpha_composite(lay)
    core = Image.new("RGBA", im.size, (0, 0, 0, 0))
    cd = ImageDraw.Draw(core)
    for y in range(top, bottom):
        t = (y - top) / max(1, bottom - top)
        w = max(1, int(7 * (0.4 + 0.6 * t)))
        cd.line([(P(x - w, y)[0], P(x, y)[1]), (P(x + w, y)[0], P(x, y)[1])], fill=(255, 238, 182, int(60 + 100 * t)), width=1)
    core = core.filter(ImageFilter.GaussianBlur(2))
    im.alpha_composite(core)
    c.glow(im, *P(x, bottom - 10), 44, (255, 218, 142), 90)


def flame(im, x, y, w, h):
    d = ImageDraw.Draw(im, "RGBA")
    px, py = P(x, y)
    d.polygon([(px - w, py), (px - w // 3, py - h), (px, py - h - 7), (px + w // 2, py - h // 2), (px + w, py)], fill=(235, 142, 58, 230))
    d.polygon([(px - w // 2, py), (px - w // 4, py - h // 2), (px, py - h - 2), (px + w // 3, py - h // 2), (px + w // 2, py)], fill=(255, 214, 116, 240))
    d.polygon([(px - 2, py), (px, py - h // 2), (px + 2, py)], fill=(255, 242, 184, 240))


def crop_view(world, cx, cy):
    left = int(MX + cx - 240)
    top = int(MY + cy - 135)
    view = world.crop((left, top, left + 480, top + 270)).convert("RGBA")
    player = c.crop_cell(c.assets["player"], 0, 0, 48, 48)
    bb = player.getbbox()
    player = player.crop(bb)
    c.shadow(view, 242, 141, 5, 2, 60)
    c.paste(view, player, 240, 141, scale=0.75, tint=(218, 226, 236), anchor="bottom")
    return view.resize((1920, 1080), Image.NEAREST)


def save_valley():
    world = draw_valley()
    play = world.crop((MX, MY, MX + 960, MY + 540))
    play.resize((1920, 1080), Image.NEAREST).convert("RGB").save(os.path.join(OUT, "sacred_valley_overview.png"))
    for name, (cx, cy) in {"south": (480, 340), "stone": (500, 300), "waterfall": (720, 245)}.items():
        crop_view(world, cx, cy).convert("RGB").save(os.path.join(OUT, f"sacred_valley_{name}.png"))
    print("valley concept saved")


if __name__ == "__main__":
    save_valley()
