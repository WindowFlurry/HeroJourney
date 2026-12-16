#!/usr/bin/env python3
"""游侠 / 法师攻击三帧动作设计图（概念稿，仅用于验收，不改运行资源）。

规格与战士三帧一致：48×48 像素、右朝向手绘 + 左朝向精确镜像、10× 展示板。
- 游侠：第 1 帧 拉弓瞄准 → 第 2 帧 松弦放箭 + 身前箭风 → 第 3 帧 收弓余势
- 法师：第 1 帧 举杖聚能 → 第 2 帧 挥杖冲击 + 身前奥术弧 → 第 3 帧 收势平杖

输出到桌面：
  游侠攻击三帧设计图.png / 法师攻击三帧设计图.png
  游侠攻击三帧预览.gif   / 法师攻击三帧预览.gif
"""
from pathlib import Path
import math
import os
import sys

sys.dont_write_bytecode = True

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "pixel-art" / "player_classes"))
import build as B  # noqa: E402

FRAME = 48
DESKTOP = Path(os.environ.get("USERPROFILE", str(Path.home()))) / "Desktop"

# ----------------------------------------------------------------------------
# Palettes（在现有职业配色上仅追加特效高光色，不动原配色）
# ----------------------------------------------------------------------------
RPAL = dict(B.RANGER)
RPAL.update({
    "W": "#fbf6df",   # 箭风亮面
    "Z": "#d3e3a6",   # 箭风过渡
})
MPAL = dict(B.MAGE)
MPAL.update({
    "8": "#e9f3ff",   # 奥术白蓝
    "9": "#9fd8ff",   # 奥术浅蓝
})
assert "W" not in B.RANGER and "Z" not in B.RANGER
assert "8" not in B.MAGE and "9" not in B.MAGE

# 建议时序（游戏内）
RANGER_TIMES = (0.10, 0.16, 0.08)   # 合计 0.34s，匹配 attack_interval 0.34s
MAGE_TIMES = (0.16, 0.22, 0.10)     # 合计 0.48s，低于 attack_interval 0.52s


def line(c, x0, y0, x1, y1, ch):
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(n + 1):
        x = int(round(x0 + (x1 - x0) * i / n))
        y = int(round(y0 + (y1 - y0) * i / n))
        c.px(x, y, ch)


# ============================================================================
# RANGER 攻击三帧
# ============================================================================
def _ranger_attack_cape(c, frame: int):
    if frame == 2:
        spans = [
            (26, 17, "KggHHhK"), (27, 13, "KggHHHhhK"), (28, 11, "KgggHHHHhhK"),
            (29, 9, "KgggHHHHhhhK"), (30, 9, "KggHHHHhhTthK"), (31, 9, "KggHHHhhTttThK"),
            (32, 9, "KggHHhhTtTTthK"), (33, 10, "KggHhhTtTTuhK"), (34, 11, "KggHhTtTTuhK"),
            (35, 12, "KggHTtTuhK"), (36, 13, "KgHTtuhK"), (37, 14, "KHTuK"),
        ]
    elif frame == 1:
        spans = [
            (27, 15, "KggHh"), (28, 13, "KgggHh"), (29, 12, "KggHHh"), (30, 11, "KggHHhT"),
            (31, 11, "KggHHhTt"), (32, 11, "KggHhTtT"), (33, 11, "KggHhTtT"), (34, 12, "KggHhTt"),
            (35, 12, "KggHTu"), (36, 13, "KgHtu"), (37, 14, "KHt"),
        ]
    else:
        spans = [
            (28, 15, "KggHh"), (29, 13, "KgggHh"), (30, 12, "KggHHh"), (31, 12, "KggHHhT"),
            (32, 12, "KggHhTt"), (33, 12, "KggHhTtT"), (34, 13, "KggHhTt"), (35, 13, "KggHTu"),
            (36, 14, "KgHtu"), (37, 15, "KHu"),
        ]
    for y, x, s in spans:
        c.put(y, x, s)


def _ranger_attack_legs(c, frame: int):
    if frame == 2:      # 放箭瞬间：箭步前压
        rows = [
            (35, 15, "KPPpK"), (35, 29, "KPPpK"), (36, 14, "KPPpK"), (36, 29, "KPPpK"),
            (37, 14, "KBbbK"), (37, 29, "KBbbK"), (38, 14, "KBbbbK"), (38, 29, "KBbbbK"),
            (39, 14, "KbbbbK"), (39, 29, "KbbbbK"), (40, 14, "KnnnnK"), (40, 29, "KnnnnK"),
        ]
    elif frame == 1:    # 拉弓：稳立弓步
        rows = [
            (35, 17, "KPPpK"), (35, 27, "KPPpK"), (36, 16, "KPPpK"), (36, 27, "KPPpK"),
            (37, 16, "KBbbK"), (37, 27, "KBbbK"), (38, 16, "KBbbbK"), (38, 27, "KBbbbK"),
            (39, 16, "KbbbbK"), (39, 27, "KbbbbK"), (40, 16, "KnnnnK"), (40, 27, "KnnnnK"),
        ]
    else:               # 收势：回收站距
        rows = [
            (35, 19, "KPPpK"), (35, 26, "KPPpK"), (36, 18, "KPPpK"), (36, 26, "KPPpK"),
            (37, 18, "KBbbK"), (37, 26, "KBbbK"), (38, 18, "KBbbbK"), (38, 26, "KBbbbK"),
            (39, 18, "KbbbbK"), (39, 26, "KbbbbK"), (40, 18, "KnnnnK"), (40, 26, "KnnnnK"),
        ]
    for y, x, s in rows:
        c.put(y, x, s)


def _ranger_bow_release(c):
    """松弦后的弓：同轮廓，弓弦绷直。"""
    limb = [
        (34, 15), (34, 16), (35, 17), (35, 18), (36, 19), (36, 20), (36, 21),
        (36, 22), (35, 23), (35, 24), (35, 25), (34, 26), (34, 27), (33, 28),
        (33, 29), (33, 30), (33, 31), (32, 32), (32, 33), (31, 34), (31, 35),
    ]
    c.px(33, 14, "K"); c.px(34, 14, "w"); c.px(35, 15, "K")
    c.px(30, 35, "K"); c.px(31, 36, "K"); c.px(30, 36, "K")
    for i, (x, y) in enumerate(limb):
        c.px(x, y, "w" if i < 6 else "o")
        c.px(x + 1, y, "q")
    for y, ch in [(27, "N"), (28, "M"), (29, "N")]:
        c.px(33, y, ch)
    line(c, 34, 16, 31, 35, "Y")


def _draw_wind_crescent(c, cx=26.5, cy=26.0, r_mid=13.5,
                        a0=-46.0, a1=46.0, thick_max=3.2):
    """身前浅绿箭风弧：整体位于角色右侧前方，不落到脚下。"""
    steps = int(abs(a1 - a0) * 2.0) + 1
    for k in range(steps):
        t = k / (steps - 1)
        a = math.radians(a0 + (a1 - a0) * t)
        taper = math.sin(math.pi * t) ** 0.8
        thick = 0.7 + (thick_max - 0.7) * taper
        n = int(round(thick * 2)) + 1
        for j in range(n + 1):
            off = -thick / 2 + thick * j / n
            r = r_mid + off
            x = int(round(cx + math.cos(a) * r))
            y = int(round(cy + math.sin(a) * r))
            if not (0 <= x < FRAME and 0 <= y < FRAME):
                continue
            rel = off / max(thick / 2, 0.01)
            if rel < -0.45:
                ch = "W"
            elif rel < 0.25:
                ch = "Z" if thick > 1.6 else "W"
            else:
                ch = "V"
            c.px(x, y, ch)


def _draw_arrow_flying(c, x0, x1, y):
    for x in range(x0, x1):
        c.px(x, y, "A")
        if y + 1 < FRAME:
            c.px(x, y + 1, "a")
    c.put(y - 2, x0, "KVv")
    c.put(y - 1, x0 - 1, "KfVv")
    c.put(y + 1, x0, "Kff")
    c.put(y + 2, x0, "Kv")
    c.px(x1 + 1, y - 1, "K")
    c.put(y, x1, "NMMX")
    c.put(y + 1, x1, "NK")
    c.px(x1 - 1, y - 1, "M")
    c.px(x1 - 1, y + 2, "K")


def ranger_attack1_aim_right():
    """第 1 帧：拉弓瞄准 — 满弦搭箭，箭尖微光。"""
    c = B.Canvas()
    _ranger_attack_cape(c, 1)
    B.ranger_quiver(c)
    _ranger_attack_legs(c, 1)
    B.ranger_torso(c)
    B.ranger_mantle(c)
    B.ranger_head(c)
    B.draw_ranger_bow_attack(c)
    # 拉弦手臂（袖子斜收至弦上）
    c.put(26, 21, "KcCl")
    c.put(27, 21, "KcLl")
    c.put(28, 21, "KlmK")
    c.put(27, 25, "KcCK")
    c.put(28, 24, "KcCCK")
    # 前伸持弓手臂
    c.put(27, 29, "KcC")
    c.put(28, 28, "KcCCK")
    c.put(29, 30, "KLlK")
    # 搭箭（箭羽 + 箭杆 + 钢箭簇）
    c.put(25, 27, "KVv")
    c.put(26, 27, "fVv")
    c.put(27, 27, "AAAAAAAAAAAA")
    c.put(26, 39, "K")
    c.put(27, 39, "NMMX")
    c.put(28, 39, "NK")
    # 手套
    c.put(26, 25, "Klm")
    c.put(27, 25, "KBn")
    c.put(28, 25, "Knn")
    c.put(26, 32, "KLl")
    c.put(27, 32, "KBn")
    c.put(28, 32, "Knn")
    # 蓄力微光（箭簇前端）
    c.px(42, 26, "W"); c.px(43, 27, "W"); c.px(42, 28, "W")
    c.px(41, 25, "Z"); c.px(41, 29, "Z")
    return c


def ranger_attack2_release_right():
    """第 2 帧：松弦放箭 — 弓弦绷直、箭矢离弦，身前箭风弧扫出。"""
    c = B.Canvas()
    _ranger_attack_cape(c, 2)
    B.ranger_quiver(c)
    _ranger_attack_legs(c, 2)
    B.ranger_torso(c)
    B.ranger_mantle(c)
    B.ranger_head(c)
    _ranger_bow_release(c)
    # 前伸持弓手臂
    c.put(27, 29, "KcC")
    c.put(28, 28, "KcCCK")
    c.put(29, 30, "KLlK")
    c.put(26, 32, "KLl")
    c.put(27, 32, "KBn")
    c.put(28, 32, "Knn")
    # 松弦后的回弹手臂（肘后收、手掌张开）
    c.put(26, 20, "KcCl")
    c.put(27, 19, "KcCLl")
    c.put(28, 19, "KlmK")
    c.put(25, 22, "KcCK")
    c.put(26, 23, "KcmK")
    c.put(24, 23, "KlmK")
    c.put(23, 24, "KnK")
    # 放弦火花 + 身前箭风
    c.px(31, 25, "W"); c.px(32, 24, "W"); c.px(32, 30, "Z"); c.px(31, 31, "W")
    _draw_wind_crescent(c)
    # 离弦箭矢（箭在风弧前方）
    _draw_arrow_flying(c, 37, 43, 25)
    # 前方速度线
    c.px(45, 22, "Z"); c.px(46, 22, "W")
    c.px(44, 29, "V"); c.px(45, 29, "Z"); c.px(46, 29, "W")
    return c


def ranger_attack3_recover_right():
    """第 3 帧：收弓余势 — 弓收回身侧，箭风残痕在身前消散。"""
    c = B.Canvas()
    _ranger_attack_cape(c, 3)
    B.ranger_quiver(c)
    _ranger_attack_legs(c, 3)
    B.ranger_torso(c)
    B.ranger_mantle(c)
    B.ranger_head(c)
    B.draw_ranger_bow_stand(c)
    c.put(28, 27, "KcCK")
    c.put(29, 28, "KcCCK")
    c.put(30, 29, "KLllK")
    c.put(31, 30, "KLllK")
    c.put(31, 33, "KLl")
    c.put(32, 33, "Klm")
    c.put(33, 33, "Kmm")
    c.put(27, 30, "KcCK")
    c.put(28, 31, "KcCK")
    c.put(29, 32, "Klm")
    # 身前消散的箭风残痕（两条短风痕 + 余光）
    c.px(40, 21, "V"); c.px(41, 21, "Z"); c.px(42, 21, "W"); c.px(43, 22, "Z")
    c.px(39, 29, "V"); c.px(40, 29, "Z"); c.px(41, 30, "W")
    c.px(45, 25, "W"); c.px(44, 26, "Z")
    return c


# ============================================================================
# MAGE 攻击三帧
# ============================================================================
def _mage_attack_legs(c, frame: int):
    if frame == 2:      # 放法瞬间：扎马步
        c.put(37, 17, "KnnK"); c.put(37, 27, "KnnK")
        c.put(38, 17, "KnnnK"); c.put(38, 26, "KnnnK")
        c.put(39, 16, "KoooK"); c.put(39, 27, "KoooK")
    elif frame == 1:    # 聚能：略宽站姿
        c.put(39, 20, "KnnnK"); c.put(39, 26, "KnnnK")
        c.put(40, 20, "KoooK"); c.put(40, 26, "KoooK")
    else:
        B.mage_shoes(c, 0)


def _mage_attack_robe_back(c, frame: int):
    if frame == 2:
        rows = [
            (28, 17, "Kbbm"), (29, 15, "Kbbmm"), (30, 13, "Kbbmmr"), (31, 12, "KbbmmrR"),
            (32, 11, "KbbmmrRr"), (33, 10, "KbbmmrRR"), (34, 10, "KbbmmrRr"),
            (35, 10, "Kbbmmrr"), (36, 11, "Kbbmrr"), (37, 12, "KbbmK"), (38, 13, "KrK"),
        ]
    elif frame == 1:
        rows = [
            (31, 15, "Kbbm"), (32, 13, "Kbbmm"), (33, 12, "Kbbmmr"), (34, 12, "KbbmmrR"),
            (35, 12, "KbbmmrRr"), (36, 13, "Kbbmmr"), (37, 14, "KbbmK"), (38, 15, "KrK"),
        ]
    else:
        rows = [
            (33, 16, "KrrR"), (34, 15, "KrRRr"), (35, 14, "KrRRr"),
            (36, 13, "KRRrr"), (37, 13, "KrRrK"), (38, 14, "KRK"),
        ]
    for y, x, s in rows:
        c.put(y, x, s)


def _mage_attack_scarf(c, frame: int):
    if frame == 2:
        pts = [(20, 26, "p"), (19, 27, "P"), (18, 27, "p"), (17, 28, "P"), (16, 28, "p"),
               (15, 29, "P"), (14, 29, "p"), (13, 30, "P"),
               (18, 29, "q"), (17, 29, "p"), (16, 30, "q"), (15, 30, "p"),
               (14, 31, "q"), (13, 31, "p"), (18, 30, "Q")]
        for x, y, ch in pts:
            c.px(x, y, ch)
        B.draw_mage_star(c, 11, 29, big=True)
        B.draw_mage_star(c, 12, 32, big=False)
    elif frame == 1:
        pts = [(20, 27, "p"), (19, 28, "P"), (18, 28, "p"), (17, 29, "P"), (16, 29, "p"),
               (15, 30, "P"), (14, 30, "p"), (13, 31, "p"),
               (18, 30, "q"), (17, 30, "q"), (16, 31, "p"), (15, 31, "q"), (14, 31, "q"), (18, 31, "Q")]
        for x, y, ch in pts:
            c.px(x, y, ch)
        B.draw_mage_star(c, 12, 31, big=True)
    else:
        B.mage_scarf_tails(c)


def _draw_staff_raised(c, orb_x=40, orb_y=16):
    """斜举过顶的法杖：杖尾在左下，金杖首+宝珠在右上。"""
    pts = [(26, 38), (27, 37), (28, 36), (29, 34), (30, 33), (31, 31),
           (32, 30), (33, 28), (34, 27), (35, 25), (36, 24)]
    for i, (x, y) in enumerate(pts):
        c.px(x - 1, y, "K")
        c.px(x, y, "W" if i % 2 == 0 else "O")
        c.px(x + 1, y, "X")
    c.px(25, 38, "K"); c.px(26, 39, "K"); c.px(27, 39, "K")
    head = [
        (36, 23, "u"), (37, 23, "g"), (36, 22, "g"), (37, 22, "Y"), (38, 22, "g"),
        (35, 22, "u"), (35, 21, "g"), (36, 21, "Y"), (37, 21, "G"), (38, 21, "g"),
        (36, 20, "g"), (37, 20, "Y"), (38, 20, "g"), (39, 20, "u"),
        (39, 21, "Y"), (40, 21, "G"), (39, 22, "g"), (38, 23, "u"),
        (37, 24, "g"), (36, 24, "u"), (38, 19, "u"), (39, 19, "g"),
    ]
    for x, y, ch in head:
        c.px(x, y, ch)
    B.draw_orb(c, orb_x, orb_y, 2.5)
    prongs = [(39, 11, "g"), (39, 12, "Y"), (40, 12, "G"), (42, 13, "Y"), (43, 14, "g"),
              (42, 18, "g"), (41, 19, "Y"), (39, 19, "g"), (38, 15, "Y"), (38, 14, "g"),
              (40, 10, "G"), (41, 11, "g"), (43, 16, "u"), (38, 17, "g")]
    for x, y, ch in prongs:
        c.px(x, y, ch)


def _draw_charge_ring(c, cx, cy, r=4.6):
    """聚能环：收束的金/紫光环 + 回聚星点。"""
    steps = int(math.tau * r * 1.3) + 1
    for k in range(steps):
        a = math.tau * k / steps
        if k % 9 in (0, 1, 2):
            continue
        x = int(round(cx + math.cos(a) * r))
        y = int(round(cy + math.sin(a) * r))
        if 0 <= x < FRAME and 0 <= y < FRAME and c.g[y][x] == ".":
            c.px(x, y, "x" if k % 3 else "Y")
    B.draw_mage_star(c, cx + 5, cy + 5, big=False)
    B.draw_mage_star(c, cx - 4, cy + 6, big=False)
    c.px(cx, cy - 6, "8"); c.px(cx - 6, cy, "8")


def _draw_burst_arcs(c, cx=30.0, cy=26.0):
    """身前奥术冲击弧：外层金弧 + 内层紫弧，位于角色右侧前方。"""
    for r, col_a, col_b, a0, a1, thick in [
        (14.0, "Y", "g", -50.0, 50.0, 2.6),
        (11.4, "x", "p", -44.0, 44.0, 2.0),
    ]:
        steps = int(abs(a1 - a0) * 2.0) + 1
        for k in range(steps):
            t = k / (steps - 1)
            a = math.radians(a0 + (a1 - a0) * t)
            taper = math.sin(math.pi * t) ** 0.75
            th = 0.6 + (thick - 0.6) * taper
            n = int(round(th * 2)) + 1
            for j in range(n + 1):
                off = -th / 2 + th * j / n
                r2 = r + off
                x = int(round(cx + math.cos(a) * r2))
                y = int(round(cy + math.sin(a) * r2))
                if not (0 <= x < FRAME and 0 <= y < FRAME):
                    continue
                rel = off / max(th / 2, 0.01)
                c.px(x, y, col_a if rel < 0.1 else col_b)


def mage_attack1_charge_right():
    """第 1 帧：举杖聚能 — 法杖斜举过顶，宝珠收束光环。"""
    c = B.Canvas()
    _mage_attack_scarf(c, 1)
    _mage_attack_robe_back(c, 1)
    _mage_attack_legs(c, 1)
    B.mage_robe(c)
    c.put(39, 20, "KnnnK"); c.put(39, 26, "KnnnK")
    c.put(40, 20, "KoooK"); c.put(40, 26, "KoooK")
    B.mage_cowl(c)
    B.mage_head(c)
    # 抬起的袖子：肩 -> 手腕
    c.put(27, 28, "KcCK")
    c.put(28, 27, "KcCCK")
    c.put(29, 26, "KcCCK")
    c.put(30, 27, "KpPYqK")
    _draw_staff_raised(c, 40, 16)
    c.put(28, 32, "KSS")
    c.put(29, 32, "KSs")
    c.put(29, 33, "KSs")
    _draw_charge_ring(c, 40, 16, 4.6)
    return c


def mage_attack2_blast_right():
    """第 2 帧：挥杖冲击 — 法杖前指，身前金紫奥术弧爆发。"""
    c = B.Canvas()
    _mage_attack_scarf(c, 2)
    _mage_attack_robe_back(c, 2)
    _mage_attack_legs(c, 2)
    B.mage_robe(c)
    c.put(37, 17, "KnnK"); c.put(37, 27, "KnnK")
    c.put(38, 17, "KnnnK"); c.put(38, 26, "KnnnK")
    c.put(39, 16, "KoooK"); c.put(39, 27, "KoooK")
    B.mage_cowl(c)
    B.mage_head(c)
    # 前伸袖子
    c.put(27, 28, "KcCCK")
    c.put(28, 29, "KcCCCK")
    c.put(29, 30, "KpPPYK")
    c.put(30, 31, "KpqYqK")
    # 身前冲击弧
    _draw_burst_arcs(c, 30.0, 26.0)
    # 前指法杖 + 宝珠
    B.draw_mage_staff_attack(c)
    B.draw_mage_star(c, 39, 19, big=True)
    B.draw_mage_star(c, 40, 32, big=True)
    B.draw_mage_star(c, 45, 17, big=False)
    B.draw_mage_star(c, 45, 35, big=False)
    c.px(43, 16, "8"); c.px(46, 18, "x"); c.px(46, 34, "x"); c.px(43, 36, "8")
    c.put(27, 34, "KSS")
    c.put(28, 34, "KSs")
    return c


def mage_attack3_recover_right():
    """第 3 帧：收势平杖 — 法杖收回身侧，残余光环在身前消散。"""
    c = B.mage_stand_right()
    for k in range(26):
        a = math.radians(-72.0 + 96.0 * k / 25.0)
        x = int(round(41 + math.cos(a) * 6.0))
        y = int(round(22 + math.sin(a) * 6.0))
        if not (0 <= x < FRAME and 0 <= y < FRAME):
            continue
        if k < 5 or k > 18:
            continue
        rel = k / 25.0
        ch = "Y" if 0.28 < rel < 0.62 else "x"
        if k in (6, 7, 15, 16, 22):
            c.px(x, y, ch)
    B.draw_mage_star(c, 45, 17, big=False)
    c.px(46, 25, "x"); c.px(45, 28, "g")
    return c


# ============================================================================
# 版式与导出
# ============================================================================
def font(size: int, bold: bool = False):
    name = "msyhbd.ttc" if bold else "msyh.ttc"
    try:
        return ImageFont.truetype(f"C:/Windows/Fonts/{name}", size)
    except OSError:
        return ImageFont.load_default()


def cell(frame_im: Image.Image, scale: int) -> Image.Image:
    bg = Image.new("RGBA", (FRAME, FRAME), (104, 118, 88, 255))
    d = ImageDraw.Draw(bg)
    for y in range(38, 48):
        for x in range(FRAME):
            if (x + y) % 2 == 0:
                d.point((x, y), fill=(96, 110, 82, 255))
    bg.alpha_composite(frame_im)
    return bg.resize((FRAME * scale, FRAME * scale), Image.NEAREST)


def build_board(title, subtitle, note, frames_r, times, cap_titles, footer,
                class_key, out_name):
    scale = 10
    cell_px = FRAME * scale
    pad_x = 66
    gap_x = 36
    header_h = 148
    row_label_h = 30
    cap_h = 46
    row_gap = 30
    cols = 3
    W = pad_x * 2 + cell_px * cols + gap_x * (cols - 1)
    H = header_h + (row_label_h + cell_px + cap_h) * 2 + row_gap + 54

    bg = Image.new("RGBA", (W, H), (26, 29, 26, 255))
    d = ImageDraw.Draw(bg)
    for y in range(0, H, 8):
        d.line([(0, y), (W, y)], fill=(30, 34, 30, 255))

    d.text((pad_x, 24), title, font=font(38, True), fill=(240, 176, 92, 255))
    d.text((pad_x + 2, 80), subtitle, font=font(19), fill=(196, 188, 168, 255))
    d.text((pad_x + 2, 110), note, font=font(18), fill=(160, 154, 138, 255))

    rows = [
        ("右朝向", frames_r, False),
        ("左朝向（精确镜像）", [im.transpose(Image.FLIP_LEFT_RIGHT) for im in frames_r], True),
    ]
    y = header_h
    for row_title, ims, is_left in rows:
        d.text((pad_x, y + 2), row_title, font=font(18, True), fill=(222, 205, 165, 255))
        d.line([(pad_x + 4, y + 24), (W - pad_x, y + 24)], fill=(70, 74, 60, 255), width=1)
        y += row_label_h
        for ci, im in enumerate(ims):
            x = pad_x + ci * (cell_px + gap_x)
            bg.alpha_composite(cell(im, scale), (x, y))
            d.rectangle([x - 2, y - 2, x + cell_px + 1, y + cell_px + 1],
                        outline=(150, 132, 92, 255), width=2)
            bw = 92 if is_left else 86
            d.rectangle([x + 12, y + 12, x + 12 + bw, y + 12 + 34],
                        fill=(24, 22, 18, 222), outline=(190, 160, 96, 255))
            d.text((x + 26, y + 16), f"帧 {ci + 1}", font=font(20, True), fill=(255, 224, 150, 255))
            cap = cap_titles[ci] + ("（左）" if is_left else "")
            d.text((x + 4, y + cell_px + 11), cap, font=font(20, True), fill=(238, 232, 216, 255))
            timing = f"建议 {times[ci]:.2f}s"
            tw = d.textlength(timing, font=font(18))
            d.text((x + cell_px - tw - 4, y + cell_px + 14), timing,
                   font=font(18), fill=(172, 190, 205, 255))
        y += cell_px + cap_h + row_gap

    d.line([(pad_x, H - 52), (W - pad_x, H - 52)], fill=(70, 74, 60, 255), width=1)
    d.text((pad_x, H - 38), footer, font=font(16), fill=(150, 146, 134, 255))

    DESKTOP.mkdir(parents=True, exist_ok=True)
    out = DESKTOP / out_name
    bg.convert("RGB").save(out)
    return out


def build_gif(frames_r, out_name):
    scale = 8
    seq = []
    for im, dur in zip(frames_r, (140, 440, 220)):
        seq.append((im, dur))
    for im, dur in zip(frames_r, (140, 440, 220)):
        seq.append((im.transpose(Image.FLIP_LEFT_RIGHT), dur))
    out_frames, durs = [], []
    for im, dur in seq:
        gif_frame = cell(im, scale).convert("P", palette=Image.Palette.ADAPTIVE, colors=160)
        out_frames.append(gif_frame)
        durs.append(dur)
    out = DESKTOP / out_name
    out_frames[0].save(out, save_all=True, append_images=out_frames[1:],
                       duration=durs, loop=0, disposal=2)
    return out


def main():
    ranger_frames = [
        ranger_attack1_aim_right().to_image(RPAL),
        ranger_attack2_release_right().to_image(RPAL),
        ranger_attack3_recover_right().to_image(RPAL),
    ]
    mage_frames = [
        mage_attack1_charge_right().to_image(MPAL),
        mage_attack2_blast_right().to_image(MPAL),
        mage_attack3_recover_right().to_image(MPAL),
    ]
    outs = []
    outs.append(build_board(
        "游侠 · 攻击三帧动作设计（概念稿 · 待验收）",
        "第 1 帧 拉弓瞄准 → 第 2 帧 松弦放箭 + 身前箭风 → 第 3 帧 收弓余势   ·   48×48 帧 / 游戏内 4× / 本图 10× 放大",
        "画面焦点：箭矢与浅绿箭风位于角色正前方（右朝向右侧），不落到脚下；左朝向为右朝向精确镜像。时序合计 0.34s，匹配攻击间隔 0.34s。",
        ranger_frames, RANGER_TIMES,
        ["第 1 帧 · 拉弓瞄准", "第 2 帧 · 松弦放箭 + 箭风", "第 3 帧 · 收弓余势"],
        "本图仅为设计稿，尚未改动 pixel-art/player_classes/build.py、ranger_sheet.png 与 player.gd；确认后再按战士三帧同流程实装。",
        "ranger", "游侠攻击三帧设计图.png",
    ))
    outs.append(build_gif(ranger_frames, "游侠攻击三帧预览.gif"))
    outs.append(build_board(
        "法师 · 攻击三帧动作设计（概念稿 · 待验收）",
        "第 1 帧 举杖聚能 → 第 2 帧 挥杖冲击 + 身前奥术弧 → 第 3 帧 收势平杖   ·   48×48 帧 / 游戏内 4× / 本图 10× 放大",
        "画面焦点：金紫外层冲击弧与法阵位于角色正前方（右朝向右侧），不落到脚下；左朝向为右朝向精确镜像。时序合计 0.48s，低于攻击间隔 0.52s。",
        mage_frames, MAGE_TIMES,
        ["第 1 帧 · 举杖聚能", "第 2 帧 · 挥杖冲击 + 奥术弧", "第 3 帧 · 收势平杖"],
        "本图仅为设计稿，尚未改动 pixel-art/player_classes/build.py、mage_sheet.png 与 player.gd；确认后再按战士三帧同流程实装。",
        "mage", "法师攻击三帧设计图.png",
    ))
    outs.append(build_gif(mage_frames, "法师攻击三帧预览.gif"))
    print("RANGER_MAGE_ATTACK_CONCEPT_OK")
    for o in outs:
        print(o)


if __name__ == "__main__":
    main()
