"""Generate in-game reworked assets for Red Ash Coast into scenes/visual/assets/coast/."""
from __future__ import annotations

import math
import os
import random
import shutil
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import build_rework as br  # noqa: E402

OUT = os.path.join(ROOT, "scenes", "visual", "assets", "coast")
os.makedirs(OUT, exist_ok=True)
PROPS = os.path.join(ROOT, "pixel-art", "coast_details", "props")

OX, OY = 48, 32
W, H = 2304, 1760  # covers world x48..2352, y32..1792


def copy_sprites():
    # shipwreck shifted down 20px so the hull bottom touches the ground anchor
    ship = Image.open(os.path.join(HERE, "assets", "shipwreck_refined.png")).convert("RGBA")
    shifted = Image.new("RGBA", ship.size, (0, 0, 0, 0))
    shifted.alpha_composite(ship, (0, 20))
    shifted.save(os.path.join(OUT, "shipwreck_refined.png"))
    for src, dst in [
        ("lighthouse_refined.png", "lighthouse_refined.png"),
        ("keeper_hut_refined.png", "keeper_hut_refined.png"),
        ("cave_mouth_refined.png", "cave_mouth_refined.png"),
    ]:
        shutil.copyfile(os.path.join(HERE, "assets", src), os.path.join(OUT, dst))
    for name in ["bone_waypost", "rope_post", "rib_bones", "ash_drift", "salt_patch",
                 "foam_strip_a", "foam_strip_b", "obsidian_shard", "rune_slab", "dead_salt_bush"]:
        shutil.copyfile(os.path.join(PROPS, name + ".png"), os.path.join(OUT, "decor_" + name + ".png"))


def cliff_texture():
    im = Image.new("RGBA", (128, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    rng = random.Random(77)
    for t in range(8):
        x0 = t * 16
        # stratified cliff face tile (seamless-ish horizontal bands)
        d.rectangle([x0, 0, x0 + 15, 15], fill=(38, 34, 44, 255))
        bands = [(0, 2, (70, 64, 78)), (3, 5, (54, 49, 62)), (6, 8, (64, 58, 72)),
                 (9, 11, (46, 42, 54)), (12, 14, (56, 51, 64)), (15, 15, (30, 27, 36))]
        for ya, yb, col in bands:
            d.rectangle([x0, ya, x0 + 15, yb], fill=col + (255,))
        # broken strata lines
        for _ in range(3):
            yy = rng.randint(1, 14)
            xa = rng.randint(0, 10); ln = rng.randint(3, 10)
            d.line([(x0 + xa, yy), (x0 + min(15, xa + ln), yy + rng.choice([-1, 0, 1]))],
                   fill=rng.choice([(26, 23, 30), (84, 78, 92), (44, 40, 50)]))
        # vertical crack & block seam
        cx = rng.randint(3, 12)
        d.line([(x0 + cx, rng.randint(0, 4)), (x0 + cx + rng.choice([-1, 0, 1]), rng.randint(9, 15))],
               fill=(28, 25, 33))
        if rng.random() < 0.5:
            d.line([(x0 + cx + 1, 6), (x0 + cx + 1, 13)], fill=(74, 68, 82))
        # top light / bottom shade
        d.line([(x0 + 1, 0), (x0 + 14, 0)], fill=(86, 80, 94))
        d.line([(x0, 15), (x0 + 15, 15)], fill=(24, 22, 29))
        # ember/rust/bone specks
        for _ in range(rng.randint(0, 2)):
            px = x0 + rng.randint(0, 15); py = rng.randint(2, 13)
            d.point((px, py), fill=rng.choice([(96, 70, 54), (108, 100, 110), (60, 48, 42)]))
    im.save(os.path.join(OUT, "cliff_wall_refined.png"))


def rect_mask(xx, yy, x0, y0, x1, y1, feather=10.0):
    ix0 = x0 - OX; ix1 = x1 - OX; iy0 = y0 - OY; iy1 = y1 - OY
    dx = np.minimum(xx - ix0, ix1 - xx)
    dy = np.minimum(yy - iy0, iy1 - yy)
    dist = np.minimum(dx, dy)
    return np.clip(dist / feather + 0.5, 0, 1)


def blob_mask(xx, yy, cx, cy, rx, ry, feather=14.0, seed=1.3):
    wx = xx + OX; wy = yy + OY
    dx = (wx - cx) / rx; dy = (wy - cy) / ry
    ang = np.arctan2(dy, dx)
    wob = 1.0 + 0.10 * np.sin(ang * 3.0 + seed) + 0.05 * np.sin(ang * 7.0 + seed * 2.0)
    r = np.sqrt(dx * dx + dy * dy) / wob
    dist = (1.0 - r) * min(rx, ry)
    return np.clip(dist / feather + 0.5, 0, 1)


def build_ground():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    ones = np.ones((H, W), dtype=np.float32)
    rng = random.Random(404)

    def M(x0, y0, x1, y1, f=10.0):
        return rect_mask(xx, yy, x0, y0, x1, y1, f)

    STONE_PATH = [(62, 56, 52), (80, 72, 64), (100, 90, 78), (122, 110, 92), (146, 132, 110)]
    BONE_FLOOR = [(64, 56, 46), (86, 76, 60), (110, 98, 78), (134, 120, 98), (160, 144, 116)]
    WOOD_F = [(38, 27, 19), (58, 40, 26), (82, 56, 36), (108, 76, 48), (136, 98, 60)]
    SEAWEED_F = [(22, 42, 34), (32, 56, 44), (46, 74, 54), (64, 94, 64)]
    WET_SAND = [(31, 31, 32), (43, 42, 38), (57, 52, 46), (73, 65, 54), (92, 82, 67)]
    LAND_SAND = [(38, 32, 28), (52, 42, 35), (68, 55, 44), (86, 68, 53), (106, 84, 63)]
    SEA = [(12, 34, 42), (17, 46, 54), (24, 60, 68), (34, 78, 85), (49, 102, 104), (78, 136, 132)]

    ramps = [
        (ones, br.BASALT_RAMP, 301),
        (M(260, 180, 1740, 380, 18), br.ASH_RAMP, 302),
        (M(900, 250, 1420, 380, 14), br.ASH_RAMP, 303),
        (M(220, 780, 640, 1100, 16), br.ASH_RAMP, 304),
        (M(1180, 480, 1540, 840, 16), br.ASH_RAMP, 305),
        (M(1540, 700, 1720, 1000, 14), br.ASH_RAMP, 306),
        (M(900, 860, 1160, 1040, 14), br.ASH_RAMP, 307),
        (M(1820, 880, 2120, 980, 14), br.ASH_RAMP, 308),
        # lowland sand + wet sand + seaweed + sea
        (M(64, 1220, 2336, 1580, 8), LAND_SAND, 310),
        (blob_mask(xx, yy, 950, 1442, 205, 72, 22, 2.1), SEAWEED_F, 311),
        (M(64, 1500, 2336, 1580, 8), WET_SAND, 312),
        (M(64, 1580, 2336, 1776, 5), SEA, 313),
        # stone paths / plazas / bone floors / wood
        (M(560, 700, 880, 960, 9), BONE_FLOOR, 314),
        (M(720, 920, 1140, 1100, 9), BONE_FLOOR, 315),
        (M(240, 400, 560, 680, 9), BONE_FLOOR, 316),
        (M(1760, 400, 2300, 1000, 8), br.BASALT_RAMP, 317),
        (M(300, 1040, 770, 1130, 6), STONE_PATH, 318),
        (M(300, 1040, 390, 1190, 6), STONE_PATH, 319),
        (M(690, 960, 780, 1050, 6), STONE_PATH, 320),
        (M(880, 720, 1720, 810, 5), STONE_PATH, 321),
        (M(1640, 656, 1790, 744, 5), STONE_PATH, 322),
        (M(920, 1420, 980, 1520, 4), WOOD_F, 323),
        (M(1530, 1300, 1690, 1440, 4), WOOD_F, 324),
        (M(1590, 1440, 1630, 1460, 3), WOOD_F, 325),
        # basalt ramps piercing the cliff line
        (M(280, 1180, 380, 1220, 3), [(52, 48, 62), (70, 64, 80), (92, 86, 102)], 326),
        (M(1500, 1180, 1600, 1220, 3), [(52, 48, 62), (70, 64, 80), (92, 86, 102)], 327),
    ]
    base = br.ramp_image(W, H, ramps)
    img = base.convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")

    def p(wx, wy):
        return (wx - OX, wy - OY)

    # ---------------------------------------------------- plateau details
    # avoid drawing big floor features over highland overlays? general scatter okay
    for _ in range(90):
        x = rng.randint(70, 2320); y = rng.randint(54, 1168)
        if y > 1160 and not (280 < x < 380 or 1500 < x < 1600):
            continue
        # cracks
        pts = [p(x, y)]
        for _i in range(rng.randint(2, 4)):
            x += rng.randint(-22, 22); y += rng.randint(-10, 10)
            pts.append(p(x, y))
        d.line(pts, fill=(20, 18, 26, 180), width=1)
        d.line([(pts[0][0] + 1, pts[0][1] + 1), (pts[1][0] + 1, pts[1][1] + 1)], fill=(70, 64, 80, 110), width=1)
    for _ in range(260):
        x = rng.randint(60, 2330); y = rng.randint(50, 1175)
        rr = rng.choice([1, 1, 2])
        col = rng.choice([(44, 40, 52), (62, 56, 72), (82, 76, 90), (58, 48, 42)])
        d.ellipse([x - OX - rr, y - OY - rr, x - OX + rr, y - OY + rr], fill=col)
        if rr == 2:
            d.point((x - OX - 1, y - OY - 1), fill=(104, 96, 108))
    # ash / charred streaks on ash zones
    for _ in range(90):
        x = rng.randint(260, 1720); y = rng.choice([rng.randint(190, 370), rng.randint(500, 830), rng.randint(790, 1090)])
        d.line([p(x, y), p(x + rng.randint(6, 20), y + rng.randint(-3, 3))],
               fill=rng.choice([(112, 96, 78, 120), (44, 36, 30, 150), (138, 120, 98, 80)]), width=1)
    # stone slab joints on paths
    def cobble_rect(x0, y0, x1, y1, horizontal=False):
        step_x, step_y = (22, 14) if not horizontal else (14, 22)
        for gy in range(y0, y1, step_y):
            off = (gy // step_y % 2) * (step_x // 2)
            d.line([p(x0, gy), p(x1, gy)], fill=(34, 30, 32, 130), width=1)
            for gx in range(x0 + off, x1, step_x):
                d.line([p(gx, gy), p(gx, min(y1, gy + step_y))], fill=(32, 28, 30, 120), width=1)
                if rng.random() < 0.35:
                    d.point(p(gx + 2, gy + 2), fill=(178, 160, 130, 90))

    for r in [(300, 1040, 770, 1130), (300, 1040, 390, 1190), (690, 960, 780, 1050), (880, 720, 1720, 810), (1640, 656, 1790, 744)]:
        # keep joints inside slightly shrunk region for natural edges
        cobble_rect(r[0] + 12, r[1] + 8, r[2] - 12, r[3] - 8)
    # larger flagstones for lighthouse plaza / bone yard / cave floor
    for (rx0, ry0, rx1, ry1, sx, sy) in [(560, 700, 880, 960, 40, 26), (720, 920, 1140, 1100, 36, 24), (240, 400, 560, 680, 36, 24)]:
        for gy in range(ry0 + 12, ry1 - 8, sy):
            off = ((gy - ry0) // sy % 2) * (sx // 2)
            row_jig = rng.randint(-2, 2)
            d.line([p(rx0 + 14, gy + row_jig), p(rx1 - 14, gy + row_jig)], fill=(36, 31, 30, 120), width=1)
            for gx in range(rx0 + 12 + off, rx1 - 14, sx):
                jx = gx + rng.randint(-2, 2)
                d.line([p(jx, gy + row_jig), p(jx + rng.randint(-1, 1), min(ry1 - 8, gy + sy + row_jig))],
                       fill=(36, 31, 30, 110), width=1)
                if rng.random() < 0.4:
                    d.line([p(gx + 3, gy + row_jig + 2), p(gx + 8, gy + row_jig + 1)], fill=(150, 136, 114, 55), width=1)
                if rng.random() < 0.15:
                    d.line([p(gx + 6, gy + row_jig + 5), p(gx + 12, gy + row_jig + 9)], fill=(42, 37, 36, 130), width=1)
    # bone-yard floor bone fragments & swirls
    for bx, by, bw, bh in [(560, 700, 320, 260), (720, 920, 420, 180), (240, 400, 560, 680)]:
        for _ in range(int((bw * bh) / 4200)):
            x = rng.randint(bx + 16, bx + bw - 16); y = rng.randint(by + 16, by + bh - 16)
            ln = rng.randint(4, 10); ang = rng.uniform(-0.5, 0.5)
            x2 = x + math.cos(ang) * ln; y2 = y + math.sin(ang) * ln
            d.line([p(x, y), p(x2, y2)], fill=rng.choice([(198, 178, 142, 150), (136, 120, 96, 140)]), width=1)
            if rng.random() < 0.35:
                d.ellipse([x2 - OX - 1, y2 - OY - 2, x2 - OX + 1, y2 - OY], fill=(204, 186, 150, 160))
    # arena is drawn by ArenaFloorDraw; add subtle ring hint in baked ground outside
    # pier/wood planks
    for yy0 in range(1424, 1520, 10):
        d.line([p(922, yy0), p(978, yy0)], fill=(26, 18, 14, 150), width=1)
        d.line([p(922, yy0 + 1), p(978, yy0 + 1)], fill=(118, 84, 54, 90), width=1)
    # lowland beach ripples / shells / seaweed / wet sheen
    for _ in range(160):
        x = rng.randint(70, 2320); y = rng.randint(1230, 1576)
        ln = rng.randint(8, 28)
        d.line([p(x, y), p(x + ln, y + rng.randint(-2, 2))],
               fill=rng.choice([(112, 92, 68, 90), (45, 37, 32, 120), (132, 110, 82, 60)]), width=1)
    for _ in range(110):
        x = rng.randint(70, 2320); y = rng.randint(1240, 1570)
        rr = rng.choice([1, 2])
        d.ellipse([x - OX - rr, y - OY - rr, x - OX + rr, y - OY + rr],
                  fill=rng.choice([(138, 124, 104), (102, 86, 70), (168, 150, 122)]))
    for _ in range(70):
        x = rng.randint(70, 2320); y = rng.randint(1240, 1560)
        col = rng.choice([(34, 58, 42), (42, 70, 46), (26, 48, 36)])
        pts = [p(x, y)]
        for _i in range(2):
            x += rng.randint(-8, 8); y += rng.randint(2, 5); pts.append(p(x, y))
        d.line(pts, fill=col + (190,), width=2)
    # shoreline dark wet band + static foam speckles
    for x in range(64, 2336, 2):
        wy = int(1580 + math.sin(x * 0.03) * 4 + math.sin(x * 0.071 + 1.1) * 2)
        d.point(p(x, wy), fill=(206, 224, 214, 140))
        if rng.random() < 0.35:
            d.point(p(x, wy + rng.randint(1, 3)), fill=(130, 168, 166, 150))
    # sea wave streaks
    for _ in range(180):
        x = rng.randint(70, 2320); y = rng.randint(1590, 1770)
        ln = rng.randint(10, 34)
        d.line([p(x, y), p(x + ln, y + rng.randint(-1, 1))], fill=rng.choice([(26, 66, 74, 130), (60, 116, 114, 110), (16, 42, 50, 150)]), width=1)

    arr = np.asarray(img.convert("RGB"), dtype=np.float32) * 0.82
    Image.fromarray(np.uint8(np.clip(arr, 0, 255)), "RGB").save(os.path.join(OUT, "ground_refined.png"))
    print("ground_refined", W, H)


def main():
    copy_sprites()
    cliff_texture()
    build_ground()


if __name__ == "__main__":
    main()
