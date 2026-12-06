"""Baked ground visuals for 120/130/140 with directional layouts."""

from __future__ import annotations
import os
import random
import sys
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_route_trio_concepts as q
import build_110_town_concepts as base

ROOT = q.ROOT
c = q.c
P = q.P


def tree_lines(im, palette, mode, seed):
    old = c.FIRS
    c.FIRS = palette
    rnd = random.Random(seed)
    for x in range(-40, 1020, 34):
        by = rnd.randint(2, 64)
        c.fir(im, x, by, rnd.randint(44, 68), rnd.randint(26, 40))
        if mode == "oath" and rnd.random() < 0.2:
            c.birch(im, "birch_a", x + 10, by, 0.8)
    for x in range(-40, 1020, 34):
        by = rnd.randint(470, 555)
        c.fir(im, x, by, rnd.randint(46, 70), rnd.randint(26, 42))
    for y in range(70, 500, 46):
        c.fir(im, rnd.randint(-30, 16), y, rnd.randint(40, 58), rnd.randint(24, 36))
        c.fir(im, rnd.randint(946, 1010), y, rnd.randint(40, 58), rnd.randint(24, 36))
    c.FIRS = old


def ground_120():
    random.seed(120)
    im = Image.new("RGBA", (c.CW, c.CH), (112, 134, 94, 255))
    c.build_ground(im)
    mask = c.path_mask(im.size, [P(470, -60), P(470, 150), P(435, 230), P(470, 330), P(470, 600)], 60)
    base.paint_dirt(im, mask, 120)
    q.water(im, 205, 50)
    rnd = random.Random(121)
    for x in range(-40, 1020, 38):
        by = rnd.randint(2, 64)
        c.birch(im, rnd.choice(["birch_a", "birch_c", "birch_d", "birch_e"]), x + rnd.randint(-8, 8), by + rnd.randint(-16, 16), rnd.choice([0.8, 0.95, 1.0]))
        if rnd.random() < 0.15:
            c.fir(im, x, by, rnd.randint(40, 56), rnd.randint(24, 34))
    for x in range(-40, 1020, 38):
        by = rnd.randint(470, 555)
        c.birch(im, rnd.choice(["birch_a", "birch_c", "birch_e"]), x, by, 0.9)
    q.shrine(im, 330, 180)
    q.sign(im, 470, 128, "", with_text=False)
    q.sign(im, 470, 500, "", with_text=False)
    q.sign(im, 470, 400, "", size=7, with_text=False)
    return q.grade(im, "birch")


def ground_130():
    random.seed(130)
    im = Image.new("RGBA", (c.CW, c.CH), (92, 102, 79, 255))
    c.build_ground(im)
    mask = c.path_mask(im.size, [P(470, -60), P(470, 160), P(470, 300), P(470, 440), P(470, 600)], 64)
    base.paint_dirt(im, mask, 130)
    tree_lines(im, q.OATH_FIRS, "oath", 131)
    for x, y, s in [(270, 220, 0.9), (310, 235, 0.8), (650, 230, 0.85), (690, 245, 0.75), (300, 380, 0.8), (660, 390, 0.9)]:
        q.grave(im, x, y, s)
    q.broken_oath(im, 650, 360)
    q.bell_ruin(im, 300, 260)
    # Full ruined abbey at the north end, door facing the road (south).
    q.abbey(im, 470, 120)
    im = q.grade(im, "oath")
    return im


def ground_140():
    random.seed(140)
    im = Image.new("RGBA", (c.CW, c.CH), (112, 109, 78, 255))
    c.build_ground(im)
    mask = c.path_mask(im.size, [P(-60, 290), P(160, 290), P(380, 290), P(600, 290), P(820, 290), P(1020, 290)], 64)
    base.paint_dirt(im, mask, 140)
    tree_lines(im, q.ASH_FIRS, "ash", 141)
    q.ash_waystation(im, 610, 210)
    q.charred_cart(im, 310, 360)
    for x, y in [(260, 180), (700, 380), (490, 420), (800, 180)]:
        q.lava(im, x, y)
    im = q.grade(im, "ash")
    return im


def main():
    for key, fn in {"route_120": ground_120, "route_130": ground_130, "route_140": ground_140}.items():
        out = os.path.join(ROOT, "scenes", "visual", "assets", key)
        os.makedirs(out, exist_ok=True)
        fn().convert("RGB").save(os.path.join(out, key + "_ground.png"))
        print("saved", key)


if __name__ == "__main__":
    main()
