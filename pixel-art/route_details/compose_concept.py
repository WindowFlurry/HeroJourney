"""Compose Desktop concept boards for 120/140 roadside detail props."""
from __future__ import annotations

import os
import sys
from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
PROPS = os.path.join(HERE, "props")
DESKTOP = r"C:/Users/Lenovo/Desktop"
FONT_B = r"C:/Windows/Fonts/msyhbd.ttc"
FONT_R = r"C:/Windows/Fonts/msyh.ttc"


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(FONT_B if bold else FONT_R, size)


def load_prop(name: str) -> Image.Image:
    return Image.open(os.path.join(PROPS, name + ".png")).convert("RGBA")


def paste_anchor(base: Image.Image, sprite: Image.Image, wx: float, wy: float, cx0: int, cy0: int, scale: int = 1) -> None:
    """Paste sprite so its bottom-center sits at world (wx, wy) relative to crop origin."""
    s = sprite if scale == 1 else sprite.resize((sprite.width * scale, sprite.height * scale), Image.NEAREST)
    px = int(round((wx - cx0) * scale - s.width / 2))
    py = int(round((wy - cy0) * scale - s.height))
    base.alpha_composite(s, (px, py))


def player_frame() -> Image.Image:
    sheet = Image.open(os.path.join(ROOT, "graphics", "characters", "player_warrior.png")).convert("RGBA")
    frame = sheet.crop((0, 0, 48, 48))
    return frame


def draw_card(board: Image.Image, x: int, y: int, w: int, h: int, idx: int, name: str, size: str, note: str,
              prop: Image.Image, accent: tuple) -> None:
    d = ImageDraw.Draw(board, "RGBA")
    d.rounded_rectangle([x, y, x + w, y + h], radius=10, fill=(37, 33, 27, 255), outline=(92, 76, 56, 255), width=2)
    # number badge + title
    d.ellipse([x + 14, y + 12, x + 42, y + 40], fill=accent, outline=(20, 18, 14, 255), width=2)
    d.text((x + 28, y + 26), str(idx), font=font(16, True), fill=(24, 20, 14), anchor="mm")
    d.text((x + 52, y + 11), name, font=font(19, True), fill=(242, 232, 206))
    d.text((x + w - 14, y + 15), size, font=font(14), fill=(168, 158, 136), anchor="ra")
    # sprite preview at 4x (nearest) centered in cards, bottom aligned to a shared ground line
    sp = prop.resize((prop.width * 4, prop.height * 4), Image.NEAREST)
    ground_y = y + h - 68
    board.alpha_composite(sp, (x + (w - sp.width) // 2, ground_y - sp.height))
    d.line([x + 28, ground_y + 1, x + w - 28, ground_y + 1], fill=(74, 62, 46, 255), width=1)
    d.text((x + 16, y + h - 56), note, font=font(14), fill=(206, 196, 172))


def hex_rgb(h: str) -> tuple:
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def build_route(cfg: dict) -> str:
    W, H = 2000, 1480
    board = Image.new("RGBA", (W, H), (24, 22, 19, 255))
    d = ImageDraw.Draw(board, "RGBA")
    accent = cfg["accent"]
    accent2 = cfg["accent2"]

    # subtle background blocks
    d.rectangle([0, 0, W, 118], fill=(31, 27, 22, 255))
    d.line([0, 118, W, 118], fill=cfg["border"], width=2)
    d.text((44, 24), cfg["title"], font=font(38, True), fill=(244, 232, 202))
    d.text((46, 78), cfg["subtitle"], font=font(18), fill=(190, 178, 152))
    d.rounded_rectangle([W - 396, 30, W - 44, 88], radius=10, fill=(41, 35, 27, 255), outline=cfg["border"], width=2)
    d.text((W - 220, 59), cfg["tag"], font=font(20, True), fill=accent, anchor="mm")

    # ---------------- left: in-game mockup panel
    mx, my, mw, mh = 40, 138, 1040, 672
    d.rounded_rectangle([mx, my, mx + mw, my + mh], radius=12, fill=(32, 28, 23, 255), outline=(92, 76, 56, 255), width=2)
    d.text((mx + 18, my + 10), cfg["mock_title"], font=font(18, True), fill=(236, 222, 190))
    d.text((mx + mw - 18, my + 12), cfg["mock_hint"], font=font(14), fill=(162, 152, 132), anchor="ra")
    # crop actual ground, place props at 1x, upscale 2x nearest
    x0, y0, cw, ch = cfg["crop"]
    ground = Image.open(os.path.join(ROOT, cfg["ground"])).convert("RGBA")
    crop = ground.crop((x0 + 320, y0 + 270, x0 + 320 + cw, y0 + 270 + ch))
    for sprite_name, wx, wy, num in cfg["placements"]:
        paste_anchor(crop, load_prop(sprite_name), wx, wy, x0, y0)
    paste_anchor(crop, player_frame(), cfg["player"][0], cfg["player"][1], x0, y0)
    mock = crop.resize((cw * 2, ch * 2), Image.NEAREST).convert("RGBA")
    md = ImageDraw.Draw(mock, "RGBA")
    for sprite_name, wx, wy, num in cfg["placements"]:
        if num is None:
            continue
        px = int((wx - x0) * 2 - 22)
        py = int((wy - y0) * 2 - load_prop(sprite_name).height * 2 - 12)
        px = max(6, min(mock.width - 34, px))
        py = max(6, min(mock.height - 34, py))
        md.ellipse([px, py, px + 28, py + 28], fill=(28, 24, 18, 235), outline=accent, width=2)
        md.text((px + 14, py + 14), str(num), font=font(15, True), fill=(246, 234, 204), anchor="mm")
    mock_x = mx + 10
    mock_y = my + 42
    board.paste(mock, (mock_x, mock_y))
    d.rectangle([mock_x, mock_y, mock_x + mock.width - 1, mock_y + mock.height - 1], outline=(18, 16, 13, 255), width=2)

    # ---------------- right: prop gallery cards
    gx0, gy0 = 1120, 138
    card_w, card_h, gap = 410, 252, 16
    items = cfg["cards"]
    for i, item in enumerate(items):
        col = i % 2
        row = i // 2
        cx = gx0 + col * (card_w + gap)
        cy = gy0 + row * (card_h + gap)
        draw_card(board, cx, cy, card_w, card_h, i + 1, item["name"], item["size"], item["note"],
                  load_prop(item["file"]), accent)

    # ---------------- under mockup: placement notes
    nx, ny, nw, nh = 40, 834, 1040, 382
    d.rounded_rectangle([nx, ny, nx + nw, ny + nh], radius=12, fill=(32, 28, 23, 255), outline=(92, 76, 56, 255), width=2)
    d.text((nx + 20, ny + 14), "落点与节奏", font=font(22, True), fill=(240, 228, 198))
    y = ny + 54
    for line in cfg["placement_notes"]:
        d.text((nx + 22, y), "· " + line, font=font(17), fill=(212, 202, 178))
        y += 31
    # palette
    py = y + 12
    d.text((nx + 22, py), "限定用色", font=font(17, True), fill=(236, 222, 190))
    sx = nx + 22
    for hexc in cfg["palette"]:
        d.rounded_rectangle([sx, py + 30, sx + 40, py + 70], radius=5, fill=hex_rgb(hexc), outline=(14, 12, 10, 255), width=2)
        sx += 52
    d.text((sx + 8, py + 36), cfg["palette_note"], font=font(15), fill=(176, 166, 146))

    # ---------------- bottom full-width strip
    bx, by, bw, bh = 40, 1244, 1920, 196
    d.rounded_rectangle([bx, by, bx + bw, by + bh], radius=12, fill=(32, 28, 23, 255), outline=cfg["border"], width=2)
    d.text((bx + 20, by + 14), "接入方式与约束（确认概念后再实施）", font=font(21, True), fill=(240, 226, 194))
    y = by + 52
    for line in cfg["impl_notes"]:
        d.text((bx + 24, y), "· " + line, font=font(17), fill=(210, 200, 176))
        y += 30
    d.text((bx + bw - 22, by + bh - 20), cfg["footer"], font=font(14), fill=(150, 140, 120), anchor="rs")

    out = os.path.join(DESKTOP, cfg["out"])
    board.convert("RGB").save(out)
    print("saved", out)
    return out


ROUTE_120 = {
    "out": "120白桦径道路细节概念图.png",
    "title": "120 · 白桦径道路细节概念设计",
    "subtitle": "路线细节美化候选稿 ｜ 白桦林、溪岸与路肩小景 ｜ 未接入游戏",
    "tag": "120 BIRCH TRAIL",
    "accent": (150, 178, 106),
    "accent2": (112, 150, 190),
    "border": (96, 110, 76),
    "ground": "scenes/visual/assets/route_120/route_120_ground.png",
    "crop": (150, 80, 500, 300),
    "player": (468, 250),
    "mock_title": "实机地面拼贴示意（2× 放大）",
    "mock_hint": "底图 = route_120_ground.png 真实裁切，道具按 1× 世界像素叠放",
    "placements": [
        ("birch_stump_carved", 302, 345, 7),
        ("fallen_birch_log", 383, 335, 1),
        ("mushroom_cluster", 427, 343, 2),
        ("mossy_roadside_rock", 522, 310, 5),
        ("wildflower_patch", 402, 140, 6),
        ("wildflower_patch", 533, 360, 6),
        ("river_reeds_a", 235, 152, 3),
        ("river_reeds_b", 237, 286, 4),
        ("river_reeds_a", 235, 372, 3),
    ],
    "cards": [
        {"file": "fallen_birch_log", "name": "倒木 · 白桦枯干", "size": "66×32", "note": "放路西侧草地；树皮横纹+断枝+环切面"},
        {"file": "mushroom_cluster", "name": "蘑菇丛", "size": "24×20", "note": "倒木根部或树荫下，可 2 处成对出现"},
        {"file": "river_reeds_a", "name": "溪岸香蒲 · 高株", "size": "30×40", "note": "溪东岸浅水边，间隔摆放，带水面涟漪"},
        {"file": "river_reeds_b", "name": "溪岸香蒲 · 矮株", "size": "26×32", "note": "与高株交替，避免等距排成一行"},
        {"file": "mossy_roadside_rock", "name": "苔石组合", "size": "30×24", "note": "路肩外侧作视觉停顿；苔帽+裂缝+小蕨"},
        {"file": "wildflower_patch", "name": "野花丛", "size": "26×20", "note": "草地空白处点缀 2–3 处，白花配浅蓝花"},
        {"file": "birch_stump_carved", "name": "刻痕桦树桩", "size": "28×26", "note": "路侧空地；刻痕+红布条呼应路线标记"},
    ],
    "placement_notes": [
        "溪岸（x≈235）：香蒲高低交替 3 处，贴合原有河道东岸，不改水面碰撞。",
        "路西草地（(383,335) 一带）：倒木 + 蘑菇丛 + 刻痕树桩围成一组小景，避开主干道。",
        "路东肩（(522,310)）：苔石作左右平衡；野花在 (402,140)、(533,360) 两处稀疏点缀。",
        "所有道具只放在可行走地面边缘，不遮挡原路牌、神社与出口提示。",
        "玩家比例参考：角色高约 26px；倒木约 4.7 个身宽、界石类约 1.5 个身高。",
    ],
    "palette": ["#ece7d4", "#d6d0bc", "#b2ac98", "#8a866e", "#565244", "#56724a", "#7a9254", "#9eb26c", "#686e66", "#90907c"],
    "palette_note": "树皮米白 / 苔绿 / 灰岩 / 腐木棕 —— 低饱和，融入白桦径冷绿底",
    "impl_notes": [
        "落点写入 scenes/visual/route_120_visuals.gd：新增 _add_roadside_details()，以 Sprite2D（nearest / bottom-center 锚点）摆放在地面之上、玩家之下；不新增碰撞。",
        "香蒲只贴溪岸，不遮挡河面；可保留现有落叶/薄雾粒子，不建议额外增加大面积粒子。",
        "素材由 pixel-art/route_details/build.py 生成 1× PNG，接入后放 scenes/visual/assets/route_120/ 并登记 preload。",
        "若确认，将按本图生成正式素材并补实机前后对比截图；落点数量可在实施时微调。",
    ],
    "footer": "HEROJOURNEY · 赤冠之龙 ｜ 概念稿 v1 ｜ 2026-12-17",
}

ROUTE_140 = {
    "out": "140赤烬驿道道路细节概念图.png",
    "title": "140 · 赤烬驿道道路细节概念设计",
    "subtitle": "路线细节美化候选稿 ｜ 焦木、余烬与灾后遗物 ｜ 未接入游戏",
    "tag": "140 ASH WAY",
    "accent": (232, 128, 58),
    "accent2": (236, 186, 92),
    "border": (116, 84, 62),
    "ground": "scenes/visual/assets/route_140/route_140_ground.png",
    "crop": (260, 95, 500, 300),
    "player": (470, 296),
    "mock_title": "实机地面拼贴示意（2× 放大）",
    "mock_hint": "底图 = route_140_ground.png 真实裁切，道具按 1× 世界像素叠放",
    "placements": [
        ("charred_stump", 335, 248, 4),
        ("rune_waystone", 452, 250, 6),
        ("charred_signpost", 505, 345, 1),
        ("ember_cairn", 585, 372, 2),
        ("dead_bramble", 665, 365, 5),
        ("scorched_cargo_debris", 700, 252, 3),
    ],
    "cards": [
        {"file": "charred_signpost", "name": "焦黑路牌", "size": "32×48", "note": "路南侧；断板/缺口/裂缝余烬作竖向剪影"},
        {"file": "ember_cairn", "name": "余烬石堆", "size": "34×26", "note": "路侧营地感；可加小暖光与上升火星粒子"},
        {"file": "scorched_cargo_debris", "name": "烧毁货箱与破桶", "size": "44×30", "note": "路肩灾后遗留，靠近驿站/车辙处"},
        {"file": "charred_stump", "name": "焦炭树桩", "size": "30×26", "note": "路北侧；炭黑轮廓+裂缝微光+灰堆"},
        {"file": "dead_bramble", "name": "枯枝荆棘", "size": "30×24", "note": "荒地填充，可沿路侧重复散布 2–3 处"},
        {"file": "rune_waystone", "name": "烬纹界石", "size": "28×40", "note": "路北侧焦点；斜断石碑+发光誓约符文"},
    ],
    "placement_notes": [
        "路北肩：焦炭树桩 (335,248) → 烬纹界石 (452,250) → 烧毁货箱 (700,252)，与原驿站、熔岩裂隙错开。",
        "路南肩：焦黑路牌 (505,345) → 余烬石堆 (585,372) → 枯枝荆棘 (665,365)，与原有残车保持间距。",
        "余烬橙只用在裂缝、余烬、符文小面积点缀；大面积仍是低饱和炭黑 / 灰褐。",
        "「烬纹界石」「余烬石堆」可在运行时追加暖色光晕/火星粒子，但需保留性能余量（同屏 Light2D ≤ 8）。",
        "玩家比例参考：角色高约 26px；路牌约 1.8 个身高，界石约 1.5 个身高。",
    ],
    "palette": ["#221e1e", "#362e2a", "#52443a", "#705e4e", "#8a7c6a", "#a69882", "#702212", "#bc3a18", "#ec7628", "#fcb048"],
    "palette_note": "炭黑 / 灰烬褐 / 余烬橙红 —— 焦土底上只留少量高亮暖色焦点",
    "impl_notes": [
        "落点写入 scenes/visual/route_140_visuals.gd：新增 _add_roadside_details()，Sprite2D（nearest / bottom-center 锚点），不改碰撞与熔岩裂隙。",
        "余烬石堆、烬纹界石各配 1 个柔和暖光（glow sprite 或小范围 PointLight2D，二选一控制数量）；可选少量火星粒子。",
        "素材由 pixel-art/route_details/build.py 生成 1× PNG，接入后放 scenes/visual/assets/route_140/ 并登记 preload。",
        "若确认，将按本图生成正式素材并补实机前后对比截图；落点数量可在实施时微调。",
    ],
    "footer": "HEROJOURNEY · 赤冠之龙 ｜ 概念稿 v1 ｜ 2026-12-17",
}

if __name__ == "__main__":
    build_route(ROUTE_120)
    build_route(ROUTE_140)
