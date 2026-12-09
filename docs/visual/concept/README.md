# HeroJourney 视觉概念图

## 灰杉村（已实现）

状态：**已实现（2026-12-05）**。设计图仍为概念稿；首入场景 `scenes/level/game.tscn` 已直接使用新地图，实机效果见 `docs/visual/captures/grayfir_first_entry.png`、`grayfir_after_*.png` 与 `grayfir_before_after.png`。碰撞、任务、存档逻辑未改。

| 文件 | 用途 |
| --- | --- |
| `archive/grayfir_village_concept_board.png` | 整村总览 + 编号标注 + 色板 + 光照预算 |
| `archive/grayfir_village_concept_overview.png` | 整村总览（1920×1080，无标注） |
| `archive/grayfir_village_concept_spawn.png` | 出生点实机视角（480×270 ×4） |
| `archive/grayfir_village_concept_plaza.png` | 丰收祭广场实机视角 |
| `archive/grayfir_village_concept_east.png` | 商店 / 东门实机视角 |
| `archive/grayfir_village_before_after.png` | 广场现状 / 概念同机位对比 |

完整说明：`docs/视觉美化_灰杉村概念.md`。

## 失誓修道院（已实装 · 扩大版）

**已实装（2026-12-06，最新版删除外墓园）**：地图 2700×1400；保留西侧回廊花园与东侧钟楼庭院；强制护送改为西侧 → 东侧；怪物密度、钟楼防守上限 12。旧存档未击败 Boss 也会补上护送。

- `abbey/abbey_expanded_overview.png`：扩大版总览（旧概念，仍画有已删除的南侧外墓园）
- `abbey/abbey_expanded_garden.png`：西侧回廊花园
- `abbey/abbey_expanded_bell.png`：东侧钟楼防守区
- 实机：`docs/visual/captures/abbey_*_after.png`；护送：`abbey_escort_start_after.png`、`abbey_escort_route_after.png`、`abbey_escort_mid_after.png`、`abbey_escort_failure_after.png`
- 护送模型：`escort_model_options.png`；实装模型为 A 提灯守墓修女
- 护送机制：120 步跟随、伊莲 100 血条、敌人同时攻击玩家与伊莲、伊莲死亡后自动重开
- 说明：`docs/视觉美化_失誓修道院概念.md`

## 101 / 神谕山谷

**已实现（2026-12-05）**。实机截图在 `docs/visual/captures/101_game_*.png`、`valley_game_*.png`、`archive/sacred_maps_before_after.png`、`sacred_after_sheet.png`。

- `archive/sacred_path_board.png`、`archive/sacred_path_overview.png`、`archive/sacred_path_gate.png`、`archive/sacred_path_stele.png`、`archive/sacred_path_north.png`
- `archive/sacred_valley_board.png`、`archive/sacred_valley_overview.png`、`archive/sacred_valley_south.png`、`archive/sacred_valley_stone.png`、`archive/sacred_valley_waterfall.png`
- 两张地图现状 / 概念对比：`archive/sacred_maps_before_after.png`
- 说明：`docs/视觉美化_101山径与神谕山谷概念.md`

## 110 灰鹿古道 / 白鹿镇（已实现）

**已完成（2026-12-05）**：110 阴天冷绿 + 歇脚处暖光；白鹿镇灰泥/石板/深木 + 白鹿泉；码头水湾 + 小船。实机截图 `docs/visual/captures/110_*_after.png`、`town_*_after.png`；实机对比 `110_before_after.png`、`white_deer_before_after.png`；验收四图 `110_after_sheet.png`、`white_deer_after_sheet.png`。

- 110：`archive/110_concept_board.png`、`archive/110_concept_overview.png`、`archive/110_concept_west.png`、`archive/110_concept_bridge.png`、`archive/110_concept_deer.png`、`archive/110_concept_east.png`
- 白鹿镇：`archive/white_deer_concept_board.png`、`archive/white_deer_concept_overview.png`、`archive/white_deer_concept_west.png`、`archive/white_deer_concept_plaza.png`、`archive/white_deer_concept_guild.png`、`archive/white_deer_concept_dock.png`
- 概念对比：`110_concept_compare.png`、`white_deer_concept_compare.png`
- 说明：`docs/视觉美化_110灰鹿古道与白鹿镇概念.md`

## 120 白桦径 / 130 失誓朝圣路 / 140 赤烬驿道（已实现）

**已完成（2026-12-06）**：120 加河流碰撞、130 完整修道院废墟入口、140 熔岩裂隙不可通过。实机截图 `docs/visual/captures/120_*_after.png`、`130_*_after.png`、`140_*_after.png`；实机对比 `*_before_after.png`；验收图 `*_after_sheet.png`。

- 120：`archive/120_concept_board.png`、`archive/120_concept_overview.png`、`archive/120_concept_south.png`、`archive/120_concept_bridge.png`、`archive/120_concept_north.png`
- 130：`archive/130_concept_board.png`、`archive/130_concept_overview.png`、`archive/130_concept_west.png`、`archive/130_concept_mid.png`、`archive/130_concept_east.png`
- 140：`archive/140_concept_board.png`、`archive/140_concept_overview.png`、`archive/140_concept_north.png`、`archive/140_concept_mid.png`、`archive/140_concept_south.png`
- 概念对比：`120_concept_compare.png`、`130_concept_compare.png`、`140_concept_compare.png`
- 说明：`docs/视觉美化_120_130_140道路概念.md`

## 灰杉村东门（已实现）

**已完成（2026-12-05）**：黄昏 + 龙火红光、木栅栏/门楼/两座望楼、清场开门、场边拒马与盾架。实机截图 `docs/visual/captures/east_gate_*_after.png`；现状 / 实机对比 `east_gate_before_after.png`；验收四图 `east_gate_after_sheet.png`。

- `archive/east_gate_concept_board.png`：总览 + 编号 + 色板 + 光照预算
- `archive/east_gate_concept_overview.png`：800×371 总览 ×2
- `archive/east_gate_concept_west.png`：西侧返回门
- `archive/east_gate_concept_arena.png`：守村战空场
- `archive/east_gate_concept_gate.png`：东门门楼 / 龙火红光
- `archive/east_gate_concept_gate_open.png`：清场后开门
- `east_gate_concept_compare.png`：现状 / 概念对比
- 说明：`docs/视觉美化_灰杉村东门概念.md`

实现文件：`scenes/prologue/east_gate.tscn`、`scenes/visual/east_gate_visuals.gd`、`scenes/visual/assets/east_gate/*`；未改 `east_gate.gd`、碰撞、波次、触发和存档。

## NPC 正面设定与实装（2026-12-09）

米拉、加雷斯爵士、伊莲的正面设计图与游戏内精灵已实装：

- 设定图：`docs/visual/concept/npc_front/`（单页 + 总览，48×64 设计网格）
- 实机精灵：`graphics/characters/npc_mira.png`、`npc_gareth.png`、`npc_elaine_sheet.png`
- 实机截图：`docs/visual/captures/npc_mira_after.png`（白鹿镇公会）、`npc_gareth_after.png`（灰杉村）、`npc_gareth_house_after.png`（加雷斯屋内）、`npc_elaine_after.png`（修道院护送）
- `quest_npc.gd` 新增 `sprite_texture` 导出字段，NPC 不再共用主角帧；NPC 精灵统一为主角尺度（0.75× → 1×），伊莲由 32×48@1.5× 改为同帧内的紧凑身形 @1×，名字/血条位置同步上移。
- 生成脚本：`pixel-art/npc_designs/build.py`（设定图）、`build_game_sprites.py`（实机精灵）。

## 目录整理

- 旧概念图统一归档到 `docs/visual/concept/archive/`；本文旧链接已加 `archive/`。
- 新修道院交付集中在 `docs/visual/concept/abbey/`，只有扩大版总览 + 3 区域。
- 概念图仍全部有文档或 README 引用；此前已清理重复/未引用的实机截图。

重新生成：

```cmd
python -I tools/visual/build_grayfir_concept.py
python -I tools/visual/build_grayfir_concept_board.py
python -I tools/visual/build_east_gate_concept.py
python -I tools/visual/build_east_gate_game_assets.py
python -I tools/visual/build_east_gate_board.py
python -I tools/visual/build_110_town_concepts.py
python -I tools/visual/build_110_white_deer_game_assets.py
python -I tools/visual/build_110_town_final_sheets.py
python -I tools/visual/build_route_trio_concepts.py
python -I tools/visual/build_route_trio_game_assets.py
python -I tools/visual/build_route_trio_final_sheets.py
python -I tools/visual/build_abbey_expanded_concept.py  # 旧概念，仍含已删除的南侧外墓园
```

概念图是设计 mockup：用现有素材 + 程序化色块拼出目标观感，最终实现会换正式素材并接入 Godot 光照、shader、粒子。
