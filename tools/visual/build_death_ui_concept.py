"""Build death UI design concept mockups (no game files are modified).

Outputs:
  docs/visual/concept/death_ui/death_ui_concept.png
  docs/visual/concept/death_ui/death_ui_concept_prologue.png
  docs/visual/concept/death_ui/death_ui_before_after.png
  docs/visual/concept/death_ui/death_ui_anatomy.png
"""
from __future__ import annotations

import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs" / "visual" / "concept" / "death_ui"
OUT.mkdir(parents=True, exist_ok=True)

S = 4  # 480x270 logical UI scaled 4x to 1920x1080
CANVAS = (1920, 1080)

FONT_BOLD = "C:/Windows/Fonts/msyhbd.ttc"
FONT_BODY = "C:/Windows/Fonts/msyh.ttc"

GOLD = (242, 210, 138)
GOLD_MID = (196, 149, 69)
GOLD_DIM = (122, 85, 39)
INK = (10, 7, 5)
PANEL_FILL = (27, 21, 16)
TEXT = (242, 230, 200)
TEXT_MUTED = (184, 163, 137)
EMBER = (224, 86, 63)
CRIMSON = (168, 42, 34)


def font(path: str, logical_size: float) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, int(round(logical_size * S)))


def draw_center(
    draw: ImageDraw.ImageDraw,
    xy: tuple[float, float],
    text: str,
    fnt: ImageFont.FreeTypeFont,
    fill: tuple[int, ...],
    stroke: int = 0,
    stroke_fill: tuple[int, ...] | None = None,
) -> None:
    x, y = xy[0] * S, xy[1] * S
    draw.text(
        (x, y),
        text,
        font=fnt,
        fill=fill,
        anchor="mm",
        stroke_width=stroke,
        stroke_fill=stroke_fill,
    )


def draw_left(
    draw: ImageDraw.ImageDraw,
    xy: tuple[float, float],
    text: str,
    fnt: ImageFont.FreeTypeFont,
    fill: tuple[int, ...],
    stroke: int = 0,
    stroke_fill: tuple[int, ...] | None = None,
    anchor: str = "lm",
) -> None:
    x, y = xy[0] * S, xy[1] * S
    draw.text(
        (x, y),
        text,
        font=fnt,
        fill=fill,
        anchor=anchor,
        stroke_width=stroke,
        stroke_fill=stroke_fill,
    )


def scale_tex(path: Path) -> Image.Image:
    tex = Image.open(path).convert("RGBA")
    return tex.resize((tex.width * S, tex.height * S), Image.Resampling.NEAREST)


def draw_nine_patch(
    canvas: Image.Image,
    tex_path: Path,
    logical_rect: tuple[float, float, float, float],
    src_margin: int = 3,
) -> None:
    """Draw a Godot StyleBoxTexture-like 9-patch at 4x scale."""
    tex = scale_tex(tex_path)
    m = src_margin * S
    x0, y0, x1, y1 = [int(round(v * S)) for v in logical_rect]
    w, h = x1 - x0, y1 - y0
    tw, th = tex.size
    # Corners
    canvas.alpha_composite(tex.crop((0, 0, m, m)), (x0, y0))
    canvas.alpha_composite(tex.crop((tw - m, 0, tw, m)), (x1 - m, y0))
    canvas.alpha_composite(tex.crop((0, th - m, m, th)), (x0, y1 - m))
    canvas.alpha_composite(tex.crop((tw - m, th - m, tw, th)), (x1 - m, y1 - m))
    # Edges
    top = tex.crop((m, 0, tw - m, m)).resize((w - 2 * m, m), Image.Resampling.NEAREST)
    bottom = tex.crop((m, th - m, tw - m, th)).resize((w - 2 * m, m), Image.Resampling.NEAREST)
    left = tex.crop((0, m, m, th - m)).resize((m, h - 2 * m), Image.Resampling.NEAREST)
    right = tex.crop((tw - m, m, tw, th - m)).resize((m, h - 2 * m), Image.Resampling.NEAREST)
    canvas.alpha_composite(top, (x0 + m, y0))
    canvas.alpha_composite(bottom, (x0 + m, y1 - m))
    canvas.alpha_composite(left, (x0, y0 + m))
    canvas.alpha_composite(right, (x1 - m, y0 + m))
    # Center
    center = tex.crop((m, m, tw - m, th - m)).resize((w - 2 * m, h - 2 * m), Image.Resampling.NEAREST)
    canvas.alpha_composite(center, (x0 + m, y0 + m))


def diamond(draw: ImageDraw.ImageDraw, cx: float, cy: float, rx: float, ry: float, fill: tuple[int, ...]) -> None:
    pts = [
        (cx * S, (cy - ry) * S),
        ((cx + rx) * S, cy * S),
        (cx * S, (cy + ry) * S),
        ((cx - rx) * S, cy * S),
    ]
    draw.polygon(pts, fill=fill)


def prepare_background(path: Path, dim: float = 0.72) -> Image.Image:
    bg = Image.open(path).convert("RGB").resize(CANVAS, Image.Resampling.NEAREST)
    arr = np.asarray(bg).astype(np.float32)
    target = np.array([9, 4, 3], dtype=np.float32)
    arr = arr * (1.0 - dim) + target * dim

    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dx = (xx - w * 0.5) / (w * 0.5)
    dy = (yy - h * 0.5) / (h * 0.5)
    r = np.sqrt(dx * dx + dy * dy) / math.sqrt(2.0)
    t = np.clip((r - 0.30) / 0.70, 0.0, 1.0)
    edge = t * t * (3.0 - 2.0 * t)
    # deep ember-red vignette on the edges
    vignette = np.array([74, 12, 9], dtype=np.float32)
    arr = arr * (1.0 - edge[..., None] * 0.52) + vignette * edge[..., None] * 0.52
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def add_embers(canvas: Image.Image, seed: int) -> None:
    rng = random.Random(seed)
    glow = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    crisp = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    cd = ImageDraw.Draw(crisp)
    # Keep embers mostly around the panel perimeter and screen edges.
    for _ in range(46):
        side = rng.random()
        if side < 0.55:
            x = rng.uniform(60, 1860)
            y = rng.choice([rng.uniform(40, 280), rng.uniform(800, 1040)])
        elif side < 0.85:
            x = rng.choice([rng.uniform(30, 430), rng.uniform(1490, 1890)])
            y = rng.uniform(120, 960)
        else:
            x = rng.uniform(80, 1840)
            y = rng.uniform(300, 780)
        size = rng.choice([4, 4, 6, 6, 8])
        alpha = rng.randint(70, 190)
        col = rng.choice([(240, 150, 70), (224, 86, 63), (242, 210, 138), (190, 58, 40)])
        radius = size * rng.uniform(2.2, 4.0)
        gd.ellipse((x - radius, y - radius, x + radius, y + radius), fill=(*col, int(alpha * 0.22)))
        cd.rectangle((x, y, x + size, y + size), fill=(*col, alpha))
        if size >= 6:
            cd.rectangle((x - size, y + size, x - size + 2, y + size + 2), fill=(*col, int(alpha * 0.5)))
            cd.rectangle((x + size, y - size, x + size + 2, y - size + 2), fill=(*col, int(alpha * 0.5)))
    glow = glow.filter(ImageFilter.GaussianBlur(14))
    canvas.alpha_composite(glow)
    canvas.alpha_composite(crisp)


def make_emblem() -> Image.Image:
    """16x16 pixel ember-sigil: gold-bordered crimson diamond with a dark crack."""
    n = 16
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    px = img.load()
    K = (10, 7, 5, 255)
    g = (242, 210, 138, 255)
    G = (196, 149, 69, 255)
    r = (240, 112, 78, 255)
    R = (168, 42, 34, 255)
    D = (92, 24, 20, 255)
    for y in range(n):
        for x in range(n):
            dx = abs(x - 7.5)
            dy = abs(y - 7.5)
            d = dx + dy
            if d > 7.2:
                continue
            if d > 6.2:
                px[x, y] = K
            elif d > 5.1:
                if y < 8 or x < 8:
                    px[x, y] = g
                else:
                    px[x, y] = G
            elif d > 4.1:
                px[x, y] = D
            else:
                # inner crimson core, lit from upper-left
                if d > 2.9:
                    px[x, y] = R
                elif y < 7 and x < 8:
                    px[x, y] = r if (x + y) % 3 != 0 else R
                else:
                    px[x, y] = R if (x + y) % 4 != 0 else D
    # dark crack through the centre
    for cx, cy in [(7, 5), (8, 6), (7, 7), (7, 8), (8, 9), (7, 10)]:
        px[cx, cy] = (54, 12, 10, 255)
    px[7, 6] = (255, 176, 122, 255)
    px[8, 5] = (255, 176, 122, 255)
    # two rising ember sparks
    for x, y in [(12, 2), (3, 3), (13, 11)]:
        px[x, y] = (242, 170, 96, 255)
    return img.resize((n * S, n * S), Image.Resampling.NEAREST)


def render_new_death(bg_path: Path, checkpoint: str, seed: int) -> Image.Image:
    canvas = prepare_background(bg_path)
    add_embers(canvas, seed)

    panel_w, panel_h = 246.0, 172.0
    px0 = 240.0 - panel_w * 0.5
    py0 = 135.0 - panel_h * 0.5
    px1 = px0 + panel_w
    py1 = py0 + panel_h

    # Soft drop shadow behind the panel
    shadow = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle(
        (px0 * S - 10, py0 * S + 8, px1 * S + 10, py1 * S + 18),
        radius=2 * S,
        fill=(0, 0, 0, 150),
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(18))
    canvas.alpha_composite(shadow)

    # Core panel uses the same UISkin frame 9-patch as pause / dialog panels
    draw_nine_patch(canvas, ROOT / "graphics" / "ui" / "ui_frame.png", (px0, py0, px1, py1))
    draw = ImageDraw.Draw(canvas)

    # Faint crimson inner hairline: death-specific accent without breaking the skin
    inset = 5.0
    draw.rectangle(
        (
            int(round((px0 + inset) * S)),
            int(round((py0 + inset) * S)),
            int(round((px1 - inset) * S)),
            int(round((py1 - inset) * S)),
        ),
        outline=(96, 34, 26, 110),
        width=1 * S,
    )

    cx = 240.0
    # Emblem
    emblem = make_emblem()
    canvas.alpha_composite(
        emblem,
        (int(round((cx - 8.0) * S)), int(round((py0 + 9.0) * S))),
    )

    title_font = font(FONT_BOLD, 16)
    draw_center(draw, (cx, py0 + 40.0), "你已阵亡", title_font, GOLD, stroke=2 * S // 2, stroke_fill=(36, 10, 8))

    # Divider with crimson-gold diamond gem (same language as pause menu)
    line_y = py0 + 56.0
    draw.rectangle(
        (
            int(round((cx - 98.0) * S)),
            int(round(line_y * S)),
            int(round((cx + 98.0) * S)),
            int(round(line_y * S)) + 2,
        ),
        fill=GOLD_DIM,
    )
    diamond(draw, cx, line_y + 0.5, 3.0, 3.0, GOLD)
    diamond(draw, cx, line_y + 0.5, 1.6, 1.8, CRIMSON)

    hint_font = font(FONT_BODY, 8)
    sub_font = font(FONT_BODY, 6)
    small_font = font(FONT_BODY, 5.5)
    draw_center(draw, (cx, py0 + 70.0), "在最近的安全点复活", hint_font, TEXT, stroke=2, stroke_fill=(20, 8, 6))
    draw_center(draw, (cx, py0 + 83.0), "职业、物品与进度不会丢失", sub_font, TEXT_MUTED, stroke=2, stroke_fill=(20, 8, 6))

    # Checkpoint strip (mini slot)
    slot_px0, slot_py0, slot_px1, slot_py1 = cx - 82.0, py0 + 94.0, cx + 82.0, py0 + 111.0
    draw.rectangle(
        (
            int(round(slot_px0 * S)),
            int(round(slot_py0 * S)),
            int(round(slot_px1 * S)),
            int(round(slot_py1 * S)),
        ),
        fill=(18, 13, 9, 255),
        outline=(74, 50, 24, 255),
        width=1 * S,
    )
    diamond(draw, slot_px0 + 10.0, (slot_py0 + slot_py1) * 0.5, 2.2, 2.2, GOLD_MID)
    draw_center(draw, (cx + 3.0, (slot_py0 + slot_py1) * 0.5 - 0.5), "复活点 · %s" % checkpoint, font(FONT_BODY, 6), (224, 207, 168))

    # Primary button, focused state (UISkin hover 9-patch)
    btn_x0, btn_y0, btn_x1, btn_y1 = cx - 78.0, py0 + 118.0, cx + 78.0, py0 + 144.0
    draw_nine_patch(canvas, ROOT / "graphics" / "ui" / "ui_button_hover.png", (btn_x0, btn_y0, btn_x1, btn_y1))
    draw = ImageDraw.Draw(canvas)
    draw_center(
        draw,
        (cx, (btn_y0 + btn_y1) * 0.5 - 0.5),
        "立即复活",
        font(FONT_BOLD, 9),
        GOLD,
        stroke=2,
        stroke_fill=(26, 12, 6),
    )
    draw_center(draw, (cx, py0 + 150.0), "按 F / Enter 确认", small_font, (150, 133, 108))
    return canvas


def render_old_level_death(bg_path: Path) -> Image.Image:
    """Reconstruction of the current birch / ember crown HUD death panel."""
    canvas = prepare_background(bg_path, dim=0.0)
    arr = np.asarray(canvas).astype(np.float32)
    arr[..., 3] = 1.0
    # dim Color(0.06, 0, 0, 0.72)
    arr[..., :3] = arr[..., :3] * 0.28 + np.array([15, 0, 0], dtype=np.float32) * 0.72
    canvas = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    overlay = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    cx, cy = 240.0, 135.0
    pw, ph = 240.0, 134.0
    x0, y0, x1, y1 = cx - pw / 2, cy - ph / 2, cx + pw / 2, cy + ph / 2
    # shadow
    sh = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle(
        (x0 * S, y0 * S + 6, x1 * S, y1 * S + 16), radius=8 * S, fill=(0, 0, 0, 150)
    )
    sh = sh.filter(ImageFilter.GaussianBlur(16))
    canvas.alpha_composite(sh)
    d.rounded_rectangle(
        (x0 * S, y0 * S, x1 * S, y1 * S),
        radius=8 * S,
        fill=(15, 9, 10, 247),
        outline=(158, 26, 26, 255),
        width=2 * S,
    )
    d.rounded_rectangle(
        ((x0 + 5) * S, (y0 + 5) * S, (x1 - 5) * S, (y1 - 5) * S),
        radius=6 * S,
        outline=(140, 36, 36, 140),
        width=1 * S,
    )
    canvas.alpha_composite(overlay)
    draw = ImageDraw.Draw(canvas)
    # VBox content (approximate Godot vertical layout)
    draw_center(draw, (cx, y0 + 29.0), "你已阵亡", font(FONT_BOLD, 22), (245, 71, 64), stroke=3 * S // 2, stroke_fill=(0, 0, 0))
    draw.rectangle(
        (int((x0 + 16) * S), int((y0 + 51.0) * S), int((x1 - 16) * S), int((y0 + 51.0) * S) + 4),
        fill=(166, 33, 33, 204),
    )
    draw_center(draw, (cx, y0 + 68.0), "在最近的安全屋复活", font(FONT_BODY, 11), (184, 163, 163))
    draw_center(draw, (cx, y0 + 83.0), "会掉落部分素材，回到死亡地点可捡回", font(FONT_BODY, 11), (184, 163, 163))
    bx0, by0, bx1, by1 = x0 + 16, y0 + 98.0, x1 - 16, y0 + 124.0
    d2 = ImageDraw.Draw(canvas)
    d2.rounded_rectangle(
        (bx0 * S, by0 * S, bx1 * S, by1 * S),
        radius=5 * S,
        fill=(133, 15, 15, 255),
        outline=(217, 56, 56, 255),
        width=2 * S,
    )
    draw_center(draw, (cx, (by0 + by1) * 0.5 - 0.5), "立即复活", font(FONT_BOLD, 14), (255, 237, 230))
    return canvas


def render_old_prologue_death(bg_path: Path) -> Image.Image:
    """Reconstruction of the current prologue / general-map HUD death overlay."""
    canvas = prepare_background(bg_path, dim=0.0)
    arr = np.asarray(canvas).astype(np.float32)
    arr[..., :3] = arr[..., :3] * 0.18 + np.array([8, 2, 2], dtype=np.float32) * 0.82
    canvas = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    draw = ImageDraw.Draw(canvas)
    draw_center(draw, (240.0, 109.0), "你倒下了", font(FONT_BOLD, 20), (230, 71, 46), stroke=2, stroke_fill=(15, 9, 5))
    draw_center(draw, (240.0, 139.0), "在广场检查点复活，职业与物品不会丢失", font(FONT_BODY, 7), (230, 209, 179), stroke=2, stroke_fill=(15, 9, 5))
    bx0, by0, bx1, by1 = 185.0, 154.0, 295.0, 185.0
    draw_nine_patch(canvas, ROOT / "graphics" / "ui" / "ui_button_hover.png", (bx0, by0, bx1, by1))
    draw = ImageDraw.Draw(canvas)
    draw_center(draw, (240.0, (by0 + by1) * 0.5 - 0.5), "在检查点复活", font(FONT_BOLD, 7), GOLD, stroke=2, stroke_fill=(26, 12, 6))
    return canvas


def save_png(img: Image.Image, name: str) -> Path:
    path = OUT / name
    img.convert("RGB").save(path)
    print("wrote", path)
    return path


def build_before_after(
    old_level: Image.Image,
    old_prologue: Image.Image,
    new_level: Image.Image,
    new_prologue: Image.Image,
) -> None:
    paper = (244, 240, 232)
    ink = (32, 25, 18)
    muted = (104, 90, 72)
    accent = (156, 62, 42)
    tile_w, tile_h = 900, 506
    margin_x, gap_x, gap_y = 48, 36, 72
    top = 150
    width = margin_x * 2 + tile_w * 2 + gap_x
    height = top + (tile_h + 120) * 2 + 56
    sheet = Image.new("RGB", (width, height), paper)
    d = ImageDraw.Draw(sheet)
    title_font = ImageFont.truetype(FONT_BOLD, 40)
    sub_font = ImageFont.truetype(FONT_BODY, 22)
    head_font = ImageFont.truetype(FONT_BOLD, 24)
    cap_font = ImageFont.truetype(FONT_BODY, 19)
    d.text((margin_x, 34), "死亡界面统一 · 现状与概念对比", font=title_font, fill=ink)
    d.text(
        (margin_x, 92),
        "旧版存在两套不一致的死亡界面；新方案由同一个组件覆盖全部地图，保留金框像素皮肤，去掉掉落素材文案与实体。",
        font=sub_font,
        fill=muted,
    )
    d.rectangle((margin_x, 128, width - margin_x, 129), fill=(208, 196, 176))

    items = [
        ("旧 · 白桦林地 / 烬冠岛 HUD", "红黑圆角面板，与金框像素皮肤割裂；提示“会掉落部分素材，回到死亡地点可捡回”。", old_level, accent),
        ("旧 · 序章 / 道路 / 白鹿镇 / 海岸 / 修道院 HUD", "只有文字和按钮、没有面板底板；与白桦林地的死亡界面完全不同。", old_prologue, accent),
        ("新 · 全局统一死亡界面（白桦林地示例）", "同一组件：暗幕与余烬晕影 + 金框 9-patch 面板 + 余烬徽记 + 摘要与主按钮。", new_level, (92, 110, 66)),
        ("新 · 全局统一死亡界面（序章示例）", "同一字体、同一尺寸、同一按钮与文案口径；“复活点”一行按存档/检查点动态显示。", new_prologue, (92, 110, 66)),
    ]
    for idx, (head, cap, img, color) in enumerate(items):
        row, col = divmod(idx, 2)
        x = margin_x + col * (tile_w + gap_x)
        y = top + row * (tile_h + 120)
        d.rectangle((x, y - 8, x + 6, y + 18), fill=color)
        d.text((x + 16, y - 8), head, font=head_font, fill=ink)
        thumb = img.convert("RGB").resize((tile_w, tile_h), Image.Resampling.LANCZOS)
        sheet.paste(thumb, (x, y + 28))
        d.rectangle((x, y + 28, x + tile_w - 1, y + 28 + tile_h - 1), outline=(196, 180, 156))
        d.text((x, y + tile_h + 42), cap, font=cap_font, fill=muted)
    save_png(sheet, "death_ui_before_after.png")


def build_anatomy(new_ui: Image.Image) -> None:
    width, height = 1920, 1080
    paper = (24, 18, 14)
    sheet = Image.new("RGB", (width, height), paper)
    # left: 75% cropped mockup
    crop = new_ui.convert("RGB").crop((360, 160, 1560, 920)).resize((1200, 760), Image.Resampling.LANCZOS)
    sheet.paste(crop, (40, 160))
    d = ImageDraw.Draw(sheet)
    title_font = ImageFont.truetype(FONT_BOLD, 40)
    head_font = ImageFont.truetype(FONT_BOLD, 24)
    body_font = ImageFont.truetype(FONT_BODY, 20)
    d.text((48, 48), "死亡界面组件结构（480×270 逻辑坐标，4x 输出）", font=title_font, fill=(242, 230, 200))
    d.text((48, 102), "全部复用现有 UISkin：ui_frame.png / ui_button_hover.png / 标题字体 / 金色与暗褐色板，避免新增第三套视觉。", font=body_font, fill=(184, 163, 137))

    notes = [
        ("01  全屏暗幕 + 暗红晕影", "暖黑遮罩 70% + 边缘暗红柔化；撒少量余烬粒子，不遮挡文字。"),
        ("02  金框 9-patch 面板", "246×172 逻辑像素；与暂停、对话、菜单共用 ui_frame.png，金色描边 + 深褐底。"),
        ("03  余烬徽记 + 标题", "16×16 像素余烬徽记（14×14 可见菱形 + 裂纹）；标题“你已阵亡”16 号加粗金色。"),
        ("04  分隔线与说明", "金色细分隔线 + 红心菱形（与暂停菜单一致）；说明两行：安全点复活 + 不掉落。"),
        ("05  复活点信息条", "细边小槽显示“复活点 · 银誓旧营地 / 广场检查点”，由 HUD 传入，可缺省。"),
        ("06  主按钮", "156×26 逻辑像素，聚焦态亮金边；文案统一“立即复活”；下方“按 F / Enter 确认”。"),
    ]
    y = 190
    for head, body in notes:
        d.text((1290, y), head, font=head_font, fill=GOLD)
        # simple wrapped body
        words = body
        lines = []
        cur = ""
        for ch in words:
            if len(cur) >= 22:
                lines.append(cur)
                cur = ch
            else:
                cur += ch
        if cur:
            lines.append(cur)
        for i, line in enumerate(lines):
            d.text((1290, y + 36 + i * 28), line, font=body_font, fill=(214, 198, 172))
        y += 46 + len(lines) * 28 + 30
    save_png(sheet, "death_ui_anatomy.png")


def main() -> None:
    birch_bg = ROOT / "docs" / "visual" / "captures" / "spawn_final.png"
    prologue_bg = ROOT / "docs" / "visual" / "captures" / "grayfir_village_labels.png"

    new_birch = render_new_death(birch_bg, "银誓旧营地", seed=20261221)
    new_prologue = render_new_death(prologue_bg, "广场检查点", seed=20261222)
    old_level = render_old_level_death(birch_bg)
    old_prologue = render_old_prologue_death(prologue_bg)

    save_png(new_birch, "death_ui_concept.png")
    save_png(new_prologue, "death_ui_concept_prologue.png")
    build_before_after(old_level, old_prologue, new_birch, new_prologue)
    build_anatomy(new_birch)


if __name__ == "__main__":
    main()
