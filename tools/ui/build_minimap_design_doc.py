from __future__ import annotations

from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_ALIGN_VERTICAL, WD_CELL_VERTICAL_ALIGNMENT, WD_ROW_HEIGHT_RULE
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK, WD_LINE_SPACING
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor


ROOT = Path(r"C:\Users\26601\Desktop\11.finish")
OUTPUT = ROOT / "docs" / "小地图系统设计方案.docx"
MOCKUP = ROOT / "docs" / "minimap_design" / "小地图_游戏内效果.png"
SHEET = ROOT / "docs" / "minimap_design" / "小地图_组件与规则.png"
OVERVIEW = ROOT / "docs" / "minimap_design" / "地区总览_当前地区高亮.png"

DEEP = "2B2118"
DARK = "3B2C20"
GOLD = "C99B4E"
GOLD_DARK = "8B6A3D"
PARCHMENT = "F3E9D4"
CREAM = "FAF7EF"
INK = RGBColor(53, 44, 34)
MUTED = RGBColor(112, 101, 84)
GOLD_RGB = RGBColor(132, 91, 35)
DEEP_RGB = RGBColor(43, 33, 24)

FONT_BODY = "Microsoft YaHei"
FONT_TITLE = "KaiTi"


def set_run_font(run, name: str, size: float, *, bold=False, color=None):
    run.font.name = name
    run._element.rPr.rFonts.set(qn("w:eastAsia"), name)
    run.font.size = Pt(size)
    run.bold = bold
    if color is not None:
        run.font.color.rgb = color
    return run


def set_cell_shading(cell, fill: str):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tc_pr.append(shd)
    shd.set(qn("w:fill"), fill)


def set_cell_border(cell, **kwargs):
    tc = cell._tc
    tc_pr = tc.get_or_add_tcPr()
    borders = tc_pr.first_child_found_in("w:tcBorders")
    if borders is None:
        borders = OxmlElement("w:tcBorders")
        tc_pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        if edge not in kwargs:
            continue
        edge_data = kwargs.get(edge)
        tag = "w:{}".format(edge)
        element = borders.find(qn(tag))
        if element is None:
            element = OxmlElement(tag)
            borders.append(element)
        for key in ["sz", "val", "color", "space", "shadow"]:
            if key in edge_data:
                element.set(qn("w:{}".format(key)), str(edge_data[key]))


def set_cell_margins(cell, top=90, start=110, bottom=90, end=110):
    tc = cell._tc
    tc_pr = tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for m, v in [("top", top), ("start", start), ("bottom", bottom), ("end", end)]:
        node = tc_mar.find(qn("w:" + m))
        if node is None:
            node = OxmlElement("w:" + m)
            tc_mar.append(node)
        node.set(qn("w:w"), str(v))
        node.set(qn("w:type"), "dxa")


def set_repeat_table_header(row):
    tr_pr = row._tr.get_or_add_trPr()
    tbl_header = OxmlElement("w:tblHeader")
    tbl_header.set(qn("w:val"), "true")
    tr_pr.append(tbl_header)


def set_table_borders(table, color=GOLD_DARK, size="8"):
    for row in table.rows:
        for cell in row.cells:
            set_cell_border(
                cell,
                top={"val": "single", "sz": size, "color": color},
                bottom={"val": "single", "sz": size, "color": color},
                left={"val": "single", "sz": size, "color": color},
                right={"val": "single", "sz": size, "color": color},
            )


def add_bottom_border(paragraph, color=GOLD, size="12"):
    p_pr = paragraph._p.get_or_add_pPr()
    p_bdr = p_pr.find(qn("w:pBdr"))
    if p_bdr is None:
        p_bdr = OxmlElement("w:pBdr")
        p_pr.append(p_bdr)
    bottom = OxmlElement("w:bottom")
    bottom.set(qn("w:val"), "single")
    bottom.set(qn("w:sz"), size)
    bottom.set(qn("w:space"), "6")
    bottom.set(qn("w:color"), color)
    p_bdr.append(bottom)


def add_page_number(paragraph):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    run = paragraph.add_run("第 ")
    set_run_font(run, FONT_BODY, 8, color=MUTED)
    fld_char1 = OxmlElement("w:fldChar")
    fld_char1.set(qn("w:fldCharType"), "begin")
    instr_text = OxmlElement("w:instrText")
    instr_text.set(qn("xml:space"), "preserve")
    instr_text.text = "PAGE"
    fld_char2 = OxmlElement("w:fldChar")
    fld_char2.set(qn("w:fldCharType"), "end")
    run._r.append(fld_char1)
    run._r.append(instr_text)
    run._r.append(fld_char2)
    run2 = paragraph.add_run(" 页")
    set_run_font(run2, FONT_BODY, 8, color=MUTED)


def configure_document(doc: Document):
    section = doc.sections[0]
    section.page_width = Cm(21.0)
    section.page_height = Cm(29.7)
    section.top_margin = Cm(1.8)
    section.bottom_margin = Cm(1.7)
    section.left_margin = Cm(1.9)
    section.right_margin = Cm(1.9)
    section.header_distance = Cm(0.8)
    section.footer_distance = Cm(0.7)

    styles = doc.styles
    normal = styles["Normal"]
    normal.font.name = FONT_BODY
    normal._element.rPr.rFonts.set(qn("w:eastAsia"), FONT_BODY)
    normal.font.size = Pt(10)
    normal.font.color.rgb = INK
    normal.paragraph_format.line_spacing = 1.35
    normal.paragraph_format.space_after = Pt(5)

    for style_name, size, color in [
        ("Title", 28, DEEP_RGB),
        ("Heading 1", 18, DEEP_RGB),
        ("Heading 2", 13, GOLD_RGB),
        ("Heading 3", 11, DEEP_RGB),
    ]:
        style = styles[style_name]
        style.font.name = FONT_TITLE if style_name in ["Title", "Heading 1"] else FONT_BODY
        style._element.rPr.rFonts.set(qn("w:eastAsia"), style.font.name)
        style.font.size = Pt(size)
        style.font.bold = True
        style.font.color.rgb = color
        style.paragraph_format.space_before = Pt(8 if style_name != "Heading 1" else 4)
        style.paragraph_format.space_after = Pt(5)


def setup_header_footer(doc: Document, document_title: str = "小地图系统设计方案"):
    section = doc.sections[0]
    header = section.header
    p = header.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    run = p.add_run("《勇者之旅：赤冠之龙》  ·  " + document_title)
    set_run_font(run, FONT_BODY, 8, color=MUTED)
    add_bottom_border(p, GOLD_DARK, "6")

    footer = section.footer
    add_page_number(footer.paragraphs[0])


def add_body_paragraph(doc: Document, text: str, *, bold_prefix: str = "", keep=False):
    p = doc.add_paragraph()
    p.paragraph_format.line_spacing = 1.35
    p.paragraph_format.space_after = Pt(5)
    p.paragraph_format.keep_with_next = keep
    if bold_prefix and text.startswith(bold_prefix):
        first = p.add_run(bold_prefix)
        set_run_font(first, FONT_BODY, 10, bold=True, color=DEEP_RGB)
        rest = p.add_run(text[len(bold_prefix):])
        set_run_font(rest, FONT_BODY, 10, color=INK)
    else:
        run = p.add_run(text)
        set_run_font(run, FONT_BODY, 10, color=INK)
    return p


def add_bullet(doc: Document, text: str, level=0):
    p = doc.add_paragraph(style="List Bullet" if level == 0 else "List Bullet 2")
    p.paragraph_format.space_after = Pt(2)
    run = p.add_run(text)
    set_run_font(run, FONT_BODY, 9.5, color=INK)
    return p


def add_numbered(doc: Document, text: str):
    p = doc.add_paragraph(style="List Number")
    p.paragraph_format.space_after = Pt(2)
    run = p.add_run(text)
    set_run_font(run, FONT_BODY, 9.5, color=INK)
    return p


def add_heading_with_rule(doc: Document, text: str, level=1):
    h = doc.add_heading(text, level=level)
    for run in h.runs:
        set_run_font(
            run,
            FONT_TITLE if level == 1 else FONT_BODY,
            18 if level == 1 else 13 if level == 2 else 11,
            bold=True,
            color=DEEP_RGB if level != 2 else GOLD_RGB,
        )
    if level == 1:
        add_bottom_border(h, GOLD, "12")
    return h


def add_callout(doc: Document, title: str, text: str, accent=GOLD):
    table = doc.add_table(rows=1, cols=1)
    table.autofit = True
    cell = table.cell(0, 0)
    set_cell_shading(cell, "F4EBD8")
    set_cell_border(
        cell,
        left={"val": "single", "sz": "28", "color": accent},
        top={"val": "nil"},
        right={"val": "nil"},
        bottom={"val": "nil"},
    )
    set_cell_margins(cell, top=140, start=180, bottom=140, end=180)
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(3)
    r = p.add_run(title)
    set_run_font(r, FONT_BODY, 9.5, bold=True, color=DEEP_RGB)
    p2 = cell.add_paragraph()
    p2.paragraph_format.space_after = Pt(0)
    r2 = p2.add_run(text)
    set_run_font(r2, FONT_BODY, 9.5, color=INK)
    doc.add_paragraph().paragraph_format.space_after = Pt(0)


def add_caption(doc: Document, text: str):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(3)
    p.paragraph_format.space_after = Pt(7)
    run = p.add_run(text)
    set_run_font(run, FONT_BODY, 8.5, color=MUTED)


def add_picture_page(doc: Document, image_path: Path, caption: str, width_cm=16.5):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(8)
    p.paragraph_format.space_after = Pt(0)
    run = p.add_run()
    run.add_picture(str(image_path), width=Cm(width_cm))
    add_caption(doc, caption)


def add_table(doc: Document, headers: list[str], rows: list[list[str]], widths=None):
    table = doc.add_table(rows=1, cols=len(headers))
    table.style = "Table Grid"
    table.autofit = True
    header = table.rows[0]
    set_repeat_table_header(header)
    for i, text in enumerate(headers):
        cell = header.cells[i]
        set_cell_shading(cell, DEEP)
        set_cell_margins(cell)
        p = cell.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        run = p.add_run(text)
        set_run_font(run, FONT_BODY, 9, bold=True, color=RGBColor(247, 231, 196))
    for row_index, row_data in enumerate(rows):
        row = table.add_row()
        for i, text in enumerate(row_data):
            cell = row.cells[i]
            set_cell_shading(cell, "FFFDF8" if row_index % 2 == 0 else "F5EFE2")
            set_cell_margins(cell)
            p = cell.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            run = p.add_run(str(text))
            set_run_font(run, FONT_BODY, 8.8, color=INK)
    set_table_borders(table, GOLD_DARK, "7")
    if widths:
        for row in table.rows:
            for i, width in enumerate(widths):
                row.cells[i].width = Cm(width)
    doc.add_paragraph().paragraph_format.space_after = Pt(0)
    return table


def add_cover(doc: Document):
    # Dark cover strip built from a shaded table cell.
    cover = doc.add_table(rows=1, cols=1)
    cover.autofit = True
    cell = cover.cell(0, 0)
    set_cell_shading(cell, DEEP)
    set_cell_margins(cell, top=520, start=360, bottom=520, end=360)
    p = cell.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(10)
    r = p.add_run("小地图系统设计方案")
    set_run_font(r, FONT_TITLE, 30, bold=True, color=RGBColor(238, 211, 160))
    p2 = cell.add_paragraph()
    p2.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p2.paragraph_format.space_after = Pt(5)
    r2 = p2.add_run("《勇者之旅：赤冠之龙》  ·  HUD 导航与探索")
    set_run_font(r2, FONT_BODY, 12, color=RGBColor(220, 205, 176))
    p3 = cell.add_paragraph()
    p3.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r3 = p3.add_run("设 计 提 案")
    set_run_font(r3, FONT_TITLE, 16, bold=True, color=RGBColor(201, 155, 78))

    doc.add_paragraph()
    add_picture_page(doc, MOCKUP, "图 1  游戏内固定方位局部小地图概念效果")

    meta = add_table(
        doc,
        ["项目", "内容"],
        [
            ["项目名称", "HeroJourney《赤冠之龙》"],
            ["文档性质", "小地图系统 UI / 交互 / 技术设计方案"],
            ["目标平台", "Godot 4.7.2，1920×1080，480×270 像素基准"],
            ["设计定位", "右侧常驻局部图 + M 键地区总览 / 地区细节两级地图"],
            ["文档版本", "v1.1"],
        ],
        widths=[4.2, 12.1],
    )
    doc.add_page_break()


def build_document():
    doc = Document()
    configure_document(doc)
    setup_header_footer(doc)
    doc.core_properties.title = "《勇者之旅：赤冠之龙》小地图系统设计方案"
    doc.core_properties.subject = "小地图 UI、两级地图、当前地区高亮、交互与实现方案"
    doc.core_properties.author = "HeroJourney 项目组"
    doc.core_properties.keywords = "Godot, HUD, 小地图, 地区总览, 蓝色高亮, 任务引导, UI 设计"

    add_cover(doc)

    # Overview and contents.
    add_heading_with_rule(doc, "01  设计概述", 1)
    add_callout(
        doc,
        "一句话定义",
        "右上角固定北朝上的局部小地图负责即时导航；按 M 打开两级地图，先看全岛地区与道路、"
        "当前地区以蓝色高亮，再点击地区查看该地区细节。",
    )
    add_heading_with_rule(doc, "1.1  设计目标", 2)
    for text in [
        "提高复杂地图与多方向道路中的方向感，减少迷路和无效跑图。",
        "用“世界地区总览 → 单地区细节图”的两级结构展示全岛，不把所有地区细节挤进同一张画面。",
        "在世界总览中用蓝色高亮当前所在地区，使玩家一眼确认自己的区域位置。",
        "持续显示当前主线目标，但不直接泄露隐藏机关、宝箱或探索路线。",
        "突出出口、存档点、Boss 区域等导航信息，隐藏普通敌人和装饰物。",
        "保持 HUD 简洁，不遮挡战斗画面，不抢占顶部目标栏与底部技能栏的视觉空间。",
        "采用固定朝北与局部显示方式，让玩家可以形成稳定、可记忆的方位判断。",
    ]:
        add_bullet(doc, text)

    add_heading_with_rule(doc, "1.2  文档目录", 2)
    for line in [
        "01  设计概述",
        "02  视觉效果与游戏内布局",
        "03  基础规格与显示层级",
        "04  图标语义与优先级",
        "05  玩家、目标与区域状态",
        "06  两级地图、交互规则与区域显示重点",
        "07  视觉规范",
        "08  技术结构与数据流",
        "09  首版范围、排除项与验收标准",
    ]:
        add_bullet(doc, line)

    # Visuals.
    doc.add_page_break()
    add_heading_with_rule(doc, "02  视觉效果与游戏内布局", 1)
    add_body_paragraph(
        doc,
        "小地图固定在屏幕右上角，与左上角生命/资源栏、顶部主线目标和底部技能栏形成四个互不重叠的视觉区域。"
        "在 1920×1080 分辨率下，概念面板为 360×252 像素；以项目 480×270 的基准分辨率换算，约为 90×63 逻辑像素，"
        "可保持像素边缘清晰。",
    )
    add_picture_page(doc, SHEET, "图 2  小地图组件、图例与交互规则")
    add_callout(
        doc,
        "版式原则",
        "地图只显示地形轮廓、道路、出口、关键目标和当前角色；常见敌人、草丛、花朵、碎石等装饰不进入小地图。",
    )

    # Basic specs.
    doc.add_page_break()
    add_heading_with_rule(doc, "03  基础规格与显示层级", 1)
    add_heading_with_rule(doc, "3.1  基础规格", 2)
    add_table(
        doc,
        ["项目", "规格", "说明"],
        [
            ["位置", "屏幕右上角", "避开左侧生命资源栏和底部技能栏"],
            ["概念尺寸", "360×252 像素", "16:9 屏幕下约占宽度 18%"],
            ["逻辑尺寸", "约 90×63（4× 放大）", "对齐 480×270 基准分辨率"],
            ["朝向", "固定北朝上", "不随鼠标或角色旋转，降低方向判断成本"],
            ["HUD 显示范围", "玩家周围局部区域", "HUD 不直接把整张地图缩小后全部展示"],
            ["M 键地图", "世界地区总览 + 单地区细节图", "两级切换；总览只显示地区节点与道路，不铺开所有细节"],
            ["刷新频率", "移动时实时，迷雾按 5～10Hz 更新", "无需每帧重建整个底图"],
            ["地图主题", "深褐底、暗金边框", "与现有主菜单、暂停菜单、HUD 保持一致"],
        ],
        widths=[3.2, 5.0, 8.1],
    )

    add_heading_with_rule(doc, "3.2  显示层级", 2)
    add_table(
        doc,
        ["层级", "内容", "显示方式"],
        [
            ["底层：地形", "可走地面、道路、桥、水域、悬崖、建筑轮廓、Boss 场地", "只保留导航需要的形状，不显示装饰"],
            ["中层：探索", "已探索区域、未探索迷雾、玩家附近揭示范围", "迷雾用半透明黑褐遮罩，随探索逐渐揭开"],
            ["顶层：标记", "玩家朝向、主线目标、出口、存档点、Boss、重要未知地点", "高对比小图标，按优先级控制数量"],
        ],
        widths=[3.2, 7.0, 6.1],
    )
    add_body_paragraph(
        doc,
        "小地图的底层地形可在进入区域时由预生成贴图加载。运行时只移动裁剪窗口、更新角色箭头与标记，"
        "不应每帧遍历整张 TileMap 重新绘制。",
    )
    add_body_paragraph(
        doc,
        "按 M 后不继续放大局部小地图，而是进入两级完整地图：第一层为世界地区总览，第二层为玩家点击的单个地区细节图。",
    )

    # Icons.
    doc.add_page_break()
    add_heading_with_rule(doc, "04  图标语义与优先级", 1)
    add_table(
        doc,
        ["图标", "含义", "颜色 / 形状", "显示规则"],
        [
            ["玩家", "当前位置与面朝方向", "青色箭头", "常驻；箭头随鼠标对应的角色朝向旋转"],
            ["当前地区", "世界总览中玩家所在地区", "蓝色高亮 #4D94CC / #77B8E8", "固定出现在地区总览；切换区域时更新，不替代青色玩家箭头"],
            ["主线目标", "当前主线任务位置", "金色菱形", "常驻；超出范围时贴边并用箭头指示方向"],
            ["区域出口", "道路、城门、内部场景出入口", "绿色门形", "靠近或始终显示；展开地图显示目的地名称"],
            ["存档 / 休整", "篝火、旅店、安全平台", "橙色火焰", "进入安全区后记录复活点"],
            ["Boss / 危险区", "守护者、竞技场、精英封锁区域", "红色骷髅或叹号", "进入战斗后显示场地边界；平时只显示最近的危险方向"],
            ["未知地点", "尚未探索的重要位置", "灰色问号", "玩家靠近后出现；不提前泄露隐藏宝箱"],
            ["可选任务", "支线、悬赏、可接任务", "灰色感叹号", "主动追踪后变亮；最多同时显示两个"],
        ],
        widths=[2.7, 5.2, 4.2, 4.2],
    )
    add_callout(
        doc,
        "不显示的内容",
        "普通敌人、玩家伤害数字、可采集植物、无关装饰、隐藏解谜答案和精确坐标都不显示，避免小地图变成战斗雷达。",
    )

    add_heading_with_rule(doc, "4.1  图标优先级", 2)
    add_numbered(doc, "玩家位置与朝向：始终位于最上层，不被任务或地标遮挡。")
    add_numbered(doc, "当前地区：世界总览中蓝色高亮，作为区域级定位信息，不与玩家箭头混用。")
    add_numbered(doc, "当前主线目标：Gold 菱形，必要时带边缘方向箭头。")
    add_numbered(doc, "Boss / 封锁战场：战斗时提升为最高地图层。")
    add_numbered(doc, "区域出口与存档点：安全区和出入口保持清晰。")
    add_numbered(doc, "可选支线与悬赏：最多两个，避免右上角堆叠。")
    add_numbered(doc, "未知地点：只显示问号，不显示名称。")

    # Behavior and states.
    doc.add_page_break()
    add_heading_with_rule(doc, "05  玩家、目标与区域状态", 1)
    add_heading_with_rule(doc, "5.1  玩家与主线目标", 2)
    for text in [
        "玩家箭头应位于小地图当前位置，使用青色主体和深色描边，保证在浅草地与深色洞穴上均可辨认。",
        "玩家朝向跟随角色当前面朝方向，不单独跟随移动向量；角色停下时仍保留上一次朝向。",
        "主线目标在小地图显示范围内时显示实际位置；超出范围时固定在小地图边缘并画出方向箭头。",
        "目标距离过远时降低亮度，接近后恢复饱和；不显示米数或坐标。",
        "可选目标只在玩家主动追踪后显示，默认不使用高亮色，避免与主线目标竞争。",
    ]:
        add_bullet(doc, text)

    add_heading_with_rule(doc, "5.2  不同区域状态", 2)
    add_table(
        doc,
        ["状态", "地图内容", "视觉反馈"],
        [
            ["普通探索", "玩家、出口、主线目标、最近存档点", "深褐边框，底图正常亮度"],
            ["安全区域", "城镇设施、提供补给 / 转职 / 任务的 NPC", "标题旁绿色小点；敌人图标隐藏"],
            ["Boss 战斗", "Boss、玩家、场地边界、可用出口", "边框短暂变红；支线图标临时隐藏"],
            ["Boss 二阶段", "保留 Boss 与战斗场地", "仅阶段切换时脉冲一次，不持续闪烁"],
            ["跨区切换", "更新当前地区节点与局部底图", "总览中的蓝色高亮平滑移动，不闪烁、不残留旧区域"],
            ["未探索", "只显示已确认的地形和未知问号", "半透明黑褐迷雾；玩家靠近后渐隐"],
            ["死亡 / 复活", "最近安全点与死亡位置不显示精确路径", "复活后恢复上一个小地图位置"],
        ],
        widths=[3.2, 7.0, 6.1],
    )

    add_heading_with_rule(doc, "5.3  迷雾与探索记录", 2)
    for text in [
        "迷雾以区域网格记录，建议每格 64×64 世界像素或 4×4 TileMap 格。",
        "玩家进入网格后标记为已探索；已探索区域不必保存每个像素。",
        "迷雾不会阻止玩家真实移动，也不会隐藏真实敌人生成；它只影响小地图显示。",
        "传送到新区域后重新建立局部地图状态；区域返回时从存档恢复探索格。",
    ]:
        add_bullet(doc, text)

    # Interaction and per-region.
    doc.add_page_break()
    add_heading_with_rule(doc, "06  两级地图、交互规则与区域显示重点", 1)
    add_heading_with_rule(doc, "6.1  完整地图两级结构", 2)
    add_picture_page(doc, OVERVIEW, "图 3  世界地区总览：全部地区节点、道路连接与蓝色当前地区高亮")
    add_body_paragraph(
        doc,
        "完整地图采用两级结构。第一级世界地区总览用于确认地区位置、道路连接和推进方向；"
        "第二级单地区细节图用于查看该地区内部的道路、建筑、出口、存档点、Boss、职业石碑与任务标记。"
        "这样既能让玩家随时看清全岛关系，也能避免在一张画面中同时铺开所有地区细节。",
    )
    add_table(
        doc,
        ["层级 / 对象", "显示内容", "规则与交互"],
        [
            [
                "第一级：世界地区总览",
                "灰杉村、神谕山谷、白鹿镇、白桦林地、失誓修道院、赤烬海岸、烬冠岛，以及 101～140 道路和海路连接",
                "按 M 后默认进入；只显示地区节点、道路、状态与关键目标，不展开建筑、NPC、Boss 场地等地区内部细节。",
            ],
            [
                "当前地区（蓝色高亮）",
                "当前所在地区节点的填充与描边变为蓝色，并附“当前地区”标识",
                "使用 #4D94CC 主体与 #77B8E8 描边 / 内发光；世界总览中始终唯一，跨区域后立即更新。",
            ],
            [
                "第二级：单地区细节图",
                "被点击地区的地形、道路、建筑、出口、存档点、Boss / 职业石碑、任务标记与迷雾",
                "一次只展开一个地区；提供“返回地区总览”按钮，关闭后 HUD 小地图仍保持局部跟随。",
            ],
            [
                "锁定 / 未知地区",
                "保留地区名称或问号，并以暗色节点与锁形图标表现",
                "不可进入细节图；若已获得情报，悬停时可显示解锁条件，但不泄露隐藏地点。",
            ],
        ],
        widths=[3.6, 7.3, 5.4],
    )
    add_callout(
        doc,
        "蓝色高亮规则",
        "蓝色只表示“当前所在地区”，不用于玩家朝向或普通已发现地区。玩家箭头继续使用青色 #70DCEB，"
        "主线目标继续使用金色菱形，三种信息保持明确区分。",
        accent="4D94CC",
    )

    add_heading_with_rule(doc, "6.2  交互规则", 2)
    add_table(
        doc,
        ["输入", "行为", "限制"],
        [
            ["M 键", "打开世界地区总览；完整地图已打开时关闭完整地图", "打开时暂停游戏；Boss 战和对话中也可查看，但不替玩家操作"],
            ["点击 HUD 小地图", "打开世界地区总览", "HUD 小地图继续固定北朝上的局部跟随模式，不再切换固定 / 跟随状态"],
            ["点击地区节点", "进入该地区的单地区细节图", "一次只打开一个地区；锁定 / 未知地区不可进入"],
            ["返回地区总览", "从细节图回到世界地区总览", "保留上次焦点与探索记录，不重置地图状态"],
            ["鼠标悬停图标", "显示地区名、状态或图标类别", "地区总览与细节图启用；局部 HUD 不弹出长文字"],
            ["Esc", "细节图中返回地区总览；总览中关闭完整地图", "恢复打开前的暂停状态，不误开暂停菜单"],
        ],
        widths=[3.5, 7.3, 5.5],
    )
    add_heading_with_rule(doc, "6.3  各区域显示重点", 2)
    add_table(
        doc,
        ["区域", "必须标出", "特殊规则"],
        [
            ["灰杉村", "家、加雷斯、铁匠铺、训练场、北门、东门", "袭击事件用红色方格；北门连接 101，东门连接 110"],
            ["神谕山谷", "三座职业石碑、祭坛、南门", "三座石碑颜色对应战士 / 游侠 / 法师；可无限次回到石碑重选"],
            ["白鹿镇", "公会、铁匠铺、药铺、码头", "未解锁码头显示灰色；三碑完成后码头变为青色并出现目标提示"],
            ["101～140 道路", "起终点、存档点、遭遇区", "遭遇区使用暗红边界；精英悬赏锁定后边框变红"],
            ["白桦林地", "营地、120 出口、莫尔战场、誓火石碑", "Boss 激活后隐藏普通悬赏图标，突出钟声与战斗场地"],
            ["失誓修道院", "入口、钟楼、护送路线、罗兰战场、誓火石碑", "护送期间终点持续闪烁提示，但不显示精确敌人雷达"],
            ["赤烬海岸", "灯塔、镜面机关、斯卡战场、码头方向", "镜面机关解锁后图标变亮；未解锁时显示暗色轮廓"],
            ["烬冠岛", "登岛点、前哨、旧誓残碑、誓火大门、瓦洛斯", "最终区域使用红色边框；前哨之后仅保留主线目标"],
        ],
        widths=[3.0, 7.7, 5.6],
    )

    # Visual style.
    doc.add_page_break()
    add_heading_with_rule(doc, "07  视觉规范", 1)
    add_table(
        doc,
        ["元素", "建议颜色", "用途"],
        [
            ["面板底色", "#1F1A14 / #2B2118", "小地图主体与标题栏"],
            ["边框", "#C99B4E / #664A27", "外框暗金、内框深金"],
            ["地图底色", "#304131 / #3B4C33", "草地、山谷与可走区域"],
            ["道路", "#B0894D", "道路、木桥、区域连接线"],
            ["水域", "#234E52", "河流、池塘、海岸"],
            ["玩家", "#70DCEB", "位置与朝向箭头"],
            ["当前地区", "#4D94CC / #77B8E8", "世界地区总览中的蓝色节点填充、描边与“当前地区”标识"],
            ["主线目标", "#EECA7A", "主线菱形与目标边缘箭头"],
            ["出口", "#689D59", "区域出口、道路门"],
            ["存档 / 休整", "#E6752F", "火焰、安全点"],
            ["Boss / 危险", "#C14331", "Boss 图标、封锁区域"],
            ["未知", "#897E6C", "未探索问号与迷雾文字"],
        ],
        widths=[3.2, 4.4, 8.7],
    )
    add_bullet(doc, "标题、区域名和“M 地区总览”使用游戏现有字体与像素风描边。")
    add_bullet(doc, "蓝色当前地区高亮须与青色玩家箭头、金色主线目标在色相上保持明显区分。")
    add_bullet(doc, "小地图图标使用 4～12 逻辑像素的简化像素轮廓，不使用高精度写实图标。")
    add_bullet(doc, "不加入现实地图的经纬线、比例尺、坐标或等高线；只保留游戏地形轮廓。")
    add_bullet(doc, "人物、Boss 和任务图标应有明确颜色对应，不能只靠形状区分。")

    # Technical structure.
    doc.add_page_break()
    add_heading_with_rule(doc, "08  技术结构与数据流", 1)
    add_heading_with_rule(doc, "8.1  推荐模块", 2)
    add_table(
        doc,
        ["模块", "职责", "建议路径"],
        [
            ["MinimapData", "保存区域底图、边界、道路、标记点，以及世界总览节点与连接关系", "globals/minimap_data.gd"],
            ["MinimapController", "监听玩家、任务、安全区、Boss 与悬赏状态，输出当前地图视图", "scenes/ui/minimap_controller.gd"],
            ["MinimapView", "绘制右上角局部图、箭头、图标、迷雾与边框", "scenes/ui/minimap.tscn / .gd"],
            ["FullMapView", "绘制世界地区总览与单地区细节图，处理两级切换、返回和悬停信息", "scenes/ui/full_map.tscn / .gd"],
            ["区域标记数据", "每个地图的玩家标记、出口、存档点、Boss、NPC 信息", "data/maps/*.json / .tres"],
        ],
        widths=[4.2, 8.0, 4.3],
    )
    add_heading_with_rule(doc, "8.2  数据流", 2)
    add_table(
        doc,
        ["数据来源", "输入给小地图的信息", "刷新时机"],
        [
            ["Player", "世界坐标、角色朝向、当前是否死亡 / 锁定", "每帧或每 0.05 秒"],
            ["QuestSystem", "当前章节、主线目标、支线任务与追踪状态", "任务信号 / 0.25 秒同步"],
            ["SafeZone", "当前安全区、存档点位置、复活点", "进入 / 离开信号"],
            ["Boss / 敌人系统", "Boss 激活状态、阶段、封锁区域", "Boss 信号 / 状态变化"],
            ["BountySystem", "当前悬赏目标、精英区域与锁定状态", "悬赏信号 / 0.25 秒同步"],
            ["区域场景", "地图边界、出口标记、场景切换", "场景加载时"],
            ["世界总览数据", "全部地区节点、道路连接、解锁状态与当前地区 ID", "进入/离开区域；解锁状态变化时"],
        ],
        widths=[3.5, 8.0, 5.0],
    )
    add_callout(
        doc,
        "实现策略",
        "预先将区域 Terrain 烘焙为底图纹理，小地图只裁剪并叠加图标与迷雾。不要把 7800×3000 的完整海路或整张主岛地图实时缩小到 HUD 中。",
    )

    add_heading_with_rule(doc, "8.3  存档字段建议", 2)
    add_body_paragraph(
        doc,
        "探索记录建议保存在 Global/Quest 状态之外，以区域 ID 为键存储已探索网格：",
    )
    add_table(
        doc,
        ["字段", "示例", "说明"],
        [
            ["explored_regions", "{\"sacred_valley\": [12, 13, 27]}", "每个区域只保存已探索网格编号"],
            ["current_region_id", "\"sacred_valley\"", "世界地区总览中的当前地区蓝色高亮来源"],
            ["visited_regions", "[\"grayfir\", \"sacred_valley\"]", "控制哪些地区可在总览中点击进入细节图"],
            ["last_safe_marker", "\"white_deer_town\"", "存档点与小地图安全屋图标"],
            ["tracked_quest_id", "\"C2-B01\"", "主线 / 支线追踪状态由 QuestSystem 提供"],
        ],
        widths=[4.0, 6.0, 6.5],
    )

    # Scope and acceptance.
    doc.add_page_break()
    add_heading_with_rule(doc, "09  首版范围、排除项与验收标准", 1)
    add_heading_with_rule(doc, "9.1  第一版必须完成", 2)
    for text in [
        "右上角局部小地图，固定北朝上，随玩家移动裁剪区域底图。",
        "玩家箭头、主线目标、区域出口、存档点、Boss / 危险区与基础未探索迷雾。",
        "M 键打开世界地区总览，显示全部地区节点、101～140 道路与海路连接。",
        "世界地区总览中的当前地区使用蓝色高亮，并在跨区域后同步更新。",
        "点击已发现或当前地区进入单地区细节图，细节图可返回世界地区总览。",
        "探索记录、当前追踪任务、安全点和 Boss 状态进入存档或可恢复状态。",
        "小地图不显示普通敌人、伤害数字、装饰物和隐藏解谜答案。",
    ]:
        add_bullet(doc, text)

    add_heading_with_rule(doc, "9.2  第一版暂不实现", 2)
    add_table(
        doc,
        ["排除项", "原因"],
        [
            ["敌人雷达 / 实时血条", "会抢占战斗反馈，使战斗变成看图标躲避"],
            ["自动寻路 / 路径规划", "超出 HUD 导航定位，需要大量寻路与地形验证"],
            ["地图旋转 / 自由拖动", "固定北朝和局部跟随已经足够"],
            ["同一画面展开所有地区细节", "会破坏可读性；采用世界总览与单地区细节图两级显示"],
            ["精确坐标 / 距离米数", "破坏探索感和像素地图风格"],
            ["隐藏宝箱 / 谜题答案", "小地图只提供已知信息，不替玩家解密"],
        ],
        widths=[6.0, 10.4],
    )

    add_heading_with_rule(doc, "9.3  验收标准", 2)
    for text in [
        "玩家能在 1 秒内判断自己的位置、面朝方向和最近出口。",
        "按 M 后能看到全岛全部地区节点、道路连接和当前地区状态。",
        "当前所在地区在世界地区总览中具有清晰的蓝色高亮，不会与青色玩家箭头或金色主线目标混淆。",
        "点击已发现或当前地区可进入对应细节图，并可通过“返回地区总览”回到上一级。",
        "锁定 / 未知地区在总览中保持暗色且不能进入细节图。",
        "主线目标不在局部范围时，边缘箭头方向正确且不遮挡玩家箭头。",
        "Boss 战中小地图不会出现大量支线图标干扰。",
        "未探索区域不会提前显示隐藏地点名称、宝箱或具体解谜答案。",
        "小地图常驻遮挡不超过有效游戏画面的 5%，且不与顶部目标栏、底部技能栏重叠。",
        "小地图更新不会引起明显掉帧；局部底图不实时重绘整张大地图。",
        "完成 101 / 110 / 120 / 130 / 140、城镇、三处守护者和最终岛的基本路线切换后，地图标记与任务状态一致。",
        "关闭全屏地图后，HUD 小地图恢复局部跟随，核心战斗和探索仍可正常进行。",
    ]:
        add_bullet(doc, text)

    add_callout(
        doc,
        "最小可用版本",
        "优先实现：固定北朝上的右上角局部图 + M 键世界地区总览 + 蓝色当前地区高亮 + 点击地区查看细节 + 青色玩家箭头、金色主线目标与绿色出口。",
        accent=GOLD,
    )

    add_heading_with_rule(doc, "附：设计决策摘要", 1)
    add_table(
        doc,
        ["问题", "决策"],
        [
            ["小地图是否需要旋转？", "不旋转，固定北朝上"],
            ["是否显示所有敌人？", "不显示普通敌人，只显示 Boss 与锁定区域"],
            ["地图是否直接显示整岛？", "两级显示：世界总览显示全部地区与道路，点击地区后只展开该地区细节"],
            ["当前地区如何标识？", "世界总览中使用蓝色高亮（#4D94CC / #77B8E8），与青色玩家箭头区分"],
            ["细节图如何返回？", "点击“返回地区总览”；Esc 也先从细节图返回总览"],
            ["是否显示精确坐标与任务距离？", "不显示数字，只使用图标与边缘方向"],
            ["未探索区域如何表现？", "黑褐迷雾 + 问号，探索后渐隐"],
            ["跨区域是否保留探索？", "按区域保存网格探索状态"],
            ["小地图是否承担解谜提示？", "不承担；只提供已发现的地点与目标"],
        ],
        widths=[6.2, 10.2],
    )

    doc.save(OUTPUT)
    print(OUTPUT)


if __name__ == "__main__":
    build_document()
