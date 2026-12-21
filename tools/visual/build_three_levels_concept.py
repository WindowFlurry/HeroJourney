"""Design concept boards for the unified lighting / decor / audio pass on
Oathbreak Abbey and Red Ash Coast.

Uses real in-game captures from docs/visual/concept/three_levels/before/ and
applies an approximate colour-grade + light-pool + particle mock-up, then
composes annotated before/after boards. These are design intent images only;
the real parameters are calibrated in-engine later.
"""

from __future__ import annotations

import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "docs", "visual", "concept", "three_levels")
BEFORE = os.path.join(OUT, "before")
BIRCH_REF = os.path.join(ROOT, "docs", "visual", "captures", "spawn_final.png")

FONT = "C:/Windows/Fonts/msyh.ttc"
FONT_B = "C:/Windows/Fonts/msyhbd.ttc"

BG = (15, 18, 26)
PANEL = (26, 31, 43)
PANEL_2 = (20, 24, 34)
LINE = (58, 66, 84)
GOLD = (242, 210, 138)
GOLD_DIM = (176, 142, 84)
TEXT = (232, 226, 212)
MUTED = (156, 164, 180)
WARM = (255, 158, 84)
COOL = (138, 174, 245)
RED = (230, 116, 92)


def F(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(FONT_B if bold else FONT, size)


def smoothstep(e0: float, e1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def blur_mask(size: tuple[int, int], draw_fn, radius: float = 14.0) -> np.ndarray:
    layer = Image.new("L", size, 0)
    d = ImageDraw.Draw(layer)
    draw_fn(d)
    layer = layer.filter(ImageFilter.GaussianBlur(radius))
    return np.asarray(layer, dtype=np.float32) / 255.0


def soft_blob(arr: np.ndarray, cx: float, cy: float, rx: float, ry: float, color, alpha: float, power: float = 2.0) -> None:
    h, w, _ = arr.shape
    x0, x1 = max(0, int(cx - rx * 1.6)), min(w, int(cx + rx * 1.6) + 1)
    y0, y1 = max(0, int(cy - ry * 1.6)), min(h, int(cy + ry * 1.6) + 1)
    if x0 >= x1 or y0 >= y1:
        return
    ys, xs = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    nx = (xs - cx) / max(rx, 1.0)
    ny = (ys - cy) / max(ry, 1.0)
    r = np.sqrt(nx * nx + ny * ny)
    fall = np.clip(1.0 - r, 0.0, 1.0) ** power
    col = np.array(color, dtype=np.float32) / 255.0
    arr[y0:y1, x0:x1, :] += fall[..., None] * col[None, None, :] * alpha


def contact_shadow(arr: np.ndarray, cx: float, cy: float, rx: float, ry: float, alpha: float = 0.45, power: float = 1.6) -> None:
    h, w, _ = arr.shape
    x0, x1 = max(0, int(cx - rx * 1.4)), min(w, int(cx + rx * 1.4) + 1)
    y0, y1 = max(0, int(cy - ry * 1.6)), min(h, int(cy + ry * 1.6) + 1)
    if x0 >= x1 or y0 >= y1:
        return
    ys, xs = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    nx = (xs - cx) / max(rx, 1.0)
    ny = (ys - cy) / max(ry, 1.0)
    r = np.sqrt(nx * nx + ny * ny)
    fall = np.clip(1.0 - r, 0.0, 1.0) ** power
    arr[y0:y1, x0:x1, :] *= (1.0 - fall[..., None] * alpha)


def simulate(src: str, *, canvas=(1.0, 1.0, 1.0), exposure=1.0, saturation=1.0, contrast=1.0,
             lift=(0.012, 0.016, 0.030), shadow_tint=(0.62, 0.70, 0.92), highlight_tint=(1.0, 0.88, 0.72),
             split=0.35, vignette=0.42, grain=0.03, directional=0.0, shadows=None, glows=None,
             blobs=None, motes=None, seed=7) -> Image.Image:
    img = Image.open(src).convert("RGB")
    w0, h0 = img.size
    arr = np.asarray(img, dtype=np.float32) / 255.0
    if shadows:
        for s in shadows:
            contact_shadow(arr, *s)
    arr *= np.array(canvas, dtype=np.float32)[None, None, :]
    arr *= exposure
    lum = arr @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    arr = lum[..., None] + (arr - lum[..., None]) * saturation
    arr = (arr - 0.5) * contrast + 0.5 + np.array(lift, dtype=np.float32)[None, None, :]
    hi = smoothstep(0.45, 1.0, lum)[..., None] * split
    lo = (1.0 - smoothstep(0.0, 0.55, lum))[..., None] * split
    st = np.array(shadow_tint, dtype=np.float32)
    ht = np.array(highlight_tint, dtype=np.float32)
    arr = arr * (1.0 - hi + hi * ht[None, None, :])
    arr = arr * (1.0 - lo + lo * st[None, None, :])
    if blobs:
        for b in blobs:
            soft_blob(arr, *b)
    if glows:
        for g in glows:
            soft_blob(arr, *g)
    if motes:
        for m in motes:
            soft_blob(arr, *m)
    # vignette
    ys, xs = np.mgrid[0:h0, 0:w0].astype(np.float32)
    u = xs / max(w0 - 1, 1)
    v = ys / max(h0 - 1, 1)
    if directional > 0.0:
        dl = np.clip(u * 0.55 + (1.0 - v) * 0.45, 0.0, 1.0)
        arr *= (1.0 - directional) + directional * 1.35 * dl
    d = np.sqrt((u - 0.5) ** 2 + (v - 0.5) ** 2)
    arr *= (1.0 - smoothstep(0.30, 0.80, d) * vignette)[..., None]
    if grain > 0.0:
        rng = np.random.default_rng(seed)
        arr += (rng.random((h0, w0, 1), dtype=np.float32) - 0.5) * grain
    arr = np.clip(arr, 0.0, 1.0)
    return Image.fromarray((arr * 255.0 + 0.5).astype(np.uint8), "RGB")


def scatter_motes(rng: np.random.Generator, count: int, cx: float, cy: float, sx: float, sy: float,
                  color, alpha: float, r_min=3.0, r_max=7.0):
    out = []
    rgb = tuple(int(color[i] * 255) for i in range(3)) if max(color) <= 1.0 else color
    for _ in range(count):
        x = cx + rng.normal(0.0, sx)
        y = cy + rng.normal(0.0, sy)
        r = rng.uniform(r_min, r_max)
        out.append((float(x), float(y), r, r, rgb, float(alpha * rng.uniform(0.5, 1.0)), 2.0))
    return out


# ------------------------------------------------------------------ abbey
def build_abbey_after():
    rng = np.random.default_rng(20261221)
    shadows = [
        (960, 560, 170, 34, 0.50),      # altar / candles
        (470, 190, 130, 26, 0.42),      # pew left
        (1450, 190, 130, 26, 0.42),     # pew right
        (470, 450, 130, 26, 0.38),
        (1450, 450, 130, 26, 0.38),
    ]
    glows = [
        # focus warm candle/altar pool
        (960, 500, 300, 250, WARM, 0.42, 2.0),
        (960, 520, 120, 110, (255, 214, 140), 0.30, 2.2),
        # faint cool moonlight from top-left
        (300, 120, 620, 420, COOL, 0.10, 2.0),
    ]
    blobs = [
        (300, 420, 380, 150, (150, 170, 210), 0.07, 2.0),
        (1650, 760, 420, 170, (150, 170, 210), 0.06, 2.0),
    ]
    motes = scatter_motes(rng, 22, 960, 470, 190, 150, (1.0, 0.80, 0.52), 0.55)
    motes += scatter_motes(rng, 12, 960, 640, 420, 190, (0.62, 0.74, 1.0), 0.30, 2.5, 5.5)
    checkpoint_after = simulate(
        os.path.join(BEFORE, "abbey_checkpoint_before.png"),
        canvas=(0.84, 0.84, 0.98), exposure=1.02, saturation=0.70, contrast=1.09,
        shadow_tint=(0.46, 0.56, 0.88), highlight_tint=(1.0, 0.78, 0.52), split=0.40,
        vignette=0.44, grain=0.018, shadows=shadows, glows=glows, blobs=blobs, motes=motes, seed=11,
    )

    # bell tower: cool stained-glass accent + warm candle pools + dust
    bell_shadows = [
        (960, 380, 300, 40, 0.35),
        (480, 640, 70, 24, 0.4),
        (1420, 620, 70, 24, 0.4),
    ]
    bell_glows = [
        (960, 170, 420, 260, COOL, 0.20, 2.0),
        (480, 430, 200, 190, WARM, 0.24, 2.0),
        (1435, 580, 210, 190, WARM, 0.30, 2.0),
        (300, 120, 560, 360, COOL, 0.08, 2.0),
    ]
    bell_blobs = [
        (1380, 780, 380, 160, (140, 160, 200), 0.07, 2.0),
        (520, 900, 360, 140, (140, 160, 200), 0.06, 2.0),
    ]
    bell_motes = scatter_motes(rng, 20, 960, 360, 330, 190, (1.0, 0.80, 0.52), 0.48)
    bell_motes += scatter_motes(rng, 16, 960, 430, 440, 240, (0.66, 0.78, 1.0), 0.34, 2.5, 5.5)
    bell_after = simulate(
        os.path.join(BEFORE, "abbey_bell_before.png"),
        canvas=(0.84, 0.84, 0.98), exposure=1.02, saturation=0.70, contrast=1.09,
        shadow_tint=(0.46, 0.56, 0.88), highlight_tint=(1.0, 0.78, 0.52), split=0.40,
        vignette=0.44, grain=0.018, shadows=bell_shadows, glows=bell_glows, blobs=bell_blobs, motes=bell_motes, seed=12,
    )
    checkpoint_after.save(os.path.join(OUT, "after_concept_abbey_checkpoint.png"))
    bell_after.save(os.path.join(OUT, "after_concept_abbey_bell.png"))
    return checkpoint_after, bell_after


# ------------------------------------------------------------------ coast
def build_coast_after():
    rng = np.random.default_rng(20261222)
    camp_shadows = [
        (720, 760, 70, 18, 0.5),
        (1120, 640, 180, 34, 0.42),
        (420, 690, 110, 22, 0.35),
        (1420, 780, 90, 24, 0.30),
    ]
    camp_glows = [
        (720, 700, 330, 270, (255, 140, 60), 0.42, 2.0),
        (720, 720, 120, 100, (255, 200, 120), 0.30, 2.2),
        (180, 760, 190, 160, WARM, 0.16, 2.0),   # return sign lantern-ish glow
        (1560, 300, 480, 330, COOL, 0.11, 2.0),  # overcast sky fill
    ]
    camp_blobs = [
        (500, 300, 420, 170, (178, 190, 205), 0.09, 2.0),
        (1500, 860, 420, 150, (178, 190, 205), 0.08, 2.0),
    ]
    embers = scatter_motes(rng, 16, 720, 650, 70, 90, (1.0, 0.55, 0.22), 0.62, 3.0, 6.5)
    embers += scatter_motes(rng, 12, 1120, 620, 260, 120, (0.86, 0.82, 0.70), 0.28, 2.5, 5.5)
    camp_after = simulate(
        os.path.join(BEFORE, "coast_camp_before.png"),
        canvas=(0.80, 0.82, 0.88), exposure=1.0, saturation=0.68, contrast=1.12,
        shadow_tint=(0.58, 0.70, 0.88), highlight_tint=(0.94, 0.95, 1.0), split=0.30,
        vignette=0.40, grain=0.016, shadows=camp_shadows, glows=camp_glows, blobs=camp_blobs, motes=embers, seed=21,
    )

    light_shadows = [
        (520, 340, 230, 34, 0.42),   # keeper hut
        (735, 470, 120, 22, 0.40),   # lighthouse base
        (1450, 520, 55, 16, 0.45),   # brazier
        (1050, 680, 150, 26, 0.38),  # checkpoint altar / candles
        (1370, 790, 60, 16, 0.32),   # lantern post
    ]
    light_glows = [
        (720, 190, 240, 200, (255, 190, 110), 0.30, 2.0),     # lighthouse lamps
        (1450, 470, 210, 190, (255, 150, 70), 0.34, 2.0),     # brazier
        (1050, 640, 280, 220, (255, 180, 100), 0.34, 2.0),    # checkpoint candles
        (1370, 700, 170, 160, (255, 190, 120), 0.22, 2.0),    # lantern post
        (240, 300, 480, 420, COOL, 0.13, 2.0),                # overcast moon fill
    ]
    light_blobs = [
        (300, 850, 460, 170, (185, 195, 205), 0.10, 2.0),
        (1700, 900, 420, 160, (185, 195, 205), 0.08, 2.0),
    ]
    light_motes = scatter_motes(rng, 18, 1050, 610, 260, 150, (1.0, 0.82, 0.55), 0.48)
    light_motes += scatter_motes(rng, 12, 1100, 420, 500, 220, (0.86, 0.88, 0.90), 0.24, 2.5, 5.5)
    lighthouse_after = simulate(
        os.path.join(BEFORE, "coast_lighthouse_before.png"),
        canvas=(0.80, 0.82, 0.88), exposure=1.0, saturation=0.68, contrast=1.12,
        shadow_tint=(0.58, 0.70, 0.88), highlight_tint=(0.94, 0.95, 1.0), split=0.30,
        vignette=0.40, grain=0.016, shadows=light_shadows, glows=light_glows, blobs=light_blobs, motes=light_motes, seed=22,
    )
    camp_after.save(os.path.join(OUT, "after_concept_coast_camp.png"))
    lighthouse_after.save(os.path.join(OUT, "after_concept_coast_lighthouse.png"))
    return camp_after, lighthouse_after


# ------------------------------------------------------------------ board helpers
def fit_image(img: Image.Image, w: int, h: int) -> Image.Image:
    return img.resize((w, h), Image.Resampling.LANCZOS)


def draw_text(draw: ImageDraw.ImageDraw, xy, text: str, size: int = 24, color=TEXT, bold: bool = False, anchor="la"):
    draw.text(xy, text, font=F(size, bold), fill=color, anchor=anchor)


def draw_wrapped(draw: ImageDraw.ImageDraw, x: int, y: int, max_w: int, text: str, size: int = 22,
                 color=TEXT, line_gap: int = 8, bold: bool = False) -> int:
    font = F(size, bold)
    line = ""
    for ch in text:
        if ch == "\n":
            draw.text((x, y), line, font=font, fill=color)
            y += size + line_gap
            line = ""
            continue
        test = line + ch
        if draw.textlength(test, font=font) > max_w and line:
            draw.text((x, y), line, font=font, fill=color)
            y += size + line_gap
            line = ch
        else:
            line = test
    if line:
        draw.text((x, y), line, font=font, fill=color)
        y += size + line_gap
    return y


def badge(draw: ImageDraw.ImageDraw, x: float, y: float, label: str, color=GOLD, text_color=(20, 16, 10)) -> None:
    r = 20
    draw.ellipse((x - r, y - r, x + r, y + r), fill=color, outline=(15, 18, 26), width=3)
    draw.text((x, y - 1), label, font=F(22, True), fill=text_color, anchor="mm")


def callout(draw: ImageDraw.ImageDraw, badge_xy, target_xy, label: str, color=GOLD, align="left") -> None:
    bx, by = badge_xy
    tx, ty = target_xy
    draw.line((bx, by, tx, ty), fill=color, width=3)
    draw.ellipse((tx - 5, ty - 5, tx + 5, ty + 5), fill=color)
    font = F(21, True)
    tw = draw.textlength(label, font=font)
    if align == "right":
        x0 = bx - 14 - tw - 18
    else:
        x0 = bx + 14
    draw.rounded_rectangle((x0, by - 19, x0 + tw + 18, by + 19), radius=8, fill=(12, 14, 20), outline=color, width=2)
    draw.text((x0 + 9, by - 1), label, font=font, fill=color, anchor="lm")


def make_board(title: str, subtitle: str, rows, out_path: str, footer_items) -> None:
    W, H = 2560, 1900
    margin = 48
    gap = 32
    img_w = (W - margin * 2 - gap) // 2  # 1216
    img_h = int(round(img_w * 9 / 16))   # 684
    board = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(board)
    # header
    d.rectangle((0, 0, W, 104), fill=PANEL)
    d.rectangle((0, 100, W, 104), fill=GOLD_DIM)
    draw_text(d, (margin, 20), title, 42, GOLD, True)
    draw_text(d, (margin, 72), subtitle, 22, MUTED)
    draw_text(d, (W - margin, 40), "设计示例图 · CONCEPT ONLY · 2026-12-21", 22, GOLD_DIM, anchor="ra")
    draw_text(d, (W - margin, 70), "右列 = 调色/光池/粒子/装饰的模拟效果，非最终实机像素", 20, MUTED, anchor="ra")

    y = 122
    for row in rows:
        row_h = img_h + 46
        draw_text(d, (margin, y), row["label"], 27, TEXT, True)
        draw_text(d, (margin + 440, y + 3), row["sub"], 21, MUTED)
        img_y = y + 40
        before = fit_image(Image.open(row["before"]), img_w, img_h)
        after = fit_image(row["after"], img_w, img_h)
        x_left = margin
        x_right = margin + img_w + gap
        board.paste(before, (x_left, img_y))
        board.paste(after, (x_right, img_y))
        d.rectangle((x_left - 2, img_y - 2, x_left + img_w + 1, img_y + img_h + 1), outline=LINE, width=3)
        d.rectangle((x_right - 2, img_y - 2, x_right + img_w + 1, img_y + img_h + 1), outline=GOLD_DIM, width=3)
        # column tags
        d.rectangle((x_left + 12, img_y + 12, x_left + 170, img_y + 48), fill=(12, 14, 20))
        draw_text(d, (x_left + 22, img_y + 20), "BEFORE · 现状", 21, MUTED, True)
        d.rectangle((x_right + 12, img_y + 12, x_right + 258, img_y + 48), fill=(12, 14, 20))
        draw_text(d, (x_right + 22, img_y + 20), "AFTER · 设计意图", 21, GOLD, True)

        # callouts in after image local coords (1920x1080) -> scaled
        scale_x = img_w / 1920.0
        scale_y = img_h / 1080.0
        for item in row.get("callouts", []):
            bx, by = item["badge"]
            tx, ty = item["target"]
            callout(
                d,
                (x_right + bx * scale_x, img_y + by * scale_y),
                (x_right + tx * scale_x, img_y + ty * scale_y),
                item["text"], item.get("color", GOLD), item.get("align", "left"),
            )
        y = img_y + img_h + 24

    # footer legend
    footer_y = y
    d.rectangle((margin, footer_y, W - margin, footer_y + 2), fill=LINE)
    col_w = (W - margin * 2) // len(footer_items)
    for i, item in enumerate(footer_items):
        cx = margin + i * col_w + (12 if i else 0)
        color = item.get("color", GOLD)
        d.rectangle((cx, footer_y + 22, cx + 5, footer_y + 46), fill=color)
        draw_text(d, (cx + 16, footer_y + 18), item["title"], 25, color, True)
        draw_wrapped(d, cx + 16, footer_y + 54, col_w - 36, item["body"], 20, TEXT, 7)
    board.save(out_path)


def build_abbey_board(cp_after: Image.Image, bell_after: Image.Image):
    rows = [
        {
            "label": "① 存档点祭坛 · 暖色焦点",
            "sub": "Mood(abbey) 冷月光 + 后期 grade；存档点蜡烛群是唯一投影焦点光（呼吸闪烁）",
            "before": os.path.join(BEFORE, "abbey_checkpoint_before.png"),
            "after": cp_after,
            "callouts": [
                {"badge": (1220, 250), "target": (960, 492), "text": "焦点暖光 · 唯一投影", "color": WARM, "align": "left"},
                {"badge": (1590, 560), "target": (1210, 600), "text": "祭坛/长椅接触阴影", "color": GOLD, "align": "left"},
                {"badge": (1090, 810), "target": (930, 640), "text": "烛尘/光尘 +14 粒子", "color": COOL, "align": "left"},
            ],
        },
        {
            "label": "② 钟楼 · 彩窗冷光与烛火",
            "sub": "彩窗冷蓝发光呼吸 + 残烛暖光池；敲钟正确音高逐级上行，错误仍 warn",
            "before": os.path.join(BEFORE, "abbey_bell_before.png"),
            "after": bell_after,
            "callouts": [
                {"badge": (1250, 150), "target": (960, 190), "text": "彩窗冷蓝光晕（glow，不占灯）", "color": COOL, "align": "left"},
                {"badge": (1220, 520), "target": (1420, 590), "text": "残烛暖光池", "color": WARM, "align": "left"},
                {"badge": (1090, 800), "target": (960, 700), "text": "烛尘 + 夜雾（5 套 / 66 个）", "color": GOLD, "align": "left"},
            ],
        },
    ]
    footer = [
        {"title": "光影（4 盏 Light2D）", "color": WARM,
         "body": "Mood：1 主光（关阴影）+ 1 冷补光 + grade 后期 + GlobalFog。\n焦点：存档点祭坛暖光（开阴影，11/17Hz 呼吸）。\n辅光：礼拜堂祭坛烛火。彩窗/残烛全用 additive glow 呼吸。"},
        {"title": "装饰物", "color": GOLD,
         "body": "石柱/墓碑/枯树/长椅接触阴影；墓园与回廊边缘干草、碎石、枯叶、烛泪。\n回廊花园池塘套 water.gdshader + 岸边芦苇石头。\n入口与钟楼前景暗色剪影。"},
        {"title": "音效小巧思", "color": COOL,
         "body": "2 层环境音按位置交叉淡入：室外夜风 ↔ 中殿/礼拜堂低鸣。\n首次踏入中殿：danger + 暗角脉冲一次。\n点残烛加点燃音+暖光脉冲；三钟正确音高递增；礼拜堂开门补 door。"},
        {"title": "性能口径（与白桦对齐）", "color": TEXT,
         "body": "常态 4 灯（1 投影）/ ≤20 遮挡体 / 5 套粒子共 66 个 / 1 层后期。\n与白桦、海岸同机位采样：≥60 FPS 且三关均值差 ≤10%。"},
    ]
    make_board(
        "失誓修道院 · 光影 / 装饰 / 音效设计示例",
        "第二关 · 夜晚月光 + 烛火焦点 · 统一光影栈，与白桦林地保持同一套显示结构与性能预算",
        rows, os.path.join(OUT, "abbey_design_concept.png"), footer,
    )


def build_coast_board(camp_after: Image.Image, light_after: Image.Image):
    rows = [
        {
            "label": "① 海滩营地 · 篝火焦点",
            "sub": "Mood(coast) 阴天海雾 + 后期；海滩营地篝火为唯一投影焦点光，其余暖点改 glow 呼吸",
            "before": os.path.join(BEFORE, "coast_camp_before.png"),
            "after": camp_after,
            "callouts": [
                {"badge": (1190, 760), "target": (760, 710), "text": "篝火焦点光 · 唯一投影", "color": WARM, "align": "left"},
                {"badge": (420, 500), "target": (720, 630), "text": "余烬 +14 粒子", "color": GOLD, "align": "left"},
                {"badge": (1180, 520), "target": (1090, 640), "text": "帐篷/路牌接触阴影", "color": GOLD, "align": "left"},
            ],
        },
        {
            "label": "② 灯塔营地 · 检查点与码头",
            "sub": "灯塔营地检查点为暖色辅光；灯塔/火盆/灯柱改 additive glow 呼吸，海雾与浮尘统一 66 个",
            "before": os.path.join(BEFORE, "coast_lighthouse_before.png"),
            "after": light_after,
            "callouts": [
                {"badge": (1250, 300), "target": (1450, 440), "text": "火盆 glow 呼吸（不占灯）", "color": WARM, "align": "left"},
                {"badge": (1220, 620), "target": (1050, 610), "text": "检查点暖色辅光", "color": WARM, "align": "left"},
                {"badge": (1180, 840), "target": (900, 760), "text": "海雾/浮尘（5 套 / 66 个）", "color": COOL, "align": "left"},
            ],
        },
    ]
    footer = [
        {"title": "光影（4 盏 Light2D）", "color": WARM,
         "body": "Mood：1 主光（关阴影）+ 1 补光 + grade 后期 + GlobalFog。\n焦点：海滩营地篝火（开阴影，呼吸闪烁）。\n辅光：灯塔营地检查点。原 8 盏点光中其余 6 处改 additive glow 呼吸。"},
        {"title": "装饰物", "color": GOLD,
         "body": "保留已重制地面/沉船/灯塔/道具/岸线泡沫。\n补齐营火/帐篷/玄武岩柱/枯树/潮池接触阴影；路缘与沙滩补盐霜、碎石、贝壳、海藻散件。\n入口/沉船前景暗色礁石或桅杆剪影；4 只乌鸦停在枯树/残骸。"},
        {"title": "音效小巧思", "color": COOL,
         "body": "2 层环境音按高度交叉淡入：低滩海浪 → 高台风+余烬低鸣。\n首次踏入龙骨祭坛：danger + 暗角脉冲一次。\n开宝箱/拾钥匙补 pickup；潮门开启补 door；乌鸦惊飞；脚步沿用木/泥区并扩大潮池泥区。"},
        {"title": "性能口径（与白桦对齐）", "color": TEXT,
         "body": "常态 4 灯（1 投影）/ ≤20 遮挡体 / 5 套粒子共 66 个 / 1 层后期。\n原 8 灯 + 86 粒子 → 统一后与白桦、修道院同机位：≥60 FPS 且三关均值差 ≤10%。"},
    ]
    make_board(
        "赤烬海岸 · 光影 / 装饰 / 音效设计示例",
        "第三关 · 阴天海雾 + 暖色营火/灯塔焦点 · 统一光影栈，收敛为与白桦林地相同的显示结构与性能预算",
        rows, os.path.join(OUT, "coast_design_concept.png"), footer,
    )


def build_overview(abbey_img: Image.Image, coast_img: Image.Image, out_path: str):
    W, H = 2560, 1200
    board = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(board)
    margin = 48
    d.rectangle((0, 0, W, 104), fill=PANEL)
    d.rectangle((0, 100, W, 104), fill=GOLD_DIM)
    draw_text(d, (margin, 20), "三关统一光影 / 装饰 / 音效 · 设计总览", 42, GOLD, True)
    draw_text(d, (margin, 72), "白桦林地（基准，不改画面） · 失誓修道院（新建同构光影与装饰） · 赤烬海岸（8 灯 86 粒子收敛为 4 灯 66 粒子）", 22, MUTED)
    draw_text(d, (W - margin, 40), "设计示例图 · CONCEPT ONLY", 22, GOLD_DIM, anchor="ra")

    # three reference tiles
    tiles = [
        ("白桦林地 · 基准（现状实机）", "Mood(birch) + 篝火投影 + 萤火/雾 + 后期", BIRCH_REF),
        ("失誓修道院 · 设计示例", "Mood(abbey) + 祭坛焦点光 + 烛尘/夜雾 + 地面散件", None),
        ("赤烬海岸 · 设计示例", "Mood(coast) + 营地篝火焦点 + 海雾/余烬 + 乌鸦", None),
    ]
    tile_w = 800
    tile_h = 450
    gap = (W - margin * 2 - tile_w * 3) // 2
    y = 126
    for i, (label, sub, path) in enumerate(tiles):
        x = margin + i * (tile_w + gap)
        img = Image.open(path) if path else (abbey_img if i == 1 else coast_img)
        board.paste(fit_image(img.convert("RGB"), tile_w, tile_h), (x, y))
        d.rectangle((x - 2, y - 2, x + tile_w + 1, y + tile_h + 1), outline=GOLD_DIM if i == 0 else GOLD, width=3)
        draw_text(d, (x, y + tile_h + 14), label, 27, GOLD if i else TEXT, True)
        draw_text(d, (x, y + tile_h + 52), sub, 21, MUTED)

    # budget table
    ty = y + tile_h + 100
    rows = [
        ("项目", "白桦林地（基准）", "失誓修道院（目标）", "赤烬海岸（目标）"),
        ("CanvasModulate + 后期", "Mood(birch) + grade + GlobalFog", "Mood(abbey) + grade + GlobalFog", "Mood(coast) + grade + GlobalFog"),
        ("Light2D（常态）", "4 盏：1 主光 + 1 补光 + 1 焦点投影 + 1 辅光", "4 盏：同构（焦点=存档点祭坛）", "4 盏：同构（焦点=海滩营地篝火）"),
        ("投影光源 / 遮挡体", "1 盏 / 32 → 裁到 ≤20", "1 盏 / ≤20（玩家+柱/椅/树）", "1 盏 / ≤20（玩家+营地道具/柱/树）"),
        ("GPUParticles2D", "5 套 / 66 个", "5 套 / 66 个", "5 套 / 66 个（原 4 套 / 86）"),
        ("环境音 / 危险提示", "鸟→风 + 首次南侧 danger", "室外夜风↔室内低鸣 + 首次中殿 danger", "海浪↔高台风+余烬 + 首次祭坛 danger"),
        ("互动生物 / 脚步", "4 乌鸦 / 草·木·泥", "无 / 布·泥（水塘）", "4 乌鸦 / 布·木·泥（栈道/潮池）"),
    ]
    col_x = [margin, margin + 420, margin + 420 + 690, margin + 420 + 690 + 690]
    row_h = 60
    for r, row in enumerate(rows):
        ry = ty + r * row_h
        bg = (24, 29, 40) if r % 2 == 1 else (19, 23, 32)
        d.rectangle((margin, ry, W - margin, ry + row_h - 4), fill=bg)
        if r == 0:
            d.rectangle((margin, ry, W - margin, ry + row_h - 4), fill=(38, 44, 60))
        for c, cell in enumerate(row):
            color = GOLD if r == 0 else (TEXT if c == 0 else (MUTED if c == 1 else TEXT))
            draw_text(d, (col_x[c] + 16, ry + 15), cell, 22, color, r == 0)
    draw_text(d, (margin, H - 64), "验收：三关常态数量一致；1920×1080 同机位 4 点采样，平均 FPS ≥60 且三关均值差 ≤10%；测试前备份/后恢复存档。", 22, GOLD_DIM)
    board.save(out_path)


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    cp_after, bell_after = build_abbey_after()
    camp_after, light_after = build_coast_after()
    build_abbey_board(cp_after, bell_after)
    build_coast_board(camp_after, light_after)
    build_overview(cp_after, light_after, os.path.join(OUT, "three_levels_overview.png"))
    print("CONCEPT_OK", OUT)


if __name__ == "__main__":
    main()
