# HeroJourney 音频重做：现状审计与设计方案

> 状态：Step 1 草案，等待确认。本文只做审计与设计，**尚未修改任何游戏代码、场景或音频素材**。
> 日期：2026-12-07
> 依据：当前代码、`docs/视觉美化总体方案.md` 区域氛围表、`docs/项目记忆_HeroJourney.md`。
> 使用技能：`godot-audio`、`audio-design`、`building-era-authentic-game-audio`。
> `earshot` 未安装（系统里没有 `earshot` 和 `ffmpeg`），按你的要求本阶段跳过，不阻塞。

---

## 0. 结论摘要

1. **运行时 `SFX` bus 其实是存在的**，不是“所有声音都落在 Master”。`globals/settings.gd` 是第二个 autoload，`_ready()` 里的 `_ensure_sfx_bus()` 会在 `Sfx` autoload 之前创建 `SFX`。实测 headless 场景的 bus 列表是 `["Master", "SFX"]`，`AudioStreamPlayer.bus = "SFX"` 也能读回 `SFX`。
2. **但 `default_bus_layout.tres` 确实不存在**。所以：
   - 编辑器 Audio 面板里只有 Master；
   - 技能自带的静态 bus 检查脚本报 5 处 `SFX` 未定义并退出 1；
   - `Music` / `Ambience` / `UI` / `Warning` 这些 bus 完全不存在。
   这仍然是必须先修的 P0：把 bus 布局固化成资源文件，不再依赖运行时补 bus。
3. **BGM 系统是空的**。`audio/music.mp3` 长 63.31 秒、`loop=false`，全工程没有任何代码引用它。主菜单、世界地图、所有区域、所有 Boss 战都没有音乐。
4. **106 个 `Sfx.play` 调用点、14 个音效 id、26 个文件**。`warn`（24 次）、`enemy_strike`（17 次）、`danger`（16 次）、`craft`（16 次）被严重复用，同一个声音承担了完全不同的语义。
5. **基础敌人 `enemy.gd` 的 0.3/0.45 秒抬手没有声音**；只有序章、海岸、修道院敌人和 Boss 在抬手时播 `warn`。远程弹道命中也没有命中音。
6. **脚步声只有一个 `step.mp3`，固定 0.5 秒，无材质、无随机、无跑动加速**；起步后前 0.5 秒还是静音。
7. **`axe.wav` / `hoe.wav` 实测 RMS 约 -43 / -39 dB，几乎听不见**；斧头普通攻击实际是“无声攻击”。
8. 没有 UI 音、任务/授勋音、誓约音、死亡/复活音、开门音；`door` id 定义了但 0 次调用。环境音只在白桦林地和烬冠岛两张图有，其它区域全静音。
9. 建议按你的顺序实施：**bus + 音量接口 → AudioDirector/BGM → 逐类替换 SFX → 脚步/环境/UI/Boss 收尾**。全程保留 `Sfx.play("id", pitch, volume_offset)` 的调用方式。

---

## 1. 与你描述的差异（以代码为准）

| 你的描述 | 代码 / 实测 | 结论 |
| --- | --- | --- |
| 工程里没有 `default_bus_layout.tres`，名为 `SFX` 的 bus 不存在，所以所有声音实际都落在 Master | `globals/settings.gd:35-48` 的 `_ensure_sfx_bus()` 在运行时创建 `SFX`；autoload 顺序是 `Global → Settings → Sfx`；headless 探针输出 `buses=["Master","SFX"]`，`player.bus` 读回 `SFX` | **描述的一半不成立**：运行时 SFX 路由是正常的。真正的问题是布局没有固化、没有 Music/Ambience/UI，静态检查失败。 |
| `audio/music.mp3` 存在但没有任何代码播放 | 全工程 grep 无引用；Godot 加载长度 63.312s，`loop=false` | 正确。 |
| 现有素材大多是占位级 | 15 个 `audio/sfx/*.wav` 全是 22050Hz 单声道 16bit，时长 0.10–1.60s；`warn.wav` 0.62s 且 RMS -15.3dB，更像一段噪声而不是短提示；`axe.wav`/`hoe.wav` 是 44.1kHz 立体声 24bit，但 RMS -43/-39dB | 正确，而且比“占位”更严重：有的根本听不见，有的没有导入。 |
| `warn` 是敌人攻击预警，必须早于出手 | 序章/海岸/修道院敌人在抬手时播 `warn`；基础 `enemy.gd` 抬手只变色不发声；Boss 在技能开始播 `warn`；同时 `tracking_quest.gd`、`bridge.gd`、修道院钟楼等非战斗提示也在用 `warn` | 覆盖不一致，语义也混了。需要拆成 `telegraph_*` 和 `notice`。 |
| 命中/暴击 | 代码里没有暴击/`crit` 逻辑，伤害没有暴击分支 | 不做暴击系统；用 `hit_heavy` 给重击/连击终结，不假装有暴击。 |
| 保留 `Sfx.play("id")`，旧 id 可用 | 106 个调用点全部是 `Sfx.play(id, pitch, volume_offset)` 形式；`Sfx.STREAMS` 是预加载字典 | 可以 100% 兼容。新增 id 只加字典项，旧 id 保留并映射到新音色。 |

### 1.1 当前 bus 检查实际输出

```text
$ "C:\Users\Lenovo\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path . \
    --script "C:\Users\Lenovo\.claude\skills\godot-audio\assets\check_audio_buses.gd"

ERROR: res://globals/settings.gd:42: unknown audio bus "SFX"
ERROR: res://globals/settings.gd:121: unknown audio bus "SFX"
ERROR: res://globals/sfx.gd:35: unknown audio bus "SFX"
ERROR: res://scenes/level/ambience.gd:33: unknown audio bus "SFX"
ERROR: res://scenes/player/player.gd:161: unknown audio bus "SFX"
buses in layout: Master; unknown bus references: 5
EXIT=1
```

### 1.2 运行时路由探针实际输出

用一个临时场景（已删除）在 autoload 全部就绪后打印：

```text
AUDIO_PROBE buses=["Master", "SFX"]
AUDIO_PROBE player_bus_after_set=SFX
```

所以“声音落在 Master”这个症状在当前构建里不会出现。修 bus 布局仍然必要，但理由要写对：**是为了固化布局、补齐 Music/Ambience/UI、让静态检查和编辑器一致**，不是为了修复一个当前不存在的静默回落。

---

## 2. 播放器与 bus 现状

### 2.1 播放器清单

| 来源 | 数量 | bus | 用途 | 问题 |
| --- | --- | --- | --- | --- |
| `globals/sfx.gd` 池 | 8 | `SFX` | 全局 one-shot | 轮询复用；无优先级；无 `max_polyphony`；1.6s 的 `danger` 会被后续 8 次调用挤掉 |
| `scenes/level/ambience.gd` | 3 | **`SFX`** | 鸟/风/压迫三层环境音 | 应该走 `Ambience`；只在白桦林地和烬冠岛两张图存在；11.75s 单声道循环 |
| `scenes/player/player.tscn` `AxeSound` | 1 | 运行时设为 `SFX` | 斧头挥砍 | `axe.wav` RMS -43dB，基本听不见 |
| `scenes/player/player.tscn` `WalkSound` | 1 | 运行时设为 `SFX` | 脚步 | 单一样本、固定 0.5s、起步延迟 0.5s |
| `Music` / `BGM` | **0** | — | — | 不存在 |
| `UI` | **0** | — | — | 不存在 |

合计运行时 13 个 `AudioStreamPlayer`，没有 `AudioStreamPlayer2D`，没有音乐播放器。

### 2.2 关键代码位置

```text
globals/sfx.gd:5-21        STREAMS 字典（15 个 id）
globals/sfx.gd:23-27       POOL_SIZE=8, VOLUME_DB=-7
globals/sfx.gd:30-37       _ready() 里创建 8 个播放器并 bus="SFX"
globals/sfx.gd:40-51       play(id, pitch, volume_offset)；headless 直接 return
globals/settings.gd:35-48  _ensure_sfx_bus() 运行时创建 SFX
globals/settings.gd:116-124 _apply_volumes() 只控制 Master/SFX
scenes/level/ambience.gd:23-38 3 个环境音播放器，bus="SFX"，运行时设 loop
scenes/player/player.gd:158-163 _ready() 里把 AxeSound/WalkSound 设为 SFX
scenes/player/player.gd:296-301 移动时启动/停止 WalkSoundTimer
scenes/player/player.gd:1408-1411 WalkSoundTimer 到点播放一次 WalkSound
scenes/player/player.tscn:953-960 两个播放器节点 + 0.5s Timer
```

### 2.3 现有音量接口

`settings.gd` 只有 `master_volume` 和 `sfx_volume`，保存到 `user://settings.cfg`。`_apply_volumes()` 用：

```gdscript
AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(value, 0.001)))
```

这是“线性幅度”映射，不是感知上的音量曲线：滑杆 50% 只衰减约 6dB，前 80% 的行程几乎听不出变化，最后 20% 突然掉下去。需要改成 `gain = slider * slider` 再 `set_bus_volume_linear()`，0 时 mute。

同时 `settings_panel.gd` 只有“总音量 / 音效音量”两个滑杆；没有音乐、环境、UI。

---

## 3. 现有音频素材体检

### 3.1 文件与测量

峰值/RMS 用 Python `wave` 解码 WAV 后计算；mp3/ogg 无法在本机解码，长度用 Godot 加载得到。`earshot`/`ffmpeg` 都没有安装，所以没有做主观听感判断。

| 文件 | 时长 | 格式 | 峰值 | RMS | 当前用途 | 结论 |
| --- | ---: | --- | ---: | ---: | --- | --- |
| `audio/music.mp3` | 63.31s | mp3 | — | — | **无引用** | 候选 legacy / 菜单曲；`loop=false`。先不要删，移到 `_legacy/` 或确认可用后改 loop。 |
| `audio/step.mp3` | 0.443s | mp3 | — | — | `WalkSound` | 重做为 4 材质 × 3–4 变体。 |
| `audio/water.ogg` | 0.473s | ogg | — | — | **无引用** | 更像单次水花，不是循环；可做 `water_enter/exit` 的素材。 |
| `audio/axe.wav` | 0.667s | 44.1k stereo 24bit | -19.3dB | **-43.2dB** | `AxeSound` | 几乎听不见；重做为 `swing_axe`。 |
| `audio/hoe.wav` | 0.667s | 44.1k stereo 24bit | -15.9dB | **-39.4dB** | **无引用** | 重做为 `swing_hoe` 或删除到 legacy。 |
| `audio/sfx_step_grass_l.flac` | — | flac | — | — | **无引用、未导入** | Godot 报 `No loader found`；要么补 `.import` 并重做，要么移入 legacy。 |
| `audio/ambient/ambient_birds.wav` | 11.75s | 22050 mono | -14.0dB | -30.9dB | `ambience.gd` 北区 | 运行时设 loop；11.75s 循环点明显。Phase 2 重做 30–60s 立体声。 |
| `audio/ambient/ambient_wind.wav` | 11.75s | 22050 mono | -14.0dB | -30.4dB | `ambience.gd` 中区 | 同上。 |
| `audio/ambient/ambient_dread.wav` | 11.75s | 22050 mono | -14.0dB | -27.5dB | `ambience.gd` 南区 | 同上。 |
| `audio/sfx/hit.wav` | 0.10s | 22050 mono | -2.0dB | -16.6dB | 近战命中 | 太短、像点击；重做 3 变体。 |
| `audio/sfx/hurt.wav` | 0.26s | 22050 mono | -7.0dB | -16.8dB | 玩家受伤 | 重做，保留 id。 |
| `audio/sfx/sword.wav` | 0.24s | 22050 mono | -5.8dB | -21.9dB | 玩家挥剑 + 敌人挥剑 | 拆 `swing_sword` / `enemy_strike`。 |
| `audio/sfx/punch.wav` | 0.14s | 22050 mono | -5.3dB | -20.6dB | 拳头 | 改 `swing_fist`，重做。 |
| `audio/sfx/dash.wav` | 0.20s | 22050 mono | -7.8dB | -20.9dB | 冲刺 | 重做。 |
| `audio/sfx/charge.wav` | 0.45s | 22050 mono | -9.9dB | -14.6dB | 重击/法师蓄力 | 重做为上升音。 |
| `audio/sfx/enemy_strike.wav` | 0.20s | 22050 mono | -9.0dB | -28.0dB | 敌人出手 | 重做 3 变体，补 `enemy_cast`。 |
| `audio/sfx/enemy_death.wav` | 0.60s | 22050 mono | -8.0dB | -22.0dB | 敌人死亡 | 重做 3 变体 + elite/boss。 |
| `audio/sfx/warn.wav` | 0.62s | 22050 mono | -11.1dB | **-15.3dB** | 抬手 / 非战斗提示 | 0.62s 太长、RMS 太满，容易盖住其它声音；拆 `telegraph_*` / `notice`。 |
| `audio/sfx/danger.wav` | 1.60s | 22050 mono | -4.0dB | -15.8dB | Boss 显形/阶段/袭击/环境压迫 | 拆 `danger` / `boss_reveal` / `boss_phase` / `raid_start`。 |
| `audio/sfx/pickup.wav` | 0.18s | 22050 mono | -7.2dB | -18.0dB | 拾取 | 重做 3 变体 + rare。 |
| `audio/sfx/heal.wav` | 0.35s | 22050 mono | -9.0dB | -20.3dB | 治疗 | 重做。 |
| `audio/sfx/craft.wav` | 0.42s | 22050 mono | -6.6dB | -16.9dB | 制作/修复/解锁/点碑/敲钟/授勋 | 一个声音承担 6 种语义；拆。 |
| `audio/sfx/door.wav` | 0.50s | 22050 mono | -6.5dB | -21.0dB | **0 次调用** | 重做并接到门/闸门。 |
| `audio/sfx/crow.wav` | 0.42s | 22050 mono | -9.0dB | -17.6dB | 乌鸦 | 保留，加 2 个变体。 |

### 3.2 素材层面的结论

- 所有 one-shot 是 22050Hz 单声道，和 44.1kHz 立体声的 `axe/hoe` 不一致。新套件统一 **44.1kHz / mono / 16bit WAV**。
- 现有 `warn.wav` 的 RMS 比大多数音效都高（-15.3dB），但它标记为“预警”。在实际混音里它会和命中/音乐抢中频，反而不像“短促提示”。新 telegraph 要短、集中在 1–4kHz、峰值高但时长 ≤0.25s。
- `axe.wav`/`hoe.wav` 的 RMS 比其它音效低 20dB 以上，属于“文件存在但玩法上无声”。
- `sfx_step_grass_l.flac` 没有 `.import`，Godot 无法加载；这是死文件。
- 环境音 11.75s 单声道循环，三张“区域”共用同一长度，听感上会明显重复。Phase 2 重做。

---

## 4. 音效调用点审计

### 4.1 按 id 统计（106 次调用，不含 `sfx.gd:3` 的注释）

| id | 次数 | 现有语义 | 处置 |
| --- | ---: | --- | --- |
| `warn` | 24 | 敌人抬手 / 发现玩家 / 任务提示 / 桥梁提示 / Boss 技能预警 | 拆 `telegraph_melee/ranged/elite/boss` + `notice`；旧 id 保留为通用短提示 |
| `enemy_strike` | 17 | 敌人近战/远程出手 | 保留，补 `enemy_cast`（远程） |
| `danger` | 16 | Boss 显形/阶段/袭击开始/环境压迫/门后危险 | 拆 `danger` / `boss_reveal` / `boss_phase` / `raid_start` |
| `craft` | 16 | 制作/修桥/解锁/点碑/敲钟/授勋/开闸 | 拆 `craft_complete` / `repair` / `unlock` / `stele_light` / `bell_solve` / `rank_up` |
| `sword` | 7 | 玩家挥剑 + 敌人挥剑（Ska/Roland） | 玩家改 `swing_sword`；敌人改 `enemy_strike`/`enemy_weapon` |
| `enemy_death` | 7 | 敌人/Boss 死亡 | 保留 + `elite_death` / `boss_death` |
| `pickup` | 4 | 拾取 | 保留 + `pickup_rare` |
| `hit` | 3 | 近战命中（拳头/剑/重击共用） | 拆 `hit_fist` / `hit_blade` / `hit_blunt`；旧 id 保留为通用 |
| `heal` | 3 | 草药/药水/回复 | 保留，药水加 `potion` |
| `punch` | 2 | 拳头挥空/职业攻击 | 改 `swing_fist`；旧 id 保留 |
| `hurt` | 2 | 玩家受伤 | 保留 + `hurt_shield` |
| `dash` | 2 | 冲刺/法师技能 | 保留 |
| `charge` | 2 | 重击蓄力/法师蓄力 | 拆 `charge_heavy` / `cast_charge` |
| `crow` | 1 | 乌鸦 | 保留 + 变体 |
| `door` | **0** | 定义了没人用 | 接到门/闸门 |

### 4.2 按文件统计

| 文件 | 调用数 |
| --- | ---: |
| `scenes/player/player.gd` | 17 |
| `scenes/boss/birch_mage.gd` | 11 |
| `scenes/coast/ska.gd` | 11 |
| `scenes/coast/coast_enemy.gd` | 8 |
| `scenes/monastery/still_sworn.gd` | 8 |
| `scenes/prologue/prologue_enemy.gd` | 8 |
| `scenes/coast/coast.gd` | 7 |
| `scenes/monastery/monastery_enemy.gd` | 5 |
| `scenes/level/bridge.gd` | 4 |
| `scenes/boss/boss.gd` | 3 |
| `scenes/level/tracking_quest.gd` | 3 |
| `scenes/monastery/monastery.gd` | 3 |
| 其余 14 个文件 | 各 1–2 |

完整 106 行调用点见 **附录 A**。

### 4.3 调用点层面的具体问题

1. **基础敌人无抬手音**：`scenes/enemy/enemy.gd:396-401` 只把 `sprite.modulate` 变红，`_start_windup()` 里没有 `Sfx.play`；真正出声在 `_execute_windup()` 的 `_play_attack_sound()`（`:458`）。玩家第一次遇到基础敌人时，攻击是没有预警音的。
2. **序章/海岸/修道院有抬手音，但音量被压得很低**：`coast_enemy.gd:243` 是 `Sfx.play("warn", 1.35, -18.0)`，`monastery_enemy.gd:189` 同样 -18dB；在 SFX bus 默认 0dB、`Sfx.VOLUME_DB=-7` 的前提下，实际接近 -25dB，容易被战斗声盖住。
3. **远程弹道命中无音**：`prologue_projectile.gd` 的 `_finish()` 只做伤害/特效，没有 `Sfx.play("hit")`；游侠/法师/敌人远程命中都缺反馈。近战命中音只在 `player.gd:367/406/651` 的 `_hit_enemies()` 分支里。
4. **`sword` 被敌人复用**：`ska.gd:340`、`still_sworn.gd:330/362` 用玩家挥剑音表示 Boss 出手，音色和位置都不对。
5. **`warn` 被非战斗提示复用**：`tracking_quest.gd:116/176`（发现血迹/线索）、`bridge.gd:178`（桥的提示）、`coast.gd:931`（门锁/闸门提示）、`monastery.gd:744`（钟楼提示）。这些不是“敌人要打你”，用同一个声音会让玩家误判。
6. **`craft` 被 6 种语义复用**：修桥（`bridge.gd:211`）、开闸（`fence_gate.gd:98`）、点碑（`oath_stele.gd:104`）、敲钟（`monastery.gd:749`）、灯塔（`lighthouse_interior.gd:151/216`）、授勋（`quest_system.gd:617`）。其中授勋是稀有正向事件，应该有自己的 jingle。
7. **`danger` 被 5 种语义复用**：Boss 显形（`birch_mage.gd:114`）、Boss 阶段（`:565`）、Boss 攻击（`:354`）、东门袭击（`east_gate.gd:72`）、环境压迫（`ambience.gd:92`）。1.6s 的长音在 Boss 战里会盖住 telegraph。
8. **UI 交互完全静音**：`main_menu.gd`、`pause_menu.gd`、`settings_panel.gd`、`controls_panel.gd`、`oath_choice.gd` 里没有任何 `Sfx.play`；`crafting_ui.gd` 只有制作完成时的一次 `Sfx.play("craft")`（`:323`），按钮点击/悬停仍然无声。全工程没有 `ui_hover`/`ui_click` 之类的 UI 音。
9. **门/场景切换无声**：`door.wav` 0 次调用；`prologue_scene_base.travel_to()`、`gate.gd`、`fence_gate.gd`、`lighthouse_interior.gd`、`wreck_interior.gd`、修道院礼拜堂门都没有开门音。
10. **没有死亡/复活/胜利/失败音**：`player.gd:888 died.emit()` 只有视觉/流程；Boss `_die()` 只有 `enemy_death`；没有战斗结束/胜利 jingle。

---

## 5. 问题分级

### P0（必须先修，影响可玩性/可维护性）

| 编号 | 问题 | 证据 | 修法 |
| --- | --- | --- | --- |
| P0-1 | 没有 `default_bus_layout.tres`，bus 布局不稳定 | 静态检查 5 处 unknown；运行时靠 `Settings` 补 | 新建布局资源，包含 Master/MusicDuck/Music/SFX/Warning/Ambience/UI；保留 `_ensure_sfx_bus` 作为兜底 |
| P0-2 | 没有 BGM 系统 | 0 个音乐播放器；music.mp3 无引用 | `AudioDirector` autoload + 双播放器 crossfade + 场景/战斗状态机 |
| P0-3 | 基础敌人抬手无音；telegraph 可被战斗声淹没 | `enemy.gd:396-401` 无 `Sfx.play`；warn 音量 -18dB | 所有敌人 `_start_windup` 播 `telegraph_*`；专用 Warning bus/播放器，优先级最高 |
| P0-4 | 远程命中无音 | `prologue_projectile._finish()` 无 `Sfx.play` | 在命中回调里按弹道类型播 `hit_arrow`/`hit_magic` |
| P0-5 | `axe.wav` 几乎无声 | RMS -43.2dB | 重做 `swing_axe`，接到斧头普通攻击/重击 |
| P0-6 | 脚步声单一、起步延迟、无材质 | `player.tscn` 0.5s Timer + 单个 `step.mp3` | 4 材质 × 3–4 变体；起步立即播；跑动缩短间隔 |
| P0-7 | `warn/danger/craft` 语义过载 | 24/16/16 次调用覆盖多种玩法 | 拆分 id，旧 id 保留兼容 |
| P0-8 | UI/门/死亡/胜利全静音 | 无调用点 | 新 UI 套件、door/gate、jingle |

### P1（体验/一致性）

| 编号 | 问题 | 修法 |
| --- | --- | --- |
| P1-1 | 音量滑杆只有 Master/SFX，且是线性幅度映射 | 5 个滑杆；`gain=slider²`；0 时 mute |
| P1-2 | 环境音走 SFX bus，只有 2 张图有 | 走 Ambience bus；AudioDirector 按区域铺环境层 |
| P1-3 | 环境音 11.75s 单声道循环点明显 | Phase 2 重做 30–60s 立体声 OGG |
| P1-4 | Sfx 池 8 个、无优先级、无 repeat cap | 12 个池 + 2 个 telegraph 专用 + 2 个 UI；优先级/抢占/20ms repeat cap |
| P1-5 | `Sfx.play` 在 headless 直接 return，无法做播放测试 | 加 `debug_force_playback` 或改用 Dummy 驱动；契约测试主要查 id/文件/时长 |
| P1-6 | `music.mp3` loop=false、63s，未使用 | 听感确认后改 loop 或移入 `_legacy/`；不直接删 |
| P1-7 | `sfx_step_grass_l.flac` 未导入 | 补 `.import` 并重做，或移入 `_legacy/` |
| P1-8 | 无 `max_polyphony` / 无距离衰减统一策略 | 脚步 `max_polyphony=3`；敌人音统一 420px 距离衰减 |

---

## 6. 目标与验收口径

### 6.1 目标

- **Bus**：Master / Music / SFX / Ambience / UI 五条主 bus，加内部 MusicDuck、Warning；写进 `default_bus_layout.tres`，所有播放器显式路由。
- **BGM**：每个区域一首主曲；Boss 一首专属曲；普通战斗不换曲，只加 `combat_stinger` / 环境 duck；Boss 阶段用 stinger/层；主菜单/世界地图有曲。总量 19 首。
- **SFX**：玩家攻击按武器区分；命中按武器/弹道区分；受伤/闪避/蓄力/击杀/敌人抬手/敌人死亡/拾取/治疗/开门/UI 全覆盖。
- **脚步**：草地/石板/水/木板四类，每类 3–4 变体，轻微 pitch/volume 随机；跑动间隔缩短。
- **兼容**：`Sfx.play("id")` 调用方式不变；旧 15 个 id 全部保留；新增 id 只加字典项。
- **素材**：覆盖前先 `git mv` 到 `audio/_legacy/2026-12-07/`；加 `.gdignore`，不直接删。

### 6.2 验收

| 项 | 标准 |
| --- | --- |
| Bus 检查 | `check_audio_buses.gd` 输出 `unknown bus references: 0`，退出 0 |
| 路由 | 每个播放器的 `bus` 都能 `AudioServer.get_bus_index()` 找到，且不是 Master（除 Master 本身） |
| id 覆盖 | 代码里所有 `Sfx.play("...")` 的字面量 id 都在 `Sfx.STREAMS`/manifest 中；无静默 miss |
| 时长 | SFX ≤0.6s；UI ≤0.2s；jingle ≤2.0s（Boss victory 允许 4.0s，写入契约例外）；BGM 循环 60–90s |
| Telegraph | 抬手音在伤害判定前 ≥0.25s 开始；Boss ≥0.35s；不被 SFX 池抢占 |
| 脚步 | 同材质连续 8 步无可听出的机关枪重复；跑动间隔小于走路 |
| 音乐 | 探索/战斗 crossfade 无爆音；循环点无可听断层；Boss 阶段切换在 banner 内完成 |
| 性能 | 同屏音频播放器 ≤20；无每帧新建播放器；1080p 60fps 不因音频掉帧 |
| 存档 | 测试前后 `savegame.json` 不变；音量设置写入 `settings.cfg`，不写存档 |
| 回归 | 游戏可正常游玩；战斗/碰撞/任务/存档逻辑不改 |

---

## 7. Bus 布局与音量接口

### 7.1 推荐布局

```text
Master (0 dB, HardLimiter ceiling -1 dBTP)
├─ MusicDuck (0 dB, 内部 duck 总线)
│  └─ Music (-6 dB, 探索/战斗/Boss/jingle)
├─ SFX (-2 dB)
│  └─ Warning (+3 dB, 只给 telegraph/危险提示)
├─ Ambience (-10 dB, 环境循环)
└─ UI (-4 dB, 按钮/菜单)
```

- **Master**：`AudioEffectHardLimiter`，`ceiling_db = -1.0`，防总和削波。
- **MusicDuck**：内部总线，不暴露给玩家；duck 时只改它，不动玩家的 Music 滑杆。
- **Music**：音乐、Boss 曲、jingle。室内/暂停时加 `AudioEffectLowPassFilter`（cutoff 1800–2400Hz）并降 4–6dB。
- **SFX**：玩家/敌人/世界 one-shot。默认 -2dB，给 Master 留 headroom。
- **Warning**：telegraph、Boss 阶段提示、低血量心跳；+3dB，独立播放器，永不被普通 SFX 抢占。它仍然是 SFX 滑杆的一部分（send 到 SFX）。
- **Ambience**：鸟/风/海/火/虫；独立滑杆。
- **UI**：按钮/菜单/提示；独立滑杆，不被战斗 duck。

### 7.2 `default_bus_layout.tres` 草案

```text
[gd_resource type="AudioBusLayout" format=3]

[sub_resource type="AudioEffectHardLimiter" id="HardLimiter_master"]
ceiling_db = -1.0
pre_gain_db = 0.0

[sub_resource type="AudioEffectLowPassFilter" id="LowPass_music"]
cutoff_hz = 2200.0

[resource]
bus/0/name = "Master"
bus/0/solo = false
bus/0/mute = false
bus/0/bypass_fx = false
bus/0/volume_db = 0.0
bus/0/send = ""
bus/0/effect/0/effect = SubResource("HardLimiter_master")
bus/0/effect/0/enabled = true

bus/1/name = "MusicDuck"
bus/1/send = "Master"
bus/1/volume_db = 0.0

bus/2/name = "Music"
bus/2/send = "MusicDuck"
bus/2/volume_db = -6.0
bus/2/effect/0/effect = SubResource("LowPass_music")
bus/2/effect/0/enabled = false

bus/3/name = "SFX"
bus/3/send = "Master"
bus/3/volume_db = -2.0

bus/4/name = "Warning"
bus/4/send = "SFX"
bus/4/volume_db = 3.0

bus/5/name = "Ambience"
bus/5/send = "Master"
bus/5/volume_db = -10.0

bus/6/name = "UI"
bus/6/send = "Master"
bus/6/volume_db = -4.0
```

> 实现时用 Godot 4.7 的 Audio 面板或 headless 脚本生成并保存一次，确认 `.tres` 能被引擎加载；上面是目标结构，不保证每个字段名逐字一致，最终以 Godot 保存结果为准。

### 7.3 音量滑杆接口

`Settings` 新增：

```gdscript
var master_volume := 1.0
var music_volume := 1.0
var sfx_volume := 1.0
var ambience_volume := 1.0
var ui_volume := 1.0

func set_bus_volume(bus_name: StringName, slider01: float) -> void:
    var idx := AudioServer.get_bus_index(bus_name)
    if idx == -1:
        push_error("No audio bus named %s" % bus_name)
        return
    var gain := clampf(slider01, 0.0, 1.0)
    AudioServer.set_bus_mute(idx, gain <= 0.0)
    if gain > 0.0:
        AudioServer.set_bus_volume_linear(idx, gain * gain)
```

- 保存/读取 `music/ambience/ui` 到 `user://settings.cfg` 的 `[audio]` 段。
- `settings_panel.gd` 增加“音乐 / 环境 / 界面”三个滑杆；建议布局：
  - 总音量 y=46
  - 音乐 y=64
  - 音效 y=82
  - 环境 y=100
  - 界面 y=118
  - 显示区块 y=140 起
  - 按键列表仍在右列 x=232，不受影响。
- 旧 `sfx_volume` 的存档键保留，默认 1.0；新键缺失时用默认值。
- 滑杆显示百分比，`set_value_no_signal` 初始化，避免打开面板时触发保存。

---

## 8. 音乐系统设计

### 8.1 架构

```text
场景/玩法
  → AudioDirector（autoload，事件边界）
      → 场景路径 → 区域 id
      → Enemies 组轮询 → combat 状态
      → Boss 脚本显式调用 → boss 状态
      → 双 Music 播放器 crossfade
      → Ambience 双播放器 crossfade
      → MusicDuck / LowPass / 音量
```

- 新增 autoload：`AudioDirector="*res://globals/audio_director.gd"`，放在 `Sfx` 之后、`SaveGame` 之前或之后均可（不依赖 `Sfx`）。
- 游戏代码仍然只调用 `Sfx.play`；音乐由 `AudioDirector` 自己观察场景/敌人状态，**不要求每个场景脚本加音乐调用**。
- Boss 是例外：Boss 激活/阶段/死亡是离散事件，Boss 脚本显式调用 `AudioDirector.play_boss()` / `set_boss_phase()` / `on_boss_defeated()`，避免轮询延迟。

### 8.2 公开 API

```gdscript
# 区域音乐
AudioDirector.play_region(region_id: String, fade := 1.5)
AudioDirector.set_combat(active: bool, immediate := false)
AudioDirector.set_indoor(active: bool)      # 低通 + -4dB，不换曲
AudioDirector.set_paused(active: bool)      # 低通 + -12dB

# Boss
AudioDirector.play_boss(boss_id: String, fade := 0.8)
AudioDirector.set_boss_phase(phase: int, fade := 1.0)
AudioDirector.on_boss_defeated(boss_id: String)

# 一次性音乐事件
AudioDirector.play_jingle(id: String)       # victory / boss_victory / defeat / chapter / oath / rank_up
AudioDirector.duck_music(db: float, attack: float, release: float)

# 环境
AudioDirector.play_ambience(region_id: String, fade := 2.0)
AudioDirector.stop_all(fade := 1.0)
```

### 8.3 状态机

| 状态 | 进入条件 | 音乐 | 退出 |
| --- | --- | --- | --- |
| `MENU` | `main_menu.tscn` | `menu.ogg` | 进入游戏 |
| `WORLD_MAP` | `game.tscn` / `region_map` | `world_map.ogg` | 进入区域 |
| `EXPLORE` | 任意可玩区域，无 combat | `<region>_main.ogg` | 敌人 aggro / Boss 激活 |
| `COMBAT` | 420px 内有 aggro 敌人 | 仍是 `<region>_main.ogg`；只加 `combat_stinger` / 可选打击层 | 3.5s 无威胁 |
| `BOSS` | Boss `_activate()` | `boss_<id>.ogg` | 死亡 |
| `BOSS_PHASE2` | 血量阈值 / 阶段事件 | 仍是 `boss_<id>.ogg`；只加 `boss_phase` stinger / 可选打击层 | 死亡 |
| `VICTORY` | Boss 死亡 | `jingle_boss_victory` + 静默/探索 | 场景切换/3s 后 |
| `DEFEAT` | 玩家死亡 | `jingle_defeat` + 低通 | 复活/回城 |
| `PAUSE` | `get_tree().paused` | 当前曲低通 -12dB | 取消暂停 |
| `SILENT` | 菜单关闭/加载/剧情静默 | 无 | 场景要求恢复 |

- `COMBAT` 只在 `EXPLORE` 下生效；`BOSS` 期间不被 `COMBAT` 轮询覆盖；普通战斗不换曲，只播 stinger / 降环境音。
- `set_indoor(true)` 不换曲，只对当前 `Music` 播放器做低通和 -4dB；适合房屋、灯塔、沉船内部。
- `PAUSE` 用 `process_mode = ALWAYS` 的 `_process` 监听 `get_tree().paused`，不需要改 pause 菜单。

### 8.4 场景 → 区域映射

`AudioDirector` 每帧比较 `get_tree().current_scene.scene_file_path`，变化时 crossfade。核心映射：

| 场景 | 区域 id | 说明 |
| --- | --- | --- |
| `scenes/maps/grayfir_village_overworld.tscn` | `grayfir` | 序章村庄 |
| `scenes/prologue/grayfir_village.tscn` | `grayfir` | 旧序章村庄 |
| `scenes/prologue/player_house.tscn` / `blacksmith.tscn` / `gareth_house.tscn` / `plaza.tscn` | `grayfir_indoor` | 同曲低通 |
| `scenes/prologue/east_gate.tscn` | `grayfir` | 东门袭击用 raid stinger，主曲继续 |
| `scenes/maps/white_deer_town_overworld.tscn` | `white_deer` | 主城 |
| `scenes/prologue/white_deer_town.tscn` | `white_deer` | 旧主城 |
| `scenes/maps/route_101_overworld.tscn` | `sacred_path` | 101 山径 |
| `scenes/maps/sacred_valley_overworld.tscn` | `sacred_valley` | 神谕山谷 |
| `scenes/maps/route_110_overworld.tscn` | `road_110` | 灰鹿古道 |
| `scenes/maps/route_120_overworld.tscn` | `road_120` | 白桦径 |
| `scenes/maps/route_130_overworld.tscn` | `road_130` | 失誓朝圣路 |
| `scenes/maps/route_140_overworld.tscn` | `road_140` | 赤烬驿道 |
| `scenes/maps/birch_woodland_overworld.tscn` | `birch` | 白桦林地 |
| `scenes/maps/oathbreak_abbey_overworld.tscn` | `abbey` | 修道院户外 |
| `scenes/monastery/monastery.tscn` | `abbey_indoor` | 同曲低通 |
| `scenes/maps/red_ash_coast_overworld.tscn` | `coast` | 海岸 |
| `scenes/coast/coast.tscn` | `coast` | 旧海岸 |
| `scenes/coast/wreck_interior.tscn` / `lighthouse_interior.tscn` | `coast_indoor` | 同曲低通 |
| `scenes/coast/sea_route.tscn` | `sea` | 海路，coast main + 海风层 |
| `scenes/coast/final_island.tscn` | `final_island` | 龙巢 |
| `scenes/maps/ember_crown_island_overworld.tscn` | `island` | 烬冠岛 |
| `scenes/level/game.tscn` | `world_map` | 世界地图 |
| `scenes/maps/*_region.tscn` / `road_*.tscn` | `world_map` | 区域地图 UI |
| `scenes/ui/main_menu.tscn` | `menu` | 主菜单 |

未知场景：保持当前曲，不硬切；如果是室内，按 `_indoor` 处理。

### 8.5 战斗状态检测

`AudioDirector._process` 每 0.2s 扫一次 `get_tree().get_nodes_in_group("Enemies")`：

```gdscript
func _scan_threat() -> bool:
    var player := get_tree().get_first_node_in_group("Player") as Node2D
    if player == null:
        return false
    for e in get_tree().get_nodes_in_group("Enemies"):
        if not is_instance_valid(e) or e.is_queued_for_deletion():
            continue
        if bool(e.get("dead")):
            continue
        if e.global_position.distance_to(player.global_position) > 420.0:
            continue
        if float(e.get("aggro_timer")) > 0.0:
            return true
        if bool(e.get("awake")) or bool(e.get("permanent_aggro")):
            return true
        if str(e.get("state")) in ["chase", "attack", "windup"]:
            return true
    return false
```

- 进入 combat：立即（下一帧）`set_combat(true)`，播 0.3–0.5s `combat_stinger`；主曲不换，Ambience 降 6dB；可选叠加打击层。
- 退出 combat：连续 3.5s 无威胁才 `set_combat(false)`，Ambience 1.0s 恢复；不切曲，避免打完一只怪就切歌。
- 玩家死亡：`player.dead == true` 时强制 combat=false，进入 DEFEAT。
- Boss 激活：Boss 脚本调用 `play_boss()`，`boss_mode=true` 覆盖轮询。
- 安全区：`safe_zone.gd` 内的敌人不会 aggro；轮询自然为 false。白鹿镇/灰杉村默认 explore。

### 8.6 切换时机

| 切换 | 时长 | 方式 |
| --- | --- | --- |
| 场景 → 场景 | 1.5s | 双播放器 crossfade；旧曲在加载期间继续 |
| EXPLORE → COMBAT | 0.3–0.5s | 不换曲；播 `combat_stinger`，Ambience -6dB |
| COMBAT → EXPLORE | 1.0s | 3.5s 静默判定后恢复 Ambience，不换曲 |
| EXPLORE/COMBAT → BOSS | 0.8s | fade out 主曲 + Boss 曲立即开始，和 banner 对齐 |
| BOSS → BOSS_PHASE2 | 0.2s | 不换曲；播 `boss_phase` stinger / 可选打击层 |
| BOSS → VICTORY | 0.8s | 停 Boss 曲，jingle；3s 后回 explore 或等场景切换 |
| 任意 → PAUSE | 0.2s | 低通 + -12dB，不停止播放 |
| 任意 → DEFEAT | 0.5s | 低通 + 停 combat/boss，defeat jingle |

> 音乐切换以玩法边界为准，不强行量化到小节线；只有同一状态内的循环/变奏才用 BPM 网格。这样 Boss 显形、阶段切换不会“晚两秒”。

### 8.7 每区域音乐表（按“一首主曲 + 一首 Boss 曲”缩小）

普通战斗不单独做战斗曲：进入战斗时主曲继续，只播 `combat_stinger`、Ambience 降 6dB，可选叠加打击层。这样音乐总量从 34 首降到 **19 首**，重点放在 SFX 堆叠。

“长度”是目标循环长度，不是硬性；生成时按 16–24 小节取整。

| 区域 | 场景 | 主 BGM | BPM / 调式 | 长度 | 配器（≤6 声部） | Boss 曲 |
| --- | --- | --- | --- | ---: | --- | --- |
| 灰杉村（新手村，共用） | 村庄/室内/东门/序章 | `grayfir_main` | 76 / D dorian | 64s | 鲁特、木笛、软垫、框鼓 | 无（东门用 raid stinger） |
| 白鹿镇 | 主城/公会 | `white_deer_main` | 84 / G major | 72s | 竖琴、木笛、刷鼓、钟 | 无（安全城） |
| 101 山径 | 山径 | `sacred_path_main` | 60 / A minor | 80s | 低音持续音、风铃、稀疏木笛 | 无 |
| 神谕山谷 | 山谷 | `sacred_valley_main` | 66 / D minor | 80s | 玻璃垫、人声铺底、石击、水 | 无 |
| 110 灰鹿古道 | 道路 | `road_110_main` | 78 / D major | 64s | 鲁特、低弦、脚步感打击 | 无 |
| 120 白桦径 | 道路 | `road_120_main` | 80 / G major | 64s | 木笛、竖琴、软垫 | 无 |
| 130 失誓朝圣路 | 道路 | `road_130_main` | 64 / A minor | 72s | 低音持续音、钟、稀疏弦 | 无 |
| 140 赤烬驿道 | 道路 | `road_140_main` | 68 / E minor | 72s | 低弦、余烬噪声、号角 | 无 |
| 白桦林地 | 营地/林地 | `birch_main` | 72 / D dorian | 72s | 篝火、鲁特、木笛、虫鸣 | `boss_moir` |
| 失誓修道院 | 户外/室内 | `abbey_main` | 54 / A minor | 88s | 管风琴持续音、钟、人声、石混响 | `boss_roland` |
| 赤烬海岸 | 海岸/沉船/灯塔/海路 | `coast_main` | 70 / E minor | 80s | 海浪、低弦、号角、钟 | `boss_ska` |
| 烬冠岛 | 岛/龙巢 | `island_main` | 72 / D minor | 80s | 低鼓、余烬、人声、号角 | `boss_grum`；`boss_valos` |
| 主菜单 | `main_menu.tscn` | `menu` | 60 / D minor | 64s | 竖琴、软垫、远钟 | — |
| 世界地图 | `game.tscn` | `world_map` | 64 / D dorian | 64s | 鲁特、软垫、轻打击 | — |

Boss 曲（每 Boss 一首；阶段 2 不换曲，只加 `boss_phase` stinger / 可选打击层）：

| Boss | 场景/脚本 | 曲目 | BPM / 拍号 | 长度 | 说明 |
| --- | --- | --- | --- | ---: | --- |
| 莫尔 | `birch_mage.gd` | `boss_moir` | 92 / 6/8 | 64s | 钟声动机、低人声、滴答；阶段 2 加 stinger/打击层 |
| 罗兰 | `still_sworn.gd` | `boss_roland` | 84 / 4/4 | 60s | 低弦、金属挥砍、人声 |
| 斯卡 | `ska.gd` | `boss_ska` | 96 / 4/4 | 60s | 太鼓、低铜管、火焰噪声；阶段 2 加 stinger/打击层 |
| 格鲁姆 | `boss.gd` | `boss_grum` | 100 / 4/4 | 56s | 重鼓、低吼、余烬 |
| 瓦洛斯 | `valos.gd` | `boss_valos` | 120 / 4/4 | 72s | 全人声、太鼓、铜管、火；45% 血加 stinger/打击层 |

> 曲目总数：12 首区域主曲 + 5 首 Boss + 菜单/世界地图 2 首 = **19 首**。新手村（灰杉村）共用一首；神谕山谷单独一首；4 条道路各一首主曲，不另做战斗曲。

**风格试听**：灰杉村 A/B/C 试听已在清理中删除；需要时用 `tools/audio/audition_music.py` 重新生成。

### 8.8 动机与配器

- **风格定位（2026-12-07 修正）**：**西幻冒险**，不是日常休闲/田园小调。核心是“旅途、遗迹、誓约、危险正在靠近”：小调/多利亚、中低速 70–96 BPM、鲁特/竖琴的叙事拨弦、低弦持续音、框鼓/太鼓的推进、少量铜管/人声铺底；避免大调欢快旋律、流行鼓组、纯 8-bit 可爱音色。`audio/music.mp3` 已确认“过于欢快”，废弃不用。
- **核心动机“誓火”**：4 音细胞 `D–F–G–A`（小调 1–♭3–4–5），2 拍。每个区域主曲开头出现一次，之后碎片化；Boss 曲用增值/倒影/移调。
- **统一与变化**：主曲和 Boss 曲同主音（如 D dorian ↔ D minor），Boss 切入时和声不打架；道路四曲共享同一和声骨架，只换配器和节奏；普通战斗不换曲。
- **配器**：室内乐/民谣 + 低合成，不做纯 8-bit：
  - 鲁特/竖琴：Karplus-Strong 拨弦
  - 木笛：正弦 + 气声噪声
  - 低音持续音：三角/锯齿经低通
  - 框鼓/太鼓：滤波噪声 + 正弦鼓身
  - 钟/钢片琴：FM 正弦
  - 人声铺底：3 个失谐正弦 + 慢起音
- **不追求硬件复刻**：这是 `era-inspired`，不是某个 8-bit 芯片的精确模拟。好处是能贴合项目现有的黄昏/低饱和氛围。
- **留出 telegraph 频段**：主曲/战斗打击层减少 2–5kHz 的连续镲/高频噪声；telegraph 集中在 1–4kHz，混音上不被音乐盖住。

### 8.9 循环与响度

- 主曲/Boss 用 OGG Vorbis，44.1kHz 立体声，`loop=true`，`bpm`/`bar_beats` 写入 import。
- 16–24 小节循环；循环点做 20ms 交叉淡化或零交叉裁剪。若有混响尾音，渲染时多算 1–2 小节并把尾巴折回开头，避免循环点断层。
- 目标响度（先按 RMS 近似，最终用耳朵/ffmpeg 复核）：
  - 探索音乐：-20 LUFS integrated
  - 战斗音乐：-18 LUFS
  - Boss：-17 LUFS
  - 环境：-30 LUFS
  - SFX：峰值 ≤ -3dBFS，RMS -18 ~ -14dB；telegraph 峰值 -1dBFS
  - UI：峰值 -6dBFS
- Master 真峰值 ≤ -1dBTP；总和削波由 HardLimiter 兜底。

### 8.10 Ducking

- Boss 显形/阶段 banner/jingle：`MusicDuck` -6dB，attack 0.15s，release 0.6s。
- 玩家死亡/剧情静默：-12dB。
- **不对每次 telegraph 做 duck**，否则音乐会“呼吸”；用 Warning bus + 频段留白解决穿透。
- 战斗时 Ambience 自动 -6dB；UI 永不 duck。

### 8.11 用参考片段扩展完整 BGM（可行性）

可以，但需要先明确是“同风格原创”还是“复刻”。

1. 你给一个片段（wav/ogg/mp3/flac）+ 目标场景（例如 `grayfir_main` / `boss_moir`）+ 期望长度（60–90s）+ 是否循环。
2. 我用 `librosa` 分析：BPM、调式/调性、和弦走向、节奏型、频谱重心、乐器/音色分布、动态曲线。
3. 提取 2–4 小节动机/和声骨架，写成 16–24 小节结构：intro（2–4 小节）→ A（8 小节）→ B（8 小节）→ loop tail（1–2 小节，混响折返）。
4. 用同一套合成器/配器渲染，保持片段的调式、速度、配器密度和混音性格；**不直接采样/复制原片段**。
5. 先输出 1 个 loop + 1 个 30s 试听；你确认后再做该区域的完整版。
6. 如果是第三方商业曲：只做“同风格原创”，不复制旋律/音色/录音；如果是你自己的素材或已授权，可以更贴近。

限制：单片段无法还原完整编曲；混音里的乐器分离很难；风格匹配是近似，不是 1:1 复刻。需要你确认版权/授权。音乐仍由离线合成器生成；`earshot` 只负责真实感 SFX，不负责 BGM。

### 8.12 参考片段风格曲（2026-12-07）

用户提供了 4 个参考片段（桌面）：

| 片段 | 时长 | 分析结果 | 用途推测 |
| --- | ---: | --- | --- |
| `普通.mp3` | 15.6s | B 小调，约 117 BPM；Bm–G–D–F#；旋律集中在 F#/B/A/E | 普通关卡/普通战斗 |
| `普通2.mp3` | 46.1s | E 小调，约 83 BPM；Em–C–D；更慢更暗 | 普通关卡的另一情绪 |
| `小boss.mp3` | 47.3s | B 小调/D 大调，约 112 BPM；Bm–G–D–F#；推进感强 | 小 Boss 战 |
| `小boss2.mp3` | 33.1s | B 小调/D 大调，约 117 BPM；Bm–D–G–A；旋律性更强 | 小 Boss 战 |

已确定最终小 Boss 骨架方向（不是“同风格原创旋律”，而是纯骨架）：

- **正式版**：`audio/music/auditions/miniboss_skeleton_ORIGINAL.ogg`。恢复为最早批准的 8 小节骨架：16.98 秒、124 BPM、峰值 -0.8 dBFS、RMS -12.9 dBFS；游戏内直接 loop。
- **保留的当前版本**：
  - `audio/music/auditions/miniboss_skeleton_MELODY.wav` / `.ogg`：16 小节 + 中高音区旋律（B4–C5 纯音号角 + 低音弦乐影子）。
  - `audio/music/auditions/miniboss_skeleton_FINAL.wav` / `.ogg`：16 小节、无旋律的干净骨架。
- 关键修复保留：`libsndfile` 的 Vorbis `compression_level` 是反的——0.9 会压到约 42 kbps 并产生“电流声”；现在统一用 0.0/高质量。
- `audio/music/auditions/` 只保留 ORIGINAL + MELODY/FINAL 两对 + README；其它迭代音频和 A/B/C 试听已删除。

---

## 9. 音效系统设计

### 9.1 事件边界与兼容

- 保留 `Sfx.play(id: String, pitch: float = 1.0, volume_offset: float = 0.0)`。
- 新增可选参数 `priority: int = 0`，旧调用不受影响：
  ```gdscript
  Sfx.play("telegraph_melee", 1.0, 0.0, Sfx.PRIORITY_TELEGRAPH)
  ```
- 旧 id 全部保留在 `STREAMS`，并映射到新音色：
  - `hit` → `hit_blunt`（通用中频命中）
  - `sword` → `swing_sword`
  - `punch` → `swing_fist`
  - `warn` → `telegraph_melee`（短版）
  - `craft` → `craft_complete`
  - `danger` → `danger`（保留长版环境压迫）
- 新代码逐步改用具体 id；旧场景不强制一次性改完。
- 未知 id 在 debug 下 `push_warning`，不再静默 return；发布版仍安全忽略。

### 9.2 旧 id 处置表

| 旧 id | 处置 | 新 id / 说明 |
| --- | --- | --- |
| `sword` | 重做音色，保留 id | 玩家用 `swing_sword`；敌人改用 `enemy_strike` |
| `punch` | 重做音色，保留 id | 玩家用 `swing_fist` |
| `hit` | 拆分为武器/弹道 | `hit_blade` / `hit_blunt` / `hit_fist` / `hit_arrow` / `hit_magic` / `hit_heavy` |
| `hurt` | 重做，保留 id | 加 `hurt_shield` |
| `dash` | 重做，保留 id | 加 `dash_air` 变体可选 |
| `charge` | 拆 | `charge_heavy` / `cast_charge` |
| `enemy_strike` | 重做，保留 id | 加 `enemy_cast`（远程） |
| `enemy_death` | 重做，保留 id | 加 `elite_death` / `boss_death` |
| `warn` | 拆 | `telegraph_melee` / `telegraph_ranged` / `telegraph_elite` / `telegraph_boss` / `notice` |
| `danger` | 拆 | `danger`（环境长音）/ `boss_reveal` / `boss_phase` / `raid_start` |
| `craft` | 拆 | `craft_complete` / `repair` / `unlock` / `stele_light` / `bell_solve` / `rank_up` |
| `pickup` | 重做，保留 id | 加 `pickup_rare` |
| `heal` | 重做，保留 id | 加 `potion` |
| `door` | 重做并接线 | `door_open` / `door_close` / `gate_open` / `gate_locked` |
| `crow` | 保留，加变体 | 2–3 个随机变体 |

### 9.3 新音效套件（按玩法）

所有 one-shot 目标时长 ≤0.6s；变体用 `AudioStreamRandomizer` 或池内随机。`bus` 默认 SFX，telegraph 走 Warning。

#### 玩家战斗

| id | 目标（一句话） | 时长 | 变体 | 备注 |
| --- | --- | ---: | ---: | --- |
| `swing_sword` | 干脆的钢刃破空，起音快，3 次/秒仍可读 | 0.16–0.20s | 3 | 剑/战士 |
| `swing_axe` | 更重的破空 + 木柄/铁刃细节 | 0.20–0.26s | 3 | 斧头，替换 `AxeSound` |
| `swing_fist` | 短促的布/空气声 | 0.08–0.12s | 3 | 拳头 |
| `bow_draw` | 弓弦渐紧 + 木吱呀 | 0.20–0.28s | 2 | 游侠起手 |
| `bow_release` | 弦弹 + 箭矢破空 | 0.14–0.18s | 3 | 游侠出手 |
| `staff_cast` | 柔和魔法破空 + 高频亮音 | 0.20–0.28s | 3 | 法师 |
| `hit_blade` | 金属叮 + 肉体闷击 | 0.10–0.14s | 3 | 剑命中 |
| `hit_blunt` | 低频闷击 + 碎裂 | 0.12–0.16s | 3 | 斧/重击 |
| `hit_fist` | 柔软闷击 | 0.08–0.10s | 3 | 拳头 |
| `hit_arrow` | 尖锐穿刺 + 闷击 | 0.10–0.12s | 3 | 箭命中 |
| `hit_magic` | 空气噼啪 + 低频绽放 | 0.14–0.18s | 3 | 法术命中 |
| `hit_heavy` | 更深、更长的重击 | 0.18–0.22s | 2 | 重击/连击终结；不是暴击系统 |
| `hurt` | 呼吸 + 身体冲击 | 0.22–0.28s | 2 | 玩家受伤 |
| `hurt_shield` | 玻璃/护盾吸收 | 0.18–0.22s | 2 | 护盾吸收 |
| `dash` | 布料/空气快速掠过 | 0.16–0.20s | 2 | 冲刺/闪现 |
| `charge_heavy` | 低频渐强 + 金属摩擦 | 0.40–0.50s | 1 | 斧蓄力 |
| `cast_charge` | 上升音 + 高频亮斑 | 0.40–0.55s | 1 | 法师蓄力 |
| `heal` | 温暖上行钟音 | 0.30–0.40s | 2 | 草药/回复 |
| `potion` | 液体 + 轻钟 | 0.35–0.45s | 2 | 药水 |
| `death` | 低频坠落 + 心跳渐弱 | 1.0–1.4s | 1 | 玩家死亡（jingle 级，例外） |
| `revive` | 上行钟音 + 火焰 | 0.7–0.9s | 1 | 复活 |

#### 敌人 / Boss

| id | 目标 | 时长 | 变体 | 备注 |
| --- | --- | ---: | ---: | --- |
| `telegraph_melee` | 短促上行 tick + 低频脉冲，1–4kHz | 0.16–0.20s | 3 | 基础近战抬手，必须早于出手 |
| `telegraph_ranged` | 高音拨弦 + 空气，指向性弱 | 0.18–0.22s | 3 | 远程抬手 |
| `telegraph_elite` | 低吼 + tick，更重 | 0.24–0.30s | 2 | 精英抬手 |
| `telegraph_boss` | Boss 专属 0.35–0.8s 动机 | 0.35–0.80s | 每 Boss | 走 Warning；Boss 技能前 |
| `enemy_alert` | 短促发现玩家的低吼 | 0.18–0.24s | 2 | 只表示“发现”，不表示“马上打” |
| `enemy_strike` | 敌人武器/身体命中 | 0.14–0.20s | 3 | 近战出手 |
| `enemy_cast` | 敌方魔法释放 | 0.18–0.24s | 2 | 远程出手 |
| `enemy_death` | 身体倒下 + 灰烬 | 0.45–0.60s | 3 | 普通敌人 |
| `elite_death` | 更重、更长 | 0.60–0.80s | 2 | 精英 |
| `boss_death` | 2–3s 的 Boss 坠落/余烬 | 2.0–3.0s | 每 Boss | 走 Music/Stinger，不进 SFX 池 |

#### 世界 / 交互

| id | 目标 | 时长 | 变体 | 备注 |
| --- | --- | ---: | ---: | --- |
| `footstep_grass_1..4` | 草/土的软步 | 0.08–0.12s | 4 | 户外默认 |
| `footstep_stone_1..4` | 石板/城镇硬步 | 0.07–0.10s | 4 | 城镇/修道院 |
| `footstep_water_1..4` | 浅水/泥水 | 0.10–0.14s | 4 | 池塘/海岸/涉水 |
| `footstep_wood_1..4` | 木板/室内 | 0.08–0.11s | 4 | 营地/室内/桥 |
| `water_enter` / `water_exit` | 入水/出水 | 0.20–0.30s | 2 | 复用 `water.ogg` 思路 |
| `door_open` / `door_close` | 木门吱呀 + 门闩 | 0.30–0.50s | 2 | 接 `door` id |
| `gate_open` | 更重的木/铁闸门 | 0.50–0.70s | 2 | 营地门/围栏 |
| `gate_locked` | 门锁/推不开 | 0.20–0.30s | 2 | 提示 |
| `pickup` | 明亮小钟/硬币 | 0.12–0.18s | 3 | 普通拾取 |
| `pickup_rare` | 更长、更亮 | 0.30–0.45s | 2 | 稀有物品/誓约物 |
| `craft_complete` | 锤击 + 完成钟 | 0.30–0.45s | 2 | 制作完成 |
| `repair` | 木材/锤击 | 0.30–0.45s | 2 | 修桥 |
| `unlock` | 门闩 + 低沉钟 | 0.30–0.40s | 2 | 开闸/解锁 |
| `stele_light` | 火焰 + 钟 | 0.60–0.90s | 1 | 誓火石碑（可归 jingle） |
| `bell_toll` | 低频钟声 | 1.2–2.0s | 1 | 修道院钟（jingle 级） |
| `bell_solve` | 钟声 + 上行音 | 1.0–1.6s | 1 | 钟楼解谜 |
| `campfire_loop` | 篝火噼啪循环 | 8–15s | 1 | 2D 距离衰减或区域循环 |
| `crow` | 乌鸦 | 0.35–0.50s | 3 | 保留 id |

#### UI / Jingle

| id | 目标 | 时长 | 备注 |
| --- | --- | ---: | --- |
| `ui_hover` | 极短轻点 | 0.04–0.06s | 悬停，-8dB |
| `ui_click` | 干脆点击 | 0.05–0.08s | 普通按钮 |
| `ui_confirm` | 上行确认 | 0.10–0.15s | 主操作/购买/选择 |
| `ui_cancel` | 下行取消 | 0.08–0.12s | 返回/关闭 |
| `ui_error` | 低沉错误 | 0.15–0.20s | 不可用/物品不足 |
| `ui_open` / `ui_close` | 面板开/关 | 0.10–0.15s | 背包/设置 |
| `quest_accept` | 短上行两音 | 0.40–0.60s | 接任务 |
| `quest_complete` | 明亮三音 | 0.80–1.20s | 交任务 |
| `rank_up` | 更完整的授勋短句 | 1.40–1.80s | 冒险者等级提升 |
| `oath_choose` | 低沉钟 + 火焰 | 1.00–1.50s | 誓约选择 |
| `save` | 轻钟 | 0.30–0.50s | 手动保存；自动保存静音 |
| `jingle_victory` | 普通战斗胜利 | 1.20–1.60s | 战斗结束 |
| `jingle_boss_victory` | Boss 胜利 | 2.0–4.0s（契约例外） | 与 banner 对齐 |
| `jingle_defeat` | 失败 | 1.60–2.00s | 玩家死亡 |
| `jingle_chapter` | 章节完成 | 1.60–2.00s | 序章完成/新章节 |
| `jingle_oath` | 誓约获得 | 1.20–1.60s | 战后誓约 |

> 时长上限：SFX ≤0.6s；UI ≤0.2s；jingle ≤2.0s。Boss victory 允许 4.0s，写入契约例外并加测试。`death`/`boss_death`/`bell_toll` 作为“长 stinger”单独分类，不进普通 SFX 池。

### 9.4 Telegraph 设计（重点）

- **触发点**：所有敌人 `_start_windup()` / `_start_normal_windup()` / Boss `_start_skill()`，不是 `_execute_*()`。
- **提前量**：基础敌人 0.3s，精英 0.45s，Boss 0.35–1.2s；满足“早于出手”。
- **音色**：短、干、集中在 1–4kHz；上行 tick + 低频脉冲；无长混响尾，避免糊。
- **总线**：Warning（SFX 子 bus，+3dB）；专用 2 个 `AudioStreamPlayer`，不参与 8/12 池轮询。
- **优先级**：`PRIORITY_TELEGRAPH = 100`；即使 20 个命中音同时播放，telegraph 也不会被抢。
- **距离**：420px 内可听；超过 420px 不播，避免远处敌人刷屏。
- **重复**：同一敌人 0.15s 内不重复；不同敌人可以叠，但池内最多 2 个 telegraph 同时。
- **与 `enemy_alert` 区分**：发现玩家用 `enemy_alert`（短低吼），抬手用 `telegraph_*`（上行 tick）。玩家可以凭声音判断“被发现了”还是“要挨打了”。

### 9.5 脚步材质（按你的要求做细）

常用材质 4 个变体，稀有材质 2–3 个；每个变体单独 WAV，避免同一段反复。

| id | 中文 | 主要出现场景 | 音色目标 |
| --- | --- | --- | --- |
| `grass` | 草地 | 灰杉村外、101 草地、林地边缘 | 软、干、短，轻微“沙” |
| `tall_grass` | 高草/灌木 | 白桦林地、路边高草 | 更密，有叶片摩擦 |
| `dirt` | 土路/干土 | 土路、营地空地、110/120 道路 | 松、颗粒感，低频少 |
| `mud` | 泥地 | 池塘边、海岸泥地、雨后 | 湿、黏，带一点水声 |
| `leaves` | 落叶 | 白桦林地、落叶路 | 脆、碎，随机性强 |
| `stone` | 石板/石路 | 白鹿镇、修道院、101 石阶 | 硬、短，带一点回响 |
| `gravel` | 碎石/瓦砾 | 海岸、废墟、山径 | 松散、颗粒、轻微滑动 |
| `wood` | 木地板 | 室内、营地木台 | 空、板响 |
| `plank` | 木桥/木板 | 桥、码头 | 更空，有低频共鸣 |
| `sand` | 沙滩 | 海岸 | 软、沙沙、闷 |
| `ash` | 灰烬/火山灰 | 赤烬海岸、烬冠岛 | 细、闷，带余烬 |
| `shallow_water` | 浅水 | 池塘、海岸浅滩 | 水花 + 踏步 |
| `deep_water` | 深水/涉水 | 河流、海边 | 更重的水阻 |
| `boat` | 船甲板 | 海路 | 湿木、吱呀 |
| `carpet` | 地毯/布 | 室内 | 软，几乎无声 |
| `metal` | 金属格栅 | 灯塔、机械 | 金属响、短 |
| `cave` | 洞穴/岩石 | 山洞、Boss 岛 | 硬、回响 |

**场景默认材质**（没有 SurfaceZone 时兜底）：

| 场景 | 默认材质 | 覆盖 zone |
| --- | --- | --- |
| 灰杉村户外 | `grass` | 村道 `dirt`、屋内 `wood`/`carpet` |
| 白鹿镇 | `stone` | 公会/屋内 `wood`、花坛 `dirt` |
| 101 山径 | `stone` | 草地 `grass`、碎石 `gravel`、落叶 `leaves` |
| 神谕山谷 | `stone` | 草地 `grass`、浅水 `shallow_water` |
| 110/120/130/140 道路 | `dirt` | 草地 `grass`、碎石 `gravel`、落叶 `leaves` |
| 白桦林地 | `grass` | 高草 `tall_grass`、土路 `dirt`、木台 `wood`、桥 `plank`、池塘 `shallow_water` |
| 失誓修道院 | `stone` | 草地 `grass`、碎石 `gravel`、室内 `wood`/`carpet` |
| 赤烬海岸 | `sand` | 碎石 `gravel`、灰烬 `ash`、浅水 `shallow_water`、深水 `deep_water`、码头 `plank`、船 `boat` |
| 烬冠岛 | `ash` | 岩石 `stone`/`cave`、碎石 `gravel`、木台 `wood` |
| 海路 `sailing_mode` | `boat` | 落水/涉水 `deep_water` |

- **检测方式**：场景默认 + `SurfaceZone` Area2D 覆盖。在 `pond.tscn`、`water_world.tscn`、`camp_floor.tscn`、`bridge.tscn`、`second_camp_floor.tscn`、码头/船/沙滩/灰烬地等加 zone；玩家用脚底小 Area2D 检测重叠。不做 tile 级 metadata（当前 tileset 没有地形标签，改造成本高）。
- **节奏**：走路 0.48s，跑动 0.32s，涉水 0.40s；起步立即播第一步，不再等 0.5s。
- **变化**：常用材质 4 个样本，稀有 2–3 个；pitch ±1 半音，volume ±1.5dB；同一样本不连续重复（`AudioStreamRandomizer` 默认避免立即重复）。
- **玩家节点**：把 `WalkSound` 改成 `FootstepPlayer`，`max_polyphony=3`；`WalkSoundTimer` 改为由脚本按速度控制间隔。
- **水面**：`sailing_mode` 用 `boat`/`deep_water`；入水/出水各播一次 `water_enter/exit`。

### 9.6 UI / 门 / 任务 / 誓约

- **UI**：新增 `globals/ui_audio.gd` autoload，监听 `SceneTree.node_added`，自动给所有 `Button` 挂 `mouse_entered`/`pressed`，播 `ui_hover`/`ui_click`。主操作按钮（新游戏/继续/确认/购买）额外播 `ui_confirm`。这样不用改 7 个 UI 脚本的每个 `_button()`。
- **门**：`gate.gd`、`fence_gate.gd`、`lighthouse_interior.gd`、`wreck_interior.gd`、修道院礼拜堂门、`prologue_scene_base.travel_to()` 的室内外切换，接 `door_open`/`gate_open`。
- **任务**：`quest_system.gd` 的 `state_changed`/`adventure_rank_changed` 信号接 `quest_accept`/`quest_complete`/`rank_up`；授勋替换现在的 `craft`。
- **誓约**：`oath_choice.gd` 选择时 `oath_choose`；石碑 `oath_stele.gd` 用 `stele_light`。
- **保存**：手动保存 `save`；自动保存静音，避免频繁响。
- **死亡/复活**：`player.gd` 的 `died` / `revive_at_camp` 接 `death`/`revive` + `AudioDirector` 的 DEFEAT 状态。

### 9.7 池、优先级、抢占

`Sfx` 池从 8 扩到 12，另设：

| 池 | 数量 | 用途 | 抢占规则 |
| --- | ---: | --- | --- |
| `_players` | 12 | 普通 SFX | 按 priority/age 抢占最低优先级最旧 |
| `_warning_players` | 2 | telegraph / 危险 | 永不抢占；同 tick 最多 2 个 |
| `_ui_players` | 2 | UI | UI bus，不参与战斗抢占 |

优先级：

```text
100  telegraph / danger / player death
80   player hurt / heal / dash
60   player attack / hit
40   enemy attack / death
20   pickup / craft / world
0    ambient one-shots
```

- 每个 id 20ms repeat cap（脚步除外），防止同一帧连发。
- 每个池播放器 `max_polyphony=1`；脚步播放器 `max_polyphony=3`。
- 抢占时记录日志（debug），契约测试可以断言“telegraph 未被抢”。
- 位置：继续用全局 `AudioStreamPlayer` + 距离音量；不引入 `AudioStreamPlayer2D`，避免相机/监听器配置和 4.7 `area_mask` 的坑。

---

## 10. 目录、命名、导入规范

### 10.1 目录

```text
audio/
  music/
    main/<region>_main.ogg
    boss/boss_<id>.ogg
    menu.ogg
    world_map.ogg
    menu.ogg
    world_map.ogg
  sfx/
    player/<id>_<n>.wav
    enemy/<id>_<n>.wav
    world/<id>_<n>.wav
    ui/<id>_<n>.wav
    footsteps/<material>_<n>.wav
    stinger/<id>.wav
  ambience/<region>_<layer>.ogg
  _legacy/2026-12-07/...
```

- 旧文件不直接覆盖：先 `git mv` 到 `audio/_legacy/2026-12-07/`，再放新文件。
- `audio/_legacy/.gdignore`，避免 Godot 继续导入旧素材。
- 新文件命名全小写、下划线；变体从 1 开始。
- 不把音频散落到 `graphics/` 或场景目录。

### 10.2 导入设置

| 类型 | 格式 | 采样率 | 声道 | 循环 | 压缩 | 备注 |
| --- | --- | ---: | --- | --- | --- | --- |
| SFX one-shot | WAV | 44100 | mono | 关 | PCM 16 | 峰值 ≤ -3dBFS，尾巴自然衰减 |
| 脚步 | WAV | 44100 | mono | 关 | PCM 16 | 0.08–0.14s |
| UI | WAV | 44100 | mono | 关 | PCM 16 | 峰值 -6dBFS |
| 音乐 | OGG Vorbis | 44100 | stereo | 开 | quality 0.6–0.7 | `bpm`/`bar_beats` 写入 |
| 环境 | OGG Vorbis | 44100 | stereo | 开 | quality 0.5–0.6 | 30–60s |
| Jingle | WAV/OGG | 44100 | stereo | 关 | PCM/Vorbis | 峰值 -2dBFS |

- 所有 SFX 先在生成阶段归一化，不在代码里逐个调音量。
- 现有 `Sfx.VOLUME_DB = -7` 可以保留作为总 offset，但新套件按“组内相对响度”设计；不要用 -18dB 这种硬编码去压 telegraph。

### 10.3 生成工具链

- `tools/audio/generate_audio.py`（新增）：numpy/scipy/soundfile，离线合成，确定性 seed。
  - 原生支持写 OGG Vorbis（已实测 `soundfile` 可写 `format='OGG', subtype='VORBIS'`）。
  - 不需要 ffmpeg；`earshot` 仍未安装，所以 Phase 1 不做真实录音 foley。
  - 每个 cue 一个 seed；输出 `docs/audio_manifest.json`（id、路径、时长、峰值、RMS、循环点、BPM）。
- 如果后续要真实脚步/命中/环境，再安装 `earshot` + `ffmpeg`，用 `earshot make` 生成，替换对应文件；不阻塞当前阶段。

---

## 11. 实施顺序（确认后执行）

### Phase 1：Bus + AudioDirector 骨架 + 音量接口（不改玩法）

**文件**
- 新增 `default_bus_layout.tres`
- 新增 `globals/audio_director.gd`，`project.godot` 加 autoload
- 修改 `globals/settings.gd`：5 个音量、`gain²`、保存/读取
- 修改 `scenes/ui/settings_panel.gd`：音乐/环境/界面滑杆
- 新增 `tests/audio/check_audio_buses.gd`（复制技能脚本）
- 新增 `tests/audio/check_audio_contract.gd`（先检查 id/文件/bus，允许暂缺音乐）
- 修改 `scenes/level/ambience.gd`：bus 改 `Ambience`（先不换素材）
- 修改 `scenes/player/player.tscn` / `player.gd`：AxeSound/WalkSound 显式 bus（可选，`_ready` 已有）

**验证**
- `check_audio_buses.gd` 输出 `unknown 0`，退出 0。
- 启动游戏，设置面板 5 个滑杆都能改变对应 bus；0 时静音。
- 存档 `settings.cfg` 写入/读取正确；`savegame.json` 不变。
- 游戏可正常游玩。

**试听清单**
- 主菜单 → 设置：拖动音乐/音效/环境/界面滑杆，确认只影响对应类别（此阶段音乐还没有，先用环境音/按钮验证）。
- 白桦林地：环境音从 SFX 改到 Ambience 后，音效滑杆不再控制环境音。

### Phase 2：BGM 系统 + 主曲 / Boss 曲

**文件**
- `audio/music/main/**`、`audio/music/boss/**` 新 OGG
- `globals/audio_director.gd`：区域表、双播放器、场景监听、combat stinger、indoor/pause
- Boss 脚本：`_activate`/`_reveal_boss`/阶段/`_die` 加 `AudioDirector` 调用
- `scenes/level/ambience.gd` 或 AudioDirector：环境层
- `docs/audio_manifest.json`

**验证**
- 每个区域进图 1.5s 内听到主曲；遇敌只播 stinger，主曲不断；脱战恢复环境音。
- Boss 显形/死亡与 banner 对齐；阶段用 stinger/层，不换曲；无爆音/断层。
- 主菜单/世界地图有曲。
- 循环点试听 3 次无可听断层。

**试听清单**
- 新游戏 → 灰杉村（`grayfir_main`）→ 东门袭击（`combat_stinger` + 主曲继续）→ 回村。
- 白鹿镇（`white_deer_main`）→ 101 山径（`sacred_path_main`）→ 神谕山谷（`sacred_valley_main`）。
- 白桦林地（`birch_main`）→ 莫尔（`boss_moir`）→ 50% 血（`boss_phase`）→ 死亡（`jingle_boss_victory`）。
- 修道院（`abbey_main`）→ 罗兰（`boss_roland`）。
- 海岸（`coast_main`）→ 斯卡（`boss_ska`）。
- 烬冠岛（`island_main`）→ 格鲁姆（`boss_grum`）→ 瓦洛斯（`boss_valos`）。

### Phase 3：战斗 SFX 重做

**文件**
- `audio/sfx/player/**`、`enemy/**`、`stinger/**`
- `globals/sfx.gd`：新 id、池 12、Warning 2、优先级、repeat cap、alias
- `scenes/player/player.gd`：武器区分、重击/连击、蓄力、受击、治疗、死亡
- `scenes/prologue/prologue_projectile.gd`：远程命中
- `scenes/enemy/enemy.gd`：抬手 telegraph、远程 cast、死亡变体
- `scenes/prologue/prologue_enemy.gd`、`scenes/coast/coast_enemy.gd`、`scenes/monastery/monastery_enemy.gd`：抬手/出手/死亡
- Boss 脚本：技能 telegraph、阶段 stinger、死亡
- `audio/_legacy/2026-12-07/`：旧文件备份

**验证**
- 基础敌人抬手 0.3s 前能听到 telegraph；连续 10 次攻击不丢预警。
- 剑/斧/拳头/弓/法术的挥击和命中可区分。
- 远程命中不再静音。
- 斧头普通攻击不再无声。
- 玩家受伤/护盾/治疗/死亡有反馈。
- `warn/danger/craft` 的新旧 id 都能解析。

**试听清单**
- 灰杉村木桩/敌人：剑、斧、拳头各打 5 次；听 `swing_*` + `hit_*`。
- 游侠射箭、法师火球：听 `bow_release`/`staff_cast` + `hit_arrow`/`hit_magic`。
- 被敌人打：`hurt`；护盾：`hurt_shield`；喝药：`potion`；死亡：`death`。
- 基础敌人抬手：`telegraph_melee`；精英：`telegraph_elite`；Boss：`telegraph_boss`。

### Phase 4：世界/脚步/UI/环境收尾

**文件**
- `audio/sfx/world/**`、`footsteps/**`、`ui/**`、`ambience/**`
- `globals/ui_audio.gd`（新增 autoload）
- `scenes/player/player.gd` + 地图/场景：脚步材质、SurfaceZone
- `scenes/level/gate.gd`、`fence_gate.gd`、`lighthouse_interior.gd`、`wreck_interior.gd`、`monastery.gd`：门
- `globals/quest_system.gd`：任务/授勋
- `scenes/ui/oath_choice.gd`、`scenes/level/oath_stele.gd`：誓约/石碑
- `scenes/level/campfire.gd` + 地图：篝火循环
- `scenes/level/pickup_item.gd`、`lost_bag.gd`、`bridge.gd`：拾取/修复

**验证**
- 草地/石板/水/木板四类脚步可听出差异；跑动间隔更短；连续 8 步不机械重复。
- 按钮 hover/click/confirm/cancel 有反馈，不刺耳。
- 开门/开闸有声音；门锁有失败音。
- 任务接取/完成/授勋/誓约有 jingle。
- 篝火/鸟/风/海/虫按区域铺开；环境音不盖对话/战斗。

**试听清单**
- 白桦营地草地 → 木地板 → 池塘水 → 桥木板，各走 8 步。
- 主菜单/设置/暂停/背包：hover/click/confirm/cancel。
- 灰杉村木门/营地闸门/修道院礼拜堂门：开门/锁门。
- 接任务 → 完成 → 授勋：`quest_accept`/`quest_complete`/`rank_up`。
- 白桦营地篝火：近距离/远距离音量衰减。

---

## 12. 测试与验收

### 12.1 自动检查

```bat
:: 1. bus 名称检查（技能自带）
"C:\Users\Lenovo\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path . ^
  --script "C:\Users\Lenovo\.claude\skills\godot-audio\assets\check_audio_buses.gd"

:: 2. 项目内契约检查（Phase 1 新增）
"C:\Users\Lenovo\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path . ^
  --script "res://tests/audio/check_audio_contract.gd"

:: 3. 场景 smoke
"C:\Users\Lenovo\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path . --quit-after 300
```

`check_audio_contract.gd` 至少检查：

- 所有 bus 名称存在，`bus != "Master"`（除 Master）。
- 代码里 `Sfx.play("...")` 的字面量 id 都能在 `STREAMS`/manifest 找到。
- 所有 manifest 路径存在；时长、循环、BPM 符合预算。
- 旧 id 别名全部可解析；`door` 不再是 0 调用（Phase 4 后）。
- telegraph 播放器存在且 `bus == "Warning"`。
- `AudioDirector` 的区域表覆盖所有可玩场景；未知场景有 fallback。
- 测试输出计数（programs/cues/events/missing），不允许“无输出退出 0”。

### 12.2 播放 smoke / 压力

- Dummy 驱动下 `play` 后 0.1s `playing == true`。
- 1 秒内触发 40 次 `hit_*`，telegraph 仍 `playing == true`；普通池没有超过 12 个并发。
- 同一 id 20ms 内重复触发被 cap。
- 场景切换 10 次，音乐播放器不泄漏（节点数稳定）。

### 12.3 响度/听感

- Python 测峰值/RMS；有 ffmpeg 后再跑 `ebur128` 复核 LUFS。
- 试听必须覆盖：耳机、外放、低音量；重点听 telegraph 是否穿透、脚步是否重复、循环点是否断层、Boss 阶段是否爆音。
- 没有 `earshot` 时，不能声称“真实感录音”；只能说程序化合成 + 现有素材。

### 12.4 存档

测试前：

```bat
copy "%APPDATA%\Godot\app_userdata\HeroJourney\savegame.json" ^
     "%APPDATA%\Godot\app_userdata\HeroJourney\savegame.json.bak"
```

测试后恢复：

```bat
copy "%APPDATA%\Godot\app_userdata\HeroJourney\savegame.json.bak" ^
     "%APPDATA%\Godot\app_userdata\HeroJourney\savegame.json"
```

音量设置写 `user://settings.cfg`，不进 `savegame.json`；测试音量后不需要恢复存档。

---

## 13. 风险与规避

| 风险 | 影响 | 规避 |
| --- | --- | --- |
| 程序化 BGM 听起来“电子/重复” | 破坏黄昏/低饱和氛围 | 用室内乐+低合成音色；每区共享动机但换配器；先做 2–3 首试听再批量生成 |
| 19 首曲目仍然偏多 | Phase 2 拖长 | 先做 3–4 首主曲 + 2 Boss 试听；确认后再批量；道路共享和声骨架 |
| 音乐盖住 telegraph | 玩家挨打不知道为什么 | 主曲/打击层留 2–5kHz 空位；telegraph 走 Warning +3dB；混音试听 |
| OGG 循环点有断层 | 探索时出戏 | 渲染时折返混响尾；20ms 交叉淡化；逐首试听 3 次 |
| Boss 阶段 crossfade 爆音 | 战斗节奏断 | 0.8–1.0s fade；阶段 stinger 先 duck；Master limiter |
| 旧场景大面积改 id | 回归风险 | 旧 id 全部保留别名；先加新 id，再逐文件替换；每步跑 smoke |
| 脚步 SurfaceZone 漏铺 | 材质错误/默认音 | 场景默认材质兜底；只给水/木板/桥加 zone；漏了也不会静音 |
| `Sfx.play` headless 早退 | 无法自动测播放 | 契约测试查 id/文件/时长；播放测试加 `debug_force_playback` |
| 运行时补 bus 与布局文件冲突 | bus 顺序/重复 | 布局文件定义全部 bus；`_ensure_sfx_bus` 只在缺失时补；测试 bus 数量 |
| 覆盖旧素材无法回退 | 丢失参考 | 先 `git mv` 到 `_legacy/2026-12-07/`；不删除；`.gdignore` |

---

## 14. 已确认决策与剩余确认（2026-12-07）

已确认：

1. **音乐规模**：每关一首主 BGM + Boss 一首 Boss BGM；普通战斗不换曲；新手村（灰杉村）共用一首；神谕山谷单独一首；总量 **19 首**。重点做 SFX 堆叠。
2. **音乐风格**：灰杉村 A/B/C 试听已清理；需要时重新生成后再选。小 Boss 已确定使用 `miniboss_skeleton_ORIGINAL`（最早批准的 8 小节骨架）。
3. **音量滑杆**：5 个（总/音乐/音效/环境/界面）。
4. **脚步材质**：做细，材质表见 9.5；常用 4 变体，稀有 2–3 变体。
5. **Telegraph bus**：按推荐，新增内部 `Warning` bus（SFX 子 bus，+3dB）+ 2 个专用播放器。
6. **现有环境音**：Phase 1 保留 11.75s 循环作为 fallback；Phase 2 重做 30–60s 立体声。
7. **`music.mp3`**：已确认“过于欢快”，不符合西幻冒险；**废弃不用**。等新曲生成后移入 `_legacy/`，不直接删。
8. **真实感**：确认使用 earshot + ffmpeg 做脚步/命中/门/水/环境；当前环境没有 `ffmpeg`，也没有 `earshot` CLI，我会先安装到独立 venv，并把结果告诉你；安装失败时退回程序化合成，不阻塞。

仍需你确认：

- 风格选 **A / B / C**（试听文件见上）。
- `music.mp3` 是否保留。
- 是否接受 **19 首**的范围（12 主曲 + 5 Boss + 菜单/世界地图 2）。

---

## 附录 A：全部 `Sfx.play` 调用点（106 行）

| 文件 | 行 | 调用 |
| --- | ---: | --- |
| `globals/quest_system.gd` | 617 | `Sfx.play("craft", 0.72, 1.5)` |
| `scenes/boss/birch_mage.gd` | 92 | `Sfx.play("warn", 0.8, -8.0)` |
| `scenes/boss/birch_mage.gd` | 114 | `Sfx.play("danger", 0.65, 0.0)` |
| `scenes/boss/birch_mage.gd` | 142 | `Sfx.play("danger", 0.6, 0.0)` |
| `scenes/boss/birch_mage.gd` | 232 | `Sfx.play("warn", 1.05, -3.0)` |
| `scenes/boss/birch_mage.gd` | 300 | `Sfx.play("enemy_strike", 0.9, -3.0)` |
| `scenes/boss/birch_mage.gd` | 340 | `Sfx.play("enemy_strike", 0.75, -2.0)` |
| `scenes/boss/birch_mage.gd` | 354 | `Sfx.play("danger", 1.05, -4.0)` |
| `scenes/boss/birch_mage.gd` | 396 | `Sfx.play("enemy_strike", 0.8, -4.0)` |
| `scenes/boss/birch_mage.gd` | 410 | `Sfx.play("dash", 1.0, -6.0)` |
| `scenes/boss/birch_mage.gd` | 565 | `Sfx.play("danger", 0.7, 0.0)` |
| `scenes/boss/birch_mage.gd` | 611 | `Sfx.play("enemy_death", 0.52, 0.0)` |
| `scenes/boss/boss.gd` | 211 | `Sfx.play("warn")` |
| `scenes/boss/boss.gd` | 295 | `Sfx.play("enemy_strike", 0.7, 0.0)` |
| `scenes/boss/boss.gd` | 569 | `Sfx.play("danger", 0.7, 0.0)` |
| `scenes/boss/valos.gd` | 71 | `Sfx.play("danger", 0.35, 0.0)` |
| `scenes/coast/coast.gd` | 828 | `Sfx.play("craft", 1.0, 1.5)` |
| `scenes/coast/coast.gd` | 842 | `Sfx.play("craft", 1.0, 1.5)` |
| `scenes/coast/coast.gd` | 852 | `Sfx.play("craft", 1.0, 1.5)` |
| `scenes/coast/coast.gd` | 916 | `Sfx.play("craft", 1.0, 1.5)` |
| `scenes/coast/coast.gd` | 931 | `Sfx.play("warn", 0.9, -8.0)` |
| `scenes/coast/coast.gd` | 943 | `Sfx.play("craft", 1.0, 1.5)` |
| `scenes/coast/coast.gd` | 1494 | `Sfx.play("danger", 0.55, 0.0)` |
| `scenes/coast/coast_enemy.gd` | 209 | `Sfx.play("enemy_strike", 0.9, -6.0)` |
| `scenes/coast/coast_enemy.gd` | 243 | `Sfx.play("warn", 1.35, -18.0)` |
| `scenes/coast/coast_enemy.gd` | 260 | `Sfx.play("warn", 1.3, -12.0)` |
| `scenes/coast/coast_enemy.gd` | 364 | `Sfx.play("warn", 1.25, -12.0)` |
| `scenes/coast/coast_enemy.gd` | 393 | `Sfx.play("enemy_strike", 0.95, -10.0)` |
| `scenes/coast/coast_enemy.gd` | 401 | `Sfx.play("enemy_strike", 0.75, -6.0)` |
| `scenes/coast/coast_enemy.gd` | 408 | `Sfx.play("enemy_strike", 1.05, -8.0)` |
| `scenes/coast/coast_enemy.gd` | 498 | `Sfx.play("enemy_death", 0.95, -8.0)` |
| `scenes/coast/fence_gate.gd` | 98 | `Sfx.play("craft", 1.0, 1.5)` |
| `scenes/coast/lighthouse_interior.gd` | 151 | `Sfx.play("craft", 1.0, 1.5)` |
| `scenes/coast/lighthouse_interior.gd` | 216 | `Sfx.play("craft", 1.0, 1.5)` |
| `scenes/coast/sea_route.gd` | 129 | `Sfx.play("craft", 1.15, 1.0)` |
| `scenes/coast/ska.gd` | 148 | `Sfx.play("danger", 0.55, 0.0)` |
| `scenes/coast/ska.gd` | 276 | `Sfx.play("warn", 1.0, -4.0)` |
| `scenes/coast/ska.gd` | 286 | `Sfx.play("warn", 1.15, -5.0)` |
| `scenes/coast/ska.gd` | 297 | `Sfx.play("warn", 0.9, -3.0)` |
| `scenes/coast/ska.gd` | 307 | `Sfx.play("warn", 1.2, -6.0)` |
| `scenes/coast/ska.gd` | 340 | `Sfx.play("sword", 0.8, -2.0)` |
| `scenes/coast/ska.gd` | 364 | `Sfx.play("enemy_strike", 0.7, -2.0)` |
| `scenes/coast/ska.gd` | 377 | `Sfx.play("enemy_strike", 0.62, -3.0)` |
| `scenes/coast/ska.gd` | 394 | `Sfx.play("danger", 0.8, -8.0)` |
| `scenes/coast/ska.gd` | 503 | `Sfx.play("danger", 0.45, 2.0)` |
| `scenes/coast/ska.gd` | 524 | `Sfx.play("enemy_death", 0.55, 0.0)` |
| `scenes/coast/wreck_interior.gd` | 129 | `Sfx.play("craft", 1.0, 1.5)` |
| `scenes/coast/wreck_interior.gd` | 171 | `Sfx.play("craft", 1.0, 1.5)` |
| `scenes/enemy/enemy.gd` | 458 | `Sfx.play("enemy_strike", float(TIER_PITCH[region_tier]), -9.0)` |
| `scenes/enemy/enemy.gd` | 517 | `Sfx.play("enemy_death", float(TIER_PITCH[region_tier]) * 0.92, -6.0)` |
| `scenes/level/ambience.gd` | 92 | `Sfx.play("danger", 1.0, -1.0)` |
| `scenes/level/bridge.gd` | 178 | `Sfx.play("warn", 0.9, -10.0)` |
| `scenes/level/bridge.gd` | 211 | `Sfx.play("craft")` |
| `scenes/level/bridge.gd` | 278 | `Sfx.play("danger", 0.75, -6.0)` |
| `scenes/level/bridge.gd` | 390 | `Sfx.play("pickup")` |
| `scenes/level/crafting_ui.gd` | 323 | `Sfx.play("craft")` |
| `scenes/level/crow.gd` | 46 | `Sfx.play("crow", randf_range(0.95, 1.12)` |
| `scenes/level/lost_bag.gd` | 32 | `Sfx.play("pickup")` |
| `scenes/level/oath_stele.gd` | 104 | `Sfx.play("craft", 1.0, 2.0)` |
| `scenes/level/pickup_item.gd` | 49 | `Sfx.play("pickup")` |
| `scenes/level/tracking_quest.gd` | 116 | `Sfx.play("warn", 0.9, -12.0)` |
| `scenes/level/tracking_quest.gd` | 143 | `Sfx.play("pickup", 1.25, -14.0)` |
| `scenes/level/tracking_quest.gd` | 176 | `Sfx.play("warn", 0.95, -8.0)` |
| `scenes/monastery/monastery.gd` | 744 | `Sfx.play("warn", 0.8, -6.0)` |
| `scenes/monastery/monastery.gd` | 749 | `Sfx.play("craft", 1.0, 2.0)` |
| `scenes/monastery/monastery.gd` | 1521 | `Sfx.play("danger", 0.55, 0.0)` |
| `scenes/monastery/monastery_enemy.gd` | 189 | `Sfx.play("warn", 1.35, -18.0)` |
| `scenes/monastery/monastery_enemy.gd` | 318 | `Sfx.play("warn", 1.25, -12.0)` |
| `scenes/monastery/monastery_enemy.gd` | 336 | `Sfx.play("enemy_strike", 0.95, -10.0)` |
| `scenes/monastery/monastery_enemy.gd` | 340 | `Sfx.play("enemy_strike", 1.05, -8.0)` |
| `scenes/monastery/monastery_enemy.gd` | 399 | `Sfx.play("enemy_death", 0.95, -8.0)` |
| `scenes/monastery/still_sworn.gd` | 147 | `Sfx.play("danger", 0.6, 0.0)` |
| `scenes/monastery/still_sworn.gd` | 281 | `Sfx.play("warn", 0.8, -3.0)` |
| `scenes/monastery/still_sworn.gd` | 293 | `Sfx.play("warn", 1.05, -4.0)` |
| `scenes/monastery/still_sworn.gd` | 305 | `Sfx.play("warn", 0.9, -3.0)` |
| `scenes/monastery/still_sworn.gd` | 330 | `Sfx.play("sword", 0.9, -3.0)` |
| `scenes/monastery/still_sworn.gd` | 349 | `Sfx.play("enemy_strike", 0.8, -2.0)` |
| `scenes/monastery/still_sworn.gd` | 362 | `Sfx.play("sword", 1.0, -2.0)` |
| `scenes/monastery/still_sworn.gd` | 475 | `Sfx.play("enemy_death", 0.62, 0.0)` |
| `scenes/player/player.gd` | 338 | `Sfx.play("punch")` |
| `scenes/player/player.gd` | 343 | `Sfx.play("sword")` |
| `scenes/player/player.gd` | 367 | `Sfx.play("hit")` |
| `scenes/player/player.gd` | 406 | `Sfx.play("hit")` |
| `scenes/player/player.gd` | 417 | `Sfx.play("sword")` |
| `scenes/player/player.gd` | 421 | `Sfx.play("punch", 1.25)` |
| `scenes/player/player.gd` | 510 | `Sfx.play("charge")` |
| `scenes/player/player.gd` | 511 | `Sfx.play("sword" if profession == "warrior" else "dash", 0.9)` |
| `scenes/player/player.gd` | 551 | `Sfx.play("dash")` |
| `scenes/player/player.gd` | 628 | `Sfx.play("charge")` |
| `scenes/player/player.gd` | 651 | `Sfx.play("hit")` |
| `scenes/player/player.gd` | 683 | `Sfx.play("sword")` |
| `scenes/player/player.gd` | 843 | `Sfx.play("hurt", 0.6)` |
| `scenes/player/player.gd` | 850 | `Sfx.play("hurt")` |
| `scenes/player/player.gd` | 1225 | `Sfx.play("heal")` |
| `scenes/player/player.gd` | 1250 | `Sfx.play("heal")` |
| `scenes/player/player.gd` | 1271 | `Sfx.play("heal")` |
| `scenes/prologue/east_gate.gd` | 72 | `Sfx.play("danger", 0.7, 0.0)` |
| `scenes/prologue/east_gate.gd` | 164 | `Sfx.play("danger", 0.42, 0.0)` |
| `scenes/prologue/prologue_enemy.gd` | 150 | `Sfx.play("warn", 1.35, -12.0)` |
| `scenes/prologue/prologue_enemy.gd` | 163 | `Sfx.play("enemy_strike", 1.1, -8.0)` |
| `scenes/prologue/prologue_enemy.gd` | 237 | `Sfx.play("warn", 0.72)` |
| `scenes/prologue/prologue_enemy.gd` | 254 | `Sfx.play("enemy_strike", 0.72, -2.0)` |
| `scenes/prologue/prologue_enemy.gd` | 275 | `Sfx.play("warn", 0.9, -4.0)` |
| `scenes/prologue/prologue_enemy.gd` | 303 | `Sfx.play("warn", 0.62, -2.0)` |
| `scenes/prologue/prologue_enemy.gd` | 312 | `Sfx.play("enemy_strike", 0.62, 0.0)` |
| `scenes/prologue/prologue_enemy.gd` | 397 | `Sfx.play("enemy_death", 0.72 if is_boss else 1.05, -2.0 if is_boss else -8.0)` |

合计：**106** 行，分布在 **26** 个文件。

## 附录 B：旧素材备份清单

Phase 3/4 覆盖前，以下文件 `git mv` 到 `audio/_legacy/2026-12-07/`（保留 `.import`，并加 `.gdignore`）：

```text
audio/music.mp3
audio/step.mp3
audio/water.ogg
audio/axe.wav
audio/hoe.wav
audio/sfx_step_grass_l.flac
audio/ambient/ambient_birds.wav
audio/ambient/ambient_wind.wav
audio/ambient/ambient_dread.wav
audio/sfx/charge.wav
audio/sfx/craft.wav
audio/sfx/crow.wav
audio/sfx/danger.wav
audio/sfx/dash.wav
audio/sfx/door.wav
audio/sfx/enemy_death.wav
audio/sfx/enemy_strike.wav
audio/sfx/heal.wav
audio/sfx/hit.wav
audio/sfx/hurt.wav
audio/sfx/pickup.wav
audio/sfx/punch.wav
audio/sfx/sword.wav
audio/sfx/warn.wav
```

## 附录 C：当前验证命令与输出（2026-12-07）

```text
# bus 静态检查
buses in layout: Master; unknown bus references: 5
EXIT=1

# 运行时探针
AUDIO_PROBE buses=["Master", "SFX"]
AUDIO_PROBE player_bus_after_set=SFX

# Godot 资源长度探针
audio/music.mp3           63.312s  loop=false
audio/step.mp3             0.4429s loop=false
audio/water.ogg            0.4731s loop=false
audio/axe.wav              0.6667s loop_mode=0
audio/hoe.wav              0.6667s loop_mode=0
audio/sfx_step_grass_l.flac  LOAD_FAIL (no loader)
```
