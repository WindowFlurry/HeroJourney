"""Concept art for 101 Sacred Path and the Sacred Valley.

Design mockups only. 1x pixel art at the game's native scale, with painted
margins so the 480x270 camera never sees the void. No game scenes are edited.
"""

from __future__ import annotations

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps

import build_grayfir_concept as c

ROOT = c.ROOT
OUT = os.path.join(ROOT, "docs", "visual", "concept")
os.makedirs(OUT, exist_ok=True)

# Playfield is 960x540; keep a wide painted margin for camera crops.
c.MX, c.MY = 320, 230
c.CW, c.CH = c.WORLD_W + 640, c.WORLD_H + 460
MX, MY, CW, CH = c.MX, c.MY, c.CW, c.CH
P = c.P

# ---------------------------------------------------------------- assets
def load(name):
    return c.load(name)

mountain = load("graphics/tilesets/mountain.png")
basalt = load("graphics/coast/basalt_column.png")
pillar = load("graphics/monastery/pillar.png")
altar = load("graphics/monastery/altar.png")
brazier = load("graphics/coast/brazier.png")
candle = load("graphics/monastery/candle.png")
pond = load("scenes/lookdev/assets/pond_water.png")
water_sheet = load("scenes/visual/assets/water_sheet.png")
fog_cloud = load("scenes/visual/assets/fog_cloud.png")

# ---------------------------------------------------------------- palette
ROCK_DARK = (38, 44, 52)
ROCK = (55, 63, 72)
ROCK_LIGHT = (79, 88, 98)
ROCK_WARM = (70, 72, 74)
MOSS = (48, 66, 54)
PINE = [(32, 46, 44), (42, 58, 52), (52, 70, 60), (64, 82, 70)]
VALLEY_PINE = [(28, 42, 44), (38, 54, 52), (48, 66, 60), (60, 78, 70)]
PATH_101 = ((98, 97, 92), (74, 75, 74), (123, 120, 112))
PATH_VALLEY = ((124, 126, 128), (92, 97, 103), (154, 154, 150))
WATER_DARK = (22, 48, 58)
WATER = (36, 70, 78)
WATER_LIGHT = (92, 144, 148)
GOLD = (232, 190, 104)
GOLD_LIGHT = (255, 232, 166)
CYAN = (132, 206, 214)
CREAM = (228, 222, 204)
LEAF = (152, 104, 56)


def cold_tint(im, gains, sat, contrast, brightness, overlay=(28, 45, 66, 22), vignette=0.32, grain=0.016):
    rgb = im.convert("RGB")
    r, g, b = rgb.split()
    r = r.point(lambda v: min(255, int(v * gains[0])))
    g = g.point(lambda v: min(255, int(v * gains[1])))
    b = b.point(lambda v: min(255, int(v * gains[2])))
    rgb = Image.merge("RGB", (r, g, b))
    rgb = ImageEnhance.Color(rgb).enhance(sat)
    rgb = ImageEnhance.Contrast(rgb).enhance(contrast)
    rgb = ImageEnhance.Brightness(rgb).enhance(brightness)
    rgba = rgb.convert("RGBA")
    rgba = Image.alpha_composite(rgba, Image.new("RGBA", im.size, overlay))
    vig = Image.new("L", im.size, 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse([-CW * 0.16, -CH * 0.2, CW * 1.16, CH * 1.2], fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(70))
    dark = Image.new("RGBA", im.size, (12, 16, 22, 255))
    dark.putalpha(vig.point(lambda v: int((255 - v) * vignette)))
    rgba = Image.alpha_composite(rgba, dark)
    noise = Image.effect_noise(im.size, 9).convert("L").point(lambda v: int((v - 128) * grain * 5 + 128))
    grain_img = Image.merge("RGB", (noise, noise, noise))
    rgba = Image.blend(rgba.convert("RGB"), grain_img, 0.03).convert("RGBA")
    return rgba


def paste_alpha(im, spr, x, y, sprite_scale, tint, alpha, anchor="bottom"):
    spr = spr.resize((max(1, int(spr.width * sprite_scale)), max(1, int(spr.height * sprite_scale))), Image.NEAREST)
    if tint is not None:
        base = spr
        t = Image.new("RGBA", spr.size, tint)
        rgb = ImageChops.multiply(base.convert("RGB"), t.convert("RGB")).convert("RGBA")
        rgb.putalpha(base.getchannel("A"))
        spr = rgb
    if alpha < 1.0:
        spr.putalpha(spr.getchannel("A").point(lambda v: int(v * alpha)))
    canvas = im
    px, py = int(x), int(y)
    if anchor == "bottom":
        px -= spr.width // 2
        py -= spr.height
    canvas.alpha_composite(spr, (px, py))


def path_mask(pts, width):
    m = Image.new("L", (CW, CH), 0)
    d = ImageDraw.Draw(m)
    d.line([(int(x), int(y)) for x, y in pts], fill=255, width=width, joint="curve")
    for x, y in pts:
        r = width // 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    return m


def paint_path(im, mask, colors, seed, stones=True):
    base, dark, light = colors
    rnd = random.Random(seed)
    im.paste(Image.new("RGBA", im.size, base + (255,)), (0, 0), mask)
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for _ in range(1300):
        x, y = rnd.randint(0, CW - 1), rnd.randint(0, CH - 1)
        if mask.getpixel((x, y)) < 128:
            continue
        col = rnd.choice([dark, light, (base[0] + 8, base[1] + 8, base[2] + 8)])
        rr = 1 if rnd.random() < 0.85 else 2
        d.ellipse([x, y, x + rr, y + rr], fill=col + (rnd.randint(70, 150),))
    im.alpha_composite(lay)
    if stones:
        lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(lay)
        for _ in range(90):
            x, y = rnd.randint(0, CW - 1), rnd.randint(0, CH - 1)
            if mask.getpixel((x, y)) < 128:
                continue
            w, h = rnd.randint(3, 9), rnd.randint(2, 5)
            col = rnd.choice([(112, 112, 108), (92, 96, 98), (133, 131, 122)])
            d.rounded_rectangle([x, y, x + w, y + h], radius=1, fill=col + (210,))
            d.line([(x + 1, y + 1), (x + w - 1, y + 1)], fill=(160, 158, 148, 150))
    im.alpha_composite(lay)
    # moss / grass reclaiming edges
    edge = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ed = ImageDraw.Draw(edge)
    for _ in range(500):
        x, y = rnd.randint(0, CW - 1), rnd.randint(0, CH - 1)
        if mask.getpixel((x, y)) > 0:
            continue
        near = False
        for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2)):
            xx = min(max(x + dx, 0), CW - 1)
            yy = min(max(y + dy, 0), CH - 1)
            if mask.getpixel((xx, yy)) > 0:
                near = True
                break
        if near:
            ed.ellipse([x - 2, y - 1, x + 2, y + 1], fill=(52, 68, 54, rnd.randint(130, 210)))
    im.alpha_composite(edge)


def mountain_backdrop(im, x, y, scale, tint=(120, 145, 172), alpha=0.55):
    paste_alpha(im, mountain, x, y, scale, tint, alpha, "bottom")


def rock_mass(im, pts, seed, palette=(ROCK, ROCK_LIGHT, (96, 104, 114))):
    base, mid, light = palette
    dark = (max(0, base[0] - 18), max(0, base[1] - 18), max(0, base[2] - 16))
    mask = Image.new("L", (CW, CH), 0)
    md = ImageDraw.Draw(mask)
    md.polygon(pts, fill=255)
    layer = Image.new("RGBA", (CW, CH), base + (255,))
    d = ImageDraw.Draw(layer)
    rnd = random.Random(seed)
    ys = [p[1] for p in pts]
    xs = [p[0] for p in pts]
    y_min, y_max = min(ys), max(ys)
    x_min, x_max = min(xs), max(xs)
    # fine pixel grain
    for _ in range(1100):
        x = rnd.randint(x_min, x_max)
        y = rnd.randint(y_min, y_max)
        r = rnd.randint(1, 3)
        col = rnd.choice([dark, base, mid, light])
        d.rectangle([x, y, x + r, y + r], fill=col + (rnd.randint(35, 90),))
    # subtle rock grain only; no large light bars
    # cracks
    for _ in range(22):
        x = rnd.randint(x_min, x_max)
        y = rnd.randint(y_min, y_max)
        d.line([(x, y), (x + rnd.randint(-14, 14), y + rnd.randint(18, 54))], fill=(20, 25, 31, 180), width=1)
    im.paste(layer, (0, 0), mask)
    # moss on the upper rim
    d = ImageDraw.Draw(im, "RGBA")
    for i in range(0, len(pts), 2):
        x, y = pts[i]
        if rnd.random() < 0.7:
            d.ellipse([x - 4, y - 3, x + 4, y + 2], fill=(45, 62, 50, 220))
            d.point((x, y - 4), fill=(62, 82, 64, 220))


def cliff(im, side, y0, y1, inner0, inner1, seed, palette=None):
    palette = palette or (ROCK, ROCK_LIGHT, (96, 104, 114))
    rnd = random.Random(seed)
    edge_x = 0 if side == "left" else CW
    inner = []
    for i in range(13):
        t = i / 12
        x = inner0 + (inner1 - inner0) * t + rnd.randint(-18, 18)
        y = y0 + (y1 - y0) * t
        inner.append(P(x, y))
    pts = [(edge_x, P(0, y0 - 30)[1])] + inner + [(edge_x, P(0, y1 + 30)[1])]
    rock_mass(im, pts, seed, palette)


def north_shoulders(im):
    rock_mass(im, [P(0, 0), P(382, 0), P(400, 84), P(350, 140), P(300, 190), P(255, 220), P(0, 220)], 71)
    rock_mass(im, [P(960, 0), P(578, 0), P(560, 84), P(610, 140), P(660, 190), P(705, 220), P(960, 220)], 72)


def pines(im, spots, palette=PINE, scale=1.0, seed=1):
    old = c.FIRS
    c.FIRS = palette
    rnd = random.Random(seed)
    for (x, y) in spots:
        c.fir(im, P(x, y)[0], P(x, y)[1], rnd.randint(48, 78) * scale, rnd.randint(28, 46) * scale)
    c.FIRS = old


def dead_tree(im, x, y, h=44, seed=0):
    rnd = random.Random(seed)
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, P(x + 2, y)[0], P(x + 2, y)[1], 8, 3, 44)
    px, py = P(x, y)
    d.rectangle([px - 1, py - h, px + 1, py], fill=(64, 64, 62, 255))
    for i in range(4):
        bx = px + rnd.randint(-1, 1)
        by = py - rnd.randint(10, h - 6)
        dx = rnd.choice([-1, 1]) * rnd.randint(7, 18)
        d.line([(bx, by), (bx + dx, by - rnd.randint(3, 10))], fill=(58, 58, 58, 255), width=1)
        d.line([(bx + dx, by - rnd.randint(3, 10)), (bx + dx + rnd.randint(-5, 5), by - rnd.randint(8, 16))], fill=(58, 58, 58, 255), width=1)


def ground_decor(im, seed, count=260, path_mask_img=None, cold=True):
    rnd = random.Random(seed)
    for _ in range(count):
        x = rnd.randint(MX - 20, MX + 960 + 20)
        y = rnd.randint(MY - 20, MY + 540 + 20)
        if path_mask_img is not None and path_mask_img.getpixel((x, y)) > 30:
            continue
        roll = rnd.random()
        if roll < 0.45:
            cell = c.crop_cell(c.assets["deco"], rnd.randint(0, 3), 0, 16, 16)
            c.paste(im, cell, x, y, anchor="center", tint=(170, 182, 174))
        elif roll < 0.58:
            cell = c.crop_cell(c.assets["deco"], rnd.randint(0, 3), 1, 16, 16)
            c.paste(im, cell, x, y, anchor="center", tint=(150, 154, 150))
        elif roll < 0.78:
            c.paste(im, c.assets["fern"], x, y, anchor="center", tint=(150, 176, 160))
        elif roll < 0.9:
            c.paste(im, c.assets["flower"], x, y, anchor="center", tint=(188, 196, 206))
        else:
            c.paste(im, c.assets["fern"], x, y, anchor="center", tint=(150, 176, 160))


def stone_lantern(im, x, y, scale=1.0):
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, P(x + 2, y)[0], P(x + 2, y)[1], 8 * scale, 3, 48)
    px, py = P(x, y)
    s = scale
    d.rectangle([px - 3 * s, py - 4 * s, px + 3 * s, py], fill=(88, 91, 94, 255))
    d.rectangle([px - 2 * s, py - 16 * s, px + 2 * s, py - 4 * s], fill=(112, 115, 116, 255))
    d.rectangle([px - 6 * s, py - 22 * s, px + 6 * s, py - 16 * s], fill=(92, 95, 98, 255))
    d.rectangle([px - 4 * s, py - 19 * s, px + 4 * s, py - 17 * s], fill=(204, 174, 102, 255))
    d.polygon([(px - 8 * s, py - 22 * s), (px, py - 29 * s), (px + 8 * s, py - 22 * s)], fill=(74, 78, 82, 255))
    d.ellipse([px - 2 * s, py - 18 * s, px + 2 * s, py - 16 * s], fill=(255, 210, 120, 230))


def gate_101(im):
    x, y = 480, 448
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, P(x + 4, y + 2)[0], P(x + 4, y + 2)[1], 58, 9, 52)
    for ox in (-40, 34):
        px, py = P(x + ox, y)
        d.rectangle([px, py - 58, px + 12, py], fill=(72, 78, 84, 255))
        d.rectangle([px + 2, py - 56, px + 5, py - 2], fill=(98, 104, 108, 255))
        for ry in range(py - 52, py - 6, 9):
            d.line([(px, ry), (px + 12, ry)], fill=(52, 57, 62, 255))
        d.rectangle([px - 2, py - 4, px + 14, py], fill=(49, 55, 60, 255))
    # lintel + gabled roof
    d.rectangle([P(x - 48, y - 60)[0], P(x - 48, y - 60)[1], P(x + 48, y - 52)[0], P(x + 48, y - 52)[1]], fill=(58, 44, 34, 255))
    d.polygon([P(x - 56, y - 60), P(x, y - 76), P(x + 56, y - 60), P(x + 48, y - 54), P(x - 48, y - 54)], fill=(45, 36, 30, 255))
    d.line([P(x - 54, y - 60), P(x, y - 74), P(x + 54, y - 60)], fill=(86, 66, 48, 255), width=2)
    # weathered sign
    px, py = P(x, y - 55)
    d.rectangle([px - 33, py - 12, px + 33, py + 6], fill=(88, 66, 44, 255), outline=(40, 30, 22, 255), width=2)
    c.add_text(im, (px, py - 3), "101 · 神谕山径", size=9, color=(222, 204, 168), outline=(35, 27, 20), anchor="mm")
    # rope charms
    for ox in (-28, 28):
        px, py = P(x + ox, y - 52)
        d.line([(px, py), (px, py + 12)], fill=(174, 154, 116, 255))
        d.polygon([(px - 2, py + 12), (px + 2, py + 12), (px, py + 17)], fill=(198, 172, 114, 255))
    stone_lantern(im, x - 52, y - 2, 0.85)
    stone_lantern(im, x + 52, y - 2, 0.85)
    # steps
    for i in range(3):
        d.rectangle([P(x - 34 - i * 4, y + i * 3)[0], P(x - 34 - i * 4, y + i * 3)[1], P(x + 34 + i * 4, y + i * 3 + 2)[0], P(x + 34 + i * 4, y + i * 3 + 2)[1]], fill=(93, 94, 92, 255))


def stele_101(im):
    x, y = 558, 300
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, P(x + 2, y)[0], P(x + 2, y)[1], 18, 5, 52)
    px, py = P(x, y)
    d.rectangle([px - 14, py - 5, px + 14, py], fill=(86, 88, 88, 255))
    d.rectangle([px - 12, py - 9, px + 12, py - 4], fill=(104, 106, 104, 255))
    # slab
    d.polygon([(px - 10, py - 9), (px - 10, py - 48), (px - 4, py - 56), (px + 5, py - 56), (px + 10, py - 48), (px + 10, py - 9)], fill=(68, 76, 82, 255))
    d.polygon([(px - 7, py - 13), (px - 7, py - 46), (px - 2, py - 52), (px + 2, py - 52), (px + 6, py - 46), (px + 7, py - 13)], fill=(86, 94, 100, 255))
    c.add_text(im, (px, py - 38), "101", size=10, color=(190, 204, 210), outline=(29, 35, 40), anchor="mm")
    for i in range(3):
        d.line([(px - 4, py - 27 + i * 5), (px + 4, py - 27 + i * 5)], fill=(160, 176, 180, 255))
    # moss and offering
    d.ellipse([px - 9, py - 54, px - 2, py - 49], fill=(54, 76, 60, 230))
    d.ellipse([px - 3, py - 57, px + 4, py - 53], fill=(60, 82, 64, 220))
    stone_lantern(im, x - 38, y - 2, 0.75)
    d.ellipse([P(x - 14, y - 12)[0], P(x - 14, y - 12)[1], P(x - 8, y - 9)[0], P(x - 8, y - 9)[1]], fill=(122, 92, 58, 255))
    for i in range(3):
        d.point(P(x - 12 + i * 3, y - 13), fill=(196, 160, 94, 255))


def stream_101(im):
    # A cold mountain stream crossing the path; the bridge will sit over it.
    m = Image.new("L", (CW, CH), 0)
    d = ImageDraw.Draw(m)
    pts = [P(190, 228), P(310, 234), P(430, 226), P(540, 234), P(660, 228), P(790, 236)]
    d.line(pts, fill=255, width=30, joint="curve")
    for x, y in pts:
        d.ellipse([x - 15, y - 15, x + 15, y + 15], fill=255)
    im.paste(Image.new("RGBA", im.size, WATER_DARK + (255,)), (0, 0), m)
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(lay)
    rnd = random.Random(44)
    for _ in range(180):
        x, y = rnd.randint(180, 790), rnd.randint(205, 260)
        if m.getpixel(P(x, y)) < 120:
            continue
        ld.line([(P(x, y)[0], P(x, y)[1]), (P(x + rnd.randint(4, 14), y)[0], P(x + rnd.randint(4, 14), y)[1])], fill=rnd.choice([WATER, WATER_LIGHT]) + (160,), width=1)
    im.alpha_composite(lay)
    # wet rocks
    for x, y in [(230, 214), (330, 248), (620, 212), (720, 250), (760, 216)]:
        c.paste(im, c.crop_cell(c.assets["deco"], random.randint(0, 3), 1, 16, 16), P(x, y)[0], P(x, y)[1], anchor="center", tint=(130, 144, 150))


def bridge_101(im):
    x, y = 480, 230
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, P(x + 2, y + 14)[0], P(x + 2, y + 14)[1], 38, 7, 55)
    px, py = P(x, y)
    d.rectangle([px - 38, py - 6, px + 38, py + 18], fill=(84, 88, 92, 255))
    d.rectangle([px - 34, py - 2, px + 34, py + 12], fill=(112, 114, 112, 255))
    # arch shadow / water under the bridge
    d.ellipse([px - 30, py + 8, px + 30, py + 26], fill=(20, 40, 48, 255))
    for i in range(5):
        xx = px - 30 + i * 15
        d.line([(xx, py - 5), (xx, py + 4)], fill=(64, 68, 72, 255))
    # rails
    d.rectangle([px - 40, py - 10, px - 37, py + 4], fill=(58, 62, 66, 255))
    d.rectangle([px + 37, py - 10, px + 40, py + 4], fill=(58, 62, 66, 255))
    d.line([(px - 39, py - 8), (px + 38, py - 8)], fill=(66, 70, 74, 255), width=2)
    for i in range(3):
        d.ellipse([px - 20 + i * 18, py - 6, px - 14 + i * 18, py - 3], fill=MOSS + (190,))


def north_reveal(im):
    # A low threshold and a gap of cold light before the valley loads.
    x, y = 480, 104
    d = ImageDraw.Draw(im, "RGBA")
    for ox in (-44, 32):
        px, py = P(x + ox, y)
        d.rectangle([px, py - 26, px + 9, py], fill=(67, 75, 82, 255))
        d.rectangle([px + 2, py - 24, px + 4, py - 2], fill=(94, 102, 108, 255))
    d.rectangle([P(x - 48, y - 28)[0], P(x - 48, y - 28)[1], P(x + 42, y - 22)[0], P(x + 42, y - 22)[1]], fill=(54, 62, 68, 255))
    d.line([(P(x - 43, y - 27)[0], P(x - 43, y - 27)[1]), (P(x + 37, y - 27)[0], P(x + 37, y - 27)[1])], fill=(100, 108, 114, 255), width=1)
    # distant valley glow behind the gap
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(lay)
    ld.ellipse([P(x - 110, y - 72)[0], P(x - 110, y - 72)[1], P(x + 110, y + 36)[0], P(x + 110, y + 36)[1]], fill=(100, 138, 166, 40))
    ld.ellipse([P(x - 52, y - 46)[0], P(x - 52, y - 46)[1], P(x + 52, y + 16)[0], P(x + 52, y + 16)[1]], fill=(238, 206, 128, 30))
    lay = lay.filter(ImageFilter.GaussianBlur(18))
    im.alpha_composite(lay)


def draw_101():
    random.seed(101)
    im = Image.new("RGBA", (CW, CH), (80, 94, 78, 255))
    c.build_ground(im)
    pts = [
        P(480, 610), P(480, 520), P(468, 480), P(500, 440), P(482, 402),
        P(470, 360), P(492, 322), P(474, 286), P(466, 250), P(486, 214),
        P(470, 178), P(482, 142), P(478, 104), P(480, 58), P(480, 0),
    ]
    m = path_mask(pts, 44)
    ground_decor(im, 101, 460, m)
    mountain_backdrop(im, P(480, 190)[0], P(480, 190)[1], 1.05, (108, 132, 160), 0.42)
    mountain_backdrop(im, P(480, 150)[0], P(480, 150)[1], 0.72, (92, 116, 148), 0.62)
    north_shoulders(im)
    cliff(im, "left", -100, 640, 238, 270, 11)
    cliff(im, "right", -100, 640, 730, 700, 12)
    paint_path(im, m, PATH_101, 101, stones=True)
    stream_101(im)
    bridge_101(im)
    # pines and dead growth frame the path; keep the corridor clear
    spots = [
        (300, 120), (285, 200), (315, 280), (290, 360), (305, 440), (325, 510),
        (660, 110), (690, 190), (650, 270), (680, 350), (660, 430), (690, 500),
        (370, 100), (590, 100), (410, 160), (550, 160),
    ]
    pines(im, spots, PINE, 1.0, 31)
    for x, y in [(250, 260), (710, 320), (350, 470), (650, 480), (345, 80)]:
        dead_tree(im, x, y, 40, x + y)
    # structures
    gate_101(im)
    stele_101(im)
    north_reveal(im)
    # rocks / ferns along the stream and path
    for x, y in [(420, 320), (540, 380), (380, 260), (600, 260), (440, 170), (520, 150)]:
        cell = c.crop_cell(c.assets["deco"], random.randint(0, 3), 1, 16, 16)
        c.paste(im, cell, P(x, y)[0], P(x, y)[1], anchor="center", tint=(132, 146, 152))
    # cold grade
    im = cold_tint(im, (0.82, 0.88, 0.95), 0.48, 1.05, 0.92, (26, 44, 62, 34), 0.32, 0.014)
    # warm gate lanterns, cold stele, valley haze
    c.glow(im, *P(428, 418), 26, (255, 172, 82), 120)
    c.glow(im, *P(532, 418), 26, (255, 172, 82), 110)
    c.glow(im, *P(558, 260), 28, (154, 202, 214), 55)
    c.glow(im, *P(480, 96), 86, (186, 214, 230), 78)
    c.glow(im, *P(480, 112), 46, (236, 204, 128), 38)
    # drifting mist
    for x, y, sx, sy, a in [(430, 190, 1.35, 0.5, 0.14), (520, 120, 1.35, 0.5, 0.15), (460, 350, 1.0, 0.32, 0.08)]:
        fog = fog_cloud.resize((int(fog_cloud.width * sx), int(fog_cloud.height * sy)), Image.BILINEAR)
        fog.putalpha(fog.getchannel("A").point(lambda v: int(v * a)))
        im.alpha_composite(fog, (P(x, y)[0] - fog.width // 2, P(x, y)[1] - fog.height // 2))
    # leaf litter
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(lay)
    rnd = random.Random(77)
    for _ in range(90):
        x = rnd.randint(MX - 20, MX + 980)
        y = rnd.randint(MY - 20, MY + 560)
        if m.getpixel((x, y)) > 0 and rnd.random() < 0.5:
            continue
        ld.polygon([(x, y), (x + 3, y + 1), (x + 1, y + 3)], fill=rnd.choice([LEAF, (122, 84, 48), (176, 126, 68)]) + (rnd.randint(120, 220),))
    im.alpha_composite(lay)
    # labels; the gate sign already carries the path name
    c.add_text(im, P(480, 522), "↓ 灰杉村", size=9, color=(210, 218, 222), outline=(25, 32, 38), anchor="mm")
    c.add_text(im, P(480, 50), "↑ 神谕山谷", size=9, color=(218, 226, 228), outline=(25, 32, 38), anchor="mm")
    return im


def crop_view(world, cx, cy, mode):
    left = int(MX + cx - 240)
    top = int(MY + cy - 135)
    view = world.crop((left, top, left + 480, top + 270)).convert("RGBA")
    player = c.crop_cell(c.assets["player"], 0, 0, 48, 48)
    bb = player.getbbox()
    player = player.crop(bb)
    c.shadow(view, 242, 141, 5, 2, 60)
    tint = (218, 228, 236) if mode == "101" else (222, 228, 236)
    c.paste(view, player, 240, 141, scale=0.75, tint=tint, anchor="bottom")
    return view.resize((1920, 1080), Image.NEAREST)


def save_101():
    world = draw_101()
    play = world.crop((MX, MY, MX + 960, MY + 540))
    play.resize((1920, 1080), Image.NEAREST).convert("RGB").save(os.path.join(OUT, "sacred_path_overview.png"))
    for name, (cx, cy) in {"gate": (480, 415), "stele": (510, 310), "north": (480, 160)}.items():
        crop_view(world, cx, cy, "101").convert("RGB").save(os.path.join(OUT, f"sacred_path_{name}.png"))
    print("101 concept saved")


if __name__ == "__main__":
    save_101()
