from __future__ import annotations

from pathlib import Path

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.shared import Cm, Pt, RGBColor

import build_minimap_design_doc as base


ROOT = Path(r"C:\Users\26601\Desktop\11.finish")
OUTPUT = ROOT / "docs" / "小地图系统两级地图重构方案.docx"

AUDIT_IMAGE = ROOT / "docs" / "minimap_design" / "现状_局部与全屏.png"
OVERVIEW_IMAGE = ROOT / "docs" / "minimap_design" / "地区总览_当前地区高亮.png"
DETAIL_IMAGE = ROOT / "docs" / "minimap_design" / "地区细节_返回总览.png"


def add_cover(doc: Document) -> None:
    cover = doc.add_table(rows=1, cols=1)
    cover.autofit = True
    cell = cover.cell(0, 0)
    base.set_cell_shading(cell, base.DEEP)
    base.set_cell_margins(cell, top=500, start=360, bottom=500, end=360)

    p = cell.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(10)
    r = p.add_run("小地图系统两级地图重构方案")
    base.set_run_font(r, base.FONT_TITLE, 29, bold=True, color=RGBColor(238, 211, 160))

    p2 = cell.add_paragraph()
    p2.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p2.paragraph_format.space_after = Pt(5)
    r2 = p2.add_run("《勇者之旅：赤冠之龙》  ·  基于当前项目实装的审计与改造设计")
    base.set_run_font(r2, base.FONT_BODY, 11.5, color=RGBColor(220, 205, 176))

    p3 = cell.add_paragraph()
    p3.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r3 = p3.add_run("项 目 实 装 版  ·  v2.0")
    base.set_run_font(r3, base.FONT_TITLE, 15, bold=True, color=RGBColor(201, 155, 78))

    doc.add_paragraph()
    base.add_picture_page(
        doc,
        OVERVIEW_IMAGE,
        "图 1  按当前项目真实道路拓扑绘制的世界地区总览概念",
        width_cm=16.5,
    )
    base.add_table(
        doc,
        ["项目", "内容"],
        [
            ["项目名称", "HeroJourney《赤冠之龙》"],
            ["文档性质", "现状审计 + 两级地图改造设计 + 实施与验收方案"],
            ["目标平台", "Godot 4.7.2；480×270 逻辑坐标体系，1920×1080 输出（4×）"],
            ["核心结论", "保留现有局部图与单地区画布，新增世界地区总览、两级状态机与返回交互"],
            ["文档版本", "v2.0 · 项目实装版"],
        ],
        widths=[4.0, 12.3],
    )
    doc.add_page_break()


def add_section_1(doc: Document) -> None:
    base.add_heading_with_rule(doc, "01  文档目的与核心结论", 1)
    base.add_callout(
        doc,
        "核心结论",
        "当前项目的小地图不是空白原型。局部图、单地区全屏图、地形纹理、迷雾、标记、Boss、悬赏、"
        "存档恢复和暂停逻辑都已经完成。本次改造的真正新增内容是：世界地区数据、第一级地区总览、"
        "地区总览与地区细节之间的两级状态机。",
    )

    base.add_heading_with_rule(doc, "1.1  当前项目实装审计", 2)
    base.add_table(
        doc,
        ["文件", "当前实际行为", "对本次方案的影响"],
        [
            [
                "globals/minimap_data.gd",
                "定义 23 个局部 region ID，覆盖场景、地形、出口、存档点、设施、Boss、悬赏、迷雾格和目标；没有世界地区总览数据。",
                "保留全部局部数据；新增 7 个世界地区、6 条道路和 region → world 的映射。",
            ],
            [
                "scenes/ui/minimap_controller.gd",
                "跨场景维护当前局部 region；50ms 刷新状态、100ms 更新迷雾；全屏图打开时暂停游戏和音乐；当前只保存一个当前地区 state。",
                "保留暂停、刷新和标记构建；新增 overview / detail 层级与按所选地区构造详情状态。",
            ],
            [
                "scenes/ui/minimap_canvas.gd",
                "固定北朝上；绘制地形纹理、道路、迷雾、危险区、Boss 场地、各类标记、主线目标和玩家箭头；支持局部跟随与适配铺满两种变换。",
                "直接复用于 HUD 局部图和第二级地区细节；新增独立世界总览画布。",
            ],
            [
                "scenes/ui/minimap.tscn / .gd",
                "右上角 96×69，地图区域 82×42；点击局部图会在“局部跟随 / 固定区域图”之间切换；底部提示为“M 放大地图”。",
                "点击局部图改为打开世界地区总览；取消 HUD 固定模式；底部提示改为“M 地区总览”。",
            ],
            [
                "scenes/ui/full_map.tscn / .gd",
                "M 键打开 416×236 面板；392×170 的画布只适配绘制“当前地区”；点击画布切换局部 / 固定；Esc 或 M 关闭。",
                "改为两级容器：默认世界总览；点击地区切换为单地区细节；增加“返回地区总览”。",
            ],
            [
                "globals/global.gd / save_game.gd",
                "按局部 region 保存 explored_regions，另存 minimap_mode 与 last_safe_marker。",
                "explored_regions 与 last_safe_marker 继续使用；minimap_mode 作为旧存档兼容字段，不再驱动界面。",
            ],
            [
                "tests/minimap_smoke.gd",
                "当前测试可通过 MINIMAP_SMOKE_OK，但明确断言点击局部图切换固定模式、全屏图显示“局部跟随 / 固定区域图”。",
                "这些断言会被新交互替代；基础数据、迷雾、安全点、Boss 与暂停测试继续保留。",
            ],
        ],
        widths=[3.7, 7.5, 5.1],
    )

    base.add_heading_with_rule(doc, "1.2  已确认的项目约束", 2)
    for text in [
        "小地图布局使用 480×270 逻辑坐标体系，实际截图为 1920×1080，相当于 4× 输出。",
        "右上角局部图外框为 96×69，MapCanvas 为 82×42；全屏面板为 416×236，MapCanvas 为 392×170。",
        "局部图层级为 CanvasLayer 2，全屏图层级为 CanvasLayer 100；全屏图会遮住并隐藏局部图。",
        "输入动作名为 world_map，默认键位是 M；暂停键或 Esc 也会关闭当前全屏图。",
        "现有数据中共有 23 个局部 region：17 个地区/内部场景 + 6 条道路与海路。",
        "项目已完成 14 张小地图地形 PNG，其余地区使用预定义多边形、矩形、道路与圆形生成，不需要为世界总览新增整岛大图。",
        "当前全屏地区画布的渲染质量足以直接充当第二级细节页，主要工作是重做页头、页脚、返回入口和状态来源。",
    ]:
        base.add_bullet(doc, text)

    base.add_callout(
        doc,
        "拓扑修正",
        "旧概念稿中把海路画在赤烬海岸与烬冠岛之间，并把白桦林地放到白鹿镇北侧，这与当前项目不一致。"
        "当前出口数据明确为：120 白桦径从白鹿镇向南到白桦林地，130 失誓朝圣路向北到修道院，"
        "海路从白鹿镇码头出发前往烬冠岛。本方案以项目现状为准。",
        accent="4D94CC",
    )


def add_section_2(doc: Document) -> None:
    doc.add_page_break()
    base.add_heading_with_rule(doc, "02  当前小地图实现审计", 1)
    base.add_picture_page(
        doc,
        AUDIT_IMAGE,
        "图 2  当前工作区实际截图：局部图点击切换模式，M 键全屏图仅显示当前地区",
        width_cm=16.7,
    )
    base.add_body_paragraph(
        doc,
        "从当前截图可以看到，HUD 局部图与 M 键全屏图已经在真实场景中运行。全屏图的内容、图标与"
        "迷雾系统可以继续保留；问题集中在“缺第一级世界总览”和“现有点击行为仍服务于固定/跟随切换”。",
    )

    base.add_heading_with_rule(doc, "2.1  当前能力与复用判断", 2)
    base.add_table(
        doc,
        ["能力", "当前状态", "方案中的处理"],
        [
            ["局部地区地形与程序化地形", "已完成", "原样保留，HUD 与地区细节共用"],
            ["局部迷雾、探索格与存档", "已完成", "原样保留；世界总览不按迷雾格遮挡地区节点"],
            ["出口、存档点、设施、Boss、悬赏、任务标记", "已完成", "地区细节继续使用；世界总览只汇总地区级状态"],
            ["主线目标、边缘箭头、Boss 目标联动", "已完成", "继续服务局部与细节；增加目标所属世界地区字段"],
            ["悬停命中与信息栏", "已完成，仅地区画布", "地区细节继续使用；世界总览新增 node_at 命中"],
            ["全屏图暂停与音乐恢复", "已完成", "保留原有 pause / music 处理"],
            ["局部图固定/跟随切换", "已实现但取消", "替换为“点击打开世界地区总览”"],
            ["世界地区总览", "未实现", "新增 WorldMapCanvas 与 WORLD_AREAS / WORLD_ROUTES"],
            ["总览点击地区进入细节并返回", "未实现", "改造 FullMapView 与 MinimapController 状态机"],
        ],
        widths=[5.4, 3.6, 7.3],
    )

    base.add_heading_with_rule(doc, "2.2  现有 23 个局部 region 的世界归属", 2)
    base.add_body_paragraph(
        doc,
        "当前代码中的 23 个局部 ID 可以无遗漏地归入 7 个世界地区和 6 条道路。下面的映射是本次两级地图的数据基础。",
    )
    base.add_table(
        doc,
        ["世界地区", "归属的局部 region ID", "默认细节图", "说明"],
        [
            [
                "灰杉村",
                "grayfir_village、grayfir_hub、player_house、gareth_house、blacksmith、plaza、east_gate",
                "grayfir_village",
                "当前位于住宅、铁匠铺等内部场景时，点击当前地区应打开实际所在局部图。",
            ],
            ["神谕山谷", "sacred_valley", "sacred_valley", "对应 101 山径北端。"],
            [
                "白鹿镇",
                "white_deer_town、guild_interior",
                "white_deer_town",
                "当前在公会内部时打开 guild_interior，否则打开城镇图。",
            ],
            ["白桦林地", "birch_woodland", "birch_woodland", "120 白桦径南端。"],
            ["失誓修道院", "monastery", "monastery", "130 失誓朝圣路北端。"],
            [
                "赤烬海岸",
                "coast、lighthouse_interior、wreck_interior",
                "coast",
                "当前在灯塔或沉船内部时打开实际内部图；总览节点仍为赤烬海岸。",
            ],
            [
                "烬冠岛",
                "final_island、ember_crown_island",
                "final_island",
                "final_island 是当前实际终局场景；ember_crown_island 保留兼容并归入同一世界节点。",
            ],
        ],
        widths=[2.7, 6.8, 3.0, 3.8],
    )
    base.add_body_paragraph(
        doc,
        "未列入上表的 6 个局部 ID 作为道路处理：route_101、route_110、route_120、route_130、route_140、sea_route。"
        "它们是可进入的真实场景，因此世界总览不仅显示静态道路线，还必须支持“当前在道路中时蓝色高亮该道路”。",
    )

    base.add_heading_with_rule(doc, "2.3  现有规格与参数", 2)
    base.add_table(
        doc,
        ["项目", "当前值", "设计含义"],
        [
            ["逻辑画布", "480×270；4× 输出到 1920×1080", "新界面继续沿用现有像素字号与坐标体系"],
            ["HUD 局部图", "96×69；MapCanvas 82×42；右上角", "不放大常驻 HUD；仅改变点击行为与底部文案"],
            ["全屏图", "面板 416×236；MapCanvas 392×170；居中", "世界总览与地区细节共用同一外框尺寸"],
            ["层级", "局部 CanvasLayer 2；全屏 CanvasLayer 100", "保持现有显示和遮挡关系"],
            ["刷新", "状态 0.05 秒；迷雾 0.10 秒；揭示半径 3 格", "暂停时冻结更新，关闭后恢复"],
            ["地形资产", "14 张 PNG，尺寸约 378×409 至 1136×864", "只服务局部/细节图；世界总览采用程序化节点与道路"],
            ["全屏暂停", "打开时 set_tree.paused；必要时连音乐一起 UI 暂停", "两级切换不重复改变暂停状态"],
        ],
        widths=[3.6, 7.0, 5.7],
    )

    base.add_heading_with_rule(doc, "2.4  必须修正的实现问题", 2)
    base.add_table(
        doc,
        ["问题", "代码证据", "改造要求"],
        [
            [
                "没有世界总览层",
                "full_map.gd 只读取 state.region；FullMap 中只有一个 MapCanvas。",
                "增加世界地区数据、WorldMapCanvas 与总览层级。",
            ],
            [
                "全屏状态只属于当前地区",
                "MinimapController._state 的 region、markers、objective、explored 均为 current_region_id。",
                "新增 detail_state_for(region_id)，允许查看已访问的非当前地区。",
            ],
            [
                "点击语义冲突",
                "局部图与全屏图都发出 toggle_requested / mode_toggle_requested。",
                "删除模式切换；点击局部图打开总览，点击节点打开细节。",
            ],
            [
                "非当前地区不能错误显示玩家",
                "minimap_canvas.gd 的 _draw_player() 只检查 player_visible。",
                "非当前地区细节 state 必须设置 player_visible=false；当前地区为 true。",
            ],
            [
                "道路与海路尚无世界拓扑",
                "道路只是局部 region；没有 from / to / direction / unlock 字段。",
                "在 MinimapData 中新增 WORLD_ROUTES 与当前道路识别。",
            ],
            [
                "烬冠岛命名不统一",
                "final_island 数据名为“最终岛”，ember_crown_island 与 HUD 名为“烬冠岛”。",
                "世界总览统一显示“烬冠岛”；局部图名可在细节页保留具体场景名。",
            ],
            [
                "旧测试绑定旧交互",
                "minimap_smoke.gd 断言局部图点击变为 fixed、save 存储 minimap_mode。",
                "替换为总览、节点点击、返回、蓝色当前地区与旧存档兼容断言。",
            ],
        ],
        widths=[3.6, 7.2, 5.5],
    )


def add_section_3(doc: Document) -> None:
    doc.add_page_break()
    base.add_heading_with_rule(doc, "03  两级地图设计方案", 1)
    base.add_heading_with_rule(doc, "3.1  第一级：世界地区总览", 2)
    base.add_picture_page(
        doc,
        OVERVIEW_IMAGE,
        "图 3  世界地区总览：当前地区蓝色高亮，主线目标金色菱形，烬冠岛锁定态",
        width_cm=16.7,
    )
    base.add_body_paragraph(
        doc,
        "按 M 或点击 HUD 局部图后，默认进入世界地区总览。总览只负责回答“我在哪个地区、哪些路通向哪里、"
        "下一阶段在哪”，不在同一张图上铺开建筑、NPC、存档点、Boss 场地或迷雾格。",
    )
    for text in [
        "显示全部 7 个地区节点：灰杉村、神谕山谷、白鹿镇、白桦林地、失誓修道院、赤烬海岸、烬冠岛。",
        "显示全部 6 条连接：101、110、120、130、140 与白鹿镇码头海路。",
        "当前位于地区时，该地区节点蓝色高亮；当前位于道路场景时，该道路线段蓝色高亮。",
        "主线目标所在地区使用金色菱形角标；若目标就在当前地区，节点保持蓝色高亮，金色菱形同时显示在角标。",
        "已到访地区为正常棕金节点；未到访地区保留名称但降低亮度；未解锁的烬冠岛显示锁并禁止进入细节。",
        "世界总览不显示局部迷雾格、普通设施、支线悬赏或隐藏地点；这些信息只在第二级地区细节中显示。",
    ]:
        base.add_bullet(doc, text)

    base.add_heading_with_rule(doc, "3.2  与当前项目一致的道路拓扑", 2)
    base.add_table(
        doc,
        ["路线", "当前项目连接", "方向依据", "显示与解锁"],
        [
            ["101 神谕山径", "灰杉村 ↔ 神谕山谷", "灰杉村北门向北；神谕山谷南门返回", "始终显示；当前位于 route_101 时道路变蓝"],
            ["110 灰鹿古道", "灰杉村 ↔ 白鹿镇", "灰杉村东门向东；白鹿镇西门返回", "始终显示"],
            ["120 白桦径", "白鹿镇 ↔ 白桦林地", "白鹿镇南门向南；白桦林地返回北侧", "始终显示"],
            ["130 失誓朝圣路", "白鹿镇 ↔ 失誓修道院", "白鹿镇北门向北；修道院返回南侧", "始终显示"],
            ["140 赤烬驿道", "白鹿镇 ↔ 赤烬海岸", "白鹿镇东门向东；赤烬海岸返回西侧", "始终显示"],
            [
                "白鹿镇码头 · 海路",
                "白鹿镇码头 ↔ 烬冠岛",
                "town_dock.gd 从白鹿镇码头切换到 sea_route.tscn；终点为 final_island.tscn",
                "三处誓火完成或 final_route_unlocked 后开放；当前位于 sea_route 时海路变蓝",
            ],
        ],
        widths=[3.4, 4.4, 5.2, 3.3],
    )

    base.add_heading_with_rule(doc, "3.3  地区状态与视觉语义", 2)
    base.add_table(
        doc,
        ["状态", "显示位置", "颜色 / 图形", "交互"],
        [
            ["当前地区", "世界总览地区节点", "填充 #4D94CC，描边与内发光 #77B8E8，附“当前地区”", "可点击进入当前局部细节"],
            ["当前道路", "世界总览道路 / 海路", "道路线加粗并使用 #4D94CC / #77B8E8", "可点击进入该道路的局部细节"],
            ["主线目标地区", "世界总览地区节点", "金色菱形角标 #EECA7A", "与当前蓝色高亮可叠加，不替换蓝色节点"],
            ["已到访地区", "世界总览地区节点", "正常棕金节点", "可点击进入地区细节"],
            ["未到访地区", "世界总览地区节点", "低亮度棕灰节点，名称仍显示", "不可进入细节；悬停提示“尚未到访”"],
            ["未解锁地区", "烬冠岛", "暗色节点 + 锁图标", "不可进入；提示“完成三处誓火后开放”"],
            ["玩家位置", "HUD / 当前地区细节", "青色箭头 #70DCEB；沿用现有绘制", "不在世界总览节点上绘制玩家箭头"],
        ],
        widths=[3.0, 3.5, 6.0, 3.8],
    )

    base.add_heading_with_rule(doc, "3.4  第二级：单地区细节图", 2)
    base.add_picture_page(
        doc,
        DETAIL_IMAGE,
        "图 4  地区细节页：直接复用当前地区画布，新增面包屑与“返回地区总览”",
        width_cm=16.7,
    )
    base.add_body_paragraph(
        doc,
        "第二级细节图复用当前项目的 MinimapCanvas 与全部局部视觉资产。画布边界、地形、道路、迷雾、"
        "Boss、悬赏、出口、存档点和悬停信息不需要重画，只改变外层状态和操作文案。",
    )
    for text in [
        "一次只显示一个局部 region，不允许在一个画面里同时展开多个地区的内部细节。",
        "点击当前世界地区时，优先打开当前实际局部 region；例如玩家在铁匠铺内，就打开 blacksmith，而不是默认村外图。",
        "点击已到访的非当前世界地区时，打开该地区的默认细节图；灰杉村/白鹿镇/赤烬海岸只打开地面主图，不自动展开所有内部场景。",
        "非当前地区细节隐藏玩家箭头、当前 Boss 激活态和实时危险边框；只显示可恢复的已击败状态、探索格与静态设施。",
        "主线目标只在“当前主线目标所在世界地区”与所选地区一致时显示；查看其他已到访地区时不重复显示当前主线目标。",
        "页头显示地区和“世界地区总览”面包屑；页脚提供明确的“返回地区总览”按钮。",
    ]:
        base.add_bullet(doc, text)


def add_section_4(doc: Document) -> None:
    doc.add_page_break()
    base.add_heading_with_rule(doc, "04  交互规则", 1)
    base.add_heading_with_rule(doc, "4.1  输入与行为", 2)
    base.add_table(
        doc,
        ["输入", "世界地区总览", "地区细节", "限制与说明"],
        [
            ["M", "从游戏打开总览", "直接关闭整个全屏地图", "全屏状态下的 M 始终关闭，不逐级返回"],
            ["点击 HUD 局部图", "打开世界地区总览", "不适用", "替换旧的固定/跟随切换；HUD 始终保持局部跟随"],
            ["点击地区节点", "已到访/当前地区进入细节；其他节点拒绝并提示", "不适用", "一次只进入一个地区"],
            ["点击当前道路", "进入该道路的局部细节", "不适用", "仅当前所在道路可点击，避免总览变成局部地图入口列表"],
            ["点击“返回地区总览”", "不适用", "返回世界总览", "保留上次焦点，不重置探索记录"],
            ["Esc", "关闭全屏图", "先返回世界总览", "不误开暂停菜单"],
            ["鼠标悬停", "显示地区名、当前/已到访/未到访/未解锁状态", "显示当前地区画布既有标记信息", "HUD 局部图不弹出长文字"],
            ["拖拽 / 滚轮 / 旋转", "不提供", "不提供", "保持固定北朝上与像素风简洁度"],
        ],
        widths=[3.4, 4.3, 4.8, 3.8],
    )

    base.add_callout(
        doc,
        "两级状态流",
        "游戏 HUD 局部图  →（M / 点击局部图）→ 世界地区总览  →（点击当前或已到访地区）→ 单地区细节  "
        "→（返回按钮 / Esc）→ 世界地区总览  →（M / Esc）→ 游戏 HUD 局部图。",
        accent="4D94CC",
    )

    base.add_heading_with_rule(doc, "4.2  与现有交互的替换关系", 2)
    base.add_table(
        doc,
        ["位置", "当前文案 / 行为", "新文案 / 行为"],
        [
            ["HUD FooterHint", "“M 放大地图”", "“M 地区总览”"],
            ["HUD 点击", "emit toggle_requested，切换 fixed/local", "emit open_full_map_requested，打开总览"],
            ["FullMap ModeLabel", "“局部跟随 / 固定区域图”", "“世界地区总览” / “{地区} · 地区细节”"],
            ["FullMap ModeHint", "“点击地图切换：固定区域图 / 局部跟随”", "“点击地区查看细节” / “返回地区总览”"],
            ["FullMap 点击", "任意位置点击都会切换模式", "总览只命中地区节点或当前道路；细节只由返回按钮离开"],
            ["FullMap 页脚", "“M / Esc 关闭”", "总览：“M / Esc 关闭”；细节：“M 关闭 · Esc 返回上一层”"],
        ],
        widths=[3.5, 6.4, 6.4],
    )

    base.add_body_paragraph(
        doc,
        "暂停规则保持现状：打开全屏地图时如果游戏原本未暂停，则暂停游戏并调用 Music.set_ui_paused(true)；"
        "关闭全屏地图后只恢复由地图引起的暂停与音乐状态，不覆盖玩家原本已处于暂停状态的情况。",
    )


def add_section_5(doc: Document) -> None:
    doc.add_page_break()
    base.add_heading_with_rule(doc, "05  数据与代码改造方案", 1)
    base.add_heading_with_rule(doc, "5.1  在 MinimapData 中增加世界层数据", 2)
    base.add_table(
        doc,
        ["数据结构 / 方法", "字段或职责", "要求"],
        [
            [
                "WORLD_AREAS",
                "id、name、local_regions、detail_region、pos",
                "7 个地区；pos 使用世界总览虚拟坐标（建议 1200×520）；detail_region 为默认打开图。",
            ],
            [
                "WORLD_ROUTES",
                "id、label、from、to、kind、via、unlock_condition",
                "6 条路线；kind 区分 land / sea；via 用于海路曲线；海路关联 dock_unlocked()。",
            ],
            [
                "world_area_id_for_region(region_id)",
                "局部 region → 世界地区",
                "覆盖 17 个地区/内部 ID；6 个道路 ID 返回空并单独识别为 current_route_id。",
            ],
            [
                "detail_region_for_world(world_id, current_region_id)",
                "决定第二级打开哪张局部图",
                "当前 region 属于该世界地区时优先当前 region，否则使用默认细节图。",
            ],
            [
                "is_world_area_visited(world_id)",
                "计算是否到访",
                "检查 Global.explored_regions 是否含有该地区任一局部 region key。",
            ],
            [
                "is_world_area_unlocked(world_id)",
                "计算是否解锁",
                "主岛地区按现有剧情开放；烬冠岛使用现有 dock_unlocked()。",
            ],
            [
                "build_world_overview_state(current_region_id, objective)",
                "输出世界总览 state",
                "包含 areas、routes、current_world_id、current_route_id、goal_world_id、player_pos。",
            ],
            [
                "build_region_detail_state(region_id, current_state)",
                "输出可被 MinimapCanvas 直接消费的 state",
                "保持现有 region、markers、objective、explored、danger_rects、player_visible 等字段形状。",
            ],
        ],
        widths=[5.4, 5.0, 5.9],
    )
    base.add_body_paragraph(
        doc,
        "建议为 objective_for() 返回的字典新增 target_world_id 字段，不通过目标名称字符串反推地区。"
        "这样世界总览的金色目标菱形、地区细节的目标显示和局部边缘箭头共享同一目标来源。",
    )

    base.add_heading_with_rule(doc, "5.2  新增世界总览画布", 2)
    base.add_body_paragraph(
        doc,
        "新增 scenes/ui/world_map_canvas.gd，继续使用现有 UISkin.body_font() 与项目金棕配色。它只负责第一级："
        "绘制 7 个地区节点、6 条道路、当前蓝色高亮、主线目标角标、状态与悬停，不绘制局部地形和设施。",
    )
    for text in [
        "建议世界虚拟边界为 Rect2(0, 0, 1200, 520)，按 392×170 的画布等比适配，四周保留 8～10 逻辑像素安全边距。",
        "节点建议约 180×64 世界单位，命中函数 world_node_at(local_pos) 参考现有 marker_at() 的实现方式。",
        "道路先画、节点后画；当前道路高亮需要加粗并加一层外发光，确保蓝色出现在道路线上而非端点。",
        "悬停时更新 HoverInfo：“白鹿镇 · 当前地区”“白桦林地 · 主线目标 · 已到访”“烬冠岛 · 未解锁”。",
        "未解锁或未到访节点点击不切换层级，只刷新底部提示，避免空白细节页。",
    ]:
        base.add_bullet(doc, text)

    base.add_heading_with_rule(doc, "5.3  复用并简化地区画布", 2)
    base.add_table(
        doc,
        ["现状代码", "改动方式", "原因"],
        [
            [
                "minimap_canvas.gd：fixed_view 与 is_full_map 都触发 fitted",
                "HUD 永远使用局部跟随；全屏细节只使用 fitted。删除 fixed_view 分支。",
                "固定区域图不再是产品交互，保留只会制造两个语义相近的开关。",
            ],
            [
                "minimap_canvas.gd：_draw_player() 依据 player_visible",
                "非当前地区 detail state 设置 player_visible=false",
                "已访问的非当前地区可以查看地形与标记，但不能伪造玩家位置。",
            ],
            [
                "minimap_canvas.gd：_draw_objective() 只要有 objective 就绘制",
                "非当前地区且不是目标地区时传空 objective；当前地区沿用现状",
                "避免在已经离开的地区重复显示当前主线目标。",
            ],
            [
                "minimap_canvas.gd：is_full_map 影响图标倍数和适配",
                "保留 is_full_map=true 作为“地区细节模式”",
                "不必重写整套渲染逻辑，改动面最小。",
            ],
        ],
        widths=[6.0, 5.4, 4.9],
    )

    base.add_heading_with_rule(doc, "5.4  FullMapView 两级结构", 2)
    base.add_table(
        doc,
        ["节点 / 方法", "职责"],
        [
            ["MapCanvas（现有）", "作为 RegionDetailCanvas 使用，显示单地区细节"],
            ["WorldMapCanvas（新增）", "显示世界地区总览；总览层级时可见"],
            ["BackButton（新增）", "仅在细节层级显示“返回地区总览”；点击发出 back_requested"],
            ["ModeLabel（改造）", "总览显示“世界地区总览”；细节显示“{地区} · 地区细节”"],
            ["ModeHint（改造）", "总览显示“点击地区查看细节”；细节显示“Esc 返回上一层”"],
            ["set_overview_state(world_state)", "切换为总览，更新世界画布与 HoverInfo"],
            ["set_detail_state(detail_state)", "切换为细节，更新现有 MapCanvas 与 HoverInfo"],
            ["world_node_at(position)", "将 WorldMapCanvas 的命中结果返回给 FullMapView"],
        ],
        widths=[5.4, 10.9],
    )

    base.add_heading_with_rule(doc, "5.5  控制器两级状态机", 2)
    base.add_body_paragraph(
        doc,
        "MinimapController 新增 _full_map_level、_selected_world_id、_selected_region_id。"
        "全屏图生命周期固定为 open → overview → detail → overview → close。",
    )
    base.add_table(
        doc,
        ["方法", "行为"],
        [
            ["open_full_map()", "刷新当前状态；暂停与音乐逻辑保持现状；level=overview，写入 world_state"],
            ["show_region_detail(world_id)", "校验已到访/当前与解锁状态；解析 detail_region；构造 detail_state；level=detail"],
            ["back_to_overview()", "回到 overview；不重复暂停或恢复游戏"],
            ["handle_region_click(local_pos)", "通过 world_node_at 命中节点；调用 show_region_detail 或显示拒绝提示"],
            ["handle_current_route_click()", "当前位于 6 条道路之一且点击蓝色道路时，打开该道路的 detail_state"],
            ["close_full_map()", "无论当前哪一级都直接关闭；隐藏全屏、恢复局部图，并恢复由地图造成的暂停与音乐状态"],
            ["toggle_mode()", "删除。新设计不存在 HUD fixed/local 模式。"],
        ],
        widths=[5.2, 11.1],
    )
    base.add_callout(
        doc,
        "非当前地区 detail_state 构造规则",
        "region 取目标 region；explored 取 Global.explored_regions 中对应数据；markers 用 MinimapData.build_markers 生成，"
        "但 boss_active=false、phase=1；objective 仅当目标世界地区等于所选地区时保留；player_visible=false；"
        "danger_rects 仅使用可恢复的静态危险区，不读取当前场景的实时 Boss 激活状态。",
    )

    base.add_heading_with_rule(doc, "5.6  存档兼容", 2)
    base.add_table(
        doc,
        ["字段", "处理方式", "说明"],
        [
            ["explored_regions", "原样保留", "继续按局部 region ID 保存探索格；世界总览的“已到访”由 key 是否存在推导"],
            ["last_safe_marker", "原样保留", "继续服务安全点与复活提示"],
            ["minimap_mode", "读取旧存档时忽略其交互作用", "旧档中的 fixed/local 不得让 HUD 进入固定模式；可为兼容继续写入 local"],
            ["新字段", "首版不新增", "当前不需要额外的 visited_world_areas；先使用现有 explored_regions 推导"],
        ],
        widths=[3.8, 5.3, 7.2],
    )

    base.add_heading_with_rule(doc, "5.7  建议修改文件清单", 2)
    base.add_table(
        doc,
        ["文件", "动作", "主要工作"],
        [
            ["globals/minimap_data.gd", "修改", "WORLD_AREAS、WORLD_ROUTES、映射、目标 target_world_id、总览/细节 state 构造"],
            ["scenes/ui/world_map_canvas.gd", "新增", "绘制世界节点、道路、状态、悬停与点击命中"],
            ["scenes/ui/minimap_canvas.gd", "微调", "移除 fixed_view 语义；继续局部/细节复用"],
            ["scenes/ui/full_map.gd / .tscn", "修改", "双画布、返回按钮、面包屑与两级 state 接口"],
            ["scenes/ui/minimap.gd / .tscn", "修改", "点击打开总览；删除 fixed/local 切换与旧文案"],
            ["scenes/ui/minimap_controller.gd", "修改", "两条状态机路径、节点点击、详情 state、删除 toggle_mode"],
            ["globals/global.gd / save_game.gd", "兼容微调", "停止让 minimap_mode 影响 UI；保证旧档可加载"],
            ["tests/minimap_smoke.gd", "修改", "重写点击、总览、细节、返回与旧档测试"],
            ["tests/visual/minimap_capture.gd", "修改", "增加总览、当前/非当前细节、锁岛与道路截图"],
        ],
        widths=[6.0, 2.6, 7.7],
    )


def add_section_6(doc: Document) -> None:
    doc.add_page_break()
    base.add_heading_with_rule(doc, "06  视觉规范与排版", 1)
    base.add_heading_with_rule(doc, "6.1  尺寸、层级与适配", 2)
    base.add_table(
        doc,
        ["元素", "逻辑尺寸 / 位置", "规则"],
        [
            ["HUD 局部图", "96×69，右上角，MapCanvas 82×42", "尺寸不变；始终固定北朝上并局部跟随"],
            ["全屏面板", "416×236，居中", "世界总览与地区细节共用外框"],
            ["全屏地图区", "392×170", "总览适配 1200×520 世界坐标；细节适配局部 bounds"],
            ["Dim 遮罩", "全屏 480×270，颜色约 rgba(5,4,3,0.78)", "保持当前背景压暗效果"],
            ["局部层级", "CanvasLayer 2", "位于 HUD 面板下方"],
            ["全屏层级", "CanvasLayer 100", "位于暂停菜单之上"],
        ],
        widths=[3.6, 6.2, 6.5],
    )

    base.add_heading_with_rule(doc, "6.2  颜色语义", 2)
    base.add_table(
        doc,
        ["元素", "颜色", "说明"],
        [
            ["面板底色", "#1F1A14 / #2B2118", "沿用当前 MinimapCanvas 与 FullMap"],
            ["主边框", "#C99B4E；深金 #664A27", "金棕奇幻像素 UI"],
            ["当前地区", "主体 #4D94CC；描边 / 内发光 #77B8E8", "世界总览中唯一的蓝色地区节点"],
            ["当前道路 / 海路", "#4D94CC / #77B8E8", "只高亮玩家当前所在道路"],
            ["玩家箭头", "#70DCEB；深色描边", "现有 C_PLAYER，仅用于局部和当前地区细节"],
            ["主线目标", "#EECA7A", "菱形与目标边缘箭头"],
            ["区域出口", "#689D59", "现有 C_EXIT"],
            ["存档 / 休整", "#E6752F", "现有 C_SAFE"],
            ["Boss / 危险", "#C14331", "现有 C_BOSS"],
            ["未探索 / 未到访", "#897E6C", "低亮度，但保留地区名称"],
        ],
        widths=[3.6, 5.3, 7.4],
    )

    base.add_heading_with_rule(doc, "6.3  视觉规则", 2)
    for text in [
        "世界总览节点只显示地区名和状态，不把存档点、铁匠铺、Boss、NPC 或迷雾格缩放到世界层。",
        "当前地区蓝色高亮必须比“已到访”节点明显更亮，但不能改变节点的位置和名称可读性。",
        "主线目标金色菱形放在节点角标，与蓝色主体叠加时仍要可辨认。",
        "道路标签使用深色胶囊底，避免与线路或节点边框粘连；海路使用青蓝虚线，不混入金色陆路。",
        "未解锁节点使用锁形图标和“未解锁”文字，不只靠降低透明度区分。",
        "所有图标保持像素简化轮廓，不使用写实地图纹理、经纬线、坐标或比例尺。",
    ]:
        base.add_bullet(doc, text)


def add_section_7(doc: Document) -> None:
    doc.add_page_break()
    base.add_heading_with_rule(doc, "07  实施顺序与风险控制", 1)
    base.add_heading_with_rule(doc, "7.1  推荐实施顺序", 2)
    base.add_table(
        doc,
        ["阶段", "交付内容", "完成标记"],
        [
            [
                "1. 数据层",
                "WORLD_AREAS、WORLD_ROUTES、region 映射、visited/unlocked、target_world_id",
                "23 个局部 region 全部有唯一归属；6 条道路连接测试通过。",
            ],
            [
                "2. 世界画布",
                "world_map_canvas.gd；7 节点、6 道路、蓝色当前、目标角标、悬停命中",
                "可单独加载总览状态并稳定绘制、命中、悬停。",
            ],
            [
                "3. 两级外壳",
                "FullMapView 双画布、BackButton、面包屑、state 切换",
                "可在 overview 与 detail 间来回切换且暂停状态不变。",
            ],
            [
                "4. 控制器与输入",
                "open/show/back/close；点击 HUD 打开总览；删除 toggle_mode",
                "M、点击 HUD、节点点击、返回、Esc 行为全部符合表 4-1。",
            ],
            [
                "5. 兼容与测试",
                "旧存档兼容、smoke 重写、视觉捕获脚本扩展",
                "MINIMAP_SMOKE_OK；生成总览/细节/锁岛/道路四类截图。",
            ],
        ],
        widths=[3.2, 7.5, 5.6],
    )

    base.add_heading_with_rule(doc, "7.2  重点风险与规避", 2)
    base.add_table(
        doc,
        ["风险", "表现", "规避方式"],
        [
            [
                "旧坐标拓扑被直接复用",
                "海路从赤烬海岸出发、120/130 方向颠倒，与游戏出口不符",
                "以 MinimapData 的 exits 与场景切换脚本为准；本方案已给出正确拓扑表。",
            ],
            [
                "非当前地区详情显示假玩家",
                "玩家位置箭头出现在未进入的已访问地区",
                "detail_state 对非当前地区强制 player_visible=false。",
            ],
            [
                "实时 Boss 状态串到其他地区",
                "查看其他地区时出现当前场景的 Boss 激活边框",
                "非当前地区 detail_state 固定 boss_active=false、phase=1，仅保留已击败状态。",
            ],
            [
                "道路场景当前高亮丢失",
                "玩家在 101～140 或海路时，总览没有蓝色位置",
                "单独维护 current_route_id，并蓝色高亮对应道路；允许点击当前道路进入细节。",
            ],
            [
                "旧存档 minimap_mode 污染新界面",
                "旧档中 fixed 让 HUD 固定在整区",
                "旧字段只读不生效；HUD 永远局部跟随，必要时兼容写回 local。",
            ],
            [
                "旧测试误报",
                "保留 toggle_mode 后旧 smoke 仍通过，但产品需求未实现",
                "删除旧模式断言，新增两级地图行为断言，避免两条互斥交互并存。",
            ],
        ],
        widths=[4.0, 5.5, 6.8],
    )


def add_section_8(doc: Document) -> None:
    doc.add_page_break()
    base.add_heading_with_rule(doc, "08  验收标准", 1)
    base.add_heading_with_rule(doc, "8.1  数据与拓扑", 2)
    for text in [
        "23 个局部 region 全部被覆盖：17 个归属 7 个世界地区，6 个作为道路或海路被识别。",
        "世界总览显示 7 个地区名称与 6 条路线，无缺失、无重复、无孤立节点。",
        "120 白桦径显示在白鹿镇南侧；130 失誓朝圣路显示在北侧；140 赤烬驿道显示在东侧。",
        "海路连接白鹿镇码头与烬冠岛，不在赤烬海岸生成错误起点。",
    ]:
        base.add_bullet(doc, text)

    base.add_heading_with_rule(doc, "8.2  两级地图行为", 2)
    for text in [
        "从任意 23 个局部 region 按 M，都以世界地区总览为默认层级打开。",
        "位于地区或内部场景时，对应世界地区节点蓝色高亮；位于道路或海路时，对应路线蓝色高亮。",
        "主线目标所在地区显示金色菱形；目标在当前地区时，蓝色高亮与金色角标同时存在。",
        "起始状态及未解锁烬冠岛显示锁；三处誓火完成并解锁后，烬冠岛不再显示锁但仍需到访后才能进入细节。",
        "点击当前地区打开实际当前局部图；点击已到访非当前地区打开默认细节图。",
        "非当前地区细节不显示玩家箭头、当前 Boss 激活态或与本地无关的主线目标。",
        "点击返回按钮或按 Esc 从细节回到总览；在总览按 Esc 或任意层级按 M 关闭全屏图。",
        "关闭全屏图后，右上角局部图继续固定北朝上、局部跟随；不存在 fixed 模式残留。",
    ]:
        base.add_bullet(doc, text)

    base.add_heading_with_rule(doc, "8.3  状态、暂停与存档", 2)
    for text in [
        "打开全屏地图暂停游戏与 UI 音乐；在总览与细节间切换不重复改变暂停状态。",
        "关闭地图时只恢复由地图造成的暂停与音乐，不覆盖原本已暂停的游戏状态。",
        "explored_regions 与 last_safe_marker 能正确保存并恢复。",
        "含旧 minimap_mode=fixed 的旧存档仍可加载，但不会让 HUD 进入固定模式。",
        "tests/minimap_smoke.gd 输出 MINIMAP_SMOKE_OK，并覆盖总览、当前蓝高亮、点击细节、返回、旧档兼容。",
    ]:
        base.add_bullet(doc, text)

    base.add_heading_with_rule(doc, "8.4  视觉验收截图", 2)
    base.add_table(
        doc,
        ["截图", "必须出现的状态"],
        [
            ["overview_grayfir", "灰杉村节点蓝色高亮，其余地区正常显示"],
            ["overview_route_101", "101 神谕山径蓝色高亮，没有错误地区节点蓝高亮"],
            ["overview_white_deer", "四向道路与海路同屏清晰，无重叠"],
            ["overview_final_locked", "烬冠岛锁图标与“未解锁”状态"],
            ["detail_current", "当前地区细节显示青色玩家箭头与返回按钮"],
            ["detail_other_visited", "已到访非当前地区细节不显示玩家箭头"],
            ["detail_ember", "烬冠岛细节正确显示终局地区，不出现“最终岛”世界节点"],
        ],
        widths=[4.9, 11.4],
    )

    base.add_callout(
        doc,
        "完成定义",
        "两级地图必须建立在当前项目已有的 23 个局部 region 与真实道路拓扑上；世界总览负责地区关系，"
        "地区细节负责局部导航；蓝色只标记当前所在地区或当前道路。满足本文件第 8 节全部条件后方可视为完成。",
        accent="4D94CC",
    )

    base.add_heading_with_rule(doc, "附：设计决策摘要", 1)
    base.add_table(
        doc,
        ["问题", "最终决策"],
        [
            ["现有局部图是否重做？", "不重做；保留尺寸、纹理、迷雾、图标和固定北朝上"],
            ["M 键打开什么？", "打开世界地区总览；已打开时 M 直接关闭全屏地图"],
            ["点击 HUD 局部图做什么？", "打开世界地区总览；取消固定/跟随切换"],
            ["第一级显示哪些内容？", "7 个地区节点与 6 条路线；不显示地区内部细节"],
            ["当前地区如何表现？", "节点蓝色高亮 #4D94CC / #77B8E8"],
            ["当前在道路中如何表现？", "对应道路线段蓝色高亮；点击当前道路可查看道路细节"],
            ["第二级如何进入与返回？", "点击已到访/当前地区进入；返回按钮或 Esc 回到总览"],
            ["非当前地区如何显示玩家？", "不显示玩家箭头，不显示实时 Boss 激活态"],
            ["海路从哪里出发？", "白鹿镇码头；不是赤烬海岸"],
            ["旧 minimap_mode 是否继续生效？", "否；只做旧存档兼容读取，HUD 永远局部跟随"],
        ],
        widths=[6.3, 10.0],
    )

    doc.save(OUTPUT)
    print(OUTPUT)


def build_document() -> None:
    doc = Document()
    base.configure_document(doc)
    base.setup_header_footer(doc, "小地图系统两级地图重构方案")
    doc.core_properties.title = "《勇者之旅：赤冠之龙》小地图系统两级地图重构方案"
    doc.core_properties.subject = "基于当前项目实装的小地图审计、世界地区总览与地区细节两级改造方案"
    doc.core_properties.author = "HeroJourney 项目组"
    doc.core_properties.keywords = "Godot, 小地图, 世界地区总览, 地区细节, 蓝色高亮, 重构方案"

    add_cover(doc)
    add_section_1(doc)
    add_section_2(doc)
    add_section_3(doc)
    add_section_4(doc)
    add_section_5(doc)
    add_section_6(doc)
    add_section_7(doc)
    add_section_8(doc)


if __name__ == "__main__":
    build_document()
