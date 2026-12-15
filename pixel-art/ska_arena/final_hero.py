#!/usr/bin/env python3
"""Ska arena — final cinematic hero (480x270, 4x export)."""
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).resolve().parent
G = ROOT / "graphics"
W, H = 480, 270

SKY = (8, 11, 16)
SKY2 = (26, 21, 23)
ABYSS = (12, 12, 15)
ASH = (34, 31, 30)
ASH_L = (58, 53, 49)
OBS = (17, 23, 29)
OBS_L = (28, 37, 44)
OBS_H = (44, 57, 66)
CRACK = (66, 82, 92)
LAVA = (218, 73, 25)
LAVA_L = (255, 163, 65)
EMBER = (255, 214, 146)
TIDE = (71, 23, 19)
TIDE_L = (145, 51, 33)
BONE = (201, 187, 152)
BONE_D = (104, 95, 78)
BONE_D2 = (64, 59, 50)
BONE_L = (232, 219, 184)
GOLD = (225, 170, 91)
LIGHT = (255, 239, 188)
PLAYER_SHEET = G / "characters/player_animations.png"
SKA_SHEET = G / "enemies/coast/ska_sheet.png"
GLOW = G / "fx/glow_white.png"
COAST = G / "coast"


def font(size, bold=False):
    path = "C:/Windows/Fonts/msyhbd.ttc" if bold else "C:/Windows/Fonts/msyh.ttc"
    try:
        return ImageFont.truetype(path, size)
    except Exception:
        return ImageFont.load_default()


def scaled(path, s, filt=Image.NEAREST):
    im = Image.open(path).convert("RGBA")
    return im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), filt)


def tint(im, color, alpha=255):
    out = Image.new("RGBA", im.size, color + (0,))
    out.putalpha(im.getchannel("A").point(lambda v: int(v * alpha / 255)))
    return out


def add_glow(im, x, y, s, color, alpha, filt=Image.BILINEAR):
    g = scaled(GLOW, s, filt)
    im.alpha_composite(tint(g, color, alpha), (int(x - g.width / 2), int(y - g.height / 2)))


def outline(im, color, thickness=1, alpha=255):
    a = im.getchannel("A").point(lambda v: 255 if v > 0 else 0)
    grown = a.filter(ImageFilter.MaxFilter(thickness * 2 + 1))
    ring = ImageChops.subtract(grown, a)
    out = Image.new("RGBA", im.size, color + (0,))
    out.putalpha(ring.point(lambda v: int(v * alpha / 255)))
    base = Image.new("RGBA", im.size, (0, 0, 0, 0))
    base.alpha_composite(out)
    base.alpha_composite(im)
    return base


def actor_frame(sheet, col, row, cw, ch):
    im = Image.open(sheet).convert("RGBA")
    f = im.crop((col * cw, row * ch, (col + 1) * cw, (row + 1) * ch))
    bbox = f.getbbox()
    return f.crop(bbox) if bbox else f


def qcurve(p0, p1, p2, steps=36):
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t ** 2 * p2[0],
             (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t ** 2 * p2[1])
            for t in [i / (steps - 1) for i in range(steps)]]


def rib(d, p0, p1, p2, width=8, joints=4, color=BONE_D, lit=BONE):
    pts = qcurve(p0, p1, p2)
    d.line([(x + 3, y + 3) for x, y in pts], fill=BONE_D2 + (255,), width=width + 6, joint="curve")
    d.line(pts, fill=color + (255,), width=width, joint="curve")
    d.line([(x - 2, y - 2) for x, y in pts], fill=lit + (210,), width=max(1, width // 4), joint="curve")
    for i in range(1, joints):
        x, y = pts[int(i * (len(pts) - 1) / joints)]
        r = max(2, width // 2)
        d.ellipse((x - r, y - r, x + r, y + r), fill=color + (255,), outline=BONE_D2 + (255,))


def rune_glyph(d, x, y, color=GOLD):
    d.rectangle((x - 2, y - 1, x + 2, y + 1), fill=color + (255,))
    d.rectangle((x - 1, y - 3, x + 1, y + 3), fill=color + (255,))
    d.point((x, y), fill=LIGHT + (255,))


def pillar(im, x, y, s=1.1, tint_color=(60, 59, 55), alpha=250):
    p = tint(scaled(COAST / "basalt_column.png", s), tint_color, alpha)
    im.alpha_composite(p, (int(x - p.width / 2), int(y - p.height / 2)))


def brazier(im, d, x, y, scale=1.3):
    add_glow(im, x, y, 1.7, (255, 132, 44), 34)
    # pedestal
    d.rectangle((x - 9, y + 2, x + 9, y + 15), fill=(42, 38, 33, 255))
    d.rectangle((x - 11, y, x + 11, y + 4), fill=(64, 58, 49, 255))
    d.rectangle((x - 8, y + 8, x + 8, y + 11), fill=(28, 25, 21, 255))
    b = scaled(COAST / "brazier.png", scale)
    im.alpha_composite(b, (int(x - b.width / 2), int(y - b.height + 6)))
    d.ellipse((x - 5, y - 15, x + 5, y - 5), fill=LAVA_L + (255,))
    d.ellipse((x - 2, y - 13, x + 2, y - 8), fill=EMBER + (255,))


def chain(im, x, y0, y1, color=(88, 80, 66)):
    d = ImageDraw.Draw(im)
    y = y0
    i = 0
    while y < y1:
        if i % 2 == 0:
            d.ellipse((x - 2, y, x + 2, y + 5), outline=color + (255,))
        else:
            d.line((x, y, x, y + 5), fill=color + (255,), width=1)
        y += 5
        i += 1


def banner(im, d, x, y, w=18, h=34):
    d.rectangle((x, y, x + w, y + h), fill=(92, 27, 22, 255))
    d.rectangle((x + 2, y + 2, x + w - 2, y + h - 6), fill=(132, 39, 28, 255))
    d.polygon([(x, y + h), (x + w // 2, y + h - 8), (x + w, y + h)], fill=(92, 27, 22, 255))
    d.line((x + 1, y + 1, x + w - 1, y + 1), fill=GOLD + (255,))
    d.line((x + w // 2, y + 4, x + w // 2, y + h - 10), fill=GOLD + (160,), width=1)


def draw_hero():
    im = Image.new("RGBA", (W, H), SKY + (255,))
    d = ImageDraw.Draw(im)
    rng = random.Random(19)
    for y in range(H):
        t = y / H
        c = tuple(int(SKY[i] * (1 - t) + SKY2[i] * t) for i in range(3))
        d.line((0, y, W, y), fill=c + (255,))
    for _ in range(140):
        d.point((rng.randrange(W), rng.randrange(H)),
                fill=(ASH_L if rng.random() < 0.5 else (86, 74, 62)) + (255,))

    # distant lava chasm
    add_glow(im, 30, 255, 5.0, (160, 50, 18), 28)
    add_glow(im, 450, 255, 5.0, (160, 50, 18), 28)
    add_glow(im, 240, 290, 6.0, (188, 64, 22), 20)
    for x, y, w in [(0, 248, 92), (388, 250, 92), (150, 264, 180)]:
        d.rectangle((x, y, x + w, y + 3), fill=LAVA + (255,))
        d.rectangle((x + 7, y + 1, x + w - 7, y + 2), fill=LAVA_L + (255,))

    # far rib arches (dark silhouettes, no skull)
    rib(d, (24, 272), (-30, 120), (128, 20), 11, 5, (58, 58, 56), (96, 92, 80))
    rib(d, (456, 272), (510, 120), (352, 20), 11, 5, (58, 58, 56), (96, 92, 80))
    rib(d, (32, 260), (-14, 150), (120, 44), 7, 4, (72, 70, 64), (116, 110, 94))
    rib(d, (448, 260), (494, 150), (360, 44), 7, 4, (72, 70, 64), (116, 110, 94))
    # upper ribs stay low behind the HUD, not across the playfield
    rib(d, (118, 20), (240, -20), (362, 20), 7, 4, (70, 68, 62), (112, 106, 90))

    cx, cy = 240, 150
    # tide ring
    d.ellipse((cx - 178, cy - 174, cx + 178, cy + 174), fill=TIDE + (255,))
    for i in range(110):
        a = math.tau * i / 110.0
        r = 168 + rng.randint(-5, 6)
        x = cx + math.cos(a) * r
        y = cy + math.sin(a) * r * 0.97
        d.rectangle((int(x), int(y), int(x) + 1, int(y)), fill=TIDE_L + (255,))
    # basalt rim + obsidian floor
    d.ellipse((cx - 160, cy - 156, cx + 160, cy + 156), fill=(30, 30, 29, 255))
    d.ellipse((cx - 153, cy - 149, cx + 153, cy + 149), fill=(50, 48, 43, 255))
    d.ellipse((cx - 146, cy - 142, cx + 146, cy + 142), fill=OBS + (255,))
    # concentric obsidian tiles + radial joints
    for i in range(6):
        r = 36 + i * 19
        d.arc((cx - r, cy - int(r * 0.97), cx + r, cy + int(r * 0.97)), 0, 360,
              fill=OBS_L + (255,), width=1)
    for i in range(14):
        a = math.tau * i / 14.0
        d.line((cx + math.cos(a) * 34, cy + math.sin(a) * 33,
                cx + math.cos(a) * 142, cy + math.sin(a) * 138), fill=OBS_H + (255,), width=1)
    for _ in range(60):
        a = rng.random() * math.tau
        r = rng.randint(40, 138)
        x = cx + math.cos(a) * r
        y = cy + math.sin(a) * r * 0.97
        ln = rng.randint(4, 13)
        a2 = a + rng.uniform(-0.5, 0.5)
        d.line((x, y, x + math.cos(a2) * ln, y + math.sin(a2) * ln), fill=CRACK + (255,), width=1)
    # bone safe ring + rune ticks
    for k in range(3):
        d.arc((cx - 140 + k * 2, cy - 136 + k * 2, cx + 140 - k * 2, cy + 136 - k * 2),
              0, 360, fill=(BONE if k == 0 else BONE_D) + (255,), width=1)
    for i in range(12):
        a = math.tau * i / 12.0
        rune_glyph(d, int(cx + math.cos(a) * 140), int(cy + math.sin(a) * 136))
    # central ritual circle
    add_glow(im, cx, cy, 2.4, (220, 92, 30), 38)
    for r in (58, 48):
        d.arc((cx - r, cy - r, cx + r, cy + r), 0, 360, fill=GOLD + (255,), width=1)
    for i in range(8):
        a = math.tau * i / 8.0 + math.pi / 8.0
        rune_glyph(d, int(cx + math.cos(a) * 53), int(cy + math.sin(a) * 53), LIGHT)
    # lava fissures near the rim
    for a in [0.35, 1.05, 1.8, 2.6, 3.4, 4.2, 5.0, 5.75]:
        x = cx + math.cos(a) * 140
        y = cy + math.sin(a) * 136
        for k in range(3):
            aa = a + rng.uniform(-0.16, 0.16)
            ln = rng.randint(8, 20)
            x2, y2 = x + math.cos(aa) * ln, y + math.sin(aa) * ln
            d.line((x, y, x2, y2), fill=LAVA + (255,), width=2)
            d.line((x, y, x2, y2), fill=LAVA_L + (255,), width=1)
            x, y = x2, y2

    # west bridge / stairs / gate
    d.polygon([(0, 210), (88, 194), (126, 206), (54, 230), (0, 234)], fill=(33, 30, 27, 255))
    for k in range(5):
        y = 208 + k * 6
        d.line((0, y, 92 + k * 7, y - 12 + k * 2), fill=(52, 47, 40, 255), width=2)
    d.line((0, 210, 88, 194), fill=BONE_D + (255,), width=2)
    d.line((88, 194, 126, 206), fill=BONE_D + (255,), width=2)
    for x, y in [(16, 214), (52, 205)]:
        d.rectangle((x - 2, y - 12, x + 2, y), fill=(28, 24, 20, 255))
        d.rectangle((x - 4, y - 18, x + 4, y - 12), fill=LAVA_L + (255,))
        add_glow(im, x, y - 12, 0.9, (255, 132, 44), 36)

    # basalt pillars around the rim
    for x, y, s in [(80, 86, 1.2), (400, 86, 1.2), (72, 218, 1.05), (408, 218, 1.05),
                    (140, 52, 0.9), (340, 52, 0.9)]:
        pillar(im, x, y, s)
    # tattered banners on two pillars
    banner(im, d, 70, 94, 16, 30)
    banner(im, d, 394, 94, 16, 30)

    # braziers at the safe cardinal points
    brazier(im, d, 108, 116)
    brazier(im, d, 372, 116)
    brazier(im, d, 108, 190)
    brazier(im, d, 372, 190)
    # small ritual candles around the ring
    for i in range(8):
        a = math.tau * i / 8.0
        x, y = cx + math.cos(a) * 120, cy + math.sin(a) * 117
        d.rectangle((int(x), int(y), int(x) + 1, int(y) + 3), fill=BONE_D2 + (255,))
        d.rectangle((int(x), int(y) - 1, int(x) + 1, int(y)), fill=GOLD + (255,))

    # hanging chains and censers from the top arch
    for x, y0, y1 in [(150, 20, 82), (330, 20, 80), (98, 30, 70)]:
        chain(im, x, y0, y1)
        d.ellipse((x - 5, y1, x + 5, y1 + 10), fill=(46, 40, 32, 255), outline=GOLD + (170,))
        add_glow(im, x, y1 + 5, 0.8, (255, 126, 44), 40)

    # small bone debris only; no floating skeletons in the playfield
    for pos, s in [((160, 250), 0.55), ((326, 250), 0.5), ((188, 52), 0.45), ((296, 52), 0.45)]:
        p = tint(scaled(COAST / "bone_pile.png", s), (86, 80, 67), 210)
        im.alpha_composite(p, (int(pos[0] - p.width / 2), int(pos[1] - p.height / 2)))
    # lava vents at the diagonals
    for pos in [(176, 46), (306, 46), (170, 246), (312, 246)]:
        add_glow(im, pos[0], pos[1], 1.3, (255, 106, 34), 26)
        v = scaled(COAST / "lava_vent.png", 1.1)
        im.alpha_composite(v, (int(pos[0] - v.width / 2), int(pos[1] - v.height / 2)))
    # tide pylons: meaningful Phase 2 markers at the four diagonals
    for dx, dy in [(-124, -118), (124, -118), (-124, 118), (124, 118)]:
        x, y = cx + dx, cy + dy
        d.rectangle((x - 3, y - 18, x + 3, y + 3), fill=(58, 52, 43, 255))
        d.rectangle((x - 5, y - 21, x + 5, y - 17), fill=BONE_D + (255,))
        d.rectangle((x - 2, y - 25, x + 2, y - 21), fill=TIDE_L + (255,))
        add_glow(im, x, y - 23, 0.65, (220, 70, 34), 32)
    # ash tufts on the rim
    for _ in range(18):
        a = rng.random() * math.tau
        x, y = cx + math.cos(a) * 150, cy + math.sin(a) * 146
        d.line((int(x), int(y), int(x) - 1, int(y) - 3), fill=(70, 64, 55, 255))
        d.line((int(x) + 1, int(y), int(x) + 3, int(y) - 2), fill=(55, 50, 43, 255))
    # carved rune plates on the two bannered pillars
    for x in (78, 402):
        d.line((x - 2, 104, x - 2, 118), fill=GOLD + (170,), width=1)
        d.line((x + 2, 106, x + 2, 116), fill=GOLD + (120,), width=1)

    # boss backlight + soft rim, no sticker outline
    add_glow(im, 266, 118, 3.6, (255, 118, 38), 46)
    add_glow(im, 266, 162, 1.5, (6, 7, 8), 95)
    boss = actor_frame(SKA_SHEET, 0, 0, 128, 128)
    boss = outline(boss, (170, 82, 40), 1, 130)
    im.alpha_composite(boss, (266 - boss.width // 2, 142 - boss.height // 2))
    add_glow(im, 266, 142, 1.1, (255, 150, 60), 18)

    # player near the bridge
    add_glow(im, 148, 198, 0.9, (6, 7, 8), 90)
    hero = actor_frame(PLAYER_SHEET, 0, 0, 48, 48)
    hero = outline(hero, (255, 204, 128), 1, 180)
    im.alpha_composite(hero, (148 - hero.width // 2, 194 - hero.height // 2))
    d.line((160, 186, 170, 173), fill=GOLD + (255,), width=1)
    d.line((160, 186, 170, 173), fill=LIGHT + (255,), width=1)

    # embers and ash
    for _ in range(95):
        x, y = rng.randrange(W), rng.randrange(H)
        if (x - cx) ** 2 + (y - cy) ** 2 < 120 ** 2:
            continue
        c = EMBER if rng.random() < 0.4 else (LAVA_L if rng.random() < 0.6 else ASH_L)
        d.rectangle((x, y, x + (1 if rng.random() < 0.8 else 2), y), fill=c + (255,))

    # light shafts / ash fog
    fx = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fx, "RGBA")
    fd.polygon([(0, 0), (86, 0), (196, 270), (110, 270)], fill=(190, 206, 222, 8))
    fd.polygon([(22, 0), (58, 0), (150, 270), (112, 270)], fill=(255, 184, 108, 6))
    for x, y, w, h, a in [(8, 214, 120, 34, 14), (330, 222, 140, 30, 12),
                          (150, 34, 170, 20, 8)]:
        fd.ellipse((x, y, x + w, y + h), fill=(110, 96, 82, a))
    im.alpha_composite(fx)

    # vignette
    vig = Image.new("L", (W, H), 0)
    vp = vig.load()
    for y in range(H):
        for x in range(W):
            dx = (x - W * 0.5) / (W * 0.5)
            dy = (y - H * 0.5) / (H * 0.5)
            dist = math.sqrt(dx * dx + dy * dy)
            vp[x, y] = int(max(0.0, min(145.0, (dist - 0.48) * 190.0)))
    black = Image.new("RGBA", (W, H), (4, 5, 7, 0))
    black.putalpha(vig)
    im.alpha_composite(black)

    # HUD
    d = ImageDraw.Draw(im)
    d.rectangle((126, 6, 354, 32), fill=(13, 11, 10, 246), outline=(106, 73, 44, 255))
    d.line((128, 8, 352, 8), fill=(142, 100, 54, 180))
    d.text((240, 9), "赤烬龙裔 · 斯卡", font=font(11, True), fill=(241, 202, 140), anchor="ma")
    d.rectangle((140, 24, 340, 28), fill=(48, 20, 15, 255))
    d.rectangle((140, 24, 330, 28), fill=(184, 53, 28, 255))
    d.rectangle((140, 24, 300, 28), fill=(214, 78, 38, 255))
    d.text((240, 34), "赤潮 · 第二阶段", font=font(7), fill=(230, 118, 82), anchor="ma")
    return im


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    hero = draw_hero()
    hero.save(OUT / "ska_arena_final_1x.png")
    hero.resize((W * 4, H * 4), Image.NEAREST).save(OUT / "ska_arena_final_4x.png")
    desktop = Path.home() / "Desktop" / "赤烬海岸_斯卡竞技场_最终主视觉.png"
    hero.resize((W * 4, H * 4), Image.NEAREST).save(desktop)
    print("final hero ->", desktop)


if __name__ == "__main__":
    main()
