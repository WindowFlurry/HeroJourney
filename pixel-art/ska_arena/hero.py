#!/usr/bin/env python3
"""Ska arena redesign — cinematic hero frame (480x270, 4x export)."""
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).resolve().parent
G = ROOT / "graphics"
W, H = 480, 270

SKY = (8, 11, 16)
SKY2 = (27, 22, 24)
ASH = (36, 33, 32)
ASH_L = (64, 58, 53)
OBS = (18, 24, 30)
OBS_L = (34, 44, 52)
OBS_H = (51, 64, 74)
CRACK = (76, 92, 102)
LAVA = (220, 76, 27)
LAVA_L = (255, 168, 70)
EMBER = (255, 214, 146)
TIDE = (76, 25, 20)
TIDE_L = (154, 57, 36)
BONE = (207, 193, 158)
BONE_D = (112, 102, 84)
BONE_D2 = (72, 66, 56)
GOLD = (231, 176, 96)
LIGHT = (255, 240, 190)
PLAYER_SHEET = G / "characters/player_animations.png"
SKA_SHEET = G / "enemies/coast/ska_sheet.png"
GLOW = G / "fx/glow_white.png"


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
    g = tint(g, color, alpha)
    im.alpha_composite(g, (int(x - g.width / 2), int(y - g.height / 2)))


def outline(im, color, thickness=1):
    a = im.getchannel("A").point(lambda v: 255 if v > 0 else 0)
    grown = a.filter(ImageFilter.MaxFilter(thickness * 2 + 1))
    ring = ImageChops.subtract(grown, a)
    out = Image.new("RGBA", im.size, color + (0,))
    out.putalpha(ring)
    base = Image.new("RGBA", im.size, (0, 0, 0, 0))
    base.alpha_composite(out)
    base.alpha_composite(im)
    return base


def actor_frame(sheet, col, row, cw, ch):
    im = Image.open(sheet).convert("RGBA")
    f = im.crop((col * cw, row * ch, (col + 1) * cw, (row + 1) * ch))
    bbox = f.getbbox()
    return f.crop(bbox) if bbox else f


def bone_curve(d, p0, p1, p2, width, color=BONE, shadow=True):
    pts = []
    for i in range(33):
        t = i / 32.0
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t ** 2 * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t ** 2 * p2[1]
        pts.append((x, y))
    if shadow:
        d.line([(x + 2, y + 2) for x, y in pts], fill=BONE_D2 + (255,), width=width + 4, joint="curve")
    d.line(pts, fill=color + (255,), width=width, joint="curve")
    d.line([(x - 1, y - 1) for x, y in pts], fill=(238, 226, 190, 255), width=max(1, width // 4), joint="curve")


def draw_hero():
    im = Image.new("RGBA", (W, H), SKY + (255,))
    d = ImageDraw.Draw(im)
    rng = random.Random(7)
    for y in range(H):
        t = y / H
        c = tuple(int(SKY[i] * (1 - t) + SKY2[i] * t) for i in range(3))
        d.line((0, y, W, y), fill=c + (255,))
    for _ in range(150):
        x, y = rng.randrange(W), rng.randrange(H)
        d.point((x, y), fill=(ASH_L if rng.random() < 0.55 else (88, 76, 64)) + (255,))

    # chasm and lava outside the arena
    add_glow(im, 40, 250, 5.0, (160, 52, 20), 30)
    add_glow(im, 440, 250, 5.0, (160, 52, 20), 30)
    add_glow(im, 240, 285, 6.0, (180, 62, 22), 22)
    for x, y, w in [(10, 240, 70), (400, 246, 70), (160, 262, 160)]:
        d.rectangle((x, y, x + w, y + 3), fill=LAVA + (255,))
        d.rectangle((x + 6, y + 1, x + w - 6, y + 2), fill=LAVA_L + (255,))

    # giant ribcage canopy (no skull)
    ribs = tint(scaled(G / "coast/ribcage.png", 3.4), (54, 57, 58), 240)
    im.alpha_composite(ribs, (240 - ribs.width // 2, -124))

    # giant rib bones framing the arena (no skull)
    for k in range(3):
        off = k * 13
        bone_curve(d, (28 + off, 268), (-18 + off, 138), (94 + off, 34), 9 - k * 2)
        bone_curve(d, (452 - off, 268), (498 - off, 138), (386 - off, 34), 9 - k * 2)
    # upper ribs, more horizontal, just outside the tide ring
    for k in range(3):
        bone_curve(d, (112, 2 + k * 8), (240, -28 + k * 10), (368, 2 + k * 8), 7)

    cx, cy = 240, 150
    # tide ring
    d.ellipse((cx - 184, cy - 178, cx + 184, cy + 178), fill=TIDE + (255,))
    for i in range(120):
        a = math.tau * i / 120.0
        rr = 171 + rng.randint(-5, 6)
        x = cx + math.cos(a) * rr
        y = cy + math.sin(a) * rr * 0.96
        d.rectangle((int(x), int(y), int(x) + 1, int(y)), fill=TIDE_L + (255,))
    # rim and obsidian floor
    d.ellipse((cx - 164, cy - 159, cx + 164, cy + 159), fill=(31, 31, 30, 255))
    d.ellipse((cx - 157, cy - 152, cx + 157, cy + 152), fill=(51, 49, 44, 255))
    d.ellipse((cx - 150, cy - 145, cx + 150, cy + 145), fill=OBS + (255,))
    # faceted obsidian floor
    for i in range(12):
        a0 = math.tau * i / 12.0
        a1 = math.tau * (i + 1) / 12.0
        col = OBS_L if i % 2 == 0 else (24, 32, 39)
        d.polygon([(cx, cy),
                   (cx + math.cos(a0) * 148, cy + math.sin(a0) * 143),
                   (cx + math.cos((a0 + a1) * 0.5) * 150, cy + math.sin((a0 + a1) * 0.5) * 145),
                   (cx + math.cos(a1) * 148, cy + math.sin(a1) * 143)], fill=col + (255,))
    for i in range(6):
        rr = 48 + i * 18
        d.arc((cx - rr, cy - int(rr * 0.97), cx + rr, cy + int(rr * 0.97)), 0, 360,
              fill=OBS_L + (255,), width=1)
    for _ in range(80):
        a = rng.random() * math.tau
        r0 = rng.randint(45, 145)
        x = cx + math.cos(a) * r0
        y = cy + math.sin(a) * r0 * 0.97
        ln = rng.randint(5, 17)
        a2 = a + rng.uniform(-0.5, 0.5)
        d.line((x, y, x + math.cos(a2) * ln, y + math.sin(a2) * ln), fill=CRACK + (255,), width=1)
    # bone safe ring
    for k in range(3):
        d.arc((cx - 144 + k * 2, cy - 139 + k * 2, cx + 144 - k * 2, cy + 139 - k * 2),
              0, 360, fill=(BONE if k == 0 else BONE_D) + (255,), width=1)
    # ritual circle glow, no center prop
    add_glow(im, cx, cy, 3.0, (222, 94, 32), 46)
    add_glow(im, cx, cy, 1.8, (255, 152, 58), 40)
    for r in (72, 60):
        d.arc((cx - r, cy - r, cx + r, cy + r), 0, 360, fill=GOLD + (255,), width=1)
    for i in range(12):
        a = math.tau * i / 12.0
        d.line((cx + math.cos(a) * 60, cy + math.sin(a) * 60,
                cx + math.cos(a) * 72, cy + math.sin(a) * 72), fill=GOLD + (255,), width=1)
    # lava fissures near the rim
    for a in [0.4, 1.15, 1.95, 2.8, 3.6, 4.4, 5.2, 5.85]:
        x = cx + math.cos(a) * 147
        y = cy + math.sin(a) * 142
        for k in range(3):
            aa = a + rng.uniform(-0.18, 0.18)
            ln = rng.randint(9, 22)
            x2, y2 = x + math.cos(aa) * ln, y + math.sin(aa) * ln
            d.line((x, y, x2, y2), fill=LAVA + (255,), width=2)
            d.line((x, y, x2, y2), fill=LAVA_L + (255,), width=1)
            x, y = x2, y2

    # entry bridge from the lower-left
    d.polygon([(0, 214), (86, 196), (126, 208), (52, 232), (0, 236)], fill=(34, 31, 28, 255))
    d.line((0, 214, 86, 196), fill=BONE_D + (255,), width=2)
    d.line((86, 196, 126, 208), fill=BONE_D + (255,), width=2)
    d.line((0, 236, 52, 232), fill=BONE_D2 + (255,), width=2)
    for x, y in [(18, 218), (48, 210)]:
        add_glow(im, x, y, 0.9, (255, 130, 44), 34)
        d.rectangle((x - 2, y - 8, x + 2, y), fill=(30, 25, 20, 255))
        d.rectangle((x - 3, y - 13, x + 3, y - 8), fill=LAVA_L + (255,))

    # basalt columns at the rim
    for pos, s in [((94, 88), 1.35), ((386, 88), 1.35), ((88, 216), 1.2), ((392, 216), 1.2)]:
        col = tint(scaled(G / "coast/basalt_column.png", s), (55, 56, 54), 250)
        im.alpha_composite(col, (pos[0] - col.width // 2, pos[1] - col.height // 2))
    # braziers
    for pos in [(110, 104), (370, 104), (110, 206), (370, 206)]:
        add_glow(im, pos[0], pos[1], 1.7, (255, 138, 46), 30)
        b = scaled(G / "coast/brazier.png", 1.4)
        im.alpha_composite(b, (pos[0] - b.width // 2, pos[1] - b.height // 2))
        d.ellipse((pos[0] - 5, pos[1] - 18, pos[0] + 5, pos[1] - 9), fill=LAVA_L + (255,))
    # lava vents
    for pos in [(150, 42), (330, 42), (150, 244), (330, 244)]:
        add_glow(im, pos[0], pos[1], 1.4, (255, 110, 36), 26)
        v = scaled(G / "coast/lava_vent.png", 1.15)
        im.alpha_composite(v, (pos[0] - v.width // 2, pos[1] - v.height // 2))

    # boss backlight and actor
    add_glow(im, 270, 118, 3.4, (255, 122, 40), 50)
    add_glow(im, 270, 164, 1.6, (6, 7, 8), 95)
    boss = actor_frame(SKA_SHEET, 0, 0, 128, 128)
    boss = outline(boss, (255, 126, 44), 1)
    im.alpha_composite(boss, (270 - boss.width // 2, 142 - boss.height // 2))

    # player near the entry
    add_glow(im, 148, 200, 1.0, (6, 7, 8), 100)
    hero = actor_frame(PLAYER_SHEET, 0, 0, 48, 48)
    hero = outline(hero, (255, 202, 124), 1)
    im.alpha_composite(hero, (148 - hero.width // 2, 195 - hero.height // 2))
    d.line((161, 187, 171, 174), fill=GOLD + (255,), width=1)
    d.line((161, 187, 171, 174), fill=LIGHT + (255,), width=1)

    # foreground silhouette bones (depth)
    for x, flip in [(-42, False), (398, True)]:
        fg = scaled(G / "coast/dragonbone.png", 2.8)
        if flip:
            fg = fg.transpose(Image.FLIP_LEFT_RIGHT)
        fg = tint(fg, (16, 15, 14), 235)
        im.alpha_composite(fg, (x, 192))

    # embers
    for _ in range(90):
        x, y = rng.randrange(W), rng.randrange(H)
        if (x - cx) ** 2 + (y - cy) ** 2 < 130 ** 2:
            continue
        c = EMBER if rng.random() < 0.4 else (LAVA_L if rng.random() < 0.6 else ASH_L)
        d.rectangle((x, y, x + (1 if rng.random() < 0.8 else 2), y), fill=c + (255,))

    # ash fog and light shafts
    fx = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fx, "RGBA")
    fd.polygon([(0, 0), (96, 0), (210, 270), (120, 270)], fill=(190, 205, 220, 8))
    fd.polygon([(28, 0), (66, 0), (160, 270), (118, 270)], fill=(255, 186, 110, 7))
    for x, y, w, h, a in [(10, 214, 130, 36, 16), (330, 222, 150, 34, 14),
                          (150, 30, 180, 24, 10), (40, 50, 90, 18, 8)]:
        fd.ellipse((x, y, x + w, y + h), fill=(120, 104, 88, a))
    im.alpha_composite(fx)

    # vignette
    vig = Image.new("L", (W, H), 0)
    vp = vig.load()
    for y in range(H):
        for x in range(W):
            dx = (x - W * 0.5) / (W * 0.5)
            dy = (y - H * 0.5) / (H * 0.5)
            dist = math.sqrt(dx * dx + dy * dy)
            vp[x, y] = int(max(0.0, min(140.0, (dist - 0.48) * 190.0)))
    black = Image.new("RGBA", (W, H), (4, 5, 7, 0))
    black.putalpha(vig)
    im.alpha_composite(black)

    # HUD
    d = ImageDraw.Draw(im)
    d.rectangle((128, 7, 352, 31), fill=(14, 12, 11, 244), outline=(98, 67, 42, 255))
    d.text((240, 9), "赤烬龙裔 · 斯卡", font=font(11, True), fill=(241, 202, 140), anchor="ma")
    d.rectangle((140, 23, 340, 27), fill=(50, 22, 16, 255))
    d.rectangle((140, 23, 330, 27), fill=(181, 52, 28, 255))
    d.text((240, 33), "赤潮 · 第二阶段", font=font(7), fill=(230, 120, 84), anchor="ma")
    return im


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    hero = draw_hero()
    hero.save(OUT / "ska_arena_hero_1x.png")
    hero.resize((W * 4, H * 4), Image.NEAREST).save(OUT / "ska_arena_hero_4x.png")
    desktop = Path.home() / "Desktop" / "赤烬海岸_斯卡竞技场_重制主视觉.png"
    hero.resize((W * 4, H * 4), Image.NEAREST).save(desktop)
    print("hero ->", desktop)


if __name__ == "__main__":
    main()
