# -*- coding: utf-8 -*-
"""冒险者公会内饰 1x 像素素材生成（16px 图块基准），输出到 graphics/town/guild/。

全部按 1 个逻辑像素 = 1 px 绘制，游戏内以 2x 缩放放置（世界单位 32/格）。
"""
import os
import random
from PIL import Image, ImageDraw

OUT = r"C:\Users\26601\Desktop\11.finish\graphics\town\guild"
PREVIEW = r"C:\Users\26601\Desktop\11.finish\docs\visual\concept\guild\guild_assets_preview_4x.png"
os.makedirs(OUT, exist_ok=True)

# ---- 色板（对齐 docs/visual/concept/guild/guild_hall_4x.png 精修图）----
WALL_L, WALL, WALL_D, WALL_SH = "#F4EAD4", "#EADDC2", "#D6C5A5", "#BFAC88"
WOOD_L, WOOD, WOOD_D, WOOD_DD = "#A87B4F", "#8A6440", "#6A4A30", "#4A3327"
FLOOR_L, FLOOR, FLOOR_D, SEAM = "#9E7249", "#92663F", "#845A37", "#5C3F28"
RED, RED_D, RED_L = "#7C3B33", "#5A2B26", "#96534A"
GOLD, GOLD_L = "#C69E4E", "#E2C077"
STONE, STONE_D, STONE_L = "#A8A096", "#7E766C", "#C4BCB0"
CREAM = "#F6EEDC"
FIRE1, FIRE2, FIRE3 = "#E88E3A", "#F8CE6C", "#FFF0C0"
INK = "#3B2E24"


def img(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def d_of(im):
    return ImageDraw.Draw(im)


# ---------------- 地板：2 种 32x32 木板（板宽 6px，错缝） ----------------
def floor_room():
    """整块地板 448x240：长条木地板（8~11px 板宽、96~240 长），暖棕、缝浅、长木纹。"""
    im = img(448, 240)
    d = d_of(im)
    tones = ["#7E5330", "#865A36", "#784C2C", "#8C5F3A", "#7C5130"]
    seam = "#6A462A"
    hi = "#8E6139"
    grain_d, grain_l = "#6C4828", "#865B33"
    rng = random.Random(2026)
    y = 0
    while y < 240:
        h = rng.choice([10, 11, 12, 13, 11, 12])
        d.rectangle([0, y, 447, min(y + h, 239)], fill=tones[rng.randrange(len(tones))])
        x = -rng.randrange(20, 100)
        while x < 448:
            w = rng.choice([72, 88, 104, 120, 140, 160])
            tone = tones[rng.randrange(len(tones))]
            x0, x1 = max(x, 0), min(x + w - 1, 447)
            y1 = min(y + h - 1, 239)
            if x1 <= x0:
                x += w
                continue
            d.rectangle([x0, y, x1, y1], fill=tone)
            # 板端接缝：只留一条竖缝，不画通长亮边（否则像砖）
            if 0 < x + w - 1 < 447:
                d.line([x + w - 1, y, x + w - 1, y1], fill=seam)
            # 上沿极淡受光，只落在部分板上
            if rng.random() < 0.45 and x1 - x0 > 2:
                d.line([x0 + 1, y + 1, x1 - 1, y + 1], fill=hi)
            # 短木纹：只在板内走，太长会读成划痕
            for _ in range(3):
                gy = y + rng.randrange(2, max(3, h - 1))
                gx = x0 + rng.randrange(0, max(1, (x1 - x0) - 20))
                gl = rng.randrange(14, 56)
                d.line([gx, gy, min(gx + gl, x1), gy],
                       fill=grain_d if rng.random() < 0.6 else grain_l)
            # 木节
            if rng.random() < 0.09:
                kx = x0 + rng.randrange(5, max(6, (x1 - x0) - 5))
                ky = y + rng.randrange(3, max(4, h - 2))
                d.point((kx, ky), fill="#6B472C")
                d.point((kx + 1, ky), fill="#6B472C")
                d.point((kx, ky + 1), fill="#7A5333")
            x += w
        d.line([0, min(y + h - 1, 239), 447, min(y + h - 1, 239)], fill=seam)
        y += h
    # 纵深渐变：靠墙一侧压暗，近处留亮，地板才不像一面木板墙
    grad = img(448, 240)
    gd = d_of(grad)
    for gy in range(0, 150):
        a = int(54 * (1.0 - gy / 150.0))
        gd.line([0, gy, 447, gy], fill=(28, 15, 8, a))
    return Image.alpha_composite(im, grad)


# ---------------- 墙面：4 种灰泥（无格线，只留噪点） ----------------
def wall_atlas():
    """奶油灰泥墙：16x16 一块大砌块（8px 错缝），砌缝只压一档色差，远看是整片粉墙。"""
    atlas = img(64, 16)
    d = d_of(atlas)
    tones = ["#EDE1C6", "#E9DCC0", "#EFE3C9", "#E7D9BB"]
    joint = "#E0CFAF"
    joint_d = "#D8C6A4"
    for variant in range(4):
        ox = variant * 16
        d.rectangle([ox, 0, ox + 15, 15], fill=tones[variant])
        # 横向砌缝
        d.line([ox, 15, ox + 15, 15], fill=joint_d)
        # 竖缝：隔行错半块
        if variant % 2 == 0:
            d.line([ox, 0, ox, 7], fill=joint)
            d.line([ox + 8, 8, ox + 8, 15], fill=joint)
        else:
            d.line([ox + 8, 0, ox + 8, 7], fill=joint)
            d.line([ox, 8, ox, 15], fill=joint)
        # 极淡的墙皮斑
        rng = random.Random(31 + variant)
        for _ in range(2):
            d.point((ox + rng.randrange(1, 15), rng.randrange(1, 15)), fill="#E4D6B8")
    return atlas


def timber():
    im = img(6, 16)
    d = d_of(im)
    d.rectangle([0, 0, 5, 15], fill=WOOD_D)
    d.line([0, 0, 0, 15], fill=WOOD_DD)
    d.line([3, 0, 3, 15], fill=WOOD)
    d.line([5, 0, 5, 15], fill=WOOD_DD)
    return im


def beam_h():
    """横梁 480x6：顶梁 / 腰梁，两端略深，中间断续木纹。"""
    im = img(480, 6)
    d = d_of(im)
    d.rectangle([0, 0, 479, 5], fill=WOOD_D)
    d.line([0, 0, 479, 0], fill=WOOD)
    d.line([0, 1, 479, 1], fill="#7A5637")
    d.line([0, 5, 479, 5], fill=WOOD_DD)
    rng = random.Random(11)
    for _ in range(46):
        x = rng.randrange(2, 470)
        ln = rng.randrange(3, 14)
        gy = rng.randrange(2, 5)
        d.line([x, gy, min(x + ln, 478), gy], fill="#563A25")
    for x in range(0, 480, 120):          # 榫头
        d.line([x, 0, x, 5], fill=WOOD_DD)
    return im


def post_v():
    """立柱 8x80：整根从地面到顶，比横梁更厚重。"""
    im = img(8, 80)
    d = d_of(im)
    d.rectangle([0, 0, 7, 79], fill=WOOD_DD)
    d.rectangle([1, 0, 6, 79], fill=WOOD_D)
    d.line([2, 1, 2, 78], fill=WOOD)
    d.line([3, 1, 3, 78], fill="#7A5637")
    d.line([7, 0, 7, 79], fill="#3B2A1E")
    rng = random.Random(5)
    for _ in range(14):
        y = rng.randrange(4, 76)
        d.point((4, y), fill="#5B4029")
    return im


def brace():
    """角撑 24x24：左上角的斜撑，右上角用 flip_h。"""
    im = img(24, 24)
    d = d_of(im)
    d.polygon([(0, 0), (9, 0), (24, 15), (24, 24), (15, 24), (0, 9)], fill=WOOD_D)
    d.polygon([(0, 0), (5, 0), (21, 16), (24, 19), (24, 24), (19, 24), (3, 8), (0, 5)], fill=WOOD)
    d.line([0, 0, 0, 8], fill=WOOD_DD)
    d.line([0, 0, 8, 0], fill=WOOD_DD)
    return im


# ---------------- 柜台 ----------------
def counter_front():
    """7x2 格 = 112x32：竖板条 + 前挑台面 + 金杖徽记"""
    im = img(112, 32)
    d = d_of(im)
    # 台面（前挑 1px，上沿受光）
    d.rectangle([0, 0, 111, 4], fill=WOOD)
    d.line([0, 0, 111, 0], fill="#C09663")
    d.line([0, 1, 111, 1], fill=WOOD_L)
    d.rectangle([0, 5, 111, 6], fill=WOOD_DD)     # 台面下阴影
    # 竖板条
    seam = 0
    for i, x in enumerate(range(1, 110, 9)):
        d.rectangle([x, 7, x + 7, 27], fill=WOOD_D)
        d.rectangle([x + 1, 8, x + 6, 26], fill=WOOD if i % 2 == 0 else "#825D3B")
        d.line([x + 1, 8, x + 1, 26], fill=WOOD_L)
        seam = x + 8
    d.rectangle([seam if seam <= 110 else 110, 7, 111, 27], fill=WOOD_D)
    # 底座
    d.rectangle([0, 28, 111, 31], fill=WOOD_DD)
    d.line([0, 28, 111, 28], fill="#3B2A1E")
    # 正面金杖徽记（木牌 + 金纹）
    cx = 55
    d.rectangle([cx - 6, 12, cx + 6, 26], fill=WOOD_DD)
    d.rectangle([cx - 5, 13, cx + 5, 25], fill="#5A3E2A")
    d.rectangle([cx - 5, 13, cx + 5, 13], fill="#6B4A31")
    d.line([cx, 15, cx, 23], fill=GOLD)
    d.line([cx - 3, 17, cx + 3, 17], fill=GOLD)
    d.line([cx - 2, 20, cx + 2, 20], fill=GOLD_L)
    # 台面物件：登记簿 + 铜印 + 委托单
    d.rectangle([8, 0, 24, 4], fill=CREAM)
    d.line([8, 0, 24, 0], fill="#FFFFFF")
    d.line([16, 1, 16, 4], fill=WALL_SH)
    d.line([10, 2, 14, 2], fill=WALL_SH)
    d.line([18, 2, 22, 2], fill=WALL_SH)
    d.rectangle([28, 1, 31, 4], fill=GOLD)
    d.point((29, 2), fill=GOLD_L)
    d.rectangle([36, 0, 43, 4], fill="#E6D6B4")
    d.line([38, 1, 41, 1], fill=WALL_SH)
    d.line([38, 3, 42, 3], fill=WALL_SH)
    return im


def counter_side():
    """2x2 格 = 32x32：柜台后的矮储物柜（台面 + 两扇柜门 + 台上纸卷与卷轴）"""
    im = img(32, 32)
    d = d_of(im)
    # 落影
    d.rectangle([2, 31, 29, 31], fill="#3B2A1E")
    # 台面
    d.rectangle([0, 3, 31, 6], fill="#8A6440")
    d.line([0, 3, 31, 3], fill="#C09663")
    d.rectangle([0, 7, 31, 7], fill="#3B2A1E")
    # 柜体
    d.rectangle([1, 8, 30, 30], fill="#5E422C")
    d.rectangle([2, 8, 29, 29], fill="#6A4A30")
    # 两扇门
    for x0 in (3, 17):
        d.rectangle([x0, 11, x0 + 11, 27], fill="#8A6440")
        d.rectangle([x0 + 1, 12, x0 + 10, 26], fill="#946A44")
        d.line([x0 + 1, 12, x0 + 10, 12], fill="#A87B4F")
        d.line([x0 + 1, 26, x0 + 10, 26], fill="#4E3727")
        d.rectangle([x0 + 9, 18, x0 + 10, 20], fill="#4A4A44")
        d.point((x0 + 9, 18), fill="#8A8A80")
    # 台上：纸卷、卷轴、一摞委托单
    d.rectangle([3, 0, 9, 2], fill="#E6D6B4")
    d.line([3, 0, 9, 0], fill="#F6EEDC")
    d.line([3, 2, 9, 2], fill="#C9B492")
    d.rectangle([12, 0, 19, 3], fill=CREAM)
    d.line([12, 3, 19, 3], fill="#C9B492")
    d.rectangle([22, 1, 28, 3], fill="#DCC9A2")
    d.line([22, 1, 28, 1], fill="#EFE3C6")
    return im


# ---------------- 仓库道具（公会版，比海岸素材亮一档） ----------------
def barrel_guild():
    """1x1 格 = 16x16：木桶（鼓腹 + 两道铁箍 + 顶盖）"""
    im = img(16, 16)
    d = d_of(im)
    d.polygon([(4, 2), (11, 2), (13, 6), (13, 11), (11, 15), (4, 15), (2, 11), (2, 6)], fill=WOOD)
    # 桶板
    for x in (4, 6, 8, 10, 12):
        d.line([x, 4, x, 13], fill="#7A5433")
    # 明暗
    d.line([2, 6, 2, 11], fill="#5A3E2A")
    d.line([3, 4, 3, 14], fill="#A87B4F")
    d.line([12, 4, 12, 14], fill="#5A3E2A")
    # 铁箍
    for y in (5, 10):
        d.rectangle([2, y, 13, y + 1], fill="#5E564B")
        d.line([3, y, 12, y], fill="#8A7F70")
    # 顶盖
    d.ellipse([3, 0, 12, 4], fill="#B98E5E")
    d.ellipse([4, 1, 11, 3], fill="#8A6440")
    d.point((6, 1), fill="#A87B4F")
    # 底
    d.line([4, 15, 11, 15], fill="#3B2A1E")
    return im


def crate_guild():
    """1x1 格 = 16x16：木箱（板缝 + X 斜撑 + 铁角）"""
    im = img(16, 16)
    d = d_of(im)
    d.rectangle([1, 3, 14, 15], fill="#3F2C1F")
    d.rectangle([2, 4, 13, 14], fill="#8A6440")
    d.line([2, 4, 13, 4], fill="#A87B4F")
    d.line([2, 8, 13, 8], fill="#6A4A30")
    d.line([2, 12, 13, 12], fill="#6A4A30")
    d.line([3, 5, 12, 13], fill="#6A4A30")
    d.line([12, 5, 3, 13], fill="#6A4A30")
    d.rectangle([1, 3, 14, 15], outline="#2E2118")
    for x, y in [(2, 4), (12, 4), (2, 13), (12, 13)]:
        d.rectangle([x, y, x + 1, y + 1], fill="#7A6E5F")
    d.line([2, 15, 13, 15], fill="#3B2A1E")
    return im


def chest_guild():
    """1x1 格 = 16x16：拱盖木箱（铁箍 + 金锁扣）"""
    im = img(16, 16)
    d = d_of(im)
    d.rectangle([1, 7, 14, 15], fill="#4A3327")
    d.rectangle([2, 8, 13, 14], fill="#8A6440")
    d.line([2, 8, 13, 8], fill="#A87B4F")
    d.pieslice([1, 1, 14, 14], 180, 360, fill="#4A3327")
    d.pieslice([2, 2, 13, 13], 180, 360, fill="#8A6440")
    d.pieslice([3, 3, 12, 12], 180, 360, fill="#9A7250")
    d.line([1, 7, 14, 7], fill="#2E2118")
    d.line([2, 8, 13, 8], fill="#B98E5E")
    for x in (3, 11):
        d.line([x, 3, x, 14], fill="#5E564B")
        d.line([x + 1, 4, x + 1, 13], fill="#7A6E5F")
    d.rectangle([7, 6, 8, 9], fill=GOLD)
    d.point((7, 7), fill=GOLD_L)
    d.line([2, 15, 13, 15], fill="#3B2A1E")
    return im


def plant():
    """1x1.5 格 = 16x24：楼梯下的盆花"""
    im = img(16, 24)
    d = d_of(im)
    # 叶子
    leaf_d, leaf, leaf_l = "#4C6B3C", "#63854B", "#7FA05D"
    d.polygon([(8, 12), (2, 2), (7, 6)], fill=leaf_d)
    d.polygon([(8, 12), (14, 3), (10, 7)], fill=leaf)
    d.polygon([(8, 12), (5, 1), (9, 6)], fill=leaf_l)
    d.polygon([(8, 12), (1, 8), (6, 9)], fill=leaf)
    d.polygon([(8, 12), (15, 9), (10, 10)], fill=leaf_d)
    # 花盆
    d.polygon([(3, 13), (13, 13), (12, 21), (4, 21)], fill="#9C5B3F")
    d.rectangle([3, 13, 13, 14], fill="#B87A57")
    d.line([4, 21, 12, 21], fill="#6E3E2A")
    d.point((5, 15), fill="#B87A57")
    # 阴影
    d.line([3, 22, 13, 22], fill="#2E2118")
    return im


# ---------------- 壁炉 ----------------
def fireplace():
    """3x6 格 = 48x96：上段烟囱石体 + 中段木壁炉台 + 拱形炉膛（火占满膛口）+ 地面炉台。
    贴图贴墙放，顶边与房梁平，底边落在墙脚线，壁炉才像"长在墙上"而不是落地的炉子。"""
    im = img(48, 96)
    d = d_of(im)
    stone, stone_dk, stone_lt, stone_sh = "#BCA88A", "#9C8664", "#CFBB99", "#7F6C4F"

    # --- 烟囱石体（上段：加宽到几乎与壁炉台齐平，读作一整块石砌体） ---
    d.rectangle([3, 0, 44, 57], fill=stone)
    d.line([3, 0, 3, 57], fill=stone_sh)
    d.line([44, 0, 44, 57], fill=stone_sh)
    rng = random.Random(23)
    row = 0
    y = 2
    while y < 56:
        h = rng.choice([6, 7, 8])
        d.line([3, y, 44, y], fill=stone_dk)
        off = 0 if row % 2 == 0 else 6
        for x in range(3 + off, 45, 12):
            d.line([x, y, x, min(y + h - 1, 56)], fill=stone_dk)
            d.line([max(x + 1, 4), y + 1, min(x + 10, 43), y + 1], fill=stone_lt)
        y += h
        row += 1
    # 石面颗粒 + 烟熏
    for _ in range(40):
        d.point((rng.randrange(5, 43), rng.randrange(3, 55)),
                fill=stone_lt if rng.random() < 0.45 else stone_sh)
    d.point((rng.randrange(10, 20), rng.randrange(6, 20)), fill="#9C8C72")

    # --- 木壁炉台 ---
    d.rectangle([0, 57, 47, 58], fill="#C09663")
    d.rectangle([0, 59, 47, 62], fill=WOOD_D)
    d.line([0, 62, 47, 62], fill="#3B2A1E")
    d.line([0, 57, 0, 62], fill="#B98E5E")
    d.line([47, 57, 47, 62], fill="#3B2A1E")
    d.point((23, 60), fill="#C69E4E")   # 台面铜钉

    # --- 炉膛石框 ---
    d.rectangle([6, 63, 41, 89], fill=stone)
    d.line([6, 63, 6, 89], fill=stone_dk)
    d.line([41, 63, 41, 89], fill=stone_dk)
    d.line([6, 63, 41, 63], fill=stone_lt)
    # 拱形膛口
    d.polygon([(12, 89), (12, 72), (15, 68), (32, 68), (35, 72), (35, 89)], fill="#241C18")
    d.polygon([(13, 89), (13, 73), (16, 70), (31, 70), (34, 73), (34, 89)], fill="#2C231C")
    # 膛壁受火面 + 后壁
    d.rectangle([13, 76, 20, 89], fill="#4A3628")
    d.rectangle([27, 76, 34, 89], fill="#3E2D22")
    d.rectangle([20, 74, 27, 89], fill="#1C1512")
    # 石框受光（左亮右暗）
    d.line([7, 64, 7, 88], fill=stone_lt)
    d.line([10, 65, 10, 88], fill="#9C8E78")
    # 膛口上缘烟熏 + 框内暗边（避免石框读成"挂画的框"）
    d.line([12, 68, 35, 68], fill="#5A4636")
    d.line([12, 69, 35, 69], fill="#6E5744")
    d.line([6, 63, 41, 63], fill=stone_lt)
    d.line([11, 89, 36, 89], fill="#7A6852")
    for _ in range(26):
        d.point((rng.randrange(11, 36), rng.randrange(68, 76)), fill="#1A1310")
    # 石框砌缝（左右竖条 + 顶部横条），让石框不是一块平板色
    for y in (71, 79, 86):
        d.line([6, y, 11, y], fill=stone_dk)
        d.line([36, y, 41, y], fill=stone_dk)
        d.line([7, y + 1, 10, y + 1], fill=stone_lt)
        d.line([37, y + 1, 40, y + 1], fill=stone_lt)
    for x in (18, 27, 35):
        d.line([x, 63, x, 67], fill=stone_dk)

    # --- 火 ---
    d.rectangle([14, 85, 33, 89], fill=WOOD_DD)          # 柴堆
    d.line([16, 86, 31, 86], fill="#3B2A1E")
    # 火焰收窄压矮，膛口上部留出熏黑的暗腔
    d.polygon([(16, 89), (18, 82), (20, 85), (22, 78), (24, 85), (26, 76),
               (28, 84), (30, 80), (32, 89)], fill=FIRE1)
    d.polygon([(18, 89), (20, 84), (22, 87), (24, 80), (26, 87), (28, 82),
               (30, 89)], fill=FIRE2)
    d.polygon([(21, 89), (23, 85), (25, 89)], fill=FIRE3)
    for x in (17, 20, 25, 29, 31):
        d.point((x, 88), fill=FIRE2)

    # --- 地面炉台（灰石台面 + 前沿煤灰，压暗避免读成一块亮搁板） ---
    d.rectangle([2, 89, 45, 93], fill="#9C8A70")
    d.line([2, 89, 45, 89], fill="#B9A88C")
    d.line([3, 92, 44, 92], fill="#7C6A54")
    d.rectangle([3, 93, 44, 95], fill="#5E4E3C")
    d.rectangle([12, 90, 35, 92], fill="#4E4438")     # 落灰
    d.line([13, 90, 34, 90], fill="#3A322A")
    return im


# ---------------- 委托板 ----------------
def board():
    """2.25x2.6 格 = 36x42：木框 + 钉住的委托单（3 列 9 张）+ 板下投影
    缩短到精修图里两块板并排的宽度，墙面不再被两块 48 宽的板占满。"""
    im = img(36, 42)
    d = d_of(im)
    # 投影（贴墙、向左下）
    d.rectangle([2, 3, 35, 41], fill="#2E2118")
    # 外框
    d.rectangle([0, 0, 33, 39], fill=WOOD_D)
    d.rectangle([1, 1, 32, 38], fill="#5C4028")
    d.rectangle([0, 0, 33, 2], fill=WOOD_L)
    d.rectangle([0, 37, 33, 39], fill=WOOD_DD)
    d.line([0, 0, 0, 39], fill=WOOD_L)
    d.line([33, 0, 33, 39], fill=WOOD_DD)
    # 板面木纹
    for y in range(4, 37, 5):
        d.line([2, y, 31, y], fill="#5C4029")
    rng = random.Random(7)
    papers = [(3, 3, 8, 9), (13, 4, 7, 8), (22, 3, 9, 10),
              (4, 14, 7, 9), (12, 15, 9, 8), (23, 14, 8, 9),
              (3, 25, 9, 9), (14, 26, 8, 9), (24, 26, 7, 7)]
    for i, (x, y, w, h) in enumerate(papers):
        tone = "#EFE3C8" if i % 3 else "#E3D5B6"
        d.rectangle([x, y, x + w, y + h], fill=tone)
        d.line([x, y + h, x + w, y + h], fill="#B9A587")     # 纸下边阴影
        # 钉
        d.point((x + w // 2, y + 1), fill="#3B2E24")
        d.point((x + w // 2, y), fill="#8A6440")
        # 字
        for ly in range(y + 3, y + h - 1, 2):
            d.line([x + 1, ly, x + w - 1, ly], fill="#B3A084")
        if i in (1, 5, 7):
            d.ellipse([x + w - 4, y + h - 4, x + w - 2, y + h - 2], fill=RED)
    return im


# ---------------- 授勋台 ----------------
def dais():
    """2x2 格 = 32x32"""
    im = img(32, 32)
    d = d_of(im)
    d.rectangle([0, 12, 31, 31], fill=WOOD_D)
    d.rectangle([0, 12, 31, 15], fill=WOOD_L)
    d.rectangle([3, 4, 28, 19], fill=WOOD)
    d.rectangle([3, 4, 28, 6], fill=WOOD_L)
    d.rectangle([6, 7, 25, 17], fill=RED)
    d.rectangle([6, 7, 25, 8], fill=RED_L)
    d.rectangle([6, 15, 25, 17], fill=RED_D)
    d.rectangle([12, 9, 20, 14], fill=CREAM)   # 册子
    d.line([16, 9, 16, 14], fill=WALL_SH)
    return im


# ---------------- 地图桌 ----------------
def table():
    """3x2.75 格 = 48x44：侧视圆桌（椭圆桌面 + 四条腿 + 横撑），桌上摊地图、立蜡烛、墨水瓶"""
    im = img(48, 44)
    d = d_of(im)
    # 地面投影
    d.ellipse([3, 38, 45, 43], fill=(24, 12, 8, 85))
    # 腿 + 横撑
    for x in (8, 12, 33, 37):
        d.rectangle([x, 22, x + 2, 40], fill="#4A3327")
        d.line([x, 22, x, 40], fill="#5E4330")
    d.rectangle([10, 31, 39, 32], fill="#4A3327")
    # 桌面厚度
    d.ellipse([0, 12, 47, 25], fill="#4E3727")
    d.ellipse([0, 11, 47, 23], fill="#5E422C")
    # 桌面
    d.ellipse([1, 6, 46, 19], fill="#8A6440")
    d.ellipse([3, 7, 44, 16], fill="#9A7250")
    d.arc([3, 7, 44, 18], 195, 345, fill="#B08A62")
    # 桌沿高光
    d.line([4, 12, 43, 12], fill="#A87B4F")

    # 摊开的地图（略歪；压一档亮度，避免 4× 下桌面糊成一块白盘）
    d.polygon([(9, 14), (19, 8), (33, 8), (37, 12), (34, 18), (13, 18)], fill="#BFA87C")
    d.polygon([(11, 13), (20, 9), (32, 9), (35, 12), (33, 16), (14, 16)], fill="#D2BE92")
    d.line([14, 13, 22, 10], fill="#8FA37C")
    d.line([22, 10, 29, 13], fill="#8FA37C")
    d.line([29, 13, 33, 11], fill="#8FA37C")
    d.point((20, 13), fill="#B85A4B")
    d.point((27, 11), fill="#B85A4B")
    # 海岸线 / 航线虚线 / 折痕 / 罗盘
    d.line([13, 15, 19, 13], fill="#9A865E")
    d.line([24, 12, 30, 14], fill="#9A865E")
    for mx in range(15, 31, 3):
        d.point((mx, 16), fill="#B3A084")
    d.line([23, 9, 23, 16], fill="#C9B492")
    d.ellipse([12, 9, 17, 14], outline="#9A865E")
    d.point((14, 11), fill="#9A865E")
    d.point((15, 12), fill="#9A865E")
    # 卷起来的第二张地图
    d.rectangle([5, 15, 13, 18], fill="#D9C69C")
    d.line([5, 15, 13, 15], fill="#F0E4C6")
    d.line([5, 18, 13, 18], fill="#B9A587")
    # 蜡烛
    d.rectangle([36, 1, 39, 10], fill="#E6D6B4")
    d.line([36, 1, 36, 10], fill="#F6EEDC")
    d.line([39, 1, 39, 10], fill="#C9B492")
    d.rectangle([36, 10, 39, 11], fill="#B9A587")
    d.polygon([(36, 0), (38, -2), (39, 1), (37, 2)], fill=FIRE2)
    d.point((38, 1), fill=FIRE3)
    # 墨水瓶
    d.rectangle([5, 10, 8, 14], fill="#2A211C")
    d.point((6, 10), fill="#4A3628")
    return im


def stool():
    """1x1 格 = 16x14：侧视圆凳（座面 + 三条腿 + 投影）"""
    im = img(16, 14)
    d = d_of(im)
    d.ellipse([2, 10, 14, 13], fill=(24, 12, 8, 80))
    for x in (4, 9, 12):
        d.line([x, 7, x, 12], fill="#4A3327")
    d.rectangle([2, 5, 13, 9], fill="#5E422C")
    d.ellipse([1, 3, 14, 9], fill="#6A4A30")
    d.ellipse([2, 3, 13, 8], fill="#8A6440")
    d.ellipse([4, 4, 11, 7], fill="#9A7250")
    d.point((6, 4), fill="#B08A62")
    return im


# ---------------- 旗帜 ----------------
def banner():
    """1x2 格 = 16x32"""
    im = img(16, 32)
    d = d_of(im)
    d.polygon([(1, 0), (14, 0), (14, 24), (7, 31), (1, 24)], fill=CREAM)
    d.polygon([(1, 0), (14, 0), (14, 2), (1, 2)], fill="#E4D8BE")
    d.line([1, 0, 1, 23], fill="#D9CBAC")
    # 金杖徽记
    d.line([7, 8, 7, 21], fill=GOLD)
    d.line([4, 12, 10, 12], fill=GOLD)
    d.line([5, 15, 9, 15], fill=GOLD)
    return im


# ---------------- 地毯 ----------------
def rug_red():
    """4x2.75 格 = 64x44：深红地毯，双道边框 + 小菱形纹 + 下缘流苏"""
    im = img(64, 44)
    d = d_of(im)
    # 投影
    d.rectangle([3, 5, 62, 43], fill=(24, 12, 8, 70))
    # 流苏
    for x in range(2, 63, 3):
        d.line([x, 39, x, 41], fill="#5E2C26")
    # 外框
    d.rectangle([1, 1, 62, 38], fill="#5E2C26")
    d.rectangle([2, 2, 61, 37], fill="#7A3A32")
    # 内边带
    d.rectangle([5, 5, 58, 34], fill="#6B312B")
    d.rectangle([6, 6, 57, 33], fill="#8A4239")
    d.rectangle([8, 8, 55, 31], fill="#8F453B")
    # 边带描线（深浅两道）
    d.rectangle([6, 6, 57, 33], outline="#9A4E44")
    d.rectangle([7, 7, 56, 32], outline="#6B312B")
    # 顶部受光 / 底部背光
    d.line([2, 2, 61, 2], fill="#96534A")
    d.line([6, 6, 57, 6], fill="#A85B4F")
    d.line([2, 37, 61, 37], fill="#43201C")
    # 小菱形纹
    for cx in (16, 32, 48):
        d.polygon([(cx, 12), (cx + 4, 18), (cx, 24), (cx - 4, 18)], outline="#9A4E44")
        d.point((cx, 18), fill=GOLD)
    for cx in (24, 40):
        d.point((cx, 27), fill="#9A4E44")
    return im


def rug_fur():
    """4.5x3.5 格 = 72x56：兽皮毯。用遮罩取轮廓（圆角躯干 + 四爪 + 兽首），再外扩一圈深色皮边，
    避免手写多边形时四爪和皮面互相盖住、糊成一团。"""
    from PIL import ImageFilter

    W, H = 72, 56
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    # 躯干 + 兽首 + 四爪 + 皮尾：小爪短粗，避免轮廓摊成海星
    md.rounded_rectangle([8, 9, 63, 44], radius=9, fill=255)   # 躯干
    md.ellipse([28, 1, 44, 17], fill=255)                      # 兽首
    md.polygon([(3, 13), (12, 11), (13, 24), (5, 23)], fill=255)   # 左前爪
    md.polygon([(59, 11), (68, 13), (66, 23), (58, 24)], fill=255)  # 右前爪
    md.polygon([(11, 38), (20, 38), (19, 51), (12, 48)], fill=255)  # 左后爪
    md.polygon([(51, 38), (60, 38), (59, 48), (52, 51)], fill=255)  # 右后爪
    md.polygon([(32, 42), (40, 42), (36, 54)], fill=255)            # 皮尾

    outer = mask.filter(ImageFilter.MaxFilter(3))
    rim = mask.filter(ImageFilter.MinFilter(3))
    body_m = mask.filter(ImageFilter.MinFilter(5))

    im = img(W, H)
    d = d_of(im)
    # 投影
    shadow = Image.new("L", (W, H), 0)
    ImageDraw.Draw(shadow).ellipse([6, 14, 66, 53], fill=64)
    im.paste((26, 14, 8, 70), (0, 0), shadow)

    # 三层：深皮边 → 亮皮边 → 皮面
    im.paste((84, 57, 31, 255), (0, 0), outer)
    im.paste((138, 101, 64, 255), (0, 0), rim)
    im.paste((174, 133, 87, 255), (0, 0), body_m)

    # 腹部浅色（裁在皮面内）
    belly = Image.new("L", (W, H), 0)
    ImageDraw.Draw(belly).ellipse([22, 21, 49, 35], fill=255)
    belly = Image.composite(belly, Image.new("L", (W, H), 0), body_m)
    belly_in = Image.new("L", (W, H), 0)
    ImageDraw.Draw(belly_in).ellipse([25, 23, 46, 32], fill=255)
    im.paste((179, 138, 91, 255), (0, 0), belly)
    im.paste((182, 141, 94, 255), (0, 0), Image.composite(belly_in, Image.new("L", (W, H), 0), body_m))

    # 沿皮边的顺毛：只在深/亮皮边这一圈画
    rng = random.Random(9)
    edge_band = Image.eval(rim, lambda v: 255 if v > 0 else 0)
    body_px = body_m.load()
    for _ in range(160):
        x, y = rng.randrange(1, W - 1), rng.randrange(1, H - 1)
        if body_px[x, y] > 0:
            continue
        if edge_band.getpixel((x, y)) == 0:
            continue
        vx, vy = 36 - x, 28 - y
        ln = (vx * vx + vy * vy) ** 0.5 or 1.0
        d.line([x, y, x + vx / ln * 2.0, y + vy / ln * 2.0],
               fill="#9C7449" if rng.random() < 0.75 else "#C2A173")

    # 兽首：耳 + 吻 + 眼
    d.polygon([(31, 9), (29, 2), (35, 5)], fill="#54391F")
    d.polygon([(41, 9), (43, 2), (37, 5)], fill="#54391F")
    d.ellipse([32, 8, 40, 16], fill=(192, 154, 108, 255))
    d.point((33, 6), fill=INK)
    d.point((39, 6), fill=INK)
    d.point((35, 11), fill="#6E4E32")
    d.point((36, 11), fill="#6E4E32")
    d.line([34, 13, 37, 13], fill="#6E4E32")
    return im


def bench():
    """4x1.25 格 = 64x20：靠墙长凳（座面 + 前裙 + 四条腿）"""
    im = img(64, 20)
    d = d_of(im)
    # 座面
    d.rectangle([0, 2, 63, 6], fill=WOOD)
    d.line([0, 2, 63, 2], fill="#C09663")
    d.line([0, 3, 63, 3], fill=WOOD_L)
    # 前裙
    d.rectangle([1, 7, 62, 9], fill=WOOD_D)
    d.line([1, 9, 62, 9], fill=WOOD_DD)
    # 腿
    for x in [3, 17, 44, 58]:
        d.rectangle([x, 9, x + 2, 18], fill=WOOD_DD)
        d.line([x, 9, x, 17], fill=WOOD_D)
    # 地面投影
    d.line([2, 19, 61, 19], fill="#2E2118")
    return im


def shield():
    im = img(16, 16)
    d = d_of(im)
    d.polygon([(2, 1), (13, 1), (13, 8), (7, 15), (2, 8)], fill="#9A4438", outline=WOOD_DD)
    d.polygon([(4, 3), (11, 3), (11, 8), (7, 13), (4, 8)], fill="#B85A4B")
    d.line([7, 4, 7, 11], fill=GOLD)
    d.line([5, 6, 9, 6], fill=GOLD)
    return im


def stairs():
    """4x6.5 格 = 64x104：向右上走的实心木楼梯，梯顶没入上层楼板/房梁，
    8 级、每级宽 8 升 12，读作"通到二楼"而不是断在半空的几级台阶。"""
    im = img(64, 104)
    d = d_of(im)
    steps = 8
    sw, rise = 8, 12
    # 梯段实体（比踢面暗一档，靠踢面/踏面的亮差读出阶梯）
    profile = [(0, 103), (0, 96)]
    for i in range(steps):
        x = i * sw
        y = 96 - i * rise
        profile += [(x, y), (x + sw, y)]
    profile += [(64, 103)]
    d.polygon(profile, fill="#8F6743")
    # 每级：踢面 + 踏面 + 前沿高光 + 踏面下鼻影
    for i in range(steps):
        x = i * sw
        y = 96 - i * rise
        d.rectangle([x, y + 3, x + 7, y + 11], fill="#A87C52")
        d.line([x, y + 3, x, y + 11], fill="#C79B6C")
        d.line([x + 7, y + 3, x + 7, y + 11], fill="#6A4A30")
        d.rectangle([x, y, x + 7, y + 2], fill="#D2AA7A")
        d.line([x, y, x + 7, y], fill="#D8B183")
        d.line([x, y + 3, x + 7, y + 3], fill="#4A3327")
    # 梯脚落影
    d.rectangle([0, 98, 63, 103], fill="#4A3327")
    d.line([0, 98, 63, 98], fill=(26, 14, 8, 110))
    # 梯顶一直顶到房间上沿（被上沿裁掉），读作"继续通到楼上"
    d.rectangle([56, 0, 63, 13], fill="#8F6743")
    d.line([56, 0, 63, 0], fill="#D2AA7A")
    d.line([56, 3, 63, 3], fill="#4A3327")
    d.line([56, 0, 56, 13], fill="#C79B6C")
    # 扶手线：按梯段坡度算高度，立柱长度跟着扶手走，杆和柱才连得住
    def rail_y(px: int) -> float:
        return 84.0 - (px - 2) * (72.0 / 52.0)
    # 栏杆立柱：两级一根
    for i in range(0, steps, 2):
        x = i * sw + 3
        y = 96 - i * rise
        top = int(round(rail_y(x))) + 2
        if top >= y:
            continue
        d.rectangle([x, top, x + 1, y], fill="#8A6440")
        d.line([x, top, x, y], fill="#B0865A")
        d.line([x, top, x + 1, top], fill="#C09663")
    # 扶手（沿梯段斜面，收到上沿）
    d.polygon([(2, 83), (54, 9), (54, 13), (2, 87)], fill="#8A6440")
    d.line([2, 83, 54, 9], fill="#D2AA7A")
    d.line([2, 87, 54, 13], fill="#4A3327")
    # 起步柱
    d.rectangle([0, 80, 5, 101], fill="#6A4A30")
    d.line([0, 80, 0, 101], fill="#8A6440")
    d.line([5, 80, 5, 101], fill="#4A3327")
    d.rectangle([0, 78, 5, 80], fill="#B98E5E")
    d.line([0, 78, 5, 78], fill="#D2AA7A")
    return im


def chair():
    """1x1.5 格 = 16x24，高背木椅"""
    im = img(16, 24)
    d = d_of(im)
    d.rectangle([3, 0, 12, 15], fill=WOOD_D)
    d.rectangle([4, 1, 11, 14], fill=WOOD)
    d.line([7, 3, 7, 12], fill=WOOD_D)
    d.rectangle([2, 12, 13, 16], fill=RED)
    d.rectangle([2, 16, 13, 18], fill=RED_D)
    d.rectangle([3, 18, 4, 23], fill=WOOD_DD)
    d.rectangle([11, 18, 12, 23], fill=WOOD_DD)
    return im


def badge(idx):
    im = img(8, 8)
    d = d_of(im)
    colors = ["#80583A", "#5E7A6E", "#B0B0AC", "#C69E4E", "#7B8EA8", "#5C4E44"]
    base = colors[idx]
    d.ellipse([0, 0, 7, 7], fill=base, outline="#3B2E24")
    d.point((2, 2), fill="#FFFFFF")
    return im


def door_guild():
    """2x3 格 = 32x48：公会大门（木框 + 双扇竖板门 + 铁箍 + 门环 + 门槛）"""
    im = img(32, 48)
    d = d_of(im)
    # 门框
    d.rectangle([0, 0, 31, 47], fill="#4A3327")
    d.rectangle([1, 1, 30, 46], fill="#8A6440")
    d.line([1, 1, 30, 1], fill="#B98E5E")
    d.line([1, 1, 1, 46], fill="#A87B4F")
    # 门洞
    d.rectangle([4, 4, 27, 46], fill="#5E422C")
    # 双扇门
    for x0 in (4, 16):
        d.rectangle([x0, 4, x0 + 11, 44], fill="#7A5433")
        d.rectangle([x0 + 1, 5, x0 + 10, 43], fill="#8A6440")
        # 竖板缝
        for x in (x0 + 3, x0 + 6, x0 + 9):
            d.line([x, 5, x, 43], fill="#6E4E32")
        d.line([x0 + 1, 5, x0 + 10, 5], fill="#A87B4F")
    # 中缝
    d.line([15, 4, 15, 44], fill="#3B2A1E")
    d.line([16, 4, 16, 44], fill="#A87B4F")
    # 铁箍
    for y in (13, 33):
        d.rectangle([4, y, 27, y + 2], fill="#4A4A44")
        d.line([4, y, 27, y], fill="#8A8A80")
        for x in range(6, 27, 5):
            d.point((x, y + 1), fill="#9A9A90")
    # 门环
    for x in (12, 19):
        d.ellipse([x - 2, 22, x + 2, 27], outline="#4A4A44")
        d.point((x, 22), fill="#9A9A90")
    # 门槛
    d.rectangle([0, 44, 31, 47], fill="#6A6259")
    d.line([0, 44, 31, 44], fill="#8E867A")
    d.line([0, 47, 31, 47], fill="#3B2A1E")
    return im


def tapestry():
    """2.5x1.75 格 = 40x28：公会挂毯（木杆 + 深红布 + 金边 + 金杖徽记）"""
    im = img(40, 28)
    d = d_of(im)
    # 墙面投影
    d.polygon([(4, 4), (38, 4), (38, 25), (20, 27), (4, 25)], fill=(24, 12, 8, 55))
    # 布面
    d.polygon([(4, 7), (35, 7), (35, 24), (20, 26), (5, 24)], fill="#7C3B33")
    d.polygon([(6, 9), (33, 9), (33, 22), (20, 24), (7, 22)], fill="#8A4239")
    # 金边
    d.line([4, 7, 35, 7], fill=GOLD)
    d.line([5, 8, 5, 24], fill="#C69E4E")
    d.line([34, 8, 34, 24], fill="#A87F3A")
    d.line([5, 24, 20, 26], fill="#B98E3E")
    d.line([35, 24, 20, 26], fill="#9A7433")
    # 下缘流苏
    for x in range(7, 34, 3):
        d.point((x, 25), fill="#5A2B26")
    # 金杖徽记
    d.line([20, 11, 20, 21], fill=GOLD)
    d.line([16, 14, 24, 14], fill=GOLD)
    d.line([17, 17, 23, 17], fill=GOLD)
    d.point((20, 10), fill=GOLD_L)
    # 木杆 + 两端球头
    d.rectangle([1, 3, 38, 5], fill="#6A4A30")
    d.line([1, 3, 38, 3], fill="#C09663")
    d.line([1, 5, 38, 5], fill="#3B2A1E")
    d.ellipse([0, 2, 3, 5], fill="#8A6440")
    d.ellipse([36, 2, 39, 5], fill="#8A6440")
    return im


# ---------------- 输出 ----------------
assets = {
    "floor_room.png": floor_room(),
    "wall_plaster.png": wall_atlas(),
    "timber.png": timber(),
    "beam_h.png": beam_h(),
    "post_v.png": post_v(),
    "brace.png": brace(),
    "counter_front.png": counter_front(),
    "counter_side.png": counter_side(),
    "fireplace.png": fireplace(),
    "quest_board.png": board(),
    "dais.png": dais(),
    "map_table.png": table(),
    "stool.png": stool(),
    "banner.png": banner(),
    "rug_red.png": rug_red(),
    "rug_fur.png": rug_fur(),
    "bench.png": bench(),
    "barrel_guild.png": barrel_guild(),
    "crate_guild.png": crate_guild(),
    "chest_guild.png": chest_guild(),
    "plant.png": plant(),
    "shield.png": shield(),
    "stairs.png": stairs(),
    "chair.png": chair(),
    "door_guild.png": door_guild(),
    "tapestry.png": tapestry(),
}
for i in range(6):
    assets["badge_%d.png" % i] = badge(i)

for name, im in assets.items():
    im.save(os.path.join(OUT, name))

# ---- 预览图（4x，深色底）----
cell = 4
pad = 12
max_w = 1200
preview = Image.new("RGB", (max_w, 900), (43, 37, 32))
px, py, row_h = pad, pad, 0
for name, im in assets.items():
    big = im.resize((im.width * cell, im.height * cell), Image.NEAREST)
    if px + big.width + pad > max_w:
        px = pad
        py += row_h + pad
        row_h = 0
    preview.paste(big, (px, py), big)
    px += big.width + pad
    row_h = max(row_h, big.height)
preview = preview.crop((0, 0, max_w, min(900, py + row_h + pad)))
preview.save(PREVIEW)
print("assets:", len(assets), "->", OUT)


