#!/usr/bin/env python3
"""战士攻击第 2 帧「剑气前移」概念稿（仅概念验收，不改运行时资源）。

现状：挥砍帧的银白月牙自左上绕过脚下，读作“剑气在脚底”。
修改：月牙整体移到角色身前（右朝向=右侧），呈竖向弧，自头顶前方扫向剑尖；
      角色、剑、身体姿态与其余两帧保持不变，左朝向取精确镜像。

输出（docs/visual/concept/warrior_attack/）：
  warrior_slash_front_concept.png   现状 / 修改后 对比板（右、左朝向 10×，三帧连贯 6×）
  warrior_slash_front_preview.gif   修改后三帧循环动画预览
  warrior_swing_right_proposed.png  修改后第 2 帧 48×48 1x（右朝向）
  warrior_swing_left_proposed.png   修改后第 2 帧 48×48 1x（左朝向）
"""
from pathlib import Path
import math
import sys

sys.dont_write_bytecode = True

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "pixel-art" / "player_classes"))
import build as B  # noqa: E402

OUT = ROOT / "docs" / "visual" / "concept" / "warrior_attack"
FRAME = 48
PAL = B.WARRIOR

RAISE_TIME = 0.12
SLASH_TIME = 0.20
RECOVER_TIME = 0.08


def draw_front_crescent(c):
    """身前竖向银白月牙：圆心在角色胸口附近，弧段只落在身体前方（右侧）。"""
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


def warrior_attack_swing_right_proposed() -> B.Canvas:
    """修改后第 2 帧：身体/剑不变，仅把月牙从脚下移到身前。"""
    c = B.Canvas()
    draw_front_crescent(c)
    B._warrior_attack_cape(c, 2)
    B._warrior_attack_legs(c, 2)
    B._warrior_attack_core(c)
    B.draw_shield(c, B.ATTACK_SHIELD_CX, B.ATTACK_SHIELD_CY, B.ATTACK_SHIELD_R)
    for y, x, s in [
        (30, 27, "KbBBK"),
        (29, 28, "KbBBK"),
        (28, 29, "KbBBK"),
        (27, 30, "KbBBK"),
        (26, 31, "KbBBK"),
    ]:
        c.put(y, x, s)
    B.draw_warrior_sword(c, 31.5, 28.0, 30.0)
    B._warrior_attack_fist(c, 30, 27)
    return c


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


def caption(draw, x, y, w, title, timing, color=(238, 232, 216, 255)):
    draw.text((x + 4, y), title, font=font(21, True), fill=color)
    tw = draw.textlength(timing, font=font(18))
    draw.text((x + w - tw - 4, y + 3), timing, font=font(18), fill=(172, 190, 205, 255))


def build_board(before_r, after_r, frames_r):
    after_l = after_r.transpose(Image.FLIP_LEFT_RIGHT)
    before_l = before_r.transpose(Image.FLIP_LEFT_RIGHT)

    scale = 10
    cell_px = FRAME * scale  # 480
    pad_x = 66
    gap_x = 60
    header_h = 150
    row_label_h = 32
    cap_h = 42
    row_gap = 30
    cols = 2
    W = pad_x * 2 + cell_px * cols + gap_x
    H = header_h + (row_label_h + cell_px + cap_h) * 2 + row_gap + 54

    # 三帧连贯条（6×，右/左各一行）
    s3 = 6
    c3 = FRAME * s3
    seq_h = 34 + c3 + 16
    H_seq = 64 + seq_h * 2 + 28
    H_total = H + H_seq + 34

    bg = Image.new("RGBA", (W, H_total), (26, 29, 26, 255))
    d = ImageDraw.Draw(bg)
    for y in range(0, H_total, 8):
        d.line([(0, y), (W, y)], fill=(30, 34, 30, 255))

    d.text((pad_x, 24), "战士攻击 · 第 2 帧剑气前移（概念稿 · 待验收）",
           font=font(38, True), fill=(240, 176, 92, 255))
    d.text((pad_x + 2, 80),
           "现状：月牙绕到脚下，读作“剑气在脚底”  →  修改：月牙移到角色身前，竖向弧自头顶前方扫向剑尖",
           font=font(20), fill=(196, 188, 168, 255))
    d.text((pad_x + 2, 110),
           "角色、剑、披风、弓步与第 1 / 3 帧均未改动；左朝向仍为右朝向精确镜像。48×48 帧 / 本图 10× 放大。",
           font=font(18), fill=(160, 154, 138, 255))

    rows = [
        ("右朝向", before_r, after_r, False),
        ("左朝向（镜像）", before_l, after_l, True),
    ]
    y = header_h
    for row_title, before, after, is_left in rows:
        d.text((pad_x, y + 2), row_title, font=font(18, True), fill=(222, 205, 165, 255))
        d.line([(pad_x + 4, y + 24), (W - pad_x, y + 24)], fill=(70, 74, 60, 255), width=1)
        y += row_label_h
        for ci, (im, title, is_after) in enumerate([
            (before, "现状 · 第 2 帧（月牙在脚下）", False),
            (after, "修改后 · 第 2 帧（月牙在身前）", True),
        ]):
            x = pad_x + ci * (cell_px + gap_x)
            bg.alpha_composite(cell(im, scale), (x, y))
            border = (120, 200, 140, 255) if is_after else (150, 132, 92, 255)
            d.rectangle([x - 2, y - 2, x + cell_px + 1, y + cell_px + 1], outline=border, width=3)
            badge = ("修改后" if is_after else "现状") + ("（左）" if is_left else "")
            bw = 118 if is_left else 84
            d.rectangle([x + 12, y + 12, x + 12 + bw, y + 12 + 34],
                        fill=(24, 22, 18, 222),
                        outline=(120, 200, 140, 255) if is_after else (190, 160, 96, 255))
            d.text((x + 24, y + 16), badge, font=font(20, True),
                   fill=(200, 255, 214, 255) if is_after else (255, 224, 150, 255))
            caption(d, x, y + cell_px + 10, cell_px, title,
                    f"显示 {SLASH_TIME:.2f}s",
                    color=(214, 244, 218, 255) if is_after else (238, 232, 216, 255))
        # 中间箭头
        ax = pad_x + cell_px + gap_x // 2
        d.text((ax - 16, y + cell_px // 2 - 34), "→", font=font(56, True), fill=(240, 176, 92, 255))
        y += cell_px + cap_h + row_gap

    # ---------------- 三帧连贯条 ----------------
    y += 6
    d.line([(pad_x, y), (W - pad_x, y)], fill=(70, 74, 60, 255), width=1)
    y += 14
    d.text((pad_x, y), "修改后 · 三帧连贯预览（右朝向 / 左朝向镜像）",
           font=font(22, True), fill=(240, 176, 92, 255))
    y += 40
    labels = [
        ("第 1 帧 · 举剑蓄力", RAISE_TIME),
        ("第 2 帧 · 挥砍 + 身前月牙", SLASH_TIME),
        ("第 3 帧 · 收势平举", RECOVER_TIME),
    ]
    total_w = c3 * 3 + 26 * 2
    start_x = (W - total_w) // 2
    for row_i, (row_label, seq) in enumerate([
        ("右", [frames_r[0], after_r, frames_r[2]]),
        ("左", [f.transpose(Image.FLIP_LEFT_RIGHT) for f in [frames_r[0], after_r, frames_r[2]]]),
    ]):
        d.text((start_x - 34, y + 4), row_label, font=font(20, True), fill=(222, 205, 165, 255))
        for ci, fr in enumerate(seq):
            x = start_x + ci * (c3 + 26)
            bg.alpha_composite(cell(fr, s3), (x, y))
            d.rectangle([x - 1, y - 1, x + c3, y + c3], outline=(150, 132, 92, 255), width=2)
            t = labels[ci][0] + f"  {labels[ci][1]:.2f}s"
            d.text((x + 2, y + c3 + 4), t, font=font(16),
                   fill=(214, 244, 218, 255) if ci == 1 else (206, 198, 178, 255))
        y += seq_h

    d.text((pad_x, H_total - 30),
           "说明：本图仅为概念验收稿，尚未改动 pixel-art/player_classes/build.py、warrior_sheet.png 与 player.gd。",
           font=font(16), fill=(150, 146, 134, 255))

    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / "warrior_slash_front_concept.png"
    bg.convert("RGB").save(out)
    return out


def build_gif(raise_r, swing_r, recover_r):
    scale = 8
    seq = [
        (raise_r, 140), (swing_r, 440), (recover_r, 220),
        (raise_r.transpose(Image.FLIP_LEFT_RIGHT), 140),
        (swing_r.transpose(Image.FLIP_LEFT_RIGHT), 440),
        (recover_r.transpose(Image.FLIP_LEFT_RIGHT), 220),
    ]
    frames, durations = [], []
    for idx, dur in [(im, dur) for im, dur in seq]:
        fr = cell(idx, scale).convert("P", palette=Image.Palette.ADAPTIVE, colors=128)
        frames.append(fr)
        durations.append(dur)
    out = OUT / "warrior_slash_front_preview.gif"
    frames[0].save(out, save_all=True, append_images=frames[1:], duration=durations, loop=0, disposal=2)
    return out


def main():
    before_r = B.warrior_attack_swing_right().to_image(PAL)
    after_r = warrior_attack_swing_right_proposed().to_image(PAL)
    raise_r = B.warrior_attack_raise_right().to_image(PAL)
    recover_r = B.warrior_attack_recover_right().to_image(PAL)

    OUT.mkdir(parents=True, exist_ok=True)
    after_r.save(OUT / "warrior_swing_right_proposed.png")
    after_r.transpose(Image.FLIP_LEFT_RIGHT).save(OUT / "warrior_swing_left_proposed.png")
    board = build_board(before_r, after_r, [raise_r, after_r, recover_r])
    gif = build_gif(raise_r, after_r, recover_r)
    print("WARRIOR_SLASH_CONCEPT_OK")
    print("board:", board.relative_to(ROOT))
    print("gif:  ", gif.relative_to(ROOT))


if __name__ == "__main__":
    main()
