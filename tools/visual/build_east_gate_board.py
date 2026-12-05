"""Compose the east gate concept board and before/after sheet."""

from __future__ import annotations

import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "docs", "visual", "concept")
CAP = os.path.join(ROOT, "docs", "visual", "captures")
FONT = "C:/Windows/Fonts/msyh.ttc"
FONT_B = "C:/Windows/Fonts/msyhbd.ttc"
BG = (30, 32, 28)
PANEL = (38, 39, 33)
CREAM = (232, 226, 208)
MUTED = (158, 156, 138)
GOLD = (214, 174, 104)
COLD = (142, 174, 194)
RED = (196, 104, 82)


def F(size, bold=False):
    return ImageFont.truetype(FONT_B if bold else FONT, size)


def text(d, xy, s, size=20, color=CREAM, bold=False, anchor="la"):
    d.text(xy, s, font=F(size, bold), fill=color, anchor=anchor)


def marker(d, x, y, n, target=None):
    if target is not None:
        d.line([(x, y), target], fill=GOLD + (160,), width=2)
        x, y = target
    r = 18
    d.ellipse([x - r, y - r, x + r, y + r], fill=(26, 25, 20, 232), outline=GOLD + (255,), width=2)
    text(d, (x, y - 1), str(n), size=19, color=CREAM, bold=True, anchor="mm")


def board():
    art = Image.open(os.path.join(OUT, "east_gate_concept_overview.png")).convert("RGB")
    W, H = 1600, 1120
    canvas = Image.new("RGB", (W, H), BG)
    canvas.paste(art, (0, 0))
    d = ImageDraw.Draw(canvas, "RGBA")
    for n, x, y, target in [
        (1, 110, 370, None),
        (2, 940, 370, None),
        (3, 700, 552, None),
        (4, 1470, 370, None),
        (5, 1560, 300, (1560, 360)),
        (6, 1360, 248, None),
        (7, 1080, 300, None),
    ]:
        marker(d, x, y, n, target)
    d.rectangle([0, 742, W, H], fill=PANEL + (255,))
    d.rectangle([0, 742, W, 745], fill=GOLD + (255,))
    text(d, (48, 766), "灰杉村东门", size=40, color=CREAM, bold=True)
    text(d, (318, 782), "黄昏 · 守村战 · 龙火警戒", size=21, color=GOLD)
    text(d, (48, 824), "保留原城门碰撞 / 波次 / 触发坐标", size=16, color=MUTED)
    text(d, (48, 850), "中段战场保持空地，敌人出生点不摆道具。", size=16, color=MUTED)

    items = [
        ("西侧返回门", "灰杉村入口 / 返回提示"),
        ("守村战空场", "敌人出生点保持空地"),
        ("木路障 / 补给车", "放在场边，不挡预警"),
        ("东门主门楼 / 望楼", "木栅栏 + 门扇 + 旗"),
        ("龙火红光 / 城外", "赤色龙焰，仅城门东侧"),
        ("火把 / 灯火", "场边暖光，照亮门楼"),
        ("敌人出生点", "两波位置保持空地 / 清场后门扇打开"),
    ]
    for i, (title, note) in enumerate(items):
        col = 0 if i < 4 else 1
        row = i if i < 4 else i - 4
        x = 620 + col * 480
        y = 766 + row * 54
        text(d, (x, y), f"{i + 1:02d}", size=17, color=GOLD, bold=True)
        text(d, (x + 34, y - 1), title, size=17, color=CREAM)
        text(d, (x + 34, y + 20), note, size=12, color=MUTED)

    text(d, (48, 942), "色板", size=13, color=GOLD)
    palette = [
        ("暮草", "5E6B4C"), ("土路", "8E7458"), ("木构", "4A3426"),
        ("石", "666C72"), ("冷影", "384A5C"), ("火把", "F0B25C"),
        ("龙火", "C24A32"), ("烟", "9A958C"),
    ]
    for i, (name, hexv) in enumerate(palette):
        x = 48 + i * 88
        d.rectangle([x, 962, x + 20, 982], fill=tuple(int(hexv[j:j + 2], 16) for j in (0, 2, 4)) + (255,), outline=(18, 17, 14, 255))
        text(d, (x, 986), name, size=11, color=MUTED)
        text(d, (x + 24, 966), "#" + hexv, size=8, color=MUTED)

    text(d, (48, 1032), "光照 / 粒子", size=13, color=GOLD)
    text(d, (48, 1054), "2 城门火把 + 2 场边火把 + 1 返回灯笼 + 1 火盆 = 6 个点光；龙火用自发光/雾，不额外加点光。", size=12, color=MUTED)
    text(d, (48, 1078), "火焰烟/火星/尘土 ≤160 粒子；战场中心保持空地，红橙预警不与环境抢色。", size=12, color=MUTED)
    text(d, (1150, 1032), "实现原则", size=13, color=GOLD)
    text(d, (1150, 1054), "只替换视觉层；保留 StaticBody2D、城门碰撞、波次、触发 x340、返回/离场坐标。", size=12, color=MUTED)
    text(d, (1150, 1078), "概念图：tools/visual/build_east_gate_concept.py · 2026-12-05", size=9, color=(118, 117, 102))
    canvas.save(os.path.join(OUT, "east_gate_concept_board.png"))
    print("east gate board saved")


def compare():
    pairs = [
        ("东门中段", os.path.join(CAP, "east_gate_center_before.png"), os.path.join(OUT, "east_gate_concept_arena.png")),
        ("东门门楼", os.path.join(CAP, "east_gate_gate_before.png"), os.path.join(OUT, "east_gate_concept_gate.png")),
    ]
    W, H = 900, 506
    fit = lambda im: im.resize((W, H), Image.LANCZOS)
    canvas = Image.new("RGB", (1920, 1270), BG)
    d = ImageDraw.Draw(canvas, "RGBA")
    text(d, (40, 22), "灰杉村东门 · 实机现状与概念", size=36, color=CREAM, bold=True)
    text(d, (1170, 38), "480×270 相机 · 4× 输出 · 城门 / 波次 / 触发保留", size=17, color=MUTED)
    text(d, (40, 82), "现状 / BEFORE", size=19, color=RED, bold=True)
    text(d, (980, 82), "概念 / AFTER", size=19, color=COLD, bold=True)
    for row, (label, bp, ap) in enumerate(pairs):
        y = 116 + row * 540
        canvas.paste(fit(Image.open(bp).convert("RGB")), (40, y))
        canvas.paste(fit(Image.open(ap).convert("RGB")), (980, y))
        d.rectangle([40, y, 40 + W, y + H], outline=(70, 66, 54), width=2)
        d.rectangle([980, y, 980 + W, y + H], outline=GOLD, width=2)
        d.rectangle([40, y, 190, y + 24], fill=(25, 24, 19, 210))
        text(d, (48, y + 3), label, size=14, color=CREAM)
    text(d, (40, 1188), "现状：亮绿草地 + 橙色土路、木门占位、重复树；概念：黄昏城门、望楼、路障、火把、龙火红光与清晰名牌。", size=16, color=MUTED)
    text(d, (40, 1218), "战场中心不摆道具；东门碰撞、两波翼蜥、x340 触发、x755 离场都保持不动。", size=16, color=CREAM)
    canvas.save(os.path.join(CAP, "east_gate_concept_compare.png"))
    print("east gate concept compare saved")


def final_compare():
    pairs = [
        ("东门中段", os.path.join(CAP, "east_gate_center_before.png"), os.path.join(CAP, "east_gate_center_after.png")),
        ("东门门楼", os.path.join(CAP, "east_gate_gate_before.png"), os.path.join(CAP, "east_gate_gate_after.png")),
    ]
    W, H = 900, 506
    fit = lambda im: im.resize((W, H), Image.LANCZOS)
    canvas = Image.new("RGB", (1920, 1270), BG)
    d = ImageDraw.Draw(canvas, "RGBA")
    text(d, (40, 22), "灰杉村东门 · 实机现状与重制后", size=36, color=CREAM, bold=True)
    text(d, (1160, 38), "480×270 相机 · 4× 输出 · 城门 / 波次 / 触发保留", size=17, color=MUTED)
    text(d, (40, 82), "现状 / BEFORE", size=19, color=RED, bold=True)
    text(d, (980, 82), "实机 / AFTER", size=19, color=COLD, bold=True)
    for row, (label, bp, ap) in enumerate(pairs):
        y = 116 + row * 540
        canvas.paste(fit(Image.open(bp).convert("RGB")), (40, y))
        canvas.paste(fit(Image.open(ap).convert("RGB")), (980, y))
        d.rectangle([40, y, 40 + W, y + H], outline=(70, 66, 54), width=2)
        d.rectangle([980, y, 980 + W, y + H], outline=GOLD, width=2)
        d.rectangle([40, y, 190, y + 24], fill=(25, 24, 19, 210))
        text(d, (48, y + 3), label, size=14, color=CREAM)
    text(d, (40, 1188), "现状：亮绿草地 + 橙色土路、木门占位、重复树；重制后：黄昏龙火、门楼/望楼、路障/拒马/盾架、火把与清晰名牌。", size=16, color=MUTED)
    text(d, (40, 1218), "战场中心保持空地；东门碰撞、两波翼蜥、x340 触发、x755 离场均未改。", size=16, color=CREAM)
    canvas.save(os.path.join(CAP, "east_gate_before_after.png"))
    print("east gate final compare saved")


def after_sheet():
    items = [
        ("西侧返回门", "east_gate_west_after.png"),
        ("守村战空场", "east_gate_center_after.png"),
        ("东门门楼", "east_gate_gate_after.png"),
        ("清场后开门", "east_gate_open_after.png"),
    ]
    W, H = 900, 506
    canvas = Image.new("RGB", (1920, 1170), BG)
    d = ImageDraw.Draw(canvas, "RGBA")
    text(d, (40, 20), "灰杉村东门 · 实机验收", size=36, color=CREAM, bold=True)
    text(d, (1160, 36), "黄昏 + 龙火 · 480×270 · 4×", size=17, color=MUTED)
    for i, (label, name) in enumerate(items):
        x = 40 + (i % 2) * 940
        y = 92 + (i // 2) * 520
        im = Image.open(os.path.join(CAP, name)).convert("RGB").resize((W, H), Image.LANCZOS)
        canvas.paste(im, (x, y))
        d.rectangle([x, y, x + W, y + H], outline=GOLD, width=2)
        d.rectangle([x, y, x + 250, y + 26], fill=(25, 24, 19, 215))
        text(d, (x + 8, y + 4), label, size=15, color=CREAM)
    text(d, (40, 1132), "门楼/望楼、路障/拒马/盾架、火把与龙火红光；中心战场保持空地，未新增静态碰撞。", size=16, color=MUTED)
    canvas.save(os.path.join(CAP, "east_gate_after_sheet.png"))
    print("east gate after sheet saved")


if __name__ == "__main__":
    board()
    compare()
    final_compare()
    after_sheet()
