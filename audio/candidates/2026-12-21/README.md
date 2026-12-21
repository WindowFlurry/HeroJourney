# 候选音效验收包 · 2026-12-21

本目录是从 OpenGameArt 搜索、筛选并统一整理的游戏音效候选，尚未接入游戏播放逻辑。

## 使用与格式

- 全部候选已统一转换为 **44.1kHz / 16-bit / 单声道 WAV**，峰值归一化到约 -1 dBFS，首尾加 1ms 防爆音淡入淡出，便于直接横向试听与后续接入。

- 原始来源文件名、作者、许可证见下表；`audio/candidates/2026-12-21/.gdignore` 使 Godot 暂不导入候选目录。

- 试听入口：用浏览器打开同目录 `audition.html`。

- `★` 表示按来源命名/时长/频谱特征筛选出的优先候选；最终听感请以人工试听为准。


## 许可证摘要

- CC0：可商用、无需署名（HaelDB 为 CC0/OGA-BY 双许可，本表按 CC0 使用；Fantozzi、TinyWorlds、rubberduck、liujiajun、Ogrebane、EmoPreben、qubodup、Exewin 均为 CC0）。

- CC-BY：需保留署名——leohpaz（12 Player Movement SFX，CC-BY 3.0/4.0）、Michel Baradari（怪物/人类疼痛死亡音，CC-BY 3.0）。

- 如果最终只选 CC0，可避开表中标有 CC-BY 的行。


## 候选清单

### 玩家脚步 · 皮革软步（HaelDB 4 变体）

| 候选 | 文件 | 时长 | 来源 / 作者 | 许可证 | 说明 |
| --- | --- | ---: | --- | --- | --- |
| ★ 皮革步 1 | `footsteps/soft_leather/step_leather_1.wav` | 0.25s | Footsteps Leather, Cloth, Armor / HaelDB ([来源](https://opengameart.org/content/footsteps-leather-cloth-armor)) | CC0 (dual OGA-BY 3.0) | 0.25s 皮革轻步，最接近硬边像素奇幻的默认草地/土路脚步。 |
| ★ 皮革步 2 | `footsteps/soft_leather/step_leather_2.wav` | 0.19s | Footsteps Leather, Cloth, Armor / HaelDB ([来源](https://opengameart.org/content/footsteps-leather-cloth-armor)) | CC0 (dual OGA-BY 3.0) | 0.19s 更短促的皮革步。 |
| 皮革步 3 | `footsteps/soft_leather/step_leather_3.wav` | 0.25s | Footsteps Leather, Cloth, Armor / HaelDB ([来源](https://opengameart.org/content/footsteps-leather-cloth-armor)) | CC0 (dual OGA-BY 3.0) | 0.25s 皮革步，纹理与 1 略不同。 |
| 皮革步 4 | `footsteps/soft_leather/step_leather_4.wav` | 0.25s | Footsteps Leather, Cloth, Armor / HaelDB ([来源](https://opengameart.org/content/footsteps-leather-cloth-armor)) | CC0 (dual OGA-BY 3.0) | 0.25s 皮革步，适合与 1-3 组成随机池。 |

### 玩家脚步 · 布靴轻步（HaelDB 4 变体）

| 候选 | 文件 | 时长 | 来源 / 作者 | 许可证 | 说明 |
| --- | --- | ---: | --- | --- | --- |
| 布靴步 1 | `footsteps/soft_cloth/step_cloth_1.wav` | 0.25s | Footsteps Leather, Cloth, Armor / HaelDB ([来源](https://opengameart.org/content/footsteps-leather-cloth-armor)) | CC0 (dual OGA-BY 3.0) | 轻、软、音量更低，适合室内或轻装角色。 |
| 布靴步 2 | `footsteps/soft_cloth/step_cloth_2.wav` | 0.25s | Footsteps Leather, Cloth, Armor / HaelDB ([来源](https://opengameart.org/content/footsteps-leather-cloth-armor)) | CC0 (dual OGA-BY 3.0) | 轻布步变体。 |
| 布靴步 3 | `footsteps/soft_cloth/step_cloth_3.wav` | 0.25s | Footsteps Leather, Cloth, Armor / HaelDB ([来源](https://opengameart.org/content/footsteps-leather-cloth-armor)) | CC0 (dual OGA-BY 3.0) | 轻布步变体。 |
| 布靴步 4 | `footsteps/soft_cloth/step_cloth_4.wav` | 0.19s | Footsteps Leather, Cloth, Armor / HaelDB ([来源](https://opengameart.org/content/footsteps-leather-cloth-armor)) | CC0 (dual OGA-BY 3.0) | 0.19s 最短布步变体。 |

### 玩家脚步 · 草地 / 土路 / 落叶

| 候选 | 文件 | 时长 | 来源 / 作者 | 许可证 | 说明 |
| --- | --- | ---: | --- | --- | --- |
| ★ 草土 1 | `footsteps/grass_dirt/step_grass_sand_L1.wav` | 0.44s | Fantozzi's Footsteps (Grass/Sand & Stone) / Fantozzi ([来源](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone)) | CC0 | 0.44s 真实沙土脚步（左脚 1）。 |
| 草土 2 | `footsteps/grass_dirt/step_grass_sand_L2.wav` | 0.32s | Fantozzi's Footsteps (Grass/Sand & Stone) / Fantozzi ([来源](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone)) | CC0 | 0.32s 真实沙土脚步（左脚 2）。 |
| 草土 3 | `footsteps/grass_dirt/step_grass_sand_R3.wav` | 0.33s | Fantozzi's Footsteps (Grass/Sand & Stone) / Fantozzi ([来源](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone)) | CC0 | 0.33s 真实沙土脚步（右脚 3）。 |
| 草土 4 · 游戏感 | `footsteps/grass_dirt/step_grass_game_03.wav` | 0.67s | 12 Player Movement SFX / leohpaz ([来源](https://opengameart.org/content/12-player-movement-sfx)) | CC-BY 3.0 / CC-BY 4.0 | 0.67s 游戏风格草地脚步；比真实录音更有“游戏音效”感，需署名 leohpaz。 |
| 落叶 1 | `footsteps/grass_dirt/step_leaves_01.wav` | 0.39s | Different steps on wood, stone, leaves, gravel and mud / TinyWorlds ([来源](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud)) | CC0 | 0.39s 落叶/林地软步，适合白桦林。 |

### 玩家脚步 · 石板 / 硬地

| 候选 | 文件 | 时长 | 来源 / 作者 | 许可证 | 说明 |
| --- | --- | ---: | --- | --- | --- |
| ★ 石板 1 | `footsteps/stone/step_stone_L1.wav` | 0.37s | Fantozzi's Footsteps (Grass/Sand & Stone) / Fantozzi ([来源](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone)) | CC0 | 0.37s 真实石材脚步（左脚 1）。 |
| 石板 2 | `footsteps/stone/step_stone_L2.wav` | 0.33s | Fantozzi's Footsteps (Grass/Sand & Stone) / Fantozzi ([来源](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone)) | CC0 | 0.33s 真实石材脚步（左脚 2）。 |
| 石板 3 | `footsteps/stone/step_stone_R1.wav` | 0.36s | Fantozzi's Footsteps (Grass/Sand & Stone) / Fantozzi ([来源](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone)) | CC0 | 0.36s 真实石材脚步（右脚 1）。 |
| 石板 4 | `footsteps/stone/step_stone_01.wav` | 0.29s | Different steps on wood, stone, leaves, gravel and mud / TinyWorlds ([来源](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud)) | CC0 | 0.29s 更轻的石板单步。 |
| 石板 5 · 游戏感 | `footsteps/stone/step_rock_game_02.wav` | 0.67s | 12 Player Movement SFX / leohpaz ([来源](https://opengameart.org/content/12-player-movement-sfx)) | CC-BY 3.0 / CC-BY 4.0 | 0.67s 游戏风格硬地脚步，需署名 leohpaz。 |

### 玩家脚步 · 木板 / 室内

| 候选 | 文件 | 时长 | 来源 / 作者 | 许可证 | 说明 |
| --- | --- | ---: | --- | --- | --- |
| ★ 木板 1 | `footsteps/wood/step_wood_01.wav` | 0.24s | Different steps on wood, stone, leaves, gravel and mud / TinyWorlds ([来源](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud)) | CC0 | 0.25s 木板单步，偏低沉。 |
| 木板 2 | `footsteps/wood/step_wood_02.wav` | 0.24s | Different steps on wood, stone, leaves, gravel and mud / TinyWorlds ([来源](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud)) | CC0 | 0.25s 木板单步变体。 |
| ★ 木板 3 | `footsteps/wood/step_wood_03.wav` | 0.32s | Different steps on wood, stone, leaves, gravel and mud / TinyWorlds ([来源](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud)) | CC0 | 0.32s 木板单步，更清晰。 |
| 木板 4 · 游戏感 | `footsteps/wood/step_wood_game_03.wav` | 0.67s | 12 Player Movement SFX / leohpaz ([来源](https://opengameart.org/content/12-player-movement-sfx)) | CC-BY 3.0 / CC-BY 4.0 | 0.67s 游戏风格木质脚步，需署名 leohpaz。 |

### 玩家脚步 · 泥地 / 浅水

| 候选 | 文件 | 时长 | 来源 / 作者 | 许可证 | 说明 |
| --- | --- | ---: | --- | --- | --- |
| ★ 泥水 1 | `footsteps/mud_water/step_mud_02.wav` | 0.26s | Different steps on wood, stone, leaves, gravel and mud / TinyWorlds ([来源](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud)) | CC0 | 0.26s 短泥地单步。 |
| ★ 泥水 2 | `footsteps/mud_water/step_mud_06.wav` | 0.28s | 25 CC0 mud sfx / rubberduck ([来源](https://opengameart.org/content/25-cc0-mud-sfx)) | CC0 | 0.28s 泥水/湿地短步。 |
| 泥水 3 | `footsteps/mud_water/step_mud_11.wav` | 0.23s | 25 CC0 mud sfx / rubberduck ([来源](https://opengameart.org/content/25-cc0-mud-sfx)) | CC0 | 0.23s 短促踩泥。 |
| 泥水 4 | `footsteps/mud_water/step_mud_24.wav` | 0.19s | 25 CC0 mud sfx / rubberduck ([来源](https://opengameart.org/content/25-cc0-mud-sfx)) | CC0 | 0.19s 最短踩泥变体。 |
| 浅水 1 · 游戏感 | `footsteps/mud_water/step_water_game_02.wav` | 0.67s | 12 Player Movement SFX / leohpaz ([来源](https://opengameart.org/content/12-player-movement-sfx)) | CC-BY 3.0 / CC-BY 4.0 | 0.67s 游戏风格浅水脚步，需署名 leohpaz。 |

### 敌人攻击预警（普通怪/精英怪）

| 候选 | 文件 | 时长 | 来源 / 作者 | 许可证 | 说明 |
| --- | --- | ---: | --- | --- | --- |
| ★ 预警 1 · 短促举刃 | `enemy_telegraph/enemy_warn_01_blade_up.wav` | 0.12s | 95 SFX Pack - Beats Warrior Nian / liujiajun ([来源](https://opengameart.org/content/95-sfx-pack-beats-warrior-nian)) | CC0 | 0.115s 极短金属/举刃提示，适合快攻小怪起手。 |
| ★ 预警 2 · 短促剑鸣 | `enemy_telegraph/enemy_warn_02_sword_notice.wav` | 0.12s | 95 SFX Pack - Beats Warrior Nian / liujiajun ([来源](https://opengameart.org/content/95-sfx-pack-beats-warrior-nian)) | CC0 | 0.115s 短促金属提示声，干净利落。 |
| 预警 3 · 激怒短音 | `enemy_telegraph/enemy_warn_03_anger.wav` | 0.12s | 95 SFX Pack - Beats Warrior Nian / liujiajun ([来源](https://opengameart.org/content/95-sfx-pack-beats-warrior-nian)) | CC0 | 0.115s 短促激怒起手提示。 |
| 预警 4 · 蓄力前摇 | `enemy_telegraph/enemy_warn_04_pre_shoot.wav` | 1.05s | 95 SFX Pack - Beats Warrior Nian / liujiajun ([来源](https://opengameart.org/content/95-sfx-pack-beats-warrior-nian)) | CC0 | 1.05s 较长蓄力/射击前摇，适合精英或重击怪。 |
| 预警 5 · 怪物低吼 A | `enemy_telegraph/enemy_warn_05_grunt.wav` | 0.61s | 80 CC0 creature SFX / rubberduck ([来源](https://opengameart.org/content/80-cc0-creature-sfx)) | CC0 | 0.61s 怪物短吼，比纯音效更有机。 |
| 预警 6 · 怪物低吼 B | `enemy_telegraph/enemy_warn_06_monster_05.wav` | 0.43s | 80 CC0 creature SFX / rubberduck ([来源](https://opengameart.org/content/80-cc0-creature-sfx)) | CC0 | 0.43s 短怪物叫声。 |
| 预警 7 · 兽人短吼 | `enemy_telegraph/enemy_warn_07_ogre_3.wav` | 0.34s | Monster Sound Effects Pack / Ogrebane ([来源](https://opengameart.org/content/monster-sound-effects-pack)) | CC0 | 0.34s 低沉短吼（来源文件名未细分用途）。 |
| 预警 8 · 怪物短哮 | `enemy_telegraph/enemy_warn_08_monster_8.wav` | 0.28s | Monster Sound Pack, Volume 1/2 / Ogrebane ([来源](https://opengameart.org/content/monster-sound-pack-volume-1)) | CC0 | 0.28s 短促怪物低哮。 |

### Boss 攻击预警（Boss 技能前摇）

| 候选 | 文件 | 时长 | 来源 / 作者 | 许可证 | 说明 |
| --- | --- | ---: | --- | --- | --- |
| ★ Boss 预警 1 · 基础前摇 | `boss_telegraph/boss_warn_01_base_prehit.wav` | 0.54s | 95 SFX Pack - Beats Warrior Nian / liujiajun ([来源](https://opengameart.org/content/95-sfx-pack-beats-warrior-nian)) | CC0 | 0.54s Boss 通用预备提示，低频为主。 |
| ★ Boss 预警 2 · 前摇 A | `boss_telegraph/boss_warn_02_prehit.wav` | 0.38s | 95 SFX Pack - Beats Warrior Nian / liujiajun ([来源](https://opengameart.org/content/95-sfx-pack-beats-warrior-nian)) | CC0 | 0.38s 更亮一点的 Boss 前摇提示。 |
| Boss 预警 3 · 前摇 B | `boss_telegraph/boss_warn_03_prehit_alt.wav` | 0.41s | 95 SFX Pack - Beats Warrior Nian / liujiajun ([来源](https://opengameart.org/content/95-sfx-pack-beats-warrior-nian)) | CC0 | 0.41s 前摇变体，峰值更突出。 |
| Boss 预警 4 · 低沉前摇 | `boss_telegraph/boss_warn_04_prehit_low.wav` | 0.38s | 95 SFX Pack - Beats Warrior Nian / liujiajun ([来源](https://opengameart.org/content/95-sfx-pack-beats-warrior-nian)) | CC0 | 0.38s 低频 Boss 前摇变体。 |
| Boss 预警 5 · 巨兽咆哮 | `boss_telegraph/boss_warn_05_roar.wav` | 0.90s | 80 CC0 creature SFX / rubberduck ([来源](https://opengameart.org/content/80-cc0-creature-sfx)) | CC0 | 0.90s 较长咆哮，适合野性/巨兽型 Boss。 |
| Boss 预警 6 · 怪物长吼 | `boss_telegraph/boss_warn_06_monster_07.wav` | 1.13s | 80 CC0 creature SFX / rubberduck ([来源](https://opengameart.org/content/80-cc0-creature-sfx)) | CC0 | 1.13s 低沉长吼，适合二阶段或大招。 |
| Boss 预警 7 · 兽人长吼 | `boss_telegraph/boss_warn_07_ogre_8.wav` | 0.94s | Monster Sound Effects Pack / Ogrebane ([来源](https://opengameart.org/content/monster-sound-effects-pack)) | CC0 | 0.94s 低沉兽吼变体。 |
| Boss 预警 8 · 长蓄力 | `boss_telegraph/boss_warn_08_charging.wav` | 2.58s | 95 SFX Pack - Beats Warrior Nian / liujiajun ([来源](https://opengameart.org/content/95-sfx-pack-beats-warrior-nian)) | CC0 | 2.58s 长蓄力，适合需要持续数秒的 Boss 大招。 |

### 玩家受击

| 候选 | 文件 | 时长 | 来源 / 作者 | 许可证 | 说明 |
| --- | --- | ---: | --- | --- | --- |
| ★ 受击 1 · 短促游戏音 | `player_hurt/player_hurt_01_damaged.wav` | 0.16s | 95 SFX Pack - Beats Warrior Nian / liujiajun ([来源](https://opengameart.org/content/95-sfx-pack-beats-warrior-nian)) | CC0 | 0.162s 短促受击音，最贴近当前游戏节奏。 |
| 受击 2 · 闷哼 | `player_hurt/player_hurt_02_hurgh.wav` | 0.57s | Pain sounds by EmoPreben / EmoPreben ([来源](https://opengameart.org/content/pain-sounds-by-emopreben)) | CC0 | 0.57s 男性闷哼。 |
| 受击 3 · 短痛呼 | `player_hurt/player_hurt_03_arrrch.wav` | 0.50s | Pain sounds by EmoPreben / EmoPreben ([来源](https://opengameart.org/content/pain-sounds-by-emopreben)) | CC0 | 0.50s 男性痛呼。 |
| 受击 4 · 低哼 | `player_hurt/player_hurt_04_urggh.wav` | 0.57s | Pain sounds by EmoPreben / EmoPreben ([来源](https://opengameart.org/content/pain-sounds-by-emopreben)) | CC0 | 0.57s 较低沉的痛哼。 |
| ★ 受击 5 · 短促轻哼 | `player_hurt/player_hurt_05_slight_11.wav` | 0.33s | 15 vocal male strain/hurt/pain/jump sounds / qubodup ([来源](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds)) | CC0 | 0.33s 短促男声（来源只标 strain/hurt/pain/jump）。 |
| 受击 6 · 短促痛呼 | `player_hurt/player_hurt_06_slight_12.wav` | 0.38s | 15 vocal male strain/hurt/pain/jump sounds / qubodup ([来源](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds)) | CC0 | 0.38s 另一条短促男声。 |
| 受击 7 · 写实痛呼 A | `player_hurt/player_hurt_07_baradari_pain6.wav` | 0.52s | 11 male human pain/death sounds / Michel Baradari ([来源](https://opengameart.org/content/11-male-human-paindeath-sounds)) | CC-BY 3.0 | 0.52s 写实男性痛呼（CC-BY，需署名 Michel Baradari）。 |
| 受击 8 · 写实痛呼 B | `player_hurt/player_hurt_08_baradari_painh.wav` | 0.49s | 11 male human pain/death sounds / Michel Baradari ([来源](https://opengameart.org/content/11-male-human-paindeath-sounds)) | CC-BY 3.0 | 0.49s 另一条写实痛呼（CC-BY，需署名 Michel Baradari）。 |

### 怪物死亡

| 候选 | 文件 | 时长 | 来源 / 作者 | 许可证 | 说明 |
| --- | --- | ---: | --- | --- | --- |
| ★ 死亡 1 · 低沉终结 | `monster_death/monster_death_01_deathd.wav` | 0.74s | 15 monster grunt/pain/death sounds / Michel Baradari ([来源](https://opengameart.org/content/15-monster-gruntpaindeath-sounds)) | CC-BY 3.0 | 0.74s 怪物死亡声 d（CC-BY 3.0，需署名 Michel Baradari）。 |
| ★ 死亡 2 · 中型怪 | `monster_death/monster_death_02_deathe.wav` | 0.83s | 15 monster grunt/pain/death sounds / Michel Baradari ([来源](https://opengameart.org/content/15-monster-gruntpaindeath-sounds)) | CC-BY 3.0 | 0.83s 怪物死亡声 e（CC-BY 3.0）。 |
| 死亡 3 · 短促怪 | `monster_death/monster_death_03_deaths.wav` | 0.63s | 15 monster grunt/pain/death sounds / Michel Baradari ([来源](https://opengameart.org/content/15-monster-gruntpaindeath-sounds)) | CC-BY 3.0 | 0.63s 较短促的怪物死亡声 s（CC-BY 3.0）。 |
| 死亡 4 · 大型怪 | `monster_death/monster_death_04_deathb.wav` | 1.24s | 15 monster grunt/pain/death sounds / Michel Baradari ([来源](https://opengameart.org/content/15-monster-gruntpaindeath-sounds)) | CC-BY 3.0 | 1.24s 更长更低的死亡声 b（CC-BY 3.0）。 |
| 死亡 5 · 尖叫 | `monster_death/monster_death_05_scream.wav` | 0.96s | 80 CC0 creature SFX / rubberduck ([来源](https://opengameart.org/content/80-cc0-creature-sfx)) | CC0 | 0.96s 高能尖叫，适合被击败时突然死亡。 |
| 死亡 6 · 低沉倒地 | `monster_death/monster_death_06_monster_04.wav` | 1.28s | 80 CC0 creature SFX / rubberduck ([来源](https://opengameart.org/content/80-cc0-creature-sfx)) | CC0 | 1.28s 低频怪物死亡/呻吟。 |
| 死亡 7 · 幽魂消散 | `monster_death/monster_death_07_ghost_gone.wav` | 1.50s | 95 SFX Pack - Beats Warrior Nian / liujiajun ([来源](https://opengameart.org/content/95-sfx-pack-beats-warrior-nian)) | CC0 | 1.50s 低沉消散，适合幽灵/法术类怪物。 |
| 死亡 8 · 复古倒地 | `monster_death/monster_death_08_exewin_8.wav` | 0.80s | Death sounds / Exewin ([来源](https://opengameart.org/content/death-sounds-0)) | CC0 | 0.80s 复古游戏风死亡音（原始音量很小，已归一化）。 |

## 来源页

- [Footsteps Leather, Cloth, Armor](https://opengameart.org/content/footsteps-leather-cloth-armor) — HaelDB，CC0 (dual OGA-BY 3.0)
- [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone) — Fantozzi，CC0
- [12 Player Movement SFX](https://opengameart.org/content/12-player-movement-sfx) — leohpaz，CC-BY 3.0 / CC-BY 4.0
- [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud) — TinyWorlds，CC0
- [25 CC0 mud sfx](https://opengameart.org/content/25-cc0-mud-sfx) — rubberduck，CC0
- [95 SFX Pack - Beats Warrior Nian](https://opengameart.org/content/95-sfx-pack-beats-warrior-nian) — liujiajun，CC0
- [80 CC0 creature SFX](https://opengameart.org/content/80-cc0-creature-sfx) — rubberduck，CC0
- [Monster Sound Effects Pack](https://opengameart.org/content/monster-sound-effects-pack) — Ogrebane，CC0
- [Monster Sound Pack, Volume 1/2](https://opengameart.org/content/monster-sound-pack-volume-1) — Ogrebane，CC0
- [Pain sounds by EmoPreben](https://opengameart.org/content/pain-sounds-by-emopreben) — EmoPreben，CC0
- [15 vocal male strain/hurt/pain/jump sounds](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds) — qubodup，CC0
- [11 male human pain/death sounds](https://opengameart.org/content/11-male-human-paindeath-sounds) — Michel Baradari，CC-BY 3.0
- [15 monster grunt/pain/death sounds](https://opengameart.org/content/15-monster-gruntpaindeath-sounds) — Michel Baradari，CC-BY 3.0
- [Death sounds](https://opengameart.org/content/death-sounds-0) — Exewin，CC0
