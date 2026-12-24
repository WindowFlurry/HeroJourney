from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont


ROOT = Path(r"C:\Users\26601\Desktop\11.finish")
OUT = ROOT / "docs" / "minimap_design"
OUT.mkdir(parents=True, exist_ok=True)

SCREENSHOT = ROOT / "docs" / "visual" / "captures" / "profession_stone_bond.png"
FULL_MAP_CAPTURE = ROOT / "docs" / "visual" / "captures" / "minimap_sacred_full.png"
LOCAL_CAPTURE = ROOT / "docs" / "visual" / "captures" / "minimap_grayfir_local.png"
CURRENT_FULL_CAPTURE = ROOT / "docs" / "visual" / "captures" / "minimap_grayfir_full.png"
FONT_BODY = r"C:\Windows\Fonts\msyh.ttc"
FONT_BOLD = r"C:\Windows\Fonts\msyhbd.ttc"
FONT_TITLE = r"C:\Windows\Fonts\FZSTK.TTF"

BG = (22, 19, 15)
PANEL = (31, 26, 20)
PANEL_LIGHT = (48, 39, 28)
PARCHMENT = (229, 215, 183)
TEXT = (211, 201, 181)
MUTED = (137, 126, 108)
GOLD = (201, 155, 78)
GOLD_LIGHT = (238, 202, 122)
GOLD_DARK = (102, 74, 39)
PLAYER = (112, 220, 235)
TEAL = (77, 157, 167)
GREEN = (104, 157, 89)
RED = (193, 67, 49)
PURPLE = (142, 102, 181)
ORANGE = (230, 117, 47)
BLUE = (77, 148, 204)
BLUE_LIGHT = (119, 184, 232)


def font(size: int, bold: bool = False):
    return ImageFont.truetype(FONT_BOLD if bold else FONT_BODY, size)


def title_font(size: int):
    return ImageFont.truetype(FONT_TITLE, size)


def rounded(draw, box, radius, fill, outline=None, width=1):
    draw.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)


def marker_circle(draw, xy, radius, fill, outline, width=3):
    x, y = xy
    draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=fill, outline=outline, width=width)


def draw_diamond(draw, xy, radius, fill, outline=None, width=2):
    x, y = xy
    points = [(x, y - radius), (x + radius, y), (x, y + radius), (x - radius, y)]
    draw.polygon(points, fill=fill)
    if outline:
        draw.line(points + [points[0]], fill=outline, width=width, joint="curve")


def draw_arrow(draw, xy, angle, size, fill, outline):
    x, y = xy
    pts = [(size, 0), (-size * 0.72, -size * 0.62), (-size * 0.40, 0), (-size * 0.72, size * 0.62)]
    rotated = []
    for dx, dy in pts:
        rotated.append((
            x + dx * math.cos(angle) - dy * math.sin(angle),
            y + dx * math.sin(angle) + dy * math.cos(angle),
        ))
    draw.polygon(rotated, fill=fill)
    draw.line(rotated + [rotated[0]], fill=outline, width=3, joint="curve")


def make_minimap(scale: float = 1.0) -> Image.Image:
    """A reusable 360x252 HUD minimap concept for the Sacred Valley."""
    base_w, base_h = 360, 252
    image = Image.new("RGBA", (base_w, base_h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)

    # Frame.
    rounded(draw, (2, 2, base_w - 3, base_h - 3), 11, (*PANEL, 246), (*GOLD, 255), 3)
    rounded(draw, (8, 8, base_w - 9, base_h - 9), 7, None, (89, 65, 38, 230), 2)
    draw.line((14, 42, base_w - 15, 42), fill=(*GOLD_DARK, 235), width=2)

    # Header.
    draw.text((18, 12), "神谕山谷", font=font(16, True), fill=PARCHMENT)
    draw.text((base_w - 68, 14), "局部", font=font(11), fill=MUTED)
    # North marker.
    nx, ny = base_w - 26, 20
    draw.polygon([(nx, ny - 9), (nx - 6, ny + 5), (nx, ny + 2), (nx + 6, ny + 5)], fill=GOLD_LIGHT)
    draw.text((nx - 4, ny + 4), "N", font=font(8, True), fill=GOLD_LIGHT)

    # Map field, clipped visually by a rounded inner panel.
    map_box = (15, 50, base_w - 16, base_h - 36)
    rounded(draw, map_box, 7, (36, 53, 37, 255), (88, 72, 46, 255), 2)
    draw.rectangle((22, 57, base_w - 23, base_h - 43), fill=(47, 65, 46, 255))

    # Uneven valley silhouette and cliffs.
    land = [
        (45, 79), (88, 64), (132, 74), (170, 62), (209, 76), (251, 67),
        (302, 83), (322, 116), (306, 151), (325, 184), (285, 205),
        (244, 193), (205, 207), (165, 194), (126, 205), (86, 193),
        (54, 171), (67, 139), (43, 112),
    ]
    draw.polygon(land, fill=(59, 76, 51, 255), outline=(114, 102, 66, 230))
    draw.line(land + [land[0]], fill=(154, 131, 77, 115), width=2, joint="curve")

    # Stream.
    stream = [(267, 57), (258, 86), (264, 113), (253, 143), (259, 180), (251, 208)]
    draw.line(stream, fill=(18, 45, 50, 255), width=13, joint="curve")
    draw.line(stream, fill=(71, 139, 144, 255), width=6, joint="curve")

    # Paths.
    path = [(177, 209), (182, 178), (177, 149), (182, 116), (177, 79)]
    draw.line(path, fill=(28, 23, 17, 255), width=12, joint="curve")
    draw.line(path, fill=(176, 137, 77, 255), width=6, joint="curve")
    draw.line(path, fill=(227, 190, 113, 100), width=2, joint="curve")
    draw.line([(180, 152), (222, 147), (246, 134)], fill=(121, 94, 56, 210), width=3)

    # Sacred pool and altar.
    draw.ellipse((105, 92, 183, 141), fill=(35, 78, 82, 235), outline=(83, 146, 144, 220), width=2)
    draw.ellipse((132, 102, 166, 133), fill=(75, 57, 35, 255), outline=(*GOLD_LIGHT, 255), width=3)
    draw.ellipse((145, 111, 154, 124), fill=(*ORANGE, 255))

    # Trees as tiny map dots.
    for x, y in [(72, 92), (88, 170), (110, 185), (293, 95), (298, 170), (116, 65)]:
        draw.ellipse((x - 6, y - 6, x + 6, y + 6), fill=(37, 75, 45, 255), outline=(22, 48, 33, 255), width=1)

    # Three profession stones.
    for x, y, color in [(122, 146, RED), (180, 170, GREEN), (229, 143, PURPLE)]:
        marker_circle(draw, (x, y), 10, (31, 27, 22, 255), (*color, 255), 3)
        draw.ellipse((x - 3, y - 3, x + 3, y + 3), fill=(*color, 255))

    # South exit from 101 road.
    draw.rectangle((165, 205, 194, 215), fill=(22, 18, 14, 255), outline=(*GREEN, 255), width=2)
    draw.line((180, 204, 180, 215), fill=(*GREEN, 255), width=2)

    # Save / rest marker.
    sx, sy = 223, 181
    draw.polygon([(sx, sy - 10), (sx + 7, sy + 4), (sx + 2, sy + 9), (sx - 3, sy + 9), (sx - 8, sy + 4)], fill=(*ORANGE, 255), outline=(*GOLD_LIGHT, 255))

    # Main quest marker at the altar.
    draw_diamond(draw, (180, 117), 12, (40, 31, 19, 245), (*GOLD_LIGHT, 255), 3)
    draw_diamond(draw, (180, 117), 5, (*GOLD_LIGHT, 255))

    # Player arrow.
    draw.ellipse((171, 178, 189, 196), fill=(*PLAYER, 40))
    draw_arrow(draw, (180, 187), -math.pi / 2, 11, PLAYER, (24, 71, 81))

    # Fog / unknown area on the east edge.
    fog = Image.new("RGBA", image.size, (0, 0, 0, 0))
    fd = ImageDraw.Draw(fog)
    fd.ellipse((275, 112, 343, 205), fill=(18, 16, 13, 165))
    fog = fog.filter(ImageFilter.GaussianBlur(14))
    image.alpha_composite(fog)
    draw = ImageDraw.Draw(image)
    draw.text((294, 161), "?", font=font(18, True), fill=(*MUTED, 220))

    # Footer.
    draw.line((15, base_h - 31, base_w - 16, base_h - 31), fill=(*GOLD_DARK, 220), width=1)
    draw.text((18, base_h - 25), "南门 · 101道路", font=font(11), fill=MUTED)
    draw.text((base_w - 96, base_h - 25), "M 地区总览", font=font(11, True), fill=GOLD)

    if scale != 1.0:
        image = image.resize((round(base_w * scale), round(base_h * scale)), Image.Resampling.NEAREST)
    return image


def make_game_mockup():
    background = Image.open(SCREENSHOT).convert("RGBA")
    if background.size != (1920, 1080):
        background = background.resize((1920, 1080), Image.Resampling.NEAREST)

    minimap = make_minimap(1.0)
    x, y = 1540, 28

    shadow = Image.new("RGBA", background.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle((x - 8, y - 8, x + 368, y + 260), radius=18, fill=(0, 0, 0, 150))
    shadow = shadow.filter(ImageFilter.GaussianBlur(12))
    background = Image.alpha_composite(background, shadow)
    background.alpha_composite(minimap, (x, y))

    background.convert("RGB").save(OUT / "小地图_游戏内效果.png", quality=96)


def make_component_sheet():
    image = Image.new("RGBA", (1920, 1080), (*BG, 255))
    draw = ImageDraw.Draw(image)

    # Subtle paper grain and contour lines.
    rng = random.Random(140)
    for _ in range(12000):
        x, y = rng.randrange(1920), rng.randrange(1080)
        v = rng.randrange(20, 38)
        draw.point((x, y), fill=(v + 6, v + 2, v, 16))
    for i in range(9):
        draw.ellipse((-200 + i * 170, -180 + i * 90, 850 + i * 130, 540 + i * 70), outline=(92, 71, 44, 22), width=2)

    draw.text((84, 46), "HUD 小地图设计", font=title_font(62), fill=PARCHMENT)
    draw.text((88, 128), "固定方位 · 局部探索 · 任务与危险提示", font=font(21), fill=MUTED)
    draw.line((86, 166, 1834, 166), fill=(*GOLD_DARK, 255), width=2)

    # Large minimap.
    map_large = make_minimap(2.0)
    frame_x, frame_y = 88, 220
    rounded(draw, (frame_x - 18, frame_y - 18, frame_x + map_large.width + 18, frame_y + map_large.height + 18), 18, (25, 22, 18, 255), (*GOLD_DARK, 255), 2)
    image.alpha_composite(map_large, (frame_x, frame_y))
    draw = ImageDraw.Draw(image)

    # Right-hand spec cards.
    panel_x, panel_y, panel_w = 900, 218, 910
    rounded(draw, (panel_x, panel_y, panel_x + panel_w, panel_y + 680), 16, (*PANEL, 255), (*GOLD_DARK, 255), 3)
    draw.text((panel_x + 34, panel_y + 26), "图例", font=font(28, True), fill=GOLD_LIGHT)

    items = [
        ("player", "玩家朝向", "青色箭头；固定北朝上，箭头跟随鼠标朝向", PLAYER),
        ("current_region", "当前地区", "世界总览中蓝色高亮；点击后进入该地区细节", BLUE),
        ("quest", "主线目标", "金色菱形；目标超出范围时贴边显示方向", GOLD_LIGHT),
        ("exit", "区域出口", "绿色门形标记；显示通往哪条道路或区域", GREEN),
        ("save", "存档 / 休整点", "橙色火焰；经过后记录复活点", ORANGE),
        ("boss", "Boss / 危险区", "红色骷髅或叹号；未进入时只在边缘提示", RED),
        ("fog", "未探索区域", "低透明度云雾；进入后逐渐显露局部地形", MUTED),
    ]
    y = panel_y + 86
    for idx, (kind, name, desc, color) in enumerate(items):
        cx, cy = panel_x + 56, y + 24
        marker_circle(draw, (cx, cy), 25, (30, 26, 21, 255), (*color, 255), 3)
        if kind == "player":
            draw_arrow(draw, (cx, cy), -math.pi / 2, 13, PLAYER, (24, 71, 81))
        elif kind == "current_region":
            draw.rounded_rectangle((cx - 14, cy - 12, cx + 14, cy + 12), radius=4, fill=(*BLUE, 255), outline=(*GOLD_LIGHT, 255), width=3)
            draw.rectangle((cx - 5, cy - 4, cx + 5, cy + 4), fill=(*PARCHMENT, 255))
        elif kind == "quest":
            draw_diamond(draw, (cx, cy), 13, (39, 31, 20, 255), (*GOLD_LIGHT, 255), 3)
            draw_diamond(draw, (cx, cy), 5, (*GOLD_LIGHT, 255))
        elif kind == "exit":
            draw.rectangle((cx - 12, cy - 11, cx + 12, cy + 12), outline=(*GREEN, 255), width=3)
            draw.line((cx, cy - 10, cx, cy + 11), fill=(*GREEN, 255), width=3)
        elif kind == "save":
            draw.polygon([(cx, cy - 15), (cx + 9, cy + 3), (cx + 3, cy + 13), (cx - 3, cy + 13), (cx - 10, cy + 3)], fill=(*ORANGE, 255), outline=(*GOLD_LIGHT, 255))
        elif kind == "boss":
            draw.ellipse((cx - 12, cy - 14, cx + 12, cy + 10), fill=(*RED, 255))
            draw.rectangle((cx - 8, cy + 6, cx + 8, cy + 15), fill=(*RED, 255))
            draw.ellipse((cx - 7, cy - 5, cx - 2, cy), fill=(24, 18, 15, 255))
            draw.ellipse((cx + 2, cy - 5, cx + 7, cy), fill=(24, 18, 15, 255))
        else:
            draw.text((cx - 7, cy - 14), "?", font=font(23, True), fill=(*MUTED, 255))
        draw.text((panel_x + 104, y + 5), name, font=font(20, True), fill=PARCHMENT)
        draw.text((panel_x + 270, y + 7), desc, font=font(17), fill=TEXT)
        y += 86

    # Interaction rules.
    rules_x, rules_y = 900, 930
    rounded(draw, (rules_x, rules_y, 1810, 1028), 12, (35, 29, 22, 255), (*GOLD_DARK, 255), 2)
    draw.text((rules_x + 22, rules_y + 16), "交互", font=font(20, True), fill=GOLD_LIGHT)
    draw.text((rules_x + 110, rules_y + 17), "M 打开地区总览  ·  当前地区蓝色高亮  ·  点击地区查看细节  ·  目标离屏时用边缘箭头提示", font=font(17), fill=TEXT)

    image.convert("RGB").save(OUT / "小地图_组件与规则.png", quality=96)


def make_region_overview():
    """World region overview: all region nodes and connections, one blue current region."""
    image = Image.new("RGBA", (1920, 1080), (*BG, 255))
    draw = ImageDraw.Draw(image)

    # Subtle paper grain and contour lines.
    rng = random.Random(271)
    for _ in range(14000):
        x, y = rng.randrange(1920), rng.randrange(1080)
        v = rng.randrange(20, 38)
        draw.point((x, y), fill=(v + 6, v + 2, v, 16))
    for i in range(10):
        draw.ellipse(
            (-260 + i * 175, -230 + i * 96, 1040 + i * 125, 650 + i * 62),
            outline=(92, 71, 44, 20),
            width=2,
        )

    draw.text((84, 46), "世界地区总览", font=title_font(62), fill=PARCHMENT)
    draw.text(
        (88, 128),
        "第一层：地区节点与道路连接  ·  点击地区进入细节  ·  当前地区使用蓝色高亮",
        font=font(21),
        fill=MUTED,
    )
    draw.line((86, 166, 1834, 166), fill=(*GOLD_DARK, 255), width=2)

    # Overview map panel.
    rounded(draw, (70, 198, 1850, 900), 18, (25, 22, 18, 255), (*GOLD_DARK, 255), 3)
    rounded(draw, (88, 216, 1832, 882), 12, (25, 47, 50, 255), (66, 64, 49, 255), 2)

    # Stylized main land and the final island.
    mainland = [
        (145, 655), (175, 466), (278, 327), (438, 278), (578, 336),
        (675, 470), (780, 378), (1010, 320), (1190, 342), (1350, 438),
        (1438, 590), (1354, 722), (1190, 752), (1088, 830), (924, 830),
        (792, 764), (648, 795), (500, 748), (360, 815), (218, 744),
    ]
    draw.polygon(mainland, fill=(48, 65, 48, 255), outline=(128, 113, 73, 235))
    draw.line(mainland + [mainland[0]], fill=(182, 151, 88, 120), width=3, joint="curve")

    island = [
        (1394, 706), (1472, 676), (1586, 700), (1678, 770),
        (1652, 842), (1544, 864), (1438, 826), (1368, 786),
    ]
    draw.polygon(island, fill=(62, 47, 42, 255), outline=(146, 87, 61, 230))
    draw.line(island + [island[0]], fill=(204, 113, 73, 110), width=3, joint="curve")

    # Compass rose.
    draw.text((1748, 244), "N", font=font(20, True), fill=GOLD_LIGHT)
    draw.polygon([(1758, 278), (1746, 314), (1758, 306), (1770, 314)], fill=GOLD_LIGHT)
    draw.line((1758, 306, 1758, 344), fill=(*GOLD_DARK, 255), width=3)

    # Region nodes. Only the region name/status is shown; local details stay in level two.
    nodes = {
        "grayfir": ("灰杉村", 330, 585, "open"),
        "sacred_valley": ("神谕山谷", 330, 370, "open"),
        "white_deer": ("白鹿镇", 840, 585, "current"),
        "birch": ("白桦林地", 840, 790, "quest"),
        "abbey": ("失誓修道院", 840, 370, "open"),
        "red_ash": ("赤烬海岸", 1320, 585, "open"),
        "island": ("烬冠岛", 1560, 790, "locked"),
    }

    routes = [
        ("grayfir", "sacred_valley", "101 神谕山径", False),
        ("grayfir", "white_deer", "110 灰鹿古道", False),
        ("white_deer", "birch", "120 白桦径", False),
        ("white_deer", "abbey", "130 失誓朝圣路", False),
        ("white_deer", "red_ash", "140 赤烬驿道", False),
        ("white_deer", "island", "白鹿镇码头 · 海路", True),
    ]

    # Roads are drawn below the nodes.
    for start, end, label, sea in routes:
        _, x1, y1, _ = nodes[start]
        _, x2, y2, _ = nodes[end]
        if sea:
            dx, dy = x2 - x1, y2 - y1
            length = max(1, int(math.hypot(dx, dy)))
            for i in range(0, length, 22):
                t1 = i / length
                t2 = min(1.0, (i + 12) / length)
                draw.line(
                    (
                        x1 + dx * t1,
                        y1 + dy * t1,
                        x1 + dx * t2,
                        y1 + dy * t2,
                    ),
                    fill=(83, 153, 170, 255),
                    width=6,
                )
        else:
            draw.line((x1, y1, x2, y2), fill=(24, 19, 14, 255), width=14)
            draw.line((x1, y1, x2, y2), fill=(176, 137, 77, 255), width=7)
            draw.line((x1, y1, x2, y2), fill=(235, 199, 122, 105), width=2)

        lx, ly = (x1 + x2) // 2, (y1 + y2) // 2
        text_w = int(draw.textlength(label, font=font(16, True)))
        rounded(
            draw,
            (lx - text_w // 2 - 13, ly - 16, lx + text_w // 2 + 13, ly + 16),
            9,
            (29, 25, 20, 246),
            (83, 153, 170, 235) if sea else (*GOLD_DARK, 235),
            2,
        )
        draw.text((lx - text_w // 2, ly - 12), label, font=font(16, True), fill=TEXT)

    # Node cards.
    node_w, node_h = 220, 92
    for _, (name, cx, cy, state) in nodes.items():
        box = (cx - node_w // 2, cy - node_h // 2, cx + node_w // 2, cy + node_h // 2)
        if state == "current":
            rounded(draw, (box[0] - 10, box[1] - 10, box[2] + 10, box[3] + 10), 18, (33, 67, 94, 120), (*BLUE, 110), 4)
            rounded(draw, box, 13, (33, 75, 108, 255), BLUE_LIGHT, 5)
        elif state == "locked":
            rounded(draw, box, 13, (36, 34, 31, 255), (82, 75, 64, 255), 3)
        else:
            rounded(draw, box, 13, (54, 43, 30, 255), (*GOLD, 255), 3)

        fill = BLUE_LIGHT if state == "current" else (MUTED if state == "locked" else PARCHMENT)
        name_w = int(draw.textlength(name, font=font(25, True)))
        draw.text((cx - name_w // 2, cy - 31), name, font=font(25, True), fill=fill)

        status = "当前地区" if state == "current" else "未解锁" if state == "locked" else "已发现"
        status_color = BLUE_LIGHT if state == "current" else MUTED
        status_w = int(draw.textlength(status, font=font(14, True)))
        draw.text((cx - status_w // 2, cy + 11), status, font=font(14, True), fill=status_color)

        if state == "quest":
            draw_diamond(draw, (box[2] - 22, box[1] + 22), 14, (39, 31, 20, 255), (*GOLD_LIGHT, 255), 3)
            draw_diamond(draw, (box[2] - 22, box[1] + 22), 6, (*GOLD_LIGHT, 255))
        elif state == "locked":
            lx, ly = box[2] - 24, box[1] + 24
            rounded(draw, (lx - 8, ly - 1, lx + 8, ly + 13), 3, (87, 78, 64, 255), None)
            draw.arc((lx - 6, ly - 11, lx + 6, ly + 3), 180, 360, fill=(155, 141, 116, 255), width=3)

    # Interaction bar and legend.
    rounded(draw, (70, 924, 1850, 1030), 14, (35, 29, 22, 255), (*GOLD_DARK, 255), 2)
    draw.text(
        (94, 950),
        "M 关闭总览  ·  点击已发现地区查看细节  ·  Esc 返回上一层",
        font=font(21, True),
        fill=GOLD_LIGHT,
    )

    lx, ly = 1016, 974
    rounded(draw, (lx, ly - 12, lx + 26, ly + 14), 5, (33, 75, 108, 255), BLUE_LIGHT, 3)
    draw.text((lx + 36, ly - 14), "当前地区", font=font(17), fill=TEXT)
    draw_diamond(draw, (lx + 180, ly + 1), 12, (39, 31, 20, 255), (*GOLD_LIGHT, 255), 2)
    draw_diamond(draw, (lx + 180, ly + 1), 5, (*GOLD_LIGHT, 255))
    draw.text((lx + 202, ly - 14), "主线目标", font=font(17), fill=TEXT)
    draw.line((lx + 330, ly, lx + 382, ly), fill=(176, 137, 77, 255), width=8)
    draw.text((lx + 396, ly - 14), "陆路", font=font(17), fill=TEXT)
    draw.line((lx + 490, ly, lx + 542, ly), fill=(83, 153, 170, 255), width=5)
    draw.text((lx + 556, ly - 14), "海路", font=font(17), fill=TEXT)
    draw.text((lx + 642, ly - 14), "暗色节点 = 未解锁", font=font(17), fill=MUTED)

    image.convert("RGB").save(OUT / "地区总览_当前地区高亮.png", quality=96)


def make_region_detail_mockup():
    """Second-level detail view, reusing the actual region canvas capture."""
    source = Image.open(FULL_MAP_CAPTURE).convert("RGBA")
    if source.size != (1920, 1080):
        source = source.resize((1920, 1080), Image.Resampling.NEAREST)

    image = Image.new("RGBA", (1920, 1080), (*BG, 255))
    draw = ImageDraw.Draw(image)
    rng = random.Random(314)
    for _ in range(12000):
        x, y = rng.randrange(1920), rng.randrange(1080)
        v = rng.randrange(20, 38)
        draw.point((x, y), fill=(v + 6, v + 2, v, 16))
    for i in range(9):
        draw.ellipse(
            (-200 + i * 170, -180 + i * 90, 850 + i * 130, 540 + i * 70),
            outline=(92, 71, 44, 22),
            width=2,
        )

    # Same 416x236 logical panel dimensions as the in-game full map (4x scale).
    panel = (128, 68, 1792, 1012)
    rounded(draw, (panel[0] - 14, panel[1] - 14, panel[2] + 14, panel[3] + 14), 28, (0, 0, 0, 150), None)
    rounded(draw, panel, 14, (*PANEL, 250), (*GOLD, 255), 8)
    draw.rectangle((176, 184, 1744, 864), fill=(27, 23, 18, 255), outline=(*GOLD, 255), width=4)

    # Reuse the region rendering from the real game capture.
    region_map = source.crop((176, 184, 1744, 864))
    image.alpha_composite(region_map, (176, 184))
    draw = ImageDraw.Draw(image)

    draw.text((176, 88), "神谕山谷", font=title_font(44), fill=PARCHMENT)
    draw.text((176, 146), "世界地区总览  /  神谕山谷", font=font(20), fill=MUTED)
    draw.text((1400, 98), "N ▲ 北", font=font(24, True), fill=GOLD_LIGHT)
    draw.text((1400, 138), "第二级 · 地区细节", font=font(22), fill=GOLD)
    draw.line((176, 174, 1744, 174), fill=(*GOLD_DARK, 255), width=3)

    draw.line((176, 868, 1744, 868), fill=(*GOLD_DARK, 255), width=3)
    draw.text((176, 886), "◆ 主线目标  ·  职业石碑", font=font(24), fill=TEXT)
    rounded(draw, (1474, 878, 1744, 930), 10, (45, 36, 25, 255), (*GOLD, 255), 3)
    draw.text((1514, 890), "← 返回地区总览", font=font(22, True), fill=GOLD_LIGHT)
    draw.text(
        (176, 962),
        "◆ 主线目标    门 区域出口    火 存档/休整    ! Boss/危险    ? 未探索",
        font=font(17),
        fill=MUTED,
    )
    draw.text((1420, 958), "M 关闭地图  ·  Esc 返回上一层", font=font(18, True), fill=GOLD)

    image.convert("RGB").save(OUT / "地区细节_返回总览.png", quality=96)


def make_current_audit_sheet():
    """Side-by-side audit of the minimap implementation that exists in the project now."""
    image = Image.new("RGBA", (1920, 700), (*BG, 255))
    draw = ImageDraw.Draw(image)
    draw.text((52, 32), "当前项目小地图实装审计", font=title_font(46), fill=PARCHMENT)
    draw.text(
        (56, 92),
        "现状并非空白：局部图与单地区全屏图已完成，缺口是世界地区总览与两级交互。",
        font=font(19),
        fill=MUTED,
    )
    draw.line((52, 124, 1868, 124), fill=(*GOLD_DARK, 255), width=2)

    left = Image.open(LOCAL_CAPTURE).convert("RGBA").resize((900, 506), Image.Resampling.LANCZOS)
    right = Image.open(CURRENT_FULL_CAPTURE).convert("RGBA").resize((900, 506), Image.Resampling.LANCZOS)
    image.alpha_composite(left, (50, 162))
    image.alpha_composite(right, (970, 162))
    draw = ImageDraw.Draw(image)

    draw.text((50, 132), "现状 A · HUD 局部小地图", font=font(21, True), fill=GOLD_LIGHT)
    draw.text((970, 132), "现状 B · M 键全屏图（仅当前地区）", font=font(21, True), fill=GOLD_LIGHT)
    draw.rectangle((50, 162, 950, 668), outline=(*GOLD_DARK, 255), width=2)
    draw.rectangle((970, 162, 1870, 668), outline=(*GOLD_DARK, 255), width=2)

    # Red outline marks the UI area discussed by the audit.
    draw.rectangle((772, 174, 946, 295), outline=(*RED, 255), width=4)
    draw.rectangle((1030, 194, 1810, 636), outline=(*RED, 255), width=4)

    notes = [
        ("局部图：点击后切换局部跟随 / 固定区域图", (50, 672)),
        ("全屏图：当前地区适配铺满，点击切换固定 / 局部", (970, 672)),
    ]
    for text, (x, y) in notes:
        draw.text((x, y), text, font=font(16, True), fill=TEXT)
    image.convert("RGB").save(OUT / "现状_局部与全屏.png", quality=96)


if __name__ == "__main__":
    make_game_mockup()
    make_component_sheet()
    make_region_overview()
    make_region_detail_mockup()
    make_current_audit_sheet()
    print(OUT / "小地图_游戏内效果.png")
    print(OUT / "小地图_组件与规则.png")
    print(OUT / "地区总览_当前地区高亮.png")
    print(OUT / "地区细节_返回总览.png")
    print(OUT / "现状_局部与全屏.png")
