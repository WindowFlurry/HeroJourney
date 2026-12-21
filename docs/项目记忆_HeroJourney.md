# HeroJourney 项目记忆

| 项目 | 内容 |
| --- | --- |
| 项目 | HeroJourney《赤冠之龙》 |
| 路径 | `C:\Users\Lenovo\Desktop\11.finish` |
| 引擎 | Godot 4.7.2 Stable |
| 可执行文件 | `C:\Users\Lenovo\Desktop\Godot_v4.7.2-stable_win64.exe` |
| 当前分支 | `zzw` / `main` 均已同步到 `70e6c13`（2026-12-05） |
| 远端 | `https://github.com/WindowFlurry/HeroJourney.git` |

## 1. 美术与画面规则

- 2D 俯视角硬边像素，靠分层、Y-sort、光影做 2.5D 观感。
- viewport 1920×1080，stretch scale 4，基准 480×270，纹理统一 Nearest。
- 低饱和大地色打底；高饱和只留给危险、交互、魔法、火光。
- 每屏一个视觉锚点；光源只做局部，DirectionalLight2D 不开阴影，篝火/烛火才投影。
- 像素规范见 `docs/monster_pixel_style.md`；完整方案见 `docs/视觉美化总体方案.md`。

## 2. 已完成视觉改动

### 白桦林地出生点

- 隐藏占位 `CampFloor` 砖地。
- 新增 `scenes/visual/assets/spawn_ground.png`：草地、土路、营地空地、右上角池塘。
- `scenes/visual/birch_visuals.gd` 负责：
  - 池塘水面、树、草簇、花、石头、帐篷、木桶、木箱、灯笼、篝火、雾、萤火。
  - 营地西/北/东三面用白桦树线围出边界；树线内有连续碰撞墙。
  - 删除底部 `CampGate`，隐藏 `CampFence` 并关闭碰撞；南侧整段开放。
  - 清除出生点覆盖层下方旧 `WaterWorld` / `CampMoat` 水面碰撞。
  - 海岸边缘 `coast_bank.png` 岸线砖、泡沫、石头、蕨。
  - 野外去屏幕空间马赛克，改逐像素颗粒；土路套 `dirt_ground.gdshader`。
- 返回门框换成白桦木牌；交互和 HUD 提示保留。

### Boss 岛与浓雾

- `scenes/visual/boss_visuals.gd`：黑曜石柱、碎片、余烬、局部暖光/冷光、Boss 氛围切换。
- `scenes/level/boss_fog.tscn` + `fog_dissolve.gdshader` + `fog_cloud.png`：
  - 分形云噪声雾墙，深青到浅灰绿，缓慢流动。
  - 雾墙上沿停在断桥下方，断桥始终可见。
  - 解锁后 2.8 秒噪声溶解 + 淡出；`force_clear()` 保证 Boss 战无残留雾。
- `ArenaCurtain` 改为细能量帷幕，不再是大块黑雾。
- `scenes/boss/birch_mage.gd`：钟声环、粒子、光束/诅咒/钟声震屏。
- `orb.gd`：拖尾、光晕、爆炸冲击环、粒子。
- `root_spike.gd`：出土尘雾、命中震动。
- `boss.gd`：爪击/砸地冲击环、尘雾、震屏。

## 3. 关键文件

```text
scenes/visual/birch_visuals.gd
scenes/visual/boss_visuals.gd
scenes/visual/scenery_mood.gd
scenes/visual/mood_presets.gd
scenes/visual/shaders/
scenes/visual/assets/
scenes/level/boss_fog.gd
scenes/level/boss_fog.tscn
scenes/boss/arena_curtain.tscn
scenes/boss/birch_mage.gd
scenes/boss/orb.gd
scenes/boss/root_spike.gd
scenes/boss/boss.gd
scenes/maps/birch_woodland_overworld.tscn
tools/visual/
tests/visual/
docs/视觉美化总体方案.md
```

## 4. 不要回退的内容

- 出生点 `spawn_ground.png` 覆盖层、池塘、树线边界、南侧开放。
- 已删除/隐藏的 `CampGate`、`CampFence`。
- 旧水面碰撞清理、海岸岸线砖。
- Boss 雾的分形云 shader、断桥可见的雾墙位置、`force_clear()`。
- `ArenaCurtain` 的细帷幕、Boss 攻击特效和震屏。

## 5. 验收图

```text
docs/visual/lookdev/10_dusk.png        概念基准
docs/visual/captures/spawn_final.png   营地树线边界
docs/visual/captures/coast_edge.png    地图海岸边缘
docs/visual/captures/spawn_compare.png 概念 / 营地 / 海岸
docs/visual/captures/boss_compare.png  雾锁定 / 雾消散 / Boss 冲击
```

## 6. 验证方式

```cmd
"C:\Users\Lenovo\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path . --import
"C:\Users\Lenovo\Desktop\Godot_v4.7.2-stable_win64.exe" --path . --resolution 1920x1080 --script "res://tests/visual/capture_scene.gd" -- --scene=res://scenes/maps/birch_woodland_overworld.tscn --out=res://docs/visual/captures/spawn_final.png --hide-hud
"C:\Users\Lenovo\Desktop\Godot_v4.7.2-stable_win64.exe" --path . --resolution 1920x1080 "res://tests/visual/boss_capture.tscn"
```

- 截图工具会备份并恢复 `user://savegame.json`。
- 测试前建议手动再备份一次：
  `copy "%APPDATA%\Godot\app_userdata\HeroJourney\savegame.json" "%APPDATA%\Godot\app_userdata\HeroJourney\savegame.json.bak"`
- 本次会话 godot MCP 和 blender MCP 都连接失败；改场景直接编辑 `.tscn`/`.gd`，用 headless 验证。

## 7. 已知待打磨

- 土路边缘仍是 tile 级阶梯，需要方向性过渡 tile。
- 海岸岸线砖仍偏方块，最外圈 void 边缘尚未完全柔化。
- 营地南侧开放后的引导还可以再明确（路牌/灯光）。
- 三关（白桦林地 / 失誓修道院 / 赤烬海岸）已按统一光影/装饰/音效预算完成（2026-12-21，见 `docs/视觉美化_三关光影音效统一_2026-12-21.md`）；其他区域（灰杉村、道路等）尚未复制这套规则。

## 8. 已安装技能

`godot-shaders`、`godot-tilemap`、`level-design`、`game-feel`，位于 `~/.agents/skills`，symlink 到 `~/.claude/skills`。
