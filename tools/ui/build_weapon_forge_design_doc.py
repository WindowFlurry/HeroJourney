from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps
from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.shared import Cm, Pt, RGBColor

import build_minimap_design_doc as base


ROOT = Path(r"C:\Users\26601\Desktop\11.finish")
CONCEPT_DIR = ROOT / "docs" / "weapon_forge_design"
CONCEPT_DIR.mkdir(parents=True, exist_ok=True)
FLOW = CONCEPT_DIR / "誓火锻魂获取流程.png"
OUTPUT = ROOT / "docs" / "职业武器获取与誓火锻魂方案.docx"

FONT_BODY = r"C:\Windows\Fonts\msyh.ttc"
FONT_BOLD = r"C:\Windows\Fonts\msyhbd.ttc"
FONT_TITLE = r"C:\Windows\Fonts\FZSTK.TTF"

BG = (20, 18, 15)
PANEL = (35, 29, 23)
PANEL_LIGHT = (50, 41, 30)
PARCHMENT = (229, 214, 181)
TEXT = (220, 210, 191)
MUTED = (147, 136, 116)
GOLD = (201, 155, 78)
GOLD_LIGHT = (238, 202, 122)
GOLD_DARK = (102, 74, 39)
RED = (170, 68, 51)
GREEN = (109, 151, 86)
PURPLE = (133, 98, 171)
TEAL = (86, 157, 165)


def font(size: int, bold: bool = False):
    return ImageFont.truetype(FONT_BOLD if bold else FONT_BODY, size)


def title_font(size: int):
    return ImageFont.truetype(FONT_TITLE, size)


def rgba(color, alpha=255):
    return (*color, alpha)


def draw_centered(draw, box, text, fnt, fill, spacing=8):
    x1, y1, x2, y2 = box
    lines = text.split("\n")
    line_heights = []
    line_widths = []
    for line in lines:
        bbox = draw.textbbox((0, 0), line, font=fnt)
        line_widths.append(bbox[2] - bbox[0])
        line_heights.append(bbox[3] - bbox[1])
    total_h = sum(line_heights) + spacing * (len(lines) - 1)
    cy = (y1 + y2 - total_h) / 2
    for line, width, height in zip(lines, line_widths, line_heights):
        draw.text(((x1 + x2 - width) / 2, cy), line, font=fnt, fill=fill)
        cy += height + spacing


def draw_arrow(draw, x1, y1, x2, y2, color=GOLD, width=5):
    draw.line((x1, y1, x2, y2), fill=color, width=width)
    angle = math.atan2(y2 - y1, x2 - x1)
    head = 15
    for delta in (2.55, -2.55):
        draw.line((x2, y2, x2 + math.cos(angle + delta) * head, y2 + math.sin(angle + delta) * head), fill=color, width=width)


def load_weapon_icon(name: str, size=160):
    icon = Image.open(ROOT / "graphics" / "ui" / name).convert("RGBA")
    bbox = icon.getbbox()
    if bbox:
        icon = icon.crop(bbox)
    return ImageOps.contain(icon, (size, size), method=Image.Resampling.NEAREST)


def make_flow_image():
    image = Image.new("RGBA", (1800, 1020), (*BG, 255))
    draw = ImageDraw.Draw(image)
    rng = random.Random(1205)
    for _ in range(16000):
        x, y = rng.randrange(1800), rng.randrange(1020)
        v = rng.randrange(18, 35)
        draw.point((x, y), fill=(v + 6, v + 2, v, 25))

    draw.rectangle((28, 28, 1772, 992), outline=rgba(GOLD_DARK), width=3)
    draw.rectangle((40, 40, 1760, 980), outline=(83, 64, 41, 220), width=1)
    draw.text((66, 52), "WEAPON DESIGN  /  OATHFORGE", font=font(19, True), fill=GOLD)
    draw.text((64, 84), "誓火锻魂 · 职业武器获取", font=title_font(58), fill=PARCHMENT)
    draw.text((68, 158), "守护者不固定掉落某职业武器；所有 Boss 共同提升账号锻造等级。", font=font(22), fill=MUTED)
    draw.line((66, 202, 1732, 202), fill=rgba(GOLD_DARK), width=2)

    boxes = [
        ((84, 256, 432, 430), "任意守护者完成", "击败 Boss + 点燃誓火", GOLD_LIGHT),
        ((506, 256, 916, 430), "誓火锻魂 +1", "账号共享  I → II → III", RED),
        ((988, 256, 1294, 430), "白鹿镇铁匠", "领取当前职业武器 / 升级", GOLD),
        ((1370, 256, 1730, 430), "当前职业武器", "强化基础攻击与右键技能", TEAL),
    ]
    for index, (box, title, desc, accent) in enumerate(boxes):
        x1, y1, x2, y2 = box
        draw.rounded_rectangle(box, radius=16, fill=rgba(PANEL, 248), outline=rgba(GOLD_DARK), width=3)
        draw.rounded_rectangle((x1 + 8, y1 + 8, x2 - 8, y2 - 8), radius=10, outline=(92, 73, 48, 220), width=2)
        draw.rectangle((x1 + 18, y1 + 20, x1 + 24, y2 - 20), fill=rgba(accent))
        draw.text((x1 + 42, y1 + 30), title, font=font(27, True), fill=PARCHMENT)
        draw.text((x1 + 42, y1 + 80), desc, font=font(20), fill=MUTED)
        if index < len(boxes) - 1:
            next_x1 = boxes[index + 1][0][0]
            draw_arrow(draw, x2 + 10, (y1 + y2) // 2, next_x1 - 16, (y1 + y2) // 2)

    draw.text((70, 488), "三职业武器阶段", font=font(30, True), fill=GOLD_LIGHT)
    draw.text((330, 497), "同一把武器随锻魂等级成长，不拆成九把低差异武器。", font=font(19), fill=MUTED)

    cards = [
        {
            "x": 74, "icon": "weapon_sword.png", "name": "誓钢长剑", "class": "战士",
            "color": RED, "skill": "剑·锐意",
            "rows": [
                "I   解锁剑·锐意，破甲并获得临时护甲",
                "II  持续更久，格挡后反击剑气增强",
                "III 剑·锐意命中后释放范围剑气",
            ],
        },
        {
            "x": 642, "icon": "weapon_bow.png", "name": "风弦猎弓", "class": "游侠",
            "color": GREEN, "skill": "弓·风矢",
            "rows": [
                "I   解锁风矢，高速贯穿并返还法力",
                "II  命中后额外回蓝，并破防首个目标",
                "III 命中后分裂侧风箭追击附近敌人",
            ],
        },
        {
            "x": 1210, "icon": "weapon_staff.png", "name": "烬语法杖", "class": "法师",
            "color": PURPLE, "skill": "余烬回响",
            "rows": [
                "I   火焰技能附加余烬爆炸与燃烧",
                "II  余烬爆炸范围更大并叠加剧燃",
                "III 燃烧目标再受火法触发连锁爆燃",
            ],
        },
    ]
    for card in cards:
        x = card["x"]
        draw.rounded_rectangle((x, 554, x + 516, 916), radius=18, fill=rgba(PANEL, 250), outline=rgba(GOLD_DARK), width=3)
        draw.rectangle((x + 12, 566, x + 504, 574), fill=rgba(card["color"]))
        icon = load_weapon_icon(card["icon"], 150)
        image.alpha_composite(icon, (x + 34, 600))
        draw = ImageDraw.Draw(image)
        draw.text((x + 190, 598), card["class"], font=font(18, True), fill=card["color"])
        draw.text((x + 190, 628), card["name"], font=font(31, True), fill=PARCHMENT)
        draw.text((x + 190, 678), "右键：" + card["skill"], font=font(19), fill=GOLD_LIGHT)
        yy = 736
        for row in card["rows"]:
            draw.text((x + 34, yy), row, font=font(17), fill=TEXT)
            yy += 50

    draw.rounded_rectangle((74, 94, 1730, 952), radius=20, outline=(78, 60, 39, 120), width=1)
    draw.text((70, 946), "顺序自由  ·  账号共享  ·  转职保留  ·  无随机掉落", font=font(20, True), fill=GOLD)
    image.convert("RGB").save(FLOW, quality=96)


def add_custom_cover(doc: Document):
    cover = doc.add_table(rows=1, cols=1)
    cover.autofit = True
    cell = cover.cell(0, 0)
    base.set_cell_shading(cell, base.DEEP)
    base.set_cell_margins(cell, top=520, start=360, bottom=520, end=360)
    p = cell.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(10)
    r = p.add_run("职业武器获取与誓火锻魂方案")
    base.set_run_font(r, base.FONT_TITLE, 28, bold=True, color=RGBColor(238, 211, 160))
    p2 = cell.add_paragraph()
    p2.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p2.paragraph_format.space_after = Pt(5)
    r2 = p2.add_run("《勇者之旅：赤冠之龙》  ·  武器成长方案")
    base.set_run_font(r2, base.FONT_BODY, 12, color=RGBColor(220, 205, 176))
    p3 = cell.add_paragraph()
    p3.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r3 = p3.add_run("设 计 方 案")
    base.set_run_font(r3, base.FONT_TITLE, 16, bold=True, color=RGBColor(201, 155, 78))

    doc.add_paragraph()
    base.add_picture_page(doc, FLOW, "图 1  誓火锻魂与三职业武器阶段总览", width_cm=16.4)
    base.add_table(
        doc,
        ["项目", "内容"],
        [
            ["项目名称", "HeroJourney《赤冠之龙》"],
            ["文档性质", "武器获取、锻造阶段、转职兼容与存档方案"],
            ["目标流程", "任意守护者任务 → 锻魂等级 → 白鹿镇铁匠 → 当前职业武器"],
            ["设计原则", "每个 Boss 都对当前职业产生有效成长，不做固定职业武器掉落"],
            ["文档版本", "v1.1"],
        ],
        widths=[4.2, 12.1],
    )
    doc.add_page_break()


def configure_header(doc: Document):
    header_p = doc.sections[0].header.paragraphs[0]
    for run in header_p.runs:
        run.text = ""
    run = header_p.add_run("《勇者之旅：赤冠之龙》  ·  职业武器获取与誓火锻魂方案")
    base.set_run_font(run, base.FONT_BODY, 8, color=base.MUTED)


def build_document():
    make_flow_image()
    doc = Document()
    base.configure_document(doc)
    base.setup_header_footer(doc)
    configure_header(doc)
    doc.core_properties.title = "《勇者之旅：赤冠之龙》职业武器获取与誓火锻魂方案"
    doc.core_properties.subject = "武器获取、Boss 奖励、职业转职与锻造系统"
    doc.core_properties.author = "HeroJourney 项目组"
    doc.core_properties.keywords = "武器获取, 誓火锻魂, Boss 奖励, 职业武器, Godot"

    add_custom_cover(doc)

    # 1.
    base.add_heading_with_rule(doc, "01  问题与设计修正", 1)
    base.add_callout(
        doc,
        "原方案的问题",
        "莫尔掉弓、罗兰掉剑、斯卡掉法杖，会导致战士击败莫尔和斯卡时，两份奖励都与当前职业不匹配；游侠、法师同样会遇到这个问题。",
    )
    base.add_body_paragraph(
        doc,
        "武器奖励必须跟随玩家当前职业，而不是固定绑定到某个 Boss。三个守护者应当共同推动同一个账号成长方向，"
        "让玩家无论选择哪个职业、以什么顺序完成主线，每一场 Boss 战都获得可立即感知的有效提升。",
    )
    base.add_heading_with_rule(doc, "1.1  修正原则", 2)
    for text in [
        "Boss 不固定掉落某职业武器，避免非对应职业拿到不可用奖励。",
        "三个守护者共同提升账号共享的誓火锻魂等级。",
        "铁匠根据玩家当前职业，发放对应的高阶武器或升级。",
        "转职不会丢失已有武器，也不会丢失锻魂等级。",
        "每个职业只保留一把可成长的代表性武器，阶段 I～III 各有清晰变化。",
    ]:
        base.add_bullet(doc, text)

    # 2.
    base.add_heading_with_rule(doc, "02  誓火锻魂核心规则", 1)
    base.add_callout(
        doc,
        "一句话规则",
        "每完成一个守护者任务，也就是“击败守护者并点燃其誓火”，账号的誓火锻魂等级 +1；玩家回白鹿镇铁匠铺领取或升级当前职业武器。",
    )
    base.add_table(
        doc,
        ["锻魂等级", "完成条件", "当前职业获得", "战斗定位"],
        [
            ["0", "尚未完成守护者", "职业初始武器", "基础攻击，无高阶武器特技"],
            ["I", "任意一个守护者完成", "当前职业高阶武器 I", "解锁完整的右键武器技能"],
            ["II", "任意两个守护者完成", "当前职业高阶武器 II", "武器技能获得第二项机制变化"],
            ["III", "三个守护者全部完成", "当前职业高阶武器 III", "最终形态，增加自动触发或范围效果"],
        ],
        widths=[2.0, 4.8, 4.3, 5.2],
    )
    base.add_heading_with_rule(doc, "2.1  等级计算与奖励判定", 2)
    base.add_body_paragraph(doc, "建议直接使用现有守护者完成状态计算等级：")
    base.add_bullet(doc, "每个守护者必须同时满足 Boss 击败标记和对应誓火点燃标记，才算完成。")
    base.add_bullet(doc, "锻魂等级 = 已完成守护者数量，限制在 0～3。")
    base.add_bullet(doc, "击败 Boss 但尚未点燃誓火时，不提前提升锻魂等级，避免玩家中途离开导致状态错位。")
    base.add_bullet(doc, "锻魂等级是账号永久进度，不因转职、死亡、读档或属性重置而减少。")
    base.add_bullet(doc, "锻魂等级不需要再消耗额外 Boss 专属材料，避免“已经有资格但仍无法拿到奖励”的挫败感。")

    # 3.
    doc.add_page_break()
    base.add_heading_with_rule(doc, "03  获取流程", 1)
    base.add_heading_with_rule(doc, "3.1  玩家操作流程", 2)
    for text in [
        "玩家前往白桦林地、失誓修道院或赤烬海岸，击败任意守护者并点燃誓火。",
        "完成提示显示誓火锻魂等级提升，并提示白鹿镇铁匠可领取新武器。",
        "玩家回到白鹿镇，与铁匠对话打开锻造界面。",
        "界面自动高亮当前职业能够领取或升级的武器，其他职业武器排在其后。",
        "确认后领取高阶武器；如果当前职业武器已达到新阶段，则执行阶段升级。",
        "当前职业匹配时自动装备，否则存入武器库，并在角色界面显示职业适用信息。",
    ]:
        base.add_numbered(doc, text)
    base.add_heading_with_rule(doc, "3.2  各 Boss 的奖励作用", 2)
    base.add_table(
        doc,
        ["Boss", "固定掉落武器？", "共同奖励", "Boss 自身价值"],
        [
            ["灰袍守林人·莫尔", "否", "誓火锻魂 +1", "白桦林地故事、森林誓火、区域战斗体验"],
            ["失誓骑士·罗兰", "否", "誓火锻魂 +1", "修道院旧誓约谜题、誓约誓火、护送与钟声流程"],
            ["双首翼龙·斯卡", "否", "誓火锻魂 +1", "赤烬海岸、灯塔镜面、海潮誓火、最终航线前置"],
        ],
        widths=[4.0, 3.2, 3.4, 6.0],
    )
    base.add_body_paragraph(
        doc,
        "守护者的差异由战斗、环境、剧情与誓火名称承担，不再强行绑定职业武器。这样任何攻略顺序都能直接服务当前构筑。",
    )

    # 4.
    base.add_heading_with_rule(doc, "04  三职业武器阶段", 1)
    base.add_heading_with_rule(doc, "4.1  战士：誓钢长剑", 2)
    base.add_table(
        doc,
        ["阶段", "解锁条件", "核心效果", "设计目的"],
        [
            ["I", "任意一个守护者完成", "替换旧铁长剑；解锁右键“剑·锐意”，攻击附带破甲并获得临时护甲", "让战士获得可主动安排的反击窗口"],
            ["II", "任意两个守护者完成", "剑·锐意持续更久；成功防反后释放强化剑气", "把武器能力和反击架势联系起来"],
            ["III", "三个守护者全部完成", "剑·锐意结束时追加范围剑气；命中多个敌人会扩大下一次盾震稳定削减", "形成防反、聚怪、控制的最终连段"],
        ],
        widths=[1.6, 4.3, 7.0, 4.2],
    )
    base.add_heading_with_rule(doc, "4.2  游侠：风弦猎弓", 2)
    base.add_table(
        doc,
        ["阶段", "解锁条件", "核心效果", "设计目的"],
        [
            ["I", "任意一个守护者完成", "替换猎弓；解锁右键“弓·风矢”，高速贯穿并在命中后返还法力", "建立稳定远程循环"],
            ["II", "任意两个守护者完成", "风矢首次命中施加短暂破防，并降低战术翻滚冷却", "让输出技能和位移技能互相联动"],
            ["III", "三个守护者完成", "风矢命中首个目标后分裂侧风箭，攻击附近另一名敌人", "获得穿透后的二段收益，提升清群能力"],
        ],
        widths=[1.6, 4.3, 7.0, 4.2],
    )
    base.add_heading_with_rule(doc, "4.3  法师：烬语法杖", 2)
    base.add_table(
        doc,
        ["阶段", "解锁条件", "核心效果", "设计目的"],
        [
            ["I", "任意一个守护者完成", "替换见习法杖；火焰技能附加余烬爆炸与燃烧", "让火焰系技能形成独立特色"],
            ["II", "任意两个守护者完成", "余烬爆炸范围扩大；“陨星禁咒”留下的燃烧持续更久", "强化法师的蓄力爆发收益"],
            ["III", "三个守护者完成", "火焰命中燃烧目标时触发连锁爆燃，波及附近敌人", "形成霜环控场、火法引爆的终结组合"],
        ],
        widths=[1.6, 4.3, 7.0, 4.2],
    )
    base.add_callout(
        doc,
        "质量优先",
        "第一版只保留三把职业高阶武器，并让每把武器具备 I～III 阶段的机制升级。不要新增九把独立高阶武器，也不使用随机词条。",
    )

    # 5.
    doc.add_page_break()
    base.add_heading_with_rule(doc, "05  转职、领取与保留规则", 1)
    base.add_heading_with_rule(doc, "5.1  账号共享与武器独立记录", 2)
    base.add_body_paragraph(
        doc,
        "誓火锻魂等级属于账号，已经领取过的职业武器属于武器库。玩家可以在神谕山谷无限次重新选择职业，"
        "不需要因为切换职业而重复完成守护者，也不需要重复消耗同一阶段奖励。",
    )
    base.add_table(
        doc,
        ["状态", "处理方式"],
        [
            ["当前职业与自己拥有武器匹配", "角色界面自动装备该职业高阶武器或初始武器"],
            ["当前职业没有对应高阶武器", "使用该职业初始武器；转职后回白鹿镇铁匠处领取当前锻魂等级武器"],
            ["锻魂等级高于某把旧武器的阶段", "铁匠界面显示“可升级”，升到不超过当前锻魂等级"],
            ["锻魂等级低于已有武器阶段", "不会降级；只会保留或继续提升已有武器"],
            ["已经领取对应阶段", "按钮显示“已拥有 / 已升级”，不会重复发放"],
            ["旧存档中已有高阶武器", "迁移时将对应武器阶段至少设为 I，并根据已完成守护者数量修正锻魂等级"],
        ],
        widths=[6.3, 10.1],
    )
    base.add_heading_with_rule(doc, "5.2  示例", 2)
    base.add_table(
        doc,
        ["步骤", "玩家行为", "状态变化"],
        [
            ["1", "战士击败莫尔并点燃林地誓火", "锻魂等级 0 → I；可领取誓钢长剑 I"],
            ["2", "到白鹿镇铁匠领取", "战士自动装备誓钢长剑 I，解锁剑·锐意"],
            ["3", "在神谕山谷转为游侠", "保留誓钢长剑 I；游侠暂时使用猎弓"],
            ["4", "找白鹿镇铁匠", "可领取风弦猎弓 I，无需再次击败莫尔"],
            ["5", "完成任意第二个守护者", "锻魂等级 I → II；所有已拥有职业武器可升至 II"],
            ["6", "完成最后一个守护者", "锻魂等级 II → III；三职业武器达到最终形态"],
        ],
        widths=[1.8, 7.0, 7.6],
    )

    # 6.
    base.add_heading_with_rule(doc, "06  UI 与反馈设计", 1)
    base.add_heading_with_rule(doc, "6.1  Boss 完成提示", 2)
    base.add_callout(
        doc,
        "推荐提示文案",
        "誓火已点燃。誓火锻魂提升至 II。\n返回白鹿镇铁匠铺，为当前职业领取或升级武器。",
    )
    base.add_bullet(doc, "提示只显示当前锻魂等级和下一步地点，不在 Boss 战结束瞬间弹出三把武器的复杂选择。")
    base.add_bullet(doc, "如果当前职业武器已经是最高阶段，则显示“已达到当前锻魂上限”。")
    base.add_bullet(doc, "所有 Boss 使用同一套锻魂提示，避免玩家误以为漏掉了某个职业专属掉落。")
    base.add_heading_with_rule(doc, "6.2  白鹿镇铁匠界面", 2)
    base.add_table(
        doc,
        ["界面区域", "显示内容", "交互"],
        [
            ["顶部状态", "“誓火锻魂 II · 当前职业：游侠”", "不可编辑"],
            ["推荐武器", "当前职业卡片置顶，并显示“可领取 / 可升级”", "主按钮直接领取或升级"],
            ["全部武器", "三职业武器卡片；适用职业、当前阶段、右键技能", "切换职业后才可领取对应职业阶段"],
            ["下一阶段", "只显示到当前锻魂等级以内的效果；更高等级显示“完成更多守护者解锁”", "不提前泄露完整效果"],
            ["领取结果", "武器、阶段、技能及自动装备状态", "展示后回到锻造界面"],
        ],
        widths=[3.2, 8.2, 5.0],
    )
    base.add_heading_with_rule(doc, "6.3  角色、HUD 与小地图", 2)
    for text in [
        "角色界面显示：当前职业武器、阶段罗马数字、右键技能与下一阶段效果。",
        "HUD 武器技能条显示武器阶段，例如“弓·风矢 II”。",
        "誓火锻魂升级后，铁匠图标在小地图短暂闪烁；有可领取或可升级武器时，铁匠标记持续亮起。",
        "三座誓火石碑在小地图上保持已完成状态，悬停完整地图可看到对应锻魂贡献。",
    ]:
        base.add_bullet(doc, text)

    # 7.
    doc.add_page_break()
    base.add_heading_with_rule(doc, "07  数据与存档结构", 1)
    base.add_heading_with_rule(doc, "7.1  建议状态", 2)
    base.add_table(
        doc,
        ["字段", "类型", "含义"],
        [
            ["oath_forge_rank", "0～3", "账号当前誓火锻魂等级；可由已完成守护者数量推导"],
            ["forged_weapon_tiers", "Dictionary", "三把职业武器当前已经领取/升级到的阶段"],
            ["weapon_reward_claimed", "Array[String]", "防止重复领取同一阶段奖励"],
            ["equipped_weapon_item", "String", "已有字段；保存当前装备的高阶武器"],
        ],
        widths=[4.2, 3.3, 8.9],
    )
    base.add_heading_with_rule(doc, "7.2  示例", 2)
    base.add_callout(
        doc,
        "存档片段",
        "oath_forge_rank = 2\nforged_weapon_tiers = {\n  \"oathforged_sword\": 2,\n  \"windstring_bow\": 1,\n  \"ember_arch_staff\": 0\n}\nweapon_reward_claimed = [\"oathforged_sword:1\", \"oathforged_sword:2\", \"windstring_bow:1\"]",
    )
    base.add_body_paragraph(
        doc,
        "即使 forged_weapon_tiers 中某把武器仍为 0，只要账号锻魂等级达到 II，切换为该职业后仍可在铁匠处领取 II；"
        "领取阶段以后不能再降级或回退到低阶段。",
    )
    base.add_heading_with_rule(doc, "7.3  旧存档迁移", 2)
    for text in [
        "根据三个守护者的 boss_flag 与 oath_flag 推算誓火锻魂等级。",
        "若旧档中出现 oathforged_sword、windstring_bow 或 ember_arch_staff，将对应阶段至少设为 I。",
        "已装备的高阶武器保留，不因迁移覆盖为初始武器。",
        "旧档不存在的 WeaponForge 状态使用默认值，不删除物品、职业或任务进度。",
    ]:
        base.add_bullet(doc, text)

    # 8.
    base.add_heading_with_rule(doc, "08  实现建议与边界", 1)
    base.add_heading_with_rule(doc, "8.1  数据流", 2)
    base.add_table(
        doc,
        ["模块", "职责"],
        [
            ["QuestSystem", "守护者任务完成时发出状态更新；提供已完成的守护者数量"],
            ["WeaponForgeState", "保存锻魂等级、已领取阶段与职业武器阶段；计算当前可升级阶段"],
            ["WhiteDeer黑匠/锻造 UI", "读取当前职业和锻魂等级，显示可领取 / 可升级武器"],
            ["Player", "根据当前职业与已装备武器切换基础攻击、动画和武器技能"],
            ["SkillRuntime", "根据武器阶段修改右键技能效果，不新增第三套技能树"],
            ["SaveGame", "序列化锻魂等级、武器阶段和防重复领取记录"],
        ],
        widths=[4.0, 12.4],
    )
    base.add_heading_with_rule(doc, "8.2  首版范围", 2)
    for text in [
        "只实现三把职业高阶武器，每把 I、II、III 三个阶段。",
        "每个阶段都有明确机制变化，不做仅 +1 攻击的升级。",
        "三个守护者完成状态直接驱动锻魂等级，不添加额外 Boss 核心材料。",
        "白鹿镇铁匠界面支持领取、升级、自动装备和提示。",
        "转职、读档、死亡后武器阶段与锻魂等级保持不变。",
    ]:
        base.add_bullet(doc, text)
    base.add_heading_with_rule(doc, "8.3  暂不实现", 2)
    base.add_table(
        doc,
        ["排除项", "原因"],
        [
            ["随机武器词条", "会引入重复刷取，无法保证每个 Boss 都是有效成长"],
            ["武器耐久", "当前关卡节奏不适合加入频繁维修"],
            ["九个独立武器模型", "内容成本高，容易得到大量低差异武器"],
            ["多套同阶替代武器", "第一版先让三个职业各有一把清晰代表武器"],
            ["武器交易 / 出售", "高阶武器属于不可错过的职业核心进度"],
        ],
        widths=[5.5, 10.9],
    )

    # 9.
    doc.add_page_break()
    base.add_heading_with_rule(doc, "09  验收标准", 1)
    base.add_heading_with_rule(doc, "9.1  功能验收", 2)
    for text in [
        "任意顺序完成三个守护者，锻魂等级始终依次提升到 I、II、III。",
        "任意职业完成第一个守护者后，都能在白鹿镇铁匠处获得当前职业阶段 I 武器。",
        "任意职业完成第二个守护者后，已拥有的当前职业武器可升级到阶段 II。",
        "任意职业完成第三个守护者后，可升级到阶段 III。",
        "Boss 击败但誓火尚未点燃时，锻魂等级不会提前提升。",
        "连续转职时，三个职业的武器和阶段互相独立，不会覆盖、丢失或重复发放。",
        "铁匠界面在当前职业卡片上明确显示可领取 / 可升级状态，其他职业武器仍可查看。",
        "重复打开铁匠界面、重复读档不会重复领取同一阶段奖励。",
        "旧存档迁移后不会丢失武器、职业、任务或已有守护者进度。",
    ]:
        base.add_bullet(doc, text)
    base.add_heading_with_rule(doc, "9.2  体验验收", 2)
    for text in [
        "玩家使用单职业连续打完三个守护者时，每个 Boss 战后都能获得一次可直接装备的武器阶段提升。",
        "转职后第一次找铁匠时，能够领取与账号锻魂等级相符的新职业武器，不需要重新打 Boss 或刷材料。",
        "玩家在 10 秒内能理解自己当前武器阶段、下一步升级来源和右键技能效果。",
        "三把武器的阶段效果能说出大致玩法差别：反击、贯穿、火焰连锁。",
        "Boss 奖励提示不要求玩家立刻作出复杂三选一，不打断胜利节奏。",
    ]:
        base.add_bullet(doc, text)
    base.add_callout(
        doc,
        "最终结论",
        "删除“Boss 绑定固定职业武器”的旧设计。改为：任意守护者都提供账号共享的誓火锻魂等级，白鹿镇铁匠根据当前职业发放或升级对应武器。",
        accent=base.GOLD,
    )

    doc.save(OUTPUT)
    print(FLOW)
    print(OUTPUT)


if __name__ == "__main__":
    build_document()
