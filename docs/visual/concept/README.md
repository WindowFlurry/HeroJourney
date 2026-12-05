# HeroJourney 视觉概念图

## 灰杉村（已实现）

状态：**已实现（2026-12-05）**。设计图仍为概念稿；首入场景 `scenes/level/game.tscn` 已直接使用新地图，实机效果见 `docs/visual/captures/grayfir_first_entry.png`、`grayfir_after_*.png` 与 `grayfir_before_after.png`。碰撞、任务、存档逻辑未改。

| 文件 | 用途 |
| --- | --- |
| `grayfir_village_concept_board.png` | 整村总览 + 编号标注 + 色板 + 光照预算 |
| `grayfir_village_concept_overview.png` | 整村总览（1920×1080，无标注） |
| `grayfir_village_concept_spawn.png` | 出生点实机视角（480×270 ×4） |
| `grayfir_village_concept_plaza.png` | 丰收祭广场实机视角 |
| `grayfir_village_concept_east.png` | 商店 / 东门实机视角 |
| `grayfir_village_before_after.png` | 广场现状 / 概念同机位对比 |

完整说明：`docs/视觉美化_灰杉村概念.md`。

## 101 / 神谕山谷

**已实现（2026-12-05）**。实机截图在 `docs/visual/captures/101_game_*.png`、`valley_game_*.png`、`sacred_maps_before_after.png`、`sacred_after_sheet.png`。

- `sacred_path_board.png`、`sacred_path_overview.png`、`sacred_path_gate.png`、`sacred_path_stele.png`、`sacred_path_north.png`
- `sacred_valley_board.png`、`sacred_valley_overview.png`、`sacred_valley_south.png`、`sacred_valley_stone.png`、`sacred_valley_waterfall.png`
- 两张地图现状 / 概念对比：`sacred_maps_before_after.png`
- 说明：`docs/视觉美化_101山径与神谕山谷概念.md`

## 110 灰鹿古道 / 白鹿镇（已实现）

**已完成（2026-12-05）**：110 阴天冷绿 + 歇脚处暖光；白鹿镇灰泥/石板/深木 + 白鹿泉；码头水湾 + 小船。实机截图 `docs/visual/captures/110_*_after.png`、`town_*_after.png`；实机对比 `110_before_after.png`、`white_deer_before_after.png`；验收四图 `110_after_sheet.png`、`white_deer_after_sheet.png`。

- 110：`110_concept_board.png`、`110_concept_overview.png`、`110_concept_west.png`、`110_concept_bridge.png`、`110_concept_deer.png`、`110_concept_east.png`
- 白鹿镇：`white_deer_concept_board.png`、`white_deer_concept_overview.png`、`white_deer_concept_west.png`、`white_deer_concept_plaza.png`、`white_deer_concept_guild.png`、`white_deer_concept_dock.png`
- 概念对比：`110_concept_compare.png`、`white_deer_concept_compare.png`
- 说明：`docs/视觉美化_110灰鹿古道与白鹿镇概念.md`

## 灰杉村东门（已实现）

**已完成（2026-12-05）**：黄昏 + 龙火红光、木栅栏/门楼/两座望楼、清场开门、场边拒马与盾架。实机截图 `docs/visual/captures/east_gate_*_after.png`；现状 / 实机对比 `east_gate_before_after.png`；验收四图 `east_gate_after_sheet.png`。

- `east_gate_concept_board.png`：总览 + 编号 + 色板 + 光照预算
- `east_gate_concept_overview.png`：800×371 总览 ×2
- `east_gate_concept_west.png`：西侧返回门
- `east_gate_concept_arena.png`：守村战空场
- `east_gate_concept_gate.png`：东门门楼 / 龙火红光
- `east_gate_concept_gate_open.png`：清场后开门
- `east_gate_concept_compare.png`：现状 / 概念对比
- 说明：`docs/视觉美化_灰杉村东门概念.md`

实现文件：`scenes/prologue/east_gate.tscn`、`scenes/visual/east_gate_visuals.gd`、`scenes/visual/assets/east_gate/*`；未改 `east_gate.gd`、碰撞、波次、触发和存档。

## 目录整理

- 概念图全部保留，均被文档或 README 引用；没有发现未引用的孤儿概念图。
- 已删除 `docs/visual/captures/` 中的重复/未引用截图：`valley_three_south.png`、`valley_three_title.png`、`village_before_west.png`。
- 东门为新增设计，其他地图的概念图未改动。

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
```

概念图是设计 mockup：用现有素材 + 程序化色块拼出目标观感，最终实现会换正式素材并接入 Godot 光照、shader、粒子。
