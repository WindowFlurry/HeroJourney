#!/usr/bin/env python3
"""HeroJourney 主角三职业（战士 / 游侠 / 法师）像素模型构建脚本.

Output per class: 48x48 x 4 frames sheet
  [0] stand right  [1] stand left (mirror)  [2] attack right  [3] attack left (mirror)
Only right-facing poses are authored; left-facing frames are exact mirrors,
matching the design sheets (站立右/左, 攻击右/左).

Run:  python pixel-art/player_classes/build.py
"""
from pathlib import Path
from PIL import Image, ImageDraw
import math

OUT = Path(__file__).resolve().parent
FRAME = 48

# ----------------------------------------------------------------------------
# Palettes: char -> hex
# ----------------------------------------------------------------------------
WARRIOR = {
    "K": "#221a22",  # outline
    "H": "#e6eaee", "L": "#b8c0c8", "M": "#86909a", "D": "#58626c", "N": "#3a424c",  # steel
    "c": "#803447", "C": "#5e2533", "v": "#401824", "V": "#2b101a",               # maroon cape
    "b": "#9c643e", "B": "#76492b", "n": "#4d2d1b",                                # leather
    "S": "#f7c79d", "s": "#d39a74", "F": "#ffe4c6", "E": "#2c1b25",               # skin
    "G": "#d6af60", "g": "#94703a",                                                # gold
    "W": "#a2734a", "w": "#7d5231", "o": "#57361f",                                # wood
    "R": "#7c2b37", "r": "#541d27",                                                # shield crest red
    "Q": "#f5f8fa", "A": "#d2d9e0", "Z": "#9ca6b0", "X": "#626d78",               # blade
    "p": "#4a3428", "P": "#5f4636",                                                # pants
    "Y": "#eef3f7", "y": "#b3c1cf", "z": "#71808f",                               # slash arc
    "1": "#f2fbff", "2": "#a9d9f5", "3": "#5f9cd6",                               # sword aura (剑气)
}

RANGER = {
    "K": "#1e231c",  # outline
    "G": "#7b9350", "g": "#637a40", "H": "#4d6337", "h": "#394b2d", "J": "#283726",  # greens
    "t": "#bdac8d", "T": "#978564", "u": "#6f5f47",                                  # cream lining
    "C": "#f3e5ca", "c": "#cfbd9e",                                                   # tunic cream
    "S": "#fcd3ae", "s": "#d99d7b", "E": "#2b1c1d",                                  # skin
    "r": "#a56b45", "R": "#845231", "d": "#5c3823",                                  # hair
    "L": "#8e5a38", "l": "#6d4029", "m": "#4a2b1c",                                  # leather
    "B": "#7e4d32", "b": "#5e3926", "n": "#3f261a",                                  # boots
    "P": "#4b3834", "p": "#342623",                                                   # pants
    "w": "#9c6239", "o": "#7c4b2d", "q": "#57341f",                                  # bow wood
    "V": "#aabf73", "v": "#7e9651", "f": "#516839",                                  # fletching
    "M": "#d4d8db", "N": "#949a9f", "X": "#5e6469",                                  # metal
    "Y": "#e7e0ca",                                                                   # string
    "A": "#bd8d56", "a": "#8c6038",                                                   # arrow shaft
    "W": "#fbf6df", "Z": "#d3e3a6",                                                   # wind slash (箭风)
}

MAGE = {
    "K": "#1c1828",  # outline
    "C": "#fff4dc", "c": "#f0e2c4", "s": "#cbbda1", "d": "#9f9280",                  # hat cream
    "B": "#4b69aa", "b": "#3a5494", "m": "#2c4179", "n": "#21305c", "o": "#162142",  # blues
    "G": "#ffe598", "Y": "#f0c66c", "g": "#cf9c43", "u": "#9a6b2e", "w": "#6a4320",  # gold
    "H": "#4e4c66", "h": "#2f2c42", "j": "#1f1b2e",                                 # hair
    "S": "#fbd6b7", "s": "#dba184", "E": "#241a2b",                                 # skin
    "P": "#8b59b4", "p": "#6a3f92", "q": "#4b2b6c", "Q": "#321d4c",                 # purple scarf
    "L": "#9a6542", "l": "#76472b", "N": "#4f2d1c",                                 # leather
    "W": "#9a6338", "O": "#774927", "X": "#52301b",                                 # wood
    "r": "#3c2b60", "R": "#2a1f47",                                                  # robe lining
    "0": "#ffffff", "1": "#d6ecff", "2": "#7fc4ff", "3": "#3f72e4", "4": "#2c37a4",
    "5": "#6b3fc6", "6": "#b96cf0", "x": "#e8d4ff", "7": "#f7d2ff",                 # orb / rings
    "8": "#e9f3ff", "9": "#9fd8ff",                                                  # arcane blast highlight
}

PALETTES = {"warrior": WARRIOR, "ranger": RANGER, "mage": MAGE}


# ----------------------------------------------------------------------------
# Frame helpers
# ----------------------------------------------------------------------------
class Canvas:
    def __init__(self):
        self.g = [["."] * FRAME for _ in range(FRAME)]

    def put(self, y: int, x: int, text: str):
        """Write text starting at column x on row y."""
        if not (0 <= y < FRAME):
            return
        for i, ch in enumerate(text):
            xx = x + i
            if ch != "." and 0 <= xx < FRAME:
                self.g[y][xx] = ch

    def px(self, x, y, ch):
        if 0 <= x < FRAME and 0 <= y < FRAME:
            self.g[y][x] = ch

    def rows(self):
        return ["".join(r) for r in self.g]

    def to_image(self, palette) -> Image.Image:
        im = Image.new("RGBA", (FRAME, FRAME), (0, 0, 0, 0))
        px = im.load()
        for y, row in enumerate(self.g):
            for x, ch in enumerate(row):
                if ch == ".":
                    continue
                hx = palette[ch].lstrip("#")
                px[x, y] = (int(hx[0:2], 16), int(hx[2:4], 16), int(hx[4:6], 16), 255)
        return im


def shift_canvas(c: "Canvas", dy: int) -> "Canvas":
    """Return a copy of the canvas shifted vertically by dy rows (negative = up)."""
    out = Canvas()
    for y, row in enumerate(c.g):
        ny = y + dy
        if 0 <= ny < FRAME:
            out.g[ny] = row[:]
    return out


def idle_bob_frame(im: Image.Image) -> Image.Image:
    """Reference the old hero idle: feet anchored, everything above row 38 sinks 1px."""
    out = im.copy()
    px = out.load()
    src = im.load()
    for y in range(38, 12, -1):
        for x in range(im.width):
            px[x, y] = src[x, y - 1]
    for x in range(im.width):
        px[x, 12] = (0, 0, 0, 0)
    return out


def show(c: Canvas, name: str, y0=10, y1=44):
    print(f"--- {name} ---")
    print("   " + "".join(str((i // 10) % 10) for i in range(FRAME)))
    print("   " + "".join(str(i % 10) for i in range(FRAME)))
    for i, r in enumerate(c.rows()[y0:y1], start=y0):
        print(f"{i:02d} {r}")


# ============================================================================
# Shared drawing helpers
# ============================================================================
def draw_shield(c: Canvas, cx: int, cy: int, r: float):
    """Round wooden shield: steel rim, wooden planks, steel boss, red crest."""
    for y in range(cy - int(r) - 2, cy + int(r) + 3):
        for x in range(cx - int(r) - 2, cx + int(r) + 3):
            dx, dy = x - cx, y - cy
            d = math.sqrt(dx * dx + dy * dy)
            if d > r + 0.55:
                continue
            if d > r - 0.35:
                if dy + dx < -2:
                    ch = "L"
                elif dy + dx > 3:
                    ch = "N"
                elif dy > 3 or dx > 4:
                    ch = "D"
                else:
                    ch = "M"
                if d > r - 0.05 and (dx > 0 or dy > 0):
                    ch = "K"
            elif d > r - 1.45:
                ch = "o" if (dx + dy) > 0 else "w"
            else:
                if dx + dy > 2:
                    ch = "o"
                elif dx + dy < -2:
                    ch = "W"
                else:
                    ch = "w"
                if x == cx - 2 or x == cx + 1:
                    ch = "o" if dx + dy > -1 else "w"
            # center boss
            if r >= 4.8:
                if abs(dx) <= 1 and abs(dy) <= 1:
                    if dx == -1 and dy == -1:
                        ch = "H"
                    elif dx + dy <= 0:
                        ch = "L"
                    elif dx + dy <= 2:
                        ch = "M"
                    else:
                        ch = "D"
                if (abs(dx) == 2 and abs(dy) <= 1) or (abs(dy) == 2 and abs(dx) <= 1):
                    if d < r - 0.9:
                        ch = "K" if dx >= 0 or dy >= 0 else "N"
            else:
                if abs(dx) <= 1 and abs(dy) <= 1:
                    if dx + dy <= 0:
                        ch = "L"
                    elif dx + dy <= 1:
                        ch = "M"
                    else:
                        ch = "D"
            c.px(x, y, ch)
    if r >= 4.8:
        c.px(cx, cy - 3, "R")
        c.px(cx - 1, cy - 3, "r")
        c.px(cx, cy + 3, "R")
        c.px(cx + 1, cy + 3, "r")
    else:
        c.px(cx, cy - 2, "R")
        c.px(cx, cy + 2, "r")


def draw_blade(c: Canvas, x0: int, y0: int, x1: int, y1: int):
    """Draw a 2px steel blade with highlight edge and dark lower edge."""
    n = x1 - x0 + 1
    for i in range(n):
        x = x0 + i
        t = i / (n - 1)
        yt = int(round(y0 + (y1 - y0) * t))
        c.px(x, yt - 1, "K" if i < 2 or i == n - 1 else "Q")
        c.px(x, yt, "Q" if i < n - 5 else "A")
        c.px(x, yt + 1, "A" if i < n - 4 else "Z")
        c.px(x, yt + 2, "X" if i < n - 2 else "K")
    c.px(x1 + 1, y1 - 1, "K")
    c.px(x1, y1 - 2, "K")
    c.px(x1 + 1, y1, "A")


def draw_slash_arcs(c: Canvas, cx: float, cy: float, arcs):
    """Wind slash arcs. arcs = [(radius, deg_start, deg_end, color, phase)]."""
    for r, a0, a1, col, phase in arcs:
        steps = int(abs(a1 - a0) * 1.1) + 1
        for k in range(steps):
            a = math.radians(a0 + (a1 - a0) * k / (steps - 1))
            x = int(round(cx + math.cos(a) * r))
            y = int(round(cy + math.sin(a) * r))
            t = k / (steps - 1)
            if t < 0.06 or t > 0.97:
                continue
            if (k + int(phase * 10)) % 8 in (6, 7):
                continue
            ch = col
            if t < 0.22 or t > 0.84:
                ch = "z" if col != "z" else "."
            if ch != ".":
                c.px(x, y, ch)


# ============================================================================
# WARRIOR (战士)
# ============================================================================
def _warrior_stand_body(c: Canvas, walk_phase: int = 0, with_shield: bool = True):
    """战士共用身体（斗篷/双腿/铠甲/围巾/头盔/肩甲/盾牌），不含持剑手臂与剑.

    站立、走路与攻击帧共用同一套身体像素，保证攻击前后姿态一致。
    """
    cape_sway = {0: 0, 1: -1, 2: 0, 3: 1}[walk_phase]
    # ---------------- cape (behind body, flowing left) ----------------
    for y, x, s in [
        (26, 16, "KcCC"),
        (27, 15, "KccCv"),
        (28, 14, "KcCCv"),
        (29, 13, "KccCCv"),
        (30, 13, "KcCCvV"),
        (31, 12, "KcCCvV"),
        (32, 12, "KcCvV."),
        (33, 11, "KccCvV"),
        (34, 11, "KcCCvV."),
        (35, 10, "KccCvV.."),
        (36, 10, "KcCvV.K."),
        (37, 9, "KccCvV..."),
        (38, 9, "KcCvV..K."),
        (39, 9, "KcCCvV..."),
        (40, 8, "KCCv.K..."),
        (41, 8, "KcV.K...."),
    ]:
        c.put(y, x + (cape_sway if y >= 35 else 0), s)
    # ---------------- legs + boots ----------------
    if walk_phase == 0:
        c.put(35, 19, "KpPPK")
        c.put(35, 25, "KpPPK")
        c.put(36, 19, "KpPPK")
        c.put(36, 25, "KpPPK")
        c.put(37, 19, "KbbBK")
        c.put(37, 25, "KbbBK")
        c.put(38, 18, "KbBBBK")
        c.put(38, 25, "KbBBBK")
        c.put(39, 18, "KBBBBK")
        c.put(39, 25, "KBBBBK")
        c.put(40, 18, "KnnnnK")
        c.put(40, 25, "KnnnnK")
    else:
        warrior_walk_legs(c, walk_phase)
    # ---------------- torso / scale armor / belt / skirt ----------------
    c.put(28, 22, "LMDMD")
    c.put(29, 22, "MMLMD")
    c.put(30, 22, "LMMDM")
    c.put(31, 22, "MDLML")
    c.put(32, 20, "bBBGgBBn")
    c.put(33, 20, "KDMDMRrMD")
    c.put(34, 20, "KMDMDRrN")
    c.put(35, 21, "KMDNRrN")
    # ---------------- cowl (maroon scarf) ----------------
    c.put(25, 22, "KcCCcK")
    c.put(26, 17, "KcCCCCCCCCCCCCK")
    c.put(27, 16, "KccCCCCCCcCCCCCvK")
    c.put(28, 19, "KcCCCCCCcCCvK")
    c.put(29, 24, "KcCCcCCvK")
    c.put(30, 25, "KcCCvK")
    # ---------------- helmet + face ----------------
    warrior_head(c)
    # ---------------- pauldron (left shoulder) ----------------
    c.put(27, 18, "KHLLMK")
    c.put(28, 17, "KHHLLMMDK")
    c.put(29, 17, "KLLMMDDK")
    c.put(30, 18, "KMDDDK")
    # ---------------- shield ----------------
    if with_shield:
        draw_shield(c, 32, 31, 5.3)


def _warrior_stand_arm_sword(c: Canvas):
    """站立/走路时的持剑手臂与佩剑（剑尖斜向右下）。"""
    # ---------------- arm + hand ----------------
    c.put(31, 17, "KbBBnK")
    c.put(32, 17, "KbBBnK")
    c.put(33, 18, "KbbBK")
    c.put(34, 18, "KbBBK")
    # ---------------- sword (in front of shield bottom) ----------------
    # pommel (gold knob) behind the hand
    c.put(31, 15, "KK")
    c.put(32, 15, "KGgK")
    c.put(33, 15, "KgGK")
    c.put(34, 16, "KK")
    # grip stub between pommel and hand
    c.put(33, 17, "bb")
    c.put(34, 17, "Bn")
    # crossguard (steel bar, perpendicular to blade)
    for x, y, ch in [
        (22, 32, "K"),
        (22, 33, "L"), (23, 33, "K"),
        (23, 34, "M"),
        (23, 35, "M"),
        (23, 36, "D"), (24, 36, "D"),
        (24, 37, "K"),
    ]:
        c.px(x, y, ch)
    # blade from x=24 (near guard) to tip at (39,40)
    for x in range(24, 39):
        yt = 34 + int(round(0.36 * (x - 24)))
        i = x - 24
        if i < 2:
            c.px(x, yt - 1, "K")
            c.px(x, yt, "Q")
            c.px(x, yt + 1, "A")
            c.px(x, yt + 2, "Z")
            c.px(x, yt + 3, "X")
        else:
            c.px(x, yt, "Q" if i < 11 else "A")
            c.px(x, yt + 1, "A" if i < 6 else "Z")
            c.px(x, yt + 2, "X")
    c.px(39, 39, "A")
    c.px(39, 40, "Z")
    c.px(40, 39, "K")
    c.px(40, 40, "K")
    c.px(39, 41, "K")


def _warrior_right_pose(walk_phase: int = 0) -> Canvas:
    """walk_phase: 0=站立, 1=左脚在前, 2=过渡, 3=右脚在前."""
    c = Canvas()
    _warrior_stand_body(c, walk_phase)
    _warrior_stand_arm_sword(c)
    if walk_phase == 2:
        return shift_canvas(c, -2)
    return c


def warrior_stand_right() -> Canvas:
    return _warrior_right_pose(0)


def warrior_walk_right(phase: int) -> Canvas:
    return _warrior_right_pose(phase)


def warrior_walk_legs(c: Canvas, phase: int):
    """战士三帧走路腿：远端左腿偏暗，近端右腿偏亮。"""
    if phase == 1:
        # 左脚在前：远端左腿向前迈出，近端右腿在后、脚跟抬起
        c.put(34, 25, "KppPK")
        c.put(35, 25, "KppPK")
        c.put(36, 25, "KpPPK")
        c.put(37, 26, "KBbBK")
        c.put(38, 26, "KBBBBBK")
        c.put(39, 26, "KBBBBBK")
        c.put(40, 26, "KnnnnnK")
        # near trailing leg (bright, heel lifted)
        c.put(34, 19, "KPpPK")
        c.put(35, 18, "KpPPK")
        c.put(36, 18, "KpPK")
        c.put(37, 16, "KbbBK")
        c.put(38, 15, "KbBBBK")
        c.put(39, 15, "KBBBBK")
        c.put(40, 17, "KnnnK")
        c.px(18, 39, "b")
    elif phase == 2:
        # 过渡：两脚合并并拢，整个角色上移 2px（腾空/上浮）
        c.put(35, 22, "KPpPK")
        c.put(36, 22, "KpPPK")
        c.put(37, 21, "KbbbbbbBK")
        c.put(38, 20, "KbBBBBBBBK")
        c.put(39, 20, "KBBBBBBBBK")
        c.put(40, 20, "KnnnnnnnnK")
    else:
        # 右脚在前：近端右腿向前迈出，远端左腿在后、脚跟抬起
        c.put(34, 18, "KppPK")
        c.put(35, 17, "KppPK")
        c.put(36, 16, "KpPPK")
        c.put(37, 15, "KBbBK")
        c.put(38, 15, "KBBBBK")
        c.put(39, 15, "KBBBBK")
        c.put(40, 17, "KnnnK")
        # near forward leg (bright)
        c.put(34, 24, "KPpPK")
        c.put(35, 24, "KPpPK")
        c.put(36, 24, "KpPPK")
        c.put(37, 25, "KbbBK")
        c.put(38, 25, "KbBBBBK")
        c.put(39, 25, "KBBBBBK")
        c.put(40, 25, "KnnnnnK")


def warrior_head(c: Canvas):
    """Helmet + face block shared by warrior poses (x16..31, y15..25)."""
    c.put(15, 21, "KKKKKK")
    c.put(16, 19, "KKHHHLLLKK")
    c.put(17, 18, "KHHLLHMMMMDK")
    c.put(18, 17, "KHHLLLMMHMMMDK")
    c.put(19, 17, "KHLLLMMHMMMDDK")
    c.put(20, 17, "KLLLDLLMMDLMDK")
    c.put(21, 17, "KMDDMMMMMMDDDK")
    c.put(22, 16, "KDNNDKsSSSSSsMDK")
    c.put(23, 16, "KDNNDKSEESSEEMDK")
    c.put(24, 16, "KDDNDKsEEsSEEMDK")
    c.put(25, 16, "KDDNDKsSSSSssMDK")


def draw_warrior_sword(c: Canvas, px: float, py: float, angle_deg: float):
    """战士长剑（攻击三帧共用同一把剑模型，按设计图：金护手 + 金柄头 + 钢刃）。

    钢刃（K 描边 + Q/A/Z 钢色）、金色十字护手、皮握柄、金色柄头；
    整把剑绕握持点旋转，不改变尺寸与造型。
    px, py: 握持点（拳心）；angle_deg: 剑尖朝向（-90=竖直向上, 0=向右, 正=向下）。
    """
    a = math.radians(angle_deg)
    ux, uy = math.cos(a), math.sin(a)
    vx, vy = -uy, ux          # v 正向 = 背光/暗面
    for y in range(FRAME):
        for x in range(FRAME):
            dx, dy = x - px, y - py
            t = dx * ux + dy * uy
            s = dx * vx + dy * vy
            # ---------------- blade 剑身: t 5.9 .. 17.2 ----------------
            if 5.9 <= t <= 17.2:
                tip_t = 15.0
                if t <= tip_t:
                    hw = 1.95
                else:
                    hw = max(0.55, 1.95 * (17.4 - t) / (17.4 - tip_t))
                if abs(s) <= hw:
                    if abs(s) > hw - 0.62 or abs(s) > 1.25 or t > 16.9:
                        ch = "K"
                    elif s < 0:
                        ch = "Q" if t > 11.0 else "A"
                    else:
                        ch = "A" if t > 11.0 else "Z"
                    c.px(x, y, ch)
            # ---------------- crossguard 金色十字护手: t 4.0 .. 5.9 ----------------
            if 4.0 <= t <= 5.9:
                s_max = 3.7
                if abs(s) <= s_max:
                    if abs(s) > s_max - 0.78 or t < 4.25 or t > 5.65:
                        ch = "K"
                    elif s < -0.4:
                        ch = "G"
                    else:
                        ch = "g"
                    c.px(x, y, ch)
            # ---------------- grip 握柄: t 1.7 .. 4.0 ----------------
            if 1.7 <= t <= 4.0 and abs(s) <= 1.9:
                if abs(s) > 1.05 or t < 1.95 or t > 3.75:
                    ch = "K"
                else:
                    odd = int(math.floor(t)) % 2 == 1
                    ch = "b" if (s < 0) == odd else "B"
                c.px(x, y, ch)
            # ---------------- pommel 金色柄头: t -3.2 .. -1.1 ----------------
            if -3.2 <= t <= -1.1 and abs(s) <= 1.9:
                if abs(s) > 1.15 or t < -2.95 or t > -1.35:
                    ch = "K"
                elif s < -0.25:
                    ch = "G"
                else:
                    ch = "g"
                c.px(x, y, ch)


# ----------------------------------------------------------------------------
# Warrior 3-frame attack (按新设计图逐帧：举剑蓄力 -> 挥砍+银白月牙 -> 收势平举)
# Right-facing frames are authored to mirror the design sheet (design faces left).
# Shared body: wide stance, shield on the trailing (left) side, cape flowing left.
# ----------------------------------------------------------------------------
ATTACK_SHIELD_CX = 17
ATTACK_SHIELD_CY = 31
ATTACK_SHIELD_R = 5.3


def _warrior_attack_cape(c: Canvas, frame: int):
    """攻击三帧披风：自肩后向左飘动，燕尾状下摆；第 2 帧大幅扬起。"""
    if frame == 2:
        spans = [
            (12, 13, 17), (13, 10, 18), (14, 8, 18), (15, 6, 18),
            (16, 5, 18), (17, 4, 18), (18, 6, 18), (19, 5, 18),
            (20, 5, 18), (21, 6, 18), (22, 7, 18), (23, 8, 18),
            (24, 9, 18), (25, 10, 18), (26, 12, 18), (27, 13, 18),
        ]
    else:
        spans = [
            (22, 13, 18), (23, 11, 18), (24, 9, 18), (25, 7, 18),
            (26, 6, 18), (27, 5, 18), (28, 5, 18), (29, 4, 18),
            (30, 5, 18), (31, 4, 18), (32, 5, 18), (33, 6, 17),
            (34, 7, 16), (35, 8, 15), (36, 9, 14),
        ]
    n = len(spans)
    for i, (y, left, right) in enumerate(spans):
        w = right - left - 1          # 去掉左右描边后的内部宽度
        if w <= 0:
            continue
        t = i / max(n - 1, 1)
        hi = max(1, int(round(w * (0.55 - 0.35 * t))))   # 左上受光面
        sh = max(1, int(round(w * (0.15 + 0.45 * t))))   # 右下沉影面
        if hi + sh > w:
            sh = max(0, w - hi)
        mid = w - hi - sh
        dark = "v" if t < 0.55 else "V"
        inner = "c" * hi + "C" * mid + dark * sh
        c.put(y, left, "K" + inner + "K")


def _warrior_attack_legs(c: Canvas, frame: int):
    """攻击三帧腿部：第 1/3 帧略微开立的站姿；第 2 帧箭步前压（不夸张劈叉）。"""
    if frame == 2:
        rows = [
            # 后腿（左）向后半步
            (35, 18, "KpPPK"),
            (36, 17, "KpPPK"),
            (37, 16, "KbBBK"),
            (38, 15, "KbBBBK"),
            (39, 15, "KBBBBK"),
            (40, 15, "KnnnnK"),
            # 前腿（右）向前半步
            (35, 26, "KpPPK"),
            (36, 27, "KpPPK"),
            (37, 27, "KbbBK"),
            (38, 28, "KbBBBK"),
            (39, 28, "KBBBBK"),
            (40, 28, "KnnnnK"),
        ]
    else:
        rows = [
            # 后腿（左）：比站姿外移 2px
            (35, 18, "KpPPK"),
            (36, 17, "KpPPK"),
            (37, 16, "KbBBK"),
            (38, 16, "KbBBBK"),
            (39, 16, "KBBBBK"),
            (40, 16, "KnnnnK"),
            # 前腿（右）：比站姿外移 1px
            (35, 26, "KpPPK"),
            (36, 26, "KpPPK"),
            (37, 26, "KbbBK"),
            (38, 26, "KbBBBK"),
            (39, 26, "KBBBBK"),
            (40, 26, "KnnnnK"),
        ]
    for y, x, s in rows:
        c.put(y, x, s)


def _warrior_attack_core(c: Canvas):
    """攻击三帧共用躯干/围巾/头盔/右肩甲（盾牌另画，保持在身体左后侧）。"""
    # ---------------- torso / scale armor / belt / skirt ----------------
    c.put(28, 22, "LMDMD")
    c.put(29, 22, "MMLMD")
    c.put(30, 22, "LMMDM")
    c.put(31, 22, "MDLML")
    c.put(32, 20, "bBBGgBBn")
    c.put(33, 20, "KDMDMRrMD")
    c.put(34, 20, "KMDMDRrN")
    c.put(35, 21, "KMDNRrN")
    # ---------------- cowl (maroon scarf) ----------------
    c.put(25, 22, "KcCCcK")
    c.put(26, 17, "KcCCCCCCCCCCCCK")
    c.put(27, 16, "KccCCCCCCcCCCCCvK")
    c.put(28, 19, "KcCCCCCCcCCvK")
    c.put(29, 24, "KcCCcCCvK")
    c.put(30, 25, "KcCCvK")
    # ---------------- helmet + face ----------------
    warrior_head(c)
    # ---------------- right pauldron (sword arm shoulder) ----------------
    c.put(27, 27, "KHLLMK")
    c.put(28, 26, "KHHLLMDK")
    c.put(29, 27, "KLLMMDK")
    c.put(30, 28, "KMDDK")


def _warrior_attack_fist(c: Canvas, x: int, y: int):
    """握剑的肤色手掌（3 行 x 5 列），左上角 (x,y)。"""
    c.put(y, x, "KSSsK")
    c.put(y + 1, x, "KSssK")
    c.put(y + 2, x, "KsssK")


def warrior_attack_raise_right() -> Canvas:
    """攻击第 1 帧：举剑蓄力 — 宽站姿，右手向前竖起长剑，盾牌护在身侧。"""
    c = Canvas()
    _warrior_attack_cape(c, 1)
    _warrior_attack_legs(c, 1)
    _warrior_attack_core(c)
    draw_shield(c, ATTACK_SHIELD_CX, ATTACK_SHIELD_CY, ATTACK_SHIELD_R)
    # arm: shoulder -> forward-right to the hilt (fist at 34.5, 24.5)
    for y, x, s in [
        (29, 28, "KbBBK"),
        (28, 29, "KbBBK"),
        (27, 30, "KbBBK"),
        (26, 31, "KbBBK"),
        (25, 31, "KbBBK"),
    ]:
        c.put(y, x, s)
    draw_warrior_sword(c, 34.5, 24.5, -90.0)
    _warrior_attack_fist(c, 32, 23)
    return c


def draw_slash_crescent(c: Canvas):
    """身前竖向银白月牙斩击轨迹（第 2 帧）：圆心在角色胸口附近，弧段只落在身体前方（右侧），
    自头顶前方扫向剑尖；左朝向由 build_sheet 精确镜像。"""
    cx, cy = 24.0, 26.5
    r_mid = 17.5
    a_start, a_end = -62.0, 40.0   # 上端在头顶前方 -> 弧腹在正前方 -> 下端收向剑尖
    max_thick = 4.4
    steps = int(abs(a_start - a_end) * 1.9) + 1
    for k in range(steps):
        t = k / (steps - 1)
        a = math.radians(a_start + (a_end - a_start) * t)
        taper = math.sin(math.pi * min(1.0, t ** 0.85)) ** 0.85
        thick = 0.8 + (max_thick - 0.8) * taper
        n = int(round(thick * 2)) + 1
        for j in range(n + 1):
            off = -thick / 2 + thick * j / n
            r = r_mid + off
            x = int(round(cx + math.cos(a) * r))
            y = int(round(cy + math.sin(a) * r))
            if not (0 <= x < FRAME and 0 <= y < FRAME):
                continue
            rel = off / max(thick / 2, 0.01)   # -1 内缘 .. +1 外缘
            if rel < -0.55:
                ch = "Y"
            elif rel < 0.35:
                ch = "Y" if thick > 2.2 else "y"
            elif rel < 0.72:
                ch = "y"
            else:
                ch = "z"
            c.px(x, y, ch)


def warrior_attack_swing_right() -> Canvas:
    """攻击第 2 帧：挥剑下劈 — 弓步前压，长剑扫向右前下方，带大幅银白月牙。"""
    c = Canvas()
    draw_slash_crescent(c)
    _warrior_attack_cape(c, 2)
    _warrior_attack_legs(c, 2)
    _warrior_attack_core(c)
    draw_shield(c, ATTACK_SHIELD_CX, ATTACK_SHIELD_CY, ATTACK_SHIELD_R)
    # arm: shoulder -> forward-down to the hilt (fist at 31.5, 28.0)
    for y, x, s in [
        (30, 27, "KbBBK"),
        (29, 28, "KbBBK"),
        (28, 29, "KbBBK"),
        (27, 30, "KbBBK"),
        (26, 31, "KbBBK"),
    ]:
        c.put(y, x, s)
    draw_warrior_sword(c, 31.5, 28.0, 30.0)
    _warrior_attack_fist(c, 30, 27)
    return c


def warrior_attack_recover_right() -> Canvas:
    """攻击第 3 帧：收势 — 长剑平举指向正前方（右），盾牌仍在身侧。"""
    c = Canvas()
    _warrior_attack_cape(c, 3)
    _warrior_attack_legs(c, 3)
    _warrior_attack_core(c)
    draw_shield(c, ATTACK_SHIELD_CX, ATTACK_SHIELD_CY, ATTACK_SHIELD_R)
    # arm: shoulder -> forward-down to the hilt (fist at 30.5, 30.5)
    for y, x, s in [
        (27, 27, "KbBBK"),
        (28, 28, "KbBBK"),
        (29, 28, "KbBBK"),
    ]:
        c.put(y, x, s)
    draw_warrior_sword(c, 30.5, 30.5, 0.0)
    _warrior_attack_fist(c, 29, 29)
    return c


def warrior_attack_right() -> Canvas:
    # 兼容旧调用：返回第 1 帧（举剑）。
    return warrior_attack_raise_right()


# ============================================================================
# RANGER (游侠)
# ============================================================================
def ranger_head(c: Canvas):
    """Green hood + face block shared by ranger poses (x15..31, y13..26)."""
    c.put(13, 20, "KKGGgK")
    c.put(14, 18, "KKGGGggHHK")
    c.put(15, 17, "KGGGgggHHHHK")
    c.put(16, 16, "KGGggggHHHHhhK")
    c.put(17, 16, "KGgggHHHHHhhhK")
    c.put(18, 15, "KggHHHrRRRRrRrHhK")
    c.put(19, 15, "KggHHJrrRdRrRRghK")
    c.put(20, 15, "KggHhJRrRSSSSSghK")
    c.put(21, 15, "KgHHhJSEESSEEsghK")
    c.put(22, 15, "KgHhhJsEEsSEEsghK")
    c.put(23, 15, "KghhhJsSSSSSssghK")
    c.put(24, 16, "KghJJJsSSSssgghK")
    c.put(25, 17, "KggghHHHHHHhhgK")
    c.put(26, 16, "KggghHHHHHHHHhhgK")


def ranger_quiver(c: Canvas):
    """Quiver + green-fletched arrows peeking behind the back-left shoulder."""
    # arrow shafts
    for x, y in [(14, 21), (13, 20), (12, 19), (11, 18),
                 (15, 21), (15, 19), (14, 17),
                 (17, 21), (17, 19), (16, 17)]:
        c.px(x, y, "A")
    # fletching leaves (three arrow feathers tilted up-left)
    fletch = [
        (9, 15, "V"), (10, 14, "V"), (10, 15, "V"), (11, 15, "v"),
        (9, 16, "v"), (10, 16, "v"), (11, 16, "f"), (11, 17, "f"),
        (12, 13, "V"), (13, 12, "V"), (13, 13, "V"), (14, 13, "v"),
        (12, 14, "v"), (13, 14, "v"), (14, 14, "v"), (14, 15, "f"), (15, 15, "f"),
        (15, 12, "v"), (16, 11, "V"), (16, 12, "V"), (17, 12, "v"),
        (15, 13, "v"), (16, 13, "v"), (17, 13, "v"), (18, 13, "f"), (17, 14, "f"),
    ]
    for x, y, ch in fletch:
        if c.g[y][x] == ".":
            c.px(x, y, ch)
    # quiver body
    c.put(22, 14, "KmmK")
    c.put(23, 13, "KLllK")
    c.put(24, 13, "KLllK")
    c.put(25, 13, "KLllK")
    c.put(26, 14, "KLllK")
    c.put(27, 14, "KLllK")
    c.put(28, 15, "KlmK")
    c.put(29, 15, "KK")


def ranger_torso(c: Canvas, skip_tip: bool = False):
    """Chest tunic with X leather straps, belt with silver buckle, pouch, skirt."""
    # chest x21..29
    c.put(26, 21, "CCcCCCcCC"[:9])
    c.put(27, 21, "CLCcCCcLC")
    c.put(28, 21, "CCLCcCLcC")
    c.put(29, 21, "cCCLllCCc")
    c.put(30, 21, "ccCLlCCcc")
    c.put(31, 20, "cClCLlCcc")
    # belt + buckle
    c.put(32, 19, "KLlLMNMlLlK")
    # skirt: green flaps + cream center panel
    c.put(33, 19, "KgHlCCcHghK")
    c.put(34, 19, "KghlCCcHhK")
    c.put(35, 20, "KghlCCcHK")
    c.put(36, 21, "KghCCcK")
    if not skip_tip:
        c.put(37, 23, "KcK")
    # hip pouch (back side)
    c.put(32, 18, "Klm")
    c.put(33, 18, "KLl")
    c.put(34, 18, "Klm")
    c.put(35, 18, "Kmm")


def ranger_mantle(c: Canvas):
    """Short green shoulder mantle with pointed hems."""
    c.put(27, 14, "KggghHhK")
    c.put(27, 29, "KghK")
    c.put(28, 14, "KggHhhK")
    c.put(28, 29, "KghK")
    c.put(29, 15, "KggHhK")
    c.put(30, 16, "KgHhK")
    c.put(31, 17, "KhK")


def draw_ranger_bow_stand(c: Canvas):
    """Standing bow held at front-right, tilted, string on the outer side."""
    limb = [
        (38, 22), (37, 23), (37, 24), (36, 25), (36, 26), (35, 27), (35, 28),
        (34, 29), (34, 30), (34, 31), (33, 32), (33, 33), (33, 34), (33, 35),
        (33, 36), (33, 37),
    ]
    # tips
    c.px(38, 21, "K"); c.px(39, 22, "K"); c.px(37, 21, "w")
    c.px(32, 37, "K"); c.px(33, 38, "K"); c.px(32, 38, "K")
    for i, (x, y) in enumerate(limb):
        c.px(x - 1, y, "K")
        c.px(x, y, "w" if i < 6 else "o")
    # grip wrap
    for y, ch in [(29, "M"), (30, "N"), (31, "M")]:
        c.px(34, y, ch)
    # string: chord from top tip (38,22) to bottom tip (33,37)
    for y in range(22, 38):
        t = (y - 22) / 15
        x = round(38 + (33 - 38) * t)
        if c.g[y][x] == ".":
            c.px(x, y, "Y")
    # arrowhead peeking below the hand
    c.put(35, 36, "NMK")
    c.put(36, 36, "X")


def _ranger_right_pose(walk_phase: int = 0) -> Canvas:
    """walk_phase: 0=站立, 1=左脚在前, 2=过渡, 3=右脚在前."""
    c = Canvas()
    cape_sway = {0: 0, 1: -1, 2: 0, 3: 1}[walk_phase]
    # ---------------- long cape (behind, flowing left) ----------------
    for y, x, s in [
        (28, 14, "KggHh"),
        (29, 12, "KgggHh"),
        (30, 11, "KggHHh"),
        (31, 11, "KggHHhT"),
        (32, 10, "KggHHtTt"),
        (33, 10, "KggHhTtT"),
        (34, 10, "KggHhTtu"),
        (35, 10, "KggHTtu"),
        (36, 11, "KgHTtu"),
        (37, 11, "KHHt"),
        (38, 12, "Kt"),
    ]:
        c.put(y, x + (cape_sway if y >= 33 else 0), s)
    ranger_quiver(c)
    # ---------------- legs + boots ----------------
    if walk_phase == 0:
        c.put(35, 20, "KPPpK")
        c.put(35, 26, "KPPpK")
        c.put(36, 20, "KPPpK")
        c.put(36, 26, "KPPpK")
        c.put(37, 19, "KBbbK")
        c.put(37, 26, "KBbbK")
        c.put(38, 18, "KBbbbK")
        c.put(38, 26, "KBbbbK")
        c.put(39, 18, "KbbbbK")
        c.put(39, 26, "KbbbbK")
        c.put(40, 18, "KnnnnK")
        c.put(40, 26, "KnnnnK")
    else:
        ranger_walk_legs(c, walk_phase)
    ranger_torso(c, skip_tip=(walk_phase == 2))
    # ---------------- back arm (hanging at left side) ----------------
    c.put(28, 15, "KcCK")
    c.put(29, 15, "KcCK")
    c.put(30, 14, "KLllK")
    c.put(31, 14, "KLlmK")
    c.put(32, 15, "KlmK")
    c.put(33, 15, "KmmK")
    ranger_mantle(c)
    # ---------------- hood + face ----------------
    ranger_head(c)
    # ---------------- front arm reaching to bow ----------------
    c.put(27, 27, "KcCK")
    c.put(28, 27, "KcCK")
    c.put(29, 28, "KcCCK")
    c.put(30, 29, "KLllK")
    c.put(31, 30, "KLllK")
    # ---------------- bow + gripping glove ----------------
    draw_ranger_bow_stand(c)
    c.put(31, 33, "KLl")
    c.put(32, 33, "Klm")
    c.put(33, 33, "Kmm")
    if walk_phase == 2:
        return shift_canvas(c, -2)
    return c


def ranger_stand_right() -> Canvas:
    return _ranger_right_pose(0)


def ranger_walk_right(phase: int) -> Canvas:
    return _ranger_right_pose(phase)


def ranger_walk_legs(c: Canvas, phase: int):
    """游侠三帧走路腿：远端左腿偏暗，近端右腿偏亮。"""
    if phase == 1:
        # 左脚在前
        c.put(34, 24, "KpppK")
        c.put(35, 24, "KpppK")
        c.put(36, 25, "KpppK")
        c.put(37, 26, "KBbbK")
        c.put(38, 26, "KbbbbbK")
        c.put(39, 26, "KbbbbbK")
        c.put(40, 26, "KnnnnnK")
        # near trailing (bright, heel lifted)
        c.put(34, 19, "KPPpK")
        c.put(35, 18, "KPPpK")
        c.put(36, 18, "KPpK")
        c.put(37, 16, "KBbbK")
        c.put(38, 15, "KBbbbK")
        c.put(39, 15, "KbbbbK")
        c.put(40, 17, "KnnnK")
        c.px(18, 39, "B")
    elif phase == 2:
        # 过渡：两脚合并并拢，整个角色上移 2px（腾空/上浮）
        c.put(35, 22, "KPPpK")
        c.put(36, 22, "KPPpK")
        c.put(37, 21, "KBbbbbBK")
        c.put(38, 20, "KBbbbbbbbK")
        c.put(39, 20, "KbbbbbbbbK")
        c.put(40, 20, "KnnnnnnnnK")
    else:
        # 右脚在前
        c.put(34, 18, "KpppK")
        c.put(35, 17, "KpppK")
        c.put(36, 16, "KpppK")
        c.put(37, 15, "KBbbK")
        c.put(38, 15, "KbbbbK")
        c.put(39, 15, "KbbbbK")
        c.put(40, 17, "KnnnK")
        # near forward (bright)
        c.put(34, 24, "KPPpK")
        c.put(35, 24, "KPPpK")
        c.put(36, 24, "KPPpK")
        c.put(37, 25, "KBbbK")
        c.put(38, 25, "KBbbbbK")
        c.put(39, 25, "KbbbbbK")
        c.put(40, 25, "KnnnnnK")


# ============================================================================
# RANGER 攻击三帧
# ============================================================================
def _pixel_line(c: Canvas, x0: int, y0: int, x1: int, y1: int, ch: str):
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(n + 1):
        x = int(round(x0 + (x1 - x0) * i / n))
        y = int(round(y0 + (y1 - y0) * i / n))
        c.px(x, y, ch)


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
    _pixel_line(c, 34, 16, 31, 35, "Y")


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
    c = Canvas()
    _ranger_attack_cape(c, 1)
    ranger_quiver(c)
    _ranger_attack_legs(c, 1)
    ranger_torso(c)
    ranger_mantle(c)
    ranger_head(c)
    draw_ranger_bow_attack(c)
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
    c = Canvas()
    _ranger_attack_cape(c, 2)
    ranger_quiver(c)
    _ranger_attack_legs(c, 2)
    ranger_torso(c)
    ranger_mantle(c)
    ranger_head(c)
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
    c = Canvas()
    _ranger_attack_cape(c, 3)
    ranger_quiver(c)
    _ranger_attack_legs(c, 3)
    ranger_torso(c)
    ranger_mantle(c)
    ranger_head(c)
    draw_ranger_bow_stand(c)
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

def ranger_attack_right() -> Canvas:
    # 兼容旧调用：返回第 1 帧（拉弓瞄准）。
    return ranger_attack1_aim_right()


def draw_ranger_bow_attack(c: Canvas):
    """Drawn bow at front-right: tilted, convex right, string pulled to the hand."""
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
    # grip wrap
    for y, ch in [(27, "N"), (28, "M"), (29, "N")]:
        c.px(33, y, ch)
    # string: top tip (34,15) -> draw hand (26,27) -> bottom tip (31,35)
    def line(x0, y0, x1, y1):
        n = max(abs(x1 - x0), abs(y1 - y0))
        for i in range(n + 1):
            x = round(x0 + (x1 - x0) * i / n)
            y = round(y0 + (y1 - y0) * i / n)
            c.px(x, y, "Y")
    line(34, 16, 26, 27)
    line(26, 27, 31, 35)



# ============================================================================
# MAGE (法师)
# ============================================================================
def mage_head(c: Canvas):
    """Wizard hat + hair + face block shared by mage poses (x12..36, y14..29)."""
    # ---------------- hair + face (drawn first; hat brim covers forehead) ----------------
    c.put(22, 20, "KhhhhhhhhhK")
    c.put(23, 20, "KhhHhhhjjhhK")
    c.put(24, 19, "KhhhSSSSSSSjK")
    c.put(25, 19, "KhssEESSEEssK")
    c.put(26, 19, "KhssEESSEEssK")
    c.put(27, 20, "KhssSSSSsssK")
    c.put(28, 22, "KssSSssK")
    # ---------------- brim (wide blue crescent, low-left to high-right) ----------------
    brim_rows = [
        (17, 30, "KbBBK"),
        (18, 27, "KbBBBBcK"),
        (19, 24, "KbbBBBBBBbcK"),
        (20, 21, "KmmbbbbBBBBBcK"),
        (21, 18, "KnnmmbbbbbbBBBBbK"),
        (22, 15, "KnnmmmmbbbbbbbbbmmnK"),
        (23, 13, "KnnmmmmmbbbbbbbbmmnK"),
        (24, 12, "KnnmmmmmmmbbbbmnnK"),
        (25, 12, "KnnmmmmnK"),
        (26, 13, "KnnnnnK"),
        (27, 14, "KnnK"),
    ]
    for y, x, txt in brim_rows:
        c.put(y, x, txt)
    for x, y, ch in [(11, 24, "K"), (11, 25, "K"), (12, 26, "K"), (13, 27, "K"),
                     (20, 27, "K"),
                     (32, 22, "n"), (35, 21, "K"), (35, 19, "K"), (36, 18, "K")]:
        c.px(x, y, ch)
    # cream piping on the top-right edge of the brim
    for x, y, ch in [(31, 17, "c"), (32, 17, "c"), (33, 18, "c"), (34, 18, "c"),
                     (35, 19, "g"), (35, 20, "u"), (32, 20, "g")]:
        c.px(x, y, ch)
    # ---------------- crown (cream cone, peak leaning left, bent tip) ----------------
    crown_rows = [
        (14, 20, "KcK"),
        (15, 19, "KcCcK"),
        (16, 18, "KcCCccK"),
        (17, 17, "KcCCcCccsK"),
        (18, 16, "KcCCcCCccsK"),
        (19, 16, "KcCCcCCccsscK"),
        (20, 16, "KccCCcCCccsssK"),
        (21, 16, "KccCccCcccsssdK"),
    ]
    for y, x, txt in crown_rows:
        c.put(y, x, txt)
    # bent tip fold (drooping left over the brim)
    for x, y, ch in [(15, 17, "K"), (16, 17, "s"),
                     (14, 18, "K"), (15, 18, "s"), (16, 18, "d"),
                     (13, 19, "K"), (14, 19, "s"), (15, 19, "s"),
                     (13, 20, "K"), (14, 20, "d"), (15, 20, "d"),
                     (13, 21, "K"), (14, 21, "d"), (15, 21, "K")]:
        c.px(x, y, ch)
    # gold band along the crown base
    for x, y, ch in [(18, 21, "Y"), (19, 21, "G"), (20, 20, "Y"), (21, 20, "G"), (22, 20, "g"),
                     (23, 19, "Y"), (24, 19, "G"), (25, 19, "g"), (26, 18, "Y"), (27, 18, "G"),
                     (28, 18, "g"), (29, 19, "g")]:
        c.px(x, y, ch)
    # gold four-point star ornament (center 18,21)
    for x, y, ch in [(18, 19, "Y"), (18, 20, "Y"), (18, 21, "G"), (18, 22, "Y"), (18, 23, "g"),
                     (16, 21, "g"), (17, 21, "Y"), (19, 21, "Y"), (20, 21, "g")]:
        c.px(x, y, ch)


def draw_mage_star(c: Canvas, cx: int, cy: int, big: bool = True):
    """Four-point gold star sparkle centered at (cx,cy)."""
    if big:
        for dx, dy, ch in [(0, -2, "g"), (0, -1, "Y"), (-2, 0, "g"), (-1, 0, "Y"), (0, 0, "G"),
                           (1, 0, "Y"), (2, 0, "g"), (0, 1, "Y"), (0, 2, "g"),
                           (-1, -1, "g"), (1, -1, "g"), (-1, 1, "g"), (1, 1, "u")]:
            c.px(cx + dx, cy + dy, ch)
    else:
        for dx, dy, ch in [(0, -1, "Y"), (-1, 0, "Y"), (0, 0, "G"), (1, 0, "g"), (0, 1, "g")]:
            c.px(cx + dx, cy + dy, ch)


def mage_cowl(c: Canvas):
    """Blue cowl/shawl around the neck/shoulders with a gold star clasp."""
    c.put(26, 20, "KbbmbbbbmbbK")
    c.put(27, 18, "KbbmmbbbbmmbbK")
    c.put(28, 17, "KbbmmbbbbbmmbbK")
    c.put(29, 18, "KbmmbbbbbbmmbK")
    c.put(30, 19, "KbbmmbbbbmmbbK")
    c.put(31, 21, "KbmmYYmmbK")
    # gold four-point star clasp at chest center (25,29)
    for dx, dy, ch in [(0, -2, "g"), (0, -1, "Y"), (-1, 0, "Y"), (0, 0, "G"), (1, 0, "Y"),
                       (0, 1, "Y"), (0, 2, "g"), (-1, -1, "g"), (1, -1, "g")]:
        c.px(25 + dx, 29 + dy, ch)


def mage_scarf_tails(c: Canvas):
    """Purple scarf streamers flying back-left, ending in a gold star."""
    for x, y, ch in [(20, 27, "p"), (19, 27, "P"), (18, 28, "P"), (17, 28, "p"),
                     (16, 29, "P"), (15, 29, "p"), (14, 30, "P"), (13, 30, "p"),
                     (19, 29, "q"), (18, 29, "q"), (17, 30, "p"), (16, 30, "q"),
                     (15, 31, "p"), (14, 31, "q"), (13, 31, "q"), (18, 30, "Q")]:
        c.px(x, y, ch)
    draw_mage_star(c, 12, 30, big=True)


def mage_robe(c: Canvas):
    """Blue robe: torso, belt + pouch, flared skirt with cream panel and gold hem."""
    c.put(29, 21, "bbmBmbb")
    c.put(30, 21, "bmbBmbb")
    c.put(31, 21, "bmbYmbn")
    # belt + gold buckle
    c.put(32, 19, "KLlllYGlllK")
    # pouch + white cloth on left hip
    c.put(31, 18, "KCC")
    c.put(32, 17, "KLl")
    c.put(33, 17, "KLl")
    c.put(34, 17, "Klm")
    c.put(35, 18, "Kmm")
    # skirt y33..38
    c.put(33, 19, "KbbmgccmbnK")
    c.put(34, 18, "KbbmgccgmbnK")
    c.put(35, 17, "KbbmgcccgmbbnK")
    c.put(36, 17, "KbbmgcCcgmbbK")
    c.put(37, 16, "KbbmgcccgmmbbK")
    c.put(38, 17, "KbnmggYggmmnK")


def mage_shoes(c: Canvas, phase: int):
    """法师鞋子：phase 0=站立, 1=左脚在前, 2=过渡, 3=右脚在前。"""
    if phase == 0:
        c.put(39, 21, "KnnnK")
        c.put(39, 26, "KnnnK")
        c.put(40, 21, "KoooK")
        c.put(40, 26, "KoooK")
    elif phase == 1:
        # 远端左鞋向前迈出
        c.put(39, 27, "KnnnnK")
        c.put(40, 27, "KooooK")
        # 近端右鞋在后、脚跟抬起
        c.put(39, 16, "KnnnnK")
        c.put(40, 18, "KoooK")
    elif phase == 2:
        # 过渡：两鞋合并并拢，整个角色上移 2px（腾空/上浮）
        c.put(39, 21, "KnnnnnnK")
        c.put(40, 21, "KooooooK")
    else:
        # 远端左鞋在后、脚跟抬起
        c.put(39, 16, "KnnnnK")
        c.put(40, 18, "KoooK")
        # 近端右鞋向前迈出
        c.put(39, 27, "KnnnnK")
        c.put(40, 27, "KooooK")


def draw_orb(c: Canvas, cx: int, cy: int, r: float):
    """Glowing blue/purple orb with bright highlight."""
    for y in range(cy - 4, cy + 5):
        for x in range(cx - 4, cx + 5):
            dx, dy = x - cx, y - cy
            d = math.sqrt(dx * dx + dy * dy)
            if d > r:
                continue
            if dx + dy <= -2 and d > r - 1.6:
                ch = "1"
            elif dx + dy <= -1 and d > r - 1.4:
                ch = "2"
            elif dx + dy >= 2:
                ch = "5"
            elif dx - dy >= 2:
                ch = "4"
            else:
                ch = "3"
            if dx + dy > 2 and d > r - 0.8:
                ch = "6"
            if dx == -1 and dy == -1 and r >= 2.2:
                ch = "0"
            if dx + dy < -2 and (dx == 0 or dy == 0) and r >= 2.2:
                ch = "0"
            c.px(x, y, ch)


def _mage_right_pose(walk_phase: int = 0) -> Canvas:
    """walk_phase: 0=站立, 1=左脚在前, 2=过渡, 3=右脚在前."""
    c = Canvas()
    tail_sway = {0: 0, 1: -1, 2: 0, 3: 1}[walk_phase]
    # ---------------- purple scarf tails ----------------
    mage_scarf_tails(c)
    # ---------------- robe back tail (dark lining, lower-left) ----------------
    for y, x, s in [
        (33, 17, "KrrR"),
        (34, 15, "KrRRr"),
        (35, 14, "KrRRr"),
        (36, 13, "KRRrr"),
        (37, 13, "KrRrK"),
        (38, 14, "KRK"),
    ]:
        c.put(y, x + (tail_sway if y >= 35 else 0), s)
    # ---------------- robe + shoes ----------------
    mage_robe(c)
    mage_shoes(c, walk_phase)
    # ---------------- back arm (cream sleeve, purple cuff, hand) ----------------
    c.put(29, 17, "KcCK")
    c.put(30, 17, "KcCCK")
    c.put(31, 17, "KpPqK")
    c.put(32, 18, "KSSK")
    # ---------------- cowl + head ----------------
    mage_cowl(c)
    mage_head(c)
    # ---------------- front sleeve + cuff ----------------
    c.put(28, 28, "KcCK")
    c.put(29, 29, "KcCCK")
    c.put(30, 30, "KpPYqK")
    # ---------------- staff + gripping hand ----------------
    draw_mage_staff_stand(c)
    c.put(30, 33, "KSS")
    c.put(31, 33, "KSs")
    if walk_phase == 2:
        return shift_canvas(c, -2)
    return c


def mage_stand_right() -> Canvas:
    return _mage_right_pose(0)


def mage_walk_right(phase: int) -> Canvas:
    return _mage_right_pose(phase)


def draw_mage_staff_stand(c: Canvas):
    pts = [(31, 38), (32, 37), (32, 36), (33, 35), (33, 34), (34, 33), (34, 32),
           (35, 31), (35, 30), (36, 29), (36, 28), (37, 27)]
    for i, (x, y) in enumerate(pts):
        c.px(x - 1, y, "K")
        c.px(x, y, "W" if i % 2 == 0 else "O")
    c.px(32, 38, "K")
    c.px(30, 38, "K"); c.px(31, 39, "K")
    # gold head curls (spiral mount)
    head = [
        (37, 26, "u"), (38, 26, "g"), (36, 27, "g"), (37, 27, "Y"), (38, 27, "g"), (39, 27, "u"),
        (36, 25, "u"), (37, 25, "G"), (38, 25, "Y"), (39, 25, "g"),
        (37, 24, "g"), (38, 24, "Y"), (39, 24, "g"), (40, 24, "g"),
        (36, 24, "u"), (35, 26, "u"), (35, 27, "g"),
        (37, 28, "u"), (38, 28, "g"),
    ]
    for x, y, ch in head:
        c.px(x, y, ch)
    draw_orb(c, 41, 22, 2.4)
    prongs = [(40, 18, "g"), (40, 19, "Y"), (41, 19, "G"), (43, 20, "Y"), (44, 21, "g"),
              (43, 24, "g"), (42, 25, "Y"), (40, 25, "g"), (39, 21, "Y"), (39, 20, "g"),
              (41, 17, "G"), (42, 18, "g"), (44, 22, "u")]
    for x, y, ch in prongs:
        c.px(x, y, ch)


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
        mage_shoes(c, 0)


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
        draw_mage_star(c, 11, 29, big=True)
        draw_mage_star(c, 12, 32, big=False)
    elif frame == 1:
        pts = [(20, 27, "p"), (19, 28, "P"), (18, 28, "p"), (17, 29, "P"), (16, 29, "p"),
               (15, 30, "P"), (14, 30, "p"), (13, 31, "p"),
               (18, 30, "q"), (17, 30, "q"), (16, 31, "p"), (15, 31, "q"), (14, 31, "q"), (18, 31, "Q")]
        for x, y, ch in pts:
            c.px(x, y, ch)
        draw_mage_star(c, 12, 31, big=True)
    else:
        mage_scarf_tails(c)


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
    draw_orb(c, orb_x, orb_y, 2.5)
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
    draw_mage_star(c, cx + 5, cy + 5, big=False)
    draw_mage_star(c, cx - 4, cy + 6, big=False)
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
    c = Canvas()
    _mage_attack_scarf(c, 1)
    _mage_attack_robe_back(c, 1)
    _mage_attack_legs(c, 1)
    mage_robe(c)
    c.put(39, 20, "KnnnK"); c.put(39, 26, "KnnnK")
    c.put(40, 20, "KoooK"); c.put(40, 26, "KoooK")
    mage_cowl(c)
    mage_head(c)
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
    c = Canvas()
    _mage_attack_scarf(c, 2)
    _mage_attack_robe_back(c, 2)
    _mage_attack_legs(c, 2)
    mage_robe(c)
    c.put(37, 17, "KnnK"); c.put(37, 27, "KnnK")
    c.put(38, 17, "KnnnK"); c.put(38, 26, "KnnnK")
    c.put(39, 16, "KoooK"); c.put(39, 27, "KoooK")
    mage_cowl(c)
    mage_head(c)
    # 前伸袖子
    c.put(27, 28, "KcCCK")
    c.put(28, 29, "KcCCCK")
    c.put(29, 30, "KpPPYK")
    c.put(30, 31, "KpqYqK")
    # 身前冲击弧
    _draw_burst_arcs(c, 30.0, 26.0)
    # 前指法杖 + 宝珠
    draw_mage_staff_attack(c)
    draw_mage_star(c, 39, 19, big=True)
    draw_mage_star(c, 40, 32, big=True)
    draw_mage_star(c, 45, 17, big=False)
    draw_mage_star(c, 45, 35, big=False)
    c.px(43, 16, "8"); c.px(46, 18, "x"); c.px(46, 34, "x"); c.px(43, 36, "8")
    c.put(27, 34, "KSS")
    c.put(28, 34, "KSs")
    return c


def mage_attack3_recover_right():
    """第 3 帧：收势平杖 — 法杖收回身侧，残余光环在身前消散。"""
    c = mage_stand_right()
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
    draw_mage_star(c, 45, 17, big=False)
    c.px(46, 25, "x"); c.px(45, 28, "g")
    return c

def mage_attack_right() -> Canvas:
    # 兼容旧调用：返回第 1 帧（举杖聚能）。
    return mage_attack1_charge_right()


def draw_mage_staff_attack(c: Canvas):
    pts = [(32, 31), (33, 31), (34, 30), (35, 30), (36, 29), (37, 29)]
    for i, (x, y) in enumerate(pts):
        c.px(x, y - 1, "K")
        c.px(x, y, "W" if i % 2 == 0 else "O")
        c.px(x, y + 1, "X")
    head = [
        (36, 27, "u"), (36, 28, "g"), (36, 29, "u"), (37, 26, "g"), (37, 27, "Y"), (37, 28, "g"),
        (38, 26, "Y"), (38, 27, "G"), (38, 28, "Y"), (38, 29, "g"), (37, 29, "g"),
        (35, 28, "g"), (35, 29, "u"), (39, 27, "g"), (39, 28, "u"), (37, 30, "u"),
    ]
    for x, y, ch in head:
        c.px(x, y, ch)
    draw_orb(c, 41, 25, 2.7)
    prongs = [(40, 21, "g"), (40, 22, "Y"), (41, 21, "G"), (43, 22, "Y"), (44, 23, "g"),
              (43, 27, "g"), (42, 28, "Y"), (40, 28, "g"), (38, 24, "Y"), (38, 23, "g"),
              (41, 20, "G"), (42, 21, "g"), (44, 25, "u"), (44, 26, "u"), (39, 27, "g")]
    for x, y, ch in prongs:
        c.px(x, y, ch)


def draw_magic_circle(c: Canvas, cx: float, cy: float):
    """Concentric gold/purple magic rings + sparkles centered on the orb."""
    rings = [
        (5.6, "p", 0.0), (4.8, "x", 0.35), (3.9, "Y", 0.15),
    ]
    for r, col, phase in rings:
        steps = int(math.tau * r * 1.4) + 1
        for k in range(steps):
            a = math.tau * k / steps
            x = int(round(cx + math.cos(a) * r))
            y = int(round(cy + math.sin(a) * r))
            if (k + int(phase * 10)) % 7 in (5, 6):
                continue
            if 0 <= x < FRAME and 0 <= y < FRAME and c.g[y][x] == ".":
                c.px(x, y, col)
    draw_mage_star(c, 41, 18, big=True)
    draw_mage_star(c, 41, 33, big=True)
    draw_mage_star(c, 47, 25, big=False)
    draw_mage_star(c, 37, 20, big=False)
    draw_mage_star(c, 37, 31, big=False)
    c.px(46, 20, "x"); c.px(46, 21, "p"); c.px(46, 31, "x"); c.px(47, 30, "p")
    c.px(36, 24, "Y"); c.px(36, 26, "g")


# ----------------------------------------------------------------------------
# Preview
# ----------------------------------------------------------------------------
def zoom_on_bg(im: Image.Image, scale: int, bg=(92, 104, 88, 255), grid=False) -> Image.Image:
    base = Image.new("RGBA", im.size, bg)
    base.alpha_composite(im)
    out = base.resize((im.width * scale, im.height * scale), Image.NEAREST)
    if grid:
        d = ImageDraw.Draw(out)
        for i in range(0, im.width + 1, 4):
            col = (255, 255, 255, 36) if i % 8 else (255, 230, 120, 80)
            d.line([(i * scale, 0), (i * scale, out.height)], fill=col)
        for j in range(0, im.height + 1, 4):
            col = (255, 255, 255, 36) if j % 8 else (255, 230, 120, 80)
            d.line([(0, j * scale), (out.width, j * scale)], fill=col)
    return out


CLASSES = [
    ("warrior", "战士", warrior_stand_right, [warrior_attack_raise_right, warrior_attack_swing_right, warrior_attack_recover_right], warrior_walk_right, WARRIOR),
    ("ranger", "游侠", ranger_stand_right, [ranger_attack1_aim_right, ranger_attack2_release_right, ranger_attack3_recover_right], ranger_walk_right, RANGER),
    ("mage", "法师", mage_stand_right, [mage_attack1_charge_right, mage_attack2_blast_right, mage_attack3_recover_right], mage_walk_right, MAGE),
]
FRAME_ORDER = [
    "stand_right", "stand_left", "attack_right", "attack_left",
    "walk_right_left_front", "walk_right_mid", "walk_right_right_front",
    "walk_left_left_front", "walk_left_mid", "walk_left_right_front",
    "idle_bob_right", "idle_bob_left",
    "attack2_right", "attack2_left",
    "attack3_right", "attack3_left",
]
PREVIEW_ORDER = [0, 10, 2, 12, 14, 4, 5, 6,
                 1, 11, 3, 13, 15, 7, 8, 9]


def build_sheet(cls):
    name, label, f_stand, f_attack_list, f_walk, pal = cls
    sr = f_stand().to_image(pal)
    sl = sr.transpose(Image.FLIP_LEFT_RIGHT)
    attack_frames = [fn().to_image(pal) for fn in f_attack_list]
    ar1 = attack_frames[0]
    al1 = ar1.transpose(Image.FLIP_LEFT_RIGHT)
    ar2 = attack_frames[1] if len(attack_frames) > 1 else ar1
    al2 = ar2.transpose(Image.FLIP_LEFT_RIGHT)
    ar3 = attack_frames[2] if len(attack_frames) > 2 else ar2
    al3 = ar3.transpose(Image.FLIP_LEFT_RIGHT)
    frames = [sr, sl, ar1, al1]
    walk_right = [f_walk(1).to_image(pal), f_walk(2).to_image(pal), f_walk(3).to_image(pal)]
    frames.extend(walk_right)
    frames.extend([im.transpose(Image.FLIP_LEFT_RIGHT) for im in walk_right])
    br = idle_bob_frame(sr)
    frames.extend([br, br.transpose(Image.FLIP_LEFT_RIGHT)])
    frames.extend([ar2, al2, ar3, al3])
    sheet = Image.new("RGBA", (FRAME * len(frames), FRAME), (0, 0, 0, 0))
    for i, im in enumerate(frames):
        sheet.alpha_composite(im, (i * FRAME, 0))
    return sheet


def build_preview(cls, sheet: Image.Image):
    """6x contact preview: 2 rows x 8 cols (右朝向一行 / 左朝向镜像一行)."""
    name, label, _, _, _, _ = cls
    scale = 6
    cell = FRAME * scale
    pad = 14
    cols, rows = 8, 2
    W = cell * cols + pad * (cols + 1)
    H = cell * rows + pad * (rows + 1)
    out = Image.new("RGBA", (W, H), (34, 38, 34, 255))
    for k, i in enumerate(PREVIEW_ORDER):
        c, r = k % cols, k // cols
        frame = sheet.crop((i * FRAME, 0, (i + 1) * FRAME, FRAME))
        bg = Image.new("RGBA", (FRAME, FRAME), (104, 116, 88, 255))
        bg.alpha_composite(frame)
        big = bg.resize((cell, cell), Image.NEAREST)
        out.alpha_composite(big, (pad + c * (cell + pad), pad + r * (cell + pad)))
    out.save(OUT / f"preview_{name}.png")


if __name__ == "__main__":
    import json
    manifest = {"frame_size": [FRAME, FRAME], "frames": FRAME_ORDER, "classes": {}}
    for cls in CLASSES:
        name, label, _, _, _, _ = cls
        sheet = build_sheet(cls)
        sheet.save(OUT / f"{name}_sheet.png")
        build_preview(cls, sheet)
        manifest["classes"][name] = {"label": label, "sheet": f"{name}_sheet.png", "frames": FRAME_ORDER}
        print(f"{name}: sheet {sheet.size}, preview_{name}.png")
    (OUT / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
