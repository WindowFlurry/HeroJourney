"""Compose concept boards and before/after sheets for 101 and the Sacred Valley."""

from __future__ import annotations

import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "docs", "visual", "concept")
CAP = os.path.join(ROOT, "docs", "visual", "captures")
FONT = "C:/Windows/Fonts/msyh.ttc"
FONT_B = "C:/Windows/Fonts/msyhbd.ttc"
BG = (30, 34, 40)
PANEL = (37, 42, 48)
CREAM = (232, 230, 220)
MUTED = (158, 166, 170)
GOLD = (218, 184, 120)
COLD = (150, 196, 214)
RED = (192, 118, 100)


def font(size, bold=False):
    return ImageFont.truetype(FONT_B if bold else FONT, size)


def text(d, xy, s, size=20, color=CREAM, bold=False, anchor="la"):
    d.text(xy, s, font=font(size, bold), fill=color, anchor=anchor)


def marker(d, x, y, n, target=None):
    if target is not None:
        d.line([(x, y), target], fill=COLD + (150,), width=2)
        x, y = target
    r = 18
    d.ellipse([x - r, y - r, x + r, y + r], fill=(25, 28, 32, 232), outline=COLD + (255,), width=2)
    text(d, (x, y - 1), str(n), size=19, color=CREAM, bold=True, anchor="mm")


def board(name, title, subtitle, markers, items, palette, light_text, note):
    art = Image.open(os.path.join(OUT, name)).convert("RGB")
    H = 1410
    canvas = Image.new("RGB", (1920, H), BG)
    canvas.paste(art, (0, 0))
    d = ImageDraw.Draw(canvas, "RGBA")
    for n, x, y, target in markers:
        marker(d, x, y, n, target)
    d.rectangle([0, 1080, 1920, H], fill=PANEL + (255,))
    d.rectangle([0, 1080, 1920, 1083], fill=COLD + (255,))
    text(d, (70, 1108), title, size=42, color=CREAM, bold=True)
    text(d, (70, 1160), subtitle, size=20, color=MUTED)
    text(d, (70, 1200), "概念稿 · 保留 101 与神谕山谷分开", size=17, color=GOLD)
    text(d, (70, 1226), note, size=16, color=MUTED)
    for i, (label, desc) in enumerate(items):
        col = 0 if i < 4 else 1
        row = i if i < 4 else i - 4
        x = 760 + col * 560
        y = 1108 + row * 44
        text(d, (x, y), f"{i + 1:02d}", size=17, color=COLD, bold=True)
        text(d, (x + 34, y - 1), label, size=17, color=CREAM)
        text(d, (x + 34, y + 19), desc, size=12, color=MUTED)
    # palette
    text(d, (70, 1284), "色板", size=13, color=GOLD)
    for i, (pname, hexv) in enumerate(palette):
        x = 70 + i * 96
        d.rectangle([x, 1304, x + 22, 1324], fill=tuple(int(hexv[j:j + 2], 16) for j in (0, 2, 4)) + (255,), outline=(15, 18, 20, 255))
        text(d, (x, 1328), pname, size=11, color=MUTED)
        text(d, (x + 26, 1308), "#" + hexv, size=8, color=MUTED)
    text(d, (70, 1358), "光照 / 粒子", size=13, color=GOLD)
    text(d, (70, 1378), light_text, size=12, color=MUTED)
    text(d, (1260, 1358), "实现原则", size=13, color=GOLD)
    text(d, (1260, 1378), "只替换视觉层：保留出口、出生点、碰撞、职业石碑交互。", size=12, color=MUTED)
    text(d, (70, 1394), "概念图：tools/visual/build_sacred_concepts.py / build_sacred_valley.py · 2026-12-05", size=9, color=(118, 124, 126))
    canvas.save(os.path.join(OUT, name.replace("_overview.png", "_board.png")))
    print("board", name)


def fit(img, w, h):
    return img.resize((w, h), Image.LANCZOS)


def compare():
    pairs = [
        ("101 神谕山径", os.path.join(CAP, "101_mid_before.png"), os.path.join(OUT, "sacred_path_stele.png")),
        ("神谕山谷", os.path.join(CAP, "valley_stone_before.png"), os.path.join(OUT, "sacred_valley_stone.png")),
    ]
    W, H = 900, 506
    canvas = Image.new("RGB", (1920, 1240), BG)
    d = ImageDraw.Draw(canvas, "RGBA")
    text(d, (40, 22), "101 神谕山径 / 神谕山谷 · 实机现状与概念", size=36, color=CREAM, bold=True)
    text(d, (1170, 38), "480×270 相机 · 4× 输出 · 保留原出口与交互", size=17, color=MUTED)
    text(d, (40, 82), "现状 / BEFORE", size=19, color=RED, bold=True)
    text(d, (980, 82), "概念 / AFTER", size=19, color=COLD, bold=True)
    for row, (label, before_path, after_path) in enumerate(pairs):
        y = 116 + row * 520
        before = Image.open(before_path).convert("RGB")
        after = Image.open(after_path).convert("RGB")
        canvas.paste(fit(before, W, H), (40, y))
        canvas.paste(fit(after, W, H), (980, y))
        d.rectangle([40, y, 40 + W, y + H], outline=(70, 78, 84), width=2)
        d.rectangle([980, y, 980 + W, y + H], outline=COLD, width=2)
        d.rectangle([40, y, 176, y + 24], fill=(25, 28, 32, 210))
        text(d, (48, y + 3), label, size=14, color=CREAM)
    text(d, (40, 1160), "现状：纯色草/水、重复树、砖墙石阵、无雾/无光；概念：山门/石碑/桥、冷青石阵/静水/瀑布/金色神谕光。", size=16, color=MUTED)
    text(d, (40, 1192), "这只是概念稿，尚未改动游戏场景；两图保持分开，101 作为 20–40 秒的朝圣门槛。", size=16, color=CREAM)
    canvas.save(os.path.join(OUT, "sacred_maps_before_after.png"))
    print("compare saved")


if __name__ == "__main__":
    board(
        "sacred_path_overview.png",
        "101 神谕山径",
        "阴天薄雾 · 山门与 101 石碑 · 神谕山谷前奏",
        [
            (1, 960, 896, None),
            (2, 1116, 600, None),
            (3, 960, 460, None),
            (4, 960, 208, None),
            (5, 600, 600, None),
        ],
        [
            ("南侧山门", "灰杉村入口 / 朝圣起点"),
            ("101 石碑", "一次性碑文（可选交互）"),
            ("山涧石桥", "路径第二次停顿 / 水声"),
            ("北端山谷远景", "过图前先看到目的地"),
            ("松林岩壁", "低密度 / 保留荒凉"),
        ],
        [("冷草", "6F7A6E"), ("岩壁", "4E5866"), ("湿石", "7C8288"), ("冷雾", "B8C8D4"), ("深松", "2F403C"), ("暖灯", "E8A24E"), ("落叶", "9A6A3E"), ("天光", "C8D8E2")],
        "冷白主光 0.35；山门暖灯 2；石碑冷光 1；北端远景 1。雾/落叶/光尘 ≤120 粒子。",
        "节奏：山门 → 石碑 → 石桥 → 山谷远景；走完约 20–40 秒，不塞战斗。",
    )
    board(
        "sacred_valley_overview.png",
        "神谕山谷",
        "冷青神秘 · 古石阵 / 静水 / 瀑布 · 职业选择目的地",
        [
            (1, 960, 1000, None),
            (2, 960, 600, None),
            (3, 1400, 360, None),
            (4, 1240, 580, None),
            (5, 1640, 480, None),
            (6, 1520, 580, None),
        ],
        [
            ("南侧峡谷入口", "从 101 进入，先看到水池与光柱"),
            ("职业石碑", "金色光柱 / 保留原交互坐标"),
            ("古石阵", "五座巨石 / 符文 / 苔藓"),
            ("静水池", "倒影 / 涟漪 / 低饱和"),
            ("瀑布", "从北侧岩壁落入水池"),
            ("祭坛 / 火盆", "金色神谕光 + 暖火"),
        ],
        [("冷岩", "3E4E60"), ("深水", "1E3A46"), ("石阵", "546274"), ("苔", "4E6A58"), ("神谕金", "E8C26A"), ("光尘", "F4E2A6"), ("雾", "9FB6C8"), ("祭坛火", "E8984A")],
        "金色石碑 1；祭坛 1；火盆 2；巨石符文 1。冷青环境 + 金色神谕光，雾/光尘 ≤160 粒子。",
        "保留职业石碑 (480,300) 的交互；只替换其视觉，不新增战斗或任务状态。",
    )
    compare()
