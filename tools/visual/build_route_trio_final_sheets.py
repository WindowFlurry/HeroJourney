"""Final before/after and acceptance sheets for 120/130/140."""

from __future__ import annotations
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CAP = os.path.join(ROOT, "docs", "visual", "captures")
FONT = "C:/Windows/Fonts/msyh.ttc"
FONT_B = "C:/Windows/Fonts/msyhbd.ttc"
BG = (30, 32, 28)
CREAM = (232, 226, 208)
MUTED = (158, 156, 138)
GOLD = (214, 174, 104)
COLD = (142, 174, 194)
RED = (196, 104, 82)


def F(size, bold=False):
    return ImageFont.truetype(FONT_B if bold else FONT, size)


def text(d, xy, s, size=18, color=CREAM, bold=False, anchor="la"):
    d.text(xy, s, font=F(size, bold), fill=color, anchor=anchor)


def compare(out, title, pairs, note):
    W, H = 900, 506
    fit = lambda im: im.resize((W, H), Image.LANCZOS)
    canvas = Image.new("RGB", (1920, 1270), BG)
    d = ImageDraw.Draw(canvas, "RGBA")
    text(d, (40, 22), title, 36, CREAM, True)
    text(d, (1170, 38), "480×270 相机 · 4× 输出 · 出口/碰撞保留", 17, MUTED)
    text(d, (40, 82), "现状 / BEFORE", 19, RED, True)
    text(d, (980, 82), "实机 / AFTER", 19, COLD, True)
    for row, (label, bp, ap) in enumerate(pairs):
        y = 116 + row * 540
        canvas.paste(fit(Image.open(os.path.join(CAP, bp)).convert("RGB")), (40, y))
        canvas.paste(fit(Image.open(os.path.join(CAP, ap)).convert("RGB")), (980, y))
        d.rectangle([40, y, 940, y + H], outline=(70, 66, 54), width=2)
        d.rectangle([980, y, 1880, y + H], outline=GOLD, width=2)
        d.rectangle([40, y, 190, y + 24], fill=(25, 24, 19, 210))
        text(d, (48, y + 3), label, 14)
    text(d, (40, 1188), note, 16, MUTED)
    text(d, (40, 1218), "只改视觉层；出口/出生点保留，120 只加河道碰撞，140 只加熔岩碰撞。", 16, CREAM)
    canvas.save(os.path.join(CAP, out))
    print("compare", out)


def sheet(out, title, items):
    W, H = 600, 338
    canvas = Image.new("RGB", (1920, 520), BG)
    d = ImageDraw.Draw(canvas, "RGBA")
    text(d, (40, 20), title, 34, CREAM, True)
    text(d, (1450, 32), "480×270 · 4× · 实机", 16, MUTED)
    for i, (label, name) in enumerate(items):
        x = 40 + i * 620
        y = 92
        canvas.paste(Image.open(os.path.join(CAP, name)).convert("RGB").resize((W, H), Image.LANCZOS), (x, y))
        d.rectangle([x, y, x + W, y + H], outline=GOLD, width=2)
        d.rectangle([x, y, x + 180, y + 24], fill=(25, 24, 19, 215))
        text(d, (x + 8, y + 3), label, 14)
    text(d, (40, 456), "道路视觉独立；出口/碰撞/任务/存档逻辑未改。", 15, MUTED)
    canvas.save(os.path.join(CAP, out))
    print("sheet", out)


if __name__ == "__main__":
    compare("120_before_after.png", "120 · 白桦径 · 实机现状与重制后", [
        ("白鹿镇入口", "120_south_before.png", "120_north_after.png"),
        ("白桦林地入口", "120_bridge_before.png", "120_south_after.png"),
    ], "现状：纯绿草地、断桥、亮青水；重制后：冷白桦林、S 形路、河桥、白桦祠。")
    compare("130_before_after.png", "130 · 失誓朝圣路 · 实机现状与重制后", [
        ("白鹿镇入口", "130_west_before.png", "130_south_after.png"),
        ("中段墓道", "130_mid_before.png", "130_mid_after.png"),
    ], "现状：纯绿、土路、墓碑贴图；重制后：冷灰墓道、失誓碑、钟楼、完整修道院废墟入口。")
    compare("140_before_after.png", "140 · 赤烬驿道 · 实机现状与重制后", [
        ("白鹿镇入口", "140_north_before.png", "140_west_after.png"),
        ("中段驿道", "140_mid_before.png", "140_mid_after.png"),
    ], "现状：绿草地、土路、山石贴图；重制后：灰烬坡、玄武岩、驿棚、熔岩裂隙与海岸红光。")
    sheet("120_after_sheet.png", "120 · 白桦径 · 实机验收", [
        ("白鹿镇入口", "120_north_after.png"), ("河桥", "120_bridge_after.png"), ("白桦林地入口", "120_south_after.png"),
    ])
    sheet("130_after_sheet.png", "130 · 失誓朝圣路 · 实机验收", [
        ("白鹿镇入口", "130_south_after.png"), ("中段墓道", "130_mid_after.png"), ("修道院入口", "130_north_after.png"),
    ])
    sheet("140_after_sheet.png", "140 · 赤烬驿道 · 实机验收", [
        ("白鹿镇入口", "140_west_after.png"), ("中段驿道", "140_mid_after.png"), ("赤烬海岸入口", "140_east_after.png"),
    ])
