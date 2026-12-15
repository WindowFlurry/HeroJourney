# -*- coding: utf-8 -*-
"""从主概念图重新取局部放大，并统计主要色板。"""
import os
from collections import Counter
from PIL import Image

BASE = r"C:\Users\26601\Desktop\11.finish\docs\visual\concept\guild"
one = Image.open(os.path.join(BASE, "guild_hall_1x.png")).convert("RGB")
four = Image.open(os.path.join(BASE, "guild_hall_4x.png")).convert("RGB")

crops = {
    "guild_detail_counter.png": (860, 300, 1440, 720),
    "guild_detail_fireplace.png": (40, 220, 660, 680),
    "guild_detail_rankwall.png": (1120, 40, 1700, 440),
    "guild_detail_stairs.png": (1440, 60, 1900, 600),
}
for name, box in crops.items():
    four.crop(box).save(os.path.join(BASE, name))

# 色板：量化后取高频色
small = one.resize((240, 135), Image.NEAREST).quantize(colors=12, method=Image.MEDIANCUT).convert("RGB")
counts = Counter(small.getdata())
print("top colors:")
for c, n in counts.most_common(12):
    print("#%02X%02X%02X" % c, n)
print("done")
