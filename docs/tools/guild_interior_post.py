# -*- coding: utf-8 -*-
"""公会内饰概念图后处理：对齐到 480x270 基准分辨率，最近邻 4x 放大，并生成局部放大图。"""
import os
from PIL import Image

BASE = r"C:\Users\26601\Desktop\11.finish\docs\visual\concept\guild"
SRC = os.path.join(BASE, "guild_hall_main.png")

src = Image.open(SRC).convert("RGB")
W, H = 480, 270

# 1) 先按 16:9 裁掉右侧/底部零头，再最近邻缩到 480x270，得到游戏 1x
target_ratio = W / H
w, h = src.size
if w / h > target_ratio:
    new_w = int(h * target_ratio)
    left = (w - new_w) // 2
    src_c = src.crop((left, 0, left + new_w, h))
else:
    new_h = int(w / target_ratio)
    top = (h - new_h) // 2
    src_c = src.crop((0, top, w, top + new_h))

one_x = src_c.resize((W, H), Image.NEAREST)
one_x.save(os.path.join(BASE, "guild_hall_1x.png"))

four_x = one_x.resize((W * 4, H * 4), Image.NEAREST)
four_x.save(os.path.join(BASE, "guild_hall_4x.png"))

# 2) 局部放大：直接从 4x 图上裁，保证像素块一致
crops = {
    "guild_detail_counter": (640, 400, 1280, 830),   # 接待柜台 + 委托板
    "guild_detail_fireplace": (60, 300, 700, 830),   # 壁炉休息区
    "guild_detail_rankwall": (1180, 60, 1900, 560),  # 阶级徽章墙 + 楼梯
}
for name, box in crops.items():
    four_x.crop(box).save(os.path.join(BASE, name + ".png"))

# 3) 道具表：最近邻约束到硬边像素感
props = Image.open(os.path.join(BASE, "guild_props_sheet.png")).convert("RGB")
pw = 512
ph = int(props.height * pw / props.width)
props.resize((pw, ph), Image.NEAREST).resize((pw * 3, ph * 3), Image.NEAREST).save(
    os.path.join(BASE, "guild_props_sheet_4x.png")
)

print("done", one_x.size, four_x.size)
