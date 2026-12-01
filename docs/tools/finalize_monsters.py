# -*- coding: utf-8 -*-
"""把概念稿最近邻定稿到低分辨率像素立绘。

普通怪 32px 高，精英 36px，首领 48px；透明背景，输出到 graphics/enemies/final/。
区域专属怪源稿在 front_view_dnd/，道路通用怪源稿在 front_view_road/。
同时生成 8 倍放大预览与总览图，供人工复核眼睛/高光是否需要补点。
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = r"C:\Users\26601\Desktop\11.finish"
SRC_REGION = os.path.join(ROOT, "graphics", "enemies", "front_view_dnd")
SRC_ROAD = os.path.join(ROOT, "graphics", "enemies", "front_view_road")
FINAL = os.path.join(ROOT, "graphics", "enemies", "final")
PREVIEW = os.path.join(FINAL, "preview")
SHEET = os.path.join(ROOT, "docs", "enemy_final_contact_sheet.png")

# role: normal 32 / elite 36 / boss 48
REGION = [
    ("straw_effigy", "麦田空壳", "normal"),
    ("ash_feather", "灰羽啄食者", "normal"),
    ("sapling_wretch", "幼杉魔", "normal"),
    ("greyfir_stump", "老杉桩", "elite"),
    ("lost_pilgrim", "迷途朝圣者", "normal"),
    ("votive_moth", "许愿灯蛾", "normal"),
    ("waystone_warden", "石径守卫", "elite"),
    ("menhir_golem", "古石阵傀儡", "elite"),
    ("cascade_naiad", "瀑布水精", "normal"),
    ("faceless_acolyte", "无面侍从", "normal"),
    ("blind_oracle", "盲眼神谕", "boss"),
    ("bark_hunter", "桦皮猎手", "normal"),
    ("gamehound", "猎场猎犬", "normal"),
    ("snare_bramble", "陷阱藤", "normal"),
    ("ferry_strangler", "渡口绞藻", "elite"),
    ("oathbroken_monk", "背誓修士", "normal"),
    ("bell_ringer", "钟楼敲钟人", "normal"),
    ("mourner", "墓园哀悼者", "elite"),
    ("still_sworn", "依旧守誓者", "elite"),
    ("unsworn_abbot", "无誓主教", "boss"),
    ("slag_skink", "熔渣蜥", "normal"),
    ("dragonfire_digger", "龙焰矿工", "normal"),
    ("cinder_falcon", "烬羽隼", "normal"),
    ("vigil", "灯塔守夜人", "elite"),
    ("bone_gleaner", "龙骨拾荒者", "normal"),
    ("lava_span_basilisk", "熔岩桥巨蜥", "elite"),
    ("ember_crown", "烬冠", "boss"),
]

ROAD = [
    ("road_goblin", "小径哥布林", "normal"),
    ("road_wolf", "荒原狼", "normal"),
    ("road_bat", "道旁蝠", "normal"),
    ("road_skeleton", "古道骷髅", "normal"),
    ("road_archer", "骸骨弓手", "normal"),
    ("road_slime", "泥淖史莱姆", "normal"),
    ("road_gnoll", "豺狗斥候", "normal"),
    ("road_kobold", "隘口投石手", "normal"),
]

HEIGHT = {"normal": 32, "elite": 36, "boss": 48}
PAD = 2
SCALE = 8
BG = (32, 34, 38, 255)
LABEL = (235, 235, 235, 255)
SUB = (150, 152, 158, 255)

os.makedirs(PREVIEW, exist_ok=True)

font_path = r"C:\Windows\Fonts\msyh.ttc"
font_name = ImageFont.truetype(font_path, 18)
font_sub = ImageFont.truetype(font_path, 12)


def finalize(src_dir: str, slug: str, role: str) -> tuple[Image.Image, int]:
    im = Image.open(os.path.join(src_dir, slug + ".png")).convert("RGBA")
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    h = HEIGHT[role]
    w = max(1, round(im.width * h / im.height))
    im = im.resize((w, h), Image.NEAREST)
    side = h + PAD * 2
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.alpha_composite(im, ((side - w) // 2, (side - h) // 2))
    return canvas, side


def make_preview(canvas: Image.Image, side: int) -> Image.Image:
    prev = Image.new("RGBA", (side * SCALE, side * SCALE), BG)
    big = canvas.resize((side * SCALE, side * SCALE), Image.NEAREST)
    prev.alpha_composite(big)
    return prev


jobs = [(SRC_REGION, m) for m in REGION] + [(SRC_ROAD, m) for m in ROAD]
for src_dir, (slug, _cn, role) in jobs:
    canvas, side = finalize(src_dir, slug, role)
    canvas.save(os.path.join(FINAL, slug + ".png"))
    make_preview(canvas, side).save(os.path.join(PREVIEW, slug + "_preview.png"))

# 总览图（区域 27 + 道路 8）
ALL = REGION + ROAD
COLS = 7
CELL_W, CELL_H = 230, 250
rows = (len(ALL) + COLS - 1) // COLS
sheet = Image.new("RGBA", (COLS * CELL_W, rows * CELL_H), BG)
draw = ImageDraw.Draw(sheet)

for idx, (slug, cn, role) in enumerate(ALL):
    r, c = divmod(idx, COLS)
    x0, y0 = c * CELL_W, r * CELL_H
    prev = Image.open(os.path.join(PREVIEW, slug + "_preview.png")).convert("RGBA")
    prev.thumbnail((190, 190), Image.NEAREST)
    px = x0 + (CELL_W - prev.width) // 2
    py = y0 + (190 - prev.height) // 2 + 4
    sheet.alpha_composite(prev, (px, py))

    name_box = draw.textbbox((0, 0), cn, font=font_name)
    nw = name_box[2] - name_box[0]
    draw.text((x0 + (CELL_W - nw) // 2, y0 + 196), cn, font=font_name, fill=LABEL)
    sub = f"{slug} · {HEIGHT[role]}px"
    sub_box = draw.textbbox((0, 0), sub, font=font_sub)
    sw = sub_box[2] - sub_box[0]
    draw.text((x0 + (CELL_W - sw) // 2, y0 + 220), sub, font=font_sub, fill=SUB)

sheet.convert("RGB").save(SHEET)
print("finals:", len(ALL), "->", FINAL)
print("sheet:", SHEET)
