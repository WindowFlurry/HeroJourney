"""Compose the Grayfir Village concept presentation board and before/after."""

from __future__ import annotations

import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "docs", "visual", "concept")
CAP = os.path.join(ROOT, "docs", "visual", "captures")

FONT = "C:/Windows/Fonts/msyh.ttc"
FONT_B = "C:/Windows/Fonts/msyhbd.ttc"

BG = (34, 33, 27)
PANEL = (39, 38, 32)
CREAM = (235, 225, 204)
MUTED = (168, 159, 137)
GOLD = (214, 168, 92)
GOLD_LIGHT = (240, 203, 139)
RED = (186, 106, 86)
INK = (32, 30, 24)


def font(size, bold=False):
    return ImageFont.truetype(FONT_B if bold else FONT, size)


def text(d, xy, s, size=20, color=CREAM, bold=False, anchor="la"):
    d.text(xy, s, font=font(size, bold), fill=color, anchor=anchor)


def marker(d, x, y, n, target=None):
    if target is not None:
        d.line([(x, y), target], fill=(214, 168, 92, 150), width=2)
        x, y = target
    r = 18
    d.ellipse([x - r, y - r, x + r, y + r], fill=(37, 35, 28, 232), outline=GOLD + (255,), width=2)
    text(d, (x, y - 1), str(n), size=19, color=GOLD_LIGHT, bold=True, anchor="mm")


def make_board():
    art = Image.open(os.path.join(OUT, "grayfir_village_concept_overview.png")).convert("RGB")
    H = 1410
    canvas = Image.new("RGB", (1920, H), BG)
    canvas.paste(art, (0, 0))
    d = ImageDraw.Draw(canvas, "RGBA")

    # numbered callouts on the art
    marker(d, 300, 610, 1)
    marker(d, 735, 520, 2)
    marker(d, 1252, 600, 3, target=(1180, 610))
    marker(d, 812, 884, 4)
    marker(d, 1392, 450, 5)
    marker(d, 652, 86, 6)
    marker(d, 1772, 552, 7, target=(1820, 620))
    marker(d, 1048, 700, 8)
    marker(d, 250, 220, 9)
    marker(d, 1262, 478, 10, target=(1224, 500))

    # panel
    d.rectangle([0, 1080, 1920, H], fill=PANEL + (255,))
    d.rectangle([0, 1080, 1920, 1083], fill=GOLD + (255,))

    text(d, (70, 1108), "灰杉村", size=46, color=CREAM, bold=True)
    text(d, (272, 1124), "视觉重制概念", size=25, color=GOLD_LIGHT, bold=True)
    text(d, (70, 1172), "丰收祭前夕的清晨 · 480×270 基准 · 4× 像素放大", size=19, color=MUTED)
    text(d, (70, 1202), "只改视觉层：碰撞、任务、存档与交互坐标保持不动。", size=17, color=MUTED)
    text(d, (70, 1246), "设计关键词", size=16, color=GOLD)
    text(d, (70, 1270), "木构农舍 / 丰收祭 / 老灰杉 / 清晨炊烟", size=18, color=CREAM)

    items = [
        ("主角住宅 · 出生点", "木构农舍 + 菜园 + 柴棚"),
        ("加雷斯宅 · 任务焦点", "石阶门廊 + 旗帜 + 暖窗"),
        ("丰收祭广场", "篝火 + 摊位 + 水井"),
        ("铁匠铺", "开放式炉膛 + 工具架"),
        ("村庄商店", "布篷 + 果蔬货箱"),
        ("北门 · 101 神谕山径", "木门楼 + 方向牌"),
        ("东门 · 110 灰鹿古道", "门楼 + 灯笼 + 林道"),
        ("老灰杉", "彩带 + 灯笼 + 树荫"),
        ("果林与农田", "苹果树 + 玉米地 + 稻草人"),
        ("水井", "石井 + 木架 + 水桶"),
    ]
    for i, (title, note) in enumerate(items):
        col = 0 if i < 5 else 1
        row = i if i < 5 else i - 5
        x = 690 + col * 570
        y = 1112 + row * 40
        text(d, (x, y), f"{i + 1:02d}", size=17, color=GOLD, bold=True)
        text(d, (x + 32, y - 1), title, size=17, color=CREAM)
        text(d, (x + 32, y + 18), note, size=13, color=MUTED)

    text(d, (1260, 1318), "光照预算", size=14, color=GOLD)
    text(d, (1260, 1338), "篝火 + 炉火 + 2 窗光 + 2 灯笼 = 6 点光（其余窗光自发光）", size=13, color=MUTED)
    text(d, (1260, 1358), "炊烟 / 火星 / 薄雾 / 光尘 ≤ 300 粒子", size=13, color=MUTED)

    # palette
    palette = [
        ("草地", "7A8D41"), ("土路", "967C5C"), ("木构", "48321F"),
        ("灰泥", "D5BE96"), ("屋顶", "4A3426"), ("石材", "766F60"),
        ("灰杉", "3E5444"), ("暖窗", "FFCB7A"),
    ]
    text(d, (70, 1318), "色板", size=14, color=GOLD)
    for i, (name, hexv) in enumerate(palette):
        x = 70 + i * 78
        d.rectangle([x, 1338, x + 20, 1358], fill=tuple(int(hexv[j:j + 2], 16) for j in (0, 2, 4)) + (255,), outline=(20, 18, 14, 255))
        text(d, (x, 1362), name, size=11, color=MUTED)
        text(d, (x + 24, 1341), "#" + hexv, size=8, color=MUTED)

    text(d, (70, 1382), "概念图与脚本：tools/visual/build_grayfir_concept.py · 视觉基准 docs/visual/lookdev/10_dusk.png · 2026-12-05", size=10, color=(125, 118, 100))

    canvas.save(os.path.join(OUT, "grayfir_village_concept_board.png"))
    print("board saved")


def fit(img, w, h):
    return img.resize((w, h), Image.LANCZOS)


def callout(d, xy, target, text_str, color=RED):
    x, y = xy
    tw = 12 + len(text_str) * 18
    d.rectangle([x, y, x + tw, y + 28], fill=(30, 28, 22, 225), outline=color + (255,), width=2)
    text(d, (x + 8, y + 4), text_str, size=16, color=(240, 218, 200))
    d.line([(x + tw if target[0] > x else x, y + 14), target], fill=color + (210,), width=2)
    d.ellipse([target[0] - 3, target[1] - 3, target[0] + 3, target[1] + 3], fill=color + (255,))


def make_compare():
    before = Image.open(os.path.join(CAP, "village_before_plaza.png")).convert("RGB")
    after = Image.open(os.path.join(OUT, "grayfir_village_concept_plaza.png")).convert("RGB")
    w, h = 900, 506
    canvas = Image.new("RGB", (1920, 800), BG)
    d = ImageDraw.Draw(canvas, "RGBA")

    text(d, (40, 26), "灰杉村广场 · 同一机位对比", size=36, color=CREAM, bold=True)
    text(d, (1170, 40), "480×270 相机 · 4× 输出 · 玩家坐标 (560, 300)", size=17, color=MUTED)

    text(d, (40, 84), "现状 / BEFORE", size=19, color=RED, bold=True)
    text(d, (980, 84), "概念 / AFTER", size=19, color=GOLD_LIGHT, bold=True)
    canvas.paste(fit(before, w, h), (40, 116))
    canvas.paste(fit(after, w, h), (980, 116))
    d.rectangle([40, 116, 40 + w, 116 + h], outline=(80, 74, 60, 255), width=2)
    d.rectangle([980, 116, 980 + w, 116 + h], outline=GOLD + (255,), width=2)

    callout(d, (70, 164), (300, 210), "占位砖块房屋")
    callout(d, (470, 300), (505, 325), "篝火与木桩重叠")
    callout(d, (70, 500), (300, 470), "纯色草地 / 道路")

    text(d, (40, 650), "现状：砖块占位建筑、纯色地形、篝火与木桩互相遮挡，缺少光照和材质层次。", size=17, color=MUTED)
    text(d, (980, 650), "概念：木构村落、丰收祭广场、老灰杉与统一清晨光照，角色和路径保持第一可读。", size=17, color=CREAM)
    text(d, (40, 700), "目标：让灰杉村达到白桦营地出生点的完成度，并保留所有玩法坐标。", size=17, color=CREAM)
    text(d, (40, 746), "概念图：grayfir_village_concept_plaza.png · 对比脚本：tools/visual/build_grayfir_concept_board.py", size=13, color=(125, 118, 100))

    canvas.save(os.path.join(OUT, "grayfir_village_before_after.png"))
    print("compare saved")


if __name__ == "__main__":
    make_board()
    make_compare()
