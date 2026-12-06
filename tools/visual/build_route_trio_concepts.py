"""Concept art for 120 White Birch Trail, 130 Oath Way and 140 Ash Relay."""

from __future__ import annotations

import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_110_town_concepts as q

ROOT = q.ROOT
OUT = os.path.join(ROOT, "docs", "visual", "concept")
CAP = os.path.join(ROOT, "docs", "visual", "captures")
os.makedirs(OUT, exist_ok=True)
c = q.c
c.MX, c.MY = 320, 270
c.CW, c.CH = 1600, 1080
MX, MY, CW, CH = c.MX, c.MY, c.CW, c.CH
P = c.P

FONT = "C:/Windows/Fonts/msyh.ttc"
FONT_B = "C:/Windows/Fonts/msyhbd.ttc"
CREAM = (232, 226, 208)
MUTED = (158, 156, 138)
GOLD = (214, 174, 104)
COLD = (142, 174, 194)
RED = (196, 104, 82)
BG = (30, 32, 28)
PANEL = (38, 39, 33)
BIRCH_FIRS = [(78, 94, 82), (90, 107, 91), (104, 120, 100), (118, 132, 108)]
OATH_FIRS = [(48, 58, 55), (58, 68, 62), (69, 80, 70), (82, 92, 78)]
ASH_FIRS = [(48, 45, 42), (59, 53, 46), (70, 62, 52), (82, 72, 58)]


def F(size, bold=False):
    return ImageFont.truetype(FONT_B if bold else FONT, size)


def text(d, xy, s, size=18, color=CREAM, bold=False, anchor="la"):
    d.text(xy, s, font=F(size, bold), fill=color, anchor=anchor)


def grade(im, kind):
    rgb = im.convert("RGB")
    r, g, b = rgb.split()
    if kind == "birch":
        r = r.point(lambda v: min(255, int(v * 0.92)))
        g = g.point(lambda v: min(255, int(v * 0.96)))
        b = b.point(lambda v: min(255, int(v * 0.99)))
        sat, con, bri, overlay, vig = 0.67, 1.03, 0.98, (18, 34, 42, 12), 0.24
    elif kind == "oath":
        r = r.point(lambda v: min(255, int(v * 0.83)))
        g = g.point(lambda v: min(255, int(v * 0.88)))
        b = b.point(lambda v: min(255, int(v * 0.95)))
        sat, con, bri, overlay, vig = 0.52, 1.07, 0.91, (16, 25, 40, 24), 0.40
    else:
        r = r.point(lambda v: min(255, int(v * 1.02)))
        g = g.point(lambda v: min(255, int(v * 0.91)))
        b = b.point(lambda v: min(255, int(v * 0.80)))
        sat, con, bri, overlay, vig = 0.62, 1.08, 0.89, (42, 25, 16, 20), 0.38
    rgb = ImageEnhance.Color(Image.merge("RGB", (r, g, b))).enhance(sat)
    rgb = ImageEnhance.Contrast(rgb).enhance(con)
    rgb = ImageEnhance.Brightness(rgb).enhance(bri)
    rgba = Image.alpha_composite(rgb.convert("RGBA"), Image.new("RGBA", im.size, overlay))
    v = Image.new("L", im.size, 0)
    ImageDraw.Draw(v).ellipse([-CW * 0.12, -CH * 0.16, CW * 1.12, CH * 1.16], fill=255)
    v = v.filter(ImageFilter.GaussianBlur(80))
    dark = Image.new("RGBA", im.size, (12, 14, 18, 255))
    dark.putalpha(v.point(lambda p: int((255 - p) * vig)))
    rgba = Image.alpha_composite(rgba, dark)
    noise = Image.effect_noise(im.size, 8).convert("L").point(lambda p: int((p - 128) * 0.45 + 128))
    grain = Image.merge("RGB", (noise, noise, noise))
    return Image.blend(rgba.convert("RGB"), grain, 0.022).convert("RGBA")


def base(seed, grass, path_pts, path_w, palette, mode):
    random.seed(seed)
    im = Image.new("RGBA", (CW, CH), grass + (255,))
    c.build_ground(im)
    mask = c.path_mask(im.size, path_pts, path_w)
    q.paint_dirt(im, mask, seed)
    old = c.FIRS
    c.FIRS = palette
    rnd = random.Random(seed + 1)
    for x in range(-40, 1020, 40 if mode == "birch" else 34):
        by = rnd.randint(2, 68)
        if mode == "birch":
            c.birch(im, rnd.choice(["birch_a", "birch_c", "birch_d", "birch_e"]), x + rnd.randint(-8, 8), by + rnd.randint(-18, 18), rnd.choice([0.8, 0.95, 1.0]))
            if rnd.random() < 0.16:
                c.fir(im, x, by, rnd.randint(40, 58), rnd.randint(24, 34))
        else:
            c.fir(im, x, by, rnd.randint(44, 70), rnd.randint(26, 42))
            if rnd.random() < 0.14:
                c.birch(im, "birch_e" if mode == "ash" else "birch_a", x + 10, by, 0.8)
    for x in range(-40, 1020, 36):
        by = rnd.randint(470, 555)
        if mode == "birch":
            c.birch(im, rnd.choice(["birch_a", "birch_c", "birch_e"]), x, by, 0.9)
        else:
            c.fir(im, x, by, rnd.randint(46, 70), rnd.randint(26, 42))
    for y in range(70, 500, 46):
        c.fir(im, rnd.randint(-30, 16), y, rnd.randint(40, 58), rnd.randint(24, 36))
        c.fir(im, rnd.randint(946, 1010), y, rnd.randint(40, 58), rnd.randint(24, 36))
    c.FIRS = old
    return im, mask


def water(im, x, width):
    d = ImageDraw.Draw(im, "RGBA")
    left, right = P(x - width // 2, 0)[0], P(x + width // 2, 0)[0]
    d.rectangle([left - 12, 0, right + 12, CH], fill=(119, 123, 103, 255))
    d.rectangle([left, 0, right, CH], fill=(70, 106, 108, 255))
    for y in range(0, CH, 9):
        d.line([(left + 8, y), (right - 8, y + 3)], fill=(135, 165, 158, 70), width=1)
    for y in range(20, CH - 10, 28):
        for xx in (left - 8, right + 8):
            d.ellipse([xx - 4, y - 2, xx + 4, y + 3], fill=(138, 134, 115, 255))


def bridge(im, x, y, w=110, h=64):
    d = ImageDraw.Draw(im, "RGBA")
    x0, x1 = P(x - w // 2, 0)[0], P(x + w // 2, 0)[0]
    y0, y1 = P(0, y - h // 2)[1], P(0, y + h // 2)[1]
    c.shadow(im, (x0 + x1) // 2, y1, w // 2, 8, 58)
    d.rectangle([x0, y0 + 8, x1, y1 - 4], fill=(103, 92, 73, 255))
    d.rectangle([x0 + 3, y0 + 5, x1 - 3, y1 - 8], fill=(150, 137, 111, 255))
    for yy in range(y0 + 10, y1 - 6, 9):
        d.line([(x0 + 4, yy), (x1 - 4, yy)], fill=(116, 105, 86, 255), width=1)
    for xx in range(x0 + 8, x1 - 4, 16):
        d.line([(xx, y0 + 6), (xx, y1 - 8)], fill=(126, 114, 92, 255), width=1)
    for yy in (y0, y1 - 10):
        d.rectangle([x0, yy, x1, yy + 4], fill=(180, 164, 134, 255))


def shrine(im, x, y):
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, px, py + 2, 30, 6, 50)
    d.rectangle([px - 18, py - 5, px + 18, py + 4], fill=(139, 134, 118, 255))
    d.rectangle([px - 13, py - 44, px - 10, py - 4], fill=(82, 68, 50, 255))
    d.rectangle([px + 10, py - 44, px + 13, py - 4], fill=(82, 68, 50, 255))
    d.rectangle([px - 17, py - 49, px + 17, py - 43], fill=(187, 180, 160, 255))
    d.rectangle([px - 11, py - 33, px + 11, py - 12], fill=(108, 101, 88, 255))
    d.ellipse([px - 6, py - 28, px + 6, py - 17], fill=(225, 218, 198, 255))
    d.line([(px, py - 27), (px, py - 18)], fill=(151, 117, 76, 255), width=1)
    d.rectangle([px - 1, py - 10, px + 1, py - 4], fill=(224, 184, 104, 255))


def sign(im, x, y, label, size=8, with_text=True):
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle([px - 2, py - 34, px + 2, py], fill=(74, 56, 40, 255))
    d.rectangle([px - 30, py - 46, px + 30, py - 33], fill=(86, 67, 47, 255), outline=(40, 30, 22, 255), width=1)
    if with_text:
        c.add_text(im, (px, py - 40), label, size=size, color=(228, 214, 182), outline=(28, 23, 17), anchor="mm")


def grave(im, x, y, s=1.0):
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, px, py + 1, 9 * s, 3 * s, 45)
    d.rounded_rectangle([px - 8 * s, py - 25 * s, px + 8 * s, py], radius=4, fill=(112, 112, 103, 255))
    d.rounded_rectangle([px - 6 * s, py - 23 * s, px + 6 * s, py - 2], radius=3, fill=(132, 132, 120, 255))
    d.line([(px, py - 21 * s), (px, py - 5 * s)], fill=(86, 88, 82, 255), width=1)
    d.line([(px - 5 * s, py - 13 * s), (px + 5 * s, py - 13 * s)], fill=(86, 88, 82, 255), width=1)


def broken_oath(im, x, y):
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, px, py + 2, 20, 5, 50)
    d.polygon([(px - 18, py), (px - 15, py - 34), (px - 4, py - 48), (px + 5, py - 38), (px + 7, py - 55), (px + 18, py - 36), (px + 16, py)], fill=(103, 103, 95, 255))
    d.line([(px - 8, py - 28), (px - 6, py - 12)], fill=(72, 74, 70, 255), width=2)
    d.line([(px + 4, py - 30), (px + 2, py - 10)], fill=(72, 74, 70, 255), width=2)


def bell_ruin(im, x, y):
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, px, py + 2, 46, 7, 55)
    for ox in (-38, 33):
        d.rectangle([px + ox, py - 64, px + ox + 6, py], fill=(112, 108, 98, 255))
    d.rectangle([px - 45, py - 69, px + 45, py - 60], fill=(91, 88, 80, 255))
    d.polygon([(px - 49, py - 69), (px, py - 86), (px + 49, py - 69)], fill=(58, 56, 52, 255))
    d.ellipse([px - 12, py - 56, px + 12, py - 40], fill=(73, 67, 57, 255), outline=(147, 130, 92, 255), width=1)
    d.line([(px, py - 40), (px, py - 28)], fill=(184, 150, 86, 255), width=2)
    d.ellipse([px - 4, py - 30, px + 4, py - 23], fill=(246, 178, 88, 255))


def abbey(im, x, y):
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    # broken outer wall + squat tower
    d.rectangle([px - 58, py - 88, px + 58, py], fill=(69, 68, 66, 255))
    for i in range(6):
        d.rectangle([px - 58 + i * 20, py - 96, px - 46 + i * 20, py - 88], fill=(61, 60, 58, 255))
    d.rectangle([px - 44, py - 116, px - 22, py - 88], fill=(77, 74, 69, 255))
    d.polygon([(px - 49, py - 116), (px - 33, py - 138), (px - 17, py - 116)], fill=(52, 51, 50, 255))
    d.line([(px - 33, py - 151), (px - 33, py - 139)], fill=(190, 154, 88, 255), width=2)
    d.line([(px - 39, py - 145), (px - 27, py - 145)], fill=(190, 154, 88, 255), width=2)
    # arched windows / door
    for wx in (-44, -16, 12, 38):
        d.rounded_rectangle([px + wx, py - 72, px + wx + 14, py - 48], radius=7, fill=(101, 108, 104, 255))
        d.line([(px + wx + 7, py - 72), (px + wx + 7, py - 48)], fill=(67, 70, 68, 255), width=1)
    d.rounded_rectangle([px - 16, py - 42, px + 16, py], radius=8, fill=(48, 42, 35, 255))
    d.line([(px - 52, py - 20), (px - 40, py - 8), (px - 34, py - 20)], fill=(50, 50, 49, 255), width=2)
    # rubble at the base
    for rx, ry in [(-68, 2), (-56, 4), (52, 3), (64, 5)]:
        d.ellipse([px + rx - 5, py + ry - 3, px + rx + 5, py + ry + 3], fill=(91, 88, 80, 255))


def crow(im, x, y):
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    d.line([(px - 5, py), (px, py - 4), (px + 5, py)], fill=(34, 34, 33, 255), width=2)
    d.line([(px - 1, py - 3), (px + 3, py - 7)], fill=(38, 38, 36, 255), width=1)


def ash_waystation(im, x, y):
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, px, py + 2, 48, 7, 58)
    for ox in (-38, 31):
        d.rectangle([px + ox, py - 55, px + ox + 5, py], fill=(58, 45, 35, 255))
    d.polygon([(px - 48, py - 58), (px, py - 78), (px + 48, py - 58)], fill=(57, 46, 38, 255))
    d.rectangle([px - 40, py - 20, px + 30, py - 12], fill=(96, 74, 52, 255))
    d.ellipse([px + 34, py - 13, px + 48, py - 5], fill=(50, 43, 37, 255))
    d.polygon([(px + 37, py - 12), (px + 41, py - 29), (px + 46, py - 12)], fill=(232, 128, 52, 255))
    d.polygon([(px + 40, py - 12), (px + 42, py - 24), (px + 44, py - 12)], fill=(255, 205, 105, 255))


def charred_cart(im, x, y):
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    c.shadow(im, px, py, 28, 5, 48)
    d.rectangle([px - 24, py - 18, px + 22, py - 8], fill=(64, 48, 38, 255))
    d.rectangle([px - 20, py - 16, px + 18, py - 11], fill=(88, 64, 46, 255))
    for wx in (px - 15, px + 14):
        d.ellipse([wx - 6, py - 3, wx + 6, py + 8], fill=(49, 39, 33, 255))


def lava(im, x, y, w=70):
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    pts = [(px - w / 2, py), (px - w / 4, py - 4), (px, py + 2), (px + w / 4, py - 5), (px + w / 2, py + 1)]
    d.line(pts, fill=(132, 62, 34, 255), width=5)
    d.line(pts, fill=(235, 104, 38, 230), width=2)
    d.line([(px - 10, py + 1), (px, py - 1), (px + 10, py + 2)], fill=(255, 190, 80, 210), width=1)


def route120(show_labels=True):
    im = base(120, (112, 134, 94), [P(470, 560), P(470, 430), P(395, 360), P(280, 325), P(205, 300), P(290, 250), P(470, 210), P(470, -20)], 58, BIRCH_FIRS, "birch")[0]
    water(im, 205, 50)
    bridge(im, 205, 300)
    for x, y in [(410, 440), (350, 390), (245, 350), (250, 260), (390, 230), (470, 360), (540, 300), (620, 350)]:
        c.paste(im, c.assets["fern"], P(x, y)[0], P(x, y)[1], anchor="center", tint=(189, 200, 170))
    shrine(im, 330, 180)
    sign(im, 470, 500, "↓ 白鹿镇", with_text=show_labels)
    sign(im, 470, 128, "↑ 白桦林地", with_text=show_labels)
    sign(im, 470, 400, "120", 7, with_text=show_labels)
    im = grade(im, "birch")
    for x, y, r, a in [(205, 300, 40, 40), (330, 180, 28, 26)]:
        c.glow(im, P(x, y)[0], P(x, y)[1], r, (155, 198, 192), a)
    if show_labels:
        c.add_text(im, P(480, 42), "120 · 白桦径", size=14, color=(238, 230, 208), outline=(30, 30, 24), anchor="mm")
    return im


def route130(show_labels=True):
    im = base(130, (92, 102, 79), [P(-60, 290), P(160, 290), P(360, 292), P(560, 288), P(760, 290), P(1020, 290)], 64, OATH_FIRS, "oath")[0]
    for x, y, s in [(220, 205, 0.9), (258, 218, 0.8), (360, 390, 0.85), (398, 402, 0.75), (590, 200, 0.8), (626, 210, 0.9)]:
        grave(im, x, y, s)
    broken_oath(im, 300, 365)
    bell_ruin(im, 480, 185)
    abbey(im, 900, 290)
    sign(im, 55, 290, "← 白鹿镇", 7, with_text=show_labels)
    sign(im, 810, 230, "失誓修道院 →", 7, with_text=show_labels)
    for x, y in [(145, 145), (570, 120), (680, 210), (505, 320), (815, 200)]:
        crow(im, x, y)
    # cold lanterns
    for x, y in [(230, 260), (620, 330), (760, 340)]:
        px, py = P(x, y)
        d = ImageDraw.Draw(im, "RGBA")
        d.rectangle([px - 1, py - 30, px + 1, py], fill=(78, 63, 45, 255))
        d.rectangle([px - 6, py - 34, px + 6, py - 25], fill=(193, 158, 94, 255))
    im = grade(im, "oath")
    c.glow(im, P(480, 174)[0], P(480, 174)[1], 55, (240, 162, 78), 56)
    c.glow(im, P(55, 250)[0], P(55, 250)[1], 25, (228, 168, 88), 30)
    c.glow(im, P(900, 290)[0], P(900, 290)[1], 40, (146, 170, 188), 24)
    if show_labels:
        c.add_text(im, P(480, 42), "130 · 失誓朝圣路", size=14, color=(232, 226, 210), outline=(30, 28, 25), anchor="mm")
    return im


def route140(show_labels=True):
    im = base(140, (112, 109, 78), [P(470, -60), P(470, 180), P(500, 290), P(470, 400), P(470, 600)], 64, ASH_FIRS, "ash")[0]
    for x, y in [(300, 360), (690, 430), (250, 200), (760, 220)]:
        lava(im, x, y)
    ash_waystation(im, 610, 265)
    charred_cart(im, 320, 370)
    sign(im, 470, 112, "↑ 白鹿镇", 7, with_text=show_labels)
    sign(im, 470, 490, "赤烬海岸 ↓", 7, with_text=show_labels)
    sign(im, 470, 420, "140", 7, with_text=show_labels)
    d = ImageDraw.Draw(im, "RGBA")
    for x, y in [(220, 120), (740, 150), (360, 300), (700, 360)]:
        c.paste(im, c.assets["deco"], P(x, y)[0], P(x, y)[1], anchor="center", tint=(108, 92, 62))
    for x, y, scl in [(300, 205, 1.1), (700, 345, 0.9), (255, 425, 0.8), (735, 185, 0.7)]:
        px, py = P(x, y)
        d.polygon([(px - 12*scl, py), (px - 9*scl, py - 26*scl), (px - 1*scl, py - 35*scl), (px + 10*scl, py - 27*scl), (px + 13*scl, py)], fill=(64, 58, 52, 255))
        d.line([(px - 6*scl, py - 10*scl), (px - 2*scl, py - 28*scl)], fill=(89, 80, 68, 255), width=1)
    im = grade(im, "ash")
    for x, y, r, col, a in [(610, 255, 44, (240, 140, 58), 48), (300, 360, 40, (220, 90, 36), 34), (470, 520, 90, (210, 74, 34), 40)]:
        c.glow(im, P(x, y)[0], P(x, y)[1], r, col, a)
    if show_labels:
        c.add_text(im, P(480, 42), "140 · 赤烬驿道", size=14, color=(232, 216, 186), outline=(30, 24, 18), anchor="mm")
    return im


def crop_view(im, cx, cy):
    left = int(MX + cx - 240)
    top = int(MY + cy - 135)
    view = im.crop((left, top, left + 480, top + 270)).convert("RGBA")
    player = c.crop_cell(c.assets["player"], 0, 0, 48, 48)
    player = player.crop(player.getbbox())
    c.shadow(view, 242, 141, 5, 2, 60)
    c.paste(view, player, 240, 141, scale=0.75, tint=(208, 218, 228), anchor="bottom")
    return view.resize((1920, 1080), Image.NEAREST)


def save_art():
    r = route120()
    r.crop((MX, MY, MX + 960, MY + 540)).resize((1920, 1080), Image.NEAREST).convert("RGB").save(os.path.join(OUT, "120_concept_overview.png"))
    for n, (x, y) in {"south": (470, 470), "bridge": (205, 300), "north": (470, 100)}.items():
        crop_view(r, x, y).convert("RGB").save(os.path.join(OUT, "120_concept_" + n + ".png"))
    r = route130()
    r.crop((MX, MY, MX + 960, MY + 540)).resize((1920, 1080), Image.NEAREST).convert("RGB").save(os.path.join(OUT, "130_concept_overview.png"))
    for n, (x, y) in {"west": (76, 290), "mid": (480, 290), "east": (884, 290)}.items():
        crop_view(r, x, y).convert("RGB").save(os.path.join(OUT, "130_concept_" + n + ".png"))
    r = route140()
    r.crop((MX, MY, MX + 960, MY + 540)).resize((1920, 1080), Image.NEAREST).convert("RGB").save(os.path.join(OUT, "140_concept_overview.png"))
    for n, (x, y) in {"north": (470, 76), "mid": (470, 300), "south": (470, 464)}.items():
        crop_view(r, x, y).convert("RGB").save(os.path.join(OUT, "140_concept_" + n + ".png"))
    print("route trio concept art saved")


def board(overview, out, title, subtitle, items, palette, light_lines, rule_lines, marker_pts):
    art = Image.open(os.path.join(OUT, overview)).convert("RGB")
    canvas = Image.new("RGB", (1920, 1440), BG)
    canvas.paste(art, (0, 0))
    d = ImageDraw.Draw(canvas, "RGBA")
    for n, x, y in marker_pts:
        d.ellipse([x - 18, y - 18, x + 18, y + 18], fill=(26, 25, 20, 232), outline=GOLD + (255,), width=2)
        text(d, (x, y - 1), str(n), 19, CREAM, True, "mm")
    d.rectangle([0, 1080, 1920, 1440], fill=PANEL + (255,))
    d.rectangle([0, 1080, 1920, 1083], fill=GOLD + (255,))
    text(d, (48, 1104), title, 40, CREAM, True)
    text(d, (330, 1120), subtitle, 21, GOLD)
    for i, line in enumerate(rule_lines):
        text(d, (48, 1162 + i * 24), line, 15, MUTED)
    for i, (t, note) in enumerate(items):
        col = 0 if i < 4 else 1
        row = i if i < 4 else i - 4
        x = 700 + col * 540
        y = 1104 + row * 55
        text(d, (x, y), f"{i + 1:02d}", 17, GOLD, True)
        text(d, (x + 34, y - 1), t, 17, CREAM)
        text(d, (x + 34, y + 20), note, 12, MUTED)
    text(d, (48, 1280), "色板", 13, GOLD)
    for i, (name, color) in enumerate(palette):
        x = 48 + i * 110
        d.rectangle([x, 1302, x + 20, 1322], fill=color + (255,), outline=(18, 17, 14, 255))
        text(d, (x, 1326), name, 11, MUTED)
    text(d, (48, 1362), light_lines[0], 12, MUTED)
    text(d, (48, 1384), light_lines[1], 12, MUTED)
    text(d, (1180, 1360), "实现原则", 13, GOLD)
    text(d, (1180, 1382), rule_lines[-1] if rule_lines else "", 11, MUTED)
    canvas.save(os.path.join(OUT, out))
    print("board", out)


def compare(out, title, pairs, note):
    W, H = 900, 506
    fit = lambda im: im.resize((W, H), Image.LANCZOS)
    canvas = Image.new("RGB", (1920, 1270), BG)
    d = ImageDraw.Draw(canvas, "RGBA")
    text(d, (40, 22), title, 36, CREAM, True)
    text(d, (1170, 38), "480×270 相机 · 4× 输出 · 出口/碰撞保留", 17, MUTED)
    text(d, (40, 82), "现状 / BEFORE", 19, RED, True)
    text(d, (980, 82), "概念 / AFTER", 19, COLD, True)
    for row, (label, bp, ap) in enumerate(pairs):
        y = 116 + row * 540
        canvas.paste(fit(Image.open(os.path.join(CAP, bp)).convert("RGB")), (40, y))
        canvas.paste(fit(Image.open(os.path.join(OUT, ap)).convert("RGB")), (980, y))
        d.rectangle([40, y, 940, y + H], outline=(70, 66, 54), width=2)
        d.rectangle([980, y, 1880, y + H], outline=GOLD, width=2)
        d.rectangle([40, y, 190, y + 24], fill=(25, 24, 19, 210))
        text(d, (48, y + 3), label, 14, CREAM)
    text(d, (40, 1188), note, 16, MUTED)
    text(d, (40, 1218), "只做视觉层；出口、碰撞、任务、存档未改。", 16, CREAM)
    canvas.save(os.path.join(CAP, out))
    print("compare", out)


def make_boards():
    board("120_concept_overview.png", "120_concept_board.png", "120 · 白桦径", "冷白 · 河桥 · 白桦",
          [("南侧入口", "白鹿镇方向 / 白桦门"), ("S 形林径", "把河桥变成必经画面"), ("河桥", "白桦溪 / 低石栏"), ("白桦祠", "苔石小龛 / 烛火"), ("北侧出口", "白桦林地远景"), ("白桦林线", "冷白树冠 + 落叶")],
          [("草", (112, 134, 94)), ("土", (154, 126, 98)), ("水", (70, 106, 108)), ("石", (144, 140, 124)), ("木", (82, 68, 50)), ("白桦", (226, 218, 198)), ("暖烛", (224, 184, 104))],
          ["只有白桦祠烛火是暖点；河桥是次焦点。", "雾/落叶/水汽 ≤120 粒子；桥/路坐标不变。"],
          ["保留 4 边界碰撞；x/y 出口与出生点不动；不加新碰撞。", "只换视觉层。"],
          [(1, 940, 1000), (2, 760, 700), (3, 410, 600), (4, 660, 360), (5, 940, 180), (6, 500, 260)])
    board("130_concept_overview.png", "130_concept_board.png", "130 · 失誓朝圣路", "冷灰 · 墓道 · 钟楼废墟",
          [("西侧镇门", "白鹿镇方向"), ("墓碑群", "朝圣者墓 / 断裂石"), ("失誓碑", "裂开的誓约石"), ("钟楼废墟", "残钟 / 烛火"), ("修道院剪影", "东端终点"), ("雾与乌鸦", "冷灰 + 低对比")],
          [("草", (92, 102, 79)), ("土", (136, 119, 95)), ("石", (112, 112, 103)), ("暗木", (78, 63, 45)), ("雾", (178, 188, 196)), ("烛火", (240, 162, 78)), ("夜蓝", (48, 62, 80))],
          ["钟楼残钟的一盏烛火是唯一暖光；东端修道院剪影做低对比预告。", "雾/烛尘/乌鸦 ≤120 粒子；不加静态碰撞。"],
          ["保留 4 边界碰撞；西/东出口、出生点不动。", "只换视觉层。"],
          [(1, 110, 580), (2, 470, 430), (3, 600, 730), (4, 960, 370), (5, 1800, 580), (6, 950, 200)])
    board("140_concept_overview.png", "140_concept_board.png", "140 · 赤烬驿道", "灰烬 · 玄武岩 · 驿棚",
          [("北侧驿门", "白鹿镇方向"), ("灰烬坡", "火山灰/枯草"), ("驿棚", "石棚 / 火盆 / 水囊"), ("熔岩裂隙", "暗红自发光"), ("烧毁货车", "驿道残骸"), ("海岸红光", "南端低对比预告")],
          [("灰草", (112, 109, 78)), ("灰土", (146, 118, 91)), ("玄武岩", (65, 59, 53)), ("焦木", (58, 45, 35)), ("灰烬", (151, 143, 124)), ("熔岩", (232, 112, 46)), ("余烬", (240, 158, 72))],
          ["南端海岸红光用自发光/雾；驿棚火盆是局部暖点。", "灰烬/火星/烟 ≤140 粒子；不加静态碰撞。"],
          ["保留 4 边界碰撞；北/南出口、出生点不动。", "只换视觉层。"],
          [(1, 940, 110), (2, 500, 300), (3, 1220, 530), (4, 1380, 720), (5, 640, 720), (6, 940, 1000)])
    compare("120_before_after.png", "120 · 白桦径 · 现状与概念", [("南侧入口", "120_south_before.png", "120_concept_south.png"), ("河桥", "120_bridge_before.png", "120_concept_bridge.png")], "现状：纯绿草地、断桥、亮青水、重复树；概念：冷白桦林、S 形路、河桥、白桦祠。")
    compare("130_before_after.png", "130 · 失誓朝圣路 · 现状与概念", [("西侧镇门", "130_west_before.png", "130_concept_west.png"), ("中段墓道", "130_mid_before.png", "130_concept_mid.png")], "现状：纯绿、土路、墓碑贴图；概念：冷灰墓道、失誓碑、钟楼废墟、修道院剪影。")
    compare("140_before_after.png", "140 · 赤烬驿道 · 现状与概念", [("北侧驿门", "140_north_before.png", "140_concept_north.png"), ("中段驿道", "140_mid_before.png", "140_concept_mid.png")], "现状：绿草地、土路、山石贴图；概念：灰烬坡、玄武岩、驿棚、熔岩裂隙、海岸红光。")


if __name__ == "__main__":
    save_art()
    make_boards()
