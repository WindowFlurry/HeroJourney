"""Concept art for the Grayfir east gate defence map."""

from __future__ import annotations

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

import build_grayfir_concept as c

ROOT = c.ROOT
OUT = os.path.join(ROOT, "docs", "visual", "concept")
os.makedirs(OUT, exist_ok=True)

# Playfield is 800x371 in the real scene; paint margins for camera crops.
c.MX, c.MY = 320, 230
c.CW, c.CH = 1440, 831
MX, MY, CW, CH = c.MX, c.MY, c.CW, c.CH
P = c.P

GRASS = (112, 126, 80)
DIRT = (148, 120, 88)
DIRT_DARK = (122, 96, 70)
DIRT_LIGHT = (172, 143, 104)
TIMBER = (70, 48, 32)
TIMBER_LIGHT = (106, 76, 48)
STONE = (104, 108, 112)
STONE_DARK = (72, 76, 82)
COLD = (44, 58, 78)
TORCH = (255, 176, 84)
DRAGON = (196, 78, 52)
SMOKE = (190, 188, 180)
DUSK_PINE = [(40, 56, 58), (50, 68, 66), (62, 82, 76), (76, 96, 88)]


def dusk(im):
    rgb = im.convert("RGB")
    r, g, b = rgb.split()
    r = r.point(lambda v: min(255, int(v * 0.84)))
    g = g.point(lambda v: min(255, int(v * 0.88)))
    b = b.point(lambda v: min(255, int(v * 0.95)))
    rgb = Image.merge("RGB", (r, g, b))
    rgb = ImageEnhance.Color(rgb).enhance(0.62)
    rgb = ImageEnhance.Contrast(rgb).enhance(1.045)
    rgb = ImageEnhance.Brightness(rgb).enhance(0.93)
    rgba = rgb.convert("RGBA")
    rgba = Image.alpha_composite(rgba, Image.new("RGBA", im.size, (22, 34, 56, 26)))
    vig = Image.new("L", im.size, 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse([-CW * 0.12, -CH * 0.18, CW * 1.12, CH * 1.18], fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(65))
    dark = Image.new("RGBA", im.size, (14, 16, 24, 255))
    dark.putalpha(vig.point(lambda v: int((255 - v) * 0.28)))
    rgba = Image.alpha_composite(rgba, dark)
    noise = Image.effect_noise(im.size, 9).convert("L").point(lambda v: int((v - 128) * 0.5 + 128))
    grain = Image.merge("RGB", (noise, noise, noise))
    return Image.blend(rgba.convert("RGB"), grain, 0.03).convert("RGBA")


def paint_dirt(im, mask, colors, seed):
    base, dark, light = colors
    rnd = random.Random(seed)
    im.paste(Image.new("RGBA", im.size, base + (255,)), (0, 0), mask)
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for _ in range(1500):
        x, y = rnd.randint(0, im.width - 1), rnd.randint(0, im.height - 1)
        if mask.getpixel((x, y)) < 128:
            continue
        col = rnd.choice([dark, light, (base[0] + 8, base[1] + 8, base[2] + 8)])
        rr = 1 if rnd.random() < 0.85 else 2
        d.ellipse([x, y, x + rr, y + rr], fill=col + (rnd.randint(60, 140),))
    im.alpha_composite(lay)
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for _ in range(80):
        x, y = rnd.randint(0, im.width - 1), rnd.randint(0, im.height - 1)
        if mask.getpixel((x, y)) < 128:
            continue
        w, h = rnd.randint(3, 9), rnd.randint(2, 5)
        col = rnd.choice([(128, 124, 112), (108, 112, 112), (152, 144, 126)])
        d.rounded_rectangle([x, y, x + w, y + h], radius=1, fill=col + (200,))
    im.alpha_composite(lay)
    edge = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ed = ImageDraw.Draw(edge)
    for _ in range(500):
        x, y = rnd.randint(0, im.width - 1), rnd.randint(0, im.height - 1)
        if mask.getpixel((x, y)) > 0:
            continue
        near = False
        for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2)):
            xx = min(max(x + dx, 0), im.width - 1)
            yy = min(max(y + dy, 0), im.height - 1)
            if mask.getpixel((xx, yy)) > 0:
                near = True
                break
        if near:
            ed.ellipse([x - 2, y - 1, x + 2, y + 1], fill=(76, 94, 62, rnd.randint(100, 190)))
    im.alpha_composite(edge)


def path_mask(pts, width):
    m = Image.new("L", (CW, CH), 0)
    d = ImageDraw.Draw(m)
    d.line([(int(x), int(y)) for x, y in pts], fill=255, width=width, joint="curve")
    for x, y in pts:
        r = width // 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    return m


def ground():
    random.seed(404)
    im = Image.new("RGBA", (CW, CH), GRASS + (255,))
    c.build_ground(im)
    road = [P(0, 192), P(120, 187), P(280, 184), P(420, 186), P(560, 188), P(700, 186), P(800, 185)]
    m = path_mask(road, 64)
    arena = Image.new("L", (CW, CH), 0)
    ImageDraw.Draw(arena).ellipse([P(330, 72)[0], P(330, 72)[1], P(750, 298)[0], P(750, 298)[1]], fill=255)
    m = ImageChops.lighter(m, arena)
    paint_dirt(im, m, (DIRT, DIRT_DARK, DIRT_LIGHT), 404)
    # edge grass and scattered detail outside the packed arena
    rnd = random.Random(405)
    for _ in range(620):
        x = rnd.randint(MX - 20, MX + 820)
        y = rnd.randint(MY - 20, MY + 391)
        if m.getpixel((x, y)) > 30:
            continue
        cell = c.crop_cell(c.assets["deco"], rnd.randint(0, 3), 0 if rnd.random() < 0.7 else 1, 16, 16)
        c.paste(im, cell, x, y, anchor="center", tint=(146, 158, 128))
    for _ in range(90):
        x = rnd.randint(MX - 10, MX + 810)
        y = rnd.randint(MY - 10, MY + 381)
        if m.getpixel((x, y)) > 30:
            continue
        c.paste(im, c.assets["fern"], x, y, anchor="center", tint=(126, 150, 128))
    return im, m


def tree_band(im):
    old = c.FIRS
    c.FIRS = DUSK_PINE
    rnd = random.Random(406)
    for x in range(-20, 830, 34):
        by = rnd.randint(10, 55)
        if random.random() < 0.8:
            c.fir(im, x, by, rnd.randint(44, 68), rnd.randint(26, 42))
        if random.random() < 0.28:
            c.birch(im, "birch_a" if random.random() < 0.6 else "birch_e", x + 12, by, 0.85)
    for x in range(-20, 830, 32):
        by = rnd.randint(402, 442)
        c.fir(im, x, by, rnd.randint(46, 64), rnd.randint(28, 42))
        if random.random() < 0.3:
            c.birch(im, "birch_a" if random.random() < 0.6 else "birch_e", x + 10, by, 0.85)
    for y in range(40, 330, 34):
        bx = rnd.randint(-15, 22)
        c.fir(im, bx, y, rnd.randint(44, 64), rnd.randint(26, 40))
        bx = rnd.randint(790, 830)
        c.fir(im, bx, y, rnd.randint(44, 64), rnd.randint(26, 40))
    c.FIRS = old


def torch(im, x, y, s=1.0):
    px, py = P(x, y)
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle([px - 2, py - 24 * s, px + 2, py], fill=(64, 46, 32, 255))
    d.rectangle([px - 5, py - 30 * s, px + 5, py - 24 * s], fill=(90, 62, 40, 255))
    d.polygon([(px - 5, py - 30 * s), (px, py - 42 * s), (px + 5, py - 30 * s)], fill=(245, 158, 58, 235))
    d.polygon([(px - 2, py - 30 * s), (px, py - 38 * s), (px + 2, py - 30 * s)], fill=(255, 226, 140, 245))
    return (x, y - 36 * s)


def brazier(im, x, y):
    c.paste(im, c.assets["brazier"], P(x, y)[0], P(x, y)[1], anchor="bottom")
    return (x, y - 24)


def banner(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle([P(x, y)[0] - 1, P(x, y)[1] - 58, P(x, y)[0] + 1, P(x, y)[1]], fill=(74, 52, 36, 255))
    c.paste(im, c.assets["banner"], P(x, y - 56)[0], P(x, y - 56)[1], anchor="top", tint=(190, 192, 178))


def barricade(im, x1, x2, y):
    d = ImageDraw.Draw(im, "RGBA")
    yy = P(0, y)[1]
    d.rectangle([P(x1, y)[0], yy - 5, P(x2, y)[0], yy + 1], fill=(82, 58, 40, 255))
    d.rectangle([P(x1, y)[0], yy - 3, P(x2, y)[0], yy - 1], fill=(116, 86, 56, 255))
    n = max(2, int((x2 - x1) / 22))
    for i in range(n + 1):
        px = P(x1 + (x2 - x1) * i / n, y)[0]
        d.polygon([(px - 4, yy), (px + 4, yy), (px, yy - 15)], fill=(72, 50, 34, 255))
        d.line([(px, yy - 14), (px + 5, yy - 18)], fill=(146, 112, 74, 255))
    return yy


def cart(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    px, py = P(x, y)
    d.rectangle([px - 30, py - 20, px + 28, py - 8], fill=(104, 74, 48, 255))
    d.rectangle([px - 26, py - 17, px + 24, py - 11], fill=(136, 99, 62, 255))
    for wx in (px - 20, px + 20):
        d.ellipse([wx - 7, py - 4, wx + 7, py + 10], fill=(60, 44, 32, 255))
        d.ellipse([wx - 3, py, wx + 3, py + 6], fill=(112, 84, 56, 255))
    d.line([(px + 28, py - 15), (px + 46, py - 20)], fill=(82, 58, 40, 255), width=3)
    for i in range(3):
        cell = c.crop_cell(c.assets["pumpkin"], i, 0, 16, 32)
        c.paste(im, cell, px - 16 + i * 14, py - 20, scale=0.7, anchor="bottom")


def weapon_rack(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    px, py = P(x, y)
    d.rectangle([px - 18, py - 28, px - 15, py], fill=(78, 55, 38, 255))
    d.rectangle([px + 15, py - 28, px + 18, py], fill=(78, 55, 38, 255))
    d.rectangle([px - 18, py - 24, px + 18, py - 21], fill=(106, 76, 48, 255))
    for i in range(4):
        xx = px - 12 + i * 8
        d.line([(xx, py - 23), (xx, py - 40)], fill=(150, 146, 134, 255))
        d.polygon([(xx - 2, py - 40), (xx + 2, py - 40), (xx, py - 45)], fill=(188, 180, 162, 255))


def return_gate(im):
    x, y = 55, 185
    d = ImageDraw.Draw(im, "RGBA")
    for ox in (-22, 18):
        d.rectangle([P(x + ox, y - 38)[0], P(x + ox, y - 38)[1], P(x + ox + 6, y)[0], P(x + ox + 6, y)[1]], fill=(88, 62, 40, 255))
        d.rectangle([P(x + ox + 1, y - 36)[0], P(x + ox + 1, y - 36)[1], P(x + ox + 4, y - 2)[0], P(x + ox + 4, y - 2)[1]], fill=(116, 84, 54, 255))
    d.rectangle([P(x - 24, y - 44)[0], P(x - 24, y - 44)[1], P(x + 28, y - 38)[0], P(x + 28, y - 38)[1]], fill=(66, 46, 32, 255))
    d.polygon([(P(x - 28, y - 44)[0], P(x - 28, y - 44)[1]), (P(x + 2, y - 56)[0], P(x + 2, y - 56)[1]), (P(x + 32, y - 44)[0], P(x + 32, y - 44)[1])], fill=(54, 38, 28, 255))
    c.paste(im, c.assets["lantern"], P(x - 26, y - 2)[0], P(x - 26, y - 2)[1], anchor="bottom")
    c.paste(im, c.assets["lantern"], P(x + 28, y - 2)[0], P(x + 28, y - 2)[1], anchor="bottom")


def palisade(im, gate_open=False):
    d = ImageDraw.Draw(im, "RGBA")
    # wings of the palisade along the east boundary
    for y0, y1 in [(12, 136), (238, 362)]:
        for y in range(y0, y1, 12):
            px, py = P(735, y)
            d.rectangle([px - 8, py - 7, px + 8, py + 6], fill=(74, 54, 38, 255))
            d.rectangle([px - 7, py - 6, px - 2, py + 4], fill=(104, 78, 52, 255))
            d.polygon([(px - 8, py - 7), (px, py - 12), (px + 8, py - 7)], fill=(56, 40, 28, 255))
    # gatehouse posts and roof
    for py in (136, 232):
        d.rectangle([P(720, py)[0], P(720, py)[1], P(750, py + 8)[0], P(750, py + 8)[1]], fill=(58, 44, 32, 255))
    d.rectangle([P(708, 132)[0], P(708, 132)[1], P(762, 142)[0], P(762, 142)[1]], fill=(62, 48, 36, 255))
    d.polygon([(P(700, 132)[0], P(700, 132)[1]), (P(735, 112)[0], P(735, 112)[1]), (P(770, 132)[0], P(770, 132)[1])], fill=(48, 38, 30, 255))
    d.line([(P(702, 132)[0], P(702, 132)[1]), (P(735, 114)[0], P(735, 114)[1]), (P(768, 132)[0], P(768, 132)[1])], fill=(96, 76, 58, 255), width=2)
    # gateway sign
    d.rectangle([P(690, 124)[0], P(690, 124)[1], P(780, 136)[0], P(780, 136)[1]], fill=(86, 64, 44, 255), outline=(38, 28, 20, 255), width=2)
    # towers
    for ty in (84, 292):
        px, py = P(735, ty)
        d.rectangle([px - 20, py - 30, px + 20, py + 8], fill=(80, 58, 40, 255))
        d.rectangle([px - 18, py - 28, px - 10, py + 6], fill=(108, 80, 52, 255))
        for i in range(3):
            d.rectangle([px - 16 + i * 12, py - 26, px - 11 + i * 12, py - 16], fill=(40, 36, 32, 255))
        d.polygon([(px - 26, py - 30), (px, py - 44), (px + 26, py - 30)], fill=(48, 38, 30, 255))
        d.line([(px - 4, py - 44), (px - 4, py - 56)], fill=(80, 62, 46, 255), width=1)
        d.polygon([(px - 4, py - 56), (px + 12, py - 53), (px - 4, py - 49)], fill=(166, 76, 58, 255))
    # doors
    if gate_open:
        # Folded leaves sit almost flat against the jambs, leaving the road clear.
        for x0, x1 in ((722, 728), (748, 754)):
            d.rectangle([P(x0, 142)[0], P(x0, 142)[1], P(x1, 232)[0], P(x1, 232)[1]], fill=(96, 68, 44, 255))
            for yy in range(146, 230, 9):
                d.line([(P(x0 + 1, yy)[0], P(x0 + 1, yy)[1]), (P(x1 - 1, yy)[0], P(x1 - 1, yy)[1])], fill=(58, 42, 28, 255), width=1)
    else:
        d.rectangle([P(723, 142)[0], P(723, 142)[1], P(747, 232)[0], P(747, 232)[1]], fill=(98, 70, 46, 255))
        for yy in range(146, 230, 8):
            d.line([(P(724, yy)[0], P(724, yy)[1]), (P(746, yy)[0], P(746, yy)[1])], fill=(62, 44, 30, 255), width=1)
        d.rectangle([P(732, 142)[0], P(732, 142)[1], P(738, 232)[0], P(738, 232)[1]], fill=(48, 36, 26, 255))
        d.ellipse([P(742, 184)[0], P(742, 184)[1], P(746, 188)[0], P(746, 188)[1]], fill=(196, 160, 90, 255))


def glow_after(im, gate_open=False):
    # Warmed lanterns / torches
    for pos in [(340, 124), (340, 252), (680, 124), (680, 252), (705, 145), (765, 205), (28, 150), (84, 150)]:
        c.glow(im, *P(pos[0], pos[1] - 24), 20, (255, 160, 72), 85)
    # Dragon fire beyond the gate
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    d.ellipse([P(742, 70)[0], P(742, 70)[1], P(960, 310)[0], P(960, 310)[1]], fill=(210, 68, 42, 50))
    d.ellipse([P(762, 108)[0], P(762, 108)[1], P(920, 276)[0], P(920, 276)[1]], fill=(248, 128, 44, 38))
    lay = lay.filter(ImageFilter.GaussianBlur(18))
    im.alpha_composite(lay)
    c.glow(im, *P(748, 184), 96, (214, 84, 50), 58)
    # embers / smoke
    rnd = random.Random(407)
    for _ in range(36):
        x = rnd.randint(755, 900)
        y = rnd.randint(100, 270)
        ImageDraw.Draw(im, "RGBA").point(P(x, y), fill=(255, 166, 80, rnd.randint(100, 210)))
    smoke(im, 735, 120, 30, 8, 40)
    smoke(im, 680, 124, 16, 5, 28)
    smoke(im, 340, 124, 16, 5, 28)


def smoke(im, x, y, spread=24, n=7, alpha=40):
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for i in range(n):
        t = i / max(1, n - 1)
        sx = x + math.sin(i * 1.6) * spread * 0.35 + t * spread * 0.5
        sy = y - i * 6
        r = 5 + i * 2.6
        d.ellipse([P(sx - r, sy - r * 0.7)[0], P(sx - r, sy - r * 0.7)[1], P(sx + r, sy + r * 0.7)[0], P(sx + r, sy + r * 0.7)[1]], fill=SMOKE + (int(alpha * (1 - t * 0.4)),))
    lay = lay.filter(ImageFilter.GaussianBlur(2.2))
    im.alpha_composite(lay)


def world(gate_open=False):
    im, mask = ground()
    tree_band(im)
    return_gate(im)
    # barricades and props, keeping the centre / spawn points clear
    for x1, x2, y in [(352, 438, 102), (602, 690, 102), (352, 438, 276), (602, 690, 276)]:
        barricade(im, x1, x2, y)
    cart(im, 292, 292)
    weapon_rack(im, 664, 104)
    for p in [(682, 116), (682, 260), (660, 260), (660, 92)]:
        c.paste(im, c.assets["barrel"] if p[1] % 2 else c.assets["crate"], P(p[0], p[1])[0], P(p[0], p[1])[1], anchor="bottom")
    banner(im, 500, 112)
    banner(im, 620, 278)
    for pos in [(340, 124), (340, 252), (680, 124), (680, 252)]:
        torch(im, pos[0], pos[1], 1.0)
    torch(im, 705, 142, 0.85)
    torch(im, 765, 207, 0.85)
    brazier(im, 712, 232)
    palisade(im, gate_open)
    # gate labels / directions
    c.add_text(im, P(735, 316), "白鹿镇 →", size=8, color=(212, 198, 164), outline=(30, 24, 18), anchor="mm")
    im = dusk(im)
    glow_after(im, gate_open)
    c.add_text(im, P(735, 104), "灰杉村东门", size=11, color=(230, 212, 172), outline=(28, 22, 16), anchor="mm")
    c.add_text(im, P(55, 140), "← 灰杉村", size=8, color=(210, 198, 170), outline=(28, 22, 16), anchor="mm")
    return im


def crop_view(world_img, cx, cy):
    left = int(MX + cx - 240)
    top = int(MY + cy - 135)
    view = world_img.crop((left, top, left + 480, top + 270)).convert("RGBA")
    player = c.crop_cell(c.assets["player"], 0, 0, 48, 48)
    bb = player.getbbox()
    player = player.crop(bb)
    c.shadow(view, 242, 141, 5, 2, 60)
    c.paste(view, player, 240, 141, scale=0.75, tint=(208, 218, 228), anchor="bottom")
    return view.resize((1920, 1080), Image.NEAREST)


def save_art():
    w = world(False)
    play = w.crop((MX, MY, MX + 800, MY + 371))
    play.resize((1600, 742), Image.NEAREST).convert("RGB").save(os.path.join(OUT, "east_gate_concept_overview.png"))
    for name, (cx, cy) in {"west": (115, 185), "arena": (470, 185), "gate": (700, 185)}.items():
        crop_view(w, cx, cy).convert("RGB").save(os.path.join(OUT, f"east_gate_concept_{name}.png"))
    ow = world(True)
    crop_view(ow, 700, 185).convert("RGB").save(os.path.join(OUT, "east_gate_concept_gate_open.png"))
    print("east gate concept art saved")


if __name__ == "__main__":
    save_art()
