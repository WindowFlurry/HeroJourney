# 三关新环境音交付（2026-12-21）

本轮为失誓修道院 / 赤烬海岸新增的全部音频素材（均为 16 秒无缝循环，mono 16-bit 44.1 kHz WAV，RMS 约 -29 dBFS）。
生成脚本：`tools/audio/generate_ambient.py`；游戏内路径：`audio/ambient/`。

| 文件 | 用途 | 听感 | 时长 | RMS | 游戏内触发 |
| --- | --- | --- | ---: | ---: | --- |
| `ambient_abbey_wind.wav` | 失誓修道院 · 室外夜风 | 低频夜风阵风 + 中频气流 + 若有若无的低声呜咽 | 16s | -29.5 dB | 入口/墓园/庭院等室外区域（y≥1040 为主） |
| `ambient_abbey_hall.wav` | 失誓修道院 · 中殿/礼拜堂低鸣 | D 小调低音管风琴式持续音簇，缓慢呼吸与失谐拍频 | 16s | -29.0 dB | 中殿/礼拜堂/钟楼等室内区域（y≤820 为主） |
| `ambient_waves.wav` | 赤烬海岸 · 海滩海浪 | 3 次涌浪循环 + 浪峰嘶声 + 低频海涌 | 16s | -29.0 dB | 低滩/海滩/沉船湾（y≥1400 为主） |
| `ambient_coast_highland.wav` | 赤烬海岸 · 高台风与余烬 | 阵风 + 低频余烬轰鸣 + 稀疏火星噼啪 | 16s | -29.5 dB | 玄武岩高台/灰烬崖/石路（y≤1180 为主） |

游戏内 `scenes/level/ambience.gd` 会把两两一组按玩家纵坐标在 220px 过渡带内平滑交叉淡入：

- 修道院：室内 `ambient_abbey_hall` ↔ 室外 `ambient_abbey_wind`（820 → 1040）
- 海岸：高台 `ambient_coast_highland` ↔ 海滩 `ambient_waves`（1180 → 1400）

试听：用浏览器打开同目录 `audition.html`，或直接播放上面的 WAV。

## 说明

- 本轮没有新增一次性音效文件：点残烛、敲钟递增音高、开箱、潮门/礼拜堂开门、乌鸦惊飞均复用项目已有 SFX（`heal` / `craft` / `pickup` / `door` / `warn` / `crow`），仅新增上述 4 个环境循环。
- 白桦林地原有的 `ambient_birds.wav` / `ambient_wind.wav` 保持不变，未包含在本交付目录中。
