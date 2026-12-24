# Pixel artwork for the three overworlds. Regenerate with Python, NumPy and Pillow.
from pathlib import Path
import base64
import random
import re
import sys
from math import sin, cos, pi
import numpy as np
from PIL import Image, ImageDraw, ImageColor, ImageOps, ImageFilter

P = Path(__file__).resolve().parents[2]
G = P / "graphics"
A = P / "scenes/visual/assets"


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(rgb(a), rgb(b)))


R = random.Random(32)
r = R.randint
ch = R.choice


def pal(s):
    return ["#" + i for i in s.split()]


wood = pal("201924 39232a 56322a 77432c a56137 c98a50 e4b174 f5da98")
gold = pal("321d2b 6b3930 99482c c67432 e8a749 ffd379 fff1ae ffffe4")
slate = pal("101525 1b2330 273445 374553 526473 74878a 9cafac c4d5c8")
green = pal("0c1d24 102e30 1d4339 34573c 607039 86953f afb653 d5cb72")
wine = pal("231726 452332 6a2833 963334 bc5037 e78a54")
teal = pal("102332 123541 164753 21616a 387f84 65a6a2 99d3c6 d3efd9")


def rgb(c):
    return ImageColor.getrgb(c)


def start(c, seed=100, w=480, h=270):
    global im, d, Y, X, lit, N, S, F
    R.seed(seed)
    ng = np.random.default_rng(seed)
    Y, X = np.mgrid[:h, :w]
    lit = []

    def noise(a, b):
        return (
            np.asarray(
                Image.fromarray(ng.integers(0, 256, (b, a), dtype=np.uint8)).resize(
                    (w, h), Image.Resampling.BICUBIC
                ),
                float,
            )
            / 128
            - 1
        )

    N = (
        noise(w // 48, h // 30) * 0.65
        + noise(w // 14, h // 8) * 0.26
        + noise(w // 5, h // 4) * 0.12
    )
    S = noise(w // 4, h // 3) * 0.72 + noise(w, h) * 0.28
    F = noise(w, h)
    im = Image.new("RGB", (w, h), c)
    d = ImageDraw.Draw(im, "RGBA")


def box(x, y, w, h, c):
    if w > 0 and h > 0:
        d.rectangle([x, y, x + w - 1, y + h - 1], c)


def ln(a, c, w=1):
    d.line(a, c, w)


def poly(a, c):
    d.polygon(a, c)


def el(x, y, a, b, c=None, edge=None, w=1):
    d.ellipse([x - a, y - b, x + a, y + b], c, edge, w)


def gem(x, y, a, b, c):
    poly([(x - a, y), (x, y - b), (x + a, y), (x, y + b)], c)


def add(x, y, a, b, c):
    lit.append((x, y, a, b, c))


def shade(x, y, a, b=5):
    el(x - 3, y + 1, a + 3, b, (9, 10, 21, 76))
    el(x, y, a, b * 0.64, (9, 9, 19, 125))


def pix(arr):
    im.paste(Image.fromarray(np.clip(arr, 0, 255).astype("uint8")))


def fill(mask, c):
    a = np.array(im)
    a[mask] = rgb(c)
    pix(a)


def grade(k=0.21, light=(1, 1, 1)):
    data = np.asarray(im, dtype=float) * np.array(light)
    for x, y, a, b, c in lit:
        left = max(0, int(x - 1.7 * a))
        t = max(0, int(y - 1.7 * b))
        u = min(im.width, int(x + 1.7 * a))
        v = min(im.height, int(y + 1.7 * b))
        if left >= u or t >= v:
            continue
        z = np.exp(
            -2 * (((X[t:v, left:u] - x) / a) ** 2 + ((Y[t:v, left:u] - y) / b) ** 2)
        )
        data[t:v, left:u] += z[:, :, None] * c
    data *= np.clip(
        1.055
        - k
        * (
            ((X - im.width / 2) / (im.width / 2)) ** 2
            + ((Y - im.height / 2) / (im.height / 2)) ** 2
        ),
        0.45,
        1,
    )[:, :, None]
    pix(data)
    lit.clear()


def art(path, x, y, rect=None, size=None, tint=None, mirror=False, center=False):
    a = Image.open(path).convert("RGBA")
    if rect:
        a = a.crop(rect)
    if mirror:
        a = ImageOps.mirror(a)
    if size:
        a = a.resize(size, 0)
    if tint:
        a = Image.fromarray(
            np.clip(np.array(a) * np.array((*tint, 1)), 0, 255).astype("uint8")
        )
    im.paste(
        a, (int(x - a.width // 2), int(y - (a.height // 2 if center else a.height))), a
    )


def glints(n, x, y, w, h, c=(255, 211, 108), glow=False):
    for _ in range(n):
        u = r(x, x + w)
        v = r(y, y + h)
        box(u, v, 1, 1, (*c, r(80, 255)))
        if glow and r(0, 3) == 0:
            box(u, v, 2, 2, (*c, 203))
            add(u, v, 8, 8, (62, 38, 6))


def turf(p, level=3):
    z = N * 1.4 + S * 0.38 + F * 0.09
    pix(
        np.array(list(map(rgb, p)))[
            np.clip(np.floor(z + level + 0.5).astype(int), 0, len(p) - 1)
        ]
    )


def rock(x, y, a=9, p=slate):
    b = max(3, int(a * 0.72))
    shade(x, y, a, 3)
    poly(
        [
            (x - a, y),
            (x - a + 1, y - b // 2),
            (x - a // 3, y - b),
            (x + a // 2, y - b + 1),
            (x + a, y - 2),
            (x + a - 2, y + 1),
            (x - a // 2, y + 2),
        ],
        p[0],
    )
    poly(
        [
            (x - a + 2, y - 2),
            (x - a + 3, y - b // 2),
            (x - a // 3, y - b),
            (x + a // 2, y - b + 1),
            (x + a - 2, y - 2),
            (x, y),
        ],
        p[3],
    )
    poly(
        [
            (x - a + 3, y - b // 2),
            (x - a // 3, y - b),
            (x + a // 2, y - b + 1),
            (x + 1, y - b // 2),
        ],
        p[5],
    )
    poly([(x + 2, y - 1), (x + a // 2, y - b + 1), (x + a - 2, y - 2)], p[2])
    box(x - a // 3, y - b, max(1, a // 2), 1, p[6])


def grass(x, y, p=green, flower=False):
    for i in range(r(3, 7)):
        a = x + r(-5, 5)
        b = y + r(-2, 2)
        h = r(3, 8)
        u = a + r(-4, 4)
        ln([(a, b), (u, b - h)], p[2], 2)
        ln([(a, b - 2), (u, b - h)], p[r(3, 5)])
        box(u, b - h, 2, 1, p[6])
        if flower and i == 2:
            gem(u, b - h - 1, 2, 2, ch(["#f2cc84", "#edb489", "#efddbb"]))
            box(u, b - h, 1, 1, gold[3])


def bush(x, y, a=14, p=green):
    for _ in range(a):
        u = x + r(-a, a)
        v = y + r(-a // 2, a // 2)
        el(u, v, 6, 4, p[1])
        el(u - 1, v - 2, 5, 3, p[2])
        el(u - 2, v - 4, 3, 2, p[3])
        box(u - 3, v - 5, 3, 1, p[4])
    for j in range(a // 3):
        grass(x + r(-a, a), y + r(-a // 2, a // 2), p, j % 3 == 1)


def flare(x, y, k=1):
    for i in range(9):
        a = x + r(-7, 7)
        b = r(7, 22)
        poly(
            [
                (a - 4, y),
                (a + 1, y - b // 2),
                (a - r(0, 4), y - b),
                (a + 4, y - b // 2),
                (a + 4, y),
            ],
            ch(["#c33b1f", "#eb6428", "#f59428"]),
        )
    gem(x, y - 7, 6, 9, "#ffc243")
    gem(x - 2, y - 6, 3, 8, "#fff3ac")
    gem(x + 4, y - 10, 2, 6, "#ffd956")
    glints(13, x - 6, y - 41, 18, 28)
    add(x, y - 10, 20, 24, (104 * k, 61 * k, 8))
    add(x, y - 10, 62, 52, (99 * k, 46 * k, 4))
    add(x, y, 101, 61, (54 * k, 20 * k, 0))


def fire(x, y):
    el(x, y, 30, 13, "#39232b")
    el(x, y, 25, 10, "#612823")
    for i in range(13):
        rock(
            x + round(27 * cos(i * pi * 2 / 13)),
            y + round(11 * sin(i * pi * 2 / 13)),
            r(5, 8),
        )
    for s in [-1, 1]:
        ln([(x - 16, y - s * 4), (x + 16, y + s * 4)], wood[0], 6)
        ln([(x - 16, y - s * 4 - 1), (x + 16, y + s * 4 - 1)], wood[3], 3)
    flare(x, y - 1, 0.76)


def lamp(x, y, post=True):
    if post:
        shade(x - 10, y, 8, 2)
        box(x - 12, y - 47, 5, 47, wood[0])
        box(x - 11, y - 47, 2, 44, wood[4])
        box(x - 15, y - 45, 20, 4, wood[1])
        box(x - 14, y - 45, 20, 1, wood[5])
        ln([(x - 8, y - 35), (x, y - 43)], wood[2], 2)
        y -= 27
    box(x - 5, y - 12, 11, 14, wood[0])
    box(x - 3, y - 10, 7, 10, gold[4])
    box(x - 2, y - 9, 4, 8, gold[6])
    box(x, y - 11, 1, 11, wood[3])
    box(x - 6, y - 1, 13, 2, wood[1])
    gem(x, y - 13, 7, 4, wood[2])
    box(x - 3, y - 15, 5, 1, gold[4])
    box(x - 1, y - 19, 3, 3, wood[1])
    add(x, y - 5, 19, 20, (86, 47, 7))
    add(x, y - 5, 48, 41, (45, 23, 1))


def banner(x, y, h=40, col=wine):
    box(x - 12, y, 25, 3, wood[2])
    box(x - 12, y, 25, 1, gold[4])
    for i in range(-8, 9):
        box(x + i, y + 2, 1, h - abs(i) - r(0, 3), col[3 if -3 <= i <= 3 else 2])
    for s in [-1, 1]:
        box(x + 7 * s, y + 3, 1, h - 15, gold[3])
    el(x, y + 15, 5, 6, None, gold[4])
    gem(x, y + 16, 2, 11, gold[5])
    box(x - 5, y + 16, 11, 1, gold[5])


def crate(x, y):
    shade(x, y, 14)
    box(x - 11, y - 21, 23, 22, wood[0])
    box(x - 9, y - 19, 19, 18, wood[2])
    box(x - 9, y - 19, 19, 3, wood[5])
    box(x - 9, y - 15, 19, 14, wood[3])
    for i in [-8, 7]:
        box(x + i, y - 15, 2, 14, wood[5])
        box(x + i, y - 14, 1, 1, wood[1])
    ln([(x - 6, y - 2), (x + 7, y - 14)], wood[1], 3)
    ln([(x - 6, y - 3), (x + 7, y - 15)], wood[5], 2)


leaves = [
    green,
    pal("1d2327 373129 64422b 90582a b87929 d69835 e9b74b f6d77c"),
    pal("1b2525 283932 47522b 737031 9b8f32 b6a93c d9c557 f0da79"),
]


def birch(x, y, k=1, kind=0, dim=False):
    a = int(32 * k)
    h = int(59 * k)
    w = max(2, round(4 * k))
    p = leaves[kind]
    if dim:
        p = [mix(c, "#0a1925", 0.55) for c in p]
    q = (
        pal("23232a 54483d 968067 cdbb89 f1dda5")
        if not dim
        else pal("161c20 292b2b 404035 65593e 847651")
    )
    shade(x, y, a - 4, 7)
    poly(
        [
            (x - w, y - 3),
            (x + w, y - 3),
            (x + int(k * 48), y + 22),
            (x + int(k * 35), y + 22),
        ],
        (21, 24, 32, 41),
    )
    for j in [-1, 1]:
        ln(
            [
                (x, y - 19),
                (x + int(9 * k) * j, y - int(h * 0.56)),
                (x + int(14 * k) * j, y - h),
            ],
            q[0],
            w + 1,
        )
        ln(
            [
                (x, y - 19),
                (x + int(9 * k) * j, y - int(h * 0.56)),
                (x + int(14 * k) * j, y - h),
            ],
            q[3],
            w - 1,
        )
    for i in range(h):
        u = x + int(2 * sin(i * 0.12))
        v = y - i
        b = w + max(0, 5 - i) // 2
        box(u - b - 1, v, 2 * b + 2, 1, q[0])
        box(u - b, v, 2 * b - 1, 1, q[2])
        box(u - b, v, b, 1, q[4])
        box(u + 1, v, b - 2, 1, q[3])
        if i % 9 < 2:
            box(u + (1 if i % 18 < 2 else -b), v, b, 1, q[0])
        elif r(1, 6) == 1:
            box(u + r(-b, 1), v, r(1, b), 1, q[1])
    grass(x - 4, y + 2, p)
    grass(x + 4, y + 1, p)
    for px, py, rad in [
        (0, 0, 24),
        (-16, -1, 14),
        (16, 0, 15),
        (6, -15, 18),
        (-13, -15, 16),
        (-4, -26, 13),
    ]:
        u = x + int(k * px)
        v = y - h + int(py * k)
        b = int(rad * k)
        el(u, v, b, int(b * 0.8), p[1])
        el(u - 1, v - 3, b - 1, int(b * 0.72), p[2])
        for j in range(b * 2):
            t = R.random() * pi * 2
            z = R.random() ** 0.53
            i = int(cos(t) * b * z)
            m = int(sin(t) * b * 0.75 * z)
            f = max(1, min(6, int(3.7 - (m + i * 0.65) * 2.5 / b) + r(-1, 0)))
            s = r(2, max(3, int(6 * k)))
            el(u + i, v + m - 3, s, s * 0.74, p[f])
            box(u + i - s, v + m - s - 2, s + 1, 2, p[f + 1])
    for j in range(a):
        u = x + r(-a, a)
        v = y - h + r(-a, a // 3)
        box(u, v, r(1, 4), 2, p[ch([3, 5, 6, 7])])


def tent(x, y, blue=False):
    p = (
        pal("25212a 423039 744733 985939 b67a49 e1a866 f5ca83")
        if not blue
        else pal("132431 1a323d 214653 325d67 477778 78a89d bbd9ba")
    )
    shade(x, y, 55, 9)
    poly(
        [(x - 50, y), (x - 20, y - 53), (x + 21, y - 57), (x + 54, y - 9), (x + 6, y)],
        p[0],
    )
    poly([(x - 18, y - 52), (x + 21, y - 55), (x + 50, y - 11), (x + 7, y - 4)], p[3])
    for i in range(3):
        u = x - 17 + i * 13
        v = y - 52 - i
        poly([(u, v), (u + 12, v), (u + 38, v + 45), (u + 25, v + 47)], p[4 - i % 2])
        ln([(u, v), (u + 26, v + 46)], p[5])
    poly([(x - 48, y - 2), (x - 20, y - 54), (x + 6, y - 2)], p[5])
    poly([(x - 39, y - 2), (x - 20, y - 45), (x - 4, y - 2)], p[1])
    poly([(x - 39, y - 2), (x - 20, y - 38), (x - 12, y - 3)], p[0])
    ln([(x - 49, y - 1), (x - 20, y - 55), (x + 24, y - 57)], p[6], 2)
    ln([(x - 22, y - 58), (x + 8, y - 1)], p[2], 2)
    for s in [-1, 1]:
        ln([(x + s * 20, y - 53), (x + s * 62, y + 3)], wood[6])
        box(x + s * 62 - 2, y - 3, 4, 10, wood[1])
    box(x - 21, y - 71, 3, 21, wood[2])
    poly(
        [
            (x - 18, y - 71),
            (x + 3, y - 68),
            (x - 5, y - 64),
            (x + 1, y - 59),
            (x - 18, y - 61),
        ],
        wine[3],
    )
    gem(x - 13, y - 66, 2, 4, gold[5])


def log(x, y):
    shade(x, y, 21, 4)
    box(x - 21, y - 11, 43, 12, wood[1])
    box(x - 20, y - 10, 41, 6, wood[3])
    box(x - 20, y - 9, 38, 2, wood[5])
    el(x + 20, y - 5, 5, 6, wood[6], wood[0])
    el(x + 20, y - 5, 2, 3, None, wood[3])
    for i in [-13, 9]:
        box(x + i, y - 11, 2, 11, wood[2])


def bridge(fixed=False):
    for s in [-1, 1]:
        x = 240 + s * 13
        box(x - 2, 82, 5, 128, wood[1])
        box(x - 1, 82, 1, 128, wood[4])
        if not fixed:
            box(x - 2, 130, 5, 40, (0, 0, 0, 0))
    for i in range(16):
        if not fixed and 6 <= i <= 10:
            continue
        y = 82 + 8 * i
        x = 224 + r(-1, 1)
        box(x - 1, y, 34, 8, wood[0])
        box(x, y, 32, 6, wood[ch([3, 4])])
        box(x, y, 31, 1, wood[5])
        box(x + 5, y + 3, r(4, 21), 1, wood[2])
        for j in [-1, 1]:
            box(239 + 12 * j, y + 2, 2, 2, wood[1])
    for s in [-1, 1]:
        x = 240 + s * 19
        for y in [91, 132, 176, 213]:
            box(x - 3, y - 22, 7, 23, wood[0])
            box(x - 2, y - 20, 3, 20, wood[4])
            el(x, y - 22, 3, 2, wood[6])
            box(x - 3, y - 17, 7, 3, wood[5])
        for j in [78, 119, 163]:
            if j == 119 and not fixed:
                continue
            ln([(x, j), (x - 2 * s, j + 23), (x, j + 42)], wood[5], 2)
    if not fixed:
        for x, y in [(224, 131), (246, 131), (229, 158), (243, 165)]:
            poly(
                [
                    (x, y),
                    (x + 7, y - 3),
                    (x + 12, y + 5),
                    (x + 6, y + 3),
                    (x + 3, y + 8),
                ],
                wood[4],
            )


salty = pal("15212a 223238 294342 41625c 647961 98a476 b5b983 d6ce8a")
basalt = pal("101a26 1a2330 253242 32404b 3e5059 526368 6b7d80 98a5a0")


def boardwalk(x, y, w, h):
    box(x - w // 2, y, w, h, wood[0])
    for j in range(y, y + h, 8):
        a = x - w // 2 + r(-2, 2)
        box(a, j, w, 7, wood[2])
        box(a, j, w, 5, ch([wood[3], wood[4]]))
        box(a, j, w - 1, 1, wood[5])
        box(a + r(1, 9), j + 3, r(6, 19), 1, wood[2])
        for s in [-1, 1]:
            box(x + (w // 2 - 5) * s, j + 2, 2, 2, wood[1])
    for j in range(y + 6, y + h, 32):
        for s in [-1, 1]:
            a = x + (w // 2) * s
            box(a - 4, j - 13, 9, 17, wood[1])
            box(a - 2, j - 13, 5, 15, wood[3])
            el(a, j - 13, 4, 3, wood[6], wood[0])
            box(a - 4, j - 6, 9, 3, wood[5])


def wreck():
    shade(240, 149, 149, 21)
    art(A / "coast/shipwreck_refined.png", 240, 151, tint=(1.24, 1.26, 1.24))
    for i in range(5):
        ln(
            [
                (114 + i * 3, 108 + i * 6),
                (174 + i * 3, 126 + i * 4),
                (225, 139 + i * 2),
                (310, 129 + i * 4),
                (363 - i * 2, 110 + i * 6),
            ],
            ch([wood[3], wood[2], wood[1]]),
            3,
        )
    for i in range(9):
        u = 131 + i * 26
        v = int(125 - (abs(u - 240) / 27) ** 1.15 * 2.8)
        box(u - 4, v - 5, 10, 12, wood[0])
        box(u - 3, v - 3, 7, 7, wood[4])
        box(u - 2, v - 2, 5, 6, wood[1])
        box(u - 3, v + 3, 7, 1, wood[5])
    for x, y in [(145, 107), (333, 107), (303, 128)]:
        ln([(x, y), (x + 3, y + 18)], teal[1], 2)
        grass(x, y + 14, salty)
    for u in (160, 297):
        x = u - 17
        y = r(1, 18)
        ln([(u, 96), (x, y)], wood[0], 6)
        ln([(u - 1, 89), (x - 1, y)], wood[4], 2)
        ln([(x, y), (u - 66, 78)], wood[1])
        ln([(x, y), (u + 57, 79)], wood[1])
        ln([(x - 23, y + 24), (x + 39, y + 15)], wood[2], 4)
        poly(
            [(x, y), (x + 26, y + 3), (x + 17, y + 7), (x + 21, y + 11), (x, y + 9)],
            wine[3],
        )
        if u > 200:
            poly(
                [
                    (x - 18, y + 24),
                    (x + 35, y + 17),
                    (x + 50, y + 45),
                    (x + 37, y + 40),
                    (x + 37, y + 59),
                    (x + 24, y + 43),
                    (x + 11, y + 53),
                    (x + 3, y + 39),
                    (x - 4, y + 55),
                ],
                "#b39f78",
            )
            ln([(x - 18, y + 24), (x + 33, y + 17), (x + 42, y + 37)], "#dfc996", 2)
            gem(x + 17, y + 34, 4, 8, wine[2])
    for u in [219, 260]:
        lamp(u, 139, False)


def door(x, y):
    el(x, y - 21, 12, 12, wood[0])
    box(x - 12, y - 21, 25, 22, wood[0])
    el(x, y - 21, 9, 9, wood[3])
    box(x - 9, y - 21, 19, 21, wood[3])
    for a in [-7, -3, 1, 5]:
        box(x + a, y - 25, 1, 25, wood[1])
        box(x + a + 1, y - 24, 1, 24, wood[4])
    for j in [7, 20]:
        box(x - 10, y - j, 21, 3, wood[1])
        box(x - 8, y - j, 17, 1, wood[5])
    el(x + 4, y - 13, 2, 2, gold[5])
    box(x - 8, y - 1, 17, 1, gold[6])
    add(x, y, 19, 10, (65, 36, 5))


def paving(x, y, w, h):
    box(x, y, w, h, basalt[1])
    j = y
    while j < y + h:
        a = r(10, 18)
        i = x
        while i < x + w:
            b = min(x + w - i, r(18, 42))
            c = ch(["#585b59", "#575858", "#4a5354", "#505757", "#595954"])
            box(i, j, b - 1, a - 1, c)
            box(i + 1, j, b - 3, 1, "#74756c")
            box(i + 1, j + 1, 1, a - 2, "#62665e")
            box(i + 1, j + a - 2, b - 2, 1, "#374049")
            if b > 12 and r(1, 5) == 1:
                ln(
                    [(i + 5, j), (i + 9, j + 3), (i + 7, j + 4), (i + 10, j + 7)],
                    basalt[2],
                )
            i += b
        j += a


def post(x, y):
    box(x - 3, y - 18, 7, 18, wood[0])
    box(x - 2, y - 18, 5, 17, wood[3])
    box(x - 2, y - 19, 2, 17, wood[4])
    box(x - 4, y - 13, 9, 3, wood[5])
    el(x, y - 19, 4, 2, wood[6], wood[0])


def tower(x, y):
    shade(x, y, 39, 8)
    for j in range(0, 101, 6):
        w = 29 - j // 9
        u = x - w
        v = y - j
        for i, c in [
            (0, basalt[1]),
            (1, "#989589"),
            (6, "#ada899"),
            (w, "#77797a"),
            (int(1.5 * w), "#555968"),
            (int(1.85 * w), "#353d4c"),
        ]:
            box(u + i, v - 6, 2 * w - i, 6, c)
        box(u + 1, v - 6, 2 * w - 2, 1, "#535762")
        box(u + 1, v - 5, w, 1, "#b3a78c")
        for a in range(u + 2 + (j // 6 % 2) * 7, x + w, 13):
            box(a, v - 5, 1, 4, "#686967")
    for j, a in [(2, 33), (37, 28), (78, 25), (103, 32)]:
        box(x - a, y - j - 6, 2 * a, 8, basalt[0])
        box(x - a + 1, y - j - 5, 2 * a - 2, 4, basalt[4])
        box(x - a + 2, y - j - 5, a + 5, 1, basalt[6])
        box(x - a, y - j - 2, 2 * a, 1, teal[2])
    box(x - 5, y - 69, 11, 19, basalt[1])
    box(x - 3, y - 66, 7, 13, gold[5])
    box(x, y - 66, 1, 13, wood[3])
    box(x - 4, y - 61, 9, 1, wood[3])
    add(x, y - 59, 19, 21, (58, 28, 4))
    banner(x + 14, y - 76, 32)
    for u in range(-29, 31, 6):
        box(x + u, y - 122, 2, 14, slate[0])
        box(x + u, y - 121, 1, 12, slate[5])
    box(x - 31, y - 123, 63, 3, slate[1])
    box(x - 30, y - 123, 61, 1, slate[5])
    box(x - 18, y - 132, 37, 24, wood[0])
    box(x - 16, y - 131, 33, 21, gold[4])
    box(x - 8, y - 131, 17, 20, gold[6])
    gem(x, y - 121, 7, 10, gold[7])
    for j in [-14, -7, 7, 14]:
        box(x + j, y - 132, 2, 24, wood[1])
    poly([(x - 25, y - 131), (x, y - 155), (x + 25, y - 131)], teal[0])
    poly([(x - 21, y - 133), (x, y - 153), (x + 6, y - 133)], teal[4])
    poly([(x - 16, y - 133), (x, y - 152), (x - 6, y - 133)], teal[5])
    box(x - 24, y - 133, 49, 2, teal[3])
    box(x - 1, y - 162, 3, 11, gold[3])
    gem(x, y - 163, 3, 5, gold[5])
    add(x, y - 121, 42, 43, (135, 72, 11))
    add(x, y - 121, 115, 79, (65, 34, 4))


def cliff(x, y, w, h, p=basalt):
    # Faceted salt-worn rock with a shaded vertical face.
    u = x
    while u < x + w:
        a = r(11, 26)
        v = y - r(0, 7)
        j = v + h + r(-6, 5)
        m = u + a // 2
        poly(
            [(u - 1, v), (u + a, v - 1), (u + a, j - 3), (m, j + 4), (u - 1, j - 1)],
            p[0],
        )
        poly([(u + 1, v), (m, v), (m - 2, j), (u + 2, j - 2)], p[2])
        poly([(m, v), (u + a - 2, v), (u + a - 3, j - 5), (m - 2, j)], p[1])
        poly([(u, v), (m - 2, v - 5), (u + a, v - 2), (m + 2, v + 4)], p[4])
        ln([(u, v), (m - 2, v - 5), (u + a, v - 2)], p[6])
        box(u + 2, v + 4, 1, r(6, 15), p[4])
        u += a - 1


def coins(x, y, rad, n, c):
    for i in range(n):
        t = i * 2 * pi / n
        u = x + round(rad * cos(t))
        v = y + round(rad * sin(t))
        gem(u, v, 4, 6, wood[0])
        gem(u, v, 2, 4, c)


def rim(x, y, a, b):
    for i in range(24):
        t = i * pi / 12

        def loc(t, r):
            return (x + round(cos(t) * r), y + round(sin(t) * r))

        poly(
            [loc(t, a), loc(t, b), loc(t + 0.255, b), loc(t + 0.255, a)],
            ch(["#303d4a", "#37424c", "#38414a", "#394751"]),
        )
        ln([loc(t, a), loc(t, b)], "#141b29", 2)


ash = pal("121522 1a1a28 252332 322c39 413742 55444a 665256 866454")


def islandpoint(t, off=0):
    return (
        560 + round(cos(t) * (490 + 26.6 * sin(5 * t) + off)),
        350 + round(sin(t) * (280 + 19.6 * cos(3 * t) + off)),
    )


def fracture(x, y, theta, steps, on):
    pts = [(x, y)]
    for j in range(steps):
        t = theta + R.uniform(-0.85, 0.85)
        x += round(r(5, 18) * cos(t))
        y += round(r(5, 13) * sin(t))
        pts.append((x, y))
    ln(pts, ash[0], 5)
    ln(pts, "#873930" if on else "#543339", 2)
    for j, (u, v) in enumerate(pts[:-1]):
        tone = ch(["#ff9740", "#e96b29", "#ad3e1e"])
        if j % 5 < 3:
            ln([(u, v), pts[j + 1]], tone if on else "#ae4930", 1)
        if j % 4 == 0:
            add(u, v, 25, 19, (63, 13, 1) if on else (29, 6, 0))


def lavaheart(x, y, hot):
    for j in [82, 72, 53]:
        el(x, y, j, round(j * 0.6), ash[1] if j == 82 else ash[2], ash[4])
    for i in range(22):
        t = 2 * pi * i / 22
        u = x + round(64 * cos(t))
        v = y + round(36 * sin(t))
        rock(u, v + 6, r(8, 15), ash)
    for i, (a, c) in enumerate(
        [
            (51, "#321923"),
            (45, "#742727"),
            (37, "#a04229"),
            (30, "#d36732"),
            (20, "#ffa340"),
            (10, "#ffda73"),
        ]
    ):
        pts = []
        for j in range(24):
            t = pi * j / 12
            z = a + r(-4, 3)
            pts.append((x + round(z * cos(t)), y + round(z * 0.55 * sin(t))))
        poly(pts, c if hot else mix(c, "#34202a", 0.34))
    for j in range(19):
        box(x + r(-24, 24), y + r(-9, 8), r(2, 8), 1, "#ffbd58" if hot else "#ce6b33")
    add(x, y, 129, 92, (100, 28, 0) if hot else (51, 17, 1))
    add(x, y, 46, 30, (71, 47, 5) if hot else (50, 13, 0))


def blackrock(x, y, shard, hot):
    width = 25 if shard else 32
    height = 34 if shard else 72
    shade(x, y + height - 6, width, 9)
    el(x, y + height - 10, width, 11, ash[0])
    el(x, y + height - 14, width, 10, "#544254")
    el(x, y + height - 15, width - 2, 8, "#211e30")
    art(
        A
        / "final_island"
        / ("obsidian_shard_refined.png" if shard else "obsidian_pillar_refined.png"),
        x,
        y - 4,
        center=True,
        tint=(1.13, 1.28, 1.35),
    )
    if not shard:
        for j in [-11, 8]:
            ln([(x - 21, y + j), (x - 5, y + j + 5), (x + 20, y + j - 3)], "#151525", 4)
            ln([(x - 21, y + j), (x - 5, y + j + 5), (x + 20, y + j - 3)], "#9d694b", 1)
        gem(x - 4, y + 4, 6, 14, "#161020")
        gem(x - 4, y + 4, 4, 10, gold[3])
        gem(x - 4, y + 4, 3, 8, ash[1])
        gem(x - 4, y + 4, 1, 5, gold[5])
        add(x - 4, y + 4, 24, 36, (55, 20, 1) if hot else (31, 15, 1))
    add(x, y + height - 19, 30, 32, (68, 15, 2) if hot else (33, 10, 2))


def island(hot):
    start("#222134", 87, 1120, 700)
    turf(ash)
    base = im.copy()
    turf(teal, 1)
    for i in range(2300):
        box(r(0, 1117), r(0, 695), r(2, 15), 1, ch(["#2e4858", "#1a3143", "#1c384b"]))

    def hull(off, dy=0):
        return [
            (u, v + dy)
            for u, v in [islandpoint(i * 2 * pi / 144, off) for i in range(144)]
        ]

    for off, dy, c in [
        (22, 15, "#244050"),
        (13, 15, "#365765"),
        (9, 14, "#1e3142"),
        (4, 17, "#121a2c"),
        (0, 10, "#322937"),
    ]:
        poly(hull(off, dy), c)
    for j in range(650):
        t = R.random() * 2 * pi
        u, v = islandpoint(t, r(6, 22))
        box(u, v + 15, r(1, 8), 1, ch([teal[3], slate[5], teal[4]]))
    mask = Image.new("L", im.size)
    ImageDraw.Draw(mask).polygon(hull(0), 255)
    im.paste(base, (0, 0), mask)
    for j in range(213):
        t = 2 * pi * j / 213
        u, v = islandpoint(t, -4)
        rock(u, v + 3, r(7, 16), ash)
        if j % 3 == 0:
            rock(u - 9, v - 5, r(4, 8), slate)
        if j % 9 == 0:
            fracture(u, v, t + pi, 5, hot)
    for i in range(630):
        t = R.random() * 2 * pi
        u, v = islandpoint(t, -r(19, 116))
        box(u, v, r(1, 5), 2, ch([ash[1], ash[4], ash[5]]))
        if i % 19 == 0:
            rock(u, v, r(5, 10), ash)
    for j in range(10):
        t = 2 * pi * j / 10 + 0.13
        fracture(560 + round(cos(t) * 49), 350 + round(sin(t) * 30), t, r(5, 10), hot)
    # A fractured basalt rosette, deliberately darker than live targeting effects.
    for j in range(28):
        t = j * pi / 14
        z = t + 0.204

        def cp(t, s):
            return (560 + round(cos(t) * s), 350 + round(sin(t) * s * 0.65))

        if j in [7, 12, 13, 21]:
            continue
        poly([cp(t, 116), cp(t, 138), cp(z, 138), cp(z, 116)], ash[1])
        poly(
            [cp(t + 0.01, 118), cp(t + 0.01, 135), cp(z, 135), cp(z, 118)],
            ch([ash[3], ash[4]]),
        )
        ln([cp(t, 136), cp(z, 136)], "#79564a")
        u, v = cp((t + z) / 2, 126)
        gem(u, v, 4, 5, ash[1])
        gem(u, v, 1, 3, gold[2] if hot else ash[5])
    lavaheart(560, 350, hot)
    for j in range(11):
        y = 444 + 14 * j
        w = 44 + j // 2
        box(560 - w, y, 2 * w, 14, ash[0])
        box(560 - w + 1, y, 2 * w - 2, 12, ash[3])
        box(560 - w + 1, y, 2 * w - 2, 1, ash[5])
        for k in range(2):
            box(532 + 13 * (j % 2) + k * 36, y, 1, 12, ash[1])
        for s in [-1, 1]:
            box(559 + s * (w - 5), y, 2, 12, "#936346")
    for u, v in [
        (398, 112),
        (468, 98),
        (654, 100),
        (710, 115),
        (840, 181),
        (227, 300),
        (880, 421),
        (297, 498),
    ]:
        art(G / "objects/waste_sword.png", u, v, tint=(0.72, 0.7, 0.71))
        rock(u, v, 7, ash)


def sprite(w, h):
    global im, d, lit
    lit = []
    im = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(im, "RGBA")


def save(name, image=None, gain=(1, 1, 1)):
    image = im if image is None else image
    bands = image.split()
    out = [band.point(lambda x: min(255, round(x * k))) for band, k in zip(bands, gain)]
    if image.mode == "RGBA":
        out.append(bands[3])
    file = A / (name + ".png")
    file.parent.mkdir(exist_ok=True, parents=True)
    Image.merge(image.mode, out).save(file)


def tilemask(name, w, h):
    # The first two bytes of Godot 4 TileMapLayer data are its format version;
    # each 12-byte entry starts with a pair of signed cell coordinates.
    path = P / "scenes" / (name + ".tscn")
    raw = base64.b64decode(
        re.search(
            r"tile_map_data = PackedByteArray\(.([A-Za-z0-9+/=]+)",
            path.read_text(encoding="utf8"),
        ).group(1)
    )
    assert raw[:2] == bytes(2)
    xy = np.frombuffer(raw[2:], dtype="<i2").reshape(-1, 6)[:, :2]
    out = np.zeros((h // 16, w // 16), dtype=bool)
    out[xy[:, 1] + 23, xy[:, 0] + 41] = True
    return out.repeat(16, 0).repeat(16, 1)


def feather(mask, amount):
    return (
        np.asarray(
            Image.fromarray(mask.astype("uint8") * 255).filter(
                ImageFilter.GaussianBlur(amount)
            ),
            dtype=np.float32,
        )
        / 255
    )


def woodland():
    w, h = 2272, 2048
    start("#182b38", 251, w, h)
    x = X - 656
    y = Y - 368
    land = tilemask("maps/birch_woodland_overworld", w, h)
    for layer in ["land_extension", "barren_ground", "seam_cover", "boss_ground"]:
        land |= tilemask("level/" + layer, w, h)
    land |= (x >= -300) & (x < 500) & (y < 150) & (y >= -350)
    land |= (x >= 560) & (x < 1312) & (y >= 464) & (y < 1184)
    land[
        (x >= 560)
        & (x < 608)
        & np.isin(
            y // 16,
            [29, 30, 31, 32, 33, 34, 41, 42, 43, 44, 60, 61, 62, 69, 70, 71, 72, 73],
        )
    ] = False
    land[tilemask("level/pond", w, h)] = False
    # Keep all changes at the waterline within a few pixels of the source tiles.
    edge = feather(land, 6) + N * 0.085 + S * 0.047
    tide = np.sin(y * 0.27 + N * 4 + np.cos(x / 29))
    fill((N + tide * 0.2) > 0.0, teal[1])
    fill((N + tide * 0.24) > 0.33, teal[2])
    fill((tide > 0.85) & (N + S > 0.32), teal[3])
    fill((tide > 0.93) & (N + S > 0.9), teal[4])
    for i in range(5700):
        box(r(0, w), r(0, h), r(1, 12), 1, (117, 202, 190, r(12, 72)))
    fill(edge > 0.09, teal[3])
    fill(edge > 0.23, teal[4])
    fill(edge > 0.35, teal[5])
    fill(edge > 0.43, "#263035")
    fill(edge > 0.62, "#474333")
    cover = edge > 0.8
    field = pal("2a3829 354329 47562d 596834 687439 7c8140 888947")
    for i, c in enumerate(field):
        fill(cover & (N + S * 0.29 > (i - 4) * 0.36), c)
    dry = feather(tilemask("level/barren_ground", w, h), 14) + N * 0.29 + S * 0.11
    fill(cover & (dry > 0.58), "#665837")
    fill(cover & (dry > 0.85), "#776443")
    fill(cover & (dry > 1.03), "#896e49")
    path = tilemask("level/dirt_path", w, h)
    lines = Image.new("L", im.size)
    pen = ImageDraw.Draw(lines)
    for width, pts in [
        (61, [(114, -36), (62, 32), (85, 142), (92, 220)]),
        (
            49,
            [
                (560, 606),
                (630, 697),
                (822, 745),
                (1018, 805),
                (1120, 940),
                (1190, 1094),
            ],
        ),
        (42, [(1190, 1094), (999, 1044), (761, 1055), (560, 1057)]),
        (36, [(199, 1062), (338, 1082), (400, 1142)]),
    ]:
        pen.line(
            [(u + 656, v + 368) for u, v in pts], fill=255, width=width, joint="curve"
        )
    pen.ellipse((680, 266, 840, 362), fill=255)
    soil = feather(path | (np.array(lines) > 0), 9) + N * 0.19 + S * 0.08
    for t, c in [
        (0.29, "#77643b"),
        (0.43, "#90633f"),
        (0.61, "#9e7347"),
        (1.02, "#ab8051"),
    ]:
        fill(cover & (soil > t), c)
    fill(cover & (y >= 1248), "#294243")
    fill(cover & (y >= 1248) & (N + S * 0.21 > 0), "#324948")
    for i in range(5900):
        u = r(0, w - 1)
        v = r(0, h - 1)
        if not cover[v, u] or y[v, u] >= 1248:
            continue
        if soil[v, u] > 0.52:
            box(u, v, r(1, 6), 1, ch([wood[3], wood[5]]))
        elif i % 4 == 0:
            grass(u, v, green, i % 11 == 0)
        else:
            box(u, v, r(1, 4), 2, (181, 169, 81, r(23, 89)))
    for j in range(0, h, 9):
        for i in range(0, w, 9):
            e = edge[j, i]
            if 0.47 < e < 0.93 and not (378 < x[j, i] < 422 and 1120 < y[j, i] < 1300):
                if r(0, 2) == 0:
                    rock(i, j, r(4, 9))
                else:
                    grass(i, j, green, r(1, 9) == 1)
            elif cover[j, i] and 0.24 < soil[j, i] < 0.52 and r(0, 3) == 1:
                grass(i, j)
    for u, v in [
        (36, -138),
        (-99, -131),
        (177, -140),
        (-163, -50),
        (226, 24),
        (213, 6),
        (-115, 44),
        (-96, 57),
        (158, 46),
        (628, 619),
        (777, 698),
        (852, 694),
        (924, 806),
        (995, 745),
        (1154, 890),
        (1125, 1074),
        (1288, 1062),
        (832, 1000),
        (1033, 1101),
        (120, 1014),
        (278, 1018),
        (347, 1090),
        (512, 1113),
    ]:
        bush(u + 656, v + 368, r(16, 30))
    for u, v in [
        (795, 709),
        (1108, 1000),
        (1236, 1073),
        (210, -18),
        (-116, 877),
        (474, 751),
    ]:
        for j in range(3):
            log(656 + u + j * 3, 368 + v - 8 * j)
    for j in range(2):
        ln(
            [(1650, 1147 + j * 7), (1694, 1187 + j * 7), (1740, 1254 + j * 7)],
            "#704c37",
            2,
        )
    for u, v in [(296, 1392), (668, 1397), (350, 1478), (628, 1467)]:
        for j in range(6):
            a = u + 656
            b = v + 368
            sg = 1 if u < 440 else -1
            for k in range(6):
                c = a + sg * r(6, 19)
                f = b + r(-10, 9)
                ln([(a, b), (c, f)], "#162226", 7 - k)
                ln([(a, b - 1), (c, f - 1)], "#644d37", max(1, 5 - k))
                ln([(a, b - 3), (c, f - 3)], "#93805c")
                a = c
                b = f
        bush(u + 656, v + 368, 18)
    for i in range(49):
        t = i * 2 * pi / 49
        u = 956 + round(63 * cos(t))
        v = 238 + round(48 * sin(t))
        if i % 4 == 0:
            rock(u, v, 8)
        else:
            grass(u, v, green, i % 5 == 0)
    # Raised timber platform. Its only break is the original south stair.
    for j in range(14):
        v = 1376 + j * 8
        box(784, v, 144, 8, wood[1])
        box(785, v, 142, 6, ch([wood[2], wood[3]]))
        box(786, v, 140, 1, wood[4])
        box(805 + r(0, 80), v, 1, 7, wood[1])
    for u in [784, 917]:
        box(u, 1376, 11, 112, wood[1])
        box(u + 2, 1376, 6, 112, wood[4])
    for u in [784, 864]:
        box(u, 1472, 64, 16, wood[1])
        box(u, 1473, 64, 3, wood[4])
    for j in range(3):
        box(848, 1472 + 5 * j, 16, 4, wood[5])
    for u in [789, 922]:
        for v in [1382, 1428, 1483]:
            post(u, v)
    for i in range(4):
        el(856, 1421, 40 - i * 3, 27 - i * 2, [wood[1], gold[3], wine[1], wine[2]][i])
    for u, v in [(120, -48), (200, 1050)]:
        add(u + 656, v + 368, 84, 55, (61, 27, 3))
    grade(0, (1.02, 1.12, 1.19))
    save("birch/woodland")


def birch_assets():
    woodland()
    for i, (k, style) in enumerate(
        [(0.85, 0), (0.87, 2), (0.62, 0), (1.04, 0), (0.92, 1)]
    ):
        sprite(84, 112)
        birch(42, 106, k, style)
        save("birch/tree_" + str(i), gain=(1.05, 1.24, 1.22))
    sprite(132, 84)
    tent(66, 75)
    save("birch/tent", gain=(1.17, 1.22, 1.2))
    sprite(32, 54)
    lamp(22, 51)
    save("birch/lamp")
    sprite(26, 24)
    crate(13, 22)
    save("birch/crate")
    frames = Image.new("RGBA", (216, 60))
    for i in range(3):
        sprite(72, 60)
        fire(36, 43)
        frames.paste(im, (i * 72, 0))
    save("birch/fire", frames, gain=(1.3, 1.45, 1.25))
    for fixed in [False, True]:
        sprite(290, 225)
        bridge(fixed)
        save(
            "birch/bridge_" + ("whole" if fixed else "broken"),
            im.crop((216, 62, 264, 230)),
        )
    sprite(16, 16)
    for _ in range(5):
        rock(r(3, 13), r(6, 15), r(4, 7), basalt)
    grass(8, 10)
    save("birch/bank")
    sprite(126, 96)
    el(63, 48, 62, 47, teal[5])
    el(63, 49, 60, 45, teal[3])
    el(63, 49, 55, 40, teal[2])
    for _ in range(126):
        a = r(-55, 55)
        b = r(-38, 38)
        if (a / 55) ** 2 + (b / 38) ** 2 < 0.92:
            box(61 + a, 48 + b, r(2, 8), 1, teal[r(3, 5)])
    save("birch/pond", gain=(1.12, 1.37, 1.4))


def coast_ground():
    # Draw in world coordinates and crop to the original coast sprite origin (48,32).
    start(basalt[2], 207, 2368, 1808)
    turf(basalt)
    for x, y, w, h in [
        (910, 270, 762, 114),
        (410, 903, 209, 130),
        (1350, 633, 172, 146),
        (990, 936, 128, 87),
        (1630, 839, 90, 154),
    ]:
        mask = ((X - x) / w) ** 4 + ((Y - y) / h) ** 4 + N * 0.65 + S * 0.15
        fill(mask < 1, "#484042")
        fill((mask < 0.87) & (N + S * 0.33 > -0.14), "#5a4a45")
    sand = Y > 1194
    for q, c in [
        (-2, "#6f5e55"),
        (-0.48, "#806a5a"),
        (-0.15, "#907662"),
        (0.16, "#9c8068"),
        (0.5, "#ad9278"),
    ]:
        fill(sand & (N + S * 0.21 > q), c)
    edge = Y - 1576 + 2 * np.sin(X / 11) + 3 * np.cos(X / 43) + N * 7 + S * 2
    for t, c in [
        (-52, "#846c57"),
        (-32, "#776253"),
        (-19, "#62595a"),
        (-8, "#5d6969"),
        (0, teal[6]),
        (3, teal[4]),
        (10, teal[3]),
        (29, teal[2]),
        (72, teal[1]),
    ]:
        fill(edge > t + N * 7, c)
    v = np.sin(Y * 0.18 + np.sin(X * 0.045) * 0.6 + N * 4)
    fill((edge > 6) & (v > 0.81) & (S > 0.22), teal[5])
    fill((edge > 8) & (v < -0.6) & (S < -0.26), teal[2])
    fill((edge > 13) & (edge < 15) & (N > 0), teal[5])
    for _ in range(4900):
        x = r(50, 2350)
        y = r(1220, 1775)
        if edge[y, x] > 8:
            box(x, y, r(2, 13), 1, (*rgb(teal[6]), r(25, 100)))
        elif edge[y, x] < -3:
            box(x, y, r(1, 5), 1, ch([(215, 177, 129, 90), (75, 52, 56, 98)]))
    for _ in range(368):
        x = r(58, 2320)
        y = r(1545, 1593)
        if abs(x - 170) < 42 or abs(x - 950) < 39:
            continue
        if r(0, 3) == 0:
            rock(x, y, r(4, 13), basalt)
        else:
            for i in range(6):
                u = x + r(-8, 8)
                j = y + r(-6, 6)
                ln(
                    [(u, j), (u - 3, j - 3), (u + 2, j - 7), (u + 4, j - 10)],
                    ch([salty[1], salty[2], salty[3]]),
                    2,
                )
                box(u, j - 7, 3, 1, salty[4])
    for x, y, w, h in [
        (240, 400, 320, 273),
        (300, 1040, 470, 90),
        (300, 1100, 90, 80),
        (690, 935, 90, 125),
        (720, 920, 420, 170),
        (560, 700, 320, 260),
        (880, 720, 840, 90),
        (1640, 654, 126, 90),
        (1500, 1010, 100, 200),
    ]:
        paving(x, y, w, h)
    box(240, 400, 320, 280, (9, 28, 44, 104))
    for x, y in [
        (247, 478),
        (329, 530),
        (505, 469),
        (390, 433),
        (287, 635),
        (516, 626),
    ]:
        el(x, y, 22, 6, teal[2], teal[4])
        box(x - 9, y - 3, 12, 1, teal[5])
        box(x + 2, y + 2, 12, 1, teal[4])
    # Ramp openings must coincide with the existing two 100 px gaps.
    for x, w in [(48, 232), (380, 1120), (1600, 752)]:
        cliff(x, 1183, w - 16, 34)
        for j in range(x + 18, x + w - 15, 38):
            rock(j, r(1216, 1229), r(6, 17), basalt)
            if r(0, 1):
                bush(j, 1227, 13, salty)
    for x in (280, 1500):
        for y in range(1180, 1220, 8):
            box(x, y, 100, 8, basalt[1])
            box(x + 1, y, 98, 5, basalt[4])
            box(x + 1, y, 98, 1, basalt[6])
            box(x + r(10, 89), y, 1, 5, basalt[2])
    for x, y, w, h in [
        (220, 380, 332, 16),
        (220, 682, 134, 16),
        (410, 682, 152, 16),
        (1720, 380, 590, 16),
        (1720, 1000, 590, 16),
        (48, 33, 2290, 12),
    ]:
        cliff(x, y, w, h)
    for x, y, h, w in [
        (220, 399, 286, 18),
        (560, 395, 290, 18),
        (1720, 400, 250, 36),
        (1720, 750, 250, 36),
        (2300, 395, 612, 34),
        (48, 40, 1540, 15),
        (2336, 40, 1540, 15),
    ]:
        for j in range(y, y + h - 16, 22):
            cliff(x, j, w - 8, 22)
            rock(x + w // 2, j + 9, w // 2, basalt)
    for x in range(544, 889, 32):
        ln([(x - 32, 687), (x - 14, 691), (x, 687)], wood[4], 2)
        post(x, 701)
    for x, y in [
        (180, 1372),
        (432, 1341),
        (116, 1510),
        (445, 1518),
        (684, 1513),
        (752, 1380),
        (1160, 1336),
        (1319, 1497),
        (1028, 333),
        (1207, 304),
        (514, 781),
        (504, 861),
        (891, 874),
        (1184, 829),
        (1552, 832),
        (1656, 550),
        (1590, 906),
        (296, 442),
    ]:
        bush(x, y, 22, salty)
        rock(x + 17, y + 1, 12, basalt)
    for i in range(380):
        x = r(67, 2310)
        y = r(62, 1534)
        if (
            x > 1710
            and 370 < y < 1012
            or 220 < x < 580
            and 380 < y < 720
            or 686 < y < 832
            and 526 < x < 1760
            or abs(y - 1200) < 30
        ):
            continue
        if i % 4 == 0:
            rock(x, y, r(4, 9), basalt)
        else:
            grass(x, y, salty)
    for x, y in [
        (780, 1419),
        (1118, 1400),
        (432, 1496),
        (114, 1531),
        (636, 1412),
        (1652, 1528),
        (1892, 1269),
    ]:
        rock(x, y, 19, basalt)
        bush(x + 5, y, 12, salty)
    boardwalk(950, 1425, 48, 96)
    for x, y in [(1726, 635), (1752, 635), (1726, 791), (1752, 791)]:
        box(x - 8, y - 47, 17, 45, slate[1])
        box(x - 6, y - 45, 8, 42, slate[3])
        box(x - 5, y - 45, 2, 38, slate[5])
        gem(x, y - 26, 3, 9, gold[4])
        box(x - 10, y - 50, 21, 6, wood[1])
        box(x - 9, y - 49, 19, 2, gold[3])
    for x, y in [(914, 1490), (991, 1490), (138, 1550), (716, 1504)]:
        lamp(x, y)
    for u, vv in [(929, 1418), (970, 1418), (700, 799), (390, 679)]:
        add(u, vv, 45, 48, (44, 24, 5))
    grade(0, (1.04, 1.08, 1.15))
    # Extend the background by half a camera in every direction, behind the collision rim.
    shore = im.crop((48, 32, 2352, 1792))
    start("#152336", 13, 2816, 2048)
    turf(basalt, 1)
    for x in (248, 2570):
        for j in range(28, 1650, 21):
            rock(x + r(-28, 27), j, r(10, 30), basalt)
            bush(x + r(-15, 15), j, 16, salty)
    for j in range(1690, 2048):
        box(0, j, 2816, 1, teal[1 if j > 1750 else 2])
        for _ in range(16):
            box(r(1, 2814), j, r(2, 13), 1, ch([teal[2], teal[3], teal[4]]))
    im.paste(shore, (256, 144))
    for x in [246, 2573]:
        for j in range(1608, 1716, 13):
            rock(x + r(-8, 8), j, 18, basalt)
    for x, y in [
        (268, 430),
        (317, 513),
        (526, 483),
        (510, 568),
        (266, 610),
        (514, 635),
    ]:
        u = x + 208
        v = y + 112
        rock(u, v, 11, basalt)
        for dx, h in [(-6, 12), (1, 22), (6, 9)]:
            gem(u + dx, v - h // 2, 4, h // 2, teal[4])
            ln([(u + dx, v - h + 2), (u + dx - 2, v - 3)], teal[6], 2)
        add(u, v - 10, 43, 48, (0, 54, 64))
        add(u, v - 10, 14, 17, (15, 68, 73))
    grade(0, (1 / 1.055,) * 3)
    save("coast/salt_shore")


def coast_assets():
    coast_ground()
    sprite(480, 168)
    wreck()
    save("coast/galleon", im.crop((80, 0, 400, 152)), (1.25, 1.22, 1.15))
    sprite(84, 172)
    tower(42, 170)
    save("coast/beacon_on", gain=(1.17, 1.18, 1.25))
    for x in range(26, 59):
        for y in range(39, 60):
            if im.getpixel((x, y))[0] > 135:
                im.putpixel((x, y), (*rgb(teal[2] if x < 41 else teal[1]), 255))
    save("coast/beacon_off", gain=(1.17, 1.18, 1.25))
    sprite(132, 84)
    tent(66, 75, True)
    save("coast/canvas_tent", gain=(1.26, 1.24, 1.22))
    sprite(28, 36)
    door(14, 34)
    save("coast/hatch", gain=(1.3, 1.29, 1.23))
    sprite(68, 84)
    boardwalk(34, 17, 54, 64)
    save("coast/jetty", gain=(1.26, 1.23, 1.2))
    sprite(40, 100)
    for u in range(1, 40, 7):
        box(u, 1, 5, 99, slate[0])
        box(u + 2, 2, 2, 97, slate[5])
    for j in [2, 46, 91]:
        box(0, j, 40, 7, slate[1])
        box(0, j, 40, 1, slate[6])
        for x in range(3, 40, 7):
            box(x, j + 2, 2, 2, gold[4])
    gem(20, 49, 15, 23, slate[0])
    gem(20, 49, 12, 19, gold[4])
    gem(20, 49, 10, 17, wood[2])
    el(20, 46, 4, 4, wood[0])
    box(18, 46, 5, 9, wood[0])
    save("coast/lock", gain=(1.2, 1.24, 1.3))
    for on in [False, True]:
        sprite(44, 52)
        x = 22
        y = 50
        for a, j in [(16, 0), (12, 5), (6, 10)]:
            box(x - a, y - j - 6, a * 2 + 1, 6, wood[0])
            box(x - a + 2, y - j - 6, a * 2 - 3, 4, wood[4])
            box(x - a, y - j - 6, a * 2 + 1, 1, gold[5])
        y -= 28
        for a, c in [
            (19, wood[0]),
            (17, gold[4]),
            (15, wood[2]),
            (13, gold[5] if on else wood[4]),
            (11, teal[2]),
            (9, teal[5] if on else teal[3]),
        ]:
            el(x, y, a, a, c)
        for j in range(8):
            gem(
                x + round(16 * cos(j * pi / 4)),
                y + round(16 * sin(j * pi / 4)),
                2,
                2,
                gold[6] if on else wood[5],
            )
        ln([(x - 6, y + 2), (x + 2, y - 7)], teal[6], 3)
        gem(x, y, 3, 5, gold[6])
        save("coast/mirror_on" if on else "coast/mirror_off", gain=(1.25, 1.23, 1.18))
    start(basalt[1], 67, 540, 600)
    turf(basalt, 2)
    x = 270
    y = 300
    z = np.hypot(X - x, Y - y)
    fill(z > 250, "#1c1c2a")
    fill((z > 190) & (z < 250), "#30252a")
    rim(x, y, 165, 189)
    for a in (69, 65, 51, 103, 132, 156):
        el(x, y, a, a, None, "#7c6850" if a < 70 else basalt[3])
    for i in range(12):
        t = i * pi / 6
        ln(
            [
                (x + int(71 * cos(t)), y + int(71 * sin(t))),
                (x + int(161 * cos(t)), y + int(161 * sin(t))),
            ],
            basalt[3],
        )
    el(x, y, 190, 190, None, "#ffd279", 2)
    el(x, y, 186, 186, None, "#ceb88b")
    coins(x, y, 188, 32, gold[5])
    coins(x, y, 175, 16, slate[6])
    save("coast/bone_inlay", gain=(1.17, 1.18, 1.22))
    for t, c in [
        (-3, "#6c2830"),
        (-0.3, "#88342a"),
        (0.06, "#a14128"),
        (0.33, "#c55c32"),
        (0.56, "#ee8a41"),
    ]:
        fill(N + S * 0.5 > t, c)
    el(x, y, 250, 250, None, "#e27632", 3)
    el(x, y, 192, 192, None, "#ff993c", 2)
    im.putalpha(Image.fromarray(np.uint8((z > 190) & (z <= 250)) * 255))
    save("coast/red_tide", gain=(1.29, 1.23, 1.19))


def island_assets():
    # Only the lava and the inlay light up. Both states consume identical random sequences.
    island(False)
    grade(0.065, (1.07, 1.14, 1.2))
    cool = im.copy()
    island(True)
    grade(0.065, (1.07, 1.14, 1.2))
    hot = im.copy()
    change = (
        np.max(
            np.abs(np.array(cool, dtype=np.int16) - np.array(hot, dtype=np.int16)),
            axis=2,
        )
        > 1
    )
    hot.putalpha(Image.fromarray(np.uint8(change) * 255))
    save("final_island/ignition", hot)
    # Blend the island into a larger ocean without repeating the shelf.
    start("#0f1c2a", 171, 1600, 1000)
    turf(teal, 1)
    for i in range(4100):
        box(r(0, 1599), r(0, 997), r(2, 15), 1, ch(["#2e4858", "#1a3143", "#1c384b"]))
    mask = Image.new("L", cool.size)
    ImageDraw.Draw(mask).rectangle((12, 14, 1106, 685), 255)
    im.paste(cool, (240, 150), mask.filter(ImageFilter.GaussianBlur(6)))
    save("final_island/blackshore")
    for shard, w, h, name in [
        (False, 68, 156, "bound_pillar"),
        (True, 56, 80, "low_shard"),
    ]:
        sprite(w, h)
        blackrock(w // 2, h // 2, shard, False)
        save("final_island/" + name, gain=(1.24, 1.32, 1.28))
    sprite(40, 60)
    art(A / "final_island/brazier_refined.png", 20, 58)
    flare(20, 31, 0.7)
    save("final_island/fire_bowl", gain=(1.25, 1.22, 1.16))


if __name__ == "__main__":
    if len(sys.argv) == 1 or "birch" in sys.argv:
        birch_assets()
    if len(sys.argv) == 1 or "coast" in sys.argv:
        coast_assets()
    if len(sys.argv) == 1 or "island" in sys.argv:
        island_assets()
