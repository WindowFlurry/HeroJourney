"""Compose Desktop concept boards for Ember Crown final boss island rework."""
from __future__ import annotations

import os
import sys
from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
A = os.path.join(HERE, "assets")
REF = os.path.join(HERE, "ref")
DESKTOP = r"C:/Users/Lenovo/Desktop"
FONT_B = r"C:/Windows/Fonts/msyhbd.ttc"
FONT_R = r"C:/Windows/Fonts/msyh.ttc"
GOLD = (214, 168, 96)
EMBER = (242, 132, 58)
CREAM = (246, 234, 206)
MUTED = (194, 182, 158)
RED = (228, 126, 100)
GREEN = (140, 208, 152)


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


def draw_bullets(d, x, y, w, items, fnt, col=(214, 204, 180), lh=25, head_col=GOLD, bullet="· "):
    for item in items:
        d.text((x, y), bullet, font=fnt, fill=GOLD)
        tx = x + d.textlength(bullet, font=fnt)
        if isinstance(item, tuple):
            head, text = item
            d.text((tx, y), head, font=fnt, fill=head_col)
            hw = d.textlength(head, font=fnt)
            lines = wrap_text(d, text, fnt, w - (tx - x) - hw)
            first = True
            for line in lines:
                d.text((tx + hw if first else tx + hw, y), line, font=fnt, fill=col)
                y += lh
                first = False
            y -= lh
        else:
            for line in wrap_text(d, item, fnt, w - (tx - x)):
                d.text((tx, y), line, font=fnt, fill=col)
                y += lh
            y -= lh
        y += lh + 3
    return y


def build_board_a() -> str:
    W, H = 2100, 1510
    board = Image.new("RGBA", (W, H), (20, 17, 20, 255))
    d = ImageDraw.Draw(board, "RGBA")
    d.rectangle([0, 0, W, 118], fill=(28, 23, 25, 255))
    d.line([0, 118, W, 118], fill=(132, 84, 58), width=2)
    d.text((44, 24), "烬冠岛 · 最终决战地图视觉重制概念设计（品质对标白桦林地）", font=font(38, True), fill=CREAM)
    d.text((46, 78), "现有平涂靶心地面/粗糙贴图 → 手绘火山岩地表 + 重绘龙巢资产 + 熔岩主光与大气 ｜ 未接入游戏，待验收", font=font(18), fill=MUTED)
    d.rounded_rectangle([W - 436, 30, W - 44, 88], radius=10, fill=(38, 30, 26, 255), outline=(132, 84, 58), width=2)
    d.text((W - 240, 59), "FINAL ISLAND REWORK", font=font(19, True), fill=EMBER, anchor="mm")

    rows = [
        {
            "y": 136,
            "before": os.path.join(REF, "final_mid.png"),
            "after": os.path.join(A, "after_arena_2x.png"),
            "title_b": "现状 BEFORE · 龙巢中央（实机原图）",
            "title_a": "重制 AFTER · 龙巢中央熔岩火口（概念稿，2× 游戏像素）",
            "problems": [
                "地面：单张矢量感 1600×1000 底图，中心是平涂橙黄同心圆 + 8 条直线射线，像靶心不像龙巢。",
                "贴图：黑曜石柱/碎片只是简单几何色块；龙颅骨与肋骨是紫灰单色旧贴图，缺体积细节。",
                "背景：暗紫噪点三角像贴纸，与地面没有层次；没有岩石地层、灰烬、骨骼与余烬细节。",
                "光影：0 个 PointLight2D；熔岩不发光、柱体无投影、无火星/雾/倒影，缺少最终决战的压迫感。",
            ],
            "notes": [
                ("地面重做：", "整张手绘火山岩地表；中央改为不规则熔岩火口（熔岩湖+黑曜石环+岩壳+分叉火裂纹），取代平涂靶心和直线射线。"),
                ("资产重绘：", "黑曜石柱改多面棱晶+岩浆脉络+碎石底；碎片簇、半埋巨龙颅骨（发光眼窝）、龙肋骨（骨笼+绯红晶核）、火盆全部精修。"),
                ("光影体系：", "中央熔岩作主光，橙红溢光扫过岩地与柱体；火盆暖光池；冷紫环境光从上方压暗边缘；柱/骨软阴影、浮尘火星、低雾与暗角。"),
                ("玩法不变：", "4 根柱、4 处碎片簇的掩体坐标，Boss 活动范围、出生点、血量阶段与碰撞逻辑保持不变，仅替换视觉贴图与光效。"),
            ],
        },
        {
            "y": 760,
            "before": os.path.join(REF, "final_spawn.png"),
            "after": os.path.join(A, "after_edge_2x.png"),
            "title_b": "现状 BEFORE · 南侧登陆点（实机原图）",
            "title_a": "重制 AFTER · 南侧登陆点与岛缘黑曜石柱阵（概念稿，2× 游戏像素）",
            "problems": [
                "岛缘：底部被矩形海面直接切断，地面与边界没有可见崖壁，玩家会撞到看不见的岛缘空气墙。",
                "掩体：旧黑曜石柱/碎片像纯色三角形，看不出材质与受光；龙肋骨紫灰色调突兀、漂浮感强。",
                "动线：登陆点缺少台阶/灯火引导，玩家进入战场的路线不清晰。",
                "氛围：没有火盆光池、海面反光、海雾与火星，决战场景像空房间。",
            ],
            "notes": [
                ("岛缘可视化：", "重绘锯齿黑曜石崖壁 + 海面浪沫与赤红反光；边界碰撞贴合可见崖壁轮廓，看见崖边才停步。"),
                ("入口动线：", "南侧登陆石阶 + 两侧火盆夹道 + 熔岩细流汇入海面，把玩家视线引向中央龙巢火口。"),
                ("掩体重绘：", "前景黑曜石碎片簇、两侧精修棱晶柱保留原掩体位置；碰撞按可见底脚登记，不超出透明边缘。"),
                ("光影与大气：", "火盆与熔岩流暖光照射柱体/肋骨/石阶；冷紫顶光与青黑海面形成冷暖对比；海雾、浮尘、火星粒子与暗角。"),
            ],
        },
    ]
    for row in rows:
        y = row["y"]
        d.rounded_rectangle([40, y, 600, y + 604], radius=12, fill=(30, 25, 27, 255), outline=(88, 72, 62, 255), width=2)
        d.text((56, y + 12), row["title_b"], font=font(17, True), fill=RED)
        before = Image.open(row["before"]).convert("RGB").resize((528, 297), Image.LANCZOS)
        board.paste(before, (56, y + 48))
        d.rectangle([56, y + 48, 56 + 527, y + 48 + 296], outline=(14, 12, 14, 255), width=2)
        yy = y + 362
        d.text((56, yy - 4), "现存问题", font=font(16, True), fill=RED)
        yy += 26
        draw_bullets(d, 52, yy, 530, row["problems"], font(14), col=(210, 194, 174), lh=24)

        d.rounded_rectangle([616, y, 1616, y + 604], radius=12, fill=(30, 25, 27, 255), outline=(156, 100, 60, 255), width=2)
        d.text((636, y + 12), row["title_a"], font=font(17, True), fill=CREAM)
        after = Image.open(row["after"]).convert("RGB")
        board.paste(after, (636, y + 48))
        d.rectangle([636, y + 48, 636 + 959, y + 48 + 539], outline=(14, 12, 14, 255), width=2)

        d.rounded_rectangle([1632, y, 2060, y + 604], radius=12, fill=(30, 25, 27, 255), outline=(88, 72, 62, 255), width=2)
        d.text((1650, y + 12), "重制说明", font=font(20, True), fill=CREAM)
        draw_bullets(d, 1646, y + 54, 400, row["notes"], font(14), col=(214, 204, 180), lh=25)

    d.rounded_rectangle([40, 1384, W - 40, 1488], radius=12, fill=(30, 25, 27, 255), outline=(132, 84, 58), width=2)
    d.text((60, 1396), "重制原则", font=font(19, True), fill=GOLD)
    txt = ("以「删掉平涂靶心/粗糙贴图，换成精致手绘资产」为核心：整张手绘火山岩地表与真实熔岩火口取代矢量同心圆；"
           "黑曜石柱、碎片、巨龙颅骨/肋骨、火盆与岛缘全部重绘；以熔岩为主光建立冷暖对比、投影与大气粒子；"
           "保留原有掩体坐标、Boss 行为与碰撞边界，只提升视觉品质与可读性。")
    for i, line in enumerate(wrap_text(d, txt, font(15), W - 140)[:2]):
        d.text((60, 1434 + i * 24), line, font=font(15), fill=(210, 200, 176))

    out = os.path.join(DESKTOP, "烬冠岛最终决战地图视觉重制概念图.png")
    board.convert("RGB").save(out)
    print("saved", out)
    return out


def build_board_b() -> str:
    W, H = 2100, 1870
    board = Image.new("RGBA", (W, H), (20, 17, 20, 255))
    d = ImageDraw.Draw(board, "RGBA")
    d.rectangle([0, 0, W, 118], fill=(28, 23, 25, 255))
    d.line([0, 118, W, 118], fill=(132, 84, 58), width=2)
    d.text((44, 24), "烬冠岛 · 重制资产规格与光影/碰撞方案", font=font(38, True), fill=CREAM)
    d.text((46, 78), "核心资产重绘 ｜ 熔岩主光与大气 ｜ 岛缘/掩体碰撞贴合 ｜ 玩法数值不变 ｜ 未接入游戏，待验收", font=font(18), fill=MUTED)
    d.rounded_rectangle([W - 420, 30, W - 44, 88], radius=10, fill=(38, 30, 26, 255), outline=(132, 84, 58), width=2)
    d.text((W - 232, 59), "BOSS ART SPEC v1", font=font(18, True), fill=EMBER, anchor="mm")

    lx0, lx1 = 40, 1100
    # row1 pillar + shard
    y = 136
    d.rounded_rectangle([lx0, y, lx1, y + 350], radius=12, fill=(30, 25, 27, 255), outline=(88, 72, 62, 255), width=2)
    d.text((lx0 + 18, y + 12), "① 黑曜石柱 / 碎片簇重绘", font=font(20, True), fill=CREAM)
    p_img = Image.open(os.path.join(A, "obsidian_pillar_refined.png")).convert("RGBA")
    s_img = Image.open(os.path.join(A, "obsidian_shard_refined.png")).convert("RGBA")
    p2 = p_img.resize((p_img.width * 2, p_img.height * 2), Image.NEAREST)
    s2 = s_img.resize((s_img.width * 2, s_img.height * 2), Image.NEAREST)
    board.alpha_composite(p2, (lx0 + 34, y + 48))
    board.alpha_composite(s2, (lx0 + 200, y + 162))
    draw_bullets(d, lx0 + 340, y + 58, lx1 - lx0 - 360, [
        ("柱体：", "多面棱晶尖塔，紫黑切面+冷紫高光+底部岩浆脉络；碎石底座扎实落地。"),
        ("碎片簇：", "三片大小错落的黑曜石棱片，裂纹透出橙光。"),
        ("碰撞：", "掩体坐标不变；碰撞按重绘贴图可见底脚登记（椭圆/多边形），不超出透明边缘。"),
    ], font(14), lh=25)

    # row2 skull + ribcage
    y = 502
    cw = (lx1 - lx0 - 16) // 2
    for i, (title, fname, notes) in enumerate([
        ("② 半埋巨龙颅骨 · 176×124", "dragon_skull_refined.png", [
            "侧面 3/4 龙颅：长吻、后掠双角、破损下颌与利齿。",
            "眼窝内燃余烬，下方橙红轮廓光 + 顶部冷紫高光。",
            "半埋灰烬/骨屑堆中，取代旧紫灰单色贴图。"]),
        ("③ 龙肋骨 · 168×106", "ribcage_refined.png", [
            "四道粗细渐变的弯肋 + 底部署名脊椎齿列。",
            "肋下熔岩红橙内透 + 绯红晶核，冷紫顶缘光。",
            "破损断肋与炭黑裂痕，营造巨兽遗骸感。"]),
    ]):
        cx = lx0 + i * (cw + 16)
        d.rounded_rectangle([cx, y, cx + cw, y + 350], radius=12, fill=(30, 25, 27, 255), outline=(88, 72, 62, 255), width=2)
        d.text((cx + 16, y + 12), title, font=font(19, True), fill=CREAM)
        sp = Image.open(os.path.join(A, fname)).convert("RGBA")
        sc = 2 if sp.width <= 176 else 1
        sp2 = sp.resize((sp.width * sc, sp.height * sc), Image.NEAREST)
        board.alpha_composite(sp2, (cx + (cw - sp2.width) // 2, y + 48))
        draw_bullets(d, cx + 14, y + 240 if sp.width <= 176 else y + 210, cw - 28, notes, font(13), lh=23)

    # row3 vent + brazier + notes
    y = 868
    d.rounded_rectangle([lx0, y, lx0 + cw, y + 350], radius=12, fill=(30, 25, 27, 255), outline=(88, 72, 62, 255), width=2)
    d.text((lx0 + 16, y + 12), "④ 熔岩喷口 / 火盆重绘", font=font(19, True), fill=CREAM)
    vent = Image.open(os.path.join(A, "lava_vent_refined.png")).convert("RGBA")
    braz = Image.open(os.path.join(A, "brazier_refined.png")).convert("RGBA")
    v3 = vent.resize((vent.width * 3, vent.height * 3), Image.NEAREST)
    b3 = braz.resize((braz.width * 3, braz.height * 3), Image.NEAREST)
    board.alpha_composite(v3, (lx0 + 26, y + 104))
    board.alpha_composite(b3, (lx0 + 190, y + 68))
    draw_bullets(d, lx0 + 300, y + 64, cw - 314, [
        "熔岩喷口：岩石裂口+多层熔岩芯，边缘小岩片与火星。",
        "火盆：黑曜石雕花盆口+双角支架+明亮余烬火焰。",
        "运行时可加暖色光池/上升火星，但需共享预算。",
    ], font(13), lh=23)
    cx = lx0 + cw + 16
    d.rounded_rectangle([cx, y, lx1, y + 350], radius=12, fill=(30, 25, 27, 255), outline=(88, 72, 62, 255), width=2)
    d.text((cx + 16, y + 12), "⑤ 小装饰与碰撞原则", font=font(19, True), fill=CREAM)
    draw_bullets(d, cx + 12, y + 58, cw - 28, [
        "保留装饰物：余烬/灰堆/碎骨/小晶簇只做贴地低矮视觉件，严格稀疏分布，不遮挡掩体与 Boss 预警线。",
        "小装饰物不添加碰撞体积；不阻挡走位与技能释放。",
        "一切碰撞以模型实体为单位：柱子/碎片按可见底脚，岛缘按可见崖壁轮廓。",
    ], font(14), lh=25)

    # row4 ground old -> new
    y = 1234
    d.rounded_rectangle([lx0, y, lx1, y + 306], radius=12, fill=(30, 25, 27, 255), outline=(88, 72, 62, 255), width=2)
    d.text((lx0 + 16, y + 12), "⑥ 地表 / 岛缘替换（旧 → 新）", font=font(19, True), fill=CREAM)
    old = Image.open(os.path.join(ROOT, "graphics", "boss", "final_island_ground.png")).convert("RGB").crop((320, 180, 1280, 800)).resize((200, 130), Image.LANCZOS)
    new_a = Image.open(os.path.join(A, "after_arena_2x.png")).convert("RGB").crop((330, 120, 630, 315)).resize((200, 130), Image.LANCZOS)
    new_b = Image.open(os.path.join(A, "after_edge_2x.png")).convert("RGB").crop((300, 250, 620, 458)).resize((200, 130), Image.LANCZOS)
    board.paste(old, (lx0 + 20, y + 56))
    board.paste(new_a, (lx0 + 234, y + 56))
    board.paste(new_b, (lx0 + 448, y + 56))
    d.text((lx0 + 22, y + 34), "旧：平涂靶心 + 直线射线", font=font(13), fill=RED)
    d.text((lx0 + 236, y + 34), "新：熔岩火口 + 裂隙地面", font=font(13), fill=GREEN)
    d.text((lx0 + 450, y + 34), "新：岛缘崖壁 + 海面浪沫", font=font(13), fill=GREEN)
    draw_bullets(d, lx0 + 14, y + 198, lx1 - lx0 - 28, [
        "整张 1600×1000 手绘火山岩地表（或分层烘焙 overlay）：岩层、灰烬、断裂岩板、熔岩裂隙与火口湖，取代同心圆/射线矢量图。",
        "岛缘重绘为锯齿黑曜石崖壁与海面过渡；旧噪点三角消失，边界可读。",
    ], font(13), lh=21)

    # right panels
    rx0, rx1 = 1120, 2060
    # lighting
    y = 136
    d.rounded_rectangle([rx0, y, rx1, y + 564], radius=12, fill=(30, 25, 27, 255), outline=(132, 84, 58), width=2)
    d.text((rx0 + 18, y + 12), "光影与氛围方案（对标白桦林地/赤烬海岸）", font=font(20, True), fill=CREAM)
    draw_bullets(d, rx0 + 14, y + 54, rx1 - rx0 - 34, [
        ("主光：", "中央熔岩火口作为暖橙红主光源，向上/外溢光照亮岩地、柱体与肋骨；火口有脉动呼吸与更亮核心。"),
        ("点光预算：", "熔岩主光 + 4 座火盆暖光 + 岛缘/海面冷光，共 ≤ 8 个 PointLight2D（或 glow 叠加替代，保持同屏≤8）。"),
        ("冷暖对比：", "CanvasModulate 压暗整体；上方冷紫环境光勾勒棱晶柱顶、龙骨上缘，底部海面青黑反光；避免全画面糊成一片橙。"),
        ("阴影：", "柱体/巨颅/肋骨/火盆投射软阴影（朝外背离火口方向），脚下接触阴影固定绘制。"),
        ("大气粒子：", "熔岩火星、灰烬漂浮、低雾、火盆余烬；总量 ≤ 300。二阶段可增强火星密度与橙红溢光，不改 gameplay。"),
    ], font(14), lh=25)
    py = y + 486
    d.text((rx0 + 18, py), "主色板", font=font(14, True), fill=GOLD)
    sx = rx0 + 88
    for hexc in ["#0a0810", "#16111c", "#2a2036", "#4a3a62", "#7860a0", "#5c1c12", "#b02a10", "#ec5a18",
                 "#ffa438", "#ffe08a", "#6a5a4e", "#c6b690"]:
        d.rounded_rectangle([sx, py - 4, sx + 34, py + 20], radius=4, fill=hex_rgb(hexc), outline=(12, 10, 12, 255), width=2)
        sx += 44

    # collision / air wall
    y = 716
    d.rounded_rectangle([rx0, y, rx1, y + 394], radius=12, fill=(30, 25, 27, 255), outline=(132, 84, 58), width=2)
    d.text((rx0 + 18, y + 12), "空气墙 / 碰撞对齐（以模型实体为准）", font=font(20, True), fill=CREAM)
    draw_bullets(d, rx0 + 14, y + 54, rx1 - rx0 - 34, [
        ("岛缘：", "沿用现有 72 段轮廓墙，按重绘后的锯齿崖壁内外沿微调贴合；玩家撞到的是可见崖壁/海面，不再凭空停步。"),
        ("黑曜石柱 / 碎片：", "保持 4 柱 4 碎片原坐标与战斗用途；碰撞底脚按新贴图可见实体宽度×高度收齐，不再用整张图包围盒。"),
        ("小装饰物：", "余烬、碎骨、灰堆、小晶簇等只加视觉不加碰撞；不改变走位、技能判定与可躲避路线。"),
        ("玩法锁定：", "Boss 活动范围、出生点、技能判定、血量阶段阈值、掉落与任务结算均不改；纯视觉重制。"),
    ], font(14), lh=25)

    # phase / budget / sparse decor
    y = 1126
    d.rounded_rectangle([rx0, y, rx1, y + 414], radius=12, fill=(30, 25, 27, 255), outline=(132, 84, 58), width=2)
    d.text((rx0 + 18, y + 12), "二阶段表现与性能/验收", font=font(20, True), fill=CREAM)
    draw_bullets(d, rx0 + 14, y + 54, rx1 - rx0 - 34, [
        ("阶段变化：", "一阶段火口稳定橙红；二阶段（血量≤45%）火口核心更亮、岩浆裂纹增亮、火星/灰烬数量小幅增加、暗角略重，强化“赤冠展开”氛围。"),
        ("性能：", "1080p 60fps 目标；同屏 PointLight2D ≤ 8、粒子 ≤ 300、单张烘焙地面代替多 TileMap 层。"),
        ("新增装饰：", "沿用稀疏原则：沿岛缘、柱脚、石阶两侧点缀少量余烬/碎骨/小晶簇，组间距大、不抢主火口焦点。"),
        ("验收：", "无脚本错误、Boss 二阶段与击败流程测试通过；碰撞可视化叠加 + 走位冒烟；补实机前后对比截图。"),
    ], font(14), lh=25)

    # bottom implementation strip
    y = 1560
    d.rounded_rectangle([40, y, W - 40, y + 284], radius=12, fill=(30, 25, 27, 255), outline=(132, 84, 58), width=2)
    d.text((60, y + 12), "实施顺序与验收标准", font=font(21, True), fill=CREAM)
    steps = [
        "① 烘焙地表与岛缘：重做整张 1600×1000 火山岩地表（真实熔岩火口+火裂纹+岩层），岛缘换锯齿黑曜石崖壁与海面过渡，删除旧平涂靶心底图。",
        "② 核心资产重绘：黑曜石柱→碎片簇→巨龙颅骨→龙肋骨→火盆/熔岩喷口；旧紫灰/粗糙贴图引用全部替换；保留原掩体坐标与道具位置。",
        "③ 光影与大气：接入中央熔岩主光、火盆暖光池、冷紫顶光、软阴影、浮尘/火星/海雾与暗角；二阶段增强光效；同屏 Light2D ≤ 8、粒子 ≤ 300。",
        "④ 碰撞与空气墙：岛缘碰撞贴合可见崖壁轮廓；柱子/碎片按可见底脚收齐；小装饰零碰撞；Boss 活动范围与全部玩法逻辑保持不变。",
        "⑤ 验收：完成实机前后对比截图、自动走位/二阶段/击败流程测试与性能检查，确认旧粗糙贴图无残留。",
    ]
    yy = y + 54
    for s in steps:
        draw_bullets(d, 58, yy, W - 130, [s], font(15), lh=23)
        yy += 42

    d.text((44, H - 20), "HEROJOURNEY · 赤冠之龙 ｜ 烬冠岛最终决战地图视觉重制概念稿 v1 ｜ 2026-12-17 ｜ 确认后再实施", font=font(14), fill=(152, 140, 128))
    out = os.path.join(DESKTOP, "烬冠岛重制资产与光影碰撞方案.png")
    board.convert("RGB").save(out)
    print("saved", out)
    return out


if __name__ == "__main__":
    build_board_a()
    build_board_b()
