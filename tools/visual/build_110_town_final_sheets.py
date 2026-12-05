"""Compose final before/after and acceptance sheets for 110 and White Deer."""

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
    text(d, (40, 22), title, size=36, color=CREAM, bold=True)
    text(d, (1170, 38), "480×270 相机 · 4× 输出 · 出口/碰撞保留", size=17, color=MUTED)
    text(d, (40, 82), "现状 / BEFORE", size=19, color=RED, bold=True)
    text(d, (980, 82), "实机 / AFTER", size=19, color=COLD, bold=True)
    for row, (label, bp, ap) in enumerate(pairs):
        y = 116 + row * 540
        canvas.paste(fit(Image.open(os.path.join(CAP, bp)).convert("RGB")), (40, y))
        canvas.paste(fit(Image.open(os.path.join(CAP, ap)).convert("RGB")), (980, y))
        d.rectangle([40, y, 40 + W, y + H], outline=(70, 66, 54), width=2)
        d.rectangle([980, y, 980 + W, y + H], outline=GOLD, width=2)
        d.rectangle([40, y, 190, y + 24], fill=(25, 24, 19, 210))
        text(d, (48, y + 3), label, size=14, color=CREAM)
    text(d, (40, 1188), note, size=16, color=MUTED)
    text(d, (40, 1218), "只换视觉层；没有新增静态碰撞，通关/任务/存档未改。", size=16, color=CREAM)
    canvas.save(os.path.join(CAP, out))
    print("compare", out)


def sheet(out, title, items):
    W, H = 900, 506
    canvas = Image.new("RGB", (1920, 1170), BG)
    d = ImageDraw.Draw(canvas, "RGBA")
    text(d, (40, 20), title, size=36, color=CREAM, bold=True)
    text(d, (1160, 36), "480×270 · 4× · 实机", size=17, color=MUTED)
    for i, (label, name) in enumerate(items):
        x = 40 + (i % 2) * 940
        y = 92 + (i // 2) * 520
        im = Image.open(os.path.join(CAP, name)).convert("RGB").resize((W, H), Image.LANCZOS)
        canvas.paste(im, (x, y))
        d.rectangle([x, y, x + W, y + H], outline=GOLD, width=2)
        d.rectangle([x, y, x + 250, y + 26], fill=(25, 24, 19, 215))
        text(d, (x + 8, y + 4), label, size=15, color=CREAM)
    text(d, (40, 1132), "视觉层独立；原出口、碰撞、米拉/码头交互和存档不变。", size=16, color=MUTED)
    canvas.save(os.path.join(CAP, out))
    print("sheet", out)


if __name__ == "__main__":
    compare("110_before_after.png", "110 · 灰鹿古道 · 实机现状与重制后", [
        ("西侧村口", "110_west_before.png", "110_west_after.png"),
        ("河桥", "110_bridge_before.png", "110_bridge_after.png"),
    ], "现状：纯色草地/土路、亮青河、断桥、重复树；重制后：灰鹿石、石桥、歇脚处、白鹿镇门、雾/水汽。")
    compare("white_deer_before_after.png", "白鹿镇 · 实机现状与重制后", [
        ("西侧镇门 / 商店", "town_west_before.png", "town_west_after.png"),
        ("中央广场", "town_plaza_before.png", "town_plaza_after.png"),
    ], "现状：砖块房、亮绿地、8px 路牌、营火；重制后：灰泥/石板/深木、白鹿泉、公会、四向路牌与码头水湾。")
    sheet("110_after_sheet.png", "110 · 灰鹿古道 · 实机验收", [
        ("西侧村口", "110_west_after.png"),
        ("灰鹿石 / 河桥", "110_bridge_after.png"),
        ("灰鹿石特写", "110_deer_after.png"),
        ("白鹿镇门", "110_east_after.png"),
    ])
    sheet("white_deer_after_sheet.png", "白鹿镇 · 实机验收", [
        ("西侧镇门", "town_west_after.png"),
        ("中央广场 / 白鹿泉", "town_plaza_after.png"),
        ("冒险者公会 / 米拉", "town_guild_after.png"),
        ("白鹿镇码头", "town_dock_after.png"),
    ])
