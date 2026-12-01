# -*- coding: utf-8 -*-
"""把 front_view_dnd/ 下 27 只怪物正视图拼成一张分组总览图。"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = r"C:\Users\26601\Desktop\11.finish"
SRC = os.path.join(ROOT, "graphics", "enemies", "front_view_dnd")
OUT = os.path.join(ROOT, "docs", "enemy_dnd_contact_sheet.png")

MONSTERS = [
    ("straw_effigy", "麦田空壳"),
    ("ash_feather", "灰羽啄食者"),
    ("sapling_wretch", "幼杉魔"),
    ("greyfir_stump", "老杉桩"),
    ("lost_pilgrim", "迷途朝圣者"),
    ("votive_moth", "许愿灯蛾"),
    ("waystone_warden", "石径守卫"),
    ("menhir_golem", "古石阵傀儡"),
    ("cascade_naiad", "瀑布水精"),
    ("faceless_acolyte", "无面侍从"),
    ("blind_oracle", "盲眼神谕"),
    ("bark_hunter", "桦皮猎手"),
    ("gamehound", "猎场猎犬"),
    ("snare_bramble", "陷阱藤"),
    ("ferry_strangler", "渡口绞藻"),
    ("oathbroken_monk", "背誓修士"),
    ("bell_ringer", "钟楼敲钟人"),
    ("mourner", "墓园哀悼者"),
    ("still_sworn", "依旧守誓者"),
    ("unsworn_abbot", "无誓主教"),
    ("slag_skink", "熔渣蜥"),
    ("dragonfire_digger", "龙焰矿工"),
    ("cinder_falcon", "烬羽隼"),
    ("vigil", "灯塔守夜人"),
    ("bone_gleaner", "龙骨拾荒者"),
    ("lava_span_basilisk", "熔岩桥巨蜥"),
    ("ember_crown", "烬冠"),
]

COLS = 7
CELL_W, CELL_H = 230, 250
IMG_BOX = 200
BG = (32, 34, 38, 255)
LABEL = (235, 235, 235, 255)
SUB = (150, 152, 158, 255)

font_path = r"C:\Windows\Fonts\msyh.ttc"
font_name = ImageFont.truetype(font_path, 18)
font_sub = ImageFont.truetype(font_path, 12)

rows = (len(MONSTERS) + COLS - 1) // COLS
sheet = Image.new("RGBA", (COLS * CELL_W, rows * CELL_H), BG)
draw = ImageDraw.Draw(sheet)

for idx, (slug, cn) in enumerate(MONSTERS):
    r, c = divmod(idx, COLS)
    x0, y0 = c * CELL_W, r * CELL_H
    im = Image.open(os.path.join(SRC, slug + ".png")).convert("RGBA")
    im.thumbnail((IMG_BOX, IMG_BOX), Image.NEAREST)
    px = x0 + (CELL_W - im.width) // 2
    py = y0 + (IMG_BOX - im.height) // 2 + 6
    sheet.alpha_composite(im, (px, py))

    name_box = draw.textbbox((0, 0), cn, font=font_name)
    nw = name_box[2] - name_box[0]
    draw.text((x0 + (CELL_W - nw) // 2, y0 + IMG_BOX + 10), cn, font=font_name, fill=LABEL)
    sub_box = draw.textbbox((0, 0), slug, font=font_sub)
    sw = sub_box[2] - sub_box[0]
    draw.text((x0 + (CELL_W - sw) // 2, y0 + IMG_BOX + 34), slug, font=font_sub, fill=SUB)

sheet.convert("RGB").save(OUT)
print("saved:", OUT, sheet.size)
