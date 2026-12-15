#!/usr/bin/env python3
"""Oath stele contract animation — concept keyframes + sheet.

480x270 native, 2x sheet, 4x hero. Pure pixel art made with pixelstudio.
Composition is a close-up push-in on the stele, not a full map screenshot.
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

SKILL = Path(r"C:/Users/Lenovo/.claude/skills/pixel-art-studio/scripts")
sys.path.insert(0, str(SKILL))
from pixelstudio import Sprite  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).resolve().parent
W, H = 480, 270

PALETTE = [
    "#20252b", "#2a333c", "#39434c", "#4f5b63", "#687171", "#87908a",
    "#3d4a34", "#55613f", "#6b7548", "#7f7b4a", "#8a8f55", "#a49b5f",
    "#6d5b40", "#8a7352", "#a68c63",
    "#223635", "#355046", "#4f6b57", "#4f6b4a",
    "#8a3f1f", "#c96b2e", "#e89b3c", "#f4c35a", "#ffe6a0", "#fff6d8",
    "#1a1814", "#e8dcc0",
]
DARK, INK, STONE_D, STONE, STONE_M, STONE_L = PALETTE[0:6]
GRASS_D, GRASS_D2, GRASS, GRASS_L, GRASS_H, GRASS_H2 = PALETTE[6:12]
DIRT_D, DIRT, DIRT_L = PALETTE[12:15]
TREE_D, TREE, TREE_L, MOSS = PALETTE[15:19]
OATH_D, OATH, OATH_L, GOLD, LIGHT, WHITE = PALETTE[19:25]
UI_BG, UI_TEXT = PALETTE[25:27]

PLAYER_SHEET = ROOT / "graphics/characters/player_animations.png"


def rgba(hex_color: str, alpha: int) -> tuple[int, int, int, int]:
    c = hex_color.lstrip("#")
    return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16), alpha)


def player_image(rim: str | None = None, scale: int = 2) -> Image.Image:
    sheet = Image.open(PLAYER_SHEET).convert("RGBA")
    frame = sheet.crop((0, 2 * 48, 48, 3 * 48))
    char = frame.crop((16, 12, 32, 32))
    char = char.resize((char.width * scale, char.height * scale), Image.NEAREST)
    if rim:
        alpha = char.split()[3].point(lambda a: 255 if a > 0 else 0)
        grown = alpha.filter(ImageFilter.MaxFilter(3))
        ring = ImageChops.subtract(grown, alpha)
        rim_img = Image.new("RGBA", char.size, rim)
        rim_img.putalpha(ring)
        out = Image.new("RGBA", char.size, (0, 0, 0, 0))
        out.alpha_composite(rim_img)
        out.alpha_composite(char)
        return out
    return char


# ---------------------------------------------------------------- world
def draw_grass(s: Sprite) -> None:
    s.clear(GRASS)
    s.noise(0, 0, W, H, GRASS_L, 0.10, 3)
    s.noise(0, 0, W, H, GRASS_D2, 0.08, 7)
    s.noise(0, 0, W, H, GRASS_H, 0.035, 11)


def draw_clearing(s: Sprite) -> None:
    # a broad dirt clearing under the stele, path entering from bottom-left
    s.polygon([(0, 246), (70, 230), (130, 218), (190, 210), (250, 206), (320, 206),
               (390, 212), (440, 226), (480, 240), (480, 270), (0, 270)], DIRT_D)
    s.polygon([(0, 250), (70, 234), (130, 222), (190, 214), (250, 211), (320, 211),
               (390, 217), (440, 231), (480, 245), (480, 270), (0, 270)], DIRT)
    s.noise(0, 204, W, H, DIRT_L, 0.055, 17)
    s.noise(0, 204, W, H, DIRT_D, 0.06, 23)
    for x, y, w, h in [(100, 244, 24, 9), (146, 232, 18, 7), (190, 224, 16, 6), (230, 218, 12, 5)]:
        s.ellipse(x - w // 2, y - h // 2, x + w // 2, y + h // 2, STONE_D, fill=True)
        s.ellipse(x - w // 2 + 1, y - h // 2 + 1, x + w // 2 - 1, y + h // 2 - 1, STONE, fill=True)


def draw_platform(s: Sprite) -> None:
    s.ellipse(228, 194, 372, 232, INK, fill=True)
    s.ellipse(232, 196, 368, 228, STONE_D, fill=True)
    s.ellipse(240, 198, 360, 224, STONE, fill=True)
    s.ellipse(252, 201, 348, 219, STONE_M, fill=True)
    s.ellipse(268, 205, 332, 215, STONE_L, fill=True)
    s.line(250, 214, 272, 217, STONE_D)
    s.line(330, 211, 352, 208, STONE_D)
    s.noise(252, 202, 348, 220, MOSS, 0.07, 31)


def draw_stele(s: Sprite, lit: bool) -> None:
    # base
    s.rect(266, 208, 334, 222, INK)
    s.rect(269, 208, 331, 219, STONE_D)
    s.rect(272, 208, 328, 215, STONE)
    s.rect(275, 208, 325, 212, STONE_M)
    # slab outline + body
    s.rect(274, 124, 326, 211, INK)
    s.rect(277, 127, 323, 211, STONE_M)
    s.rect(277, 127, 284, 211, STONE_L)
    s.rect(316, 127, 323, 211, STONE_D)
    s.rect(277, 127, 323, 130, STONE)
    s.line(277, 127, 299, 118, STONE_L)
    s.line(299, 118, 323, 127, STONE_M)
    s.line(277, 128, 323, 128, STONE)
    # age marks
    s.line(284, 142, 290, 145, STONE_D)
    s.line(310, 194, 316, 191, STONE_D)
    s.line(282, 180, 287, 178, STONE_D)
    s.noise(280, 132, 320, 208, STONE_L, 0.028, 41)
    s.noise(280, 132, 320, 208, STONE_D, 0.035, 43)
    # rune
    cx, cy = 300, 164
    if lit:
        s.circle(cx, cy, 14, OATH_D, fill=True)
        s.circle(cx, cy, 11, OATH_L, fill=True)
        s.circle(cx, cy, 7, GOLD, fill=True)
        s.circle(cx, cy, 3, LIGHT, fill=True)
        s.line(cx - 11, cy, cx + 11, cy, LIGHT)
        s.line(cx, cy - 11, cx, cy + 11, LIGHT)
    else:
        s.circle(cx, cy, 14, INK, fill=True)
        s.circle(cx, cy, 11, DARK, fill=True)
        s.circle(cx, cy, 7, STONE_D, fill=True)
        s.line(cx - 11, cy, cx + 11, cy, INK)
        s.line(cx, cy - 11, cx, cy + 11, INK)


def draw_tree(s: Sprite, x: int, y: int, r: int, seed: int) -> None:
    rng = random.Random(seed)
    trunk_top = y + r // 3
    if y >= 36:  # canopy trees at the very top hide their trunks
        for i in range(max(5, r // 2)):
            h = trunk_top + i
            if h < H:
                s.line(x - 2, trunk_top, x - 2, h, STONE_D)
                s.line(x - 1, trunk_top, x - 1, h, STONE_L if i % 3 else STONE_M)
                s.line(x, trunk_top, x, h, STONE_D)
    for i in range(6):
        ox = rng.randint(-r // 2, r // 2)
        oy = rng.randint(-r // 2, r // 4)
        rr = rng.randint(max(6, r // 3), max(8, r // 2))
        s.ellipse(x + ox - rr, y + oy - rr, x + ox + rr, y + oy + rr, TREE_D, fill=True)
    for i in range(5):
        ox = rng.randint(-r // 3, r // 3)
        oy = rng.randint(-r // 2, 0)
        rr = rng.randint(max(4, r // 4), max(5, r // 3))
        s.ellipse(x + ox - rr, y + oy - rr, x + ox + rr, y + oy + rr, TREE, fill=True)
    for i in range(3):
        ox = rng.randint(-r // 4, r // 4)
        oy = rng.randint(-r // 2, -1)
        rr = max(2, r // 6)
        s.ellipse(x + ox - rr, y + oy - rr, x + ox + rr, y + oy + rr, TREE_L, fill=True)


def draw_lantern(s: Sprite, x: int, y: int, lit: bool) -> None:
    s.rect(x - 1, y + 6, x + 1, y + 20, INK)
    s.rect(x, y + 7, x, y + 19, STONE_D)
    s.rect(x - 5, y - 2, x + 5, y + 7, INK)
    s.rect(x - 4, y - 1, x + 4, y + 6, STONE)
    s.rect(x - 3, y, x + 3, y + 5, OATH_L if lit else INK)
    s.rect(x - 2, y + 1, x + 2, y + 4, LIGHT if lit else STONE_D)
    s.rect(x - 6, y - 4, x + 6, y - 2, STONE_D)
    s.rect(x - 4, y - 6, x + 4, y - 4, STONE_M)


def draw_border(s: Sprite) -> None:
    draw_tree(s, 20, 6, 54, 1)
    draw_tree(s, 92, -12, 62, 2)
    draw_tree(s, 166, 2, 46, 3)
    draw_tree(s, 232, -34, 82, 20)
    draw_tree(s, 300, -46, 92, 21)
    draw_tree(s, 362, -30, 70, 22)
    draw_tree(s, 388, -4, 54, 4)
    draw_tree(s, 450, 10, 64, 5)
    draw_tree(s, -4, 100, 44, 6)
    draw_tree(s, 2, 210, 38, 7)
    draw_tree(s, 476, 112, 50, 8)
    draw_tree(s, 470, 224, 42, 9)
    # mid-ground bushes fill the upper sides without touching the stele
    draw_tree(s, 118, 106, 28, 30)
    draw_tree(s, 62, 74, 24, 31)
    draw_tree(s, 364, 100, 30, 32)
    draw_tree(s, 418, 70, 26, 33)
    # low bushes / rocks
    for x, y, r, sd in [(54, 258, 14, 11), (120, 266, 12, 12), (372, 260, 14, 13), (430, 254, 12, 14)]:
        draw_tree(s, x, y, r, sd)
    for x, y, r in [(80, 226, 5), (402, 224, 6), (44, 178, 4), (438, 172, 5)]:
        s.ellipse(x - r, y - r, x + r, y + r, STONE_D, fill=True)
        s.ellipse(x - r + 1, y - r + 1, x + r, y + r - 1, STONE, fill=True)


def draw_grass_tufts(s: Sprite) -> None:
    rng = random.Random(77)
    for _ in range(60):
        x = rng.randint(8, 472)
        y = rng.randint(34, 266)
        if 200 < x < 340 and 100 < y < 230:
            continue
        c = GRASS_H if rng.random() < 0.5 else GRASS_H2
        s.line(x, y, x - 1, y - 4, c)
        s.line(x + 1, y, x + 3, y - 3, c)
        s.line(x, y - 1, x, y - 5, c)
    # a few autumn leaves, like the dusk baseline
    for _ in range(18):
        x = rng.randint(10, 470)
        y = rng.randint(40, 250)
        if 190 < x < 360 and 90 < y < 230:
            continue
        s.rect(x, y, x + 1, y, OATH if rng.random() < 0.6 else OATH_L)


BAYER4 = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def draw_vignette(s: Sprite) -> None:
    # Bayer-dithered edge shadow (no diagonal stripes)
    for y in range(H):
        for x in range(W):
            edge = min(x, y, W - 1 - x, H - 1 - y)
            if edge >= 30:
                continue
            limit = 7 if edge < 10 else (4 if edge < 20 else 2)
            if BAYER4[y % 4][x % 4] < limit:
                s.rect(x, y, x, y, rgba(DARK, 70))


def draw_base(s: Sprite, lit: bool) -> None:
    draw_grass(s)
    draw_clearing(s)
    draw_platform(s)
    draw_stele(s, lit)
    draw_border(s)
    draw_lantern(s, 174, 198, lit)
    draw_lantern(s, 404, 198, lit)
    draw_grass_tufts(s)
    draw_vignette(s)


# ---------------------------------------------------------------- effects
def draw_ring(s: Sprite, phase: int) -> None:
    cx, cy = 268, 226
    if phase >= 2:
        # warm stain on the ground first, then a readable double ring
        s.ellipse(cx - 104, cy - 30, cx + 104, cy + 30, rgba(OATH_L, 18), fill=True)
        alpha = 80 if phase == 2 else (110 if phase == 3 else 60)
        for k in range(4):
            c = GOLD if k % 2 == 0 else OATH_L
            s.ellipse(cx - 104 + k * 2, cy - 30 + k, cx + 104 - k * 2, cy + 30 - k,
                      rgba(c, alpha), fill=False)
        for i in range(16):
            a = math.tau * i / 16.0
            x = cx + math.cos(a) * 100
            y = cy + math.sin(a) * 28
            s.rect(int(x), int(y), int(x), int(y) + 3, LIGHT)
        for i in range(8):
            a = math.tau * i / 8.0 + math.pi / 8.0
            x = cx + math.cos(a) * 70
            y = cy + math.sin(a) * 21
            s.rect(int(x) - 1, int(y), int(x) + 1, int(y) + 1, GOLD)
    if phase >= 3:
        for i in range(10):
            a = math.tau * i / 10.0 + math.pi / 10.0
            x = cx + math.cos(a) * 40
            y = cy + math.sin(a) * 12
            s.rect(int(x), int(y), int(x) + 1, int(y) + 1, LIGHT)


def draw_glow(s: Sprite, phase: int) -> None:
    cx, cy = 300, 164
    if phase <= 1:
        return
    if phase == 2:
        bands = [(46, rgba(OATH, 24)), (34, rgba(OATH_L, 38)),
                 (22, rgba(GOLD, 54)), (13, rgba(LIGHT, 58))]
    elif phase == 3:
        bands = [(62, rgba(OATH, 30)), (46, rgba(OATH_L, 46)),
                 (32, rgba(GOLD, 66)), (18, rgba(LIGHT, 74))]
    else:
        bands = [(38, rgba(OATH, 20)), (26, rgba(OATH_L, 34)),
                 (16, rgba(GOLD, 46))]
    for r, c in bands:
        s.circle(cx, cy, r, c, fill=True)
    # keep the rune readable through the bloom
    s.circle(cx, cy, 14, rgba(INK, 170), fill=False)
    s.line(cx - 12, cy, cx + 12, cy, OATH_D)
    s.line(cx, cy - 12, cx, cy + 12, OATH_D)
    for dx, dy in [(-12, 0), (12, 0), (0, -12), (0, 12)]:
        s.rect(cx + dx, cy + dy, cx + dx, cy + dy, LIGHT)
    if phase >= 3:
        for i in range(14):
            a = math.tau * i / 14.0
            ln = 34 if i % 2 == 0 else 22
            s.line(cx + int(math.cos(a) * 18), cy + int(math.sin(a) * 18),
                   cx + int(math.cos(a) * ln), cy + int(math.sin(a) * ln), LIGHT)


def draw_embers(s: Sprite, phase: int) -> None:
    if phase <= 1:
        return
    rng = random.Random(90 + phase)
    count = 30 if phase == 2 else (72 if phase == 3 else 22)
    for i in range(count):
        x = rng.randint(252, 348)
        base_y = rng.randint(198, 218)
        rise = rng.randint(10, 90 if phase == 3 else 56)
        y = base_y - rise
        c = LIGHT if rng.random() < 0.25 else (GOLD if rng.random() < 0.55 else OATH_L)
        size = 2 if rng.random() < 0.25 else 1
        s.rect(x, y, x + size - 1, y + size - 1, c)
        if rng.random() < 0.45:
            s.rect(x, y, x, y - rng.randint(1, 4), OATH)


def draw_thread(s: Sprite, phase: int) -> None:
    if phase < 3:
        return
    p0 = (300, 164)
    p1 = (250, 150)
    p2 = (230, 152) if phase == 4 else (230, 196)
    steps = 36 if phase == 3 else 20
    color = GOLD if phase == 3 else OATH_L
    prev = None
    for i in range(steps + 1):
        t = i / steps
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t ** 2 * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t ** 2 * p2[1]
        cur = (int(round(x)), int(round(y)))
        if prev is not None and cur != prev:
            s.line(prev[0], prev[1], cur[0], cur[1], color)
        if phase == 3 and i % 12 == 0:
            s.rect(cur[0], cur[1], cur[0], cur[1], WHITE)
        prev = cur
    if phase == 3:
        s.circle(230, 196, 10, rgba(LIGHT, 140), fill=False)
        s.circle(230, 196, 5, rgba(GOLD, 170), fill=False)
        rng = random.Random(123)
        for i in range(18):
            t = rng.random()
            x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t ** 2 * p2[0]
            y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t ** 2 * p2[1]
            s.rect(int(x) + rng.randint(-5, 5), int(y) + rng.randint(-5, 5),
                   int(x) + rng.randint(-5, 5), int(y) + rng.randint(-5, 5), LIGHT)


def draw_sigil(s: Sprite, phase: int) -> None:
    if phase < 4:
        return
    cx, cy = 230, 152
    s.circle(cx, cy, 9, rgba(OATH_D, 150), fill=True)
    s.circle(cx, cy, 8, GOLD, fill=False)
    s.circle(cx, cy, 4, LIGHT, fill=False)
    s.line(cx - 6, cy, cx + 6, cy, GOLD)
    s.line(cx, cy - 6, cx, cy + 6, GOLD)
    s.rect(cx - 1, cy - 1, cx + 1, cy + 1, WHITE)
    s.rect(cx - 12, cy, cx - 9, cy + 1, OATH_L)
    s.rect(cx + 9, cy, cx + 12, cy + 1, OATH_L)


def draw_prompt(s: Sprite) -> None:
    x, y = 186, 236
    s.rect(x, y, x + 16, y + 18, INK)
    s.rect(x + 1, y + 1, x + 15, y + 17, UI_BG)
    s.rect(x + 2, y + 2, x + 14, y + 4, STONE_D)
    s.line(x + 5, y + 6, x + 11, y + 6, UI_TEXT)
    s.line(x + 5, y + 6, x + 5, y + 14, UI_TEXT)
    s.line(x + 5, y + 9, x + 10, y + 9, UI_TEXT)
    s.rect(x + 22, y + 5, x + 122, y + 15, INK)
    s.rect(x + 23, y + 6, x + 121, y + 14, UI_BG)
    s.rect(x + 26, y + 9, x + 112, y + 10, STONE_L)


def draw_notice(s: Sprite) -> None:
    s.rect(116, 14, 364, 42, INK)
    s.rect(119, 17, 361, 39, UI_BG)
    s.rect(121, 19, 359, 21, GOLD)
    s.rect(128, 25, 352, 27, STONE_L)
    s.rect(128, 31, 320, 33, STONE_L)
    # small oath sigil at the left of the banner
    s.rect(108, 20, 114, 34, OATH_L)
    s.rect(110, 22, 112, 32, GOLD)


# ---------------------------------------------------------------- frames
def make_frame(phase: int) -> Sprite:
    s = Sprite(W, H, palette=PALETTE)
    s.layer("bg")
    draw_base(s, phase >= 2)
    s.layer("ground_fx")
    draw_ring(s, phase)
    s.layer("player")
    s.ellipse(202, 208, 246, 222, rgba(DARK, 70), fill=True)
    rim = GOLD if phase == 3 else (OATH_L if phase == 4 else None)
    p = player_image(rim, scale=2)
    s._img().alpha_composite(p, (206, 174))
    s.layer("fx")
    draw_glow(s, phase)
    draw_embers(s, phase)
    draw_thread(s, phase)
    draw_sigil(s, phase)
    if phase == 1:
        draw_prompt(s)
    if phase == 4:
        draw_notice(s)
    return s


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    path = "C:/Windows/Fonts/msyhbd.ttc" if bold else "C:/Windows/Fonts/msyh.ttc"
    try:
        return ImageFont.truetype(path, size)
    except Exception:
        return ImageFont.load_default()


def build_sheet(images: list[Image.Image]) -> None:
    cap_h = 86
    head_h = 86
    panel_w, panel_h = W * 2, H * 2
    sheet_w = panel_w * 2
    sheet_h = head_h + (panel_h + cap_h) * 2 + 40
    bg = Image.new("RGB", (sheet_w, sheet_h), (23, 21, 18))
    d = ImageDraw.Draw(bg)
    d.text((30, 16), "誓火石碑 · 契约动画概念", font=font(34, True), fill=(240, 201, 135))
    d.text((30, 56), "480×270 基准 / 2× 展示 · 黄昏低饱和 · 镜头缓推近 · 选卡后播放契约动画 · 1 个 Light2D，粒子 ≤ 80",
           font=font(16), fill=(157, 143, 120))
    d.line((30, 80, sheet_w - 30, 80), fill=(58, 50, 40), width=2)

    captions = [
        ("① 靠近 · 交互", "石碑保持暗态，玩家走近后出现 [F] 点燃提示。"),
        ("② 点燃 · 0.0–0.5s", "符文由内向外亮起，地面契约圆环浮现，余烬上升。"),
        ("③ 契约 · 选卡后 0.0–0.7s", "光丝从符文连到玩家胸口；金色描边、放射光线、余烬爆发。"),
        ("④ 达成 · 0.7–1.7s", "光丝收束为头顶誓约印记，暖光回落，随后返回白鹿镇。"),
    ]
    for i, im in enumerate(images):
        col, row = i % 2, i // 2
        x = col * panel_w
        y = head_h + row * (panel_h + cap_h)
        bg.paste(im, (x, y))
        d = ImageDraw.Draw(bg)
        d.rectangle((x, y + panel_h, x + panel_w, y + panel_h + cap_h), fill=(23, 21, 18))
        d.line((x, y + panel_h, x + panel_w, y + panel_h), fill=(58, 50, 40), width=2)
        title, desc = captions[i]
        d.text((x + 22, y + panel_h + 12), title, font=font(23, True), fill=(240, 201, 135))
        d.text((x + 22, y + panel_h + 44), desc, font=font(17), fill=(157, 143, 120))
    py = sheet_h - 32
    d.text((30, py - 2), "调色板", font=font(14), fill=(157, 143, 120))
    for i, c in enumerate(PALETTE):
        px = 104 + i * 31
        d.rectangle((px, py, px + 17, py + 17), fill=c, outline=(58, 50, 40))
    bg.save(OUT / "oath_contract_sheet.png")
    print("sheet ->", OUT / "oath_contract_sheet.png", bg.size)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for i, phase in enumerate([1, 2, 3, 4], 1):
        s = make_frame(phase)
        s.save_png(OUT / f"0{i}_phase{phase}.png", scale=1)
        s.save_png(OUT / f"0{i}_phase{phase}_2x.png", scale=2)
        if phase == 3:
            s.save_png(OUT / "oath_contract_hero_4x.png", scale=4, bg=(23, 21, 18, 255))
    imgs = [Image.open(OUT / f"0{i}_phase{p}_2x.png").convert("RGB") for i, p in zip(range(1, 5), [1, 2, 3, 4])]
    build_sheet(imgs)
    gif_frames = [Image.open(OUT / f"0{i}_phase{p}_2x.png").convert("RGB") for i, p in zip(range(1, 5), [1, 2, 3, 4])]
    gif_frames[0].save(OUT / "oath_contract_preview.gif", save_all=True, append_images=gif_frames[1:],
                       duration=[900, 500, 700, 1400], loop=0)
    print("gif ->", OUT / "oath_contract_preview.gif")


if __name__ == "__main__":
    main()
