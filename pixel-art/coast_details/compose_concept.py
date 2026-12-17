"""Compose Desktop concept boards for Red Ash Coast map polish + air-wall fixes."""
from __future__ import annotations

import os
import sys
from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
PROPS = os.path.join(HERE, "props")
REF = os.path.join(HERE, "ref")
DESKTOP = r"C:/Users/Lenovo/Desktop"
FONT_B = r"C:/Windows/Fonts/msyhbd.ttc"
FONT_R = r"C:/Windows/Fonts/msyh.ttc"


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(FONT_B if bold else FONT_R, size)


def load_prop(name: str) -> Image.Image:
    return Image.open(os.path.join(PROPS, name + ".png")).convert("RGBA")


def tint_rgba(im: Image.Image, tint: tuple) -> Image.Image:
    r, g, b, a = im.split()
    r = r.point(lambda v: int(v * tint[0]))
    g = g.point(lambda v: int(v * tint[1]))
    b = b.point(lambda v: int(v * tint[2]))
    return Image.merge("RGBA", (r, g, b, a))


def paste_world(base: Image.Image, sprite: Image.Image, wx: float, wy: float, cx0: float, cy0: float,
                scale: int = 2, tint: tuple = (0.88, 0.79, 0.69)) -> None:
    s = sprite.resize((sprite.width * scale, sprite.height * scale), Image.NEAREST)
    if tint is not None:
        s = tint_rgba(s, tint)
    px = int(round((wx - cx0) * scale - s.width / 2))
    py = int(round((wy - cy0) * scale - s.height))
    base.alpha_composite(s, (px, py))


def hex_rgb(h: str) -> tuple:
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


# =====================================================================
# BOARD 1 : Red Ash Coast map detail polish
# =====================================================================

def draw_card(board: Image.Image, x: int, y: int, w: int, h: int, idx: int, name: str, size: str, note: str,
              prop: Image.Image | None, accent: tuple, custom=None) -> None:
    d = ImageDraw.Draw(board, "RGBA")
    d.rounded_rectangle([x, y, x + w, y + h], radius=10, fill=(37, 33, 27, 255), outline=(92, 76, 56, 255), width=2)
    d.ellipse([x + 14, y + 12, x + 42, y + 40], fill=accent, outline=(20, 18, 14, 255), width=2)
    d.text((x + 28, y + 26), str(idx), font=font(16, True), fill=(24, 20, 14), anchor="mm")
    d.text((x + 52, y + 11), name, font=font(19, True), fill=(242, 232, 206))
    d.text((x + w - 14, y + 15), size, font=font(14), fill=(168, 158, 136), anchor="ra")
    if custom is not None:
        custom(board, x, y, w, h)
    else:
        sp = prop.resize((prop.width * 4, prop.height * 4), Image.NEAREST)
        ground_y = y + h - 58
        board.alpha_composite(sp, (x + (w - sp.width) // 2, ground_y - sp.height))
        d.line([x + 28, ground_y + 1, x + w - 28, ground_y + 1], fill=(74, 62, 46, 255), width=1)
    d.text((x + 16, y + h - 44), note, font=font(14), fill=(206, 196, 172))


# ---- mockup placements (world coords; camera centers from coast captures) ----
MOCK_A_CENTER = (1150, 620)
MOCK_A_PROPS = [
    ("ash_drift", 985, 548),
    ("dead_salt_bush", 1035, 600),
    ("rune_slab", 1080, 702),
    ("rope_post", 945, 704),
    ("obsidian_shard", 1290, 580),
    ("bone_waypost", 1240, 540),
]
MOCK_B_CENTER = (1300, 1500)
MOCK_B_PROPS = [
    ("bone_waypost", 1388, 1428),
    ("dead_salt_bush", 1092, 1470),
    ("rib_bones", 1492, 1452),
    ("salt_patch", 1138, 1560),
    ("salt_patch", 1442, 1564),
    ("dead_salt_bush", 1518, 1494),
]


def compose_mockup(ref_name: str, center: tuple, props: list, foam: bool) -> Image.Image:
    shot = Image.open(os.path.join(REF, ref_name)).convert("RGBA")
    # capture is 1920x1080 = 4 screen px per world px; mockup uses 2 px per world px
    base = shot.resize((960, 540), Image.LANCZOS).convert("RGBA")
    cx0, cy0 = center[0] - 240.0, center[1] - 135.0
    if foam:
        tile = load_prop("foam_strip_a")
        y = 1596
        start_x = cx0 - 64
        for i in range(10):
            wx = start_x + i * 64
            paste_world(base, tile, wx + 32, y, cx0, cy0, scale=2, tint=(0.95, 0.95, 0.92))
    for name, wx, wy in props:
        paste_world(base, load_prop(name), wx, wy, cx0, cy0, scale=2, tint=(0.88, 0.79, 0.69))
    return base


def draw_mini_map(board: Image.Image, x: int, y: int, w: int, h: int) -> None:
    d = ImageDraw.Draw(board, "RGBA")
    # map rect inside card
    mx0, my0, mw, mh = x + 26, y + 58, w - 52, h - 82
    d.rounded_rectangle([mx0, my0, mx0 + mw, my0 + mh], radius=6, fill=(22, 20, 18, 255), outline=(82, 68, 50, 255), width=1)
    def P(wx: float, wy: float) -> tuple:
        u = (wx - 48.0) / 2304.0
        v = (wy - 32.0) / 1744.0
        return (mx0 + u * mw, my0 + v * mh)
    def R(x0, y0, x1, y1, col):
        a = P(x0, y0); b = P(x1, y1)
        d.rectangle([a[0], a[1], b[0], b[1]], fill=col)
    # sea / sand / plateau
    R(48, 1580, 2352, 1792, (31, 63, 68))
    R(48, 1500, 2352, 1580, (62, 54, 44))
    R(48, 1220, 2352, 1580, (74, 62, 48))
    R(64, 48, 2336, 1180, (49, 49, 57))
    # ash / charred zones
    R(220, 780, 640, 1100, (89, 73, 57))
    R(1180, 480, 1540, 840, (86, 71, 55))
    R(260, 180, 1740, 380, (82, 67, 53))
    R(900, 250, 1420, 380, (60, 48, 40))
    # bone paths / floors
    R(560, 700, 880, 960, (104, 94, 74))
    R(720, 920, 1140, 1100, (108, 98, 78))
    R(880, 720, 1720, 810, (126, 106, 82))
    R(300, 1040, 770, 1130, (112, 96, 76))
    R(380, 1220, 1500, 1232, (42, 70, 84))  # hint of ramps on cliff line
    # arena
    R(1760, 400, 2300, 1000, (38, 42, 50))
    ac = P(2030, 700)
    d.ellipse([ac[0] - 17, ac[1] - 19, ac[0] + 17, ac[1] + 19], outline=(188, 152, 82), width=2)
    d.ellipse([ac[0] - 9, ac[1] - 10, ac[0] + 9, ac[1] + 10], outline=(132, 108, 64), width=1)
    # wreck / vault / lighthouse
    R(790, 1254, 1110, 1430, (98, 68, 42))
    R(1530, 1300, 1690, 1440, (92, 66, 42))
    R(560, 700, 880, 960, (104, 94, 74))
    R(240, 400, 560, 680, (56, 62, 66))
    R(48, 32, 2352, 48, (96, 88, 82))
    R(48, 1180, 2352, 1220, (96, 88, 82))
    R(1720, 400, 2300, 420, (96, 88, 82))
    R(1720, 380, 1720 + 600, 400, (96, 88, 82))
    # markers
    def dot(wx: float, wy: float, col: tuple, r: int = 4) -> None:
        px, py = P(wx, wy)
        d.ellipse([px - r, py - r, px + r, py + r], fill=col, outline=(18, 16, 14), width=1)
    # foam line dashes along shore
    for wx in range(120, 2320, 150):
        a = P(wx, 1582); b = P(wx + 82, 1582)
        d.line([a[0], a[1], b[0], b[1]], fill=(142, 208, 204), width=2)
    # props markers
    for wx, wy in [(330, 1150), (1550, 1150), (1240, 540), (1388, 1428), (1740, 690), (900, 760)]:
        dot(wx, wy, (240, 192, 106), 4)   # 骨桩/符文/路径锚点
    for wx, wy in [(400, 1420), (900, 1350), (1300, 1500), (1800, 1400), (2100, 1330)]:
        dot(wx, wy, (142, 208, 204), 3)   # 盐霜/潮线/白浪
    for wx, wy in [(520, 1420), (1492, 1452), (1100, 1520), (860, 860), (510, 900), (1280, 690), (1850, 850)]:
        dot(wx, wy, (214, 200, 172), 3)   # 鲸肋/灰堆/盐枯灌木
    for wx, wy in [(430, 840), (1320, 600), (1800, 860), (2220, 920), (1240, 300)]:
        dot(wx, wy, (228, 116, 52), 3)    # 黑曜碎片
    # tiny labels
    for text, wx, wy in [("灰烬崖", 1000, 290), ("海蚀洞", 400, 540), ("灯塔", 720, 800), ("沉船湾", 950, 1340),
                         ("赤潮浅滩", 1500, 1330), ("龙骨祭坛", 2030, 700), ("高台", 1150, 900), ("营地", 260, 1500)]:
        px, py = P(wx, wy)
        d.text((px, py), text, font=font(11, True), fill=(238, 226, 196), anchor="mm", stroke_width=2, stroke_fill=(18, 16, 14))


def build_coast_board() -> str:
    W, H = 2100, 1610
    accent = (234, 148, 74)
    board = Image.new("RGBA", (W, H), (24, 22, 19, 255))
    d = ImageDraw.Draw(board, "RGBA")
    d.rectangle([0, 0, W, 118], fill=(31, 27, 22, 255))
    d.line([0, 118, W, 118], fill=(116, 84, 62), width=2)
    d.text((44, 24), "赤烬海岸 · 地图细节优化概念设计", font=font(38, True), fill=(244, 232, 202))
    d.text((46, 78), "区域细节美化候选稿 ｜ 坡道可读性 / 岸线白浪 / 高台与沙滩稀疏点缀 ｜ 未接入游戏", font=font(18), fill=(190, 178, 152))
    d.rounded_rectangle([W - 416, 30, W - 44, 88], radius=10, fill=(41, 35, 27, 255), outline=(116, 84, 62), width=2)
    d.text((W - 230, 59), "RED ASH COAST", font=font(20, True), fill=accent, anchor="mm")

    # ---------------- left: two in-game mockups
    panels = [
        (138, "mock_plateau", "优化示意 A · 玄武岩高台：灰堆 / 符文断板 / 黑曜碎片（实机截图拼贴，2×）",
         "coast_plateau.png", MOCK_A_CENTER, MOCK_A_PROPS, False),
        (750, "mock_beach", "优化示意 B · 低滩潮线：岸线白浪 / 盐霜滩痕 / 半埋鲸肋（实机截图拼贴，2×）",
         "coast_sand.png", MOCK_B_CENTER, MOCK_B_PROPS, True),
    ]
    for py, _key, title, ref, center, props, foam in panels:
        d.rounded_rectangle([40, py, 1100, py + 592], radius=12, fill=(32, 28, 23, 255), outline=(92, 76, 56, 255), width=2)
        d.text((58, py + 10), title, font=font(17, True), fill=(236, 222, 190))
        mock = compose_mockup(ref, center, props, foam)
        board.paste(mock, (90, py + 42))
        d.rectangle([90, py + 42, 90 + 959, py + 42 + 539], outline=(16, 14, 12, 255), width=2)

    # ---------------- left bottom: placement notes
    nx, ny, nw, nh = 40, 1356, 1060, 226
    d.rounded_rectangle([nx, ny, nx + nw, ny + nh], radius=12, fill=(32, 28, 23, 255), outline=(92, 76, 56, 255), width=2)
    d.text((nx + 20, ny + 12), "布置原则与动效", font=font(20, True), fill=(240, 228, 198))
    y = ny + 48
    for line in [
        "稀疏优先：沿主路、坡道口、潮线成组摆放，每组 2–4 个，组间距 ≥ 160px；高台与沙滩保留大面积留白。",
        "引导向：两处崖壁斜坡口放骨桩+绳桩成对标记；石板路沿线与潮门前放符文断板，作为暖色视觉锚点。",
        "岸线：白浪条沿海岸线连续铺 2 帧循环，低潮减弱、涨潮增强；盐霜滩痕只放在湿沙带内部，漂移木/贝壳保留。",
        "全部点缀为贴地/低矮视觉层，不新增碰撞；黑曜碎片/符文断板只用叠加 glow，不新增 PointLight2D。",
    ]:
        d.text((nx + 22, y), "· " + line, font=font(16), fill=(212, 202, 178))
        y += 31
    # palette
    d.text((nx + 22, y + 2), "限定用色", font=font(16, True), fill=(236, 222, 190))
    sx = nx + 110
    for hexc in ["#e8daba", "#d5c6a6", "#a08c76", "#5c4430", "#3a3230", "#382838", "#d4541c", "#f6b044", "#2a4e53", "#87a9a6"]:
        d.rounded_rectangle([sx, y - 2, sx + 34, y + 22], radius=4, fill=hex_rgb(hexc), outline=(14, 12, 10, 255), width=2)
        sx += 44
    d.text((sx + 8, y + 2), "骨白 / 焦木 / 黑曜 / 余烬橙 / 潮青", font=font(14), fill=(176, 166, 146))

    # ---------------- right: gallery cards (2 cols x 5 rows)
    gx0, gy0 = 1120, 138
    card_w, card_h, gap = 462, 268, 14
    cards = [
        {"file": "bone_waypost", "name": "引路骨桩", "size": "28×46", "note": "崖坡口/岔路；骨饰+红布条指示方向"},
        {"file": "rope_post", "name": "缆绳木桩", "size": "20×38", "note": "崖壁边缘与坡道两侧成对出现，提示落差"},
        {"file": "rib_bones", "name": "半埋鲸肋", "size": "46×28", "note": "沉船湾/赤潮浅滩沙堆；稀疏 2–3 处"},
        {"file": "ash_drift", "name": "风积灰堆", "size": "44×22", "note": "玄武岩高台/灰烬崖；贴地低矮，可多次点缀"},
        {"file": "salt_patch", "name": "盐霜滩痕", "size": "44×20", "note": "低滩湿沙带；沿潮线内侧 2–3 处即可"},
        {"file": "foam_strip_a", "name": "岸线白浪（2 帧循环）", "size": "64×16×2", "note": "沿岸线连续铺设；低潮减弱、涨潮增强"},
        {"file": "obsidian_shard", "name": "黑曜碎片", "size": "32×38", "note": "祭坛外圈/高台转角；裂缝余烬微光作焦点"},
        {"file": "rune_slab", "name": "符文断板", "size": "38×30", "note": "石板路沿线/潮门前；暖色符文呼应灯塔光"},
        {"file": "dead_salt_bush", "name": "盐枯灌木", "size": "32×26", "note": "沙滩与高台空地；零散分布，不挡路"},
    ]
    for i, item in enumerate(cards):
        col = i % 2
        row = i // 2
        cx = gx0 + col * (card_w + gap)
        cy = gy0 + row * (card_h + gap)
        prop = load_prop(item["file"])
        if item["file"] == "foam_strip_a":
            # special two-frame card
            d.rounded_rectangle([cx, cy, cx + card_w, cy + card_h], radius=10, fill=(37, 33, 27, 255), outline=(92, 76, 56, 255), width=2)
            d.ellipse([cx + 14, cy + 12, cx + 42, cy + 40], fill=accent, outline=(20, 18, 14, 255), width=2)
            d.text((cx + 28, cy + 26), str(i + 1), font=font(16, True), fill=(24, 20, 14), anchor="mm")
            d.text((cx + 52, cy + 11), item["name"], font=font(19, True), fill=(242, 232, 206))
            d.text((cx + card_w - 14, cy + 15), item["size"], font=font(14), fill=(168, 158, 136), anchor="ra")
            for fi, fname in enumerate(["foam_strip_a", "foam_strip_b"]):
                sp = load_prop(fname)
                sp = sp.resize((sp.width * 3, sp.height * 3), Image.NEAREST)
                board.alpha_composite(sp, (cx + 36 + fi * 196, cy + 66 + fi * 68))
                d.text((cx + 40 + fi * 196, cy + 56 + fi * 68), "帧 %d" % (fi + 1), font=font(12), fill=(168, 158, 136))
            d.text((cx + 16, cy + card_h - 44), item["note"], font=font(14), fill=(206, 196, 172))
        else:
            draw_card(board, cx, cy, card_w, card_h, i + 1, item["name"], item["size"], item["note"], prop, accent)

    # card 10: mini map
    cx = gx0 + 1 * (card_w + gap)
    cy = gy0 + 4 * (card_h + gap)
    draw_card(board, cx, cy, card_w, card_h, 10, "全图落点概览", "定位示意",
              "金=骨桩/符文 青=白浪/盐霜 白=鲸肋/灰堆/枯灌木 橙=黑曜碎片", None, accent,
              custom=lambda b, x, y, w, h: draw_mini_map(b, x, y, w, h))

    d.text((44, H - 26), "HEROJOURNEY · 赤冠之龙 ｜ 赤烬海岸细节优化概念稿 v1 ｜ 2026-12-17 ｜ 确认后再实施", font=font(14), fill=(150, 140, 120))
    out = os.path.join(DESKTOP, "赤烬海岸地图细节优化概念图.png")
    board.convert("RGB").save(out)
    print("saved", out)
    return out


# =====================================================================
# BOARD 2 : air-wall audit and fixes
# =====================================================================

GOLD = (208, 170, 104)
RED = (226, 88, 62)
GREEN = (126, 190, 118)
CYAN = (126, 204, 198)
CREAM = (238, 226, 196)
MUTED = (184, 172, 148)


def dashed_line(d, p0, p1, col, width=2, dash=8, gap=5):
    import math
    x0, y0 = p0; x1, y1 = p1
    length = math.hypot(x1 - x0, y1 - y0)
    if length <= 0:
        return
    ux, uy = (x1 - x0) / length, (y1 - y0) / length
    t = 0.0
    while t < length:
        e = min(t + dash, length)
        d.line([(x0 + ux * t, y0 + uy * t), (x0 + ux * e, y0 + uy * e)], fill=col, width=width)
        t += dash + gap


def dashed_rect(d, box, col, width=2, dash=8, gap=5):
    x0, y0, x1, y1 = box
    dashed_line(d, (x0, y0), (x1, y0), col, width, dash, gap)
    dashed_line(d, (x1, y0), (x1, y1), col, width, dash, gap)
    dashed_line(d, (x1, y1), (x0, y1), col, width, dash, gap)
    dashed_line(d, (x0, y1), (x0, y0), col, width, dash, gap)


def mini_box(d, box, title, ok: bool | None, sub: str = ""):
    x0, y0, x1, y1 = box
    badge = GREEN if ok else RED if ok is False else GOLD
    d.rounded_rectangle(box, radius=8, fill=(28, 25, 21, 255), outline=badge, width=2)
    d.rectangle([x0 + 2, y0 + 2, x1 - 2, y0 + 30], fill=(36, 32, 26, 255))
    d.text((x0 + 12, y0 + 8), title, font=font(15, True), fill=badge)
    if sub:
        d.text((x1 - 10, y0 + 9), sub, font=font(13), fill=(176, 164, 140), anchor="ra")


def issue_card(board, x, y, w, h, idx, title, tag, note, before_fn, after_fn):
    d = ImageDraw.Draw(board, "RGBA")
    d.rounded_rectangle([x, y, x + w, y + h], radius=12, fill=(32, 28, 23, 255), outline=(92, 76, 56, 255), width=2)
    d.ellipse([x + 16, y + 14, x + 46, y + 44], fill=GOLD, outline=(20, 18, 14, 255), width=2)
    d.text((x + 31, y + 29), str(idx), font=font(16, True), fill=(24, 20, 14), anchor="mm")
    d.text((x + 56, y + 12), title, font=font(20, True), fill=CREAM)
    d.rounded_rectangle([x + w - 150, y + 14, x + w - 16, y + 42], radius=6, fill=(42, 36, 28, 255), outline=(96, 80, 58, 255), width=1)
    d.text((x + w - 83, y + 28), tag, font=font(13), fill=GOLD, anchor="mm")
    bw = (w - 48) // 2
    b1 = (x + 16, y + 58, x + 16 + bw, y + 288)
    b2 = (x + 32 + bw, y + 58, x + w - 16, y + 288)
    mini_box(d, b1, "现在 BEFORE", False)
    mini_box(d, b2, "方案 AFTER", True)
    before_fn(d, b1)
    after_fn(d, b2)
    yy = y + 300
    for line in note:
        d.text((x + 18, yy), "· " + line, font=font(13), fill=(210, 200, 176))
        yy += 25


def card_cave(board, x, y, w, h):
    def draw_cave(d, box, after: bool):
        x0, y0, x1, y1 = box
        cx = (x0 + x1) // 2
        base_y = y1 - 34
        # rock frame
        d.rounded_rectangle([cx - 86, base_y - 132, cx + 86, base_y], radius=16, fill=(54, 54, 62), outline=(28, 28, 34), width=2)
        d.rounded_rectangle([cx - 66, base_y - 112, cx + 66, base_y], radius=12, fill=(20, 20, 24), outline=(38, 38, 46), width=2)
        # sign of tide
        d.text((x0 + 14, y1 - 28), "洞口（低潮可进入）", font=font(13), fill=(176, 164, 140))
        if not after:
            dashed_rect(d, [cx - 26, base_y - 62, cx + 26, base_y], RED, width=2)
            d.text((cx, base_y - 78), "不可见阻挡", font=font(13, True), fill=RED, anchor="mm")
            d.text((cx, base_y - 44), "? 没有水面/岩壁", font=font(12), fill=(214, 130, 110), anchor="mm")
            # player stopped
            d.ellipse([cx - 7, base_y + 8, cx + 7, base_y + 22], fill=(232, 170, 90), outline=(20, 16, 12), width=1)
            d.text((cx, base_y + 36), "涨潮时撞空气", font=font(12), fill=(214, 130, 110), anchor="mm")
        else:
            # visible red-tide water curtain in doorway
            d.rectangle([cx - 24, base_y - 60, cx + 24, base_y], fill=(74, 34, 30))
            for i in range(0, 48, 4):
                col = (168, 52, 38) if (i // 4) % 2 == 0 else (120, 42, 40)
                d.rectangle([cx - 24 + i, base_y - 58, cx - 24 + i + 3, base_y], fill=col)
            for i in range(6):
                yy = base_y - 8 - i * 9
                d.line([(cx - 22, yy), (cx + 22, yy)], fill=(228, 126, 86), width=1)
            for i in range(5):
                px = cx - 18 + i * 9
                d.ellipse([px - 2, base_y - 62 - (i % 2) * 8, px + 2, base_y - 58 - (i % 2) * 8], fill=(244, 190, 150))
            d.text((cx, base_y - 78), "红潮水幕 + 泡沫/微粒", font=font(12, True), fill=(244, 160, 108), anchor="mm")
            d.text((cx, base_y + 16), "低潮：水幕消失可通行", font=font(12), fill=GREEN, anchor="mm")
        # tide HUD chip
        d.rounded_rectangle([x1 - 108, y0 + 38, x1 - 12, y0 + 60], radius=5, fill=(30, 24, 20), outline=(146, 96, 54), width=1)
        d.text((x1 - 60, y0 + 49), "赤潮汹涌", font=font(12, True), fill=(236, 150, 96), anchor="mm")

    issue_card(board, x, y, w, h, 1, "海蚀洞 · 潮汐门", "赤烬海岸", [
        "现状：涨潮/回落时启用 cave_tide_blocker，但洞口没有任何可见水面或落石 → 隐形墙。",
        "方案：保留碰撞，但同步显示红潮水幕覆盖洞口（2 帧+泡沫微粒），低潮立即撤掉；阻挡与同屏潮汐提示一致。",
        "验收：涨潮靠近会看到水幕并停止，低潮水幕消失可自由进出。",
    ], lambda d, b: draw_cave(d, b, False), lambda d, b: draw_cave(d, b, True))


def card_ship(board, x, y, w, h):
    def draw_ship(d, box, after: bool):
        x0, y0, x1, y1 = box
        cx = (x0 + x1) // 2
        cy = y0 + 150
        # hull top-down (pointed oval)
        hull = [(cx - 120, cy), (cx - 92, cy - 62), (cx - 32, cy - 78), (cx + 46, cy - 72),
                (cx + 110, cy - 34), (cx + 126, cy), (cx + 104, cy + 46), (cx + 38, cy + 74),
                (cx - 42, cy + 78), (cx - 98, cy + 56)]
        d.polygon(hull, fill=(96, 68, 42), outline=(44, 32, 22))
        d.polygon([(cx - 36, cy - 56), (cx + 96, cy - 24), (cx + 36, cy + 48), (cx - 40, cy + 44)], fill=(22, 20, 18))
        for i in range(5):
            px = cx - 24 + i * 13
            d.line([(px, cy - 48), (px + 12, cy + 42)], fill=(98, 72, 44), width=2)
        d.rectangle([cx - 14, cy + 30, cx + 12, cy + 66], fill=(110, 78, 46), outline=(44, 32, 22), width=2)
        # player near corner
        if not after:
            dashed_rect(d, [cx - 128, cy - 80, cx + 128, cy + 80], RED, width=2)
            d.text((cx - 126, y0 + 38), "矩形碰撞 320×176（含透明四角）", font=font(12), fill=RED)
            d.ellipse([cx - 152, cy - 86, cx - 138, cy - 70], fill=(232, 170, 90), outline=(20, 16, 12), width=1)
            d.text((cx - 146, y0 + 70), "撞空气", font=font(12), fill=RED, anchor="mm")
        else:
            # tight collider blocks hugging hull
            for r in [(cx - 118, cy - 30, cx - 84, cy + 34), (cx - 86, cy - 58, cx - 24, cy + 66),
                      (cx - 24, cy - 68, cx + 44, cy + 74), (cx + 44, cy - 58, cx + 100, cy + 54), (cx + 100, cy - 20, cx + 124, cy + 24)]:
                d.rectangle(r, outline=GREEN, width=2)
            d.text((cx - 126, y0 + 38), "贴合船体底脚：分块矩形 / 多边形", font=font(12), fill=GREEN)

    issue_card(board, x, y, w, h, 2, "沉船船体 · 巨型障碍", "赤烬海岸", [
        "现状：shipwreck_main 用一整块 320×176 矩形阻挡，船头/船尾的透明像素也挡人。",
        "方案：改为沿可见船体轮廓的 4–5 块矩形或 1 个多边形；舱门入口凹口保留，可正常贴门交互。",
        "验收：贴着船身行走只会在可见船壳边缘停下，透明角落能正常通过。",
    ], lambda d, b: draw_ship(d, b, False), lambda d, b: draw_ship(d, b, True))


def card_building(board, x, y, w, h):
    def draw_building(d, box, after: bool):
        x0, y0, x1, y1 = box
        cx = (x0 + x1) // 2
        base_y = y1 - 56
        # lighthouse wide base
        d.rectangle([cx - 72, base_y - 120, cx + 72, base_y], fill=(70, 70, 80), outline=(32, 32, 38), width=2)
        d.rectangle([cx - 46, base_y - 150, cx + 46, base_y - 120], fill=(86, 86, 96), outline=(32, 32, 38), width=2)
        d.rectangle([cx - 18, base_y - 54, cx + 18, base_y], fill=(42, 38, 34), outline=(22, 20, 18), width=2)
        d.text((cx, base_y - 168), "灯塔 / 守塔人小屋（可见宽度 96）", font=font(12), fill=(190, 178, 150), anchor="mm")
        if not after:
            d.rectangle([cx - 25, base_y - 22, cx + 25, base_y + 2], fill=(226, 88, 62, 150), outline=RED, width=2)
            d.text((cx, base_y + 20), "碰撞只有 50 宽 → 两侧可走进建筑", font=font(12), fill=RED, anchor="mm")
            d.ellipse([cx - 62, base_y - 8, cx - 48, base_y + 8], fill=(232, 170, 90, 170), outline=(20, 16, 12), width=1)
        else:
            d.rectangle([cx - 70, base_y - 22, cx + 70, base_y + 2], fill=(126, 190, 118, 90), outline=GREEN, width=2)
            d.text((cx, base_y + 20), "碰撞宽度 = 可见底脚（可再收 2px 余量）", font=font(12), fill=GREEN, anchor="mm")
        d.text((x0 + 14, y1 - 28), "同一规则应用于：岩柱 / 海岩 / 枯树 / 鲸骨 / 货箱", font=font(12), fill=(170, 158, 136))

    issue_card(board, x, y, w, h, 3, "建筑与大型道具 · 底脚碰撞", "赤烬海岸", [
        "现状：灯塔/小屋只挡中央 50px，两侧可走进墙体；部分小件碰撞比可见底座大。",
        "方案：改为按贴图不透明底脚登记 footprint（矩形/多边形），大件覆盖整段底脚，小件不超出底座 1–2px。",
        "同时：崖壁两处斜坡口放骨桩+绳桩标记，攀爬口不再像“墙缝”。",
    ], lambda d, b: draw_building(d, b, False), lambda d, b: draw_building(d, b, True))


def card_birch(board, x, y, w, h):
    def draw_camp(d, box, after: bool):
        x0, y0, x1, y1 = box
        cx = (x0 + x1) // 2
        cy = y0 + 152
        # camp ring tree line
        d.rounded_rectangle([cx - 96, cy - 62, cx + 96, cy + 62], radius=6, fill=(58, 64, 44), outline=(40, 46, 32), width=1)
        for i in range(11):
            px = cx - 96 + i * 19.2
            if abs(px - cx) < 14:
                continue
            d.ellipse([px - 6, cy - 72, px + 6, cy - 60], fill=(84, 116, 72), outline=(30, 44, 28), width=1)
            d.ellipse([px - 6, cy + 56, px + 6, cy + 68], fill=(84, 116, 72), outline=(30, 44, 28), width=1)
        for j in range(5):
            py = cy - 48 + j * 24
            d.ellipse([cx - 106, py - 6, cx - 94, py + 6], fill=(84, 116, 72), outline=(30, 44, 28), width=1)
            d.ellipse([cx + 94, py - 6, cx + 106, py + 6], fill=(84, 116, 72), outline=(30, 44, 28), width=1)
        d.text((cx, cy - 14), "营地", font=font(15, True), fill=CREAM, anchor="mm")
        d.text((cx, cy + 12), "南侧出口（保持开放）", font=font(12), fill=GREEN, anchor="mm")
        if not after:
            dashed_rect(d, [cx - 122, cy - 78, cx + 130, cy + 78], RED, width=2)
            d.text((cx, y0 + 38), "红色虚线 = CampAirWalls（不可见）", font=font(12), fill=RED, anchor="mm")
            d.text((cx, y1 - 32), "隐形墙比可见树线外扩 20–45px → 空隙里撞空气", font=font(12), fill=(214, 130, 110), anchor="mm")
        else:
            # visible outer tree/rock belt exactly matching collider
            for i in range(13):
                px = cx - 122 + i * 20.3
                if abs(px - cx) < 16:
                    continue
                d.ellipse([px - 7, cy - 86, px + 7, cy - 72], fill=(106, 144, 88), outline=(26, 38, 24), width=1)
            for j in range(7):
                py = cy - 70 + j * 21
                d.ellipse([cx - 132, py - 6, cx - 118, py + 6], fill=(106, 144, 88), outline=(26, 38, 24), width=1)
                d.ellipse([cx + 120, py - 6, cx + 134, py + 6], fill=(106, 144, 88), outline=(26, 38, 24), width=1)
            # green collision line on outer edge tree centers
            dashed_rect(d, [cx - 126, cy - 80, cx + 128, cy + 82], GREEN, width=2)
            d.text((cx, y0 + 38), "碰撞线 = 可见外圈树带/岩带", font=font(12), fill=GREEN, anchor="mm")
            d.text((cx, y1 - 32), "不再有空白地带先撞墙；或删除多余外墙", font=font(12), fill=GREEN, anchor="mm")

    issue_card(board, x, y, w, h, 4, "营地外侧空气墙", "白桦林地", [
        "现状：CampAirWalls 三面墙在树线外 20–45px 生效，营地外围空地会隔空撞墙。",
        "方案：外墙对齐可见树线，或在外墙位置补可见密林/岩带；能删的冗余墙删除；南侧出口不变。",
        "验收：绕营地外侧走，每次停下都能看到树线/岩带贴着角色，不再隔空撞墙。",
    ], lambda d, b: draw_camp(d, b, False), lambda d, b: draw_camp(d, b, True))


def card_lava(board, x, y, w, h):
    def draw_lava(d, box, after: bool):
        x0, y0, x1, y1 = box
        cx = (x0 + x1) // 2
        cy = y0 + 165
        d.rectangle([x0 + 18, y0 + 52, x1 - 18, y1 - 60], fill=(74, 68, 50))
        crack = [(cx - 92, cy + 4), (cx - 62, cy - 4), (cx - 34, cy + 5), (cx - 6, cy - 2),
                 (cx + 24, cy + 6), (cx + 56, cy - 3), (cx + 88, cy + 3)]
        if not after:
            d.rectangle([cx - 96, cy - 30, cx + 96, cy + 30], outline=RED, width=2)
            dashed_rect(d, [cx - 96, cy - 30, cx + 96, cy + 30], RED, width=2)
            d.text((cx, cy - 44), "碰撞 64×24", font=font(12, True), fill=RED, anchor="mm")
            # player blocked far above
            d.ellipse([cx - 7, cy - 44, cx + 7, cy - 30], fill=(232, 170, 90), outline=(20, 16, 12), width=1)
            d.text((cx, cy + 44), "离裂缝还很远就被挡住", font=font(12), fill=(214, 130, 110), anchor="mm")
        else:
            # tight collider bands around crack
            for i in range(len(crack) - 1):
                a, b = crack[i], crack[i + 1]
                d.line([a, b], fill=(244, 144, 48), width=5)
            for i in range(len(crack) - 1):
                a, b = crack[i], crack[i + 1]
                d.line([a, b], fill=(126, 190, 118), width=11)
            for i in range(len(crack) - 1):
                a, b = crack[i], crack[i + 1]
                d.line([a, b], fill=(255, 180, 76), width=3)
            d.text((cx, cy - 44), "贴合裂缝的窄碰撞带", font=font(12, True), fill=GREEN, anchor="mm")
            d.ellipse([cx - 7, cy - 22, cx + 7, cy - 8], fill=(232, 170, 90), outline=(20, 16, 12), width=1)
            d.text((cx, cy + 44), "靠近发光裂缝边缘才停下", font=font(12), fill=GREEN, anchor="mm")

    issue_card(board, x, y, w, h, 5, "熔岩裂隙 · 碰撞过厚", "140 赤烬驿道", [
        "现状：4 处 Lava 碰撞均为 64×24 矩形，而地面裂缝只有约 6–8px 高，上下各有约 8px 空气墙。",
        "方案：保留阻挡，改为沿可见裂缝的 2–3 段窄矩形/胶囊或折线多边形，边缘再补 1px 发光描边增强辨识。",
        "验收：走到裂缝可见边缘才被挡住；无缝侧向穿行、不再隔空停止。",
    ], lambda d, b: draw_lava(d, b, False), lambda d, b: draw_lava(d, b, True))


def card_guild(board, x, y, w, h):
    def draw_guild(d, box, after: bool):
        x0, y0, x1, y1 = box
        cx = (x0 + x1) // 2
        base_y = y1 - 76
        d.rectangle([x0 + 26, y0 + 50, x1 - 26, base_y], fill=(92, 70, 48))
        for i in range(1, 8):
            px = x0 + 26 + i * (x1 - x0 - 52) / 8
            d.line([(px, y0 + 50), (px, base_y)], fill=(78, 58, 40), width=1)
        d.rectangle([cx - 36, base_y - 78, cx + 36, base_y], fill=(20, 18, 20))
        d.rectangle([cx - 44, base_y - 86, cx + 44, base_y - 78], fill=(120, 94, 62), outline=(44, 34, 24), width=1)
        if not after:
            d.rectangle([cx - 20, base_y - 5, cx + 20, base_y + 14], outline=RED, width=2)
            dashed_rect(d, [cx - 20, base_y - 5, cx + 20, base_y + 14], RED, width=2)
            d.text((cx, y1 - 34), "门洞下方不可见阻挡 28×24（防止走出画外）", font=font(12), fill=RED, anchor="mm")
            d.text((cx, y1 - 16), "功能性空气墙，但看起来像还能往下走", font=font(12), fill=(176, 164, 140), anchor="mm")
        else:
            # visible threshold mat + low rope sill
            d.rectangle([cx - 34, base_y - 2, cx + 34, base_y + 14], fill=(126, 82, 52), outline=(54, 36, 24), width=2)
            for i in range(3):
                d.line([(cx - 28, base_y + 2 + i * 4), (cx + 28, base_y + 2 + i * 4)], fill=(168, 116, 70), width=1)
            for px in (cx - 34, cx + 34):
                d.rectangle([px - 4, base_y - 14, px + 4, base_y + 14], fill=(70, 50, 34), outline=(32, 24, 16), width=1)
            d.line([(cx - 30, base_y - 8), (cx + 30, base_y - 4)], fill=(190, 154, 92), width=2)
            d.text((cx, y1 - 34), "保留阻挡 + 门垫/矮绳索/门槛视觉提示", font=font(12), fill=GREEN, anchor="mm")
            d.text((cx, y1 - 16), "配合门口 [F] 离开提示，理由清晰", font=font(12), fill=(190, 178, 150), anchor="mm")

    issue_card(board, x, y, w, h, 6, "公会门口 · 功能性空气墙", "白鹿镇公会", [
        "现状：门口下方有 28×24 不可见阻挡，防止玩家走进画外暗底；属于有意设计但没有任何视觉提示。",
        "方案：保留碰撞不改逻辑，补一块门槛地垫 + 两侧矮绳栏/门框阴影，让玩家一眼看出“只能走到这里”。",
        "本项为可选打磨；若希望所有空气墙都零容忍，可改为可见矮栏实体。",
    ], lambda d, b: draw_guild(d, b, False), lambda d, b: draw_guild(d, b, True))


def build_airwall_board() -> str:
    W, H = 2100, 1490
    board = Image.new("RGBA", (W, H), (24, 22, 19, 255))
    d = ImageDraw.Draw(board, "RGBA")
    d.rectangle([0, 0, W, 118], fill=(31, 27, 22, 255))
    d.line([0, 118, W, 118], fill=(116, 84, 62), width=2)
    d.text((44, 24), "全地图空气墙修复方案 · 概念设计", font=font(38, True), fill=(244, 232, 202))
    d.text((46, 78), "红线 = 当前不可见/过大的碰撞 ｜ 绿线 = 修复后贴合可见物的碰撞 ｜ 未接入游戏，等待验收", font=font(18), fill=(190, 178, 152))
    d.rounded_rectangle([W - 420, 30, W - 44, 88], radius=10, fill=(41, 35, 27, 255), outline=(116, 84, 62), width=2)
    d.text((W - 232, 59), "AIR-WALL AUDIT", font=font(20, True), fill=(234, 148, 74), anchor="mm")

    # principles strip
    chips = [
        ("① 看得见才挡得住", "阻挡必须有可见理由：水幕 / 岩壁 / 树带 / 门槛；禁止无提示隐形墙"),
        ("② 碰撞 ≤ 可见轮廓", "碰撞只覆盖不透明底脚；大型物件用多边形/分块矩形，透明像素不阻挡"),
        ("③ 入口对齐开口", "门、坡道、舱门的碰撞缺口与视觉开口一致；斜坡口用骨桩/绳桩明确标记"),
    ]
    cw = (W - 80 - 2 * 16) // 3
    for i, (t1, t2) in enumerate(chips):
        cx = 40 + i * (cw + 16)
        d.rounded_rectangle([cx, 132, cx + cw, 224], radius=10, fill=(32, 28, 23, 255), outline=(116, 84, 62), width=2)
        d.text((cx + 18, 142), t1, font=font(19, True), fill=GOLD)
        d.text((cx + 18, 177), t2, font=font(14), fill=(206, 196, 172))

    # 6 issue cards
    card_w, card_h = 660, 470
    gap = 20
    xs = [40, 40 + card_w + gap, 40 + 2 * (card_w + gap)]
    ys = [244, 244 + card_h + gap]
    fns = [card_cave, card_ship, card_building, card_birch, card_lava, card_guild]
    for i, fn in enumerate(fns):
        fn(board, xs[i % 3], ys[i // 3], card_w, card_h)

    # bottom strip
    by = ys[1] + card_h + 20
    bh = H - by - 24
    d.rounded_rectangle([40, by, W - 40, by + bh], radius=12, fill=(32, 28, 23, 255), outline=(116, 84, 62), width=2)
    d.text((60, by + 12), "统一修复规范与验收方式", font=font(21, True), fill=CREAM)
    left_lines = [
        "修复优先级：赤烬海岸（洞穴水幕、沉船轮廓、建筑底脚、斜坡标记）→ 白桦林地营地外墙 → 140 熔岩裂隙 → 公会门口（可选）。",
        "统一工具：为 add_blocker 增加 footprint 封装；大件用底脚多边形/多矩形，道具按贴图 alpha 不透明底座登记，避免手写拍脑袋矩形。",
        "调试验收：加碰撞可视化开关（半透明红色叠加所有碰撞体）；自动走位冒烟逐项穿过/靠近每个出口、斜坡、船门、灯塔门、洞门、潮门与熔岩裂隙。",
        "已核对一致、无需改动的部分：各场景 _wall() 外墙/崖壁（贴图与碰撞同源）、沉船内部/灯塔内部/修道院墙体、海路礁石 0.9×轮廓、最终岛轮廓墙、120 河道水面碰撞。",
    ]
    y = by + 52
    for line in left_lines:
        d.text((62, y), "· " + line, font=font(15), fill=(210, 200, 176))
        y += 29

    d.text((44, H - 18), "HEROJOURNEY · 赤冠之龙 ｜ 空气墙修复概念稿 v1 ｜ 2026-12-17 ｜ 确认后再实施", font=font(14), fill=(150, 140, 120))
    out = os.path.join(DESKTOP, "全地图空气墙修复概念图.png")
    board.convert("RGB").save(out)
    print("saved", out)
    return out


if __name__ == "__main__":
    build_coast_board()
    build_airwall_board()
