# HeroJourney 项目约定

## 项目

- Godot 4.7.2，2D 俯视角硬边像素，基准 480×270，4 倍放大到 1920×1080。
- Godot 可执行文件：`C:\Users\Lenovo\Desktop\Godot_v4.7.2-stable_win64.exe`
- 主要区域：灰杉村、白鹿镇、101 神谕山径、神谕山谷、白桦林地、失誓修道院、赤烬海岸、烬冠岛。
- 当前分支：`zzw`。工作区已有未提交修改，不要覆盖、回退或重写这些文件。

## 当前任务（2026-12-04 起）

视觉美化 **Phase 0 + Phase 1**，严格按 `docs/视觉美化总体方案.md` 执行。

- Phase 0：`scenes/visual/` 基础设施、shader、headless 编译检查、截图工具已完成。
- Phase 1：实际样板在 `scenes/maps/birch_woodland_overworld.tscn` 的出生点，已完成视觉重排：
  - 隐藏占位 `CampFloor` 砖地。
  - 新增 `spawn_ground.png` 草地/土路/池塘覆盖层。
  - 新增 `birch_visuals.gd`：树、草簇、花、石头、帐篷、篝火、雾、萤火、池塘水面。
  - 返回门换成白桦木牌；底部 `CampGate` 和 `CampFence` 已删除/隐藏，南侧整段开放。
  - 营地西/北/东三面用白桦树线围出边界，树线内有连续碰撞墙；南侧不封。
  - 清除了出生点覆盖层下方旧水面碰撞；池塘有可见碰撞边界。
  - 野外去掉马赛克斑驳，补了野草/蕨/花/土路边缘草；海岸边缘加了 `coast_bank` 岸线 tile。
  - 最终截图：`docs/visual/captures/spawn_final.png`、`coast_edge.png`；对比：`spawn_compare.png`。
- Boss 岛与浓雾也已完成第一版：
  - `scenes/visual/boss_visuals.gd` 负责岛上的黑曜石柱、余烬、局部光和 Boss 氛围。
  - `boss_fog.tscn` 改为分形云噪声雾墙；上沿停在断桥下方，断桥可见；`force_clear()` 保证 Boss 战无残留雾。
  - `ArenaCurtain` 改为细能量帷幕；第一个 Boss `birch_mage.gd` 的钟声环/粒子/震屏已加。
  - 对比：`docs/visual/captures/boss_compare.png`。
- 不要回退以上视觉层；继续打磨或复制到其他地图前先读方案第 14 节。
- 其他地图、资产重绘暂不处理。

## 必读

1. `docs/视觉美化总体方案.md` —— 唯一执行依据，参数、区域氛围、验收标准都在里面。
2. `docs/monster_pixel_style.md` —— 像素美术规范。
3. `docs/visual/lookdev/10_dusk.png` —— 视觉基准图。
4. `scenes/lookdev/lookdev_runner.tscn` —— 已跑通的 lookdev 沙盒，可参考实现。
5. `docs/项目记忆_HeroJourney.md` —— 从上一会话移植的项目记忆：当前状态、关键文件、不要回退的内容、验收命令。

不要凭记忆假设项目结构；先读文件再回答。

## 工作方式

- **先给计划**：文件清单、每一步做什么、怎么验证、预期风险。等用户确认后再改文件。
- **一次只做一小步**：Mood 控制器 → 篝火光照 → 水面 shader → 装饰层 → 粒子 → 后期。每步结束后报告。
- 每步必须提供：`git diff --stat`、截图路径、实际运行过的命令和输出。
- 不覆盖用户已有的未提交修改；不主动 commit，除非用户明确要求。
- **提交中禁止出现 Claude**：任何 GitHub 提交的 commit message、author、committer、Co-Authored-By 等贡献者信息中，都不允许出现 Claude（或 Claude Code）；不要添加 Claude 署名/贡献者 trailer。
- 不改战斗、碰撞、任务、存档逻辑。
- 不依赖 godot MCP（当前连接不稳定）；直接编辑 `.tscn`/`.gd`，用 Godot headless 验证。
- 测试前备份 `user://savegame.json`，测试后恢复。
- 新增素材、shader、场景放在方案文档约定的目录，不散落。
- 生成的设计图、参考图、坐标分析图一律放进项目 `docs/visual/` 下（如 `docs/visual/concept/`），不要生成到桌面；无用的中间图及时删除。

## 验收

- 视觉：480×270 4x 放大、单一焦点、低饱和大地色、无硬边斜条纹、UI 可读。
- 技术：所有 shader 编译通过；同屏 Light2D ≤ 8；粒子 ≤ 300；1080p 目标 60fps。
- 流程：before/after 截图；`git diff` 只包含预期文件；游戏可正常游玩、存档不变。
