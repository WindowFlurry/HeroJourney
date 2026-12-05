"""Build in-game assets for the Grayfir Village visual rebuild.

Outputs a large ground overlay and transparent sprites for houses, trees and
props. All art is 1x pixel art; Godot scales it 4x with Nearest.
"""

from __future__ import annotations

import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_grayfir_concept as c  # noqa: E402

ROOT = c.ROOT
OUT = os.path.join(ROOT, "scenes", "visual", "assets", "grayfir")
os.makedirs(OUT, exist_ok=True)

random.seed(20261205)
c.random.seed(20261205)


# ---------------------------------------------------------------- ground
def build_ground():
    # Extend the painted margin so the camera never sees the grey void at
    # the map edges. The playfield stays 960x540 at world (0,0).
    c.MX, c.MY = 320, 230
    c.CW, c.CH = c.WORLD_W + 640, c.WORLD_H + 460
    im = Image.new("RGBA", (c.CW, c.CH), c.GRASS + (255,))
    c.build_ground(im)
    pm = c.build_paths(im)
    c.scatter_ground_details(im, c.HOUSE_RECTS, pm, [])

    P = c.P
    # Kitchen garden and its fence
    c.kitchen_garden(im, *P(22, 302), 68, 48)
    c.fence(im, *P(18, 356), *P(94, 356))
    c.fence(im, *P(18, 296), *P(18, 356))
    c.fence(im, *P(94, 296), *P(94, 356))

    # Gareth dooryard flower strips and low fences
    c.fence(im, *P(300, 292), *P(336, 292))
    c.fence(im, *P(434, 292), *P(470, 292))
    c.fence(im, *P(300, 262), *P(300, 292))
    c.fence(im, *P(470, 262), *P(470, 292))
    d = ImageDraw = c.ImageDraw
    dr = ImageDraw.Draw(im, "RGBA")
    for fx in range(306, 468, 12):
        if 372 < fx < 398:
            continue
        dr.ellipse([P(fx, 250)[0] - 4, P(fx, 250)[1] - 1, P(fx, 250)[0] + 4, P(fx, 250)[1] + 3], fill=(74, 96, 58, 255))
        dr.point(P(fx - 2, 249), fill=(196, 110, 82, 255))
        dr.point(P(fx + 1, 249), fill=(226, 190, 116, 255))
    c.flower_bed(im, P(338, 242)[0], P(338, 242)[1], 24)
    c.flower_bed(im, P(412, 242)[0], P(412, 242)[1], 24)

    # Shop produce garden
    c.crop_field(im, *P(844, 182), 48, 46, "corn", 3, crop_scale=0.62)
    c.fence(im, *P(838, 234), *P(898, 234))
    c.fence(im, *P(838, 176), *P(898, 176))
    c.fence(im, *P(898, 176), *P(898, 234))
    c.fence(im, *P(838, 176), *P(838, 234))

    # South-west crop plots
    c.crop_field(im, *P(42, 422), 70, 56, "corn", 3, crop_scale=0.64)
    c.crop_field(im, *P(136, 426), 78, 60, "pumpkin", 3, crop_scale=0.64)
    c.fence(im, *P(32, 416), *P(32, 486))
    c.fence(im, *P(32, 486), *P(122, 486))
    c.fence(im, *P(122, 486), *P(122, 416))
    c.fence(im, *P(32, 416), *P(122, 416))
    c.fence(im, *P(128, 420), *P(128, 494))
    c.fence(im, *P(128, 494), *P(230, 494))
    c.fence(im, *P(230, 494), *P(230, 420))
    c.fence(im, *P(128, 420), *P(230, 420))

    # Village green flower bed
    c.flower_bed(im, P(248, 404)[0], P(248, 404)[1], 20)

    # Plaza packed earth, flagstones and fire kerb
    cx, cy = P(584, 306)
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    pd = ImageDraw.Draw(layer)
    pd.ellipse([cx - 98, cy - 56, cx + 98, cy + 56], fill=(168, 138, 102, 46))
    pd.ellipse([cx - 86, cy - 48, cx + 86, cy + 48], fill=(176, 146, 108, 34))
    im.alpha_composite(layer)
    dr = ImageDraw.Draw(im, "RGBA")
    for i in range(30):
        ang = i / 30 * math_tau()
        if random.random() < 0.30:
            continue
        sx = cx + int(round(__import__("math").cos(ang) * 92))
        sy = cy + int(round(__import__("math").sin(ang) * 52))
        dr.ellipse([sx - 3, sy - 2, sx + 3, sy + 2], fill=random.choice([(139, 129, 108), (122, 113, 96), (154, 143, 120)]) + (255,))
    for (fx, fy, n) in [(-76, 0, 3), (76, 0, 3), (0, 40, 2), (0, -40, 2)]:
        for k in range(n):
            px = cx + fx + (k - (n - 1) / 2) * 9 * (1 if fy == 0 else 0)
            py = cy + fy + (k - (n - 1) / 2) * 7 * (1 if fx == 0 else 0)
            dr.ellipse([px - 5, py - 3, px + 5, py + 3], fill=(151, 139, 116, 255))
            dr.ellipse([px - 4, py - 2, px + 4, py + 1], fill=(170, 158, 133, 255))
    for i in range(12):
        ang = i / 12 * math_tau()
        sx = P(585 + __import__("math").cos(ang) * 30, 300 + __import__("math").sin(ang) * 15)[0]
        sy = P(585 + __import__("math").cos(ang) * 30, 300 + __import__("math").sin(ang) * 15)[1]
        dr.ellipse([sx - 3, sy - 2, sx + 3, sy + 2], fill=random.choice([(118, 111, 96), (86, 82, 71), (139, 130, 111)]) + (255,))

    # Road continues east beyond the gate.
    exit_mask = Image.new("L", im.size, 0)
    ed = ImageDraw.Draw(exit_mask)
    exit_pts = [P(888, 306), P(940, 310), P(990, 316), P(1060, 320)]
    ed.line([(int(x), int(y)) for x, y in exit_pts], fill=255, width=36, joint="curve")
    for x, y in exit_pts:
        ed.ellipse([x - 18, y - 18, x + 18, y + 18], fill=255)
    c.paint_dirt(im, exit_mask, 17)

    im.convert("RGB").save(os.path.join(OUT, "grayfir_ground.png"))
    print("ground", im.size)


def math_tau():
    return 6.283185307179586


# ---------------------------------------------------------------- sprites
def save(im, name):
    im.save(os.path.join(OUT, name))
    print(name, im.size)


def house_asset(name, x, y, w, h, mode):
    L, T, R, B = 24, 14, 24, 34
    im = Image.new("RGBA", (w + L + R, h + T + B), (0, 0, 0, 0))
    ox, oy = L, T
    if mode == "player":
        c.cottage(im, ox, oy, w, h, label="", cfg={"door_shift": -2})
        c.add_chimney(im, ox + (210 - x), oy + (202 - y), 14, 38)
    elif mode == "gareth":
        c.cottage(im, ox, oy, w, h, label="", cfg={
            "roof_cols": ((78, 54, 40), (55, 38, 28), (103, 74, 51)),
            "wall": (206, 184, 145),
            "door_shift": 0,
        })
        c.add_chimney(im, ox + (438 - x), oy + (158 - y), 15, 38)
    elif mode == "forge":
        c.cottage(im, ox, oy, w, h, label="", cfg={
            "roof_cols": ((62, 45, 35), (43, 31, 24), (84, 61, 43)),
            "wall": (175, 155, 120),
            "right_lit": False,
        })
        c.forge_front(im, ox, oy, w, h, int(h * 0.46))
        c.add_chimney(im, ox + (486 - x), oy + (382 - y), 16, 36)
    elif mode == "shop":
        c.cottage(im, ox, oy, w, h, label="", cfg={
            "roof_cols": ((80, 58, 42), (56, 40, 30), (108, 80, 56)),
            "wall": (216, 194, 154),
            "window_y": 70,
        })
        c.shop_front(im, ox, oy, w, h, int(h * 0.46))
        c.add_chimney(im, ox + (806 - x), oy + (168 - y), 14, 38)
    save(im, name)


def tree_asset(name, h, w, seed):
    pad = 10
    im = Image.new("RGBA", (int(w) + pad * 2, int(h) + pad * 2), (0, 0, 0, 0))
    old_x, old_y = c.MX, c.MY
    c.MX, c.MY = 0, 0
    random.seed(seed)
    c.fir(im, pad + w / 2, pad + h, h, w)
    c.MX, c.MY = old_x, old_y
    save(im, name)


def prop_asset(name, cw, ch, ax, ay, draw):
    im = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    draw(im, ax, ay)
    save(im, name)


def elder_asset():
    w, h = 62, 90
    px, py = 32, 22
    im = Image.new("RGBA", (w + px * 2, h + py * 2), (0, 0, 0, 0))
    old_x, old_y = c.MX, c.MY
    c.MX, c.MY = 0, 0
    random.seed(104)
    c.elder_fir(im, px + w / 2, py + h, h, w)
    c.MX, c.MY = old_x, old_y
    save(im, "fir_elder.png")


def orchard_asset(name, seed):
    prop_asset(name, 44, 64, 22, 58, lambda im, x, y: c.orchard_tree(im, x, y, 46, seed))


def woodshed(im, x, y):
    d = ImageDraw = c.ImageDraw
    d = c.ImageDraw.Draw(im, "RGBA")
    d.polygon([(x - 26, y - 24), (x + 18, y - 18), (x + 18, y), (x - 26, y - 6)], fill=(94, 66, 44, 255))
    d.polygon([(x - 28, y - 24), (x - 4, y - 38), (x + 20, y - 24), (x - 4, y - 12)], fill=(72, 50, 35, 255))
    c.firewood(im, x - 4, y, 30, 3)
    for px in (x - 24, x + 14):
        d.rectangle([px, y - 22, px + 2, y], fill=(80, 56, 38, 255))


def village_sign(im, x, y):
    d = c.ImageDraw.Draw(im, "RGBA")
    c.shadow(im, x + 2, y, 30, 5, 55)
    d.rectangle([x - 26, y - 20, x - 23, y], fill=(92, 64, 42, 255))
    d.rectangle([x + 23, y - 20, x + 26, y], fill=(92, 64, 42, 255))
    d.rectangle([x - 28, y - 28, x + 28, y - 6], fill=(106, 76, 50, 255), outline=(60, 42, 28, 255), width=2)
    c.add_text(im, (x, y - 17), "灰杉村", size=10, color=(238, 216, 170), outline=(52, 37, 25), anchor="mm")
    c.add_text(im, (x, y - 9), "GRAYFIR VILLAGE", size=4, color=(198, 170, 120), outline=None, anchor="mm")


def all_assets():
    house_asset("house_player.png", 92, 196, 156, 96, "player")
    house_asset("house_gareth.png", 300, 150, 170, 91, "gareth")
    house_asset("house_forge.png", 360, 374, 150, 90, "forge")
    house_asset("house_shop.png", 650, 160, 178, 96, "shop")

    tree_asset("fir_a.png", 64, 40, 101)
    tree_asset("fir_b.png", 58, 36, 102)
    tree_asset("fir_c.png", 70, 44, 103)
    elder_asset()

    orchard_asset("orchard_a.png", 11)
    orchard_asset("orchard_b.png", 12)
    orchard_asset("orchard_c.png", 13)

    prop_asset("well.png", 56, 58, 28, 52, lambda im, x, y: c.well(im, x, y))
    prop_asset("hay.png", 32, 24, 16, 20, lambda im, x, y: c.hay_bale(im, x, y))
    prop_asset("scarecrow.png", 36, 56, 18, 50, lambda im, x, y: c.scarecrow(im, x, y))
    prop_asset("handcart.png", 56, 30, 28, 26, lambda im, x, y: c.handcart(im, x, y))
    prop_asset("notice_board.png", 36, 38, 18, 34, lambda im, x, y: c.notice_board(im, x, y))
    prop_asset("firewood.png", 42, 32, 21, 28, lambda im, x, y: c.firewood(im, x, y, 30, 4))
    prop_asset("training_dummy.png", 30, 46, 15, 42, lambda im, x, y: c.training_dummy(im, x, y))
    prop_asset("bench.png", 32, 18, 16, 14, lambda im, x, y: c.bench(im, x, y, 24))
    prop_asset("trestle_table.png", 42, 26, 21, 22, lambda im, x, y: c.trestle_table(im, x, y))
    prop_asset("festival_stall.png", 62, 42, 31, 38, lambda im, x, y: c.festival_stall(im, x, y))
    prop_asset("sack.png", 16, 20, 8, 16, lambda im, x, y: c.sack(im, x, y))
    prop_asset("woodshed.png", 60, 46, 30, 42, lambda im, x, y: woodshed(im, x, y))
    prop_asset("village_sign.png", 72, 42, 36, 36, lambda im, x, y: village_sign(im, x, y))
    prop_asset("north_gate.png", 84, 64, 42, 54, lambda im, x, y: c.north_gate(im, x, y, ""))
    prop_asset("east_gate.png", 104, 76, 52, 66, lambda im, x, y: c.east_gate(im, x, y, ""))


if __name__ == "__main__":
    build_ground()
    all_assets()
    print("grayfir assets written to", OUT)
