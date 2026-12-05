# 灰杉村视觉概念图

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

重新生成：

```cmd
python -I tools/visual/build_grayfir_concept.py
python -I tools/visual/build_grayfir_concept_board.py
```

概念图是设计 mockup：用现有素材 + 程序化色块拼出目标观感，最终实现会换正式素材并接入 Godot 光照、shader、粒子。
