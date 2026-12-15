#!/usr/bin/env python3
"""导出战士三帧攻击动作的展示图、GIF 与 1x 单帧 PNG。

输入：pixel-art/player_classes/warrior_sheet.png（16 帧表）
输出：
  docs/visual/captures/warrior_attack_two_frames.png   2×3 展示板（右/左 × 三帧，10× 放大）
  docs/visual/captures/warrior_attack_two_frames.gif   三帧循环动画预览（右→左循环）
  pixel-art/player_classes/attack_frames/*.png         6 张 48×48 透明底 1x 单帧
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
PC = Path(__file__).resolve().parent
CAP = ROOT / "docs" / "visual" / "captures"
FRAME = 48
SHEET = PC / "warrior_sheet.png"

# warrior_sheet.png 帧序：2/12/14=举剑/挥砍/收势 右朝向，3/13/15=左朝向镜像
IDX_RAISE_R, IDX_RAISE_L = 2, 3
IDX_SLASH_R, IDX_SLASH_L = 12, 13
IDX_RECOVER_R, IDX_RECOVER_L = 14, 15

RAISE_TIME = 0.12
SLASH_TIME = 0.20
RECOVER_TIME = 0.08


def frame(sheet: Image.Image, i: int) -> Image.Image:
    return sheet.crop((i * FRAME, 0, (i + 1) * FRAME, FRAME))


def font(size: int, bold: bool = False):
    name = "msyhbd.ttc" if bold else "msyh.ttc"
    try:
        return ImageFont.truetype(f"C:/Windows/Fonts/{name}", size)
    except OSError:
        return ImageFont.load_default()


def cell_image(fr: Image.Image, scale: int = 10) -> Image.Image:
    bg = Image.new("RGBA", (FRAME, FRAME), (104, 118, 88, 255))
    # subtle pixel ground strip / dither so sprites read well
    d = ImageDraw.Draw(bg)
    for y in range(38, 48):
        for x in range(FRAME):
            if (x + y) % 2 == 0:
                d.point((x, y), fill=(96, 110, 82, 255))
    bg.alpha_composite(fr)
    return bg.resize((FRAME * scale, FRAME * scale), Image.NEAREST)


def export_single_frames(sheet: Image.Image):
    out_dir = PC / "attack_frames"
    out_dir.mkdir(exist_ok=True)
    items = [
        ("warrior_attack1_raise_right.png", IDX_RAISE_R),
        ("warrior_attack2_swing_right.png", IDX_SLASH_R),
        ("warrior_attack3_recover_right.png", IDX_RECOVER_R),
        ("warrior_attack1_raise_left.png", IDX_RAISE_L),
        ("warrior_attack2_swing_left.png", IDX_SLASH_L),
        ("warrior_attack3_recover_left.png", IDX_RECOVER_L),
    ]
    for name, idx in items:
        frame(sheet, idx).save(out_dir / name)
    return out_dir


def build_board(sheet: Image.Image):
    scale = 10
    cell = FRAME * scale  # 480
    pad_x = 66
    gap_x = 36
    header_h = 128
    row_label_h = 30
    cap_h = 46
    row_gap = 34
    footer_h = 54
    cols = 3
    W = pad_x * 2 + cell * cols + gap_x * (cols - 1)
    H = header_h + (row_label_h + cell + cap_h) * 2 + row_gap + footer_h

    bg = Image.new("RGBA", (W, H), (26, 29, 26, 255))
    d = ImageDraw.Draw(bg)
    for y in range(0, H, 8):
        d.line([(0, y), (W, y)], fill=(30, 34, 30, 255))
    # header
    d.text((pad_x, 28), "战士 · 攻击三帧动作", font=font(40, True), fill=(240, 176, 92, 255))
    d.text((pad_x + 2, 86),
           "第 1 帧 举剑蓄力 → 第 2 帧 挥砍下劈 + 月牙 → 第 3 帧 收势平举   ·   48×48 帧 / 游戏内 4× / 本图 10× 放大",
           font=font(19), fill=(186, 178, 158, 255))

    rows = [
        ("右朝向", [(IDX_RAISE_R, "第 1 帧 · 举剑蓄力", f"显示 {RAISE_TIME:.2f}s"),
                    (IDX_SLASH_R, "第 2 帧 · 挥砍下劈 + 月牙", f"显示 {SLASH_TIME:.2f}s"),
                    (IDX_RECOVER_R, "第 3 帧 · 收势平举", f"显示 {RECOVER_TIME:.2f}s")]),
        ("左朝向（右朝向镜像）", [(IDX_RAISE_L, "第 1 帧 · 举剑蓄力（左）", f"显示 {RAISE_TIME:.2f}s"),
                              (IDX_SLASH_L, "第 2 帧 · 挥砍下劈 + 月牙（左）", f"显示 {SLASH_TIME:.2f}s"),
                              (IDX_RECOVER_L, "第 3 帧 · 收势平举（左）", f"显示 {RECOVER_TIME:.2f}s")]),
    ]
    y = header_h
    for row_title, cells in rows:
        d.text((pad_x, y + 2), row_title, font=font(18, True), fill=(222, 205, 165, 255))
        d.line([(pad_x + 4, y + 24), (W - pad_x, y + 24)], fill=(70, 74, 60, 255), width=1)
        y += row_label_h
        for ci, (idx, title, timing) in enumerate(cells):
            x = pad_x + ci * (cell + gap_x)
            big = cell_image(frame(sheet, idx), scale)
            bg.alpha_composite(big, (x, y))
            d.rectangle([x - 2, y - 2, x + cell + 1, y + cell + 1], outline=(150, 132, 92, 255), width=2)
            # frame badge
            badge = f"帧 {ci + 1}"
            bw = 86
            d.rectangle([x + 12, y + 12, x + 12 + bw, y + 12 + 34], fill=(24, 22, 18, 222), outline=(190, 160, 96, 255))
            d.text((x + 26, y + 16), badge, font=font(20, True), fill=(255, 224, 150, 255))
            # captions
            d.text((x + 4, y + cell + 12), title, font=font(21, True), fill=(238, 232, 216, 255))
            tw = d.textlength(timing, font=font(18))
            d.text((x + cell - tw - 4, y + cell + 15), timing, font=font(18), fill=(172, 190, 205, 255))
        y += cell + cap_h + row_gap
    # footer
    d.line([(pad_x, H - footer_h + 6), (W - pad_x, H - footer_h + 6)], fill=(70, 74, 60, 255), width=1)
    d.text((pad_x, H - footer_h + 18),
           "源文件：pixel-art/player_classes/warrior_sheet.png（帧 2/12/14 为右朝向三帧，帧 3/13/15 为左朝向镜像）",
           font=font(17), fill=(160, 154, 138, 255))
    out = CAP / "warrior_attack_two_frames.png"
    bg.convert("RGB").save(out)
    return out


def build_gif(sheet: Image.Image):
    scale = 8
    frames = []
    durations = []
    # 展示用时长略放缓，便于看清收势帧；展示板标注的是游戏内实际时长。
    seq = [
        (IDX_RAISE_R, 140), (IDX_SLASH_R, 440), (IDX_RECOVER_R, 220),
        (IDX_RAISE_L, 140), (IDX_SLASH_L, 440), (IDX_RECOVER_L, 220),
    ]
    for idx, dur in seq:
        fr = cell_image(frame(sheet, idx), scale).convert("P", palette=Image.Palette.ADAPTIVE, colors=128)
        frames.append(fr)
        durations.append(dur)
    out = CAP / "warrior_attack_two_frames.gif"
    frames[0].save(out, save_all=True, append_images=frames[1:], duration=durations, loop=0, disposal=2)
    return out


def main():
    sheet = Image.open(SHEET).convert("RGBA")
    out_dir = export_single_frames(sheet)
    board = build_board(sheet)
    gif = build_gif(sheet)
    print("ATTACK_EXPORT_OK")
    print("board:", board.relative_to(ROOT))
    print("gif:  ", gif.relative_to(ROOT))
    for f in sorted(out_dir.glob("*.png")):
        print("frame:", f.relative_to(ROOT), Image.open(f).size)


if __name__ == "__main__":
    main()
