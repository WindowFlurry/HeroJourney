# 怪物像素美术规范 v1.0

适用范围：《勇者之旅》全部野外怪物、精英与首领。风格定位：低分辨率硬边像素 + Q 版恐怖 + 冷幽默；看起来可爱，气质有点坏，从不血腥。

## 1. 造型语言

- **尺寸**：普通怪约 24–32px 高；精英可到 36px；首领单独定高。
- **像素质感**：硬边像素，不抗锯齿；一根线就是一根线，边缘不羽化、不模糊。
- **比例**：大头小身、四肢短粗、重心低；头占整体高度的 1/3–1/2。
- **轮廓优先**：剪影先出奇形（圆、三角、方正、多足），缩小到一个色块也能认出是谁。
- **眼睛是风格焦点**：又大又圆、白底黑瞳；常用一只大眼睛表现呆或凶。
- **气质**：狡黠、迷糊、坏笑优先；惊悚感靠眼神和造型，不靠伤口、残肢、血液。

## 2. 色彩与光影

- **用色数量**：普通怪每只 4–8 色 = 1 主色 + 1 暗部 + 1 高光 + 1–2 点缀色。
- **色系语义**：
  - 暖色（橙、红、黄）= 危险、近战。
  - 冷色（蓝、紫、绿）= 魔法、中毒、远程。
- **描边**：用主色的深色版，不用纯黑。
- **体积**：只做亮、中、暗三档；高光只点一两个像素。
- **首领例外**：Boss 才允许复杂配色，才允许发光描边和半透明特效。

## 3. 分区配色映射

| 区域 | 怪物 | 色系 | 定位 |
|---|---|---|---|
| 灰杉村 / 灰鹿道 | 麦田空壳 straw_effigy | 暖：麦秆黄、棕 | 近战 |
| 灰杉村 / 灰鹿道 | 灰羽啄食者 ash_feather | 中性：炭灰 | 远程 |
| 灰杉村 / 灰鹿道 | 幼杉魔 sapling_wretch | 冷：杉绿、树皮褐 | 近战 |
| 灰杉村 / 灰鹿道 | 老杉桩 greyfir_stump | 暖：焦褐、苔绿 | 精英 |
| 101 神谕山径 | 迷途朝圣者 lost_pilgrim | 中性：土灰 | 近战 |
| 101 神谕山径 | 许愿灯蛾 votive_moth | 冷：灰紫、米白 | 远程 |
| 101 神谕山径 | 石径守卫 waystone_warden | 中性：灰石、苔绿 | 精英 |
| 神谕山谷 | 古石阵傀儡 menhir_golem | 中性：灰石、橙符文 | 精英 |
| 神谕山谷 | 瀑布水精 cascade_naiad | 冷：青蓝 | 远程 |
| 神谕山谷 | 无面侍从 faceless_acolyte | 冷：灰白、紫 | 远程 |
| 神谕山谷 | 盲眼神谕 blind_oracle | 首领：灰岩、暗金、裂纹微光 | 首领 |
| 白桦林地 | 桦皮猎手 bark_hunter | 暖：桦白、褐棕 | 近战 |
| 白桦林地 | 猎场猎犬 gamehound | 暖：灰褐 | 近战 |
| 白桦林地 | 陷阱藤 snare_bramble | 冷：深绿、枯棕 | 固定 |
| 白桦林地 | 渡口绞藻 ferry_strangler | 冷：暗绿 | 精英 |
| 失誓修道院 | 背誓修士 oathbroken_monk | 中性：灰褐 | 近战 |
| 失誓修道院 | 钟楼敲钟人 bell_ringer | 中性：暗灰、铜绿 | 远程 |
| 失誓修道院 | 墓园哀悼者 mourner | 冷：墨黑、灰紫 | 精英 |
| 失誓修道院 | 依旧守誓者 still_sworn | 中性：锈铁灰 | 精英 |
| 失誓修道院 | 无誓主教 unsworn_abbot | 首领：黑灰、暗金 | 首领 |
| 赤烬海岸 | 熔渣蜥 slag_skink | 暖：炭黑、熔岩橙 | 近战 |
| 赤烬海岸 | 龙焰矿工 dragonfire_digger | 暖：煤灰棕、骨白 | 近战 |
| 赤烬海岸 | 烬羽隼 cinder_falcon | 暖：焦黑、烬橙 | 远程 |
| 赤烬海岸 | 灯塔守夜人 vigil | 中性：暗褐、灯黄 | 精英 |
| 烬冠岛 | 龙骨拾荒者 bone_gleaner | 中性：骨白、暗褐 | 近战 |
| 烬冠岛 | 熔岩桥巨蜥 lava_span_basilisk | 暖：炭黑、熔岩橙 | 精英 |
| 烬冠岛 | 烬冠 ember_crown | 首领：焦黑、烬橙、暗金 | 首领 |

## 4. D&D 原型映射（第三版立绘）

第三版正视图存放 `graphics/enemies/front_view_dnd/`，原型取自 D&D SRD 通用怪物，背景与命名做本地化，不照搬专有设定。

| 文件名 | 本地名称 | D&D 通用原型 | 定位 |
|---|---|---|---|
| straw_effigy | 麦田空壳 | 哥布林稻草人 | 近战 |
| ash_feather | 灰羽啄食者 | 吸血蝠 Stirge | 远程 |
| sapling_wretch | 幼杉魔 | 巨鼠 Giant Rat | 近战 |
| greyfir_stump | 老杉桩 | 狗头人 Kobold 守卫 | 精英 |
| lost_pilgrim | 迷途朝圣者 | 侍僧/邪教徒 Acolyte/Cultist | 近战 |
| votive_moth | 许愿灯蛾 | 仙灵 Sprite/Pixie | 远程 |
| waystone_warden | 石径守卫 | 石像鬼 Gargoyle | 精英 |
| menhir_golem | 古石阵傀儡 | 石魔像 Stone Golem | 精英 |
| cascade_naiad | 瀑布水精 | 水元素 Water Elemental | 远程 |
| faceless_acolyte | 无面侍从 | 幽影侍僧 Shadow Acolyte | 远程 |
| blind_oracle | 盲眼神谕 | 斯芬克斯 Sphinx | 首领 |
| bark_hunter | 桦皮猎手 | 地精游侠 Hobgoblin Ranger | 近战 |
| gamehound | 猎场猎犬 | 战狼 War Wolf | 近战 |
| snare_bramble | 陷阱藤 | 蛛化捕网怪 Ettercap | 固定 |
| ferry_strangler | 渡口绞藻 | 沼泽腐殖怪 Bog Blight | 精英 |
| oathbroken_monk | 背誓修士 | 背誓邪教徒 Broken-Oath Cultist | 近战 |
| bell_ringer | 钟楼敲钟人 | 幽魂 Ghost | 远程 |
| mourner | 墓园哀悼者 | 食尸鬼 Ghoul | 精英 |
| still_sworn | 依旧守誓者 | 骷髅战士 Skeleton Warrior | 精英 |
| unsworn_abbot | 无誓主教 | 吸血鬼侍从主教 Vampire Spawn Priest | 首领 |
| slag_skink | 熔渣蜥 | 熔渣熔精 Magma Mephit | 近战 |
| dragonfire_digger | 龙焰矿工 | 狗头人工匠 Kobold Miner | 近战 |
| cinder_falcon | 烬羽隼 | 火熔精 Fire Mephit | 远程 |
| vigil | 灯塔守夜人 | 尸妖 Wight | 精英 |
| bone_gleaner | 龙骨拾荒者 | 龙兽拾荒 Wyrmling Scavenger | 近战 |
| lava_span_basilisk | 熔岩桥巨蜥 | 石化蜥蜴 Basilisk | 精英 |
| ember_crown | 烬冠 | 红龙 Red Dragon | 首领 |

## 5. 定稿与目录现状

- **正式立绘**：`graphics/enemies/final/`，35 张低分辨率 PNG（RGBA、透明底；区域专属 27 + 道路通用 8）。
  - 普通怪（近战/远程/固定）：高 32px；精英：高 36px；首领：高 48px；四周留 2px 透明边。
  - 8 倍放大复核预览在 `graphics/enemies/final/preview/`；总览图 `docs/enemy_final_contact_sheet.png`。
- **高分辨率源稿**：区域怪 `graphics/enemies/front_view_dnd/`，道路通用怪 `graphics/enemies/front_view_road/`，供后续补动画帧时回取，不直接进游戏。
- **旧版草稿**：v1 手绘稿、v2 Q 版稿、px32 试点已归档到 `graphics/enemies/_archive/`，不再使用。
- 定稿脚本：`docs/tools/finalize_monsters.py`，改角色档位或目标高后可重跑。

### 待人工补点的薄弱项

最近邻缩放后个别怪物面部眼睛偏糊，接入前建议手补一两个像素的眼白/瞳孔：
`straw_effigy`、`menhir_golem`、`oathbroken_monk`、`mourner`、`cinder_falcon`。

## 6. 落地流程

1. 概念稿按规范生成（硬边像素、Q 版比例、限定色板）。
2. 最近邻缩放到目标帧高（普通 32 / 精英 36 / 首领 48px，保留透明通道），不做平滑缩放。
3. 接入 `enemy.gd` 前补行走 / 攻击 / 受击动画帧；三档类型沿用现有 MELEE / RANGED / ELITE。
4. 命名沿用英文小写蛇形，贴图存放 `graphics/enemies/`。
