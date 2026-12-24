"""Concept art for 110 Graydeer Way and White Deer Town."""

from __future__ import annotations

import math
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_grayfir_concept as c

ROOT = c.ROOT
OUT = os.path.join(ROOT, "docs", "visual", "concept")
CAP = os.path.join(ROOT, "docs", "visual", "captures")
os.makedirs(OUT, exist_ok=True)

c.MX, c.MY = 320, 270
c.CW, c.CH = 1600, 1080
MX, MY, CW, CH = c.MX, c.MY, c.CW, c.CH
P = c.P

FONT = "C:/Windows/Fonts/msyh.ttc"
FONT_B = "C:/Windows/Fonts/msyhbd.ttc"

# ---------------------------------------------------------------- palette
ROUTE_GRASS = (112, 126, 88)
ROUTE_DIRT = (151, 124, 96)
ROUTE_DIRT_DARK = (124, 100, 78)
ROUTE_DIRT_LIGHT = (178, 148, 116)
ROUTE_WATER = (63, 101, 103)
ROUTE_WATER_DARK = (43, 76, 82)
ROUTE_WATER_LIGHT = (95, 132, 124)
ROUTE_STONE = (137, 134, 120)
ROUTE_STONE_DARK = (99, 98, 91)
ROUTE_TIMBER = (76, 54, 38)
ROUTE_GOLD = (214, 174, 104)
ROUTE_MIST = (191, 198, 190)

TOWN_GRASS = (125, 138, 95)
TOWN_COBBLE = (154, 146, 128)
TOWN_COBBLE_DARK = (123, 116, 103)
TOWN_COBBLE_LIGHT = (180, 170, 148)
TOWN_PLASTER = (216, 205, 184)
TOWN_PLASTER_DARK = (186, 174, 154)
TOWN_TIMBER = (74, 54, 40)
TOWN_ROOF = (76, 69, 64)
TOWN_ROOF_LIGHT = (101, 91, 82)
TOWN_STONE = (174, 166, 148)
TOWN_STONE_DARK = (129, 123, 112)
TOWN_WATER = (65, 103, 106)
TOWN_WHITE = (234, 226, 205)
TOWN_GOLD = (214, 174, 104)
TOWN_TEAL = (72, 113, 108)
TOWN_WARM = (238, 168, 84)

PINES = [(43, 61, 53), (53, 73, 61), (64, 86, 69), (78, 101, 80)]
PINES_WARM = [(52, 67, 55), (64, 78, 61), (76, 91, 69), (92, 106, 79)]


def F(size, bold=False):
    return ImageFont.truetype(FONT_B if bold else FONT, size)


def text(d, xy, s, size=18, color=TOWN_WHITE, bold=False, anchor="la"):
    d.text(xy, s, font=F(size, bold), fill=color, anchor=anchor)


def dusk_cool(im):
    rgb = im.convert("RGB")
    r, g, b = rgb.split()
    r = r.point(lambda v: min(255, int(v * 0.84)))
    g = g.point(lambda v: min(255, int(v * 0.88)))
    b = b.point(lambda v: min(255, int(v * 0.95)))
    rgb = ImageEnhance.Color(Image.merge("RGB", (r, g, b))).enhance(0.62)
    rgb = ImageEnhance.Contrast(rgb).enhance(1.05)
    rgb = ImageEnhance.Brightness(rgb).enhance(0.94)
    rgba = Image.alpha_composite(rgb.convert("RGBA"), Image.new("RGBA", im.size, (18, 30, 42, 20)))
    vig = Image.new("L", im.size, 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse([-CW * 0.12, -CH * 0.18, CW * 1.12, CH * 1.18], fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(80))
    dark = Image.new("RGBA", im.size, (12, 16, 22, 255))
    dark.putalpha(vig.point(lambda v: int((255 - v) * 0.28)))
    rgba = Image.alpha_composite(rgba, dark)
    noise = Image.effect_noise(im.size, 8).convert("L").point(lambda v: int((v - 128) * 0.45 + 128))
    grain = Image.merge("RGB", (noise, noise, noise))
    return Image.blend(rgba.convert("RGB"), grain, 0.025).convert("RGBA")


def warm_town(im):
    rgb = im.convert("RGB")
    r, g, b = rgb.split()
    r = r.point(lambda v: min(255, int(v * 1.02)))
    g = g.point(lambda v: min(255, int(v * 0.98)))
    b = b.point(lambda v: min(255, int(v * 0.92)))
    rgb = ImageEnhance.Color(Image.merge("RGB", (r, g, b))).enhance(0.74)
    rgb = ImageEnhance.Contrast(rgb).enhance(1.035)
    rgb = ImageEnhance.Brightness(rgb).enhance(0.99)
    rgba = Image.alpha_composite(rgb.convert("RGBA"), Image.new("RGBA", im.size, (44, 30, 18, 10)))
    vig = Image.new("L", im.size, 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse([-CW * 0.12, -CH * 0.16, CW * 1.12, CH * 1.16], fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(85))
    dark = Image.new("RGBA", im.size, (18, 15, 12, 255))
    dark.putalpha(vig.point(lambda v: int((255 - v) * 0.18)))
    rgba = Image.alpha_composite(rgba, dark)
    noise = Image.effect_noise(im.size, 7).convert("L").point(lambda v: int((v - 128) * 0.35 + 128))
    grain = Image.merge("RGB", (noise, noise, noise))
    return Image.blend(rgba.convert("RGB"), grain, 0.018).convert("RGBA")


def paint_dirt(im, mask, seed=0):
    rnd = random.Random(seed)
    im.paste(Image.new("RGBA", im.size, ROUTE_DIRT + (255,)), (0, 0), mask)
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(1700):
        x, y = rnd.randint(0, im.width - 1), rnd.randint(0, im.height - 1)
        if mask.getpixel((x, y)) < 128:
            continue
        col = rnd.choice([ROUTE_DIRT_DARK, ROUTE_DIRT_LIGHT, (160, 134, 104)])
        rr = 1 if rnd.random() < 0.84 else 2
        d.ellipse([x, y, x + rr, y + rr], fill=col + (rnd.randint(60, 150),))
    im.alpha_composite(layer)
    edge = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ed = ImageDraw.Draw(edge)
    for _ in range(700):
        x, y = rnd.randint(0, im.width - 1), rnd.randint(0, im.height - 1)
        if mask.getpixel((x, y)) > 0:
            continue
        near = False
        for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2)):
            xx, yy = min(max(x + dx, 0), im.width - 1), min(max(y + dy, 0), im.height - 1)
            if mask.getpixel((xx, yy)) > 0:
                near = True
                break
        if near:
            ed.ellipse([x - 2, y - 1, x + 2, y + 1], fill=ROUTE_GRASS + (rnd.randint(90, 180),))
    im.alpha_composite(edge)


def paint_cobble(im, mask, seed=0):
    rnd = random.Random(seed)
    im.paste(Image.new("RGBA", im.size, TOWN_COBBLE + (255,)), (0, 0), mask)
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(1800):
        x, y = rnd.randint(0, im.width - 1), rnd.randint(0, im.height - 1)
        if mask.getpixel((x, y)) < 128:
            continue
        w, h = rnd.randint(3, 8), rnd.randint(2, 5)
        col = rnd.choice([TOWN_COBBLE_DARK, TOWN_COBBLE_LIGHT, (145, 137, 121)])
        d.rounded_rectangle([x, y, x + w, y + h], radius=1, fill=col + (rnd.randint(70, 170),))
    im.alpha_composite(layer)
    edge = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ed = ImageDraw.Draw(edge)
    for _ in range(400):
        x, y = rnd.randint(0, im.width - 1), rnd.randint(0, im.height - 1)
        if mask.getpixel((x, y)) > 0:
            continue
        near = False
        for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2)):
            xx, yy = min(max(x + dx, 0), im.width - 1), min(max(y + dy, 0), im.height - 1)
            if mask.getpixel((xx, yy)) > 0:
                near = True
                break
        if near:
            ed.ellipse([x - 2, y - 1, x + 2, y + 1], fill=TOWN_GRASS + (rnd.randint(80, 160),))
    im.alpha_composite(edge)


def mask_line(size, pts, width):
    m = Image.new("L", size, 0)
    d = ImageDraw.Draw(m)
    d.line([(int(x), int(y)) for x, y in pts], fill=255, width=width, joint="curve")
    for x, y in pts:
        r = width // 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    return m


def tree_row(im, palette, seed, top=True, bottom=True, side=True):
    old = c.FIRS
    c.FIRS = palette
    rnd = random.Random(seed)
    if top:
        for x in range(-30, 1000, 34):
            if rnd.random() < 0.82:
                c.fir(im, x, rnd.randint(4, 74), rnd.randint(46, 74), rnd.randint(28, 44))
            if rnd.random() < 0.24:
                c.birch(im, "birch_a" if rnd.random() < 0.7 else "birch_e", x + 12, rnd.randint(20, 76), 0.85)
    if bottom:
        for x in range(-30, 1000, 32):
            c.fir(im, x, rnd.randint(468, 548), rnd.randint(46, 74), rnd.randint(28, 44))
            if rnd.random() < 0.22:
                c.birch(im, "birch_a" if rnd.random() < 0.7 else "birch_e", x + 10, rnd.randint(470, 540), 0.85)
    if side:
        for y in range(82, 480, 42):
            c.fir(im, rnd.randint(-30, 22), y, rnd.randint(44, 64), rnd.randint(26, 40))
            c.fir(im, rnd.randint(940, 1010), y, rnd.randint(44, 64), rnd.randint(26, 40))
    c.FIRS = old


def river(im):
    d = ImageDraw.Draw(im, "RGBA")
    left, right = P(456, 0)[0], P(508, 0)[0]
    # banks
    d.polygon([(left - 16, 0), (right + 16, 0), (right + 16, CH), (left - 16, CH)], fill=(105, 105, 84, 255))
    d.rectangle([left, 0, right, CH], fill=ROUTE_WATER + (255,))
    for y in range(0, CH, 8):
        wave = int(math.sin(y * 0.09) * 2)
        d.line([(left + 8, y), (right - 8 + wave, y + 3)], fill=ROUTE_WATER_LIGHT + (80,), width=1)
    # bank stones / reeds
    rnd = random.Random(31)
    for y in range(20, CH - 10, 26):
        for x in (left - 13, right + 12):
            d.ellipse([x - 5, y - 2, x + 5, y + 4], fill=(146, 142, 122, 255))
            d.line([(x, y - 2), (x + rnd.randint(-4, 4), y - rnd.randint(8, 18))], fill=(84, 116, 82, 255), width=1)


def bridge(im):
    d = ImageDraw.Draw(im, "RGBA")
    x0, x1 = P(428, 0)[0], P(530, 0)[0]
    y0, y1 = P(0, 254)[1], P(0, 332)[1]
    c.shadow(im, (x0 + x1) // 2, y1, 52, 10, 60)
    d.rectangle([x0, y0 + 10, x1, y1 - 4], fill=ROUTE_STONE_DARK + (255,))
    d.rectangle([x0 + 3, y0 + 6, x1 - 3, y1 - 8], fill=ROUTE_STONE + (255,))
    for y in range(y0 + 10, y1 - 6, 9):
        d.line([(x0 + 4, y), (x1 - 4, y)], fill=(116, 113, 102, 255), width=1)
    for x in range(x0 + 8, x1 - 4, 14):
        d.line([(x, y0 + 7), (x, y1 - 8)], fill=(110, 108, 98, 255), width=1)
    # low stone railings
    for yy in (y0 + 2, y1 - 10):
        d.rectangle([x0, yy, x1, yy + 3], fill=(168, 160, 140, 255))
        for x in range(x0 + 4, x1, 18):
            d.rectangle([x, yy - 5, x + 4, yy + 3], fill=(125, 122, 110, 255))
    # path strips continuing on the approaches
    d.rectangle([x0 - 30, y0 + 20, x0, y1 - 20], fill=ROUTE_DIRT + (255,))
    d.rectangle([x1, y0 + 20, x1 + 34, y1 - 20], fill=ROUTE_DIRT + (255,))


def deer_statue(im, px, py, color, shade, scale=1.0):
    d = ImageDraw.Draw(im, "RGBA")
    s = scale
    # four legs
    for lx in (-18, -8, 7, 15):
        d.rectangle([px + lx * s, py - 26 * s, px + (lx + 4) * s, py], fill=color + (255,))
    # body
    d.ellipse([px - 25 * s, py - 45 * s, px + 19 * s, py - 23 * s], fill=color + (255,))
    # neck + head
    d.polygon([(px + 8 * s, py - 40 * s), (px + 17 * s, py - 63 * s), (px + 25 * s, py - 60 * s), (px + 19 * s, py - 34 * s)], fill=color + (255,))
    d.ellipse([px + 22 * s, py - 70 * s, px + 35 * s, py - 56 * s], fill=color + (255,))
    d.ellipse([px + 31 * s, py - 63 * s, px + 38 * s, py - 57 * s], fill=color + (255,))
    # ears + antlers
    d.polygon([(px + 23 * s, py - 68 * s), (px + 19 * s, py - 78 * s), (px + 27 * s, py - 72 * s)], fill=color + (255,))
    for ax, ay in ((28, -78), (22, -76)):
        d.line([(px + ax * s, py - 68 * s), (px + (ax + 3) * s, py + ay * s)], fill=shade + (255,), width=max(1, int(2 * s)))
        d.line([(px + (ax + 1) * s, py + (ay + 4) * s), (px + (ax - 4) * s, py + (ay - 1) * s)], fill=shade + (255,), width=max(1, int(2 * s)))
    # tail
    d.line([(px - 24 * s, py - 36 * s), (px - 32 * s, py - 43 * s)], fill=shade + (255,), width=max(1, int(2 * s)))


def deer_stone(im):
    x, y = 300, 242
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, px, py, 30, 7, 65)
    d.rectangle([px - 26, py - 18, px + 26, py + 2], fill=(79, 79, 72, 255))
    d.rectangle([px - 22, py - 20, px + 22, py - 16], fill=(112, 110, 99, 255))
    deer_statue(im, px, py - 18, (106, 108, 102), (78, 82, 78), 0.72)
    # offering bowl + small candles
    d.ellipse([px + 22, py - 12, px + 36, py - 5], fill=(80, 76, 68, 255))
    d.ellipse([px + 24, py - 11, px + 34, py - 7], fill=(120, 88, 52, 255))
    for xx in (px - 35, px + 20):
        d.rectangle([xx, py - 22, xx + 3, py - 9], fill=(198, 178, 132, 255))
        d.ellipse([xx - 1, py - 28, xx + 4, py - 21], fill=(246, 176, 88, 255))


def rest_stop(im):
    x, y = 646, 214
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, px + 4, py, 52, 9, 56)
    # lean-to
    for ox in (-40, 32):
        d.rectangle([px + ox, py - 52, px + ox + 4, py], fill=(75, 54, 38, 255))
    d.polygon([(px - 52, py - 54), (px + 4, py - 80), (px + 48, py - 48), (px + 42, py - 42), (px + 4, py - 68), (px - 46, py - 46)], fill=(62, 48, 38, 255))
    d.rectangle([px - 34, py - 10, px + 22, py - 3], fill=(108, 78, 50, 255))
    d.line([(px - 28, py - 2), (px - 28, py + 6)], fill=(72, 52, 36, 255), width=3)
    d.line([(px + 16, py - 2), (px + 16, py + 6)], fill=(72, 52, 36, 255), width=3)
    # brazier
    d.ellipse([px + 36, py - 10, px + 52, py - 2], fill=(56, 50, 42, 255))
    d.polygon([(px + 40, py - 9), (px + 44, py - 25), (px + 49, py - 9)], fill=(236, 146, 60, 235))
    d.polygon([(px + 43, py - 9), (px + 45, py - 20), (px + 47, py - 9)], fill=(255, 218, 128, 245))
    # lantern on a pole
    d.rectangle([px - 54, py - 72, px - 52, py - 4], fill=(70, 52, 38, 255))
    d.rectangle([px - 59, py - 80, px - 47, py - 71], fill=(218, 178, 98, 255))
    # sign
    d.rectangle([px - 22, py - 34, px + 26, py - 24], fill=(92, 68, 46, 255), outline=(38, 28, 20, 255), width=1)


def signpost(im, x, y, label, size=8):
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle([px - 2, py - 36, px + 2, py], fill=(74, 54, 38, 255))
    d.rectangle([px - 24, py - 40, px + 24, py - 27], fill=(88, 66, 44, 255), outline=(40, 30, 22, 255), width=1)
    c.add_text(im, (px, py - 34), label, size=size, color=(220, 204, 170), outline=(28, 22, 16), anchor="mm")


def town_gate(im, x, y, label, distant=True):
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, px, py + 2, 45, 6, 58)
    for ox in (-34, 30):
        d.rectangle([px + ox, py - 74, px + ox + 6, py], fill=(176, 168, 150, 255))
        d.rectangle([px + ox + 1, py - 72, px + ox + 4, py - 2], fill=(196, 186, 164, 255))
    # low wall wings make the gate read as part of the town wall
    d.rectangle([px - 94, py - 23, px - 40, py], fill=(164, 156, 140, 255))
    d.rectangle([px + 40, py - 23, px + 94, py], fill=(164, 156, 140, 255))
    for wx in range(px - 92, px - 40, 14):
        d.rectangle([wx, py - 29, wx + 5, py - 21], fill=(142, 134, 120, 255))
    for wx in range(px + 42, px + 94, 14):
        d.rectangle([wx, py - 29, wx + 5, py - 21], fill=(142, 134, 120, 255))
    d.rectangle([px - 40, py - 82, px + 40, py - 70], fill=(164, 156, 140, 255))
    d.polygon([(px - 46, py - 82), (px, py - 102), (px + 46, py - 82)], fill=(70, 64, 60, 255))
    d.polygon([(px - 42, py - 82), (px, py - 98), (px + 42, py - 82)], fill=(90, 81, 73, 255))
    # pale roofs just beyond the wall, a hint of the town / town edge
    if distant:
        for rx, ry, rw in ((px - 82, py - 88, 30), (px + 54, py - 92, 34)):
            d.rectangle([rx, ry, rx + rw, ry + 20], fill=(206, 197, 177, 255))
            d.polygon([(rx - 5, ry), (rx + rw // 2, ry - 14), (rx + rw + 5, ry)], fill=(76, 69, 64, 255))
    d.rectangle([px - 30, py - 42, px + 30, py - 32], fill=(92, 68, 46, 255), outline=(40, 30, 20, 255), width=1)
    c.add_text(im, (px, py - 37), label, size=8, color=(232, 214, 176), outline=(30, 24, 16), anchor="mm")


def route_world():
    random.seed(110)
    im = Image.new("RGBA", (CW, CH), ROUTE_GRASS + (255,))
    c.build_ground(im)
    road = mask_line(im.size, [P(-60, 300), P(100, 302), P(250, 298), P(420, 300), P(620, 300), P(790, 302), P(1000, 300)], 62)
    paint_dirt(im, road, 21)
    river(im)
    bridge(im)
    tree_row(im, PINES, 22, top=True, bottom=True, side=True)

    # West village edge / sign; east White Deer outer gate.
    signpost(im, 60, 260, "← 灰杉村")
    signpost(im, 165, 330, "白鹿镇 2里", 7)
    deer_stone(im)
    rest_stop(im)
    town_gate(im, 900, 300, "白鹿镇 →")

    # Roadside details.
    c.handcart(im, P(590, 318)[0], P(590, 318)[1])
    for x, y in [(220, 350), (250, 332), (370, 318), (390, 310), (720, 320), (745, 308), (840, 325)]:
        cell = c.crop_cell(c.assets["deco"], random.randint(0, 3), 0, 16, 16)
        c.paste(im, cell, P(x, y)[0], P(x, y)[1], anchor="center")
    for x, y in [(320, 300), (500, 315), (770, 315)]:
        c.paste(im, c.assets["fern"], P(x, y)[0], P(x, y)[1], anchor="center", tint=(128, 148, 126))

    im = dusk_cool(im)

    # Warm rest-stop / gate lights, cool water glints.
    for x, y, r, col, a in [
        (650, 224, 42, (246, 172, 86), 54),
        (505, 300, 25, (146, 198, 196), 30),
        (900, 280, 30, (222, 188, 124), 30),
    ]:
        c.glow(im, P(x, y)[0], P(x, y)[1], r, col, a)
    c.add_text(im, P(480, 45), "110 · 灰鹿古道", size=14, color=(235, 220, 186), outline=(28, 22, 16), anchor="mm")
    return im


# ---------------------------------------------------------------- town
def building(im, x, y, w, h, kind, label):
    d = ImageDraw.Draw(im, "RGBA")
    px0, py0 = P(x, y)
    px1, py1 = P(x + w, y + h)
    cx = (px0 + px1) // 2
    c.shadow(im, cx + 3, py1 + 2, (px1 - px0) // 2 + 8, 8, 56)
    roof_top = py0 - 17
    roof_bottom = py0 + int((py1 - py0) * 0.48)
    wall_top = roof_bottom - 4
    # wall
    if kind == "forge":
        wall = (122, 106, 90)
        roof = (61, 54, 50)
        trim = (70, 50, 38)
    elif kind == "church":
        wall = (196, 192, 180)
        roof = (72, 70, 76)
        trim = (136, 130, 118)
    elif kind == "guild":
        wall = (214, 201, 176)
        roof = (72, 64, 58)
        trim = (92, 68, 48)
    elif kind == "shop":
        wall = (207, 193, 167)
        roof = (82, 73, 66)
        trim = (92, 68, 46)
    else:
        wall = (218, 207, 186)
        roof = (80, 71, 66)
        trim = (86, 62, 44)
    d.rectangle([px0, wall_top, px1, py1], fill=wall + (255,))
    # timber frame
    d.rectangle([px0, wall_top, px0 + 4, py1], fill=trim + (255,))
    d.rectangle([px1 - 4, wall_top, px1, py1], fill=trim + (255,))
    for xx in range(px0 + 18, px1 - 10, 30):
        d.rectangle([xx, wall_top, xx + 3, py1], fill=trim + (255,))
    d.line([(px0, wall_top + 3), (px1, wall_top + 3)], fill=trim + (255,), width=3)
    # roof
    d.polygon([(px0 - 8, roof_bottom), (cx, roof_top), (px1 + 8, roof_bottom)], fill=roof + (255,))
    d.polygon([(px0 - 8, roof_bottom), (cx, roof_top), (px1 + 8, roof_bottom), (px1 + 2, roof_bottom + 5), (cx, roof_top + 5), (px0 - 2, roof_bottom + 5)], fill=(roof[0] + 20, roof[1] + 18, roof[2] + 14, 255))
    for i in range(3):
        yy = roof_top + 8 + i * 9
        d.line([(px0 + 8 + i * 4, yy + 6), (px1 - 8 - i * 4, yy + 6)], fill=(roof[0] + 14, roof[1] + 12, roof[2] + 10, 120), width=1)
    # windows
    win_y = wall_top + 14
    n = max(1, (px1 - px0 - 34) // 40)
    for i in range(n):
        wx = px0 + 20 + i * 40
        d.rectangle([wx, win_y, wx + 12, win_y + 16], fill=(62, 74, 77, 255), outline=(56, 40, 30, 255), width=1)
        d.line([(wx + 6, win_y + 1), (wx + 6, win_y + 15)], fill=(104, 86, 62, 255), width=1)
        d.line([(wx + 1, win_y + 8), (wx + 11, win_y + 8)], fill=(104, 86, 62, 255), width=1)
    # door and steps
    door_w = 22 if kind != "guild" else 32
    dx = cx - door_w // 2
    d.rectangle([dx, py1 - 26, dx + door_w, py1], fill=(68, 49, 35, 255), outline=(44, 32, 24, 255), width=2)
    d.rectangle([dx + 3, py1 - 23, dx + door_w - 3, py1 - 2], fill=(95, 70, 48, 255))
    d.rectangle([dx - 4, py1, dx + door_w + 4, py1 + 5], fill=(154, 145, 126, 255))
    # kind-specific
    if kind == "guild":
        # white-deer banner boards and antler mark
        for bx in (px0 + 12, px1 - 28):
            d.rectangle([bx, wall_top + 2, bx + 14, wall_top + 24], fill=(228, 220, 198, 255))
            d.line([(bx + 7, wall_top + 5), (bx + 7, wall_top + 19)], fill=(112, 88, 60, 255), width=1)
            d.line([(bx + 7, wall_top + 9), (bx + 2, wall_top + 4)], fill=(112, 88, 60, 255), width=1)
            d.line([(bx + 7, wall_top + 9), (bx + 12, wall_top + 4)], fill=(112, 88, 60, 255), width=1)
        # sign over door
        d.rectangle([cx - 30, wall_top - 2, cx + 30, wall_top + 12], fill=(84, 62, 42, 255), outline=(44, 32, 22, 255), width=1)
    elif kind == "church":
        # steeple
        sx = cx
        d.rectangle([sx - 12, roof_top - 32, sx + 12, roof_top + 6], fill=(190, 186, 174, 255))
        d.polygon([(sx - 16, roof_top - 32), (sx, roof_top - 52), (sx + 16, roof_top - 32)], fill=(66, 62, 60, 255))
        d.line([(sx, roof_top - 67), (sx, roof_top - 54)], fill=(210, 184, 124, 255), width=2)
        d.line([(sx - 5, roof_top - 62), (sx + 5, roof_top - 62)], fill=(210, 184, 124, 255), width=2)
        d.ellipse([sx - 5, roof_top - 20, sx + 5, roof_top - 8], fill=(84, 96, 102, 255), outline=(134, 122, 104, 255))
    elif kind == "forge":
        # chimney + smoke
        d.rectangle([px1 - 30, roof_top - 20, px1 - 16, roof_top + 8], fill=(96, 84, 72, 255))
        for i in range(4):
            d.ellipse([px1 - 30 + i * 3, roof_top - 30 - i * 8, px1 - 6 + i * 2, roof_top - 20 - i * 8], fill=(150, 146, 136, 70))
        d.rectangle([px0 + 14, wall_top + 2, px0 + 26, wall_top + 10], fill=(92, 64, 40, 255))
    elif kind == "shop":
        # striped awning
        for i in range(5):
            ax = px0 + 8 + i * 14
            d.polygon([(ax, wall_top - 1), (ax + 7, wall_top - 9), (ax + 14, wall_top - 1)], fill=(226, 216, 192, 255) if i % 2 == 0 else (86, 115, 104, 255))
        d.rectangle([px0 + 10, py1 - 14, px0 + 24, py1 - 2], fill=(120, 90, 56, 255))
    elif kind == "hotel":
        # hanging sign + flower box
        d.rectangle([px0 - 4, wall_top + 8, px0 + 14, wall_top + 22], fill=(84, 62, 42, 255), outline=(44, 32, 22, 255))
        d.rectangle([px0 + 18, wall_top + 3, px1 - 18, wall_top + 9], fill=(86, 116, 94, 255))
        for fx in range(px0 + 22, px1 - 20, 14):
            d.ellipse([fx, wall_top + 1, fx + 5, wall_top + 6], fill=(210, 142, 104, 255))


def fountain(im):
    x, y = 470, 300
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, px + 4, py + 4, 52, 12, 50)
    d.ellipse([px - 54, py - 20, px + 54, py + 24], fill=(132, 126, 112, 255))
    d.ellipse([px - 48, py - 17, px + 48, py + 18], fill=(176, 168, 150, 255))
    d.ellipse([px - 42, py - 14, px + 42, py + 12], fill=TOWN_WATER + (255,))
    for i in range(3):
        d.arc([px - 34 + i * 4, py - 10 + i * 3, px + 34 - i * 4, py + 8 - i * 2], 200, 340, fill=(123, 162, 158, 160), width=1)
    # pedestal + white deer statue
    d.rectangle([px - 15, py - 44, px + 15, py - 12], fill=(188, 180, 162, 255))
    d.rectangle([px - 19, py - 47, px + 19, py - 42], fill=(210, 201, 180, 255))
    deer_statue(im, px, py - 47, (226, 220, 202), (190, 184, 168), 0.82)
    for lx in (-2, 13):
        d.rectangle([px + lx, py - 10, px + lx + 3, py - 4], fill=(216, 178, 108, 255))


def fountain_deerless(im):
    """Fountain basin only: no baked pedestal or deer statue.

    The new standalone `white_deer_statue.png` sprite is layered on top at
    runtime, so the baked ground must leave the basin and water clear.
    """
    x, y = 470, 300
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, px + 4, py + 4, 52, 12, 50)
    d.ellipse([px - 54, py - 20, px + 54, py + 24], fill=(132, 126, 112, 255))
    d.ellipse([px - 48, py - 17, px + 48, py + 18], fill=(176, 168, 150, 255))
    d.ellipse([px - 42, py - 14, px + 42, py + 12], fill=TOWN_WATER + (255,))
    for i in range(3):
        d.arc([px - 34 + i * 4, py - 10 + i * 3, px + 34 - i * 4, py + 8 - i * 2], 200, 340, fill=(123, 162, 158, 160), width=1)
    for lx in (-2, 13):
        d.rectangle([px + lx, py - 10, px + lx + 3, py - 4], fill=(216, 178, 108, 255))


def dock(im):
    d = ImageDraw.Draw(im, "RGBA")
    # small harbour inlet with a soft shore, kept out of the four road exits
    shore = [(744, 448), (756, 432), (784, 424), (820, 420), (856, 422), (894, 430), (930, 442), (956, 456), (966, 472), (966, 552), (744, 552)]
    water = [(756, 452), (766, 440), (792, 432), (824, 428), (856, 430), (890, 438), (922, 448), (946, 462), (954, 478), (954, 548), (756, 548)]
    d.polygon([(P(x, y)[0], P(x, y)[1]) for x, y in shore], fill=(128, 124, 104, 255))
    d.polygon([(P(x, y)[0], P(x, y)[1]) for x, y in water], fill=TOWN_WATER + (255,))
    # shore foam / wet edge
    for i in range(len(water) - 2):
        x0, y0 = water[i]
        x1, y1 = water[i + 1]
        d.line([(P(x0, y0)[0], P(x0, y0)[1]), (P(x1, y1)[0], P(x1, y1)[1])], fill=(165, 184, 166, 150), width=2)
    for y in range(462, 540, 14):
        d.line([(P(768, y)[0], P(768, y)[1]), (P(940, y + 5)[0], P(940, y + 5)[1])], fill=(132, 172, 168, 90), width=1)
    # pier
    d.polygon([(P(836, 440)[0], P(836, 440)[1]), (P(876, 440)[0], P(876, 440)[1]), (P(884, 510)[0], P(884, 510)[1]), (P(828, 510)[0], P(828, 510)[1])], fill=(103, 82, 58, 255))
    for y in range(448, 510, 12):
        d.line([(P(828, y)[0], P(828, y)[1]), (P(884, y + 2)[0], P(884, y + 2)[1])], fill=(71, 54, 40, 255), width=2)
    for x in (832, 876):
        for y in (442, 474, 502):
            d.rectangle([P(x, y)[0], P(x, y)[1], P(x + 4, y + 8)[0], P(x + 4, y + 8)[1]], fill=(74, 54, 38, 255))
    # boat
    d.polygon([(P(790, 462)[0], P(790, 462)[1]), (P(838, 462)[0], P(838, 462)[1]), (P(828, 490)[0], P(828, 490)[1]), (P(800, 490)[0], P(800, 490)[1])], fill=(92, 66, 46, 255))
    d.line([(P(810, 466)[0], P(810, 466)[1]), (P(826, 480)[0], P(826, 480)[1])], fill=(170, 148, 110, 255), width=2)
    # crates / lantern
    c.paste(im, c.assets["crate"], P(890, 398)[0], P(890, 398)[1], anchor="bottom")
    c.paste(im, c.assets["barrel"], P(912, 402)[0], P(912, 402)[1], anchor="bottom")
    c.paste(im, c.assets["lantern"], P(824, 410)[0], P(824, 410)[1], anchor="bottom")


def town_world():
    random.seed(111)
    im = Image.new("RGBA", (CW, CH), TOWN_GRASS + (255,))
    c.build_ground(im)
    main = mask_line(im.size, [P(-60, 300), P(100, 300), P(250, 300), P(420, 300), P(620, 300), P(790, 300), P(1000, 300)], 84)
    vert = mask_line(im.size, [P(470, -60), P(470, 120), P(470, 300), P(470, 460), P(470, 600)], 84)
    m = ImageChops.lighter(main, vert)
    d = ImageDraw.Draw(m)
    d.ellipse([P(330, 210)[0], P(330, 210)[1], P(610, 390)[0], P(610, 390)[1]], fill=255)
    # spurs to the five doors
    for pts in [
        [P(470, 300), P(187, 270), P(187, 155)],
        [P(470, 260), P(415, 220), P(415, 156)],
        [P(560, 280), P(680, 230), P(720, 160)],
        [P(470, 340), P(350, 390), P(205, 405)],
        [P(560, 340), P(660, 390), P(740, 405)],
    ]:
        mm = mask_line(im.size, pts, 34)
        m = ImageChops.lighter(m, mm)
    paint_cobble(im, m, 32)
    # path to the dock
    dock_path = mask_line(im.size, [P(620, 370), P(710, 400), P(800, 420), P(846, 438)], 28)
    paint_cobble(im, dock_path, 33)

    building(im, 100, 82, 175, 69, "hotel", "旅馆")
    building(im, 335, 80, 160, 72, "church", "教会")
    building(im, 610, 82, 220, 72, "guild", "冒险者公会")
    building(im, 120, 350, 170, 58, "shop", "商店")
    building(im, 650, 350, 180, 58, "forge", "铁匠铺")
    fountain(im)
    town_gate(im, 42, 300, "← 110 灰鹿古道")
    dock(im)

    # edge trees / flowers, kept off the roads.
    old = c.FIRS
    c.FIRS = PINES_WARM
    rnd = random.Random(34)
    for x in range(-20, 1000, 38):
        c.fir(im, x, rnd.randint(10, 58), rnd.randint(44, 64), rnd.randint(26, 40))
        if rnd.random() < 0.18:
            c.birch(im, "birch_e", x + 12, rnd.randint(24, 58), 0.8)
    for x in range(-20, 700, 38):
        c.fir(im, x, rnd.randint(506, 560), rnd.randint(46, 66), rnd.randint(26, 42))
    for y in range(70, 380, 54):
        c.fir(im, rnd.randint(-25, 12), y, rnd.randint(42, 58), rnd.randint(24, 36))
        c.fir(im, rnd.randint(950, 1000), y + rnd.randint(-8, 8), rnd.randint(42, 58), rnd.randint(24, 36))
    c.FIRS = old

    # Market and lamp details.
    for x, y in [(250, 300), (610, 300), (70, 300), (830, 300), (470, 200)]:
        c.paste(im, c.assets["lantern"], P(x, y)[0], P(x, y)[1], anchor="bottom")
    for x, y in [(250, 356), (300, 350), (620, 350), (660, 402), (300, 402)]:
        c.paste(im, c.assets["barrel"] if (x + y) % 3 else c.assets["crate"], P(x, y)[0], P(x, y)[1], anchor="bottom")
    c.handcart(im, P(560, 350)[0], P(560, 350)[1])
    # White Deer banners at the guild and west gate.
    for x, y in [(600, 86), (840, 86), (390, 288)]:
        d = ImageDraw.Draw(im, "RGBA")
        d.rectangle([P(x, y)[0] - 1, P(x, y)[1] - 54, P(x, y)[0] + 1, P(x, y)[1]], fill=(74, 54, 38, 255))
        d.rectangle([P(x, y)[0] - 8, P(x, y)[1] - 52, P(x, y)[0] + 8, P(x, y)[1] - 31], fill=(230, 223, 202, 255))
        d.line([(P(x, y)[0], P(x, y)[1] - 48), (P(x, y)[0], P(x, y)[1] - 35)], fill=(110, 86, 58, 255), width=1)
        d.line([(P(x, y)[0], P(x, y)[1] - 44), (P(x, y)[0] - 5, P(x, y)[1] - 49)], fill=(110, 86, 58, 255), width=1)
        d.line([(P(x, y)[0], P(x, y)[1] - 44), (P(x, y)[0] + 5, P(x, y)[1] - 49)], fill=(110, 86, 58, 255), width=1)

    im = warm_town(im)

    # warm windows / lanterns / forge
    for x, y, r, col, a in [
        (70, 282, 34, (238, 174, 92), 46),
        (250, 282, 25, (238, 174, 92), 36),
        (610, 282, 30, (238, 174, 92), 36),
        (830, 282, 30, (238, 174, 92), 36),
        (470, 290, 45, (124, 172, 166), 24),
        (660, 384, 40, (246, 150, 66), 44),
        (860, 448, 34, (232, 176, 94), 36),
    ]:
        c.glow(im, P(x, y)[0], P(x, y)[1], r, col, a)

    # NPC / labels
    player = c.crop_cell(c.assets["player"], 0, 0, 48, 48)
    player = player.crop(player.getbbox())
    c.paste(im, player, P(720, 184)[0], P(720, 184)[1], scale=0.72, tint=(228, 206, 164), anchor="bottom")
    c.add_text(im, P(480, 18), "白鹿镇", size=14, color=(240, 228, 200), outline=(30, 24, 16), anchor="mm")
    for label, x, y, sz in [
        ("旅馆", 187, 62, 9),
        ("教会", 455, 62, 9),
        ("冒险者公会", 720, 62, 9),
        ("商店", 205, 330, 9),
        ("铁匠铺", 740, 330, 9),
        ("公会接待员 米拉", 720, 200, 8),
        ("↑ 失誓修道院", 560, 36, 8),
        ("↓ 白桦林地", 430, 500, 8),
        ("赤烬海岸 →", 838, 286, 8),
        ("白鹿镇码头", 860, 420, 8),
    ]:
        c.add_text(im, P(x, y), label, size=sz, color=(238, 224, 194), outline=(30, 24, 16), anchor="mm")
    return im


def crop_view(im, cx, cy, shake=0.0):
    left = int(MX + cx - 240)
    top = int(MY + cy - 135)
    view = im.crop((left, top, left + 480, top + 270)).convert("RGBA")
    player = c.crop_cell(c.assets["player"], 0, 0, 48, 48)
    player = player.crop(player.getbbox())
    c.shadow(view, 242, 141, 5, 2, 60)
    c.paste(view, player, 240, 141, scale=0.75, tint=(208, 218, 228), anchor="bottom")
    return view.resize((1920, 1080), Image.NEAREST)


def save_maps():
    r = route_world()
    r.crop((MX, MY, MX + 960, MY + 540)).resize((1920, 1080), Image.NEAREST).convert("RGB").save(os.path.join(OUT, "110_concept_overview.png"))
    for name, (cx, cy) in {"west": (76, 300), "bridge": (478, 285), "deer": (300, 240), "east": (850, 300)}.items():
        crop_view(r, cx, cy).convert("RGB").save(os.path.join(OUT, f"110_concept_{name}.png"))
    t = town_world()
    t.crop((MX, MY, MX + 960, MY + 540)).resize((1920, 1080), Image.NEAREST).convert("RGB").save(os.path.join(OUT, "white_deer_concept_overview.png"))
    for name, (cx, cy) in {"west": (86, 300), "plaza": (470, 300), "guild": (720, 220), "dock": (860, 455)}.items():
        crop_view(t, cx, cy).convert("RGB").save(os.path.join(OUT, f"white_deer_concept_{name}.png"))
    print("110 / White Deer concept art saved")


# ---------------------------------------------------------------- boards
BG = (30, 32, 28)
PANEL = (38, 39, 33)
CREAM = (232, 226, 208)
MUTED = (158, 156, 138)
GOLD = (214, 174, 104)
COLD = (142, 174, 194)
RED = (196, 104, 82)


def board(overview, out_name, title, subtitle, markers, items, palette, light_lines, rule_lines, marker_pts):
    art = Image.open(os.path.join(OUT, overview)).convert("RGB")
    W, H = 1920, 1440
    canvas = Image.new("RGB", (W, H), BG)
    canvas.paste(art, (0, 0))
    d = ImageDraw.Draw(canvas, "RGBA")
    for n, x, y in marker_pts:
        d.ellipse([x - 18, y - 18, x + 18, y + 18], fill=(26, 25, 20, 232), outline=GOLD + (255,), width=2)
        text(d, (x, y - 1), str(n), size=19, color=CREAM, bold=True, anchor="mm")
    d.rectangle([0, 1080, W, H], fill=PANEL + (255,))
    d.rectangle([0, 1080, W, 1083], fill=GOLD + (255,))
    text(d, (48, 1104), title, size=40, color=CREAM, bold=True)
    text(d, (330, 1120), subtitle, size=21, color=GOLD)
    for i, line in enumerate(rule_lines):
        text(d, (48, 1162 + i * 24), line, size=15, color=MUTED)
    for i, (t, note) in enumerate(items):
        col = 0 if i < 4 else 1
        row = i if i < 4 else i - 4
        x = 700 + col * 540
        y = 1104 + row * 55
        text(d, (x, y), f"{i + 1:02d}", size=17, color=GOLD, bold=True)
        text(d, (x + 34, y - 1), t, size=17, color=CREAM)
        text(d, (x + 34, y + 20), note, size=12, color=MUTED)
    text(d, (48, 1280), "色板", size=13, color=GOLD)
    for i, (name, color) in enumerate(palette):
        x = 48 + i * 110
        d.rectangle([x, 1302, x + 20, 1322], fill=color + (255,), outline=(18, 17, 14, 255))
        text(d, (x, 1326), name, size=11, color=MUTED)
    text(d, (48, 1362), light_lines[0], size=12, color=MUTED)
    text(d, (48, 1384), light_lines[1], size=12, color=MUTED)
    text(d, (1180, 1360), "实现原则", size=13, color=GOLD)
    text(d, (1180, 1382), rule_lines[-1] if rule_lines else "", size=11, color=MUTED)
    canvas.save(os.path.join(OUT, out_name))
    print("board saved", out_name)


def make_boards():
    board(
        "110_concept_overview.png", "110_concept_board.png",
        "110 · 灰鹿古道", "阴天 · 河桥 · 灰鹿石",
        None,
        [
            ("西侧村口", "灰杉村方向 / 里程碑"),
            ("灰鹿石", "古道地标 + 供物"),
            ("石桥", "跨河 / 水面反光"),
            ("古道歇脚处", "棚架 / 火盆 / 灯笼"),
            ("白鹿镇门", "浅色石墙 / 远处屋顶"),
            ("河岸", "芦苇 / 石滩 / 雾"),
            ("树线", "灰杉 + 白桦，不压路"),
        ],
        [("暮草", (112, 126, 88)), ("土路", (151, 124, 96)), ("水", (63, 101, 103)), ("石", (137, 134, 120)), ("木", (76, 54, 38)), ("雾", (191, 198, 190)), ("灯火", (240, 172, 86))],
        ["水面/河桥是次焦点；古道歇脚处是唯一暖光。", "雾/落叶/水汽 ≤120 粒子；不加静态碰撞。"],
        ["只换视觉层；x<=24 回灰杉村、x>=936 去白鹿镇；河流不可通过，桥是唯一过河点。", "河流新增 2 段静态碰撞；其余不加。"],
        [(1, 150, 600), (2, 570, 500), (3, 950, 570), (4, 1290, 420), (5, 1800, 600), (6, 930, 800), (7, 400, 260)],
    )
    board(
        "white_deer_concept_overview.png", "white_deer_concept_board.png",
        "白鹿镇", "白鹿地区的冒险者枢纽",
        None,
        [
            ("西侧镇门", "110 灰鹿古道方向"),
            ("旅馆", "暖窗 / 木牌 / 花箱"),
            ("教会", "尖塔 / 白鹿纹样"),
            ("冒险者公会", "双门 / 白鹿旗 / 米拉"),
            ("中央广场", "白鹿泉 + 铺石环"),
            ("商店", "条纹雨棚 / 货箱"),
            ("铁匠铺", "烟囱 / 暖炉 / 灰烬"),
            ("白鹿镇码头", "木栈桥 / 小船 / 水湾"),
        ],
        [("草", (125, 138, 95)), ("铺石", (154, 146, 128)), ("灰泥", (216, 205, 184)), ("木", (74, 54, 40)), ("屋顶", (76, 69, 64)), ("水", (65, 103, 106)), ("白", (234, 226, 205)), ("金", (214, 174, 104))],
        ["暖窗/灯笼/铁匠炉 6 个局部点光 + Mood 2 个；广场泉为冷光。", "烟/水花/落叶 ≤160 粒子；四向出口和码头都保持可读。"],
        ["保留 9 个 StaticBody2D（4 边界 + 5 栋建筑）、米拉、码头、四向出口；不加静态碰撞。", "只换视觉层；公会/教会/旅馆/商店/铁匠铺的交互坐标不动。"],
        [(1, 120, 600), (2, 375, 200), (3, 830, 200), (4, 1440, 210), (5, 940, 600), (6, 410, 760), (7, 1480, 760), (8, 1720, 910)],
    )


def compare(name, title, pairs):
    W, H = 900, 506
    fit = lambda im: im.resize((W, H), Image.LANCZOS)
    canvas = Image.new("RGB", (1920, 1270), BG)
    d = ImageDraw.Draw(canvas, "RGBA")
    text(d, (40, 22), title, size=36, color=CREAM, bold=True)
    text(d, (1180, 38), "480×270 相机 · 4× 输出 · 原出口/碰撞保留", size=17, color=MUTED)
    text(d, (40, 82), "现状 / BEFORE", size=19, color=RED, bold=True)
    text(d, (980, 82), "概念 / AFTER", size=19, color=COLD, bold=True)
    for row, (label, bp, ap) in enumerate(pairs):
        y = 116 + row * 540
        canvas.paste(fit(Image.open(os.path.join(CAP, bp)).convert("RGB")), (40, y))
        canvas.paste(fit(Image.open(os.path.join(OUT, ap)).convert("RGB")), (980, y))
        d.rectangle([40, y, 40 + W, y + H], outline=(70, 66, 54), width=2)
        d.rectangle([980, y, 980 + W, y + H], outline=GOLD, width=2)
        d.rectangle([40, y, 190, y + 24], fill=(25, 24, 19, 210))
        text(d, (48, y + 3), label, size=14, color=CREAM)
    text(d, (40, 1188), "现状：纯色草地/土路、重复树、亮青水、砖墙房；概念：古道/河桥/石鹿/歇脚处，白鹿镇灰泥/石板/白鹿泉/公会。", size=16, color=MUTED)
    text(d, (40, 1218), "两张地图都不改通关、碰撞、任务、存档；先确认概念，再改实机。", size=16, color=CREAM)
    canvas.save(os.path.join(CAP, name))
    print("compare saved", name)


def make_compares():
    compare("110_before_after.png", "110 · 灰鹿古道 · 实机现状与概念", [
        ("西侧村口", "110_west_before.png", "110_concept_west.png"),
        ("河桥", "110_bridge_before.png", "110_concept_bridge.png"),
    ])
    compare("white_deer_before_after.png", "白鹿镇 · 实机现状与概念", [
        ("西侧镇门 / 旅馆", "town_west_before.png", "white_deer_concept_west.png"),
        ("中央广场", "town_plaza_before.png", "white_deer_concept_plaza.png"),
    ])


if __name__ == "__main__":
    save_maps()
    make_boards()
    make_compares()
