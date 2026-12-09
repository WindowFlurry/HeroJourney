# NPC 正面设定图

《勇者之旅 · 赤冠之龙》主要 NPC 的像素正面设定图，仅含正面视图。

| 文件 | 角色 | 身份 |
|---|---|---|
| `npc_front_mira.png` | 米拉 | 白鹿镇 · 公会接待员 |
| `npc_front_gareth.png` | 加雷斯爵士 | 灰杉村 · 退役银誓骑士 · 引路人 |
| `npc_front_elaine.png` | 伊莲 | 失誓修道院 · 守墓修女 |
| `npc_front_all.png` | 总览 | 三名 NPC 横向对照 |

- 设计网格 48×64 px，单张 8× 显示，总览 6× 显示；与游戏内 Q 版角色比例一致。
- 单张包含正面立绘、配色表（hex）与四行设计要点。
- 奥托只在序章台词中被提及，没有场景模型，因此未出设定图。

源文件与 1× 透明底精灵位于 `pixel-art/npc_designs/`；
运行 `python build.py` 可重新生成全部设定图（Pillow + pixelstudio）。

## 游戏内实装

| 角色 | 游戏精灵 | 使用位置 |
|---|---|---|
| 米拉 | `graphics/characters/npc_mira.png`（48×48） | `scenes/maps/white_deer_town_overworld.tscn` |
| 加雷斯爵士 | `graphics/characters/npc_gareth.png`（48×48） | `scenes/maps/grayfir_village_overworld.tscn`、`scenes/prologue/gareth_house.tscn` |
| 伊莲 | `graphics/characters/npc_elaine_sheet.png`（128×48，4 帧，32×48/帧） | `scenes/monastery/monastery.gd` 护送 NPC |

实机截图见 `docs/visual/captures/npc_*_after.png`。实机精灵由
`pixel-art/npc_designs/build_game_sprites.py` 生成；与设定图共用同一套色板。
