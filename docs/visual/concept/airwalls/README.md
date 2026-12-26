# 神谕山径 / 神谕山谷空气墙参考图

本目录保存 2026-12-26 分析空气墙边界时生成的坐标参考图；空气墙已于同日实装。

| 文件 | 用途 |
| --- | --- |
| `route101_coordinate_grid.png` | 神谕山径整图 50 单位坐标网格 |
| `route101_walkable_mask.png` | 神谕山径可通行草地区域掩码 + 坐标网格 |
| `route101_bridge_detail.png` | 桥面开口精确范围参考（世界坐标） |
| `sacred_valley_coordinate_grid.png` | 神谕山谷整图 50 单位坐标网格 |
| `sacred_valley_clearing_mask.png` | 神谕山谷可通行空地掩码 + 坐标网格 |
| `sacred_valley_left_edge_detail.png` | 神谕山谷左侧山崖边缘放大参考 |

已实装文件：

- `scenes/maps/route_101_overworld.tscn`：`World/AirWalls` 下的 `WaterWest`、`WaterEast`、`CliffLeft`、`CliffRight`，保留桥面开口与南北出口。
- `scenes/maps/sacred_valley_overworld.tscn`：`World/AirWalls` 下的 `CliffTop`、`CliffLeft`、`CliffRight`，只保留南侧入口通道；三座职业石碑与出口保持可达。
- 回归测试：`tests/sacred_air_walls_smoke.gd`。

约束：后续生成的参考图/设计图不得再放在桌面，统一放入项目 `docs/visual/` 下。
