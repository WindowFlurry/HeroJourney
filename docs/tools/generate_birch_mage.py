from PIL import Image, ImageDraw

W, H = 128, 160
FRAMES = 6
OUT = 'graphics/boss/birch_mage_sheet.png'

OUTLINE = (16, 12, 10, 255)
ROBE_DARK = (37, 31, 27, 255)
ROBE = (58, 48, 40, 255)
ROBE_MID = (76, 62, 49, 255)
ROBE_LIGHT = (106, 87, 64, 255)
HOOD = (52, 45, 40, 255)
FACE = (7, 7, 9, 255)
EYE = (55, 196, 255, 255)
EYE_CORE = (220, 252, 255, 255)
WOOD = (106, 76, 45, 255)
WOOD_LIGHT = (164, 126, 74, 255)
GOLD = (190, 139, 47, 255)
GOLD_LIGHT = (245, 207, 103, 255)
BLUE = (35, 145, 255, 255)
CYAN = (120, 232, 255, 255)
SMOKE = (126, 126, 132, 70)


def flame(d, x, y, s=1.0, bright=True):
    col = CYAN if bright else BLUE
    d.ellipse((x - 7 * s, y - 10 * s, x + 7 * s, y + 7 * s), fill=(30, 90, 180, 55))
    d.polygon([(x, y - 12 * s), (x + 6 * s, y - 1 * s), (x + 4 * s, y + 7 * s),
               (x, y + 9 * s), (x - 5 * s, y + 6 * s), (x - 6 * s, y - 2 * s)], fill=col)
    d.polygon([(x, y - 7 * s), (x + 2 * s, y), (x + 1 * s, y + 4 * s),
               (x - 2 * s, y + 3 * s), (x - 3 * s, y - 1 * s)], fill=(220, 252, 255, 255))


def shadow(d, y=151):
    d.ellipse((34, y - 4, 94, y + 6), fill=(0, 0, 0, 70))


def smoke(d, x, y, s=1.0):
    for dx, dy, rr in [(0, 0, 18), (10, -8, 14), (-8, -8, 12), (18, -18, 10)]:
        d.ellipse((x + dx * s - rr * s, y + dy * s - rr * s,
                   x + dx * s + rr * s, y + dy * s + rr * s), fill=SMOKE)


def staff(d, top_x=28, top_y=26, hand_y=104):
    d.line((top_x, top_y + 10, top_x - 5, 146), fill=OUTLINE, width=8)
    d.line((top_x, top_y + 10, top_x - 5, 146), fill=WOOD, width=5)
    d.line((top_x - 1, top_y + 14, top_x - 5, 142), fill=WOOD_LIGHT, width=1)
    d.line((top_x, top_y + 10, top_x + 9, top_y), fill=OUTLINE, width=7)
    d.line((top_x + 9, top_y, top_x + 21, top_y + 2), fill=OUTLINE, width=7)
    d.line((top_x + 21, top_y + 2, top_x + 25, top_y + 13), fill=OUTLINE, width=7)
    d.line((top_x, top_y + 10, top_x + 9, top_y), fill=WOOD, width=4)
    d.line((top_x + 9, top_y, top_x + 21, top_y + 2), fill=WOOD, width=4)
    d.line((top_x + 21, top_y + 2, top_x + 25, top_y + 13), fill=WOOD, width=4)
    d.ellipse((top_x - 9, hand_y - 6, top_x + 3, hand_y + 6), fill=OUTLINE)
    d.ellipse((top_x - 7, hand_y - 4, top_x + 1, hand_y + 4), fill=(82, 72, 62, 255))


def body(d, bob=0, cast=False, bell=False, curse=False, death=False):
    y = bob
    d.polygon([(48, 50 + y), (82, 50 + y), (99, 88 + y), (106, 140 + y), (94, 151 + y),
               (86, 143 + y), (78, 153 + y), (68, 145 + y), (58, 154 + y), (49, 145 + y),
               (39, 153 + y), (31, 144 + y), (22, 140 + y), (30, 88 + y)], fill=OUTLINE)
    d.polygon([(50, 52 + y), (80, 52 + y), (95, 88 + y), (101, 138 + y), (92, 147 + y),
               (84, 139 + y), (76, 149 + y), (67, 141 + y), (57, 150 + y), (49, 141 + y),
               (40, 149 + y), (33, 140 + y), (27, 137 + y), (34, 88 + y)], fill=ROBE_DARK)
    d.polygon([(54, 60 + y), (76, 60 + y), (84, 100 + y), (80, 136 + y), (72, 146 + y),
               (64, 140 + y), (56, 146 + y), (48, 136 + y), (43, 100 + y)], fill=ROBE)
    d.polygon([(60, 66 + y), (68, 66 + y), (72, 128 + y), (64, 138 + y), (56, 128 + y)], fill=ROBE_MID)
    d.line((44, 104 + y, 84, 104 + y), fill=OUTLINE, width=5)
    d.line((44, 103 + y, 84, 103 + y), fill=(126, 98, 58, 255), width=2)
    d.line((66, 104 + y, 61, 126 + y), fill=(126, 98, 58, 255), width=3)
    d.line((68, 104 + y, 72, 124 + y), fill=(126, 98, 58, 255), width=3)
    d.ellipse((45, 143 + y, 61, 157 + y), fill=OUTLINE)
    d.ellipse((67, 143 + y, 83, 157 + y), fill=OUTLINE)
    d.rectangle((47, 146 + y, 59, 153 + y), fill=(65, 52, 40, 255))
    d.rectangle((69, 146 + y, 81, 153 + y), fill=(65, 52, 40, 255))
    if cast:
        d.polygon([(44, 62 + y), (33, 66 + y), (20, 78 + y), (24, 88 + y), (36, 82 + y), (49, 72 + y)], fill=OUTLINE)
        d.polygon([(45, 64 + y), (34, 68 + y), (23, 79 + y), (27, 85 + y), (38, 80 + y), (49, 73 + y)], fill=ROBE_MID)
        d.ellipse((14, 72 + y, 27, 86 + y), fill=(82, 72, 62, 255))
        d.polygon([(82, 64 + y), (94, 62 + y), (108, 52 + y), (111, 62 + y), (98, 76 + y), (83, 78 + y)], fill=OUTLINE)
        d.polygon([(83, 66 + y), (94, 64 + y), (105, 55 + y), (107, 62 + y), (96, 74 + y), (84, 76 + y)], fill=ROBE_MID)
        d.ellipse((103, 50 + y, 115, 63 + y), fill=(82, 72, 62, 255))
    elif curse:
        d.polygon([(44, 64 + y), (26, 72 + y), (18, 92 + y), (27, 99 + y), (39, 84 + y), (50, 74 + y)], fill=OUTLINE)
        d.polygon([(45, 66 + y), (28, 74 + y), (21, 91 + y), (27, 96 + y), (38, 83 + y), (50, 75 + y)], fill=ROBE_MID)
        d.ellipse((13, 87 + y, 27, 101 + y), fill=(82, 72, 62, 255))
        d.polygon([(82, 64 + y), (98, 72 + y), (108, 94 + y), (99, 100 + y), (88, 84 + y), (77, 75 + y)], fill=OUTLINE)
        d.polygon([(83, 66 + y), (97, 74 + y), (104, 93 + y), (98, 97 + y), (88, 83 + y), (78, 76 + y)], fill=ROBE_MID)
        d.ellipse((101, 88 + y, 115, 102 + y), fill=(82, 72, 62, 255))
    else:
        d.polygon([(44, 62 + y), (33, 68 + y), (26, 88 + y), (31, 101 + y), (42, 94 + y), (49, 76 + y)], fill=OUTLINE)
        d.polygon([(45, 64 + y), (34, 70 + y), (28, 88 + y), (32, 98 + y), (41, 92 + y), (49, 77 + y)], fill=ROBE_MID)
        d.ellipse((25, 98 + y, 38, 111 + y), fill=(82, 72, 62, 255))
        d.polygon([(82, 64 + y), (94, 68 + y), (102, 86 + y), (99, 101 + y), (88, 95 + y), (78, 78 + y)], fill=OUTLINE)
        d.polygon([(83, 66 + y), (93, 70 + y), (99, 87 + y), (97, 98 + y), (88, 93 + y), (79, 79 + y)], fill=ROBE_MID)
        d.ellipse((94, 97 + y, 108, 110 + y), fill=(82, 72, 62, 255))
    if bell:
        d.ellipse((80, 74 + y, 112, 112 + y), fill=(40, 120, 180, 45))
        d.line((96, 72 + y, 96, 82 + y), fill=GOLD_LIGHT, width=2)
        d.polygon([(83, 100 + y), (93, 82 + y), (101, 82 + y), (111, 100 + y), (108, 105 + y), (86, 105 + y)], fill=OUTLINE)
        d.polygon([(86, 99 + y), (94, 84 + y), (100, 84 + y), (108, 99 + y), (106, 102 + y), (88, 102 + y)], fill=GOLD)
        d.line((90, 88 + y, 98, 88 + y), fill=GOLD_LIGHT, width=1)
        d.ellipse((94, 102 + y, 102, 108 + y), fill=GOLD_LIGHT)
        for rr in (14, 21):
            d.arc((96 - rr, 96 - rr + y, 96 + rr, 96 + rr + y), 210, 330, fill=(100, 220, 255, 180), width=2)
    else:
        d.line((94, 106 + y, 98, 114 + y), fill=GOLD, width=2)
        d.polygon([(89, 121 + y), (95, 110 + y), (101, 110 + y), (108, 121 + y), (105, 124 + y), (92, 124 + y)], fill=OUTLINE)
        d.polygon([(91, 120 + y), (96, 112 + y), (100, 112 + y), (105, 120 + y), (104, 122 + y), (92, 122 + y)], fill=GOLD)
        d.ellipse((96, 121 + y, 101, 126 + y), fill=GOLD_LIGHT)


def hood(d, bob=0, cast=False, curse=False, death=False):
    y = bob
    d.polygon([(43, 26 + y), (52, 12 + y), (72, 9 + y), (88, 20 + y), (93, 39 + y),
               (88, 56 + y), (80, 65 + y), (48, 65 + y), (39, 55 + y), (35, 39 + y)], fill=OUTLINE)
    d.polygon([(46, 27 + y), (54, 16 + y), (71, 13 + y), (84, 22 + y), (88, 39 + y),
               (84, 53 + y), (77, 60 + y), (51, 60 + y), (43, 52 + y), (39, 38 + y)], fill=HOOD)
    d.polygon([(50, 28 + y), (76, 25 + y), (83, 39 + y), (80, 62 + y), (70, 70 + y), (54, 68 + y), (48, 51 + y)], fill=FACE)
    d.polygon([(46, 30 + y), (54, 25 + y), (57, 34 + y), (51, 41 + y)], fill=(20, 17, 16, 255))
    d.polygon([(79, 28 + y), (87, 36 + y), (83, 45 + y), (76, 37 + y)], fill=(20, 17, 16, 255))
    d.polygon([(55, 62 + y), (63, 69 + y), (58, 73 + y), (52, 67 + y)], fill=(20, 17, 16, 255))
    eye_col = EYE_CORE if cast else EYE
    for ex in (54, 68):
        d.ellipse((ex - 4, 45 + y, ex + 4, 53 + y), fill=(20, 115, 210, 90))
        d.polygon([(ex - 3, 49 + y), (ex, 45 + y), (ex + 3, 49 + y), (ex + 2, 52 + y), (ex - 2, 52 + y)], fill=eye_col)
    d.polygon([(39, 49 + y), (30, 58 + y), (38, 59 + y), (35, 66 + y), (44, 60 + y)], fill=OUTLINE)
    d.polygon([(85, 49 + y), (94, 57 + y), (86, 60 + y), (90, 67 + y), (82, 60 + y)], fill=OUTLINE)
    d.polygon([(43, 58 + y), (28, 74 + y), (39, 82 + y), (52, 68 + y)], fill=ROBE)
    d.polygon([(82, 58 + y), (98, 68 + y), (101, 84 + y), (88, 78 + y), (76, 68 + y)], fill=ROBE)
    d.line((42, 59 + y, 31, 70 + y), fill=ROBE_LIGHT, width=1)
    d.line((84, 59 + y, 96, 69 + y), fill=ROBE_LIGHT, width=1)


def frame_image(i):
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    bob = 2 if i == 1 else 0
    cast = i == 2
    bell = i == 3
    curse = i == 4
    death = i == 5
    shadow(d)
    smoke(d, 34, 139, 1.0)
    smoke(d, 105, 133, 0.8)
    body(d, bob, cast, bell, curse, death)
    if cast:
        staff(d, top_x=20, top_y=12, hand_y=78)
        d.ellipse((6, 1, 42, 37), fill=(30, 120, 255, 45))
        flame(d, 24, 14, 1.2)
    elif curse:
        staff(d, top_x=30, top_y=18, hand_y=93)
        flame(d, 31, 30, 1.1)
        flame(d, 24, 112, 0.8)
        flame(d, 104, 120, 0.7)
    else:
        staff(d, top_x=28, top_y=26, hand_y=104)
    hood(d, bob, cast, curse, death)
    offsets = [(101, 56, 0.8), (109, 34, 0.65), (19, 57, 0.7)]
    if i in (2, 4):
        offsets = [(105, 43, 0.9), (111, 25, 0.7), (18, 42, 0.8), (95, 123, 0.6)]
    for k, (x, y, s) in enumerate(offsets):
        flame(d, x + (k % 2) * 2, y + (1 if i == 1 else 0), s)
    if death:
        px = im.load()
        for yy in range(H):
            for xx in range(W):
                r, g, b, a = px[xx, yy]
                if a:
                    px[xx, yy] = (r, g, b, int(a * 0.42))
        for k in range(8):
            flame(d, 30 + k * 9, 100 + (k % 3) * 8, 0.35)
    return im


sheet = Image.new('RGBA', (W * FRAMES, H), (0, 0, 0, 0))
for i in range(FRAMES):
    sheet.alpha_composite(frame_image(i), (i * W, 0))
sheet.save(OUT)
print('saved', OUT, sheet.size)
