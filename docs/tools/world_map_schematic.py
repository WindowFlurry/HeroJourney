# -*- coding: utf-8 -*-
"""白鹿地区世界地图示意图：依据各场景出口关系排布区域与道路。"""
from PIL import Image, ImageDraw, ImageFont

W, H = 1280, 860
BG = (233, 222, 194)
INK = (52, 43, 34)
ROUTE = (124, 98, 64)
SEA = (91, 134, 168)

REG = "C:/Windows/Fonts/msyh.ttc"
REG_B = "C:/Windows/Fonts/msyhbd.ttc"

def font(size, bold=False):
    return ImageFont.truetype(REG_B if bold else REG, size)

# 区域节点：中心坐标、配色、副标题、子地点、首领标记
NODES = {
    "grayfir": dict(
        name="灰杉村", tag="起点 · 新手村", cx=180, cy=470,
        fill=(205, 217, 168), border=(94, 115, 80),
        places=["出生住宅", "中央广场", "职业石碑", "铁匠铺", "东门"],
        boss=None),
    "sacred_valley": dict(
        name="神谕山谷", tag="神谕 · 石阵", cx=180, cy=190,
        fill=(188, 208, 200), border=(85, 114, 108),
        places=["山径入口", "神谕祭坛", "古石阵", "林间瀑布"],
        boss="首领 · 盲眼神谕"),
    "white_deer": dict(
        name="白鹿镇", tag="枢纽 · 冒险者公会", cx=600, cy=470,
        fill=(230, 215, 168), border=(138, 118, 69),
        places=["冒险者公会", "旅馆", "商店", "铁匠铺", "教堂", "钟楼"],
        boss=None),
    "birch": dict(
        name="白桦林地", tag="猎场 · 渡口", cx=600, cy=190,
        fill=(216, 224, 196), border=(124, 138, 99),
        places=["白桦营地", "猎场", "古树祭坛", "南渡口"],
        boss=None),
    "abbey": dict(
        name="失誓修道院", tag="亡灵 · 誓约", cx=1020, cy=470,
        fill=(201, 191, 210), border=(95, 82, 112),
        places=["墓园", "钟楼", "失誓修道院", "地下墓穴"],
        boss="首领 · 无誓主教"),
    "red_ash": dict(
        name="赤烬海岸", tag="矿场 · 烈焰", cx=600, cy=710,
        fill=(227, 169, 138), border=(138, 74, 48),
        places=["海岸营地", "灯塔", "龙焰矿场", "烈焰祭坛"],
        boss=None),
    "island": dict(
        name="烬冠岛", tag="终局 · 火山岛", cx=1020, cy=710,
        fill=(217, 154, 140), border=(110, 50, 40),
        places=["登陆点", "熔岩桥", "烬脊峰", "龙骨巢"],
        boss="首领 · 烬冠"),
}

# 道路：(起点, 终点, 道路名, 方向, 是否海路)
ROUTES = [
    ("grayfir", "sacred_valley", "101 神谕山径", "N", False),
    ("grayfir", "white_deer", "110 灰鹿古道", "E", False),
    ("white_deer", "birch", "120 白桦径", "N", False),
    ("white_deer", "abbey", "130 失誓朝圣路", "E", False),
    ("white_deer", "red_ash", "140 赤烬驿道", "S", False),
    ("red_ash", "island", "海路 · 渡轮", "E", True),
]

BW, BH = 280, 150

def edge(a, b, direction):
    ax, ay = NODES[a]["cx"], NODES[a]["cy"]
    bx, by = NODES[b]["cx"], NODES[b]["cy"]
    if direction == "N":
        return (ax, ay - BH // 2, bx, by + BH // 2)
    if direction == "S":
        return (ax, ay + BH // 2, bx, by - BH // 2)
    if direction == "E":
        return (ax + BW // 2, ay, bx - BW // 2, by)
    return (ax - BW // 2, ay, bx + BW // 2, by)

img = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(img)

# 背景装饰：岛屿侧浅海
d.rectangle([880, 620, 1280, 860], fill=(210, 224, 228))

# 道路先画在底层
for a, b, label, direction, sea in ROUTES:
    x1, y1, x2, y2 = edge(a, b, direction)
    color = SEA if sea else ROUTE
    if sea:
        for i in range(x1, x2, 18):
            d.line([(i, y1), (min(i + 10, x2), y1)], fill=color, width=5)
    else:
        d.line([(x1, y1), (x2, y2)], fill=color, width=10)
        d.line([(x1, y1), (x2, y2)], fill=(168, 138, 96), width=3)
    # 道路标签 pill
    lx, ly = (x1 + x2) // 2, (y1 + y2) // 2
    tw = d.textlength(label, font=font(15))
    d.rounded_rectangle([lx - tw // 2 - 10, ly - 14, lx + tw // 2 + 10, ly + 14],
                         radius=8, fill=(247, 240, 222), outline=color, width=2)
    d.text((lx, ly), label, font=font(15), fill=INK, anchor="mm")

# 区域块
for key, n in NODES.items():
    x0, y0 = n["cx"] - BW // 2, n["cy"] - BH // 2
    x1, y1 = n["cx"] + BW // 2, n["cy"] + BH // 2
    d.rounded_rectangle([x0, y0, x1, y1], radius=16, fill=n["fill"],
                        outline=n["border"], width=4)
    d.text((n["cx"], y0 + 22), n["name"], font=font(24, True), fill=INK, anchor="mm")
    d.text((n["cx"], y0 + 50), n["tag"], font=font(13), fill=n["border"], anchor="mm")
    places = " · ".join(n["places"])
    d.text((n["cx"], y0 + 84), places, font=font(13), fill=INK, anchor="mm")
    if n["boss"]:
        bw = d.textlength(n["boss"], font=font(13, True))
        d.rounded_rectangle([n["cx"] - bw // 2 - 10, y1 - 30, n["cx"] + bw // 2 + 10, y1 - 8],
                             radius=8, fill=(120, 44, 38), outline=(80, 28, 24), width=2)
        d.text((n["cx"], y1 - 19), n["boss"], font=font(13, True),
               fill=(247, 238, 220), anchor="mm")

# 标题
d.text((40, 30), "白鹿地区 · 世界地图示意图", font=font(30, True), fill=INK)
d.text((40, 72), "区域与道路连接依据场景出口整理；暖色区域偏近战危险，冷色区域偏魔法与林地",
       font=font(15), fill=(90, 76, 58))

# 图例
lx, ly = 40, 815
d.line([(lx, ly), (lx + 40, ly)], fill=ROUTE, width=10)
d.line([(lx, ly), (lx + 40, ly)], fill=(168, 138, 96), width=3)
d.text((lx + 52, ly), "通行道路", font=font(14), fill=INK, anchor="lm")
d.line([(lx + 170, ly), (lx + 210, ly)], fill=SEA, width=5)
d.text((lx + 222, ly), "海上航路", font=font(14), fill=INK, anchor="lm")
d.rounded_rectangle([lx + 330, ly - 12, lx + 354, ly + 12], radius=6,
                    fill=(120, 44, 38))
d.text((lx + 366, ly), "首领区域", font=font(14), fill=INK, anchor="lm")

out = "C:/Users/26601/Desktop/11.finish/docs/world_map_schematic.png"
img.save(out)
print("saved", out)
