#!/usr/bin/env python3
"""Ska arena redesign — hero + no-skull layout / phase 2 / notes sheet."""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hero as H  # noqa: E402

OUT = HERE
W, HGT = 432, 480


def draw_layout(phase2):
    im = Image.new("RGBA", (W, HGT), H.SKY + (255,))
    d = ImageDraw.Draw(im)
    rng = random.Random(21)
    for y in range(HGT):
        t = y / HGT
        c = tuple(int(H.SKY[i] * (1 - t) + H.SKY2[i] * t) for i in range(3))
        d.line((0, y, W, y), fill=c + (255,))
    for _ in range(90):
        d.point((rng.randrange(W), rng.randrange(HGT)), fill=H.ASH_L + (255,))

    cx, cy = 216, 240
    H.add_glow(im, cx, cy, 5.2, (150, 48, 20), 26)
    # tide ring / basalt rim / obsidian floor
    tide_r = 180
    d.ellipse((cx - tide_r, cy - tide_r, cx + tide_r, cy + tide_r), fill=H.TIDE + (255,))
    if phase2:
        for i in range(70):
            a = math.tau * i / 70.0
            r = 170 + rng.randint(-4, 5)
            d.point((int(cx + math.cos(a) * r), int(cy + math.sin(a) * r)), fill=H.TIDE_L + (255,))
    d.ellipse((cx - 162, cy - 162, cx + 162, cy + 162), fill=(44, 42, 38, 255))
    d.ellipse((cx - 154, cy - 154, cx + 154, cy + 154), fill=H.OBS + (255,))
    for i in range(10):
        a0 = math.tau * i / 10.0
        a1 = math.tau * (i + 1) / 10.0
        col = H.OBS_L if i % 2 == 0 else (24, 32, 39)
        d.polygon([(cx, cy),
                   (cx + math.cos(a0) * 152, cy + math.sin(a0) * 152),
                   (cx + math.cos(a1) * 152, cy + math.sin(a1) * 152)], fill=col + (255,))
    # bone safe ring
    for k in range(3):
        d.arc((cx - 146 + k * 2, cy - 146 + k * 2, cx + 146 - k * 2, cy + 146 - k * 2),
              0, 360, fill=(H.BONE if k == 0 else H.BONE_D) + (255,), width=1)
    H.add_glow(im, cx, cy, 2.0, (222, 94, 32), 44)
    d.arc((cx - 62, cy - 62, cx + 62, cy + 62), 0, 360, fill=H.GOLD + (255,), width=1)
    d.arc((cx - 50, cy - 50, cx + 50, cy + 50), 0, 360, fill=H.GOLD + (255,), width=1)
    for i in range(10):
        a = math.tau * i / 10.0
        d.line((cx + math.cos(a) * 50, cy + math.sin(a) * 50,
                cx + math.cos(a) * 62, cy + math.sin(a) * 62), fill=H.GOLD + (255,), width=1)

    # giant rib arcs framing the arena (no skull)
    for k in range(3):
        off = k * 12
        H.bone_curve(d, (18 + off, 466), (-16 + off, 240), (126 + off, 42), 7 - k * 2)
        H.bone_curve(d, (414 - off, 466), (448 - off, 240), (306 - off, 42), 7 - k * 2)
    for k in range(2):
        H.bone_curve(d, (110, 10 + k * 8), (216, -22 + k * 10), (322, 10 + k * 8), 6)

    # entry bridge west
    d.polygon([(0, 270), (70, 258), (98, 278), (30, 300), (0, 302)], fill=(34, 31, 28, 255))
    d.line((0, 270, 70, 258), fill=H.BONE_D + (255,), width=2)
    d.line((0, 302, 30, 300), fill=H.BONE_D2 + (255,), width=2)
    for x, y in [(20, 276), (44, 270)]:
        d.rectangle((x - 2, y - 9, x + 2, y), fill=(30, 25, 20, 255))
        d.rectangle((x - 3, y - 14, x + 3, y - 9), fill=H.LAVA_L + (255,))

    # braziers at safe corners
    for pos in [(cx - 118, cy - 118), (cx + 118, cy - 118), (cx - 118, cy + 118), (cx + 118, cy + 118)]:
        H.add_glow(im, pos[0], pos[1], 1.0, (255, 138, 46), 26)
        d.rectangle((pos[0] - 2, pos[1], pos[0] + 2, pos[1] + 10), fill=(30, 25, 20, 255))
        d.rectangle((pos[0] - 4, pos[1] - 8, pos[0] + 4, pos[1]), fill=H.LAVA_L + (255,))
    # lava vents at diagonals
    for pos in [(cx - 90, cy - 150), (cx + 90, cy + 150)]:
        H.add_glow(im, pos[0], pos[1], 0.9, (255, 110, 36), 24)
        d.rectangle((pos[0] - 6, pos[1] - 3, pos[0] + 6, pos[1] + 3), fill=H.LAVA + (255,))

    # stele north (not a skull)
    sx, sy = cx, 108
    d.rectangle((sx - 7, sy - 22, sx + 7, sy), fill=H.BONE_D + (255,))
    d.rectangle((sx - 4, sy - 19, sx + 4, sy - 12), fill=(48, 39, 32, 255))
    d.ellipse((sx - 3, sy - 18, sx + 3, sy - 14), fill=H.GOLD + (255,))

    # Ska and player
    boss = H.actor_frame(H.SKA_SHEET, 0, 0, 128, 128)
    boss = boss.resize((max(1, int(boss.width * 0.52)), max(1, int(boss.height * 0.52))), Image.NEAREST)
    boss = H.outline(boss, (255, 126, 44), 1)
    im.alpha_composite(boss, (cx - boss.width // 2, cy - boss.height // 2))
    player = H.actor_frame(H.PLAYER_SHEET, 0, 0, 48, 48)
    im.alpha_composite(player, (58 - player.width // 2, 270 - player.height // 2))
    if phase2:
        d.arc((cx - 146, cy - 146, cx + 146, cy + 146), 0, 360, fill=H.TIDE_L + (255,), width=2)
    return im


def main():
    hero = Image.open(OUT / "ska_arena_final_4x.png").convert("RGB")
    panel1 = draw_layout(False).convert("RGB")
    panel2 = draw_layout(True).convert("RGB")

    board_w, board_h = 1920, 1760
    board = Image.new("RGB", (board_w, board_h), (22, 20, 18))
    d = ImageDraw.Draw(board)
    d.text((30, 16), "赤烬海岸 · 斯卡竞技场最终设计概念", font=H.font(34, True), fill=(240, 201, 135))
    d.text((30, 56), "最终版：无中央龙骷髅 / 圆形黑曜石祭坛 / 分段肋骨拱 / 骨白安全环 / 赤潮 / 逆光 Ska",
           font=H.font(16), fill=(157, 143, 120))
    d.line((30, 80, board_w - 30, 80), fill=(58, 50, 40), width=2)
    board.paste(hero, (0, 84))
    d.rectangle((0, 84, 1920, 1164), outline=(58, 50, 40), width=2)

    # lower panels
    d.text((40, 1182), "Phase 1 · 俯视布局", font=H.font(22, True), fill=(240, 201, 135))
    board.paste(panel1, (40, 1210))
    d.text((540, 1182), "Phase 2 · 赤潮收拢", font=H.font(22, True), fill=(240, 160, 120))
    board.paste(panel2, (540, 1210))
    d.text((40, 1698), "圆形安全区 / 西侧桥入口 / 北侧石碑 / 四角火盆 / 对角熔岩喷口 / 东西肋骨掩体",
           font=H.font(14), fill=(157, 143, 120))

    # notes
    nx, ny = 1010, 1210
    d.text((nx, ny), "重制要点", font=H.font(22, True), fill=(240, 201, 135))
    notes = [
        "1. 删除中央龙骷髅与它的碰撞体，中心只保留符文地砖。",
        "2. 圆形黑曜石祭坛：骨白安全环 + 赤潮外圈 + 发光符文。",
        "3. 分段肋骨拱从左右/上方围合，深色骨面 + 暖色内缘，不再是漂浮白骨。",
        "4. 四座带基座的火盆、四座潮汐骨柱、对角熔岩喷口，提供可读的战斗参照。",
        "5. 锁链香炉、残旗、符文柱、暗色骨屑/灰草只放在外圈，不挡冲锋线。",
        "6. 西侧改为桥式入口 + 门廊火把，战斗起点和出口都从画面左下读。",
        "7. 北侧石碑/祭坛为唯一高焦点，Boss 从祭坛前、逆光中现身。",
        "8. Phase 2 赤潮收拢，安全环发红光，四座潮汐骨柱同步变红。",
        "9. 中央保持完整冲锋通道；掩体只在东西外圈。",
        "10. 不改 Ska 技能/伤害；先做布景、光照、赤潮边界和碰撞。",
    ]
    y = ny + 38
    for line in notes:
        d.text((nx, y), line, font=H.font(15), fill=(196, 177, 148))
        y += 25
    d.text((nx, y + 12), "验收：中央冲锋线完整、赤潮边界可见、入口可读、Boss/玩家轮廓清晰。",
           font=H.font(14), fill=(226, 180, 120))

    # palette
    py = board_h - 28
    d.text((1010, py - 2), "色板", font=H.font(13), fill=(157, 143, 120))
    x = 1060
    for name, c in [("黑曜", H.OBS), ("骨", H.BONE), ("赤潮", H.TIDE), ("潮亮", H.TIDE_L),
                    ("熔岩", H.LAVA), ("火", H.GOLD), ("余烬", H.EMBER)]:
        d.rectangle((x, py, x + 16, py + 16), fill=c, outline=(58, 50, 40))
        d.text((x + 21, py + 1), name, font=H.font(12), fill=(157, 143, 120))
        x += 100

    out = OUT / "ska_arena_redesign_sheet.png"
    board.save(out)
    desktop = Path.home() / "Desktop" / "赤烬海岸_斯卡竞技场_最终设计概念.png"
    board.save(desktop)
    print("sheet ->", desktop, board.size)


if __name__ == "__main__":
    main()
