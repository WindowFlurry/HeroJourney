#!/usr/bin/env python3
"""Sacred Valley profession-stone interaction — concept sheet.

Uses the real in-game Sacred Valley screenshot (stone models, player, pool)
and the real profession-select UI screenshot as bases. Effects are drawn at
480x270 and the sheet is assembled on the Desktop.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).resolve().parent
BASE_SRC = ROOT / "docs/visual/captures/valley_three_stone.png"
UI_SRC = ROOT / "docs/visual/captures/profession_select_ui.png"
W, H = 480, 270

# class accents, matching sacred_valley_visuals.gd / prologue_hud.gd
WARRIOR = (230, 163, 87)
RANGER = (125, 199, 133)
MAGE = (117, 176, 230)
GOLD = (255, 210, 120)
LIGHT = (255, 241, 194)
WHITE = (255, 250, 225)
INK = (20, 24, 28)
PANEL = (18, 16, 14)
TEXT = (232, 220, 196)
MUTED = (157, 143, 120)


def rgba(c, a):
    return (c[0], c[1], c[2], a)


def base_image() -> Image.Image:
    im = Image.open(BASE_SRC).convert("RGB")
    im = im.resize((W, H), Image.NEAREST)
    return im.convert("RGBA")


def ellipse_points(cx, cy, rx, ry, steps=64):
    return [(cx + math.cos(math.tau * i / steps) * rx,
             cy + math.sin(math.tau * i / steps) * ry) for i in range(steps + 1)]


def draw_ellipse(d, cx, cy, rx, ry, color, width=1):
    d.line(ellipse_points(cx, cy, rx, ry), fill=color, width=width, joint="curve")


def glow(d, cx, cy, bands):
    for r, color in bands:
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=color)


def ember_field(d, rng, cx, cy, count, spread_x, spread_y, colors):
    for _ in range(count):
        x = cx + rng.randint(-spread_x, spread_x)
        y = cy + rng.randint(-spread_y, spread_y)
        c = rng.choice(colors)
        s = 1 if rng.random() < 0.8 else 2
        d.rectangle((x, y, x + s - 1, y + s - 1), fill=c)


def draw_sword(d, x, y, color=LIGHT, edge=GOLD):
    # 12px vertical sword, tip up
    d.rectangle((x, y - 8, x, y + 5), fill=color)
    d.rectangle((x - 5, y + 1, x + 5, y + 2), fill=edge)
    d.rectangle((x - 1, y + 6, x + 1, y + 9), fill=edge)
    d.rectangle((x, y - 9, x, y - 9), fill=WHITE)


def draw_bow(d, x, y, color=LIGHT, edge=GOLD):
    d.arc((x - 6, y - 9, x + 6, y + 9), 290, 70, fill=color, width=1)
    d.line((x + 4, y - 8, x + 4, y + 8), fill=edge)


def draw_staff(d, x, y, color=LIGHT, edge=GOLD):
    d.line((x, y - 8, x, y + 8), fill=color)
    d.ellipse((x - 3, y - 11, x + 3, y - 5), outline=color)
    d.rectangle((x - 1, y - 9, x + 1, y - 7), fill=WHITE)


def prompt_bar(d, cx, cy, text_color=TEXT):
    # keycap F + hint bar
    d.rectangle((cx - 46, cy, cx - 30, cy + 18), fill=INK)
    d.rectangle((cx - 45, cy + 1, cx - 31, cy + 17), fill=PANEL)
    d.line((cx - 41, cy + 5, cx - 35, cy + 5), fill=text_color)
    d.line((cx - 41, cy + 5, cx - 41, cy + 14), fill=text_color)
    d.line((cx - 41, cy + 9, cx - 36, cy + 9), fill=text_color)
    d.rectangle((cx - 24, cy + 5, cx + 78, cy + 15), fill=INK)
    d.rectangle((cx - 23, cy + 6, cx + 77, cy + 14), fill=PANEL)
    d.line((cx - 18, cy + 10, cx + 68, cy + 10), fill=(80, 90, 96), width=1)


def notice_bar(d, cx, cy, width=250):
    d.rectangle((cx - width // 2, cy, cx + width // 2, cy + 24), fill=INK)
    d.rectangle((cx - width // 2 + 2, cy + 2, cx + width // 2 - 2, cy + 22), fill=PANEL)
    d.line((cx - width // 2 + 4, cy + 4, cx + width // 2 - 4, cy + 4), fill=GOLD)
    d.line((cx - width // 2 + 8, cy + 11, cx + width // 2 - 8, cy + 11), fill=(92, 82, 64))
    d.line((cx - width // 2 + 8, cy + 16, cx + width // 2 - 40, cy + 16), fill=(92, 82, 64))


def player_aura(d, cx, cy, color, alpha=200, radius=14):
    d.ellipse((cx - radius, cy - radius, cx + radius, cy + radius), outline=rgba(color, alpha), width=1)
    d.ellipse((cx - radius + 3, cy - radius + 3, cx + radius - 3, cy + radius - 3),
              outline=rgba(LIGHT, alpha), width=1)


def frame_approach(base: Image.Image) -> Image.Image:
    im = base.copy()
    ov = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    # idle class pulse at the warrior stone
    glow(d, 225, 82, [(34, rgba(WARRIOR, 14)), (22, rgba(WARRIOR, 22)), (12, rgba(GOLD, 30))])
    prompt_bar(d, 236, 238)
    return Image.alpha_composite(im, ov)


def frame_touch(base: Image.Image) -> Image.Image:
    im = base.copy()
    ov = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    # class-colored bloom around the rune and beam
    glow(d, 225, 74, [(46, rgba(WARRIOR, 20)), (34, rgba(WARRIOR, 30)),
                      (23, rgba(GOLD, 44)), (13, rgba(LIGHT, 62))])
    d.rectangle((218, 0, 232, 86), fill=rgba(WARRIOR, 16))
    # ground ring
    for k in range(4):
        draw_ellipse(d, 230, 136, 58 - k * 2, 18 - k, rgba(GOLD if k % 2 == 0 else WARRIOR, 120), 1)
    for i in range(12):
        a = math.tau * i / 12.0
        x = 230 + math.cos(a) * 56
        y = 136 + math.sin(a) * 17
        d.rectangle((x, y, x, y + 3), fill=rgba(LIGHT, 160))
    # class sigil above the stone
    draw_sword(d, 225, 44)
    d.ellipse((210, 30, 240, 58), outline=rgba(GOLD, 110))
    # thread from rune to player chest
    p0 = (225, 74)
    p1 = (234, 96)
    p2 = (239, 126)
    prev = None
    for i in range(41):
        t = i / 40.0
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t ** 2 * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t ** 2 * p2[1]
        if prev:
            d.line((prev[0], prev[1], x, y), fill=rgba(GOLD, 220))
        if i % 7 == 0:
            d.rectangle((x, y, x, y), fill=LIGHT)
        prev = (x, y)
    player_aura(d, 240, 132, WARRIOR)
    # embers
    rng = random.Random(11)
    ember_field(d, rng, 225, 78, 32, 26, 44, [rgba(WARRIOR, 220), rgba(GOLD, 220), rgba(LIGHT, 240)])
    return Image.alpha_composite(im, ov)


def frame_bond(base: Image.Image) -> Image.Image:
    im = base.copy()
    ov = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    # other two stones dim
    d.rectangle((392, 0, W, H), fill=(10, 12, 14, 86))
    # winner stone bloom
    glow(d, 225, 74, [(40, rgba(WARRIOR, 18)), (28, rgba(WARRIOR, 28)),
                      (18, rgba(GOLD, 40)), (10, rgba(LIGHT, 54))])
    draw_ellipse(d, 230, 136, 52, 15, rgba(GOLD, 100), 1)
    # emblem travelling into the player
    draw_sword(d, 234, 108, LIGHT, GOLD)
    d.ellipse((220, 92, 248, 120), outline=rgba(LIGHT, 120))
    # player aura + weapon
    player_aura(d, 240, 132, WARRIOR, 230, 17)
    draw_sword(d, 254, 136, LIGHT, WARRIOR)
    # class rune above player
    d.ellipse((231, 92, 249, 110), outline=rgba(GOLD, 220))
    d.line((240, 94, 240, 108), fill=rgba(LIGHT, 230))
    d.line((233, 101, 247, 101), fill=rgba(LIGHT, 230))
    d.rectangle((239, 100, 241, 102), fill=WHITE)
    rng = random.Random(22)
    ember_field(d, rng, 236, 122, 24, 18, 32, [rgba(WARRIOR, 210), rgba(GOLD, 220), rgba(LIGHT, 240)])
    notice_bar(d, 240, 12)
    return Image.alpha_composite(im, ov)


def ui_panel() -> Image.Image:
    im = Image.open(UI_SRC).convert("RGB")
    return im.resize((W * 2, H * 2), Image.LANCZOS).convert("RGB")


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    path = "C:/Windows/Fonts/msyhbd.ttc" if bold else "C:/Windows/Fonts/msyh.ttc"
    try:
        return ImageFont.truetype(path, size)
    except Exception:
        return ImageFont.load_default()


def build_sheet(panels: list[Image.Image], captions: list[tuple[str, str]]) -> Image.Image:
    cap_h = 86
    head_h = 86
    panel_w, panel_h = W * 2, H * 2
    sheet_w = panel_w * 2
    sheet_h = head_h + (panel_h + cap_h) * 2 + 40
    bg = Image.new("RGB", (sheet_w, sheet_h), (23, 21, 18))
    d = ImageDraw.Draw(bg)
    d.text((30, 16), "神谕山谷 · 职业石碑交互动画概念", font=font(34, True), fill=(240, 201, 135))
    d.text((30, 56), "480×270 基准 / 2× 展示 · 真实石碑与真实选职业界面 · 职业色：战士金 / 游侠绿 / 法师蓝",
           font=font(16), fill=MUTED)
    d.line((30, 80, sheet_w - 30, 80), fill=(58, 50, 40), width=2)
    for i, panel in enumerate(panels):
        col, row = i % 2, i // 2
        x = col * panel_w
        y = head_h + row * (panel_h + cap_h)
        bg.paste(panel.convert("RGB"), (x, y))
        d = ImageDraw.Draw(bg)
        d.rectangle((x, y + panel_h, x + panel_w, y + panel_h + cap_h), fill=(23, 21, 18))
        d.line((x, y + panel_h, x + panel_w, y + panel_h), fill=(58, 50, 40), width=2)
        title, desc = captions[i]
        d.text((x + 22, y + panel_h + 12), title, font=font(23, True), fill=(240, 201, 135))
        d.text((x + 22, y + panel_h + 44), desc, font=font(17), fill=MUTED)
    # palette strip: class accents + valley colors
    py = sheet_h - 32
    d.text((30, py - 2), "职业色", font=font(14), fill=MUTED)
    swatches = [("战士", WARRIOR), ("游侠", RANGER), ("法师", MAGE),
                ("誓金", GOLD), ("石碑", (90, 100, 110)), ("夜色", (25, 34, 44))]
    x = 104
    for label, c in swatches:
        d.rectangle((x, py, x + 18, py + 18), fill=c, outline=(58, 50, 40))
        d.text((x + 23, py + 2), label, font=font(13), fill=MUTED)
        x += 84
    return bg


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    base = base_image()
    base.save(OUT / "valley_base_1x.png")
    panels = []
    for i, fn in enumerate([frame_approach, frame_touch], 1):
        p = fn(base)
        p.save(OUT / f"0{i}_phase.png")
        p.resize((W * 2, H * 2), Image.NEAREST).save(OUT / f"0{i}_phase_2x.png")
        panels.append(p.resize((W * 2, H * 2), Image.NEAREST).convert("RGB"))
    ui = ui_panel()
    ui.save(OUT / "03_select_ui_2x.png")
    panels.append(ui)
    p = frame_bond(base)
    p.save(OUT / "04_bond.png")
    p.resize((W * 2, H * 2), Image.NEAREST).save(OUT / "04_bond_2x.png")
    panels.append(p.resize((W * 2, H * 2), Image.NEAREST).convert("RGB"))

    captions = [
        ("① 靠近 · 交互", "三座职业石碑按职业色缓慢脉冲；玩家靠近时显示 [F] 触摸提示。"),
        ("② 触碰 · 共鸣 0.0–0.7s", "石碑符文点亮、光柱增强、地面圆环展开，职业光丝连到玩家。"),
        ("③ 三选一 · 现有界面", "现有职业卡牌界面；石碑保持职业色共鸣，被触摸的那座最亮。"),
        ("④ 入体 · 选卡后 0.0–0.8s", "职业纹章飞入玩家，职业色光环/武器出现；另外两座石碑变暗。"),
    ]
    sheet = build_sheet(panels, captions)
    sheet.save(OUT / "profession_stone_concept_sheet.png")
    desktop = Path.home() / "Desktop" / "神谕山谷职业石碑动画概念.png"
    sheet.save(desktop)
    print("sheet ->", desktop, sheet.size)


if __name__ == "__main__":
    main()
