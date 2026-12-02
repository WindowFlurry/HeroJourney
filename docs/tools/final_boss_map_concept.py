from PIL import Image, ImageDraw, ImageFont
import math

W, H = 1600, 1000
BG = (232, 222, 198)
INK = (54, 43, 34)
SEA = (86, 135, 164)
SEA_DARK = (62, 105, 132)
COAST = (219, 164, 122)
COAST_DARK = (170, 104, 69)
ISLAND = (126, 75, 66)
ISLAND_DARK = (86, 47, 43)
LAVA = (204, 76, 38)
SAND = (231, 203, 149)
GOLD = (166, 124, 50)
FONT = "C:/Windows/Fonts/msyh.ttc"
FONT_B = "C:/Windows/Fonts/msyhbd.ttc"


def f(size, bold=False):
    return ImageFont.truetype(FONT_B if bold else FONT, size)


def text(d, xy, s, size=18, color=INK, bold=False, anchor=None):
    d.text(xy, s, font=f(size, bold), fill=color, anchor=anchor)


def rounded(d, box, r, fill, outline=None, width=2):
    d.rounded_rectangle(box, radius=r, fill=fill, outline=outline, width=width)


def dashed_line(d, p1, p2, color, width=3, dash=12, gap=8):
    x1, y1 = p1
    x2, y2 = p2
    length = math.hypot(x2 - x1, y2 - y1)
    if length <= 0:
        return
    ux, uy = (x2 - x1) / length, (y2 - y1) / length
    t = 0
    while t < length:
        a = (x1 + ux * t, y1 + uy * t)
        b = (x1 + ux * min(t + dash, length), y1 + uy * min(t + dash, length))
        d.line([a, b], fill=color, width=width)
        t += dash + gap


def wave(d, x, y, s=1.0):
    for i in range(3):
        yy = y + i * 9 * s
        d.arc((x, yy, x + 28 * s, yy + 10 * s), 200, 340, fill=(195, 225, 235), width=2)


def boat(d, x, y, s=1.0):
    d.polygon([(x - 26*s, y), (x + 26*s, y), (x + 18*s, y + 13*s), (x - 18*s, y + 13*s)], fill=(83, 58, 37))
    d.line((x, y - 30*s, x, y), fill=(83, 58, 37), width=3)
    d.polygon([(x + 1*s, y - 29*s), (x + 22*s, y - 8*s), (x + 1*s, y - 5*s)], fill=(228, 211, 166))
    d.polygon([(x - 1*s, y - 25*s), (x - 18*s, y - 8*s), (x - 1*s, y - 5*s)], fill=(198, 180, 137))


img = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(img)
# subtle paper texture
for i in range(0, W, 36):
    d.line((i, 0, i, H), fill=(238, 230, 208), width=1)
for j in range(0, H, 36):
    d.line((0, j, W, j), fill=(238, 230, 208), width=1)

# title
text(d, (W // 2, 32), "赤烬海岸  →  最终决战岛", 38, INK, True, "ma")
text(d, (W // 2, 82), "地图概念稿 · 相对位置与海路流程（非实际比例）", 19, (92, 76, 58), False, "ma")
d.line((260, 112, W - 260, 112), fill=GOLD, width=2)
text(d, (W // 2, 126), "已修正：最终航线起点改为白鹿镇码头；赤烬海岸只作为三关之一，不再需要重复进入。", 17, (154, 67, 40), True, "ma")

# ---------- coast panel ----------
coast_box = (90, 190, 810, 860)
rounded(d, coast_box, 18, SAND, (126, 95, 62), 3)
text(d, (450, 214), "赤烬海岸", 28, (102, 47, 30), True, "ma")
text(d, (450, 250), "现有区域 · 海崖 / 灯塔 / 沉船 / 码头", 16, (112, 83, 58), False, "ma")

# sea on east/south side
d.polygon([(650, 280), (790, 280), (790, 840), (90, 840), (90, 740), (560, 740), (650, 660)], fill=SEA)
for xx, yy, ss in [(690, 320, 1.1), (730, 400, 1.0), (690, 520, 1.2), (730, 650, 0.9), (160, 790, 1.1), (300, 805, 1.0), (470, 800, 1.1), (620, 795, 0.8)]:
    wave(d, xx, yy, ss)

# coast land shape
d.polygon([(120, 300), (640, 300), (640, 430), (590, 500), (620, 580), (560, 680), (580, 740), (120, 740)], fill=COAST)
d.polygon([(120, 300), (640, 300), (640, 335), (120, 335)], fill=COAST_DARK)
# cliff / ash patches
d.ellipse((145, 380, 300, 440), fill=(197, 133, 96))
d.ellipse((430, 635, 590, 710), fill=(196, 139, 99))

# landmarks
# lighthouse
d.rectangle((165, 385, 205, 475), fill=(239, 230, 204), outline=(104, 80, 58), width=2)
d.rectangle((155, 370, 215, 390), fill=(135, 96, 66), outline=(104, 80, 58), width=2)
d.ellipse((172, 395, 198, 425), fill=(244, 214, 118), outline=(180, 139, 60), width=2)
text(d, (190, 500), "灯塔", 18, (86, 60, 42), True, "ma")
# wreck
d.polygon([(400, 570), (500, 545), (535, 585), (470, 620), (405, 605)], fill=(99, 69, 48))
d.line((420, 565, 470, 600), fill=(60, 45, 34), width=4)
text(d, (455, 638), "沉船湾", 18, (86, 60, 42), True, "ma")
# altar
d.ellipse((560, 455, 635, 530), fill=(126, 77, 65), outline=(80, 48, 40), width=3)
d.ellipse((580, 475, 615, 510), fill=(206, 93, 55))
text(d, (598, 548), "龙骨祭坛", 18, (86, 60, 42), True, "ma")
# camp
d.rectangle((165, 665, 255, 715), fill=(117, 79, 54), outline=(80, 55, 38), width=2)
d.polygon([(155, 665), (210, 630), (265, 665)], fill=(146, 93, 57), outline=(80, 55, 38))
text(d, (210, 735), "海岸营地", 17, (86, 60, 42), True, "ma")
# dock
d.rectangle((610, 690, 710, 710), fill=(125, 86, 54), outline=(74, 51, 36), width=2)
for xx in range(620, 710, 22):
    d.line((xx, 690, xx, 748), fill=(96, 65, 43), width=3)
d.ellipse((655, 668, 675, 688), fill=(176, 132, 58), outline=(102, 74, 40), width=2)
text(d, (660, 754), "船坞（新增）", 17, (102, 47, 30), True, "ma")

# boat and route
boat(d, 760, 650, 1.0)
# route bezier-ish points
route = [(735, 650), (825, 610), (910, 565), (990, 540), (1065, 520), (1135, 505)]
for i in range(len(route) - 1):
    dashed_line(d, route[i], route[i + 1], (245, 233, 199), 4, 14, 8)
for p in route[1:-1]:
    d.ellipse((p[0]-3, p[1]-3, p[0]+3, p[1]+3), fill=(245, 233, 199))
text(d, (915, 620), "海路 · 航行约 1 分钟", 20, (245, 233, 199), True, "ma")
text(d, (915, 648), "上船后切换独立海路场景", 15, (221, 236, 242), False, "ma")

# gate note on coast
note_box = (125, 780, 755, 835)
rounded(d, note_box, 10, (246, 235, 209), (165, 123, 64), 2)
text(d, (145, 797), "航道条件", 15, (142, 67, 37), True)
text(d, (225, 797), "三碑全部点亮 + 回公会复命 → 船坞开放", 14, (88, 66, 49))
text(d, (145, 817), "未完成时", 13, (142, 67, 37), True)
text(d, (225, 817), "靠近船坞提示：需先完成三处誓火", 13, (88, 66, 49))

# ---------- island panel ----------
island_box = (1030, 230, 1530, 760)
# sea halo around island
d.ellipse((1060, 260, 1510, 720), fill=(78, 123, 146))
for xx, yy, ss in [(1080, 330, 1.2), (1420, 360, 1.1), (1090, 620, 1.0), (1410, 650, 1.2)]:
    wave(d, xx, yy, ss)
# volcanic island
d.ellipse((1115, 320, 1475, 670), fill=ISLAND, outline=ISLAND_DARK, width=5)
d.ellipse((1160, 360, 1430, 625), fill=(146, 88, 72), outline=(80, 44, 40), width=3)
# lava veins
for pts in [
    [(1230, 590), (1255, 535), (1240, 480), (1280, 430)],
    [(1190, 550), (1210, 500), (1195, 455)],
    [(1350, 600), (1325, 545), (1350, 500), (1330, 455)],
]:
    d.line(pts, fill=LAVA, width=7, joint="curve")
    d.line(pts, fill=(255, 150, 76), width=2, joint="curve")
# nest / arena
d.ellipse((1240, 390, 1395, 545), fill=(92, 53, 45), outline=(54, 34, 30), width=3)
d.ellipse((1265, 415, 1370, 520), fill=(119, 55, 40), outline=(209, 110, 62), width=2)
for x, y in [(1285, 435), (1330, 455), (1300, 490), (1350, 500)]:
    d.ellipse((x, y, x+24, y+18), fill=(235, 91, 43))
text(d, (1318, 565), "龙巢 · 最终决战", 21, (255, 221, 180), True, "ma")
# landing
d.rectangle((1100, 585, 1165, 605), fill=(118, 80, 52), outline=(66, 45, 32), width=2)
d.ellipse((1120, 560, 1145, 585), fill=(176, 132, 58), outline=(102, 74, 40), width=2)
text(d, (1125, 625), "登陆点", 17, (255, 231, 190), True, "ma")
text(d, (1318, 286), "最终决战岛", 28, (245, 221, 178), True, "ma")
text(d, (1318, 318), "独立场景 · 火山岛 / 龙巢 / 决战场地", 15, (234, 218, 188), False, "ma")

# legend / process
leg_box = (90, 885, 1530, 955)
rounded(d, leg_box, 12, (246, 235, 209), (165, 123, 64), 2)
text(d, (112, 900), "建议流程", 16, (142, 67, 37), True)
steps = ["三碑点亮", "回公会复命", "赤烬海岸船坞", "F 上船", "约 1 分钟海路", "最终决战岛"]
x = 230
for i, s in enumerate(steps):
    text(d, (x, 900), s, 15, (80, 61, 46), True)
    if i < len(steps) - 1:
        text(d, (x + 112, 900), "→", 16, (176, 128, 57), True)
    x += 205

text(d, (W - 24, H - 18), "概念稿 · 最终 Boss 区域布局", 12, (130, 110, 86), False, "ra")
img.save("docs/final_boss_map_concept.png")
print("saved docs/final_boss_map_concept.png", img.size)
