"""Generate in-game reworked assets for Ember Crown final island."""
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
OUT = os.path.join(ROOT, "scenes", "visual", "assets", "final_island")
os.makedirs(OUT, exist_ok=True)
import importlib.util
sys.path.insert(0, os.path.join(ROOT, "pixel-art", "coast_rework"))
import build_rework as cr  # noqa: E402  (coast rework shared helpers)
_spec = importlib.util.spec_from_file_location("final_build", os.path.join(HERE, "build_rework.py"))
fr = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(fr)

W, H = 1120, 700
CX, CY = 560.0, 350.0
ISLAND_RX, ISLAND_RY = 490.0, 280.0
OX, OY = 40.0, -850.0  # world -> image offset (wx + OX, wy + OY)
SCALE = 0.7
CENTER_W = (520.0, 1200.0)


def s_world(x, y):
    return (CENTER_W[0] + (x - CENTER_W[0]) * SCALE, CENTER_W[1] + (y - CENTER_W[1]) * SCALE)


def copy_sprites():
    for name in ["obsidian_pillar_refined", "obsidian_shard_refined", "dragon_skull_refined",
                 "ribcage_refined", "lava_vent_refined", "brazier_refined"]:
        shutil.copyfile(os.path.join(HERE, "assets", name + ".png"), os.path.join(OUT, name + ".png"))


def island_points(inset=0.0, count=72):
    pts = []
    for i in range(count):
        a = math.tau * float(i) / float(count)
        rx = ISLAND_RX - inset + math.sin(a * 5.0) * 26.6
        ry = ISLAND_RY - inset + math.cos(a * 3.0) * 19.6
        pts.append((CX + math.cos(a) * rx, CY + math.sin(a) * ry))
    return pts


def mask_from_polygon(pts):
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon([(int(x), int(y)) for x, y in pts], fill=255)
    return np.asarray(m, dtype=np.float32) / 255.0


def build_ground():
    rng = random.Random(1401)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    island = mask_from_polygon(island_points(0.0))
    inner = mask_from_polygon(island_points(18.0))
    ring = np.clip(island - inner, 0, 1)
    # asymmetric ash patches & heat field around caldera
    ash1 = np.clip(1.0 - (((xx - 364) / 182.0) ** 2 + ((yy - 532) / 84.0) ** 2), 0, 1) * 2.2
    ash2 = np.clip(1.0 - (((xx - 784) / 168.0) ** 2 + ((yy - 210) / 91.0) ** 2), 0, 1) * 2.0
    ash3 = np.clip(1.0 - (((xx - 238) / 133.0) ** 2 + ((yy - 175) / 77.0) ** 2), 0, 1) * 1.8
    heat = np.clip(1.0 - (np.sqrt((xx - CX) ** 2 + ((yy - CY) * 1.35) ** 2) - 60.0) / 210.0, 0, 1)
    base_inner = cr.ramp_image(W, H, [
        (np.clip(island, 0, 1), fr.VOLC_RAMP, 701),
        (np.clip(np.maximum(np.maximum(ash1, ash2), ash3), 0, 1) * 0.95, fr.ASH_RAMP, 702),
        (heat * 0.9, [(20, 12, 16), (30, 17, 20), (44, 22, 21), (62, 28, 22), (84, 36, 24)], 703),
    ])
    base_cliff = cr.ramp_image(W, H, [
        (np.ones((H, W)), [(14, 11, 18), (22, 17, 27), (32, 24, 38), (46, 34, 54), (66, 48, 76), (92, 70, 102)], 704),
    ])
    arr = np.asarray(base_inner.convert("RGB"), dtype=np.float32).copy()
    cliff_arr = np.asarray(base_cliff.convert("RGB"), dtype=np.float32)
    arr = arr * inner[..., None] + cliff_arr * ring[..., None]
    img = Image.fromarray(np.uint8(np.clip(arr, 0, 255)), "RGB").convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")

    # ---------------------------------------------------------- cliff edge mass
    rim = island_points(0.0)
    inner_pts = island_points(18.0)
    for i in range(len(rim)):
        a0 = rim[i]; b0 = rim[(i + 1) % len(rim)]
        ia = inner_pts[i]; ib = inner_pts[(i + 1) % len(inner_pts)]
        # jagged obsidian teeth protruding inward along cliff lip, leaving outer boundary readable
        if i % 2 == 0:
            mx = (a0[0] + b0[0]) * 0.5; my = (a0[1] + b0[1]) * 0.5
            dirx = (CX - mx); diry = (CY - my)
            ln = math.hypot(dirx, diry) + 1e-5
            dirx /= ln; diry /= ln
            base_w = 15 + (i * 7) % 11
            h = 12 + (i * 13) % 17
            tip = (mx + dirx * h, my + diry * h)
            nx, ny = -diry, dirx
            p1 = (mx + nx * base_w, my + ny * base_w)
            p2 = (mx - nx * base_w, my - ny * base_w)
            d.polygon([p1, tip, p2], fill=rng.choice([(18, 14, 26), (25, 19, 34), (33, 25, 44)]))
            d.line([p1, tip], fill=(76, 58, 104))
            d.line([tip, p2], fill=(12, 10, 18))
            if i % 6 == 0:
                d.line([(mx + dirx * 4, my + diry * 4), (mx + dirx * (h - 3), my + diry * (h - 3))], fill=(132, 102, 170))
        # cliff strata seams on ring
        if i % 2 == 1:
            d.line([a0, ia], fill=(12, 10, 18, 190), width=1)
            mid = ((a0[0] + ia[0]) * 0.5 + rng.randint(-3, 3), (a0[1] + ia[1]) * 0.5 + rng.randint(-3, 3))
            d.point(mid, fill=(86, 68, 112))
    # sea foam dots just outside rim
    for i in range(len(rim)):
        a0 = rim[i]; b0 = rim[(i + 1) % len(rim)]
        for t in (0.2, 0.5, 0.8):
            px = a0[0] + (b0[0] - a0[0]) * t
            py = a0[1] + (b0[1] - a0[1]) * t
            dx = px - CX; dy = py - CY; ln = math.hypot(dx, dy)
            if rng.random() < 0.6:
                rx = px + dx / ln * rng.randint(3, 9) + rng.randint(-3, 3)
                ry = py + dy / ln * rng.randint(3, 9) + rng.randint(-3, 3)
                d.point((rx, ry), fill=rng.choice([(92, 122, 126, 150), (58, 86, 92, 150), (136, 152, 146, 110)]))

    # ---------------------------------------------------------- inner terrain details
    # cracks and rock scatter
    for _ in range(150):
        x = rng.uniform(90, W - 90); y = rng.uniform(80, H - 80)
        ix = int(x); iy = int(y)
        if x > W or y > H or inner[min(iy, H - 1), min(ix, W - 1)] < 0.5:
            continue
        if heat[min(iy, H - 1), min(ix, W - 1)] > 0.7:
            continue
        pts = [(x, y)]
        for _i in range(rng.randint(2, 4)):
            x += rng.randint(-24, 24); y += rng.randint(-11, 11); pts.append((x, y))
        d.line(pts, fill=(10, 8, 13, 170), width=2)
        d.line([(p[0] + 1, p[1] + 1) for p in pts], fill=(54, 44, 48, 110), width=1)
    for _ in range(320):
        x = rng.randint(80, W - 80); y = rng.randint(60, H - 60)
        if not (70 < x < W - 70 and 70 < y < H - 70):
            continue
        rr = rng.choice([1, 1, 2, 3])
        col = rng.choice([(26, 21, 30), (38, 30, 38), (20, 16, 24), (54, 42, 44), (66, 50, 46)])
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=col)
        if rr >= 2:
            d.point((x - 1, y - 1), fill=(86, 68, 72))
    # ash streaks near ash patches
    for _ in range(75):
        x = rng.randint(140, W - 140); y = rng.randint(110, H - 110)
        if ash1[y, x] > 0.4 or ash2[y, x] > 0.4 or ash3[y, x] > 0.4:
            d.line([(x, y), (x + rng.randint(8, 24), y + rng.randint(-4, 4))],
                   fill=rng.choice([(96, 80, 66, 120), (44, 34, 30, 140), (118, 98, 78, 80)]), width=1)
    # scattered ancient bone fragments & small obsidian bits
    for _ in range(50):
        x = rng.randint(160, W - 160); y = rng.randint(120, H - 120)
        if heat[y, x] > 0.4:
            continue
        ang = rng.uniform(-0.6, 0.6); ln = rng.randint(5, 12)
        x2 = x + math.cos(ang) * ln; y2 = y + math.sin(ang) * ln
        d.line([(x, y), (x2, y2)], fill=rng.choice([(198, 178, 142, 160), (128, 112, 90, 150)]), width=1)
        if rng.random() < 0.4:
            d.ellipse([x2 - 2, y2 - 3, x2 + 2, y2 + 2], fill=(204, 186, 150, 170))
    # frost / ash pale patches around braziers & ruin sites
    for wx, wy, col in [(395, 1050, (60, 48, 46)), (650, 1035, (60, 48, 46)), (255, 1500, (48, 38, 36)),
                        (785, 1510, (48, 38, 36)), (385, 1530, (52, 42, 38)), (655, 1530, (52, 42, 38))]:
        swx, swy = s_world(wx, wy)
        ix = int(swx + OX); iy = int(swy + OY)
        d.ellipse([ix - 26, iy - 10, ix + 26, iy + 10], fill=col + (120,))

    # ---------------------------------------------------------- central caldera (world 520,1200 -> image 800,500)
    cx, cy = CX, CY
    rim_pts = []
    for i in range(52):
        a = math.tau * i / 52.0
        rr = 1.0 + 0.12 * math.sin(a * 5 + 0.7) + 0.06 * math.sin(a * 9 + 1.3)
        rim_pts.append((cx + math.cos(a) * 108 * rr, cy + math.sin(a) * 74 * rr))
    d.polygon(rim_pts, fill=fr.OBS0)
    d.line(rim_pts + [rim_pts[0]], fill=fr.OBS2, width=4)
    for i in range(22):
        a = math.tau * i / 22.0 + 0.08
        r0 = 98; r1 = 118 + rng.randint(-4, 5)
        p0 = (cx + math.cos(a) * r0, cy + math.sin(a) * r0 * 0.68)
        p1 = (cx + math.cos(a + 0.10) * r1, cy + math.sin(a + 0.10) * r1 * 0.68)
        p2 = (cx + math.cos(a - 0.08) * r1, cy + math.sin(a - 0.08) * r1 * 0.68)
        d.polygon([p0, p1, p2], fill=rng.choice([fr.OBS1, fr.OBS2, fr.OBS0]))
        if i % 3 == 0:
            d.line([p0, p1], fill=fr.OBS4)
        if i % 4 == 0:
            d.point((p1[0], p1[1]), fill=fr.LAVA_O)
    # molten lake irregular rings
    for rx, ry, col in [(84, 57, (58, 18, 16)), (77, 51, fr.LAVA_D), (68, 44, fr.LAVA_R), (58, 37, fr.LAVA_O),
                        (46, 29, fr.LAVA_Y), (31, 19, fr.LAVA_C)]:
        pts = []
        for i in range(36):
            a = math.tau * i / 36.0
            rr = 1.0 + 0.10 * math.sin(a * 4 + rx) + 0.05 * math.sin(a * 7 + 1)
            pts.append((cx + math.cos(a) * rx * rr, cy + math.sin(a) * ry * rr))
        d.polygon(pts, fill=col)
    for px, py, rx, ry in [(cx - 32, cy - 12, 18, 8), (cx + 28, cy + 10, 16, 6), (cx + 8, cy - 30, 11, 5),
                           (cx + 42, cy - 18, 8, 4), (cx - 46, cy + 16, 9, 4), (cx - 12, cy + 28, 10, 4)]:
        d.polygon([(px - rx, py), (px - rx * 0.4, py - ry), (px + rx * 0.5, py - ry * 0.7), (px + rx, py + ry * 0.2),
                   (px + rx * 0.3, py + ry), (px - rx * 0.6, py + ry * 0.8)], fill=(32, 18, 20))
        d.line([(px - rx * 0.4, py - ry * 0.6), (px + rx * 0.4, py - ry * 0.4)], fill=(88, 38, 26))
    for pts in [[(cx - 38, cy - 4), (cx - 18, cy - 10), (cx - 4, cy - 2)], [(cx + 10, cy + 2), (cx + 26, cy - 4), (cx + 38, cy + 4)],
                [(cx - 8, cy - 26), (cx + 2, cy - 16), (cx + 12, cy - 24)], [(cx - 16, cy + 20), (cx + 0, cy + 14), (cx + 16, cy + 20)]]:
        d.line(pts, fill=fr.LAVA_C, width=3)
        d.point(pts[1], fill=fr.LAVA_H)
    for i in range(14):
        a = math.tau * i / 14.0 + 0.32
        bx = cx + math.cos(a) * 96; by = cy + math.sin(a) * 64
        h = rng.randint(12, 28)
        d.polygon([(bx - 6, by + 3), (bx + rng.randint(-4, 5), by - h), (bx + 7, by + 3)], fill=fr.OBS1)
        d.line([(bx, by - h + 2), (bx - 2, by)], fill=fr.OBS3)
    # radiating jagged lava cracks
    for ang_deg, ln, wdt in [(-160, 140, 8), (-122, 150, 9), (-72, 120, 7), (-28, 140, 9), (15, 128, 8),
                             (55, 122, 9), (105, 128, 8), (150, 120, 7), (-10, 170, 5), (200, 120, 5)]:
        ang = math.radians(ang_deg)
        pts = []
        r = 82.0
        while r < 82 + ln:
            a = ang + rng.uniform(-0.15, 0.15)
            pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r * 0.72))
            r += rng.uniform(14, 24)
        fr.draw_lava_crack(d, pts, rng, wdt)
    # south entry steps (spawn world 520,1500 -> image 800,800) leading up toward arena
    for i, (y0, half) in enumerate([(566, 60), (552, 55), (538, 49), (524, 42), (510, 35), (496, 29), (482, 24)]):
        d.polygon([(cx - half, y0), (cx + half, y0 - 2), (cx + half - 4, y0 - 15), (cx - half + 4, y0 - 14)], fill=(48, 38, 40, 235))
        d.line([(cx - half + 4, y0 - 14), (cx + half - 4, y0 - 15)], fill=(96, 72, 60, 180), width=2)
        for x in range(int(cx - half + 9), int(cx + half - 6), 17):
            d.line([(x + (i % 2) * 6, y0 - 12), (x + 2 + (i % 2) * 6, y0 - 1)], fill=(30, 24, 26, 180), width=2)
        # flanking ember glints
        for side in (-1, 1):
            ex = cx + side * (half + 6)
            if i % 2 == 0:
                d.line([(ex, y0 - 6), (ex + side * rng.randint(3, 7), y0 - 10)], fill=fr.LAVA_D, width=3)
                d.line([(ex, y0 - 6), (ex + side * rng.randint(3, 7), y0 - 10)], fill=fr.LAVA_R, width=1)

    # apply alpha mask: island opaque, outside transparent (sea ColorRect shows)
    rgba = np.asarray(img.convert("RGBA"), dtype=np.float32).copy()
    alpha = np.clip(island * 255.0, 0, 255)
    # keep exterior foam dots drawn earlier? those lie outside island alpha -> would be erased; composite foam separately later
    rgba[:, :, 3] = alpha
    out = Image.fromarray(np.uint8(np.clip(rgba, 0, 255)), "RGBA")
    # draw foam specks outside the cliff edge directly on transparent canvas
    foam = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(foam, "RGBA")
    rng2 = random.Random(1402)
    rim = island_points(0.0)
    for i in range(len(rim)):
        a0 = rim[i]; b0 = rim[(i + 1) % len(rim)]
        for t in (0.2, 0.5, 0.8):
            px = a0[0] + (b0[0] - a0[0]) * t
            py = a0[1] + (b0[1] - a0[1]) * t
            dx = px - CX; dy = py - CY; ln = math.hypot(dx, dy) + 1e-5
            for _k in range(2):
                if rng2.random() < 0.55:
                    rx = px + dx / ln * rng2.randint(2, 7) + rng2.randint(-3, 3)
                    ry = py + dy / ln * rng2.randint(2, 7) + rng2.randint(-3, 3)
                    fd.point((rx, ry), fill=rng2.choice([(92, 122, 126, 150), (58, 86, 92, 150), (136, 152, 146, 110)]))
    foam.alpha_composite(out)
    foam.save(os.path.join(OUT, "ground_refined.png"))
    print("ground_refined", foam.size)


def main():
    copy_sprites()
    build_ground()


if __name__ == "__main__":
    main()
