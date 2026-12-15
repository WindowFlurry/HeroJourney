# -*- coding: utf-8 -*-
"""冒险者公会主厅：图块级平面布置图（30x17 格，16px/格，4x 输出）。"""
import os
from PIL import Image, ImageDraw, ImageFont

BASE = r"C:\Users\26601\Desktop\11.finish\docs\visual\concept\guild"
OUT = os.path.join(BASE, "guild_floorplan.png")

T = 56                     # 每格像素
COLS, ROWS = 30, 17
MX, MY = 64, 96            # 左上留白
LEGEND_H = 470

W = COLS * T + MX * 2
H = ROWS * T + MY + LEGEND_H

CREAM = (239, 229, 209)
CREAM_D = (214, 201, 178)
WOOD_DARK = (74, 51, 39)
WOOD = (138, 103, 72)
WOOD_L = (172, 132, 96)
FLOOR = (139, 104, 73)
FLOOR_L = (160, 122, 87)
INK = (44, 33, 26)
RED = (124, 59, 51)
GOLD = (198, 158, 78)
SAGE = (122, 136, 98)
STONE = (168, 160, 146)
PAPER = (248, 240, 222)

FONT_B = "C:/Windows/Fonts/msyhbd.ttc"
FONT_R = "C:/Windows/Fonts/msyh.ttc"
def f(size, bold=False):
    return ImageFont.truetype(FONT_B if bold else FONT_R, size)

img = Image.new("RGB", (W, H), (247, 243, 234))
d = ImageDraw.Draw(img, "RGBA")

def px(cx, cy):
    """格坐标 -> 像素（左上角）。"""
    return MX + cx * T, MY + cy * T

def rect(x, y, w, h, fill=None, outline=None, width=2, r=0):
    x0, y0 = px(x, y)
    box = [x0, y0, x0 + w * T, y0 + h * T]
    if r:
        d.rounded_rectangle(box, radius=r, fill=fill, outline=outline, width=width)
    else:
        d.rectangle(box, fill=fill, outline=outline, width=width)

# ---------- 墙体 ----------
rect(0, 0, COLS, ROWS, fill=CREAM)
# 墙内侧阴影
d.rectangle([MX, MY, MX + COLS * T, MY + ROWS * T], outline=CREAM_D, width=10)

# ---------- 地板 ----------
rect(1, 1, COLS - 2, ROWS - 2, fill=FLOOR)
# 木板缝
for row in range(2, ROWS - 1, 1):
    y = MY + row * T
    d.line([MX + T, y, MX + (COLS - 1) * T, y], fill=(126, 93, 65), width=2)
# 错缝竖线
for row in range(1, ROWS - 1):
    offset = (row % 3) * 2
    for col in range(2 + offset, COLS - 1, 5):
        x = MX + col * T
        y0 = MY + row * T
        d.line([x, y0, x, y0 + T], fill=(126, 93, 65), width=2)

# ---------- 木梁柱 ----------
for col in range(2, COLS - 2, 4):
    x = MX + col * T
    d.rectangle([x - 5, MY + 8, x + 5, MY + T - 6], fill=WOOD_DARK)
    d.rectangle([x - 5, MY + (ROWS - 1) * T + 6, x + 5, MY + ROWS * T - 8], fill=WOOD_DARK)
# 顶部横梁
d.rectangle([MX + 10, MY + 6, MX + COLS * T - 10, MY + 22], fill=WOOD_DARK)

# ---------- 区域底色 ----------
ZONES = [
    (13, 13, 7, 3, "①", "入口门厅", (198, 158, 78), (13.5, 13.45)),
    (14, 4, 7, 6, "②", "接待柜台", (168, 118, 74), (16.75, 4.35)),
    (8, 1, 7, 3, "③", "委托板墙", (150, 126, 96), (8.5, 3.45)),
    (17, 1, 6, 3, "④", "阶级墙 · 授勋台", (176, 138, 80), (17.45, 3.55)),
    (1, 2, 7, 8, "⑤", "壁炉休息区", (176, 96, 64), (6.2, 2.55)),
    (6, 10, 6, 4, "⑥", "地图桌洽谈区", (122, 136, 98), (6.55, 10.5)),
    (24, 1, 5, 8, "⑦", "楼梯与仓库", (120, 104, 84), (24.55, 1.5)),
    (22, 11, 7, 4, "⑧", "寄存补给角", (132, 124, 104), (22.55, 11.5)),
]
for x, y, w, h, num, name, col, _c in ZONES:
    rect(x, y, w, h, fill=col + (52,), outline=col + (190,), width=3, r=14)

# ---------- 家具 ----------
def text(x, y, s, size=26, bold=False, color=INK, anchor="la", box=None):
    d.text((x, y), s, font=f(size, bold), fill=color, anchor=anchor,
           stroke_width=3 if box else 0, stroke_fill=(247, 243, 234) if box else None)

def chip(cx, cy, s, col, r=17, size=24):
    x, y = px(cx, cy)
    d.ellipse([x - r, y - r, x + r, y + r], fill=col, outline=(247, 243, 234), width=3)
    d.text((x, y + 1), s, font=f(size, True), fill=(255, 252, 245), anchor="mm")

# 门（下方中央开口）
door_x = MX + 14 * T
d.rectangle([door_x, MY + (ROWS - 1) * T, door_x + 2 * T, MY + ROWS * T - 6], fill=(252, 233, 190))
d.rectangle([door_x, MY + (ROWS - 1) * T, door_x + 2 * T, MY + ROWS * T - 6], outline=WOOD_DARK, width=4)
text(door_x + T, MY + (ROWS - 1) * T + T // 2 + 2, "入口", 22, True, (120, 82, 44), anchor="mm")

# 壁炉
rect(1, 3, 3, 3, fill=STONE, outline=WOOD_DARK, width=4)
rect(1.35, 3.4, 2.3, 1.5, fill=(60, 44, 38), outline=None)
d.ellipse([px(1.9, 4.0)[0], px(1.9, 4.0)[1], px(3.1, 5.1)[0], px(3.1, 5.1)[1]], fill=(232, 142, 58))
d.ellipse([px(2.2, 4.3)[0], px(2.2, 4.3)[1], px(2.85, 4.85)[0], px(2.85, 4.85)[1]], fill=(248, 206, 108))
# 长凳
rect(1, 6, 1, 2, fill=WOOD_L, outline=WOOD_DARK, width=3)
rect(4.6, 6.4, 1, 2, fill=WOOD_L, outline=WOOD_DARK, width=3)
# 兽皮地毯
d.polygon([px(2.2, 7.4), px(4.6, 7.1), px(6.4, 8.0), px(6.0, 9.6),
           px(4.4, 10.0), px(2.6, 9.4), px(2.0, 8.4)], fill=(206, 178, 142), outline=(150, 120, 88))
# 红地毯
rect(2, 11, 4, 4, fill=RED, outline=(86, 40, 34), width=4)
rect(2.3, 11.3, 3.4, 3.4, outline=(160, 92, 74), width=2)

# 柜台（L 形）
rect(14, 8, 7, 2, fill=WOOD_L, outline=WOOD_DARK, width=4)
rect(19, 4, 2, 5, fill=WOOD_L, outline=WOOD_DARK, width=4)
rect(14.2, 8.2, 6.6, 1.0, fill=(190, 150, 110))
# 台面物件
rect(14.6, 8.3, 1.2, 0.8, fill=PAPER, outline=WOOD_DARK, width=2)   # 登记簿
d.ellipse([px(16.1, 8.3)[0], px(16.1, 8.3)[1], px(16.55, 8.7)[0], px(16.55, 8.7)[1]], fill=GOLD)  # 印章
rect(19.4, 4.3, 1.2, 1.0, fill=(228, 206, 162), outline=WOOD_DARK, width=2)  # 委托单槽
text(px(16.0, 9.35)[0], px(16.0, 9.35)[1], "米拉站位", 20, False, (86, 60, 42), anchor="ma")
# 授勋台
rect(15.4, 5.2, 1.6, 1.6, fill=WOOD, outline=WOOD_DARK, width=3)
rect(15.6, 5.4, 1.2, 1.0, fill=RED, outline=(86, 40, 34), width=2)

# 委托板
rect(8.4, 1.05, 2.9, 1.5, fill=WOOD_DARK, outline=(38, 26, 20), width=3)
rect(11.6, 1.05, 2.9, 1.5, fill=WOOD_DARK, outline=(38, 26, 20), width=3)
for i, bx in enumerate([8.6, 9.5, 10.3, 11.8, 12.7, 13.5]):
    d.rectangle([px(bx, 1.2)[0], px(bx, 1.2)[1], px(bx, 1.2)[0] + 22, px(bx, 1.2)[1] + 30], fill=PAPER)
    d.ellipse([px(bx, 1.2)[0] + 4, px(bx, 1.2)[1] + 6, px(bx, 1.2)[0] + 12, px(bx, 1.2)[1] + 14], fill=RED)

# 阶级墙（六枚徽章）
badge_cols = [(128, 88, 56), (86, 122, 110), (176, 176, 172), (204, 164, 74), (120, 140, 176), (92, 78, 68)]
for i, bc in enumerate(badge_cols):
    cx, cy = px(17.9 + i * 0.78, 1.65)
    d.ellipse([cx - 14, cy - 14, cx + 14, cy + 14], fill=bc, outline=(247, 243, 234), width=3)
# 盾牌
d.polygon([px(22.3, 1.1), px(23.6, 1.1), px(23.6, 2.0), px(22.95, 2.55), px(22.3, 2.0)],
          fill=(150, 60, 52), outline=(60, 38, 32))
d.polygon([px(24.0, 1.1), px(25.2, 1.1), px(25.2, 1.95), px(24.6, 2.45), px(24.0, 1.95)],
          fill=(150, 150, 148), outline=(60, 38, 32))

# 楼梯
sx, sy = px(24.4, 2.0)
for i in range(6):
    d.rectangle([sx, sy + i * 28, sx + 3.2 * T, sy + i * 28 + 22], fill=(150, 110, 74) if i % 2 == 0 else (132, 96, 64),
                outline=(74, 51, 39), width=2)
text(sx + 1.6 * T, sy + 6 * 28 + 6, "上二层", 20, False, (70, 50, 38), anchor="ma")
# 桶与箱
for (bx, by, w, h, c) in [(26.6, 6.6, 1, 1, (120, 84, 56)), (27.6, 7.4, 1, 1, (146, 108, 68)),
                          (23.6, 12.4, 1, 1, (138, 100, 64)), (25.2, 12.8, 1, 1, (120, 88, 58)),
                          (27.4, 13.6, 1, 1, (132, 96, 62))]:
    rect(bx, by, w, h, fill=c, outline=(66, 44, 34), width=3)
text(px(23.4, 14.6)[0], px(23.4, 14.6)[1], "寄存箱", 20, False, (86, 64, 46))
# 地图桌
cx, cy = px(11.6, 12.4)
r = 1.35 * T
d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(162, 124, 88), outline=(74, 51, 39), width=4)
d.ellipse([cx - r * 0.55, cy - r * 0.4, cx + r * 0.55, cy + r * 0.45], fill=PAPER, outline=(150, 128, 96), width=2)
# 圆凳
for a in [(-1.9, 0.2), (0.0, 1.9), (1.9, 0.3)]:
    ox, oy = px(11.6 + a[0], 12.4 + a[1])
    d.ellipse([ox - 16, oy - 16, ox + 16, oy + 16], fill=(150, 112, 78), outline=(74, 51, 39), width=3)

# ---------- 灯光点位 ----------
LIGHTS = [
    (4.4, 4.6, "L1", "壁炉火光"),
    (17.4, 7.2, "L2", "柜台吊灯"),
    (23.2, 7.6, "L3", "楼梯口油灯"),
    (11.6, 12.3, "L4", "桌面烛光"),
    (15.0, 16.3, "L5", "门口天光"),
]
for lx, ly, tag, _ in LIGHTS:
    x, y = px(lx, ly)
    for rr, aa in [(72, 26), (52, 40), (34, 64)]:
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=(255, 206, 120, aa))
    d.ellipse([x - 12, y - 12, x + 12, y + 12], fill=(255, 236, 170), outline=(120, 82, 44), width=3)
    d.text((x, y - 44), tag, font=f(22, True), fill=(120, 78, 40), anchor="mm",
           stroke_width=3, stroke_fill=(247, 243, 234))

# ---------- 区域编号 ----------
for x, y, w, h, num, name, col, (cx, cy) in ZONES:
    chip(cx, cy, num, col)

# 家具点名标注
def tag(x, y, s):
    tx, ty = px(x, y)
    d.text((tx, ty), s, font=f(20, True), fill=(70, 52, 38),
           stroke_width=4, stroke_fill=(247, 243, 234))

tag(15.05, 6.95, "授勋台")
tag(1.35, 2.9, "壁炉")

# ---------- 标题 ----------
d.text((MX, 34), "冒险者公会 · 主厅平面布置", font=f(40, True), fill=INK)
d.text((W - MX, 46), "30 × 17 格 · 16 px/格 · 480 × 272", font=f(24), fill=(110, 94, 78), anchor="ra")

# ---------- 图例 ----------
ly = MY + ROWS * T + 46
d.line([MX, ly - 18, W - MX, ly - 18], fill=(206, 194, 176), width=2)
d.text((MX, ly), "分区", font=f(28, True), fill=INK)
items = [
    ("①", "入口门厅 7×3", "门口缓冲，进门即见柜台；地垫+门牌"),
    ("②", "接待柜台 7×6", "L 形柜，登记/接任务/晋升授勋；米拉站在内侧"),
    ("③", "委托板墙 7×3", "双板委托，任务日志入口；红蜡封标记难度"),
    ("④", "阶级墙 6×3", "六阶徽章 + 两面盾牌；授勋台在柜台内侧"),
    ("⑤", "壁炉休息区 7×8", "篝火回复感；长凳+兽皮毯+挂锅，NPC 闲聊位"),
    ("⑥", "地图桌洽谈区 6×4", "三碑/章节进度可视化；圆桌+三凳"),
    ("⑦", "楼梯与仓库 5×8", "上二层宿舍；梯下木桶木箱做遮挡"),
    ("⑧", "寄存补给角 7×4", "装备寄存箱、药草筐、绿植收边"),
]
col_w = (W - MX * 2) // 2
for i, (num, title, desc) in enumerate(items):
    col = i % 2
    row = i // 2
    x = MX + col * col_w
    y = ly + 56 + row * 92
    col_color = ZONES[i][6]
    d.ellipse([x, y + 4, x + 40, y + 44], fill=col_color)
    d.text((x + 20, y + 25), num, font=f(24, True), fill=(255, 252, 245), anchor="mm")
    d.text((x + 54, y + 2), title, font=f(26, True), fill=INK)
    d.text((x + 54, y + 40), desc, font=f(21), fill=(96, 82, 68))

# 灯光图例
lx0 = MX + col_w + 40
d.text((lx0, ly + 56 + 4 * 92 + 6), "灯光点位", font=f(24, True), fill=INK)
for i, (_, _, tag, name) in enumerate(LIGHTS):
    y = ly + 56 + 4 * 92 + 46 + i * 34
    d.ellipse([lx0, y + 6, lx0 + 20, y + 26], fill=(255, 214, 138), outline=(120, 82, 44), width=2)
    d.text((lx0 + 30, y), f"{tag}  {name}", font=f(21), fill=(96, 82, 68))

img.save(OUT)
print("saved", OUT, img.size)
