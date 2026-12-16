#!/usr/bin/env python3
"""Red Ash Coast / Ska arena redesign concept board.

Uses the real arena dimensions and prop assets from coast.gd. The result is a
design sheet on the Desktop: current state, proposed layout, phase-2 tide.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).resolve().parent
CURRENT = ROOT / "docs/visual/captures/coast_east_check.png"
COAST = ROOT / "graphics/coast"

# arena/world metrics from scenes/coast/coast.gd
ARENA = (1760, 400, 540, 600)
SAFE = (1850, 500, 350, 400)
BOSS = (2040, 720)
GATE = (1720, 650, 40, 100)

DARK = (24, 18, 14)
ASH_D = (46, 34, 27)
ASH = (68, 51, 40)
ASH_L = (91, 71, 56)
TIDE_D = (66, 22, 17)
TIDE = (121, 40, 27)
TIDE_L = (190, 73, 40)
BONE = (214, 196, 157)
BONE_D = (136, 118, 88)
GOLD = (242, 178, 92)
LIGHT = (255, 235, 190)
RED = (228, 84, 42)
UI_BG = (22, 19, 16)
MUTED = (157, 143, 120)


def font(size, bold=False):
    path = "C:/Windows/Fonts/msyhbd.ttc" if bold else "C:/Windows/Fonts/msyh.ttc"
    try:
        return ImageFont.truetype(path, size)
    except Exception:
        return ImageFont.load_default()


def prop(canvas, name, world, ds, scale=1.0, center=True):
    im = Image.open(COAST / name).convert("RGBA")
    if scale != 1.0:
        im = im.resize((max(1, int(im.width * scale)), max(1, int(im.height * scale))), Image.NEAREST)
    x = int((world[0] - ARENA[0]) * ds)
    y = int((world[1] - ARENA[1]) * ds)
    if center:
        x -= im.width // 2
        y -= im.height // 2
    canvas.alpha_composite(im, (x, y))


def label_box(d, xy, text, color=BONE, size=14, pad=5, fill=(20, 16, 13, 220)):
    f = font(size)
    box = d.textbbox((0, 0), text, font=f)
    w, h = box[2] - box[0], box[3] - box[1]
    x, y = xy
    d.rectangle((x, y, x + w + pad * 2, y + h + pad * 2), fill=fill)
    d.text((x + pad, y + pad - 1), text, font=f, fill=color)
    return x + w + pad * 2, y + h + pad * 2


def marker(d, xy, n, color=GOLD, r=13):
    x, y = xy
    d.ellipse((x - r, y - r, x + r, y + r), fill=(18, 14, 11, 235), outline=color, width=2)
    f = font(14, True)
    box = d.textbbox((0, 0), str(n), font=f)
    d.text((x - (box[2] - box[0]) / 2, y - (box[3] - box[1]) / 2 - 1), str(n), font=f, fill=color)


def draw_arena(ds, phase2):
    w, h = int(ARENA[2] * ds), int(ARENA[3] * ds)
    im = Image.new("RGBA", (w, h), DARK + (255,))
    d = ImageDraw.Draw(im, "RGBA")

    # outer arena floor
    d.rectangle((0, 0, w, h), fill=ASH_D + (255,))
    # dither texture
    rng = random.Random(17)
    for _ in range(int(w * h / 90)):
        x, y = rng.randrange(w), rng.randrange(h)
        d.point((x, y), fill=(ASH if rng.random() < 0.5 else ASH_L) + (90,))

    sx = int((SAFE[0] - ARENA[0]) * ds)
    sy = int((SAFE[1] - ARENA[1]) * ds)
    sw, sh = int(SAFE[2] * ds), int(SAFE[3] * ds)
    # tide bands (phase 2) or darker outer rim
    if phase2:
        d.rectangle((0, 0, sx, h), fill=TIDE_D + (245,))
        d.rectangle((sx + sw, 0, w, h), fill=TIDE_D + (245,))
        d.rectangle((sx, 0, sx + sw, sy), fill=TIDE_D + (245,))
        d.rectangle((sx, sy + sh, sx + sw, h), fill=TIDE_D + (245,))
        for i in range(4):
            d.rectangle((sx + 2, sy - 2 + i, sx + sw - 2, sy + i), fill=TIDE_L + (70,))
            d.rectangle((sx + 2, sy + sh - i, sx + sw - 2, sy + sh + 2 - i), fill=TIDE_L + (60,))
    # safe floor (brighter than the outer ash rim)
    d.rectangle((sx, sy, sx + sw, sy + sh), fill=ASH_L + (255,))
    for _ in range(int(sw * sh / 55)):
        x, y = rng.randrange(sx, sx + sw), rng.randrange(sy, sy + sh)
        d.point((x, y), fill=(ASH if rng.random() < 0.55 else (120, 94, 72)) + (100,))
    # warm pools at the proposed safe-corner braziers
    for pos in [(1880, 540), (2200, 540), (1880, 860), (2200, 860)]:
        x = (pos[0] - ARENA[0]) * ds
        y = (pos[1] - ARENA[1]) * ds
        r = 42 * ds
        d.ellipse((x - r, y - r, x + r, y + r), fill=GOLD + (16,))
        d.ellipse((x - r * 0.55, y - r * 0.55, x + r * 0.55, y + r * 0.55), fill=GOLD + (18,))
    # salt / bone boundary
    d.rectangle((sx, sy, sx + sw, sy + sh), outline=BONE_D + (210,), width=max(1, int(ds * 2)))
    d.rectangle((sx + 3, sy + 3, sx + sw - 3, sy + sh - 3), outline=(BONE[0], BONE[1], BONE[2], 70), width=1)
    if phase2:
        d.rectangle((sx, sy, sx + sw, sy + sh), outline=TIDE_L + (235,), width=max(1, int(ds * 3)))

    # entry threshold / causeway at west gate
    gy = int((GATE[1] - ARENA[1]) * ds)
    gh = int(GATE[3] * ds)
    d.rectangle((-int(18 * ds), gy, sx, gy + gh), fill=ASH_D + (255,))
    d.line((sx, gy, sx, gy + gh), fill=GOLD + (180,), width=max(1, int(ds * 2)))
    d.line((sx - int(14 * ds), gy + gh // 2, sx, gy + gh // 2), fill=BONE + (120,), width=1)

    # existing landmarks
    prop(im, "dragon_skull.png", (2040, 660), ds, 1.0)
    prop(im, "ribcage.png", (2040, 900), ds, 1.0)
    prop(im, "altar.png", (2040, 540), ds, 1.5)
    prop(im, "tide_gate.png", (1740, 750), ds, 1.2)
    for pos in [(1880, 540), (2200, 540), (1880, 860), (2200, 860)]:
        prop(im, "brazier.png", pos, ds, 1.0)
    for pos in [(1860, 520), (2220, 520), (1860, 900), (2220, 900)]:
        prop(im, "dragonbone.png", pos, ds, 1.0)
    # north stele behind the altar (revealed after the fight)
    sxr = (2040 - ARENA[0]) * ds
    syr = (470 - ARENA[1]) * ds
    d.rectangle((sxr - 7 * ds, syr - 18 * ds, sxr + 7 * ds, syr), fill=BONE_D + (255,))
    d.rectangle((sxr - 4 * ds, syr - 16 * ds, sxr + 4 * ds, syr - 10 * ds), fill=(52, 42, 34, 255))
    d.ellipse((sxr - 3 * ds, syr - 15 * ds, sxr + 3 * ds, syr - 11 * ds), fill=GOLD + (255,))

    # proposed cover ribs (drawn as arches, not pasted full ribcage)
    for cx, cy, flip in [(1880, 700, False), (2200, 760, True)]:
        x = (cx - ARENA[0]) * ds
        y = (cy - ARENA[1]) * ds
        r = 24 * ds
        d.arc((x - r, y - r, x + r, y + r), 200 if flip else 340, 20 if flip else 160,
              fill=BONE + (225,), width=max(2, int(ds * 2)))
        d.line((x - r * 0.7, y + r * 0.35, x - r * 0.7, y + r * 0.9), fill=BONE_D + (220,), width=max(1, int(ds * 2)))
        d.line((x + r * 0.7, y + r * 0.35, x + r * 0.7, y + r * 0.9), fill=BONE_D + (220,), width=max(1, int(ds * 2)))

    # proposed lava vents at safe edges
    for pos in [(1950, 560), (2130, 840)]:
        prop(im, "lava_vent.png", pos, ds, 1.0)

    # tide pylons at safe corners
    for cx, cy in [(SAFE[0], SAFE[1]), (SAFE[0] + SAFE[2], SAFE[1]),
                   (SAFE[0], SAFE[1] + SAFE[3]), (SAFE[0] + SAFE[2], SAFE[1] + SAFE[3])]:
        x = (cx - ARENA[0]) * ds
        y = (cy - ARENA[1]) * ds
        d.ellipse((x - 5 * ds, y - 5 * ds, x + 5 * ds, y + 5 * ds), fill=BONE_D + (240,))
        d.ellipse((x - 3 * ds, y - 3 * ds, x + 3 * ds, y + 3 * ds), fill=(TIDE_L if phase2 else GOLD) + (255,))

    # boss position
    bx = (BOSS[0] - ARENA[0]) * ds
    by = (BOSS[1] - ARENA[1]) * ds
    d.ellipse((bx - 10 * ds, by - 6 * ds, bx + 10 * ds, by + 6 * ds), outline=RED + (180,), width=1)

    return im


def with_entry(im, ds):
    # keep a strip of the west gate/causeway so the entry is not cut off
    pad = int(20 * ds)
    out = Image.new("RGBA", (im.width + pad, im.height), (0, 0, 0, 0))
    out.alpha_composite(im, (pad, 0))
    d = ImageDraw.Draw(out, "RGBA")
    gy = int((GATE[1] - ARENA[1]) * ds)
    gh = int(GATE[3] * ds)
    d.rectangle((0, gy, pad, gy + gh), fill=ASH_D + (255,))
    d.line((pad, gy, pad, gy + gh), fill=GOLD + (180,), width=max(1, int(ds * 2)))
    d.line((2, gy + gh // 2, pad, gy + gh // 2), fill=BONE + (100,), width=1)
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    ds = 1.6
    main_layout = with_entry(draw_arena(ds, False), ds)
    main_layout.save(OUT / "arena_proposed_phase1.png")

    tide = with_entry(draw_arena(0.7, True), 0.7)
    tide.save(OUT / "arena_proposed_phase2.png")

    # Board
    W, H = 1920, 1300
    board = Image.new("RGB", (W, H), (23, 21, 18))
    d = ImageDraw.Draw(board)
    d.text((30, 16), "赤烬海岸 · 斯卡竞技场优化概念", font=font(34, True), fill=(240, 201, 135))
    d.text((30, 56), "真实竞技场 540×600 / 安全区 350×400 · 480×270 基准 · 龙骨与赤潮资产来自当前游戏",
           font=font(16), fill=MUTED)
    d.line((30, 80, W - 30, 80), fill=(58, 50, 40), width=2)

    # current screenshot
    cur = Image.open(CURRENT).convert("RGB").resize((900, 506), Image.LANCZOS)
    board.paste(cur, (980, 100))
    d.rectangle((980, 100, 1880, 606), outline=(58, 50, 40), width=2)
    for letter, xy in [("A", (1380, 250)), ("B", (1500, 360)), ("C", (1760, 480)), ("D", (1190, 180))]:
        x, y = xy
        d.ellipse((x - 13, y - 13, x + 13, y + 13), fill=(120, 32, 22), outline=(255, 120, 90), width=2)
        f = font(14, True)
        box = d.textbbox((0, 0), letter, font=f)
        d.text((x - (box[2] - box[0]) / 2, y - (box[3] - box[1]) / 2 - 1), letter, font=f, fill=LIGHT)
    d.text((982, 612), "现状：竞技场中央空、地面暗、赤潮边界不明确", font=font(20, True), fill=(240, 160, 120))
    issues = [
        "A 中央没有参照物：Ska 冲锋线横跨整块空场，玩家靠反应而不是读场地。",
        "B 灰烬地面明度太低：Boss、玩家、火盆和赤潮边缘混成一片。",
        "C 赤潮只在受伤时明显：安全区 350×400 的边界没有可读的视觉线。",
        "D 龙骨/骨堆偏中心：装饰抢焦点，也容易挡住冲锋/火焰的视线。",
    ]
    y = 646
    for line in issues:
        d.text((982, y), line, font=font(16), fill=(198, 178, 148))
        y += 26

    # main layout
    board.paste(main_layout, (30, 100))
    d.rectangle((30, 100, 30 + main_layout.width, 100 + main_layout.height), outline=(58, 50, 40), width=2)
    d.text((28, 1075), "优化布局 · Phase 1", font=font(21, True), fill=(240, 201, 135))
    # numbered markers on main layout
    md = ImageDraw.Draw(board, "RGBA")
    pad = int(20 * ds)
    def mark(n, world, color=GOLD):
        x = 30 + pad + int((world[0] - ARENA[0]) * ds)
        y = 100 + int((world[1] - ARENA[1]) * ds)
        marker(md, (x, y), n, color)
    mark(1, (1745, 700))
    mark(2, (2040, 540))
    mark(3, BOSS)
    mark(4, (1880, 700), BONE)
    mark(5, (2200, 760), BONE)
    mark(6, (1850, 500), GOLD)
    mark(7, (1950, 560), RED)

    # legends under main layout
    legend = [
        ("1", "西侧闸门 + 火盆门廊：战斗起点与出口都从这里读。"),
        ("2", "北侧龙首 / 祭坛 / 石碑：唯一高焦点，Boss 从龙首前现身。"),
        ("3", "中央 220×220 冲锋通道：保持空，不放掩体。"),
        ("4/5", "东西两侧低矮肋骨掩体：破火焰线，但不堵冲锋主路。"),
        ("6", "安全区四角潮汐骨柱：Phase 2 变红，和赤潮边界同步。"),
        ("7", "南北安全区边缘熔岩喷口：预警 ≥0.8s，只压缩走位不封路。"),
    ]
    x = 30
    y = 1112
    for key, text in legend:
        d.text((x, y), key, font=font(15, True), fill=GOLD)
        d.text((x + 42, y), text, font=font(15), fill=(190, 172, 144))
        y += 25

    # phase 2 diagram
    board.paste(tide, (980, 790))
    d.rectangle((980, 790, 980 + tide.width, 790 + tide.height), outline=(58, 50, 40), width=2)
    d.text((980, 758), "Phase 2 · 赤潮收拢", font=font(20, True), fill=(240, 160, 120))
    d.text((980, 1218), "赤潮带 90–100px；安全线发光；四角骨柱变红。", font=font(15), fill=MUTED)

    # metrics / principles
    px = 1390
    d.text((px, 730), "尺寸与节奏", font=font(20, True), fill=(240, 201, 135))
    lines = [
        "竞技场 540×600",
        "安全区 350×400",
        "中央冲锋通道约 220×220",
        "掩体离中心 ≥100px",
        "玩家 78 / 跑 156",
        "Ska 冲锋 410–480，预警 0.85s",
        "",
        "节拍：",
        "入场 → Phase 1 → 50% 赤潮",
        "→ Phase 2 → 石碑",
        "",
        "不改：Boss 伤害/技能/碰撞",
        "先改：地面明度、赤潮线、掩体、",
        "四角火盆与龙首眼灯。",
    ]
    y = 770
    for line in lines:
        d.text((px, y), line, font=font(15), fill=(198, 178, 148) if line else MUTED)
        y += 25

    # palette strip
    py = H - 30
    d.text((30, py - 2), "色板", font=font(14), fill=MUTED)
    swatches = [("灰烬", ASH), ("暗灰", ASH_D), ("骨", BONE), ("赤潮", TIDE),
                ("潮亮", TIDE_L), ("火", GOLD), ("警戒", RED)]
    x = 90
    for name, c in swatches:
        d.rectangle((x, py, x + 16, py + 16), fill=c, outline=(58, 50, 40))
        d.text((x + 21, py + 1), name, font=font(13), fill=MUTED)
        x += 100

    board.save(OUT / "ska_arena_concept_sheet.png")
    desktop = Path.home() / "Desktop" / "赤烬海岸_斯卡竞技场优化概念.png"
    board.save(desktop)
    print("sheet ->", desktop, board.size)


if __name__ == "__main__":
    main()
