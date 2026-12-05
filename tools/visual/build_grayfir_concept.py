"""Generate concept art for the Grayfir Village visual rebuild.

This is a design mockup generator, not game code. It composites existing
project art plus procedural block-ins at the game's native 480x270 scale,
then exports 4x captures and a 2x whole-village overview.
"""

from __future__ import annotations

import math
import os
import random
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "docs", "visual", "concept")
os.makedirs(OUT, exist_ok=True)

# Playfield is 960x540 world units; the camera is 480x270, so keep a wide
# painted margin so in-game captures never show the grey void.
MX, MY = 140, 110
WORLD_W, WORLD_H = 960, 540
CW, CH = WORLD_W + MX * 2, WORLD_H + MY * 2

random.seed(20261205)

# ---------------------------------------------------------------- palette
GRASS = (122, 141, 65)
GRASS_DARK = (105, 124, 55)
GRASS_LIGHT = (142, 163, 75)
DIRT = (150, 124, 92)
DIRT_DARK = (128, 103, 74)
DIRT_LIGHT = (171, 145, 108)
TIMBER = (72, 50, 34)
TIMBER_LIGHT = (108, 78, 50)
WALL = (213, 190, 150)
WALL_SHADE = (183, 157, 117)
ROOF = (74, 52, 38)
ROOF_DARK = (51, 35, 26)
ROOF_LIGHT = (97, 69, 48)
STONE = (118, 111, 96)
STONE_DARK = (86, 82, 71)
GLOW = (255, 203, 122)
CREAM = (232, 217, 178)
FIRE = (255, 166, 64)
MIST = (226, 222, 200)
SMOKE = (198, 194, 184)
FIRS = [(44, 63, 51), (54, 76, 60), (66, 91, 70), (80, 107, 83)]
RIBBON = [(168, 84, 62), (201, 139, 63), (230, 211, 163)]

FONT_CN = "C:/Windows/Fonts/msyh.ttc"
FONT_CN_BOLD = "C:/Windows/Fonts/msyhbd.ttc"


def P(x, y):
    return (int(round(x + MX)), int(round(y + MY)))


def load(name):
    return Image.open(os.path.join(ROOT, name)).convert("RGBA")


assets = {
    "ground": load("scenes/lookdev/assets/ground.png"),
    "deco": load("graphics/tilesets/decoration.png"),
    "birch_a": load("graphics/trees/white_birch/white_birch_a_single.png"),
    "birch_b": load("graphics/trees/white_birch/white_birch_b_twin.png"),
    "birch_c": load("graphics/trees/white_birch/white_birch_c_young.png"),
    "birch_d": load("graphics/trees/white_birch/white_birch_d_broad.png"),
    "birch_e": load("graphics/trees/white_birch/white_birch_e_gold.png"),
    "fern": load("graphics/trees/white_birch/white_birch_fern.png"),
    "flower": load("graphics/trees/white_birch/white_birch_flower.png"),
    "sign": load("graphics/trees/white_birch/white_birch_sign.png"),
    "log": load("graphics/trees/white_birch/white_birch_log.png"),
    "stump": load("graphics/trees/white_birch/white_birch_stump.png"),
    "campfire": load("graphics/camp/campfire.png"),
    "light": load("graphics/camp/light_radial.png"),
    "glow": load("graphics/fx/glow_white.png"),
    "fog": load("graphics/fx/fog_particle_light.png"),
    "banner": load("graphics/monastery/banner.png"),
    "brazier": load("graphics/coast/brazier.png"),
    "lantern": load("graphics/coast/lantern_post.png"),
    "barrel": load("graphics/coast/barrel.png"),
    "crate": load("graphics/coast/crate.png"),
    "signpost": load("graphics/coast/signpost.png"),
    "stone_wall": load("graphics/coast/stone_wall.png"),
    "planks": load("graphics/coast/planks.png"),
    "wood": load("graphics/coast/wood.png"),
    "chest": load("graphics/coast/chest.png"),
    "corn": load("graphics/plants/corn.png"),
    "pumpkin": load("graphics/plants/pumpkin.png"),
    "tomatoes": load("graphics/plants/tomatoes.png"),
    "player": load("graphics/characters/player_animations.png"),
}


# ---------------------------------------------------------------- helpers
def shadow(im, cx, cy, rx, ry, a=58):
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(30, 28, 22, a))
    im.alpha_composite(layer)


def paste(im, spr, x, y, scale=1, tint=None, anchor="bottom"):
    if scale != 1:
        spr = spr.resize((max(1, int(spr.width * scale)), max(1, int(spr.height * scale))), Image.NEAREST)
    if tint is not None:
        t = Image.new("RGBA", spr.size, tint)
        base = spr.copy()
        rgb = ImageChops.multiply(base.convert("RGB"), t.convert("RGB")).convert("RGBA")
        rgb.putalpha(base.getchannel("A"))
        spr = rgb
    px, py = int(round(x)), int(round(y))
    if anchor == "bottom":
        px -= spr.width // 2
        py -= spr.height
    elif anchor == "center":
        px -= spr.width // 2
        py -= spr.height // 2
    im.alpha_composite(spr, (px, py))
    return (px, py)


def crop_cell(sheet, col, row, cw, ch):
    return sheet.crop((col * cw, row * ch, col * cw + cw, row * ch + ch))


def add_text(im, xy, text, size=8, color=CREAM, outline=(28, 22, 16), font_path=FONT_CN, anchor="la"):
    font = ImageFont.truetype(font_path, size)
    d = ImageDraw.Draw(im)
    x, y = xy
    if outline is not None:
        for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            d.text((x + ox, y + oy), text, font=font, fill=outline + (255,), anchor=anchor)
    d.text((x, y), text, font=font, fill=color + (255,), anchor=anchor)


# ---------------------------------------------------------------- ground
def build_ground(im):
    # Tile a clean (pond-free) patch of the lookdev ground.
    src = assets["ground"].crop((0, 0, 300, 150))
    tile = src.copy()
    for y in range(0, CH, 150):
        for x in range(0, CW, 300):
            t = tile
            if random.random() < 0.5:
                t = ImageOps.mirror(t)
            if random.random() < 0.5:
                t = ImageOps.flip(t)
            im.alpha_composite(t, (x, y))
    d = ImageDraw.Draw(im)
    # Broad, soft meadow mottling.
    for _ in range(260):
        x = random.randint(0, CW)
        y = random.randint(0, CH)
        r = random.randint(6, 26)
        col = random.choice([GRASS_DARK, GRASS_LIGHT, (115, 133, 61), (128, 147, 68)])
        layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        ld.ellipse([x - r, y - r // 2, x + r, y + r // 2], fill=col + (22,))
        im.alpha_composite(layer)


def path_mask(size, pts, width):
    m = Image.new("L", size, 0)
    d = ImageDraw.Draw(m)
    d.line([(int(x), int(y)) for x, y in pts], fill=255, width=width, joint="curve")
    for x, y in pts:
        r = width // 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    return m


def paint_dirt(im, mask, edge_seed=0):
    rnd = random.Random(edge_seed)
    r, g, b = DIRT
    base = Image.new("RGBA", im.size, (r, g, b, 255))
    im.paste(base, (0, 0), mask)
    # Grain + pebbles.
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(950):
        x, y = rnd.randint(0, im.width - 1), rnd.randint(0, im.height - 1)
        if mask.getpixel((x, y)) < 128:
            continue
        col = rnd.choice([DIRT_DARK, DIRT_LIGHT, (139, 114, 84), (161, 135, 100)])
        rr = 1 if rnd.random() < 0.82 else 2
        d.ellipse([x, y, x + rr, y + rr], fill=col + (rnd.randint(90, 170),))
    im.alpha_composite(layer)
    # Grass eating into the edges.
    edge = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ed = ImageDraw.Draw(edge)
    for _ in range(650):
        x, y = rnd.randint(0, im.width - 1), rnd.randint(0, im.height - 1)
        if mask.getpixel((x, y)) > 0:
            continue
        # only near an edge
        near = False
        for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2), (2, 2), (-2, -2)):
            xx, yy = min(max(x + dx, 0), im.width - 1), min(max(y + dy, 0), im.height - 1)
            if mask.getpixel((xx, yy)) > 0:
                near = True
                break
        if not near:
            continue
        col = rnd.choice([GRASS, GRASS_DARK, GRASS_LIGHT])
        ed.ellipse([x - 2, y - 1, x + 2, y + 1], fill=col + (rnd.randint(120, 210),))
    im.alpha_composite(edge)


def build_paths(im):
    main = [P(-70, 324), P(0, 318), P(90, 313), P(180, 309), P(280, 310), P(380, 306), P(470, 303),
            P(540, 301), P(600, 300), P(680, 303), P(780, 307), P(870, 311), P(960, 312), P(1030, 314)]
    north = [P(312, 312), P(306, 260), P(302, 200), P(306, 140), P(300, 80), P(300, 0), P(300, -44)]
    plaza = (P(584, 300), 88, 50)
    m = Image.new("L", im.size, 0)
    d = ImageDraw.Draw(m)
    d.line([(int(x), int(y)) for x, y in main], fill=255, width=46, joint="curve")
    d.line([(int(x), int(y)) for x, y in north], fill=255, width=38, joint="curve")
    for x, y in main + north:
        r = 23 if (x, y) in main else 19
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    cx, cy = plaza[0]
    d.ellipse([cx - plaza[1], cy - plaza[2], cx + plaza[1], cy + plaza[2]], fill=255)
    paint_dirt(im, m, 7)

    # Wheel ruts on the main road.
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    for offset in (-9, 9):
        pts = []
        for i in range(len(main)):
            if i == 0 or i == len(main) - 1:
                continue
            x, y = main[i]
            pts.append((x, y + offset))
        for i in range(len(pts) - 1):
            if i % 2 == 0:
                ld.line([pts[i], pts[i + 1]], fill=DIRT_DARK + (70,), width=2)
    im.alpha_composite(layer)

    # Small spur paths to the doors and the shop stall.
    spurs = [
        [P(167, 316), P(167, 290)],
        [P(385, 310), P(385, 242)],
        [P(435, 316), P(470, 340), P(470, 400), P(450, 452)],
        [P(739, 312), P(739, 254)],
        [P(600, 330), P(620, 360), P(590, 390)],
    ]
    m2 = Image.new("L", im.size, 0)
    d2 = ImageDraw.Draw(m2)
    for sp in spurs:
        d2.line([(int(x), int(y)) for x, y in sp], fill=255, width=20, joint="curve")
        for x, y in sp:
            d2.ellipse([x - 10, y - 10, x + 10, y + 10], fill=255)
    paint_dirt(im, m2, 11)
    return ImageChops.lighter(m, m2)


# ---------------------------------------------------------------- foliage
def fir(im, x, base_y, h=58, w=None, tint_shift=0):
    x, base_y = x + MX, base_y + MY
    w = w or h * 0.62
    shadow(im, x + 3, base_y - 2, w * 0.55, max(3, w * 0.14), 46)
    d = ImageDraw.Draw(im)
    # trunk
    d.rectangle([x - 2, base_y - 7, x + 2, base_y], fill=(74, 56, 39, 255))
    tiers = 5
    tier_h = h / tiers
    for i in range(tiers):
        # i = 0 is the bottom (widest) tier, i = tiers-1 the tip
        t = i / max(1, tiers - 1)
        tw = w * (1.0 - 0.62 * t)
        top = base_y - h + i * tier_h * 0.72
        bot = top + tier_h * 1.12
        base = FIRS[3 - min(3, i)]
        hi = (base[0] + 16, base[1] + 18, base[2] + 14)
        lo = (max(0, base[0] - 12), max(0, base[1] - 14), max(0, base[2] - 10))
        # jagged bottom edge
        pts = [(x - tw / 2, bot - 5), (x - tw / 2, top)]
        pts.append((x, top - 5))
        pts.append((x + tw / 2, top))
        pts.append((x + tw / 2, bot - 5))
        for k in range(4, 0, -1):
            pts.append((x + tw / 2 * (k / 4), bot + (2 if k % 2 else 0)))
        for k in range(0, 5):
            pts.append((x - tw / 2 * (1 - k / 4), bot + (2 if k % 2 else 0)))
        d.polygon(pts, fill=base + (255,))
        # light on the left, dark on the right
        d.line([(x - tw / 2 + 1, bot - 6), (x - 1, top)], fill=hi + (255,), width=1)
        d.line([(x + tw / 2 - 1, bot - 6), (x + 1, top)], fill=lo + (255,), width=1)
    # low understory bushes soften the base
    for _ in range(2):
        bx = x + random.randint(int(-w * 0.38), int(w * 0.38))
        by = base_y - random.randint(0, 3)
        br = random.randint(3, 6)
        d.ellipse([bx - br, by - br * 0.7, bx + br, by + br * 0.4], fill=(58, 79, 56, 255))
        d.ellipse([bx - br + 1, by - br * 0.7 + 1, bx + br - 1, by + br * 0.2], fill=(74, 98, 67, 255))


def birch(im, key, x, base_y, scale=1.0, tint=None):
    spr = assets[key]
    shadow(im, x + MX + 2, base_y + MY - 2, spr.width * scale * 0.3, max(3, spr.width * scale * 0.1), 44)
    paste(im, spr, x + MX, base_y + MY, scale=scale, tint=tint)


def scatter_ground_details(im, houses, path_mask_l, tree_bases):
    # grass tufts + rocks + flowers, avoiding buildings and packed dirt
    for _ in range(1350):
        x = random.randint(-MX + 8, WORLD_W + MX - 8)
        y = random.randint(-MY + 8, WORLD_H + MY - 8)
        wx, wy = int(x + MX), int(y + MY)
        if 0 <= wx < im.width and 0 <= wy < im.height and path_mask_l.getpixel((wx, wy)) > 30:
            continue
        if any((hx - 8) < x < (hx + hw + 8) and (hy - 8) < y < (hy + hh + 6) for hx, hy, hw, hh in houses):
            continue
        if any(abs(x - tx) < 14 and abs(y - ty) < 10 for tx, ty in tree_bases):
            continue
        roll = random.random()
        if roll < 0.66:
            cell = crop_cell(assets["deco"], random.randint(0, 3), 0, 16, 16)
            paste(im, cell, x, y, anchor="center")
        elif roll < 0.75:
            cell = crop_cell(assets["deco"], random.randint(0, 3), 1, 16, 16)
            paste(im, cell, x, y, anchor="center", tint=(162, 156, 144))
        elif roll < 0.90:
            paste(im, assets["flower"], x, y, anchor="center")
        else:
            paste(im, assets["fern"], x, y, anchor="center")


def fringe_boundary(im):
    """Forest belt around the playfield, with openings for gates/roads."""
    bases = []

    def add_fir(x, y, h, w=None):
        fir(im, x, y, h, w)
        bases.append((x, y))

    def add_birch(key, x, y, s=1.0):
        birch(im, key, x, y, s)
        bases.append((x, y))

    # North belt
    x = -30
    while x < WORLD_W + 40:
        if not (265 < x < 355):
            h = random.choice([46, 52, 58, 64, 70])
            add_fir(x, random.randint(4, 54), h)
            if random.random() < 0.35:
                add_birch(random.choice(["birch_a", "birch_c", "birch_e"]), x + random.randint(10, 22), random.randint(20, 58), random.choice([0.85, 1.0]))
        x += random.choice([22, 26, 30, 34])

    # West belt: the road disappears into the firs (the map boundary).
    y = 30
    while y < WORLD_H + 30:
        if not (285 < y < 345):
            add_fir(random.randint(-14, 24), y, random.choice([52, 60, 68]))
        y += random.choice([24, 28, 32])
    add_fir(2, 318, 64, 46)

    # East belt, leave the 110 gate and road clear.
    y = 30
    while y < WORLD_H + 30:
        if not (288 < y < 342):
            add_fir(random.randint(WORLD_W - 12, WORLD_W + 26), y, random.choice([50, 58, 66]))
        y += random.choice([24, 28, 32])

    # South belt
    x = -30
    while x < WORLD_W + 40:
        h = random.choice([48, 54, 60, 66])
        add_fir(x, random.randint(WORLD_H - 16, WORLD_H + 28), h)
        if random.random() < 0.3:
            add_birch(random.choice(["birch_a", "birch_d", "birch_e"]), x + random.randint(8, 20), random.randint(WORLD_H - 2, WORLD_H + 24), random.choice([0.85, 1.0]))
        x += random.choice([22, 26, 30, 34])

    # A few interior firs framing the village, kept off the roads.
    interior = [
        (276, 132, 56), (292, 122, 48), (486, 128, 52), (512, 138, 44),
        (636, 132, 54), (846, 132, 50), (862, 146, 44),
        (320, 462, 48), (550, 474, 52), (640, 486, 44), (700, 470, 48),
        (880, 386, 46),
    ]
    for x, y, h in interior:
        add_fir(x, y, h)
    # Harvest-gold birches as the village's seasonal accent.
    for x, y, s in [(498, 276, 1.0), (676, 278, 0.95), (262, 252, 0.85), (820, 372, 0.9), (640, 452, 0.85)]:
        add_birch("birch_e", x, y, s)
    return bases


# ---------------------------------------------------------------- buildings
def house_shadow(im, x, y, w, h):
    shadow(im, x + w * 0.52 + 5, y + h - 2, w * 0.56, 9, 62)


def roof(im, x, y, w, h, roof_h, cols):
    base, dark, light = cols
    d = ImageDraw.Draw(im, "RGBA")
    mask = Image.new("L", im.size, 0)
    md = ImageDraw.Draw(mask)
    poly = [(x - 6, y + roof_h), (x + w * 0.5, y), (x + w + 6, y + roof_h)]
    md.polygon(poly, fill=255)
    md.rectangle([x - 6, y + roof_h - 3, x + w + 6, y + roof_h + 2], fill=255)
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(lay)
    ld.polygon(poly, fill=base + (255,))
    # shingle rows
    yy = y + 3
    row = 0
    while yy < y + roof_h + 4:
        frac = max(0.0, (yy - y) / max(1.0, roof_h))
        half = (w * 0.5 + 6) * frac
        ld.line([(x + w * 0.5 - half, yy), (x + w * 0.5 + half, yy)], fill=(dark if row % 2 == 0 else light) + (255,), width=2)
        # staggered shingle ticks
        n = max(3, int(half / 6))
        for i in range(n):
            xx = x + w * 0.5 - half + (i + 0.5 + (0.5 if row % 2 else 0)) * (half * 2 / n)
            ld.line([(xx, yy), (xx, min(y + roof_h, yy + 2))], fill=dark + (180,), width=1)
        yy += 5
        row += 1
    # ridge highlight and deep eaves
    ld.line([(x + w * 0.5, y + 1), (x + w * 0.5, y + roof_h - 2)], fill=light + (255,), width=1)
    ld.polygon(poly, outline=dark + (255,))
    ld.rectangle([x - 7, y + roof_h, x + w + 7, y + roof_h + 3], fill=dark + (255,))
    im.paste(lay, (0, 0), mask)
    # eave shadow on the wall
    d.rectangle([x + 2, y + roof_h + 3, x + w - 2, y + roof_h + 8], fill=(48, 36, 26, 80))


def window(im, x, y, w=14, h=13, lit=True, flowers=True):
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle([x - 2, y - 2, x + w + 1, y + h + 1], fill=TIMBER + (255,))
    if lit:
        d.rectangle([x, y, x + w, y + h], fill=(233, 174, 88, 255))
        d.rectangle([x, y, x + w, y + h // 2], fill=(250, 207, 128, 255))
    else:
        d.rectangle([x, y, x + w, y + h], fill=(62, 74, 74, 255))
        d.rectangle([x, y, x + w, y + h // 3], fill=(86, 99, 96, 255))
    d.line([(x + w // 2, y), (x + w // 2, y + h)], fill=TIMBER + (255,))
    d.line([(x, y + h // 2), (x + w, y + h // 2)], fill=TIMBER + (255,))
    d.rectangle([x - 2, y + h, x + w + 2, y + h + 2], fill=TIMBER_LIGHT + (255,))
    if flowers:
        for i in range(3):
            fx = x + 2 + i * 5
            d.ellipse([fx, y + h + 1, fx + 2, y + h + 3], fill=(196, 108, 78, 255))
            d.point((fx + 1, y + h + 1), fill=(236, 214, 156, 255))


def door(im, x, y, w=18, h=28, open_dark=False):
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle([x - 2, y - 2, x + w + 1, y + h + 1], fill=TIMBER + (255,))
    if open_dark:
        d.rectangle([x, y, x + w, y + h], fill=(37, 29, 23, 255))
        d.rectangle([x, y, x + w, y + 4], fill=(20, 16, 12, 255))
    else:
        d.rectangle([x, y, x + w, y + h], fill=(100, 68, 42, 255))
        for i in range(1, 4):
            d.line([(x + i * w // 4, y + 1), (x + i * w // 4, y + h - 1)], fill=(74, 50, 34, 255))
        d.rectangle([x, y + h // 2 - 1, x + w, y + h // 2], fill=(64, 44, 30, 255))
        d.ellipse([x + w - 5, y + h // 2 + 3, x + w - 3, y + h // 2 + 5], fill=(208, 174, 104, 255))
    d.rectangle([x - 4, y + h + 1, x + w + 4, y + h + 4], fill=STONE + (255,))


def sign_plaque(im, cx, y, text, w=44, size=8):
    d = ImageDraw.Draw(im, "RGBA")
    x = int(cx - w // 2)
    d.rectangle([x, y, x + w, y + 13], fill=(78, 54, 36, 255), outline=(45, 31, 21, 255))
    d.rectangle([x + 2, y + 2, x + w - 2, y + 11], fill=(112, 82, 54, 255))
    add_text(im, (cx, y + 6), text, size=size, color=(240, 222, 182), outline=(45, 31, 21), anchor="mm")


def base_house(im, x, y, w, h, cfg):
    roof_h = cfg.get("roof_h", int(h * 0.46))
    house_shadow(im, x, y, w, h)
    # wall
    d = ImageDraw.Draw(im, "RGBA")
    wall = cfg.get("wall", WALL)
    shade = tuple(max(0, c - 26) for c in wall)
    d.rectangle([x + 3, y + roof_h + 2, x + w - 3, y + h - 4], fill=wall + (255,))
    d.rectangle([x + w - 24, y + roof_h + 2, x + w - 3, y + h - 4], fill=shade + (255,))
    # timber frame
    d.rectangle([x + 1, y + roof_h + 1, x + w - 1, y + roof_h + 5], fill=TIMBER + (255,))
    d.rectangle([x + 1, y + h - 10, x + w - 1, y + h - 6], fill=TIMBER + (255,))
    for px in (x + 2, x + w - 6):
        d.rectangle([px, y + roof_h + 2, px + 4, y + h - 7], fill=TIMBER + (255,))
    # diagonal braces
    d.line([(x + 6, y + roof_h + 6), (x + 24, y + h - 11)], fill=TIMBER + (255,), width=3)
    d.line([(x + w - 7, y + roof_h + 6), (x + w - 25, y + h - 11)], fill=TIMBER + (255,), width=3)
    # foundation stones
    for i in range(0, w - 4, 9):
        c = STONE if i % 18 else STONE_DARK
        d.rectangle([x + 3 + i, y + h - 8, x + 10 + i, y + h - 3], fill=c + (255,))
    roof(im, x, y, w, h, roof_h, cfg.get("roof_cols", (ROOF, ROOF_DARK, ROOF_LIGHT)))
    # weathered moss on the lower roof slope
    md = ImageDraw.Draw(im, "RGBA")
    rnd = random.Random(x * 7 + y)
    for _ in range(4):
        mx = x + rnd.randint(10, max(11, w - 14))
        my = y + rnd.randint(int(roof_h * 0.55), max(int(roof_h * 0.56), roof_h - 6))
        mt = rnd.randint(3, 7)
        md.ellipse([mx - mt, my - 1, mx + mt, my + 1], fill=(84, 101, 76, 58))
    return roof_h


def cottage(im, x, y, w, h, label="", cfg=None):
    cfg = cfg or {}
    roof_h = base_house(im, x, y, w, h, cfg)
    dw = 18
    dx = x + (w - dw) // 2 + cfg.get("door_shift", 0)
    dy = y + h - 31
    door(im, dx, dy, dw, 27)
    window(im, x + 14, y + cfg.get("window_y", roof_h + 14))
    window(im, x + w - 30, y + cfg.get("window_y", roof_h + 14), lit=cfg.get("right_lit", True))
    if label:
        sign_plaque(im, x + w // 2, y + roof_h + 6, label, w=min(48, w - 30))
    return roof_h, (dx + dw // 2, dy + 27)


def add_chimney(im, x, y, w=14, h=22, smoke_at=None):
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle([x, y, x + w, y + h], fill=STONE + (255,), outline=STONE_DARK + (255,))
    for ry in range(y + 3, y + h, 5):
        d.line([(x + 1, ry), (x + w - 1, ry)], fill=STONE_DARK + (255,))
    d.rectangle([x - 1, y, x + w + 1, y + 3], fill=STONE_DARK + (255,))
    d.rectangle([x + 2, y + 1, x + w - 2, y + 2], fill=(44, 37, 30, 255))
    if smoke_at:
        smoke(im, smoke_at[0], smoke_at[1], 26, 16)


def shop_front(im, x, y, w, h, roof_h):
    d = ImageDraw.Draw(im, "RGBA")
    top = y + roof_h + 5
    bottom = y + roof_h + 30
    awning_h = 13
    # striped canvas
    for i in range(0, w - 10, 8):
        col = (205, 171, 112) if (i // 8) % 2 == 0 else (150, 92, 58)
        d.rectangle([x + 5 + i, top, x + 12 + i, top + awning_h], fill=col + (255,))
    d.rectangle([x + 4, top, x + w - 4, top + 2], fill=(104, 66, 44, 255))
    # scalloped hem
    for i in range(0, w - 10, 8):
        d.pieslice([x + 5 + i, top + awning_h - 4, x + 13 + i, top + awning_h + 4], 0, 180, fill=(150, 92, 58, 255))
    # support posts
    d.rectangle([x + 5, top, x + 8, bottom + 8], fill=TIMBER + (255,))
    d.rectangle([x + w - 9, top, x + w - 6, bottom + 8], fill=TIMBER + (255,))
    # hanging goods
    for i, col in enumerate([(214, 132, 62), (190, 84, 62), (226, 202, 140)]):
        d.ellipse([x + 18 + i * 15, top + awning_h + 4, x + 24 + i * 15, top + awning_h + 10], fill=col + (255,))
    return bottom


def forge_front(im, x, y, w, h, roof_h):
    d = ImageDraw.Draw(im, "RGBA")
    top = y + roof_h + 9
    bottom = y + h - 10
    # open, soot-dark workshop bay
    d.rectangle([x + 30, top, x + w - 26, bottom], fill=(52, 43, 35, 255))
    d.rectangle([x + 33, top + 3, x + w - 29, bottom - 2], fill=(38, 31, 26, 255))
    # stone back wall inside, lit by the hearth
    d.rectangle([x + 36, top + 6, x + w - 32, top + 16], fill=(66, 54, 44, 255))
    # workshop floor
    d.rectangle([x + 32, bottom - 10, x + w - 28, bottom], fill=(74, 58, 44, 255))
    # hearth with stone hood on the right
    hx = x + w - 54
    d.rectangle([hx, top + 6, hx + 26, bottom - 2], fill=(82, 69, 57, 255))
    for ry in range(top + 9, bottom - 2, 5):
        d.line([(hx + 1, ry), (hx + 25, ry)], fill=(61, 51, 42, 255))
    d.rectangle([hx + 5, bottom - 17, hx + 21, bottom - 3], fill=(98, 47, 25, 255))
    d.rectangle([hx + 8, bottom - 14, hx + 18, bottom - 5], fill=(214, 107, 42, 255))
    d.rectangle([hx + 10, bottom - 12, hx + 16, bottom - 6], fill=(255, 190, 92, 255))
    # workbench and tools on the left
    d.rectangle([x + 36, bottom - 16, x + w - 58, bottom - 12], fill=(104, 76, 50, 255))
    d.rectangle([x + 38, bottom - 12, x + w - 60, bottom - 3], fill=(82, 60, 40, 255))
    for tx in range(x + 40, x + w - 62, 10):
        d.line([(tx, top + 16), (tx, top + 24)], fill=(126, 120, 106, 255))
        d.ellipse([tx - 2, top + 23, tx + 1, top + 26], fill=(150, 144, 128, 255))
    # heavy timber lintel
    d.rectangle([x + 24, top - 6, x + w - 20, top], fill=TIMBER + (255,))
    d.rectangle([x + 26, top - 8, x + w - 22, top - 6], fill=TIMBER_LIGHT + (255,))
    # anvil outside, on a stump
    ax = x + w - 14
    ay = y + h + 2
    d.rectangle([ax, ay - 3, ax + 14, ay], fill=(54, 54, 58, 255))
    d.polygon([(ax + 2, ay - 7), (ax + 11, ay - 7), (ax + 13, ay - 3), (ax, ay - 3)], fill=(78, 78, 82, 255))
    d.rectangle([ax + 4, ay, ax + 10, ay + 6], fill=(62, 62, 66, 255))
    # sparks rising from the hearth
    for _ in range(12):
        sx = random.randint(hx + 2, hx + 24)
        sy = random.randint(bottom - 24, bottom - 4)
        d.point((sx, sy), fill=(255, 214, 128, 230))


def smoke(im, x, y, spread=22, n=9, alpha=64):
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for i in range(n):
        t = i / max(1, n - 1)
        sx = x + math.sin(i * 1.7) * spread * 0.4 + t * spread * 0.8
        sy = y - i * 5
        r = 5 + i * 2.1
        d.ellipse([sx - r, sy - r * 0.7, sx + r, sy + r * 0.7], fill=SMOKE + (int(alpha * (1 - t * 0.5)),))
    layer = layer.filter(ImageFilter.GaussianBlur(2.0))
    im.alpha_composite(layer)


def fence(im, x1, y1, x2, y2, posts=None):
    d = ImageDraw.Draw(im, "RGBA")
    dx, dy = x2 - x1, y2 - y1
    length = max(1.0, math.hypot(dx, dy))
    n = posts or max(2, int(length / 18))
    pts = [(x1 + dx * i / (n - 1), y1 + dy * i / (n - 1)) for i in range(n)]
    # rails
    for off in (-3, 4):
        d.line([(px, py + off) for px, py in pts], fill=(112, 80, 51, 255), width=2)
    for px, py in pts:
        d.rectangle([px - 1, py - 6, px + 1, py + 5], fill=(86, 59, 38, 255))
        d.point((px, py - 6), fill=(142, 108, 70, 255))


def training_dummy(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    shadow(im, x + 2, y - 1, 10, 3, 50)
    d.rectangle([x - 1, y - 26, x + 1, y], fill=(95, 66, 42, 255))
    d.rectangle([x - 9, y - 22, x + 9, y - 19], fill=(105, 74, 46, 255))
    d.ellipse([x - 7, y - 34, x + 7, y - 18], fill=(196, 168, 106, 255))
    d.ellipse([x - 5, y - 31, x + 5, y - 20], fill=(214, 187, 124, 255))
    d.line([(x - 3, y - 30), (x + 3, y - 20)], fill=(150, 118, 72, 255))
    d.line([(x + 3, y - 30), (x - 3, y - 20)], fill=(150, 118, 72, 255))
    d.rectangle([x - 6, y - 18, x + 6, y - 4], fill=(182, 150, 94, 255))
    d.line([(x - 6, y - 14), (x + 6, y - 10)], fill=(140, 108, 66, 255))


def lantern_post(im, x, y, light_on=True):
    paste(im, assets["lantern"], x, y, anchor="bottom")
    if light_on:
        glow(im, x, y - 38, 26, GLOW, 120)


def glow(im, x, y, r, color=GLOW, a=130):
    r = max(1, int(r))
    g = assets["glow"].resize((r * 2, r * 2), Image.BILINEAR)
    tinted = Image.new("RGBA", g.size, color + (255,))
    rgb = ImageChops.multiply(g.convert("RGB"), tinted.convert("RGB")).convert("RGBA")
    rgb.putalpha(g.getchannel("A").point(lambda v: int(v * a / 255)))
    im.alpha_composite(rgb, (int(x - r), int(y - r)))


def campfire(im, x, y, scale=2):
    shadow(im, x, y - 2, 18 * scale / 2, 5, 70)
    d = ImageDraw.Draw(im, "RGBA")
    # stone ring
    for i in range(9):
        ang = i / 9 * math.tau
        sx = x + math.cos(ang) * 17 * scale / 2
        sy = y + math.sin(ang) * 8 * scale / 2
        d.ellipse([sx - 3, sy - 2, sx + 3, sy + 2], fill=random.choice([STONE, STONE_DARK, (132, 124, 106)]) + (255,))
    # logs
    d.line([(x - 12, y - 2), (x + 12, y - 8)], fill=(77, 52, 35, 255), width=5)
    d.line([(x - 11, y - 8), (x + 10, y - 1)], fill=(92, 63, 42, 255), width=5)
    flame = crop_cell(assets["campfire"], 0, 0, 32, 32)
    paste(im, flame, x, y - 2, scale=scale, anchor="center")
    glow(im, x, y - 18 * scale / 2, 40 * scale / 2, (255, 150, 60), 150)
    smoke(im, x + 8, y - 34, 18, 7, 46)


def maypole(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    shadow(im, x + 2, y, 12, 4, 55)
    top = y - 72
    d.rectangle([x - 1, top, x + 1, y], fill=(98, 69, 44, 255))
    d.rectangle([x - 2, top - 3, x + 2, top], fill=(126, 92, 58, 255))
    # hanging ribbons / garlands
    for i, col in enumerate(RIBBON):
        pts = []
        for k in range(12):
            t = k / 11
            px = x + math.sin(t * 2.2 + i * 1.9) * (10 + i * 2) + (t - 0.5) * (8 + i * 6)
            py = top + 6 + t * 48
            pts.append((px, py))
        d.line(pts, fill=col + (255,), width=2, joint="curve")
    # small pennants
    for i, col in enumerate([(190, 92, 66), (218, 166, 74), (226, 211, 164), (142, 74, 62)]):
        px = x - 2 + i * 1.5
        py = top + 4 + i * 7
        d.polygon([(px, py), (px + 9, py + 3), (px, py + 6)], fill=col + (255,))
    # wreath at base
    d.ellipse([x - 13, y - 6, x + 13, y + 6], fill=(64, 86, 56, 255))
    d.ellipse([x - 9, y - 4, x + 9, y + 4], fill=(122, 141, 65, 255))
    for i in range(7):
        ang = i / 7 * math.tau
        px = x + math.cos(ang) * 11
        py = y + math.sin(ang) * 5
        d.ellipse([px - 2, py - 1, px + 2, py + 1], fill=(206, 144, 66, 255))


def festival_stall(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    shadow(im, x + 2, y, 28, 6, 55)
    # table
    d.rectangle([x - 24, y - 20, x + 24, y - 12], fill=(108, 76, 48, 255))
    d.rectangle([x - 22, y - 12, x + 22, y - 2], fill=(88, 61, 40, 255))
    for px in (x - 21, x + 17):
        d.rectangle([px, y - 4, px + 3, y + 4], fill=(72, 50, 34, 255))
    # pumpkins, corn, tomatoes
    for i in range(3):
        cell = crop_cell(assets["pumpkin"], i, 0, 16, 32)
        paste(im, cell, x - 18 + i * 12, y - 20, scale=0.7, anchor="bottom")
    for i in range(2):
        cell = crop_cell(assets["corn"], i + 1, 0, 16, 32)
        paste(im, cell, x + 8 + i * 10, y - 20, scale=0.7, anchor="bottom")
    d.rectangle([x - 26, y + 3, x - 12, y + 14], fill=(124, 88, 56, 255))
    d.rectangle([x - 26, y + 3, x - 12, y + 6], fill=(150, 110, 70, 255))


def firewood(im, x, y, w=26, rows=3):
    d = ImageDraw.Draw(im, "RGBA")
    shadow(im, x + 2, y, w * 0.55, 4, 50)
    for r in range(rows):
        yy = y - 5 - r * 6
        for i in range(3):
            xx = x - w / 2 + 3 + i * (w - 6) / 3
            d.rectangle([xx, yy - 4, xx + 7, yy], fill=(94, 65, 42, 255), outline=(63, 43, 28, 255))
            d.ellipse([xx + 1, yy - 3, xx + 6, yy - 1], fill=(132, 96, 62, 255))
            d.line([(xx + 2, yy - 3), (xx + 5, yy - 1)], fill=(103, 73, 48, 255))


def hay_bale(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    shadow(im, x + 2, y, 13, 4, 45)
    d.rounded_rectangle([x - 12, y - 15, x + 12, y], radius=3, fill=(187, 154, 82, 255))
    d.rounded_rectangle([x - 11, y - 14, x + 8, y - 3], radius=3, fill=(205, 173, 99, 255))
    for yy in (y - 10, y - 6):
        d.line([(x - 10, yy), (x + 10, yy)], fill=(151, 119, 62, 255))
    d.line([(x - 2, y - 15), (x - 2, y)], fill=(158, 126, 66, 255))


def scarecrow(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    shadow(im, x + 2, y, 9, 3, 45)
    d.rectangle([x - 1, y - 30, x + 1, y], fill=(97, 68, 44, 255))
    d.rectangle([x - 12, y - 24, x + 12, y - 21], fill=(105, 75, 48, 255))
    d.rectangle([x - 7, y - 25, x + 7, y - 8], fill=(168, 139, 86, 255))
    d.rectangle([x - 8, y - 26, x + 8, y - 23], fill=(140, 109, 66, 255))
    d.line([(x - 4, y - 22), (x + 4, y - 10)], fill=(124, 92, 58, 255))
    d.line([(x + 4, y - 22), (x - 4, y - 10)], fill=(124, 92, 58, 255))
    d.ellipse([x - 6, y - 38, x + 6, y - 26], fill=(204, 179, 118, 255))
    d.ellipse([x - 4, y - 36, x + 4, y - 28], fill=(221, 197, 139, 255))
    d.point((x - 2, y - 33), fill=(70, 55, 40, 255))
    d.point((x + 2, y - 33), fill=(70, 55, 40, 255))
    d.polygon([(x - 10, y - 38), (x, y - 45), (x + 10, y - 38)], fill=(150, 112, 66, 255))
    # straw sticking out
    for i in range(3):
        d.line([(x - 8 - i * 2, y - 24), (x - 12 - i * 2, y - 21)], fill=(210, 180, 104, 255))
        d.line([(x + 8 + i * 2, y - 24), (x + 12 + i * 2, y - 21)], fill=(210, 180, 104, 255))


def bench(im, x, y, w=22):
    d = ImageDraw.Draw(im, "RGBA")
    shadow(im, x + 2, y, w * 0.55, 3, 45)
    d.rectangle([x - w // 2, y - 8, x + w // 2, y - 5], fill=(118, 85, 54, 255))
    d.rectangle([x - w // 2 + 1, y - 5, x + w // 2 - 1, y - 3], fill=(88, 62, 40, 255))
    d.rectangle([x - w // 2 + 2, y - 8, x - w // 2 + 4, y], fill=(80, 56, 37, 255))
    d.rectangle([x + w // 2 - 4, y - 8, x + w // 2 - 2, y], fill=(80, 56, 37, 255))


def trestle_table(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    shadow(im, x + 2, y, 16, 4, 45)
    d.rectangle([x - 17, y - 12, x + 17, y - 9], fill=(132, 96, 61, 255))
    for px in (x - 14, x + 11):
        d.rectangle([px, y - 9, px + 3, y + 1], fill=(92, 65, 42, 255))
    # bowls / bread
    for i in range(3):
        d.ellipse([x - 13 + i * 10, y - 16, x - 5 + i * 10, y - 11], fill=(184, 144, 90, 255))
        d.ellipse([x - 12 + i * 10, y - 15, x - 6 + i * 10, y - 12], fill=(224, 194, 132, 255))


def handcart(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    shadow(im, x + 2, y, 17, 4, 50)
    d.rectangle([x - 14, y - 16, x + 12, y - 8], fill=(118, 84, 53, 255))
    d.rectangle([x - 12, y - 14, x + 10, y - 9], fill=(149, 112, 71, 255))
    d.line([(x + 12, y - 12), (x + 22, y - 16)], fill=(96, 68, 44, 255), width=2)
    for wx in (x - 9, x + 8):
        d.ellipse([wx - 4, y - 5, wx + 4, y + 3], fill=(74, 52, 35, 255))
        d.ellipse([wx - 2, y - 3, wx + 2, y + 1], fill=(122, 92, 60, 255))
    for i in range(3):
        cell = crop_cell(assets["pumpkin"], i, 0, 16, 32)
        paste(im, cell, x - 8 + i * 8, y - 16, scale=0.65, anchor="bottom")


def sack(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse([x - 5, y - 12, x + 5, y], fill=(176, 148, 98, 255))
    d.rectangle([x - 2, y - 15, x + 2, y - 10], fill=(150, 123, 80, 255))
    d.line([(x - 4, y - 4), (x + 4, y - 4)], fill=(140, 115, 76, 255))


def crop_field(im, x, y, w, h, kind="corn", rows=3, crop_scale=0.72):
    d = ImageDraw.Draw(im, "RGBA")
    # softer, grass-adjacent tilled soil with a broken edge
    d.rounded_rectangle([x, y, x + w, y + h], radius=5, fill=(132, 110, 82, 255))
    d.rounded_rectangle([x + 2, y + 2, x + w - 2, y + h - 2], radius=4, fill=(141, 119, 90, 255))
    for _ in range(14):
        ex = x + random.randint(-2, w - 2)
        ey = y + random.choice([0, h - 3, random.randint(0, h - 3)])
        d.ellipse([ex, ey, ex + random.randint(3, 9), ey + 3], fill=GRASS_DARK + (180,))
    for r in range(rows):
        yy = y + 8 + r * (h - 12) / max(1, rows - 1)
        d.line([(x + 4, yy + 4), (x + w - 4, yy + 4)], fill=(117, 98, 73, 255), width=2)
        n = max(2, int((w - 10) / 14))
        for i in range(n):
            cell = crop_cell(assets[kind], i % 4, 0, 16, 32)
            paste(im, cell, x + 8 + i * (w - 12) / max(1, n - 1), yy, scale=crop_scale, anchor="bottom")
    # weeds reclaiming the corners
    for _ in range(5):
        wx = x + random.randint(0, w)
        wy = y + random.randint(0, h)
        cell = crop_cell(assets["deco"], random.randint(0, 3), 0, 16, 16)
        paste(im, cell, wx, wy, anchor="center", tint=(196, 204, 176))


def well(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    shadow(im, x + 2, y, 17, 5, 50)
    d.ellipse([x - 15, y - 8, x + 15, y + 4], fill=(113, 106, 92, 255))
    d.ellipse([x - 12, y - 7, x + 12, y + 1], fill=(73, 70, 63, 255))
    d.ellipse([x - 9, y - 6, x + 9, y - 1], fill=(45, 64, 62, 255))
    for px in (x - 13, x + 10):
        d.rectangle([px, y - 30, px + 3, y - 4], fill=(92, 64, 42, 255))
    d.rectangle([x - 15, y - 31, x + 15, y - 28], fill=(112, 80, 52, 255))
    d.polygon([(x - 18, y - 29), (x, y - 40), (x + 18, y - 29)], fill=(70, 48, 33, 255))
    d.polygon([(x - 16, y - 29), (x, y - 38), (x + 16, y - 29)], fill=(83, 58, 40, 255))
    d.line([(x, y - 28), (x, y - 12)], fill=(158, 140, 108, 255))
    d.rectangle([x - 3, y - 12, x + 3, y - 7], fill=(118, 86, 54, 255))
    d.rectangle([x - 2, y - 11, x + 2, y - 8], fill=(60, 48, 36, 255))


def orchard_tree(im, x, y, h=46, seed=0):
    rnd = random.Random(seed)
    d = ImageDraw.Draw(im, "RGBA")
    shadow(im, x + 2, y, 15, 4, 44)
    d.rectangle([x - 2, y - 18, x + 2, y], fill=(86, 62, 41, 255))
    d.line([(x - 1, y - 16), (x - 7, y - 24)], fill=(86, 62, 41, 255), width=1)
    d.line([(x + 1, y - 15), (x + 7, y - 22)], fill=(86, 62, 41, 255), width=1)
    cy = y - h * 0.62
    lobes = [(-6, 1, 0.9), (6, 0, 0.85), (0, -4, 0.95)]
    for lx, ly, s in lobes:
        r = int(16 * s)
        ox = x + lx + rnd.randint(-2, 2)
        oy = cy + ly + rnd.randint(-2, 2)
        d.ellipse([ox - r, oy - r * 0.82, ox + r, oy + r * 0.82], fill=(70, 92, 60, 255))
        d.ellipse([ox - r + 2, oy - r * 0.82 + 2, ox + r - 2, oy + r * 0.82 - 3], fill=(85, 110, 71, 255))
    d.ellipse([x - 9, cy - 8, x + 2, cy + 2], fill=(108, 134, 88, 255))
    d.ellipse([x - 12, cy + 2, x - 4, cy + 8], fill=(60, 80, 53, 255))
    # apples
    for _ in range(rnd.randint(2, 5)):
        ax = x + rnd.randint(-12, 12)
        ay = cy + rnd.randint(-7, 9)
        d.rectangle([ax, ay, ax + 1, ay + 1], fill=(184, 84, 56, 255))
        d.point((ax, ay - 1), fill=(214, 122, 78, 255))


def elder_fir(im, x, y, h=112, w=76):
    fir(im, x, y, h, w)
    d = ImageDraw.Draw(im, "RGBA")
    # stone ring around the trunk
    for i in range(10):
        ang = i / 10 * math.tau
        sx = x + MX + math.cos(ang) * 20
        sy = y + MY + math.sin(ang) * 9
        d.ellipse([sx - 3, sy - 2, sx + 3, sy + 2], fill=random.choice([STONE, STONE_DARK]) + (255,))
    # ribbons tied to the lower branches
    for i, col in enumerate(RIBBON):
        pts = []
        for k in range(9):
            t = k / 8
            px = x + MX + math.sin(t * 2.6 + i * 2.0) * (9 + i * 3) + (t - 0.5) * (10 + i * 8)
            py = y + MY - h * 0.52 + t * 34
            pts.append((px, py))
        d.line(pts, fill=col + (255,), width=2, joint="curve")
    # harvest lanterns hanging in the canopy
    for lx, ly in [(-18, -62), (10, -74), (24, -54), (-6, -46), (17, -38)]:
        px, py = x + MX + lx, y + MY + ly
        d.rectangle([px - 2, py - 3, px + 2, py + 3], fill=(212, 154, 78, 255))
        d.point((px, py), fill=(255, 220, 140, 255))
        glow(im, px, py, 8, (255, 180, 88), 90)


def weapon_rack(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle([x - 12, y - 22, x - 10, y], fill=(91, 65, 43, 255))
    d.rectangle([x + 10, y - 22, x + 12, y], fill=(91, 65, 43, 255))
    d.rectangle([x - 12, y - 20, x + 12, y - 17], fill=(110, 80, 52, 255))
    for i, ox in enumerate([-7, 0, 7]):
        d.line([(x + ox, y - 18), (x + ox, y - 32)], fill=(146, 137, 122, 255), width=1)
        d.polygon([(x + ox - 2, y - 32), (x + ox + 2, y - 32), (x + ox, y - 36)], fill=(176, 170, 154, 255))


def laundry(im, x1, y1, x2, y2):
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle([x1 - 1, y1, x1 + 1, y1 + 26], fill=(97, 69, 45, 255))
    d.rectangle([x2 - 1, y2, x2 + 1, y2 + 26], fill=(97, 69, 45, 255))
    d.line([(x1, y1 + 2), (x2, y2 + 2)], fill=(170, 154, 124, 255))
    cols = [(198, 186, 158), (176, 194, 196), (206, 178, 148)]
    for i, col in enumerate(cols):
        px = x1 + (x2 - x1) * (0.25 + i * 0.22)
        py = y1 + (y2 - y1) * (0.25 + i * 0.22)
        d.rectangle([px - 4, py + 2, px + 4, py + 12], fill=col + (255,))


def kitchen_garden(im, x, y, w, h):
    d = ImageDraw.Draw(im, "RGBA")
    d.rounded_rectangle([x, y, x + w, y + h], radius=4, fill=(126, 105, 79, 255))
    d.rounded_rectangle([x + 2, y + 2, x + w - 2, y + h - 2], radius=3, fill=(136, 114, 86, 255))
    rows = 3
    for r in range(rows):
        yy = y + 8 + r * (h - 14) / (rows - 1)
        d.line([(x + 4, yy + 3), (x + w - 4, yy + 3)], fill=(112, 92, 68, 255), width=1)
        n = max(3, int((w - 10) / 12))
        for i in range(n):
            px = x + 7 + i * (w - 14) / (n - 1)
            # a leafy little kitchen plant with a coloured fruit
            d.ellipse([px - 3, yy - 4, px + 3, yy + 1], fill=(74, 102, 58, 255))
            d.ellipse([px - 2, yy - 4, px + 2, yy - 1], fill=(98, 128, 72, 255))
            d.line([(px, yy), (px, yy + 2)], fill=(72, 96, 54, 255))
            if (i + r) % 3 == 0:
                d.ellipse([px - 1, yy - 1, px + 1, yy + 1], fill=(202, 116, 64, 255))
            elif (i + r) % 3 == 1:
                d.ellipse([px - 1, yy - 1, px + 1, yy + 1], fill=(188, 82, 62, 255))
            else:
                d.ellipse([px - 1, yy - 2, px + 1, yy], fill=(220, 178, 82, 255))
    # a pair of sunflowers at the sunny corner
    for sx, sy in [(x + 8, y + h - 4), (x + w - 10, y + h - 6)]:
        d.line([(sx, sy), (sx, sy - 8)], fill=(78, 103, 55, 255))
        d.ellipse([sx - 3, sy - 12, sx + 3, sy - 8], fill=(222, 174, 66, 255))
        d.ellipse([sx - 1, sy - 11, sx + 1, sy - 9], fill=(126, 80, 38, 255))


def chicken(im, x, y, tint=(226, 218, 196)):
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse([x - 3, y - 6, x + 3, y], fill=tint + (255,))
    d.ellipse([x + 1, y - 9, x + 5, y - 5], fill=tint + (255,))
    d.point((x + 5, y - 8), fill=(208, 140, 62, 255))
    d.line([(x - 1, y), (x - 1, y + 2)], fill=(170, 118, 62, 255))
    d.line([(x + 2, y), (x + 2, y + 2)], fill=(170, 118, 62, 255))
    d.point((x + 3, y - 9), fill=(188, 84, 60, 255))


def notice_board(im, x, y):
    d = ImageDraw.Draw(im, "RGBA")
    shadow(im, x + 1, y, 12, 3, 40)
    d.rectangle([x - 10, y - 26, x - 8, y], fill=(90, 62, 40, 255))
    d.rectangle([x + 8, y - 26, x + 10, y], fill=(90, 62, 40, 255))
    d.rectangle([x - 13, y - 28, x + 13, y - 12], fill=(112, 80, 52, 255), outline=(63, 43, 29, 255))
    for i in range(3):
        d.rectangle([x - 10 + i * 7, y - 25, x - 6 + i * 7, y - 17], fill=(224, 212, 180, 255))
    d.rectangle([x - 10, y - 15, x + 8, y - 13], fill=(224, 212, 180, 255))


HOUSE_RECTS = [
    (92, 196, 156, 96),     # player
    (300, 150, 170, 91),    # gareth
    (360, 374, 150, 90),    # blacksmith
    (650, 160, 178, 96),    # shop
]


def flower_bed(im, x, y, w):
    d = ImageDraw.Draw(im, "RGBA")
    d.rounded_rectangle([x, y, x + w, y + 5], radius=2, fill=(84, 93, 56, 255))
    for i in range(max(2, w // 6)):
        fx = x + 3 + i * 6
        d.point((fx, y + 2), fill=(196, 110, 82, 255))
        d.point((fx + 2, y + 1), fill=(226, 190, 116, 255))
        d.point((fx + 1, y + 3), fill=(238, 232, 208, 255))


def north_gate(im, gx, gy, label):
    d = ImageDraw.Draw(im, "RGBA")
    for ox in (-26, 22):
        d.rectangle([gx + ox, gy - 26, gx + ox + 4, gy + 6], fill=(96, 66, 42, 255))
        d.rectangle([gx + ox - 1, gy - 28, gx + ox + 5, gy - 24], fill=(70, 47, 30, 255))
    d.rectangle([gx - 30, gy - 31, gx + 30, gy - 26], fill=(80, 54, 35, 255))
    d.polygon([(gx - 34, gy - 31), (gx, gy - 44), (gx + 34, gy - 31)], fill=(63, 43, 29, 255))
    d.line([(gx, gy - 43), (gx, gy - 31)], fill=(43, 29, 20, 255), width=1)
    d.rectangle([gx - 18, gy - 23, gx + 18, gy - 10], fill=(112, 78, 50, 255), outline=(60, 42, 28, 255))
    add_text(im, (gx, gy - 16), label, size=8, color=(240, 216, 164), outline=(52, 37, 25), anchor="mm")
    for ox in (-32, 32):
        d.rectangle([gx + ox - 1, gy - 20, gx + ox + 1, gy + 4], fill=(84, 59, 39, 255))
        d.rectangle([gx + ox - 3, gy - 23, gx + ox + 3, gy - 18], fill=(214, 168, 92, 255))
        glow(im, gx + ox, gy - 21, 10, GLOW, 90)


def east_gate(im, gx, gy, label):
    d = ImageDraw.Draw(im, "RGBA")
    for ox in (-30, 26):
        d.rectangle([gx + ox, gy - 36, gx + ox + 5, gy + 6], fill=(96, 66, 42, 255))
        d.rectangle([gx + ox - 1, gy - 38, gx + ox + 6, gy - 33], fill=(70, 47, 30, 255))
    d.rectangle([gx - 35, gy - 41, gx + 36, gy - 35], fill=(80, 54, 35, 255))
    d.polygon([(gx - 39, gy - 41), (gx, gy - 55), (gx + 40, gy - 41)], fill=(63, 43, 29, 255))
    d.line([(gx, gy - 54), (gx, gy - 41)], fill=(43, 29, 20, 255), width=1)
    # open wooden doors swung back
    d.polygon([(gx - 28, gy - 32), (gx - 44, gy - 22), (gx - 44, gy + 2), (gx - 28, gy - 6)], fill=(118, 82, 52, 255))
    d.polygon([(gx + 27, gy - 32), (gx + 43, gy - 22), (gx + 43, gy + 2), (gx + 27, gy - 6)], fill=(118, 82, 52, 255))
    d.rectangle([gx - 22, gy - 30, gx + 22, gy - 15], fill=(120, 84, 54, 255), outline=(60, 42, 28, 255))
    add_text(im, (gx, gy - 22), label, size=9, color=(242, 204, 126), outline=(52, 37, 25), anchor="mm")
    for ox in (-40, 40):
        d.rectangle([gx + ox - 1, gy - 22, gx + ox + 1, gy + 4], fill=(84, 59, 39, 255))
        d.rectangle([gx + ox - 3, gy - 25, gx + ox + 3, gy - 20], fill=(214, 168, 92, 255))
        glow(im, gx + ox, gy - 23, 10, GLOW, 90)


def village_scene(im):
    house_rects = HOUSE_RECTS

    # ---- boundary foliage behind everything
    tree_bases = fringe_boundary(im)

    # ================= village fields, yards and gardens =================
    # North-west orchard, framed by a rail fence.
    for i, (ox, oy) in enumerate([(58, 130), (102, 121), (146, 131), (190, 120), (234, 129)]):
        orchard_tree(im, P(ox, oy)[0], P(ox, oy)[1], h=42 + (i % 3) * 5, seed=11 + i)
    fence(im, *P(28, 152), *P(258, 152))
    fence(im, *P(28, 96), *P(28, 152))
    hay_bale(im, P(88, 144)[0], P(88, 144)[1])
    hay_bale(im, P(212, 146)[0], P(212, 146)[1])
    sack(im, P(44, 144)[0], P(44, 144)[1])

    # North-east orchard and hay yard.
    for i, (ox, oy) in enumerate([(624, 122), (670, 112), (716, 123), (762, 113), (808, 121)]):
        orchard_tree(im, P(ox, oy)[0], P(ox, oy)[1], h=42 + (i % 3) * 6, seed=31 + i)
    fence(im, *P(604, 140), *P(838, 140))
    hay_bale(im, P(856, 146)[0], P(856, 146)[1])
    hay_bale(im, P(878, 146)[0], P(878, 146)[1])
    hay_bale(im, P(866, 132)[0], P(866, 132)[1])

    # Player's fenced kitchen garden, south-west of the cottage.
    kitchen_garden(im, *P(22, 302), 68, 48)
    fence(im, *P(18, 356), *P(94, 356))
    fence(im, *P(18, 296), *P(18, 356))
    fence(im, *P(94, 296), *P(94, 356))
    paste(im, assets["barrel"], *P(18, 292), anchor="bottom")

    # Gareth's dooryard: low fences flank the path, flower beds at the wall.
    fence(im, *P(300, 292), *P(336, 292))
    fence(im, *P(434, 292), *P(470, 292))
    fence(im, *P(300, 262), *P(300, 292))
    fence(im, *P(470, 262), *P(470, 292))
    d = ImageDraw.Draw(im, "RGBA")
    for fx in range(306, 468, 12):
        if 372 < fx < 398:
            continue
        d.ellipse([P(fx, 250)[0] - 4, P(fx, 250)[1] - 1, P(fx, 250)[0] + 4, P(fx, 250)[1] + 3], fill=(74, 96, 58, 255))
        d.point(P(fx - 2, 249), fill=(196, 110, 82, 255))
        d.point(P(fx + 1, 249), fill=(226, 190, 116, 255))
    bench(im, P(322, 284)[0], P(322, 284)[1])
    bench(im, P(448, 284)[0], P(448, 284)[1])

    # Shop's produce garden to the east and farm yard.
    crop_field(im, *P(844, 182), 48, 46, "corn", 3, crop_scale=0.62)
    fence(im, *P(838, 234), *P(898, 234))
    fence(im, *P(838, 176), *P(898, 176))
    fence(im, *P(898, 176), *P(898, 234))
    fence(im, *P(838, 176), *P(838, 234))
    handcart(im, P(824, 326)[0], P(824, 326)[1])
    sack(im, P(850, 310)[0], P(850, 310)[1])
    sack(im, P(864, 312)[0], P(864, 312)[1])

    # South-west crop plots with a scarecrow, split by a grass path.
    crop_field(im, *P(42, 422), 70, 56, "corn", 3, crop_scale=0.64)
    crop_field(im, *P(136, 426), 78, 60, "pumpkin", 3, crop_scale=0.64)
    fence(im, *P(32, 416), *P(32, 486))
    fence(im, *P(32, 486), *P(122, 486))
    fence(im, *P(122, 486), *P(122, 416))
    fence(im, *P(32, 416), *P(122, 416))
    fence(im, *P(128, 420), *P(128, 494))
    fence(im, *P(128, 494), *P(230, 494))
    fence(im, *P(230, 494), *P(230, 420))
    fence(im, *P(128, 420), *P(230, 420))
    scarecrow(im, P(125, 432)[0], P(125, 432)[1])
    hay_bale(im, P(252, 456)[0], P(252, 456)[1])
    hay_bale(im, P(252, 474)[0], P(252, 474)[1])
    hay_bale(im, P(266, 466)[0], P(266, 466)[1])

    # South-east orchard / hay yard.
    for i, (ox, oy) in enumerate([(714, 430), (756, 447), (798, 429), (840, 446)]):
        orchard_tree(im, P(ox, oy)[0], P(ox, oy)[1], h=42 + (i % 3) * 5, seed=51 + i)
    hay_bale(im, P(736, 470)[0], P(736, 470)[1])
    hay_bale(im, P(752, 470)[0], P(752, 470)[1])
    sack(im, P(700, 458)[0], P(700, 458)[1])

    # ================= buildings =================
    # Player house: modest plaster cottage, porch, flower boxes, woodshed.
    cottage(im, *P(92, 196), 156, 96, label="主角住宅", cfg={"door_shift": -2})
    add_chimney(im, *P(210, 202), 14, 38, smoke_at=(P(217, 200)))
    d = ImageDraw.Draw(im, "RGBA")
    d.polygon([(P(250, 246)[0], P(250, 246)[1]), (P(294, 252)[0], P(294, 252)[1]),
               (P(294, 292)[0], P(294, 292)[1]), (P(250, 286)[0], P(250, 286)[1])], fill=(94, 66, 44, 255))
    d.polygon([(P(248, 246)[0], P(248, 246)[1]), (P(272, 232)[0], P(272, 232)[1]),
               (P(296, 243)[0], P(296, 243)[1]), (P(272, 258)[0], P(272, 258)[1])], fill=(72, 50, 35, 255))
    firewood(im, P(270, 288)[0], P(270, 288)[1], 30, 4)
    paste(im, assets["barrel"], *P(78, 292), anchor="bottom")
    lantern_post(im, P(246, 306)[0], P(246, 306)[1])
    bench(im, P(110, 302)[0], P(110, 302)[1])
    chicken(im, *P(102, 366))
    chicken(im, *P(114, 370), tint=(206, 186, 156))
    chicken(im, *P(94, 372))

    # Gareth's hall: larger, stone porch, banners, lanterns.
    cottage(im, *P(300, 150), 170, 91, label="加雷斯宅", cfg={
        "roof_cols": ((78, 54, 40), (55, 38, 28), (103, 74, 51)),
        "wall": (206, 184, 145),
        "door_shift": 0,
    })
    add_chimney(im, *P(438, 158), 15, 38, smoke_at=(P(446, 156)))
    for bx in (P(306, 252)[0], P(458, 252)[0]):
        d = ImageDraw.Draw(im, "RGBA")
        d.rectangle([bx - 1, P(306, 252)[1] - 52, bx + 1, P(306, 252)[1]], fill=(88, 61, 40, 255))
        paste(im, assets["banner"], bx, P(306, 252)[1] - 50, anchor="top")
    glow(im, P(320, 230)[0], P(320, 230)[1], 26, GLOW, 110)
    glow(im, P(444, 230)[0], P(444, 230)[1], 26, GLOW, 95)
    d = ImageDraw.Draw(im, "RGBA")
    for px in (P(368, 244)[0], P(402, 244)[0]):
        d.rectangle([px - 3, P(368, 244)[1] - 20, px + 3, P(368, 244)[1]], fill=(133, 126, 110, 255))
        d.rectangle([px - 4, P(368, 244)[1] - 22, px + 4, P(368, 244)[1] - 18], fill=(158, 150, 132, 255))
    d.rectangle([P(364, 246)[0], P(364, 246)[1], P(408, 246)[0], P(408, 246)[1] + 3], fill=(147, 140, 122, 255))
    flower_bed(im, P(338, 242)[0], P(338, 242)[1], 24)
    flower_bed(im, P(412, 242)[0], P(412, 242)[1], 24)

    # Blacksmith: sooty open workshop, glowing hearth, working yard.
    cottage(im, *P(360, 374), 150, 90, label="", cfg={
        "roof_cols": ((62, 45, 35), (43, 31, 24), (84, 61, 43)),
        "wall": (175, 155, 120),
        "right_lit": False,
    })
    forge_front(im, *P(360, 374), 150, 90, int(90 * 0.46))
    sign_plaque(im, P(435, 374)[0], P(435, 374)[1] + 4, "铁匠铺", w=44)
    add_chimney(im, *P(486, 382), 16, 36, smoke_at=(P(494, 380)))
    glow(im, P(486, 438)[0], P(486, 438)[1], 34, (255, 142, 54), 170)
    weapon_rack(im, P(520, 404)[0], P(520, 404)[1])
    firewood(im, P(338, 458)[0], P(338, 458)[1], 28, 4)
    paste(im, assets["barrel"], *P(528, 462), anchor="bottom")
    paste(im, assets["crate"], *P(346, 462), anchor="bottom")
    d = ImageDraw.Draw(im, "RGBA")
    for i in range(12):
        cx = P(498 + (i % 4) * 4, 450 + (i // 4) * 3)[0]
        cy = P(498 + (i % 4) * 4, 450 + (i // 4) * 3)[1]
        d.ellipse([cx, cy, cx + 5, cy + 4], fill=(48, 45, 42, 255))
    hay_bale(im, P(560, 470)[0], P(560, 470)[1])

    # Village shop: awning, produce, sacks, hanging sign.
    cottage(im, *P(650, 160), 178, 96, label="", cfg={
        "roof_cols": ((80, 58, 42), (56, 40, 30), (108, 80, 56)),
        "wall": (216, 194, 154),
        "window_y": 70,
    })
    shop_front(im, *P(650, 160), 178, 96, int(96 * 0.46))
    sign_plaque(im, P(739, 160)[0], P(739, 160)[1] + 49, "村庄商店", w=48)
    add_chimney(im, *P(806, 168), 14, 38, smoke_at=(P(814, 166)))
    paste(im, assets["barrel"], *P(644, 268), anchor="bottom")
    paste(im, assets["crate"], *P(630, 276), anchor="bottom")
    paste(im, assets["crate"], *P(866, 272), anchor="bottom")
    sack(im, P(884, 268)[0], P(884, 268)[1])
    sack(im, P(896, 262)[0], P(896, 262)[1])
    chicken(im, *P(816, 306))
    chicken(im, *P(806, 312), tint=(206, 186, 156))
    notice_board(im, P(470, 332)[0], P(470, 332)[1])

    # Village green between the houses: a shade tree, bench and flowers.
    fir(im, P(268, 398)[0], P(268, 398)[1], 76, 50)
    bench(im, P(306, 404)[0], P(306, 404)[1], 22)
    flower_bed(im, P(248, 404)[0], P(248, 404)[1], 20)
    birch(im, "birch_e", P(120, 406)[0], P(120, 406)[1], 0.9)

    # ================= central plaza =================
    # Broad packed-earth festival ground, lighter than the road, ringed with
    # flat stones so the plaza reads as a place rather than a wide road.
    cx, cy = P(584, 306)
    plaza_layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    pd = ImageDraw.Draw(plaza_layer)
    pd.ellipse([cx - 98, cy - 56, cx + 98, cy + 56], fill=(168, 138, 102, 46))
    pd.ellipse([cx - 86, cy - 48, cx + 86, cy + 48], fill=(176, 146, 108, 34))
    im.alpha_composite(plaza_layer)
    d = ImageDraw.Draw(im, "RGBA")
    for i in range(30):
        ang = i / 30 * math.tau
        if random.random() < 0.30:
            continue
        sx = cx + math.cos(ang) * 92
        sy = cy + math.sin(ang) * 52
        d.ellipse([sx - 3, sy - 2, sx + 3, sy + 2], fill=random.choice([(139, 129, 108), (122, 113, 96), (154, 143, 120)]) + (255,))
    # worn flagstones at the four entries
    for (fx, fy, n) in [(-76, 0, 3), (76, 0, 3), (0, 40, 2), (0, -40, 2)]:
        for k in range(n):
            px = cx + fx + (k - (n - 1) / 2) * 9 * (1 if fy == 0 else 0)
            py = cy + fy + (k - (n - 1) / 2) * 7 * (1 if fx == 0 else 0)
            d.ellipse([px - 5, py - 3, px + 5, py + 3], fill=(151, 139, 116, 255))
            d.ellipse([px - 4, py - 2, px + 4, py + 1], fill=(170, 158, 133, 255))

    # The village's namesake old grey fir, dressed for the harvest festival.
    # It frames the south edge of the plaza without covering the fire.
    elder_fir(im, *P(524, 384), h=100, w=70)

    # Stone kerb around the bonfire.
    d = ImageDraw.Draw(im, "RGBA")
    for i in range(12):
        ang = i / 12 * math.tau
        sx = P(584 + math.cos(ang) * 30, 306 + math.sin(ang) * 15)[0]
        sy = P(584 + math.cos(ang) * 30, 306 + math.sin(ang) * 15)[1]
        d.ellipse([sx - 3, sy - 2, sx + 3, sy + 2], fill=random.choice([STONE, STONE_DARK, (139, 130, 111)]) + (255,))
    campfire(im, *P(584, 306), scale=2)
    # A few embers drifting up from the fire.
    for _ in range(9):
        ex, ey = P(584 + random.randint(-16, 20), 286 - random.randint(6, 34))
        d.point((ex, ey), fill=(255, 186, 94, 210))

    bench(im, P(538, 332)[0], P(538, 332)[1], 22)
    bench(im, P(632, 332)[0], P(632, 332)[1], 22)
    training_dummy(im, *P(662, 318))
    trestle_table(im, *P(592, 368))
    festival_stall(im, *P(656, 368))
    for bx, by in [(P(530, 366)[0], P(530, 366)[1]), (P(704, 362)[0], P(704, 362)[1])]:
        paste(im, assets["crate"], bx, by, anchor="bottom")
        paste(im, assets["pumpkin"], bx + 9, by - 4, anchor="center")
    # offerings at the elder fir's stone ring
    paste(im, assets["pumpkin"], P(508, 418)[0], P(508, 418)[1], anchor="center")
    paste(im, assets["crate"], *P(550, 420), anchor="bottom")
    lantern_post(im, P(520, 290)[0], P(520, 290)[1])
    lantern_post(im, P(672, 290)[0], P(672, 290)[1])
    well(im, P(612, 250)[0], P(612, 250)[1])

    # Garland strung between the plaza lanterns, with harvest pennants.
    d = ImageDraw.Draw(im, "RGBA")
    line = [(P(520, 268)[0], P(520, 268)[1]), (P(598, 256)[0], P(598, 256)[1]), (P(672, 268)[0], P(672, 268)[1])]
    d.line(line, fill=(92, 66, 44, 255), width=1)
    for i in range(9):
        t = i / 8
        if t < 0.5:
            px = line[0][0] + (line[1][0] - line[0][0]) * t * 2
            py = line[0][1] + (line[1][1] - line[0][1]) * t * 2
        else:
            px = line[1][0] + (line[2][0] - line[1][0]) * (t - 0.5) * 2
            py = line[1][1] + (line[2][1] - line[1][1]) * (t - 0.5) * 2
        col = [(190, 92, 66), (218, 166, 74), (226, 211, 164)][i % 3]
        d.polygon([(px - 3, py), (px + 3, py), (px, py + 7)], fill=col + (255,))

    # The east road continues into the woods beyond the gate.
    exit_mask = Image.new("L", im.size, 0)
    ed = ImageDraw.Draw(exit_mask)
    exit_pts = [P(888, 306), P(940, 310), P(990, 316), P(1040, 320)]
    ed.line([(int(x), int(y)) for x, y in exit_pts], fill=255, width=36, joint="curve")
    for x, y in exit_pts:
        ed.ellipse([x - 18, y - 18, x + 18, y + 18], fill=255)
    paint_dirt(im, exit_mask, 17)

    # ================= gates, signs and trail markers =================
    north_gate(im, P(300, 58)[0], P(300, 58)[1], "101 神谕山径")
    east_gate(im, P(912, 318)[0], P(912, 318)[1], "110 灰鹿古道")

    d = ImageDraw.Draw(im, "RGBA")
    nx, ny = P(342, 124)
    d.rectangle([nx - 26, ny - 20, nx - 23, ny], fill=(92, 64, 42, 255))
    d.rectangle([nx + 23, ny - 20, nx + 26, ny], fill=(92, 64, 42, 255))
    d.rectangle([nx - 28, ny - 28, nx + 28, ny - 6], fill=(106, 76, 50, 255), outline=(60, 42, 28, 255), width=2)
    add_text(im, (nx, ny - 17), "灰杉村", size=12, color=(238, 216, 170), outline=(52, 37, 25), anchor="mm")
    add_text(im, (nx, ny - 9), "GRAYFIR VILLAGE", size=4, color=(198, 170, 120), outline=None, anchor="mm")

    d.ellipse([P(746, 300)[0], P(746, 300)[1], P(778, 314)[0], P(778, 314)[1]], fill=(178, 149, 101, 26))
    paste(im, assets["chest"], *P(762, 306), anchor="bottom")
    glow(im, P(762, 296)[0], P(762, 296)[1], 26, (255, 192, 90), 80)
    add_text(im, (P(762, 318)[0], P(762, 318)[1]), "新手补给", size=6, color=(236, 202, 138), outline=(48, 35, 24), anchor="mm")

    # ================= characters =================
    def char_frame(col, row=0):
        cell = crop_cell(assets["player"], col, row, 48, 48)
        bb = cell.getbbox()
        return cell.crop(bb) if bb else cell

    for cx, cy in [(168, 336), (385, 282), (686, 342), (626, 386), (462, 340)]:
        shadow(im, cx + MX + 2, cy + MY, 5, 2, 60)
    paste(im, char_frame(0), *P(168, 336), scale=0.75, anchor="bottom")
    paste(im, char_frame(0), *P(385, 282), scale=0.75, anchor="bottom", tint=(210, 198, 158))
    paste(im, char_frame(2), *P(686, 342), scale=0.75, anchor="bottom", tint=(176, 192, 210))
    paste(im, char_frame(2), *P(626, 386), scale=0.75, anchor="bottom", tint=(190, 206, 176))
    paste(im, char_frame(2), *P(462, 340), scale=0.75, anchor="bottom", tint=(206, 182, 178))

    return house_rects, tree_bases


# ---------------------------------------------------------------- post
def mist(im):
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for (x, y, rx, ry, a) in [
        (MX - 20, MY + 60, 150, 60, 24), (MX - 10, MY + 470, 170, 52, 22),
        (MX + 950, MY + 90, 120, 54, 19), (MX + 470, MY + 30, 230, 46, 14),
        (MX + 760, MY + 510, 220, 50, 17),
    ]:
        d.ellipse([x - rx, y - ry, x + rx, y + ry], fill=MIST + (a,))
    layer = layer.filter(ImageFilter.GaussianBlur(14))
    im.alpha_composite(layer)


def dust(im):
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(140):
        x = random.randint(MX, MX + WORLD_W)
        y = random.randint(MY, MY + WORLD_H)
        if random.random() < 0.6:
            d.point((x, y), fill=(246, 232, 186, random.randint(70, 140)))
        else:
            d.ellipse([x, y, x + 1, y + 1], fill=(246, 232, 186, random.randint(40, 90)))
    im.alpha_composite(layer)


def grade(im):
    rgb = im.convert("RGB")
    r, g, b = rgb.split()
    r = r.point(lambda v: min(255, int(v * 1.032)))
    g = g.point(lambda v: min(255, int(v * 1.005)))
    b = b.point(lambda v: min(255, int(v * 0.948)))
    rgb = Image.merge("RGB", (r, g, b))
    rgb = ImageEnhance.Color(rgb).enhance(0.95)
    rgb = ImageEnhance.Contrast(rgb).enhance(1.045)
    rgb = ImageEnhance.Brightness(rgb).enhance(1.0)
    # warm key light from the east
    warm = Image.new("RGBA", im.size, (0, 0, 0, 0))
    wd = ImageDraw.Draw(warm)
    wd.ellipse([CW * 0.45, -CH * 0.2, CW * 1.25, CH * 0.9], fill=(255, 208, 132, 20))
    warm = warm.filter(ImageFilter.GaussianBlur(40))
    rgb = Image.alpha_composite(rgb.convert("RGBA"), warm)
    # vignette
    vig = Image.new("L", im.size, 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse([-CW * 0.18, -CH * 0.22, CW * 1.18, CH * 1.22], fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(70))
    dark = Image.new("RGBA", im.size, (18, 16, 12, 255))
    dark.putalpha(vig.point(lambda v: int((255 - v) * 0.55)))
    rgb = Image.alpha_composite(rgb, dark)
    # fine grain
    noise = Image.effect_noise(im.size, 9).convert("L").point(lambda v: int((v - 128) * 0.10 + 128))
    grain = Image.merge("RGB", (noise, noise, noise))
    rgb = Image.blend(rgb.convert("RGB"), grain, 0.035)
    return rgb.convert("RGBA")


# ---------------------------------------------------------------- main
def main():
    im = Image.new("RGBA", (CW, CH), GRASS + (255,))
    build_ground(im)
    pm = build_paths(im)
    scatter_ground_details(im, HOUSE_RECTS, pm, [])
    village_scene(im)
    mist(im)
    dust(im)
    out = grade(im)
    world_path = os.path.join(OUT, "_world.png")
    out.save(world_path)

    play = out.crop((MX, MY, MX + WORLD_W, MY + WORLD_H))
    clean = play.resize((WORLD_W * 2, WORLD_H * 2), Image.NEAREST)
    clean.convert("RGB").save(os.path.join(OUT, "grayfir_village_concept_overview.png"))

    views = {
        "spawn": (168, 330),
        "plaza": (560, 300),
        "east": (790, 300),
    }
    for name, (cx, cy) in views.items():
        left = int(round(MX + cx - 240))
        top = int(round(MY + cy - 135))
        view = out.crop((left, top, left + 480, top + 270))
        if name != "spawn":
            # The camera follows the player; put them at the frame center so
            # every capture reads at the same gameplay scale.
            cell = crop_cell(assets["player"], 0, 0, 48, 48)
            bb = cell.getbbox()
            spr = cell.crop(bb)
            shadow(view, 242, 141, 5, 2, 60)
            paste(view, spr, 240, 141, scale=0.75, anchor="bottom")
        view = view.resize((1920, 1080), Image.NEAREST)
        view.convert("RGB").save(os.path.join(OUT, f"grayfir_village_concept_{name}.png"))
    print("concept art written to", OUT)


if __name__ == "__main__":
    main()
