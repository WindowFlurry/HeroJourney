"""Compose Desktop concept boards for Red Ash Coast visual rework."""
from __future__ import annotations

import os
import random
import sys
from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
ASSETS = os.path.join(HERE, "assets")
REF = os.path.join(HERE, "ref")
PROPS = os.path.join(ROOT, "pixel-art", "coast_details", "props")
DESKTOP = r"C:/Users/Lenovo/Desktop"
FONT_B = r"C:/Windows/Fonts/msyhbd.ttc"
FONT_R = r"C:/Windows/Fonts/msyh.ttc"
GOLD = (208, 170, 104)
EMBER = (234, 148, 74)
CREAM = (244, 232, 202)
MUTED = (190, 178, 152)


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(FONT_B if bold else FONT_R, size)


def hex_rgb(h: str) -> tuple:
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def wrap_text(draw, text, fnt, max_w):
    lines = []
    cur = ""
    for ch in text:
        if draw.textlength(cur + ch, font=fnt) <= max_w:
            cur += ch
        else:
            if cur:
                lines.append(cur)
            cur = ch
    if cur:
        lines.append(cur)
    return lines


def draw_bullets(d, x, y, w, lines, fnt, col=(212, 202, 178), lh=28, title_col=CREAM, bullet="· "):
    """lines may be (text) or ('head', text)."""
    for item in lines:
        if isinstance(item, tuple):
            head, text = item
            # draw head in gold then wrapped text same line(s)
            d.text((x, y), bullet, font=fnt, fill=GOLD)
            hx = x + d.textlength(bullet, font=fnt)
            d.text((hx, y), head, font=fnt, fill=GOLD)
            hw = d.textlength(head, font=fnt)
            words = wrap_text(d, text, fnt, w - (hx - x) - hw)
            first = True
            for line in words:
                if first:
                    d.text((hx + hw, y), line, font=fnt, fill=col)
                    first = False
                else:
                    d.text((hx + hw, y), line, font=fnt, fill=col)
                    y += lh
                break
            # remainder wrapped under same indent
            rest_text = text[len(words[0]):] if words else ""
            rem = wrap_text(d, rest_text, fnt, w - (hx - x) - hw)
            for line in rem:
                y += lh
                d.text((hx + hw, y), line, font=fnt, fill=col)
        else:
            d.text((x, y), bullet, font=fnt, fill=GOLD)
            tx = x + d.textlength(bullet, font=fnt)
            for line in wrap_text(d, item, fnt, w - (tx - x)):
                d.text((tx, y), line, font=fnt, fill=col)
                y += lh
            y -= lh
        y += lh + 2
    return y


# ===========================================================================
# BOARD A : before/after visual rework
# ===========================================================================

def build_board_a() -> str:
    W, H = 2100, 1510
    board = Image.new("RGBA", (W, H), (24, 22, 19, 255))
    d = ImageDraw.Draw(board, "RGBA")
    d.rectangle([0, 0, W, 118], fill=(31, 27, 22, 255))
    d.line([0, 118, W, 118], fill=(116, 84, 62), width=2)
    d.text((44, 24), "赤烬海岸 · 视觉重制概念设计（品质对标白桦林地）", font=font(38, True), fill=CREAM)
    d.text((46, 78), "原有粗糙贴图/随机拼贴地表 → 手绘烘焙地表 + 重绘核心资产 + 完整光影/大气 ｜ 未接入游戏，待验收", font=font(18), fill=MUTED)
    d.rounded_rectangle([W - 420, 30, W - 44, 88], radius=10, fill=(41, 35, 27, 255), outline=(116, 84, 62), width=2)
    d.text((W - 232, 59), "COAST REWORK", font=font(20, True), fill=EMBER, anchor="mm")

    rows = [
        {
            "y": 136,
            "before": os.path.join(REF, "coast_wreck.png"),
            "after": os.path.join(ASSETS, "after_wreck_2x.png"),
            "title_b": "现状 BEFORE · 沉船湾（实机原图）",
            "title_a": "重制 AFTER · 沉船湾（概念稿，2× 游戏像素）",
            "problems": [
                "沉船：320×176 单层粗贴图，船壳、破洞、帆、舱门挤在一起，几乎一块色。",
                "地表：16px 随机拼贴砖块，沙/灰/海分界生硬，缺少手绘颗粒与潮线。",
                "光影：全图 0 个 PointLight2D，仅叠加平面光斑；没有船体投影、水面倒影。",
                "氛围：没有雾带、浮尘、火星；画面发灰发平，缺少主次焦点。",
            ],
            "notes": [
                ("重绘沉船：", "船壳拆成外板/甲板/破洞三层，破洞露出弯肋骨与横梁；重画破帆褶皱、撕裂缺口、缆绳、断桅、船首断栏、绳圈、货箱，补藤壶、海藻、锈蚀。"),
                ("地表重做：", "整张烘焙分区地表：玄武岩台地 → 灰烬带 → 湿沙 → 浅海潮线，手绘裂纹/潮池/海藻与颗粒簇，岸线加 2 帧白浪。"),
                ("光影体系：", "船舱暖窗/灯笼作主光，照亮甲板并投在湿沙与水面上；冷青环境光勾船体上缘；船体右下软阴影；雾带、浮尘与火星粒子、暗角。"),
                ("保留装饰：", "骨桩、盐霜滩痕、半埋鲸肋等稀疏保留，全部改由新光影统一打亮，不再抢主船焦点。"),
            ],
        },
        {
            "y": 760,
            "before": os.path.join(REF, "coast_light_match.png"),
            "after": os.path.join(ASSETS, "after_lighthouse_2x.png"),
            "title_b": "现状 BEFORE · 灯塔营地（实机原图）",
            "title_a": "重制 AFTER · 灯塔营地（概念稿，2× 游戏像素）",
            "problems": [
                "建筑：灯塔、守塔人小屋由大色块拼成，屋顶/石墙/门窗缺少层次和材质细节。",
                "地面：暗色重复拼砖铺满，没有前庭铺装、台阶和与建筑的衔接。",
                "光影：灯室不发光、无光柱；窗户/篝火/灯柱只有平面光斑，没有投影。",
                "氛围：建筑与地面贴在一起，没有接触阴影和体积空气，营地不像地标。",
            ],
            "notes": [
                ("重绘建筑：", "灯塔重画石砌分层、铁艺栏杆、玻璃灯室与暖灯芯；小屋重画瓦片屋顶、歪烟囱、石墙、木门与暖窗；补石阶与前庭。"),
                ("前庭铺装：", "手绘错缝石板广场（裂纹、磨损、苔/灰缝），外围玄武岩+灰烬过渡；前景衔接海面/浪线，取代满地随机拼砖。"),
                ("光影体系：", "灯室暖光 + 斜向体积光柱；窗光/门光/祭坛火/灯柱形成多处暖光池；建筑右下软阴影；海面冷青反光；雾、浮尘、火星与暗角。"),
                ("预算与保留：", "PointLight2D 总数 ≤ 8、粒子 ≤ 300；此前新增的绳桩、灰堆、符文断板、盐枯灌木稀疏保留。"),
            ],
        },
    ]

    for row in rows:
        y = row["y"]
        # before card
        d.rounded_rectangle([40, y, 600, y + 604], radius=12, fill=(32, 28, 23, 255), outline=(92, 76, 56, 255), width=2)
        d.text((56, y + 12), row["title_b"], font=font(17, True), fill=(214, 160, 132))
        before = Image.open(row["before"]).convert("RGB").resize((528, 297), Image.LANCZOS)
        board.paste(before, (56, y + 48))
        d.rectangle([56, y + 48, 56 + 527, y + 48 + 296], outline=(16, 14, 12, 255), width=2)
        yy = y + 362
        d.text((56, yy - 4), "现存问题", font=font(16, True), fill=(228, 132, 108))
        yy += 26
        draw_bullets(d, 52, yy, 530, row["problems"], font(14), col=(206, 190, 168), lh=24)

        # after card
        d.rounded_rectangle([616, y, 1616, y + 604], radius=12, fill=(32, 28, 23, 255), outline=(148, 102, 64, 255), width=2)
        d.text((636, y + 12), row["title_a"], font=font(17, True), fill=CREAM)
        after = Image.open(row["after"]).convert("RGB")
        board.paste(after, (636, y + 48))
        d.rectangle([636, y + 48, 636 + 959, y + 48 + 539], outline=(16, 14, 12, 255), width=2)

        # notes card
        d.rounded_rectangle([1632, y, 2060, y + 604], radius=12, fill=(32, 28, 23, 255), outline=(92, 76, 56, 255), width=2)
        d.text((1650, y + 12), "重制说明", font=font(20, True), fill=CREAM)
        draw_bullets(d, 1646, y + 54, 400, row["notes"], font(14), col=(210, 200, 176), lh=25)

    # bottom principle strip
    d.rounded_rectangle([40, 1384, W - 40, 1486], radius=12, fill=(32, 28, 23, 255), outline=(116, 84, 62), width=2)
    d.text((60, 1396), "重制原则", font=font(19, True), fill=GOLD)
    txt = ("以「删掉粗糙贴图并用精致手绘资产替换」为核心：原随机 16px 拼贴地表改为整张烘焙/大块 overlay；"
           "沉船、灯塔、小屋、海蚀洞、龙骨祭坛、崖壁与道具逐项重绘；统一光影/投影/雾/粒子/水面反射；"
           "此前新增的骨桩、绳桩、白浪、盐霜等装饰物全部保留，仅做稀疏分布（沿主路/坡道/潮线成组，组间距≥160px）。")
    lines = wrap_text(d, txt, font(15), W - 140)
    yy = 1432
    for line in lines[:2]:
        d.text((60, yy), line, font=font(15), fill=(210, 200, 176))
        yy += 24

    out = os.path.join(DESKTOP, "赤烬海岸视觉重制概念图.png")
    board.convert("RGB").save(out)
    print("saved", out)
    return out


# ===========================================================================
# BOARD B : asset specs + retained props + lighting + air walls
# ===========================================================================

def old_tile_sample(w=190, h=110):
    im = Image.new("RGBA", (w, h), (40, 33, 28, 255))
    files = ["basalt.png", "ash.png", "sand.png", "sea.png", "charred.png", "bone_floor.png"]
    tiles = []
    for f in files:
        p = os.path.join(ROOT, "graphics", "coast", f)
        if os.path.exists(p):
            tiles.append(Image.open(p).convert("RGBA"))
    rng = random.Random(3)
    for ty in range(0, h, 16):
        for tx in range(0, w, 16):
            t = rng.choice(tiles) if tiles else None
            if t is None:
                continue
            ax = rng.choice([0, 16, 32, 48, 64, 80, 96, 112])
            crop = t.crop((ax, 0, ax + 16, 16)).resize((16, 16))
            im.alpha_composite(crop, (tx, ty))
    return im


def new_ground_sample():
    src = Image.open(os.path.join(ASSETS, "after_wreck_2x.png")).convert("RGB")
    # ground band sample: sand/sea/foam from lower-left area (already 2x)
    return src.crop((30, 300, 360, 510)).resize((190, 110), Image.LANCZOS)


def build_board_b() -> str:
    W, H = 2100, 1870
    board = Image.new("RGBA", (W, H), (24, 22, 19, 255))
    d = ImageDraw.Draw(board, "RGBA")
    d.rectangle([0, 0, W, 118], fill=(31, 27, 22, 255))
    d.line([0, 118, W, 118], fill=(116, 84, 62), width=2)
    d.text((44, 24), "赤烬海岸 · 重制资产规格与光影/空气墙方案", font=font(38, True), fill=CREAM)
    d.text((46, 78), "核心资产重绘清单 ｜ 保留的新增装饰物 ｜ 光影/粒子预算 ｜ 空气墙同步修复 ｜ 未接入游戏，待验收", font=font(18), fill=MUTED)
    d.rounded_rectangle([W - 420, 30, W - 44, 88], radius=10, fill=(41, 35, 27, 255), outline=(116, 84, 62), width=2)
    d.text((W - 232, 59), "ART SPEC v1", font=font(20, True), fill=EMBER, anchor="mm")

    # ------------------------- left column asset cards
    lx0, lx1 = 40, 1100

    # card 1: shipwreck refined (big)
    y = 136
    d.rounded_rectangle([lx0, y, lx1, y + 384], radius=12, fill=(32, 28, 23, 255), outline=(92, 76, 56, 255), width=2)
    d.text((lx0 + 18, y + 12), "① 沉船重绘 · shipwreck_refined（1× 320×176）", font=font(20, True), fill=CREAM)
    ship = Image.open(os.path.join(ASSETS, "shipwreck_refined.png")).convert("RGBA")
    sp2 = ship.resize((ship.width * 2, ship.height * 2), Image.NEAREST)
    board.alpha_composite(sp2, (lx0 + 26, y + 28))
    tx = lx0 + 26 + sp2.width + 20
    bullets = [
        ("结构：", "外板/甲板/破洞三层，破洞露弯曲肋骨与横梁。"),
        ("细节：", "破帆褶皱+撕裂缺口、缆绳、断桅、船首断栏、绳圈、货箱、藤壶海藻。"),
        ("光照：", "船舱暖窗/灯笼为自发光点，甲板受光、船腹落在阴影里。"),
        ("碰撞：", "删除旧 320×176 矩形阻挡，改沿新船体可见底脚的多边形/分块矩形。"),
    ]
    draw_bullets(d, tx - 4, y + 54, lx1 - tx - 10, bullets, font(14), lh=24)

    # row 2: lighthouse + keeper hut
    y = 534
    cw = (lx1 - lx0 - 16) // 2
    for i, (title, file, file_size_note, notes) in enumerate([
        ("② 灯塔重绘 · 96×144", "lighthouse_refined.png", "",
         [("石砌：", "分层块石+受光面/背光面+裂纹。"),
          ("灯室：", "玻璃格+暖灯芯+栏杆，运行时叠加体积光柱。"),
          ("入口：", "暖光拱门+石阶衔接前庭铺地。")]),
        ("③ 守塔人小屋 · 112×88", "keeper_hut_refined.png", "",
         [("屋顶：", "歪斜瓦片+烟囱+受光金边。"),
          ("墙面：", "分层石墙、木门、暖光窗。"),
          ("周边：", "木桶/木箱/苔灰收边。")]),
    ]):
        cx = lx0 + i * (cw + 16)
        d.rounded_rectangle([cx, y, cx + cw, y + 344], radius=12, fill=(32, 28, 23, 255), outline=(92, 76, 56, 255), width=2)
        d.text((cx + 16, y + 12), title, font=font(18, True), fill=CREAM)
        sp = Image.open(os.path.join(ASSETS, file)).convert("RGBA")
        sp2 = sp.resize((sp.width * 2, sp.height * 2), Image.NEAREST)
        board.alpha_composite(sp2, (cx + 22, y + 52))
        draw_bullets(d, cx + 22 + sp2.width + 10, y + 58, cw - sp2.width - 50, notes, font(13), lh=22)

    # row 3: cave mouth + ground/texture rework
    y = 892
    d.rounded_rectangle([lx0, y, lx0 + cw, y + 344], radius=12, fill=(32, 28, 23, 255), outline=(92, 76, 56, 255), width=2)
    d.text((lx0 + 16, y + 12), "④ 海蚀洞洞口 · 140×104", font=font(18, True), fill=CREAM)
    cave = Image.open(os.path.join(ASSETS, "cave_mouth_refined.png")).convert("RGBA")
    cave2 = cave.resize((cave.width * 2, cave.height * 2), Image.NEAREST)
    board.alpha_composite(cave2, (lx0 + 20, y + 54))
    draw_bullets(d, lx0 + 20 + cave2.width + 6, y + 66, cw - cave2.width - 40, [
        ("岩壁：", "层叠玄武岩面+裂纹+钟乳石。"),
        ("发光：", "青绿水晶与暖色誓约符文，作为洞口焦点。"),
        ("潮汐：", "涨潮叠加可见红潮水幕，低潮撤掉。"),
    ], font(13), lh=22)

    cx = lx0 + cw + 16
    d.rounded_rectangle([cx, y, lx1, y + 344], radius=12, fill=(32, 28, 23, 255), outline=(92, 76, 56, 255), width=2)
    d.text((cx + 16, y + 12), "⑤ 地表 / 岩壁替换（旧 → 新）", font=font(18, True), fill=CREAM)
    old_s = old_tile_sample(190, 110)
    new_s = new_ground_sample()
    board.alpha_composite(old_s, (cx + 16, y + 52))
    board.paste(new_s, (cx + 220, y + 52))
    d.text((cx + 16, y + 30), "旧：16px 随机拼砖", font=font(13), fill=(210, 140, 116))
    d.text((cx + 220, y + 30), "新：烘焙分区地表 + 手绘细节", font=font(13), fill=(140, 210, 162))
    draw_bullets(d, cx + 10, y + 176, cw - 24, [
        "整张烘焙地表取代随机 TileMap 拼贴：玄武岩高台→灰烬→湿沙→浅海，带自然分区过渡。",
        "崖壁/礁石改为手绘层叠岩面与过渡边，取代 16px 重复 cliff_wall。",
        "岸线白浪 2 帧、潮池涟漪、潮汐叠层；保留海藻/贝壳/浮木等小细节。",
    ], font(13), lh=22)

    # row 4: arena rework card
    y = 1250
    d.rounded_rectangle([lx0, y, lx1, y + 270], radius=12, fill=(32, 28, 23, 255), outline=(92, 76, 56, 255), width=2)
    d.text((lx0 + 16, y + 12), "⑥ 龙骨祭坛 / 竞技场地面重绘（次优先）", font=font(18, True), fill=CREAM)
    arena = Image.open(os.path.join(ASSETS, "arena_rework_thumb.png")).convert("RGBA")
    board.alpha_composite(arena, (lx0 + 30, y + 68))
    draw_bullets(d, lx0 + 30 + arena.width + 26, y + 62, lx1 - arena.width - 100, [
        "地面改为手绘石板/黑曜石拼花 + 浮雕法阵，加分段缝与裂纹。",
        "余烬裂缝自发光 + 四座火盆真实暖光与软阴影；骨肋框景补骨纹高光。",
        "竞技场外围潮汐叠加红色水面高光/波纹，提升立体感而不改战斗范围。",
    ], font(14), lh=24)

    # ------------------------- right column panels
    rx0, rx1 = 1120, 2060

    # panel: retained new props
    y = 136
    d.rounded_rectangle([rx0, y, rx1, y + 462], radius=12, fill=(32, 28, 23, 255), outline=(116, 84, 62), width=2)
    d.text((rx0 + 18, y + 12), "保留的新增装饰物（不删除 · 稀疏分布）", font=font(20, True), fill=CREAM)
    props = [
        ("bone_waypost", "引路骨桩", "崖坡口/岔路"),
        ("rope_post", "缆绳木桩", "崖边/坡道两侧"),
        ("rib_bones", "半埋鲸肋", "沉船湾/浅滩"),
        ("ash_drift", "风积灰堆", "高台/灰烬崖"),
        ("salt_patch", "盐霜滩痕", "低滩湿沙带"),
        ("foam_strip_a", "岸线白浪 2 帧", "沿岸线连续铺"),
        ("obsidian_shard", "黑曜碎片", "祭坛外围/转角"),
        ("rune_slab", "符文断板", "石板路/潮门前"),
        ("dead_salt_bush", "盐枯灌木", "沙滩/高台空地"),
    ]
    cell_w = (rx1 - rx0 - 36) // 3
    cell_h = 122
    for i, (fname, label, sub) in enumerate(props):
        col = i % 3; row = i // 3
        cx = rx0 + 12 + col * (cell_w + 6)
        cy = y + 50 + row * (cell_h + 4)
        d.rounded_rectangle([cx, cy, cx + cell_w - 4, cy + cell_h - 4], radius=8, fill=(40, 35, 28, 255), outline=(86, 70, 52, 255), width=1)
        label_x = cx + 130
        if fname == "foam_strip_a":
            sp = Image.open(os.path.join(PROPS, "foam_strip_a.png")).convert("RGBA")
            sp = sp.resize((sp.width * 2, sp.height * 2), Image.NEAREST)
            board.alpha_composite(sp, (cx + 8, cy + 20))
            sp2 = Image.open(os.path.join(PROPS, "foam_strip_b.png")).convert("RGBA")
            sp2 = sp2.resize((sp2.width * 2, sp2.height * 2), Image.NEAREST)
            board.alpha_composite(sp2, (cx + 8, cy + 52))
            label_x = cx + 148
        else:
            sp = Image.open(os.path.join(PROPS, fname + ".png")).convert("RGBA")
            sp = sp.resize((sp.width * 2, sp.height * 2), Image.NEAREST)
            board.alpha_composite(sp, (cx + 12, cy + 22))
        d.text((label_x, cy + 26), label, font=font(15, True), fill=CREAM)
        d.text((label_x, cy + 52), sub, font=font(12), fill=(178, 166, 142))
    note = ("稀疏规则：沿主路/坡道/潮线成组 2–4 个，组间距 ≥ 160px；高台与沙滩保留大面积留白；"
            "全部为贴地/低矮视觉件，不新增碰撞，低潮/高潮不遮挡入口。")
    yy = y + 430 - 34
    for line in wrap_text(d, note, font(13), rx1 - rx0 - 36)[:2]:
        d.text((rx0 + 18, yy), line, font=font(13), fill=MUTED)
        yy += 20

    # panel: lighting plan
    y = 614
    d.rounded_rectangle([rx0, y, rx1, y + 446], radius=12, fill=(32, 28, 23, 255), outline=(116, 84, 62), width=2)
    d.text((rx0 + 18, y + 12), "光影与氛围方案（对标白桦林地）", font=font(20, True), fill=CREAM)
    lines = [
        ("全局调色：", "CanvasModulate 冷青暖棕基底 + 统一后期分级/暗角，提高对比与冷暖层次，去掉灰蒙感。"),
        ("主光与点光：", "灯塔灯室暖光+斜向体积光柱、船舱窗/灯笼、祭坛篝火、火盆、灯柱、熔岩口；同屏 PointLight2D ≤ 8，带软阴影/遮挡。"),
        ("地面受光：", "暖光池照在湿沙/石板/水面上形成高光与倒影；建筑与船体右下投影、接触阴影固定绘制。"),
        ("水与岸线：", "海面微光/潮池涟漪/2 帧白浪；涨潮红潮叠层加流动高光；雾带沿低滩与海面漂浮。"),
        ("粒子预算：", "海雾 + 浮尘 + 火星/灰烬 + 小水雾，总量 ≤ 300；暗角只压边缘，保持 1080p 60fps 目标。"),
    ]
    draw_bullets(d, rx0 + 14, y + 52, rx1 - rx0 - 34, lines, font(14), lh=24)
    # palette swatches
    py = y + 376
    d.text((rx0 + 18, py), "主色板", font=font(14, True), fill=GOLD)
    sx = rx0 + 88
    for hexc in ["#0c0a0c", "#2d1f16", "#5c402a", "#9e7246", "#c69860", "#e09a36", "#ffcf6e",
                 "#1c3c44", "#2f7a82", "#7fcbc4", "#c9bc9c", "#4c4758"]:
        d.rounded_rectangle([sx, py - 4, sx + 34, py + 20], radius=4, fill=hex_rgb(hexc), outline=(14, 12, 10, 255), width=2)
        sx += 44

    # panel: air wall fixes
    y = 1076
    d.rounded_rectangle([rx0, y, rx1, y + 296], radius=12, fill=(32, 28, 23, 255), outline=(116, 84, 62), width=2)
    d.text((rx0 + 18, y + 12), "空气墙同步修复（与重绘资产对齐）", font=font(20, True), fill=CREAM)
    lines = [
        "沉船：碰撞改沿新船体可见底脚的多边形/分块矩形，透明边角不再挡人。",
        "海蚀洞：涨潮/回落显示红潮水幕+泡沫微粒，低潮消失；阻挡 = 可见水幕。",
        "灯塔/小屋/岩柱等大件：按可见底脚登记 footprint，碰撞不超出也不缺边。",
        "崖壁两处斜坡口：骨桩+绳桩+火盆标记；入口缺口与视觉开口一致。",
        "验收：碰撞可视化叠加 + 自动走位冒烟，逐项穿过出口/斜坡/船门/洞门/潮门。",
    ]
    draw_bullets(d, rx0 + 14, y + 52, rx1 - rx0 - 34, lines, font(14), lh=24)

    # bottom implementation order strip
    y = 1540
    d.rounded_rectangle([40, y, W - 40, y + 292], radius=12, fill=(32, 28, 23, 255), outline=(116, 84, 62), width=2)
    d.text((60, y + 12), "实施顺序与验收标准", font=font(21, True), fill=CREAM)
    steps = [
        "① 烘焙地表与分区：按新色板重做整张海岸地表（或大块 overlay），删除随机 16px 拼砖；崖壁/礁石换手绘岩面。",
        "② 核心资产重绘：沉船→灯塔/守塔人小屋→海蚀洞→龙骨祭坛/竞技场→营地帐篷/栈桥/骨堆等；重绘后删除旧粗贴图引用。",
        "③ 光影与大气：接入点光/软阴影/体积光柱/水面高光/白浪 2 帧/雾/火星/浮尘与暗角；同屏 Light2D ≤ 8、粒子 ≤ 300。",
        "④ 装饰物落点：保留骨桩、绳桩、鲸肋、灰堆、盐霜、白浪、黑曜碎片、符文断板、盐枯灌木；稀疏分散在道路/坡道/潮线旁。",
        "⑤ 空气墙对齐与验收：按新资产脚印重做碰撞；碰撞可视化 + 自动走位冒烟通过；补实机前后对比截图。不改战斗/任务/存档逻辑。",
    ]
    yy = y + 54
    for s in steps:
        draw_bullets(d, 58, yy, W - 130, [s], font(15), lh=23)
        yy += 42

    d.text((44, H - 20), "HEROJOURNEY · 赤冠之龙 ｜ 赤烬海岸视觉重制概念稿 v1 ｜ 2026-12-17 ｜ 确认后再实施", font=font(14), fill=(150, 140, 120))
    out = os.path.join(DESKTOP, "赤烬海岸重制资产与光影方案.png")
    board.convert("RGB").save(out)
    print("saved", out)
    return out


if __name__ == "__main__":
    build_board_a()
    build_board_b()
