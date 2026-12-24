# Regenerate Moonlit Abbey pixel assets with Python and Pillow.
from pathlib import Path
import random
from math import sin, cos, pi
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "scenes/visual/assets/abbey"
R = random.Random(923)
r = R.randint
ch = R.choice
S = "#0d1121 #141a2c #1c2339 #252e46 #32405a #455574 #627697 #91a8bf #c9deeb".split()
M = "#151322 #372330 #582939 #813545 #ac5150 #dc9265".split()
B = "#241b29 #49303a #6c453c #946044 #be8757 #ecbb71 #ffe3a0 #fffad5".split()
E = "#101c29 #182b32 #213e41 #31574e #487260 #699571 #9db783".split()


def box(x, y, w, h, c):
    if w > 0 and h > 0:
        d.rectangle((x, y, x + w - 1, y + h - 1), c)


def line(a, c, w=1):
    d.line(a, c, w)


def poly(a, c):
    d.polygon(a, c)


def oval(x, y, a, b, c=None, outline=None, w=1):
    d.ellipse((x - a, y - b, x + a, y + b), c, outline, w)


def gem(x, y, a, b, c):
    poly([(x, y - b), (x + a, y), (x, y + b), (x - a, y)], c)


def stones(x, y, w, h, wall=False):
    box(x, y, w, h, S[1] if wall else "#262f45")
    j = y
    while j < y + h:
        a = min(y + h - j, ch([9, 12, 11]) if wall else ch([13, 15, 18, 21, 17]))
        i = x
        while i < x + w:
            b = min(w + x - i, r(13, 32) if wall else r(24, 48))
            u = ch(
                ["#232c43", "#1d263c", "#273149", "#202a40"]
                if wall
                else ["#38455e", "#35415a", "#3e4b62", "#344057", "#39455c", "#364259"]
            )
            if b > 2 and a > 2:
                box(i, j, b - 1, a - 1, u)
                box(i + 1, j, b - 3, 1, (168, 193, 221, r(15, 42)))
                box(i + b - 2, j + 1, 1, a - 3, (168, 193, 221, 18))
                box(i, j + 2, 1, a - 2, (7, 13, 30, 40))
                for _ in range(r(0, 4)):
                    box(
                        i + r(1, b - 2),
                        j + r(1, a - 2),
                        r(1, 4),
                        1,
                        ch([(11, 22, 32, 40), (200, 218, 255, 19)]),
                    )
                if b > 15 and r(0, 7) == 1:
                    f = i + r(5, b - 8)
                    line(
                        [(f, j), (f + 3, j + 3), (f + 1, j + 4), (f + 5, j + 7)],
                        (14, 20, 35, 106),
                    )
            i += b
        j += a


def shadow(x, y, w):
    oval(x - 5, y + 2, w + 5, 5, (8, 10, 24, 95))
    oval(x, y, w, 3, (7, 9, 22, 150))


def trim(x, y, w):
    for off, h, c in [
        (0, 11, S[0]),
        (1, 1, S[6]),
        (2, 3, S[4]),
        (6, 1, S[3]),
        (7, 2, S[2]),
    ]:
        box(x, y + off, w, h, c)
    for i in range(x + 16, x + w, 32):
        box(i, y + 1, 1, 4, S[2])


def pillar(x, y, h=90, w=13):
    shadow(x, y, w + 5)
    box(x - w, y - h, w * 2, h, S[0])
    box(x - w + 2, y - h, 2 * w - 4, h - 2, S[3])
    box(x - w + 2, y - h, 3, h - 5, S[2])
    box(x + w - 5, y - h, 3, h - 4, S[5])
    box(x - 3, y - h, 6, h - 1, S[4])
    box(x + 3, y - h, 1, h, S[6])
    box(x - 4, y - h, 1, h, S[1])
    box(x + w - 8, y - h, 1, h, S[1])
    for j, a, b in [
        (y - 17, w, 6),
        (y - 12, w + 2, 8),
        (y - 6, w + 5, 7),
        (y - h + 9, w + 1, 7),
        (y - h + 3, w + 3, 7),
        (y - h, w + 6, 6),
    ]:
        box(x - a, j, 2 * a + 1, b, S[0])
        box(x - a + 1, j + 1, 2 * a - 1, b - 2, S[3])
        box(x - a + 2, j + 1, 2 * a - 3, 1, S[5])
        box(x + 2, j + 1, a - 3, 1, S[6])
        box(x + a - 6, j + 2, 5, b - 3, S[4])
    gem(x, y - h + 13, 4, 6, S[1])
    gem(x, y - h + 12, 2, 4, B[3])
    box(x + 1, y - h + 11, 1, 2, B[5])


def runner(x, a, b, w=23):
    box(x - w - 3, a, w * 2 + 7, b - a, "#231e31")
    box(x - w, a, w * 2 + 1, b - a, M[2])
    box(x - w + 6, a, 2 * w - 11, b - a, "#673040")
    for s in [-1, 1]:
        box(x + s * (w - 3), a, 1, b - a, B[3])
        box(x + s * (w - 6), a, 1, b - a, M[4])
        for y in range(a + 7, b, 12):
            gem(x + s * (w - 3), y, 2, 3, B[4])
            gem(x + s * (w - 3), y, 1, 2, M[2])
    for y in range(a + 14, b, 28):
        gem(x, y, 7, 11, M[2])
        gem(x, y, 5, 8, "#673040")
        gem(x, y, 2, 4, M[3])
    for _ in range((b - a) // 3):
        box(x + r(-w, w), r(a, b), r(1, 4), 1, (23, 12, 22, 64))


def seal(x, y, a, b):
    for i, c, w in [
        (0, S[2], 2),
        (3, "#86725c", 1),
        (7, S[2], 2),
        (10, "#70675d", 1),
        (19, "#575868", 1),
    ]:
        oval(x, y, a - i, b - int(i * 0.6), None, c, w)
    for i in range(16):
        t = i * pi / 8
        u = int(x + (a - 5) * cos(t))
        v = int(y + (b - 3) * sin(t))
        gem(u, v, 5, 3, S[2])
        gem(u, v, 3, 2, "#ac895e" if i % 4 == 0 else "#6d6870")
    for s in [-1, 1]:
        line(
            [
                (x + s * int(a * 0.68), y),
                (x, y - int(b * 0.66)),
                (x - s * int(a * 0.32), y),
                (x, y + int(b * 0.66)),
                (x + s * int(a * 0.68), y),
            ],
            "#776659",
        )


def flame(x, y):
    gem(x, y - 4, 3, 5, "#c6542a")
    gem(x + 1, y - 6, 1, 5, B[5])
    gem(x, y - 3, 1, 3, B[7])


def candles(x, y, n=3):
    shadow(x, y, n * 3)
    for i in range(n):
        u = x + i * 6 - 3 * (n - 1)
        v = y + r(-2, 1)
        a = r(5, 13)
        box(u - 2, v - a, 5, a, B[2])
        box(u - 1, v - a, 3, a - 1, "#af8471")
        box(u, v - a, 2, a - 1, B[6])
        box(u + 2, v - a, 1, 3, B[5])
        flame(u, v - a)


def flag(x, y, h=62):
    box(x - 16, y, 33, 2, B[3])
    gem(x - 17, y, 2, 2, B[4])
    gem(x + 17, y, 2, 2, B[4])
    for i in range(-12, 13):
        box(
            x + i,
            y + 2,
            1,
            h - abs(i) - r(0, 3),
            M[1] if i in [-12, 12, -8, 7] else M[3] if -5 <= i <= 5 else M[2],
        )
    for s in [-1, 1]:
        box(x + s * 10, y + 4, 1, h - 20, B[3])
    oval(x, y + 23, 7, 8, None, B[4])
    gem(x, y + 24, 3, 14, B[5])
    gem(x, y + 23, 1, 6, M[2])
    box(x - 6, y + 23, 13, 1, B[5])
    box(x - 12, y + 2, 25, 2, B[4])
    box(x - 12, y + 6, 25, 1, B[3])


def flecks(x, y, w, h, n):
    for _ in range(n):
        box(x + r(0, w), y + r(0, h), 1, 1, (250, 205, 140, 115))


def pew(x, y):
    shadow(x, y, 29)
    for u in [x - 25, x + 21]:
        box(u, y - 16, 5, 16, B[0])
        box(u + 2, y - 10, 2, 8, B[2])
    for j, h, c in [
        (-21, 14, B[0]),
        (-20, 9, "#593943"),
        (-20, 1, B[3]),
        (-17, 1, B[1]),
        (-11, 7, B[0]),
        (-10, 3, B[2]),
        (-10, 1, "#966650"),
    ]:
        box(x - 28, y + j, 56, h, c)
    for u in [x - 27, x + 23]:
        box(u, y - 23, 5, 18, B[1])
        box(u + 3, y - 23, 1, 15, B[3])
        gem(u + 2, y - 22, 3, 4, B[2])
        gem(u + 2, y - 22, 1, 2, B[4])


def altar(x, y):
    shadow(x, y, 42)
    for i in range(3):
        w = 40 - i * 4
        box(x - w, y - 6 - i * 5, w * 2, 7, S[1])
        box(x - w, y - 6 - i * 5, w * 2, 3, S[5])
        box(x - w, y - 6 - i * 5, w * 2, 1, S[6])
    box(x - 28, y - 30, 57, 16, S[2])
    box(x - 26, y - 29, 53, 14, S[4])
    for u in [x - 24, x - 21, x + 19, x + 23]:
        box(u, y - 29, 2, 14, S[6])
    trim(x - 34, y - 38, 69)
    box(x - 10, y - 38, 21, 26, M[2])
    box(x - 10, y - 15, 21, 2, B[4])
    gem(x, y - 25, 4, 9, B[5])
    gem(x, y - 25, 2, 5, M[2])
    box(x - 6, y - 26, 13, 1, B[5])
    for s in [-1, 1]:
        candles(x + 24 * s, y - 38, 2)
        poly(
            [(x, y - 43), (x + s * 11, y - 46), (x + s * 14, y - 38), (x, y - 36)], B[4]
        )
        poly(
            [
                (x + s, y - 44),
                (x + s * 10, y - 46),
                (x + s * 13, y - 40),
                (x + s, y - 38),
            ],
            B[6],
        )
        line([(x + s * 3, y - 42), (x + s * 9, y - 44)], B[2])
        line([(x + s * 3, y - 40), (x + s * 10, y - 42)], B[2])


def petals(x, y, n=28):
    for _ in range(n):
        u = x + r(-40, 40)
        v = y + r(-16, 16)
        p = ch([B[2], B[3], M[3], M[2], S[5]])
        box(u, v, r(2, 4), 1, p)
        box(u + 2, v - 1, 2, 1, p)


def arch(x, y, w, h):
    pts = [
        (x - w, y),
        (x - w, y - h + w),
        (x - int(w * 0.82), y - h + int(0.62 * w)),
        (x - int(w * 0.53), y - h + int(0.32 * w)),
        (x, y - h),
    ]
    return pts + [(2 * x - i, j) for i, j in pts[-2::-1]]


def window(x, y, w, h, lit=True):
    for k, c in [
        (8, S[0]),
        (6, S[4]),
        (5, S[5]),
        (4, S[2]),
        (2, S[0]),
        (0, "#314a72" if lit else S[1]),
    ]:
        poly(arch(x, y, w + k, h + k), c)
    if lit:
        for i in [-1, 1]:
            for j in range(3):
                u = x + i * (w // 2)
                v = y - 7 - 12 * j
                box(
                    u - w // 2 + 1,
                    v - 5,
                    w - 2,
                    11,
                    ch(["#49829a", "#6a5590", "#96465c", "#386487"]),
                )
                gem(u, v, w // 3, 5, ch(["#94d7cd", "#edab70", "#6d9eca"]))
                gem(u, v, w // 4, 3, "#506297")
        box(x - 1, y - h + 10, 3, h - 10, S[2])
        box(x, y - h + 16, 1, h - 16, B[4])
        a = w - 2
        oval(x, y - h + w + 4, a, a, S[2], B[5])
        for i in range(8):
            t = i * pi / 4
            gem(
                x + round(a * 0.6 * cos(t)),
                y - h + w + 4 + round(a * 0.6 * sin(t)),
                a // 3,
                a // 3,
                ["#ad6176", "#79b6cc"][i % 2],
            )
        gem(x, y - h + w + 4, a // 3, a // 2, B[6])
    trim(x - w - 8, y, w * 2 + 17)


def chain(x, a, b):
    for j in range(a, b, 6):
        oval(x, j, 2, 4, None, S[0], 2)
        line([(x + 1, j - 3), (x + 1, j)], B[3])
        box(x, j + 1, 1, 4, S[0])


def bell(x, y, on):
    t = (
        B
        if on
        else [
            "#101421",
            "#202431",
            "#363842",
            "#4d5451",
            "#83745c",
            "#b19363",
            "#8bafa1",
            "#b4c9bd",
        ]
    )
    shadow(x, y + 2, 22)
    chain(x, y - 81, y - 50)
    for i in [-1, 1]:
        line([(x + i * 14, y - 87), (x + i * 9, y - 52)], B[0], 2)
    box(x - 12, y - 54, 25, 5, t[1])
    box(x - 10, y - 54, 21, 1, t[4])
    box(x - 5, y - 51, 11, 6, t[4])
    box(x - 1, y - 51, 3, 6, t[1])
    for j in range(39):
        w = int(15 - 9 * max(0, 1 - j / 12) ** 2 + 7 * max(0, (j - 25) / 13) ** 2)
        u = y - 47 + j
        for f, c in [
            (1, 0),
            (0.89, 1),
            (0.69, 2),
            (0.45, 3),
            (0.05, 4),
            (-0.21, 5),
            (-0.43, 4),
            (-0.7, 3),
        ]:
            a = int(f * w)
            box(x - a, u, a + w - 1, 1, t[c]) if f == 1 else box(
                x - a, u, a + w - 2, 1, t[c]
            )
        box(x + w - 2, u, 1, 1, t[5])
        box(x + w, u, 1, 1, t[0])
        box(x - w, u, 2, 1, t[0])
    for j, w in [(-41, 13), (-36, 15), (-18, 17), (-12, 21), (-8, 23)]:
        box(x - w, y + j, w * 2 + 1, 4, t[0])
        box(x - w + 1, y + j, w * 2 - 1, 2, t[3])
        box(x, y + j, w - 1, 1, t[5])
        box(x + 4, y + j, 5, 1, t[6])
    oval(x, y - 5, 22, 3, t[0], t[3])
    oval(x, y - 4, 4, 5, t[3], t[0])
    box(x + 1, y - 5, 2, 2, t[5])
    oval(x, y - 25, 7, 7, None, t[2], 2)
    gem(x, y - 26, 4, 8, t[2])
    gem(x, y - 27, 2, 5, t[6])
    box(x - 6, y - 26, 13, 1, t[6])
    if on:
        d.arc((x - 29, y - 55, x + 29, y + 3), 202, 335, B[6])
        gem(x, y - 59, 3, 6, B[6])
        flecks(x - 28, y - 59, 57, 55, 16)


def meadow(x, y, w, h):
    box(x, y, w, h, E[1])
    for _ in range(w * h // 230):
        u = x + r(0, w)
        v = y + r(0, h)
        oval(u, v, r(4, 17), r(2, 9), ch(["#1a3038", "#1d3339", "#1e3339", "#182d36"]))
    for _ in range(w * h // 80):
        u = x + r(0, w)
        v = y + r(0, h)
        box(u, v, r(1, 4), 1, ch([E[2], E[0], E[3]]))


def bush(x, y, a=20, flowers=True):
    for _ in range(a):
        u = x + r(-a, a)
        v = y + r(-a // 2, a // 2)
        oval(u, v, 5, 3, E[0])
        oval(u, v - 2, 5, 3, ch([E[1], E[2]]))
        for k in range(3):
            i = u + r(-4, 4)
            j = v - r(1, 5)
            line([(i, j), (i + r(-3, 2), j - r(1, 4))], ch([E[2], E[3], E[4]]), 2)
        if flowers and r(1, 6) == 1:
            box(u, v - 10, 1, 6, E[4])
            gem(u, v - 10, 2, 2, ch(["#c2c9b2", "#a897b2", "#9588ad"]))
            box(u, v - 10, 1, 1, B[4])


def ivy(x, y, h):
    for i in range(3):
        u = x + r(-9, 9)
        for j in range(y, y + r(h // 3, h), 3):
            box(u, j, 1, 4, E[3])
            u += r(-1, 1)
            s = ch([-1, 1])
            gem(u + s * 2, j, 3, 3, E[1])
            gem(u + s * 2, j - 1, 2, 2, ch([E[2], E[3], E[4]]))


def rose(x, y, a):
    for b, c in [(a + 8, S[0]), (a + 6, S[5]), (a + 4, S[2]), (a + 1, B[4]), (a, S[1])]:
        oval(x, y, b, b, c)

    def point(t, k):
        return (round(x + a * k * cos(t)), round(y + a * k * sin(t)))

    for i in range(12):
        t = i * pi / 6
        poly(
            [
                point(t, 0.27),
                point(t - 0.22, 0.66),
                point(t, 0.95),
                point(t + 0.22, 0.66),
            ],
            ["#527ca7", "#42768d", "#774c76"][i % 3],
        )
        poly(
            [
                point(t, 0.42),
                point(t - 0.11, 0.67),
                point(t, 0.87),
                point(t + 0.11, 0.67),
            ],
            ["#aadeda", "#7eb4dd", "#e49979"][i % 3],
        )
        u, v = point(t + 0.26, 0.84)
        oval(u, v, 2, 2, "#87adcb")
        u, v = point(t + 0.26, 0.48)
        gem(u, v, 2, 2, B[4])
    oval(x, y, a // 3, a // 3, "#374572", B[5])
    gem(x, y, 4, 10, B[6])
    gem(x, y, 10, 3, B[6])
    gem(x, y, 2, 3, B[7])


def grave(x, y):
    shadow(x, y, 13)
    oval(x, y - 26, 11, 11, S[3], S[0])
    box(x - 11, y - 25, 23, 25, S[3])
    oval(x + 2, y - 26, 9, 10, S[5])
    box(x - 7, y - 26, 19, 24, S[5])
    box(x - 6, y - 30, 1, 27, S[6])
    box(x, y - 32, 3, 16, S[2])
    box(x - 4, y - 27, 11, 3, S[2])
    box(x - 4, y - 12, 10, 1, S[3])
    box(x - 2, y - 10, 6, 1, S[3])
    trim(x - 14, y - 6, 29)
    bush(x - 6, y + 4, 9, False)


def tree(x, y, side):
    shadow(x, y, 22)

    def twig(u, v, w, h, t):
        j = u + int(h * cos(t))
        k = v + int(h * sin(t))
        i = (u + j) // 2 + r(-6, 6)
        mid_y = (v + k) // 2 + r(-5, 5)
        for z, c in [(0, S[0]), (1, "#2f2534"), (2, "#58404a")]:
            if w > 2 * z:
                line([(u + z, v), (i + z, mid_y), (j + z, k)], c, max(1, w - 2 * z))
        if w > 1:
            twig(j, k, int(0.72 * w), round(h * 0.77), t + r(-3, 4) * 0.13)
            twig(i, mid_y, int(0.51 * w), round(h * 0.84), t + ch([-0.89, 0.9]))

    twig(x, y, 11, 34, -1.57 + side * 0.14)
    bush(x, y, 17, False)


def canvas(w, h, bg=None):
    global im, d
    im = Image.new("RGBA" if bg is None else "RGB", (w, h), bg or (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")


def save(name):
    # Source colors compensate for the cool abbey CanvasModulate, not for the post pass.
    rgba = im.convert("RGBA")
    channels = rgba.split()
    balanced = [
        band.point(lambda v: min(255, round(v * k)))
        for band, k in zip(channels, (1.66, 1.46, 1.02))
    ]
    Image.merge("RGBA", (*balanced, channels[3])).save(OUT / (name + ".png"))


def nave():
    canvas(768, 512, S[2])
    stones(0, 0, 768, 512)
    for x in (231, 522):
        box(x, 0, 14, 512, S[3])
        box(x + 2, 0, 1, 512, "#887060")
        box(x + 11, 0, 1, 512, "#887060")
        for j in range(0, 512, 23):
            gem(x + 7, j, 4, 7, S[2])
            gem(x + 7, j, 2, 4, S[5])
    seal(384, 256, 84, 43)
    runner(384, 0, 502, 18)
    seal(384, 462, 100, 49)
    for x, y in [(202, 84), (566, 66), (44, 287), (714, 250), (320, 486), (495, 418)]:
        petals(x, y)
    for x in [0, 736]:
        for y in [47, 160, 335, 433]:
            petals(x + 12, y, 17)
    save("nave")
    canvas(84, 64)
    altar(42, 62)
    save("altar")
    canvas(60, 26)
    pew(30, 25)
    save("pew")
    canvas(40, 94)
    pillar(20, 92)
    save("pillar")
    canvas(36, 64)
    flag(18, 1)
    save("banner")
    canvas(18, 28)
    candles(9, 26, 3)
    save("votives")


def architecture():
    canvas(256, 32, S[1])
    stones(0, 0, 256, 32, True)
    for x in range(32, 256, 64):
        window(x, 27, 9, 18, False)
    trim(0, -4, 256)
    box(0, 29, 256, 1, S[5])
    box(0, 30, 256, 2, S[1])
    save("wall")
    canvas(32, 256, S[2])
    stones(0, 0, 32, 256, True)
    for x, c in [(0, 0), (1, 4), (3, 5), (5, 1), (25, 1), (27, 4), (29, 5), (31, 1)]:
        box(x, 0, 1, 256, S[c])
    for y in range(32, 256, 64):
        trim(0, y, 32)
        gem(16, y + 5, 6, 9, S[1])
        gem(16, y + 5, 4, 7, S[5])
        gem(16, y + 5, 2, 5, S[2])
    save("buttress")
    canvas(80, 32, S[2])
    for y in range(0, 32, 8):
        trim(0, y, 80)
    save("steps")
    canvas(80, 46)
    box(0, 27, 80, 19, S[1])
    for i in range(4, 80, 8):
        box(i - 2, 9, 5, 36, S[0])
        box(i, 7, 2, 36, S[5])
        gem(i, 7, 4, 7, S[1])
        gem(i, 6, 2, 5, S[6])
    for y in [15, 34]:
        box(0, y, 80, 6, S[1])
        box(1, y + 1, 78, 2, S[5])
        for i in range(4, 80, 8):
            box(i, y + 2, 2, 2, B[4])
    gem(40, 26, 11, 16, S[0])
    gem(40, 26, 8, 13, B[4])
    gem(40, 26, 6, 10, B[2])
    oval(40, 24, 2, 2, S[0])
    box(39, 24, 3, 7, S[0])
    save("chapel_gate")
    canvas(136, 140, S[3])
    stones(0, 0, 136, 140)
    save("passage")
    canvas(1024, 288, S[2])
    stones(0, 0, 1024, 288)
    runner(512, 0, 288, 17)
    for y in range(3):
        trim(400 + y * 10, 80 - y * 7, 224 - 20 * y)
    for side in [-1, 1]:
        for x in [64, 108]:
            candles(512 + side * x, 80, 2)
        for x in [152, 352]:
            petals(512 + side * x, 144)
            petals(512 + side * x, 238, 16)
        for x in [230, 411]:
            chain(512 + side * x, 0, 47)
            candles(512 + side * x, 54, 2)
            box(512 + side * x - 14, 54, 29, 4, B[1])
            box(512 + side * x - 14, 54, 29, 1, B[4])
    save("chapel")
    canvas(84, 84)
    rose(42, 42, 33)
    save("rose")
    canvas(56, 89)
    window(28, 78, 18, 70)
    save("lancet")
    canvas(288, 288, S[3])
    stones(0, 0, 288, 288)
    for x in [4, 172]:
        box(x, 0, 112, 46, B[0])
        for y in [0, 20]:
            for u in range(x + 4, x + 107, 6):
                h = r(9, 18)
                box(u, y + 20 - h, 5, h, ch([M[2], B[1], B[2], E[3], S[4]]))
                box(u, y + 23 - h, 5, 1, B[3])
                box(u, y + 17, 5, 1, B[2])
            box(x, y + 20, 112, 3, B[2])
            box(x, y + 20, 112, 1, B[3])
        box(x + 51, 0, 6, 45, B[0])
        box(x + 53, 0, 2, 45, B[2])
        box(x, 44, 112, 2, B[2])
    for w, h, c in [
        (98, 63, M[1]),
        (93, 59, "#84504a"),
        (89, 56, M[2]),
        (72, 47, "#502638"),
    ]:
        gem(146, 138, w, h, c)
    for s in [-1, 1]:
        gem(146 + 72 * s, 138, 7, 5, B[3])
        gem(146 + 72 * s, 138, 4, 3, M[2])
    for _ in range(19):
        x = ch([r(10, 74), r(228, 275)])
        y = r(68, 247)
        box(x, y, 9, 7, "#958067")
        box(x + 2, y + 1, 5, 1, B[1])
        box(x + 2, y + 3, 4, 1, B[2])
    for x in [64, 230]:
        pew(x, 272)
    save("relic")
    canvas(44, 35)
    box(1, 7, 42, 27, B[0])
    box(3, 5, 38, 26, B[2])
    box(4, 4, 36, 8, B[3])
    box(4, 4, 36, 1, B[5])
    box(3, 16, 38, 3, B[0])
    box(3, 16, 38, 1, B[4])
    for x in [6, 34]:
        box(x, 4, 4, 27, B[1])
        box(x + 1, 4, 2, 26, B[4])
        box(x + 1, 8, 2, 2, B[6])
        box(x + 1, 26, 2, 2, B[6])
    gem(22, 17, 7, 9, B[1])
    gem(22, 17, 5, 7, B[5])
    box(21, 16, 3, 4, B[1])
    save("chest")


def belfry():
    canvas(488, 420, S[2])
    stones(0, 0, 488, 420)
    old = im.copy()
    seal(136, 214, 131, 76)
    im.paste(Image.blend(old, im, 0.45))
    for i in [50, 138, 227]:
        chain(i, 50, 126)
    box(13, 121, 247, 12, B[0])
    box(14, 122, 245, 7, B[1])
    box(14, 122, 245, 1, B[3])
    box(16, 126, 243, 1, B[2])
    for x in [28, 61, 120, 150, 210, 240]:
        box(x, 121, 6, 10, S[0])
        box(x + 1, 121, 4, 8, S[4])
        box(x + 2, 124, 2, 2, B[4])
    for x, y in [(348, 310), (54, 341), (348, 67), (316, 185)]:
        petals(x, y)
    save("tower")
    for on, name in [(False, "bell"), (True, "bell_gold")]:
        canvas(64, 96)
        bell(32, 88, on)
        save(name)
    canvas(608, 384, S[3])
    stones(0, 0, 608, 384)
    seal(308, 208, 105, 55)
    for x in [89, 519]:
        for y in [50, 324]:
            bush(x, y, 32)
            petals(x, y)
    for i in range(22):
        x = r(8, 600)
        y = ch([r(1, 25), r(355, 383)])
        bush(x, y, r(9, 29))
    for x in [24, 157, 282, 478, 593]:
        ivy(x, 0, r(19, 64))
    save("court")


def grounds():
    for name, w, h in [
        ("entrance", 560, 112),
        ("churchyard", 1200, 256),
        ("garden", 348, 944),
    ]:
        canvas(w, h, E[1])
        meadow(0, 0, w, h)
        if name == "garden":
            # The escort takes the north bank, from (-220, 680) to the east exit.
            for y in [272, 286, 300]:
                for x in range(47, w, 24):
                    u = x + r(-5, 5)
                    v = y + r(-3, 4)
                    a = r(14, 24)
                    b = r(8, 13)
                    box(u, v, a, b, E[0])
                    box(u + 1, v, a - 2, b - 2, ch([S[3], S[4], "#404f59"]))
                    box(u + 3, v, a - 6, 1, S[5])
            for y in range(24, h, 43):
                bush(30, y, r(11, 23))
                if abs(y - 285) > 71:
                    bush(326, y, r(14, 26))
            for y in (24, 182, 487, 766, 899):
                for x in (70, 169, 238, 278):
                    bush(x + r(-23, 17), y, r(9, 28))
            for i in range(49):
                t = i * 2 * pi / 49
                u = 140 + round(88 * cos(t))
                v = 378 + round(58 * sin(t))
                a = r(4, 7)
                b = r(2, 5)
                oval(u, v + 2, a, b + 1, E[0])
                oval(u, v, a, b, ch([S[4], S[3], E[3]]))
                box(u - 1, v - b, a, 1, S[6])
                if r(1, 6) == 1:
                    bush(u, v, 6, False)
        else:
            stones(w // 2 - 40, 0, 80, h)
            for x in range(10, w, 28):
                if abs(x - w // 2) < 65:
                    continue
                for y in (r(0, 17), h - r(0, 22)):
                    if r(0, 2):
                        bush(x, y, r(10, 25))
            for x in [w // 2 - 112, w // 2 + 112]:
                petals(x, h - 46, 41)
                bush(x, h - 34, 16)
            if name == "churchyard":
                for x in (90, 211, 327, 903, 988, 1135):
                    bush(x, r(70, 206), r(16, 33))
        save(name)
    # Preserve the old silhouette and its bottom anchor, including transparent margins.
    canvas(180, 120, "#234569")
    oval(90, 63, 83, 51, "#26687a")
    oval(90, 66, 80, 47, "#2b8294")
    for _ in range(190):
        box(
            r(10, 160),
            r(7, 110),
            r(2, 9),
            1,
            ch(["#4797a8", "#338595", "#1a445d", "#1e4b64"]),
        )
    for v in range(-37, 40):
        if r(0, 3):
            box(
                90 - v // 2 + r(-8, 9),
                60 + v,
                r(3, 15),
                1,
                ch(["#c4f9ff", "#64bdd2", "#b6dfec"]),
            )
    for i, j in [(-56, 17), (-44, 28), (-54, 32), (56, -18), (59, -9), (41, -20)]:
        oval(90 + i, 60 + j, 6, 3, E[2])
        oval(90 + i, 59 + j, 6, 3, E[5])
        box(85 + i, 58 + j, 6, 1, E[6])
        box(90 + i, 60 + j, 6, 1, E[2])
    mask = Image.open(OUT.parents[2] / "lookdev/assets/pond_water.png").getchannel("A")
    im.putalpha(mask.resize(im.size, Image.Resampling.NEAREST))
    save("water")
    canvas(36, 15)
    oval(18, 9, 15, 5, E[0])
    oval(18, 7, 14, 5, S[3])
    oval(18, 5, 14, 4, S[5])
    box(14, 2, 10, 1, S[7])
    save("plinth")
    canvas(42, 55)
    grave(21, 47)
    save("grave")
    canvas(144, 116)
    tree(72, 108, 1)
    save("tree")
    canvas(48, 62)
    ivy(24, 0, 60)
    ivy(31, 0, 53)
    save("ivy")
    canvas(74, 52)
    bush(37, 29, 30)
    save("shrub")
    canvas(84, 136)
    bush(42, 117, 32)
    ivy(29, 0, 57)
    ivy(58, 0, 44)
    save("foliage")


def details():
    canvas(32, 68, S[0])
    for x in [3, 13, 23]:
        box(x, 0, 6, 68, S[2])
        box(x + 2, 0, 3, 68, S[4])
        box(x + 4, 0, 1, 68, S[6])
    for y in [0, 23, 41, 60]:
        box(0, y, 32, 8, S[1])
        box(0, y + 1, 32, 4, S[4])
        box(0, y + 1, 32, 1, S[6])
        for x in [5, 15, 25]:
            gem(x, y + 4, 3, 3, S[2])
            gem(x, y + 3, 1, 1, B[5])
    save("gate_leaf")
    canvas(28, 40)
    for a, c in [(13, S[0]), (11, B[4]), (9, B[2]), (7, B[3])]:
        gem(14, 20, a, int(a * 1.5), c)
    oval(14, 18, 3, 3, S[0])
    box(13, 18, 3, 8, S[0])
    save("gate_lock")
    canvas(30, 48)
    for x, y, w, h, c in [
        (4, 41, 22, 5, B[1]),
        (6, 40, 18, 3, B[4]),
        (12, 25, 6, 15, B[2]),
        (15, 25, 2, 14, B[5]),
        (5, 22, 20, 5, B[3]),
        (6, 22, 18, 2, B[5]),
        (10, 12, 10, 10, "#ab9186"),
        (14, 12, 5, 9, "#e7c797"),
        (9, 12, 12, 2, "#fff2cc"),
        (14, 9, 2, 4, S[1]),
    ]:
        box(x, y, w, h, c)
    gem(15, 31, 4, 6, B[4])
    gem(15, 31, 2, 4, M[3])
    save("candle_off")
    flame(15, 12)
    gem(15, 31, 2, 4, B[6])
    save("candle_on")
    # The repeat boundary is cut through a continuous strip of overgrowth.
    canvas(768, 768, E[0])
    meadow(0, 0, 768, 768)
    for _ in range(445):
        x, y = r(0, 767), r(0, 767)
        bush(x, y, r(14, 32), False)
    for _ in range(39):
        tree(r(0, 767), r(0, 767), ch([-1, 1]))
    im.paste(Image.blend(im, Image.new("RGB", im.size, "#131b30"), 0.50))
    save("outskirts")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    nave()
    architecture()
    belfry()
    grounds()
    details()
