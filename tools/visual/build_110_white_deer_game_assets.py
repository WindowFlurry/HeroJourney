"""In-game visual assets for 110 Graydeer Way and White Deer Town."""

from __future__ import annotations

import os
import random
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_110_town_concepts as q

ROOT = q.ROOT
ROUTE_OUT = os.path.join(ROOT, "scenes", "visual", "assets", "route_110")
TOWN_OUT = os.path.join(ROOT, "scenes", "visual", "assets", "white_deer")
os.makedirs(ROUTE_OUT, exist_ok=True)
os.makedirs(TOWN_OUT, exist_ok=True)


def route_ground():
    random.seed(110)
    im = Image.new("RGBA", (q.CW, q.CH), q.ROUTE_GRASS + (255,))
    q.c.build_ground(im)
    road = q.mask_line(im.size, [q.P(-60, 300), q.P(100, 302), q.P(250, 298), q.P(420, 300), q.P(620, 300), q.P(790, 302), q.P(1000, 300)], 62)
    q.paint_dirt(im, road, 21)
    q.river(im)
    q.bridge(im)
    q.tree_row(im, q.PINES, 22, top=True, bottom=True, side=True)
    return q.dusk_cool(im)


def town_ground():
    random.seed(111)
    im = Image.new("RGBA", (q.CW, q.CH), q.TOWN_GRASS + (255,))
    q.c.build_ground(im)
    main = q.mask_line(im.size, [q.P(-60, 300), q.P(100, 300), q.P(250, 300), q.P(420, 300), q.P(620, 300), q.P(790, 300), q.P(1000, 300)], 84)
    vert = q.mask_line(im.size, [q.P(470, -60), q.P(470, 120), q.P(470, 300), q.P(470, 460), q.P(470, 600)], 84)
    from PIL import ImageChops
    m = ImageChops.lighter(main, vert)
    d = ImageDraw.Draw(m)
    d.ellipse([q.P(330, 210)[0], q.P(330, 210)[1], q.P(610, 390)[0], q.P(610, 390)[1]], fill=255)
    for pts in [
        [q.P(470, 300), q.P(187, 270), q.P(187, 155)],
        [q.P(470, 260), q.P(415, 220), q.P(415, 156)],
        [q.P(560, 280), q.P(680, 230), q.P(720, 160)],
        [q.P(470, 340), q.P(350, 390), q.P(205, 405)],
        [q.P(560, 340), q.P(660, 390), q.P(740, 405)],
    ]:
        mm = q.mask_line(im.size, pts, 34)
        m = ImageChops.lighter(m, mm)
    q.paint_cobble(im, m, 32)
    dock_path = q.mask_line(im.size, [q.P(620, 370), q.P(710, 400), q.P(800, 420), q.P(846, 438)], 28)
    q.paint_cobble(im, dock_path, 33)

    q.building(im, 100, 82, 175, 69, "hotel", "旅馆")
    q.building(im, 335, 80, 160, 72, "church", "教会")
    q.building(im, 610, 82, 220, 72, "guild", "冒险者公会")
    q.building(im, 120, 350, 170, 58, "shop", "商店")
    q.building(im, 650, 350, 180, 58, "forge", "铁匠铺")
    q.fountain(im)
    q.town_gate(im, 42, 300, "", False)
    q.dock(im)

    old = q.c.FIRS
    q.c.FIRS = q.PINES_WARM
    rnd = random.Random(34)
    for x in range(-20, 1000, 38):
        q.c.fir(im, x, rnd.randint(10, 58), rnd.randint(44, 64), rnd.randint(26, 40))
        if rnd.random() < 0.18:
            q.c.birch(im, "birch_e", x + 12, rnd.randint(24, 58), 0.8)
    for x in range(-20, 700, 38):
        q.c.fir(im, x, rnd.randint(506, 560), rnd.randint(46, 66), rnd.randint(26, 42))
    for y in range(70, 380, 54):
        if not (220 <= y <= 360):
            q.c.fir(im, rnd.randint(-25, 12), y, rnd.randint(42, 58), rnd.randint(24, 36))
        q.c.fir(im, rnd.randint(950, 1000), y + rnd.randint(-8, 8), rnd.randint(42, 58), rnd.randint(24, 36))
    q.c.FIRS = old

    for x, y in [(250, 300), (610, 300), (100, 250), (830, 300), (470, 200)]:
        q.c.paste(im, q.c.assets["lantern"], q.P(x, y)[0], q.P(x, y)[1], anchor="bottom")
    for x, y in [(250, 356), (300, 350), (620, 350), (660, 402), (300, 402)]:
        q.c.paste(im, q.c.assets["barrel"] if (x + y) % 3 else q.c.assets["crate"], q.P(x, y)[0], q.P(x, y)[1], anchor="bottom")
    q.c.handcart(im, q.P(560, 350)[0], q.P(560, 350)[1])
    for x, y in [(600, 86), (840, 86), (390, 288)]:
        d = ImageDraw.Draw(im, "RGBA")
        d.rectangle([q.P(x, y)[0] - 1, q.P(x, y)[1] - 54, q.P(x, y)[0] + 1, q.P(x, y)[1]], fill=(74, 54, 38, 255))
        d.rectangle([q.P(x, y)[0] - 8, q.P(x, y)[1] - 52, q.P(x, y)[0] + 8, q.P(x, y)[1] - 31], fill=(230, 223, 202, 255))
        d.line([(q.P(x, y)[0], q.P(x, y)[1] - 48), (q.P(x, y)[0], q.P(x, y)[1] - 35)], fill=(110, 86, 58, 255), width=1)
        d.line([(q.P(x, y)[0], q.P(x, y)[1] - 44), (q.P(x, y)[0] - 5, q.P(x, y)[1] - 49)], fill=(110, 86, 58, 255), width=1)
        d.line([(q.P(x, y)[0], q.P(x, y)[1] - 44), (q.P(x, y)[0] + 5, q.P(x, y)[1] - 49)], fill=(110, 86, 58, 255), width=1)
    return q.warm_town(im)


def crop_sprite(draw_fn, box, name):
    im = Image.new("RGBA", (q.CW, q.CH), (0, 0, 0, 0))
    draw_fn(im)
    im.crop(box).save(os.path.join(ROUTE_OUT, name))


def signpost_asset():
    im = Image.new("RGBA", (64, 58), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([30, 16, 34, 57], fill=(74, 54, 38, 255))
    d.rectangle([4, 4, 60, 22], fill=(88, 66, 44, 255), outline=(40, 30, 22, 255), width=1)
    d.rectangle([6, 6, 58, 20], fill=(100, 76, 50, 255))
    for yy in (9, 13, 17):
        d.line([(9, yy), (55, yy)], fill=(76, 57, 40, 90), width=1)
    return im


def main():
    route_ground().convert("RGB").save(os.path.join(ROUTE_OUT, "route_110_ground.png"))
    crop_sprite(q.deer_stone, (q.MX + 220, q.MY + 120, q.MX + 390, q.MY + 290), "deer_stone.png")
    crop_sprite(q.rest_stop, (q.MX + 550, q.MY + 105, q.MX + 730, q.MY + 240), "rest_stop.png")
    crop_sprite(lambda im: q.town_gate(im, 900, 300, ""), (q.MX + 790, q.MY + 170, q.MX + 1015, q.MY + 345), "white_deer_gate.png")
    signpost_asset().save(os.path.join(ROUTE_OUT, "signpost.png"))
    town_ground().convert("RGB").save(os.path.join(TOWN_OUT, "white_deer_ground.png"))
    print("route/town game assets saved")


if __name__ == "__main__":
    main()
