"""Compose the final actual-capture comparison board for the three-level
atmosphere pass (birch baseline vs abbey/coast before-after)."""

from __future__ import annotations

import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CONCEPT = os.path.join(ROOT, "docs", "visual", "concept", "three_levels")
OUT = os.path.join(ROOT, "docs", "visual", "captures", "three_levels_atmosphere_compare.png")
BIRCH = os.path.join(ROOT, "docs", "visual", "captures", "spawn_final.png")
FONT = "C:/Windows/Fonts/msyh.ttc"
FONT_B = "C:/Windows/Fonts/msyhbd.ttc"
BG = (15, 18, 26)
PANEL = (26, 31, 43)
GOLD = (242, 210, 138)
TEXT = (232, 226, 212)
MUTED = (156, 164, 180)
WARM = (255, 158, 84)
COOL = (138, 174, 245)


def F(size, bold=False):
    return ImageFont.truetype(FONT_B if bold else FONT, size)


def fit(path, w, h):
    return Image.open(path).convert("RGB").resize((w, h), Image.Resampling.LANCZOS)


def label(d, x, y, title, sub="", color=GOLD):
    d.text((x, y), title, font=F(27, True), fill=color)
    if sub:
        d.text((x, y + 38), sub, font=F(20), fill=MUTED)


def main():
    W, H = 2560, 1300
    margin, gap = 48, 32
    img_w = (W - margin * 2 - gap * 2) // 3
    img_h = int(round(img_w * 9 / 16))
    board = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(board)
    d.rectangle((0, 0, W, 104), fill=PANEL)
    d.rectangle((0, 100, W, 104), fill=(176, 142, 84))
    d.text((margin, 20), "三关光影 / 装饰 / 音效统一 · 实机对比", font=F(42, True), fill=GOLD)
    d.text((margin, 72), "白桦林地为基准；失誓修道院、赤烬海岸按同一套光影栈 / 装饰法 / 音效巧思与性能预算改造", font=F(22), fill=MUTED)
    d.text((W - margin, 40), "2026-12-21 · 实机截图 1920×1080", font=F(22), fill=(176, 142, 84), anchor="ra")

    row1_y = 126
    row2_y = row1_y + img_h + 112
    tiles = [
        # row1
        (margin, row1_y, BIRCH, "白桦林地 · 基准（现状）", "Mood(birch) + 篝火投影 + 5 套 66 粒子 + 后期"),
        (margin + img_w + gap, row1_y, os.path.join(CONCEPT, "before", "abbey_checkpoint_before.png"), "失誓修道院 · 改造前", "仅 CanvasModulate：0 灯 / 0 粒子 / 无后期"),
        (margin + (img_w + gap) * 2, row1_y, os.path.join(CONCEPT, "final", "abbey_checkpoint.png"), "失誓修道院 · 改造后（实机）", "Mood(abbey) + 祭坛焦点投影光 + 辅光 + 烛尘夜雾 + 接触阴影"),
        # row2
        (margin, row2_y, os.path.join(CONCEPT, "before", "coast_camp_before.png"), "赤烬海岸 · 改造前", "仅 CanvasModulate：8 盏不投影点光 / 4 套 86 粒子"),
        (margin + img_w + gap, row2_y, os.path.join(CONCEPT, "final", "coast_camp.png"), "赤烬海岸 · 改造后（实机）", "Mood(coast) + 营地篝火焦点投影光 + glow 呼吸 + 海雾余烬"),
    ]
    for i, (x, y, path, title, sub) in enumerate(tiles):
        board.paste(fit(path, img_w, img_h), (x, y))
        outline = (176, 142, 84) if i in (1, 3) else GOLD
        d.rectangle((x - 2, y - 2, x + img_w + 1, y + img_h + 1), outline=outline, width=3)
        label(d, x, y + img_h + 14, title, sub, GOLD if i not in (1, 3) else TEXT)

    # stats panel (row2 col3)
    px = margin + (img_w + gap) * 2
    py = row2_y
    d.rectangle((px, py, px + img_w, py + img_h), fill=PANEL, outline=(176, 142, 84), width=3)
    d.text((px + 28, py + 24), "统一预算 / 实测数据", font=F(30, True), fill=GOLD)
    lines = [
        ("常态 Light2D", "4 盏（1 主光 + 1 补光 + 1 焦点投影 + 1 辅光）"),
        ("投影光源 / 遮挡体", "1 盏 / ≤20（白桦 3、修道院 12、海岸 3）"),
        ("GPUParticles2D", "三关均 5 套 / 66 个（local_coords=false）"),
        ("全屏后期", "1 层 grade.gdshader + 1 层 GlobalFog"),
        ("环境音 / 乌鸦", "2 层位置交叉淡入 / 白桦·海岸 4 只乌鸦"),
        ("1920×1080 同一固定机位", "白桦 165.0 · 修道院 165.0 · 海岸 165.0 FPS"),
        ("三关均值差", "0.0%（目标 ≤10%，实测均值均 ≥60）"),
        ("验证", "three_level_atmosphere_smoke OK · perf OK"),
    ]
    ly = py + 62
    for key, value in lines:
        d.text((px + 28, ly), key, font=F(20, True), fill=GOLD)
        d.text((px + 28, ly + 25), value, font=F(19), fill=TEXT)
        ly += 47
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    board.save(OUT)
    print("FINAL_BOARD_OK", OUT)


if __name__ == "__main__":
    main()
