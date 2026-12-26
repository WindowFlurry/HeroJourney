extends "res://scenes/prologue/prologue_scene_base.gd"

const SAND: Texture2D = preload("res://graphics/coast/sand.png")
const BASALT: Texture2D = preload("res://graphics/coast/basalt.png")
const LAVA: Texture2D = preload("res://graphics/coast/lava.png")
const SEA: Texture2D = preload("res://graphics/coast/sea.png")
const WOOD: Texture2D = preload("res://graphics/coast/wood.png")
const BONE_FLOOR: Texture2D = preload("res://graphics/coast/bone_floor.png")
const ASH: Texture2D = preload("res://graphics/coast/ash.png")
const WET_SAND: Texture2D = preload("res://graphics/coast/wet_sand.png")
const CHARRED: Texture2D = preload("res://graphics/coast/charred.png")
const SEAWEED_GROUND: Texture2D = preload("res://graphics/coast/seaweed_ground.png")
const STONE_PATH: Texture2D = preload("res://graphics/coast/stone_path.png")
const SHIP_WALL: Texture2D = preload("res://graphics/coast/ship_wall.png")
const SHIPWRECK: Texture2D = preload("res://graphics/coast/shipwreck.png")
const SHIPWRECK_MAIN := preload("res://scenes/visual/assets/coast/galleon.png")
const SHIPWRECK_SMALL: Texture2D = preload("res://graphics/coast/shipwreck_small.png")
const BROKEN_MAST: Texture2D = preload("res://graphics/coast/broken_mast.png")
const TORN_SAIL: Texture2D = preload("res://graphics/coast/torn_sail.png")
const PIER := preload("res://scenes/visual/assets/coast/jetty.png")
const TENT := preload("res://scenes/visual/assets/coast/canvas_tent.png")
const CAMPFIRE := preload("res://scenes/visual/assets/birch/fire.png")
const SIGNPOST: Texture2D = preload("res://graphics/coast/signpost.png")
const CARGO: Texture2D = preload("res://graphics/coast/cargo.png")
const BARREL: Texture2D = preload("res://graphics/coast/barrel.png")
const CRATE := preload("res://scenes/visual/assets/birch/crate.png")
const PLANKS: Texture2D = preload("res://graphics/coast/planks.png")
const SEAWEED: Texture2D = preload("res://graphics/coast/seaweed.png")
const TIDE_POOL: Texture2D = preload("res://graphics/coast/tide_pool.png")
const BASALT_COLUMN: Texture2D = preload("res://graphics/coast/basalt_column.png")
const CAVE_MOUTH: Texture2D = preload("res://scenes/visual/assets/coast/cave_mouth_refined.png")
const CRYSTAL: Texture2D = preload("res://graphics/coast/crystal.png")
const DRAGON_SKULL: Texture2D = preload("res://graphics/coast/dragon_skull.png")
const RIBCAGE: Texture2D = preload("res://graphics/coast/ribcage.png")
const BRAZIER := preload("res://scenes/visual/assets/final_island/brazier_refined.png")
const LANTERN_POST := preload("res://scenes/visual/assets/birch/lamp.png")
const KEEPER_HUT: Texture2D = preload("res://scenes/visual/assets/coast/keeper_hut_refined.png")
const WHALE_BONES: Texture2D = preload("res://graphics/coast/whale_bones.png")
const GULL: Texture2D = preload("res://graphics/coast/gull.png")
const CRAB: Texture2D = preload("res://graphics/coast/crab.png")
const SHELLS: Texture2D = preload("res://graphics/coast/shells.png")
const ANCHOR: Texture2D = preload("res://graphics/coast/anchor.png")
const PILGRIM: Texture2D = preload("res://scenes/visual/assets/actors/pilgrim.png")
const LIGHTHOUSE: Texture2D = preload("res://graphics/coast/lighthouse.png")
const LIGHTHOUSE_SHORT := preload("res://scenes/visual/assets/coast/beacon_off.png")
const DOOR := preload("res://scenes/visual/assets/coast/hatch.png")
const TIDE_KEY: Texture2D = preload("res://graphics/coast/tide_key.png")
const TIDE_GATE := preload("res://scenes/visual/assets/coast/lock.png")
const DRAGONBONE: Texture2D = preload("res://graphics/coast/dragonbone.png")
const BONE_PILE: Texture2D = preload("res://graphics/coast/bone_pile.png")
const DRIFTWOOD: Texture2D = preload("res://graphics/coast/driftwood.png")
const LAVA_VENT: Texture2D = preload("res://graphics/coast/lava_vent.png")
const ALTAR: Texture2D = preload("res://graphics/coast/altar.png")
const CHEST: Texture2D = preload("res://graphics/coast/chest.png")
const SEA_ROCK: Texture2D = preload("res://graphics/coast/sea_rock.png")
const DEAD_TREE := preload("res://scenes/visual/assets/abbey/tree.png")
const RUBBLE: Texture2D = preload("res://graphics/monastery/rubble.png")
const CANDLE: Texture2D = preload("res://graphics/monastery/candle.png")
const GRAVESTONE: Texture2D = preload("res://graphics/monastery/gravestone.png")
const GLOW: Texture2D = preload("res://graphics/fx/glow_white.png")
const COAST_GROUND := preload("res://scenes/visual/assets/coast/salt_shore.png")
const DECOR_BONE_POST: Texture2D = preload("res://scenes/visual/assets/coast/decor_bone_waypost.png")
const DECOR_ROPE_POST: Texture2D = preload("res://scenes/visual/assets/coast/decor_rope_post.png")
const DECOR_RIB_BONES: Texture2D = preload("res://scenes/visual/assets/coast/decor_rib_bones.png")
const DECOR_ASH_DRIFT: Texture2D = preload("res://scenes/visual/assets/coast/decor_ash_drift.png")
const DECOR_SALT_PATCH: Texture2D = preload("res://scenes/visual/assets/coast/decor_salt_patch.png")
const DECOR_FOAM_A: Texture2D = preload("res://scenes/visual/assets/coast/decor_foam_strip_a.png")
const DECOR_FOAM_B: Texture2D = preload("res://scenes/visual/assets/coast/decor_foam_strip_b.png")
const DECOR_OBSIDIAN: Texture2D = preload("res://scenes/visual/assets/coast/decor_obsidian_shard.png")
const DECOR_RUNE_SLAB: Texture2D = preload("res://scenes/visual/assets/coast/decor_rune_slab.png")
const DECOR_DEAD_BUSH: Texture2D = preload("res://scenes/visual/assets/coast/decor_dead_salt_bush.png")

const ENEMY_SCENE: PackedScene = preload("res://scenes/coast/coast_enemy.tscn")
const BOSS_SCENE: PackedScene = preload("res://scenes/coast/ska.tscn")
const STELE_SCENE: PackedScene = preload("res://scenes/level/oath_stele.tscn")
const FENCE_GATE_SCENE: PackedScene = preload("res://scenes/coast/fence_gate.tscn")
const MIRROR_SCRIPT: Script = preload("res://scenes/coast/beam_mirror.gd")
const COAST_VISUALS_SCRIPT: Script = preload("res://scenes/visual/coast_visuals.gd")

const TILE_CHOICES: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0),
	Vector2i(4, 0), Vector2i(5, 0), Vector2i(6, 0), Vector2i(7, 0),
]

const NAV_CELL := 32
const NAV_MIN := Vector2(64, 48)
const NAV_MAX := Vector2(2336, 1776)

const ENTRANCE := Vector2(240, 1500)
const RETURN_ZONE := Rect2(64.0, 1490.0, 176.0, 82.0)
const RETURN_LABEL := "返回 · 赤烬驿道"
const WRECK_DOOR_ZONE := Rect2(912.0, 1366.0, 76.0, 80.0)
const LIGHTHOUSE_DOOR_ZONE := Rect2(662.0, 742.0, 76.0, 78.0)
const CHECKPOINT := Vector2(780, 860)
const PILGRIM_POS := Vector2(300, 1450)
const WATCH_LOG_POS := Vector2(1200, 340)
const WRECK_DOOR_POS := Vector2(950, 1455)
const TIDE_GUARD_POS := Vector2(1450, 920)
const TIDE_KEY_POS := Vector2(1450, 790)
const TIDE_FENCE_CENTER := Vector2(1450, 820)
const TIDE_FENCE_WIDTH := 160.0
const TIDE_FENCE_GATE_WIDTH := 44.0
const TIDE_FENCE_DEPTH := 56.0
const TIDE_FENCE_HINT_CENTER := Vector2(1450, 830)
const TIDE_FENCE_HINT_RADIUS := 112.0
const LIGHTHOUSE_POS := Vector2(700, 800)
const LIGHTHOUSE_INTERACT := Vector2(700, 806)
const CAVE_CHEST_POS := Vector2(310, 470)
const VAULT_CHEST_POS := Vector2(1610, 1350)
const BOSS_GATE_RECT := Rect2(1720, 650, 40, 100)
const BOSS_POS := Vector2(2040, 720)
const STELE_POS := Vector2(2040, 470)
const ARENA_RECT := Rect2(1760, 400, 540, 600)
const ARENA_CENTER := Vector2(2030, 700)
const ARENA_SAFE_RADIUS := 190.0
const ARENA_OUTER_RADIUS := 250.0
const AREA_RECT_ARENA := Rect2(1760, 400, 540, 600)
const AREA_RECT_CAVE := Rect2(220, 380, 340, 320)
const AREA_RECT_LIGHTHOUSE_CAMP := Rect2(560, 700, 320, 220)
const AREA_RECT_ASH_CLIFF := Rect2(220, 48, 1520, 332)
const AREA_RECT_WHALE_BONES := Rect2(700, 900, 460, 220)
const AREA_RECT_BEACH_CAMP := Rect2(64, 1220, 456, 352)
const AREA_RECT_WRECK_BAY := Rect2(520, 1220, 930, 352)
const AREA_RECT_VAULT := Rect2(1530, 1300, 160, 160)
const AREA_BEACH_Y := 1220.0


const BEACON_LIT := preload("res://scenes/visual/assets/coast/beacon_on.png")
const BEACON_ORIGIN := Vector2(700, 679)
const BONE_INLAY := preload("res://scenes/visual/assets/coast/bone_inlay.png")
const RED_TIDE := preload("res://scenes/visual/assets/coast/red_tide.png")
const SHORE_GLINT := preload("res://scenes/visual/shaders/shore_glint.gdshader")


# 巨型分段肋骨：左右和上方围合，作为竞技场尺度框架。
class ArenaRibFrame extends Node2D:
	func _rib(p0: Vector2, p1: Vector2, p2: Vector2, width: float, bone: Color, light: Color) -> void:
		var pts := PackedVector2Array()
		for i in 33:
			var t := float(i) / 32.0
			pts.append(p0 * (1.0 - t) * (1.0 - t) + p1 * 2.0 * (1.0 - t) * t + p2 * t * t)
		var shadow := PackedVector2Array()
		for p in pts:
			shadow.append(p + Vector2(3, 3))
		draw_polyline(shadow, Color(0.06, 0.055, 0.05), width + 6.0, false)
		draw_polyline(pts, bone, width, false)
		var hi := PackedVector2Array()
		for p in pts:
			hi.append(p + Vector2(-1, -2))
		draw_polyline(hi, light, maxf(1.0, width * 0.22), false)
		for i in range(1, 4):
			var p: Vector2 = pts[i * 8]
			draw_circle(p, width * 0.65, bone)
			draw_circle(p - Vector2(1, 1), width * 0.3, light)

	func _draw() -> void:
		for k in 3:
			var off := float(k) * 13.0
			_rib(Vector2(-250 + off, 300), Vector2(-330 + off, 30), Vector2(-120 + off, -230), 9.0 - k * 2.0,
				Color(0.22, 0.21, 0.19), Color(0.42, 0.39, 0.33))
			_rib(Vector2(250 - off, 300), Vector2(330 - off, 30), Vector2(120 - off, -230), 9.0 - k * 2.0,
				Color(0.22, 0.21, 0.19), Color(0.42, 0.39, 0.33))
		_rib(Vector2(-130, -245), Vector2(0, -340), Vector2(130, -245), 8.0,
			Color(0.24, 0.23, 0.20), Color(0.44, 0.40, 0.34))


# 四座潮汐骨柱：phase 2 时变红，作为安全环的四个角标。
class ArenaPylons extends Node2D:
	func _draw() -> void:
		for dx in [-132.0, 132.0]:
			for dy in [-132.0, 132.0]:
				var p := Vector2(dx, dy)
				draw_rect(Rect2(p - Vector2(3, 18), Vector2(6, 21)), Color(0.24, 0.21, 0.17))
				draw_rect(Rect2(p - Vector2(5, 22), Vector2(10, 4)), Color(0.55, 0.50, 0.40))
				draw_rect(Rect2(p - Vector2(2, 27), Vector2(4, 5)), Color(0.72, 0.18, 0.09))
				draw_circle(p - Vector2(0, 25), 4.0, Color(0.82, 0.22, 0.10, 0.55))

const BOSS_TIDE_RECTS: Array[Rect2] = [
	Rect2(1760, 400, 90, 600),
	Rect2(2210, 400, 90, 600),
	Rect2(1850, 400, 360, 100),
	Rect2(1850, 900, 360, 100),
]
const MIRROR_DATA := [
	{
		"id": "cliff",
		"pos": Vector2(1150, 260),
		"target": Vector2(1150, 120),
		"target_facing": 3,
		"initial": 0,
		"label": "崖顶铜镜",
		"guard": "menhir_golem",
		"guard_pos": Vector2(1150, 330),
		"adds": [
			["dragonfire_digger", Vector2(1070, 300)], ["dragonfire_digger", Vector2(1230, 300)],
			["ash_feather", Vector2(1070, 220)], ["ash_feather", Vector2(1230, 220)],
		],
		"leash": Rect2(1010, 140, 280, 280),
		"alarm_offsets": [Vector2(-80, 70), Vector2(80, 70), Vector2(0, 90)],
		"flag": "coast_mirror_cliff",
		"guard_flag": "coast_mirror_cliff_guard",
	},
	{
		"id": "cave",
		"pos": Vector2(360, 580),
		"target": Vector2(520, 580),
		"target_facing": 0,
		"initial": 1,
		"label": "海蚀洞铜镜",
		"guard": "menhir_golem",
		"guard_pos": Vector2(440, 560),
		"adds": [
			["ash_feather", Vector2(290, 610)], ["ash_feather", Vector2(470, 610)],
			["slag_skink", Vector2(300, 540)], ["slag_skink", Vector2(500, 540)],
		],
		"leash": Rect2(240, 400, 300, 280),
		"alarm_offsets": [Vector2(-70, 60), Vector2(70, 60), Vector2(0, -70)],
		"flag": "coast_mirror_cave",
		"guard_flag": "coast_mirror_cave_guard",
	},
	{
		"id": "wreck",
		"pos": Vector2(1035, 1230),
		"target": Vector2(1200, 1230),
		"target_facing": 0,
		"initial": 1,
		"label": "沉船桅杆铜镜",
		"guard": "cinder_falcon",
		"guard_pos": Vector2(1120, 1230),
		"adds": [
			["gamehound", Vector2(980, 1230)], ["gamehound", Vector2(1200, 1230)],
			["ash_feather", Vector2(940, 1240)], ["ash_feather", Vector2(1180, 1240)],
		],
		"leash": Rect2(900, 1200, 320, 120),
		"alarm_offsets": [Vector2(-100, 0), Vector2(100, 0), Vector2(160, 0)],
		"flag": "coast_mirror_wreck",
		"guard_flag": "coast_mirror_wreck_guard",
	},
]
const MIRROR_ALARM_KINDS := ["slag_skink", "slag_skink", "ash_feather"]
const BOSS_ADD_INTERVAL := 4.8
const BOSS_ADD_CAP := 4
const BOSS_ADD_KINDS := ["gamehound", "slag_skink", "ash_feather"]
const BOSS_ADD_POINTS: Array[Vector2] = [
	Vector2(1930, 612), Vector2(2110, 612), Vector2(1908, 788),
	Vector2(2128, 788), Vector2(2030, 575), Vector2(2030, 825),
]

var boss
var boss_started := false
var boss_phase := 1
var boss_tide_active := false
var boss_tide_damage_timer := 0.0
var _boss_add_timer := 2.0
var _boss_adds: Array[Node] = []
var gate: StaticBody2D
var gate_visual: Sprite2D
var tide_gate_open := false
var checkpoint_pos := ENTRANCE
var stele
var objective_done := false
var nav_walkable := {}
var nav_cols := 0
var nav_rows := 0
var nav_astar: AStarGrid2D

var boss_tide_overlays: Array = []

var lighthouse_glow: Sprite2D
var lighthouse_sprite: Sprite2D
var beam: Line2D
var key_sprite: Sprite2D
var key_glow: Sprite2D
var key_gate: Node2D
var objective_beacon: Sprite2D
var objective_base_tip := ""
var _objective_tip_cache := ""
var pilgrim_talked := false
var watch_log_seen := false
var cave_chest_sprite: Sprite2D
var cave_chest_label: Label
var vault_chest_sprite: Sprite2D
var vault_chest_label: Label
var mirrors := {}
var mirror_markers := {}
var mirror_alarm_ready := {}
var foam_nodes_a: Array[Sprite2D] = []
var foam_nodes_b: Array[Sprite2D] = []
var foam_anim_timer := 0.0
var foam_show_b := false


func on_scene_ready() -> void:
	add_to_group("CoastNav")
	QuestSystem.notify_area_entered("red_ash_coast")
	build_coast()
	resolve_spawn(ENTRANCE, {
		"wreck_exit": WRECK_DOOR_POS,
		"lighthouse_exit": Vector2(700, 830),
	})
	player.set_spawn_position(player.global_position)
	checkpoint_pos = player.global_position
	_build_objective_beacon()
	_apply_progress_visuals()
	show_map_title("赤烬海岸")
	if not Global.coast_intro_seen:
		Global.coast_intro_seen = true
		hud.call("show_dialog", "旁白", "先找回灯塔透镜，再校准崖顶、海蚀洞、沉船三面铜镜。透镜就在东边沉船里。")
	refresh_objective()
	SaveGame.save_game("赤烬海岸")
	if Global.third_stele_lit:
		objective_done = true
	# 多等一帧，确保潮门等后添加的静态碰撞体已经进入物理空间
	await get_tree().physics_frame
	await get_tree().physics_frame
	_build_nav_grid()
	_build_enemies()
	_build_mirrors()
	_build_boss()
	_build_stele()
	_update_objective_tracker(true)


func refresh_objective() -> void:
	if Global.third_stele_lit:
		_apply_objective("赤烬海岸已净化", "海潮誓火已经点燃")
	elif Global.ska_defeated:
		_apply_objective("点燃海潮誓火", "石碑在龙骨祭坛后方")
	elif boss_started:
		if boss_phase >= 2:
			_apply_objective("击败赤烬龙裔斯卡", "赤潮上涨，待在场地中央，躲开熔岩与火焰")
		else:
			_apply_objective("击败赤烬龙裔斯卡", "攻击头部伤害更高，躲开冲锋与火焰吐息")
	elif Global.coast_lighthouse_lit:
		if not Global.coast_beam_aligned:
			_apply_objective("校准三面灯塔铜镜", "崖顶、海蚀洞、沉船桅杆各有一面铜镜 · 只有击败守卫才能转动铜镜")
		elif not Global.coast_tide_key:
			_apply_objective("取得潮门钥匙", "只有击败高台上的守关怪物熔岩蛇蜥，才能取得潮门钥匙")
		else:
			_apply_objective("进入龙骨祭坛", "灯塔光束与潮门钥匙已经打开潮门")
	elif Global.coast_lens_found:
		_apply_objective("进入灯塔点亮灯室", "从灯塔底部的门进入，把透镜放回灯室")
	else:
		_apply_objective("找到沉船里的灯塔透镜", "从沉船南侧的舱门进入沉船")


func _apply_objective(objective_text: String, tip_text: String) -> void:
	# 任务 UI 统一走 HUD 顶部任务栏：第一行目标，第二行提示 + 方向距离。
	objective_base_tip = tip_text
	set_objective(objective_text)
	_update_objective_tracker(true)


func area_display_name_at(pos: Vector2) -> String:
	if AREA_RECT_ARENA.has_point(pos):
		return "龙骨祭坛"
	if AREA_RECT_CAVE.has_point(pos):
		return "海蚀洞"
	if AREA_RECT_LIGHTHOUSE_CAMP.has_point(pos):
		return "灯塔营地"
	if AREA_RECT_ASH_CLIFF.has_point(pos):
		return "灰烬崖"
	if AREA_RECT_WHALE_BONES.has_point(pos):
		return "鲸骨地"
	if pos.y >= AREA_BEACH_Y:
		if AREA_RECT_VAULT.has_point(pos):
			return "沉船宝库"
		if AREA_RECT_BEACH_CAMP.has_point(pos):
			return "海滩营地"
		if AREA_RECT_WRECK_BAY.has_point(pos):
			return "沉船湾"
		# 其余沙滩不单独命名，沿用正上方高台区域名。
		return "玄武岩高台"
	return "玄武岩高台"


func _draw() -> void:
	draw_rect(Rect2(-300, -300, 3000, 2400), Color(0.055, 0.045, 0.04))


func build_coast() -> void:
	# 场景氛围（CanvasModulate / 主光 / 补光 / 后期）统一由 coast_visuals.gd 的 Mood 提供。
	_add_refined_ground()

	# 高台与低滩
	_floor(Rect2(64, 48, 2272, 1132), BASALT, 801)
	_floor(Rect2(64, 1220, 2272, 360), SAND, 802)
	_floor(Rect2(64, 1580, 2272, 196), SEA, 803)
	# 地面分区：湿沙、灰烬、烧焦地、海藻地、石板路、鲸骨地
	_floor(Rect2(64, 1500, 2272, 80), WET_SAND, 820)
	_floor(Rect2(220, 780, 420, 320), ASH, 821)
	_floor(Rect2(1180, 480, 360, 360), ASH, 822)
	_floor(Rect2(1540, 700, 180, 300), CHARRED, 823)
	_floor(Rect2(900, 860, 260, 180), CHARRED, 824)
	_floor(Rect2(760, 1380, 380, 120), SEAWEED_GROUND, 825)
	_floor(Rect2(300, 1040, 470, 90), STONE_PATH, 826)
	_floor(Rect2(300, 1040, 90, 150), STONE_PATH, 827)
	_floor(Rect2(690, 960, 90, 90), STONE_PATH, 830)
	_floor(Rect2(880, 720, 840, 90), STONE_PATH, 831)
	_floor(Rect2(720, 920, 420, 180), BONE_FLOOR, 828)
	_floor(Rect2(1820, 880, 300, 100), ASH, 829)
	_floor(Rect2(920, 1420, 60, 100), WOOD, 832)
	_floor(Rect2(260, 180, 1480, 200), ASH, 833)
	_floor(Rect2(900, 250, 520, 130), CHARRED, 834)

	# 外墙
	_wall(Rect2(48, 32, 2304, 16))
	_wall(Rect2(48, 32, 16, 1760))
	_wall(Rect2(2336, 32, 16, 1760))
	_wall(Rect2(48, 1776, 2304, 16))
	# 海边礁墙
	_wall(Rect2(48, 1572, 2304, 20))

	# 高台与低滩之间的崖壁，留两处斜坡
	_wall(Rect2(64, 1180, 216, 40))
	_wall(Rect2(380, 1180, 1120, 40))
	_wall(Rect2(1600, 1180, 736, 40))
	_floor(Rect2(280, 1180, 100, 40), BASALT, 804)
	_floor(Rect2(1500, 1180, 100, 40), BASALT, 805)

	# 海蚀洞
	_floor(Rect2(240, 400, 320, 280), BONE_FLOOR, 806)
	_wall(Rect2(220, 380, 340, 20))
	_wall(Rect2(220, 400, 20, 280))
	_wall(Rect2(560, 400, 20, 280))
	_wall(Rect2(220, 680, 150, 20))
	_wall(Rect2(410, 680, 150, 20))
	_floor(Rect2(370, 680, 40, 20), BONE_FLOOR, 807)

	# 沉船宝库（可选支路，仍留在海岸地图内）
	_floor_z(Rect2(1530, 1300, 160, 140), WOOD, 810, 3)
	_wall_z(Rect2(1500, 1280, 30, 180), SHIP_WALL, 3)
	_wall_z(Rect2(1690, 1280, 30, 180), SHIP_WALL, 3)
	_wall_z(Rect2(1500, 1280, 220, 20), SHIP_WALL, 3)
	_wall_z(Rect2(1500, 1440, 90, 20), SHIP_WALL, 3)
	_wall_z(Rect2(1630, 1440, 90, 20), SHIP_WALL, 3)
	_floor_z(Rect2(1590, 1440, 40, 20), WOOD, 812, 3)

	# 灯塔前庭
	_floor(Rect2(560, 700, 320, 260), BONE_FLOOR, 813)

	# 龙骨祭坛
	_floor(Rect2(1760, 400, 540, 600), BONE_FLOOR, 814)
	_wall(Rect2(1720, 400, 40, 250))
	_wall(Rect2(1720, 750, 40, 250))
	_wall(Rect2(1720, 380, 600, 20))
	_wall(Rect2(1720, 1000, 600, 20))
	_wall(Rect2(2300, 400, 36, 600))

	_build_arena_visuals()
	_build_gate()
	_build_boss_tide_overlays()
	_build_props()
	_add_reworked_details()
	_build_visuals()


func _build_visuals() -> void:
	if get_node_or_null("Visuals") != null:
		return
	var visuals := Node2D.new()
	visuals.name = "Visuals"
	visuals.set_script(COAST_VISUALS_SCRIPT)
	add_child(visuals)


func _build_arena_visuals() -> void:
	# 圆形黑曜石祭坛 + 肋骨拱 + 潮汐骨柱（旧的中央龙骷髅不再生成）。
	add_sprite(BONE_INLAY, ARENA_CENTER)
	var ribs := ArenaRibFrame.new()
	ribs.position = ARENA_CENTER
	ribs.z_index = 0
	objects.add_child(ribs)
	var pylons := ArenaPylons.new()
	pylons.position = ARENA_CENTER
	pylons.z_index = 1
	objects.add_child(pylons)
	# 西侧桥式入口：石面 + 两侧火把
	_floor(Rect2(1640, 656, 150, 88), STONE_PATH, 835)
	for pos in [Vector2(1678, 660), Vector2(1678, 742)]:
		_prop(BRAZIER, pos, 1.2)
		_glow(pos, Color(1.0, 0.50, 0.20, 0.30), 1.2)


func _floor(_rect: Rect2, _tex: Texture2D, _seed: int) -> void:
	# 地表已改为整张烘焙 ground_refined.png，不再生成 16px 随机拼贴层。
	pass


func _floor_z(_rect: Rect2, _tex: Texture2D, _seed: int, _z: int) -> void:
	pass


func _wall(rect: Rect2) -> void:
	# Cliff faces and wave crests are painted into the ground at the same bounds.
	add_blocker(rect)


func _wall_z(rect: Rect2, tex: Texture2D, z: int) -> void:
	var layer := add_tile_area(rect, tex, TILE_CHOICES, 2, int(rect.position.x + rect.position.y * 3))
	layer.z_index = z
	add_blocker(rect)


func _prop(tex: Texture2D, pos: Vector2, prop_scale: float = 2.0, flip: bool = false) -> Sprite2D:
	var sprite := add_sprite(tex, pos, prop_scale)
	sprite.position = pos + Vector2(0, 2.0 - tex.get_height() * prop_scale * 0.5)
	sprite.flip_h = flip
	sprite.z_index = 1
	if tex in [TENT, CAMPFIRE, LANTERN_POST, BRAZIER, ALTAR, BASALT_COLUMN, DEAD_TREE, SEA_ROCK, TIDE_POOL,
			CARGO, BARREL, CRATE, SIGNPOST, CHEST, DRAGONBONE, WHALE_BONES, BONE_PILE, RUBBLE, DRIFTWOOD,
			LAVA_VENT, SHIPWRECK_SMALL, BROKEN_MAST, PLANKS, ANCHOR]:
		var sx := clampf(tex.get_width() * prop_scale / 32.0 * 0.95, 0.5, 2.6)
		var sy := clampf(0.20 + sx * 0.16, 0.24, 0.9)
		_soft_shadow(pos + Vector2(0, 1.0), Vector2(sx, sy), 0.38 if tex == ALTAR else 0.32)
	return sprite


func _prop_z(tex: Texture2D, pos: Vector2, prop_scale: float, z: int, flip: bool = false) -> Sprite2D:
	var sprite := _prop(tex, pos, prop_scale, flip)
	sprite.z_index = z
	return sprite


func _add_refined_ground() -> void:
	var ground := Sprite2D.new()
	ground.name = "CoastGroundRefined"
	ground.texture = COAST_GROUND
	var shore := ShaderMaterial.new()
	shore.shader = SHORE_GLINT
	ground.material = shore
	ground.centered = false
	ground.position = Vector2(48, 32) - Vector2(256, 144)
	ground.z_index = 0
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	objects.add_child(ground)


func _soft_shadow(pos: Vector2, size: Vector2, alpha: float = 0.42) -> void:
	var s := add_sprite(GLOW, pos, 1.0)
	s.scale = size
	s.modulate = Color(0.02, 0.02, 0.03, alpha)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.z_index = 0


func _add_polygon_blocker(points: PackedVector2Array) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var poly := CollisionPolygon2D.new()
	poly.polygon = points
	body.add_child(poly)
	objects.add_child(body)
	return body


func _decor(tex: Texture2D, pos: Vector2, z: int = 2) -> Sprite2D:
	var sprite := add_sprite(tex, pos, 1.0)
	sprite.position = pos + Vector2(0, 2.0 - tex.get_height() * 0.5)
	sprite.z_index = z
	return sprite


func _add_reworked_details() -> void:
	# 岸线白浪：2 帧交替，沿岸线连续铺设。
	for x in range(64, 2336, 64):
		var a := add_sprite(DECOR_FOAM_A, Vector2(x + 32, 1584), 1.0, Color(0.94, 0.96, 0.94))
		a.position.y += roundf(4.0 * sin(x / 43.0))
		a.modulate.a = 0.44
		a.z_index = 3
		var b := add_sprite(DECOR_FOAM_B, a.position, 1.0, a.modulate)
		b.z_index = 3
		b.visible = false
		foam_nodes_a.append(a)
		foam_nodes_b.append(b)
	# 崖壁两处斜坡口：骨桩 + 绳桩标记（不新增碰撞）。
	_decor(DECOR_BONE_POST, Vector2(296, 1172))
	_decor(DECOR_ROPE_POST, Vector2(374, 1172))
	_decor(DECOR_BONE_POST, Vector2(1516, 1172))
	_decor(DECOR_ROPE_POST, Vector2(1594, 1172))
	# 沉船湾 / 步道入口小件（稀疏）。
	_decor(DECOR_BONE_POST, Vector2(742, 1510))
	_decor(DECOR_ROPE_POST, Vector2(1010, 1502))
	# 沙滩：盐霜、鲸肋、盐枯灌木，稀疏散布。
	_decor(DECOR_RIB_BONES, Vector2(448, 1542))
	_decor(DECOR_RIB_BONES, Vector2(1340, 1548))
	_decor(DECOR_SALT_PATCH, Vector2(600, 1556))
	_decor(DECOR_SALT_PATCH, Vector2(1600, 1556))
	_decor(DECOR_SALT_PATCH, Vector2(2150, 1556))
	_decor(DECOR_DEAD_BUSH, Vector2(476, 1320))
	_decor(DECOR_DEAD_BUSH, Vector2(1042, 1304))
	_decor(DECOR_DEAD_BUSH, Vector2(1902, 1340))
	# 高台 / 灰烬崖 / 石板路 / 祭坛外圈。
	_decor(DECOR_ASH_DRIFT, Vector2(964, 636))
	_decor(DECOR_ASH_DRIFT, Vector2(1372, 572))
	_decor(DECOR_ASH_DRIFT, Vector2(836, 896))
	_decor(DECOR_ASH_DRIFT, Vector2(1652, 906))
	_decor(DECOR_ASH_DRIFT, Vector2(1272, 438))
	_decor(DECOR_RUNE_SLAB, Vector2(1004, 708))
	_decor(DECOR_RUNE_SLAB, Vector2(1452, 824))
	_decor(DECOR_RUNE_SLAB, Vector2(1648, 640))
	_decor(DECOR_OBSIDIAN, Vector2(1148, 214))
	_decor(DECOR_OBSIDIAN, Vector2(1740, 1036))
	_decor(DECOR_OBSIDIAN, Vector2(2120, 1060))
	# 光影与粒子统一由 coast_visuals.gd 构建（Mood 2 灯 + 焦点营火 + 灯塔营地辅光；5 套 / 66 个粒子）。


func _glow(pos: Vector2, color: Color, glow_scale: float = 2.0) -> void:
	var sprite := add_sprite(GLOW, pos + Vector2(0, -24), glow_scale)
	sprite.modulate = color
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.z_index = 2


func _build_gate() -> void:
	gate = add_blocker(BOSS_GATE_RECT)
	gate_visual = _prop(TIDE_GATE, Vector2(1740, 748), 1.0)
	gate_visual.z_index = 3
	gate_visual.set_meta("home", gate_visual.position)


func _build_boss_tide_overlays() -> void:
	boss_tide_overlays.clear()
	var ring := add_sprite(RED_TIDE, ARENA_CENTER)
	ring.modulate.a = 0.0
	boss_tide_overlays.append(ring)


func _build_props() -> void:
	# 入口营地：帐篷、篝火、路牌、朝圣者、断栈桥、小舟
	_prop(PIER, Vector2(170, 1626), 1.0)
	_prop(preload("res://graphics/coast/rowboat.png"), Vector2(99, 1610), 1.0)
	_prop(TENT, Vector2(360, 1442), 1.0)
	add_blocker(Rect2(324, 1430, 72, 12))
	var campfire := add_sprite(CAMPFIRE, Vector2(260, 1459))
	campfire.hframes = 3
	campfire.z_index = 1
	var flames := campfire.create_tween().set_loops()
	flames.tween_property(campfire, "frame", 2, 0.35).from(0)
	_glow(Vector2(260, 1472), Color(1.0, 0.55, 0.2, 0.3), 1.6)
	_prop(SIGNPOST, Vector2(378, 1520), 1.0)
	_prop(PILGRIM, PILGRIM_POS, 1.0)
	add_world_label("迷途的朝圣者", PILGRIM_POS + Vector2(-55, -75), 7, Color(0.9, 0.84, 0.68))
	for pos in [Vector2(600, 1530), Vector2(1080, 1545), Vector2(1480, 1520), Vector2(1780, 1545)]:
		_prop(TIDE_POOL, pos, 1.0)
	for pos in [Vector2(480, 1555), Vector2(1220, 1555), Vector2(1680, 1535)]:
		_prop(SHELLS, pos, 1.0)
	for pos in [Vector2(650, 1535), Vector2(1400, 1510)]:
		_prop(CRAB, pos, 1.0)
	for pos in [Vector2(420, 1300), Vector2(1850, 1320)]:
		_prop(GULL, pos, 1.0)

	# 沉船湾：重绘后的精修沉船（旧粗贴图/旧桅杆/旧破帆已移除）
	_soft_shadow(Vector2(962, 1418), Vector2(2.4, 0.95), 0.50)
	_soft_shadow(Vector2(848, 1444), Vector2(1.0, 0.42), 0.34)
	_prop(SHIPWRECK_MAIN, Vector2(950, 1430), 1.0)
	_prop(CARGO, Vector2(820, 1450), 1.0)
	add_blocker(Rect2(796, 1436, 48, 16))
	_prop(BARREL, Vector2(865, 1470), 1.0)
	add_blocker(Rect2(857, 1458, 16, 12))
	_prop(CRATE, Vector2(1035, 1465), 1.0)
	add_blocker(Rect2(1025, 1452, 20, 14))
	_prop(ANCHOR, Vector2(760, 1460), 1.0)
	_prop(PLANKS, Vector2(800, 1495), 1.0)
	_prop(PLANKS, Vector2(1100, 1495), 1.0)
	_prop(SEAWEED, Vector2(790, 1420), 1.0)
	_prop(SEAWEED, Vector2(1120, 1430), 1.0)
	_prop(WHALE_BONES, Vector2(1180, 1410), 1.0)
	add_blocker(Rect2(1116, 1400, 128, 12))
	# 船体碰撞沿可见船壳轮廓（不再使用 320×176 大矩形，透明边角可通行）
	_add_polygon_blocker(PackedVector2Array([
		Vector2(798, 1368), Vector2(808, 1346), Vector2(834, 1326), Vector2(878, 1310),
		Vector2(936, 1302), Vector2(998, 1304), Vector2(1050, 1318), Vector2(1086, 1338),
		Vector2(1102, 1362), Vector2(1096, 1386), Vector2(1070, 1408), Vector2(1022, 1424),
		Vector2(956, 1432), Vector2(888, 1428), Vector2(838, 1414), Vector2(808, 1394),
	]))
	var wreck_door := _prop(DOOR, Vector2(950, 1436), 1.0)
	wreck_door.z_index = 4
	add_world_label("沉船入口", Vector2(895, 1386), 7, Color(1.0, 0.84, 0.5))

	# 灯塔、守塔人小屋、石板路和灯柱（重绘资产，碰撞按可见底脚）
	_soft_shadow(Vector2(708, 800), Vector2(1.1, 0.42), 0.42)
	_soft_shadow(Vector2(610, 800), Vector2(1.3, 0.40), 0.42)
	lighthouse_sprite = _prop(LIGHTHOUSE_SHORT, LIGHTHOUSE_POS, 1.0)
	add_blocker(Rect2(670, 776, 62, 26))
	var lighthouse_door := _prop(DOOR, Vector2(700, 802), 1.0)
	lighthouse_door.z_index = 4
	lighthouse_glow = add_sprite(GLOW, BEACON_ORIGIN, 3.4)
	var halo := CanvasItemMaterial.new()
	halo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lighthouse_glow.material = halo
	lighthouse_glow.modulate = Color(1.0, 0.72, 0.3, 0.0)
	lighthouse_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	lighthouse_glow.z_index = 2
	_prop(KEEPER_HUT, Vector2(600, 800), 1.0)
	add_blocker(Rect2(552, 784, 96, 18))
	for pos in [Vector2(520, 1080), Vector2(700, 1030), Vector2(540, 930), Vector2(860, 900)]:
		_prop(LANTERN_POST, pos, 1.0)
		_glow(pos, Color(1.0, 0.7, 0.28, 0.28), 1.3)
	_prop(BRAZIER, Vector2(880, 820), 1.0)
	_glow(Vector2(880, 820), Color(1.0, 0.5, 0.18, 0.3), 1.6)
	_prop(ALTAR, CHECKPOINT, 1.2)
	_prop(CANDLE, CHECKPOINT + Vector2(-18, 10), 1.8)
	_prop(CANDLE, CHECKPOINT + Vector2(18, 10), 1.8)
	_glow(CHECKPOINT, Color(1.0, 0.62, 0.25, 0.4), 2.2)

	beam = Line2D.new()
	beam.points = PackedVector2Array([BEACON_ORIGIN, Vector2(1740, 690)])
	beam.width = 7.0
	beam.default_color = Color(1.0, 0.76, 0.34, 0.16)
	beam.z_index = 3
	beam.visible = false
	objects.add_child(beam)
	var beam_core := Line2D.new()
	beam_core.points = beam.points
	beam_core.width = 2.0
	beam_core.default_color = Color(1.0, 0.9, 0.55, 0.65)
	beam_core.z_index = 4
	beam_core.visible = false
	objects.add_child(beam_core)
	beam.set_meta("core", beam_core)

	# 海蚀洞：重绘洞口（可视开口 x370..410）；赤潮潮汐移除后不再封门，
	# 仅保留岩体两侧碰撞，洞口中间留出可通行通道。洞口贴图压在玩家上方，走进黑暗拱门时自然被遮挡。
	_soft_shadow(Vector2(390, 698), Vector2(1.35, 0.42), 0.40)
	var cave_mouth := _prop(CAVE_MOUTH, Vector2(390, 700), 1.0)
	cave_mouth.z_index = 11
	add_blocker(Rect2(320, 598, 50, 104))
	add_blocker(Rect2(410, 598, 50, 104))
	_prop(CRYSTAL, Vector2(270, 430), 1.2)
	_glow(Vector2(270, 418), Color(0.4, 0.9, 0.85, 0.25), 1.6)
	_prop(CRYSTAL, Vector2(520, 600), 1.0)
	_glow(Vector2(520, 588), Color(0.4, 0.9, 0.85, 0.22), 1.4)
	_prop(TIDE_POOL, Vector2(450, 620), 1.0)
	_prop(BONE_PILE, Vector2(300, 620), 1.0)
	_prop(WHALE_BONES, Vector2(400, 430), 0.8)
	add_blocker(Rect2(336, 420, 128, 12))
	cave_chest_sprite = _prop(CHEST, CAVE_CHEST_POS, 1.6)
	cave_chest_label = add_world_label("海蚀洞宝箱", CAVE_CHEST_POS + Vector2(-55, -40), 7, Color(0.92, 0.82, 0.56))
	_glow(Vector2(370, 640), Color(1.0, 0.55, 0.2, 0.16), 2.0)

	# 沉船宝库：小型沉船和货箱
	_prop(SHIPWRECK_SMALL, Vector2(1610, 1462), 1.0)
	_prop(BROKEN_MAST, Vector2(1660, 1365), 0.8)
	_prop(TORN_SAIL, Vector2(1665, 1320), 0.7)
	_prop_z(CARGO, Vector2(1545, 1440), 0.8, 4)
	add_blocker(Rect2(1529, 1430, 32, 12))
	_prop_z(BARREL, Vector2(1680, 1440), 1.0, 4)
	add_blocker(Rect2(1672, 1428, 16, 12))
	_prop(PLANKS, Vector2(1580, 1470), 1.0)
	_prop(SEAWEED, Vector2(1520, 1450), 1.0)
	vault_chest_sprite = _prop_z(CHEST, VAULT_CHEST_POS, 1.5, 4)
	vault_chest_label = add_world_label("沉船宝箱", VAULT_CHEST_POS + Vector2(-55, -40), 7, Color(0.92, 0.82, 0.56))

	# 龙骨祭坛：只保留北侧祭坛与装饰；中央龙骷髅和中央肋骨已移除。
	_prop(ALTAR, Vector2(2040, 540), 1.5)
	_glow(Vector2(2040, 540), Color(1.0, 0.55, 0.2, 0.22), 2.2)
	# 四座火盆移进安全环内的四个方向
	for pos in [Vector2(2030, 560), Vector2(2030, 840), Vector2(1880, 700), Vector2(2180, 700)]:
		_prop(BRAZIER, pos, 1.0)
		_glow(pos, Color(1.0, 0.45, 0.18, 0.3), 1.8)
	# 外圈玄武岩柱 / 龙骨 / 熔岩喷口：只做框景，不挡中央冲锋线
	for pos in [Vector2(1830, 560), Vector2(2230, 560), Vector2(1830, 840), Vector2(2230, 840)]:
		_prop(BASALT_COLUMN, pos, 1.0)
		add_blocker(Rect2(pos.x - 10, pos.y - 14, 20, 14))
	for pos in [Vector2(1880, 520), Vector2(2180, 520), Vector2(1880, 900), Vector2(2180, 900)]:
		_prop(DRAGONBONE, pos, 1.0, pos.x > 2040.0)
	for pos in [Vector2(1870, 620), Vector2(2190, 800)]:
		_prop(LAVA_VENT, pos, 1.1)
		_glow(pos, Color(1.0, 0.36, 0.12, 0.24), 1.3)
	# 外圈残旗与符文柱板，增加龙骨祭坛的仪式感
	for pos in [Vector2(1802, 598), Vector2(2258, 598), Vector2(1802, 802), Vector2(2258, 802)]:
		var cloth := Polygon2D.new()
		cloth.polygon = PackedVector2Array([
			Vector2(-6, 0), Vector2(6, 0), Vector2(5, 22),
			Vector2(0, 17), Vector2(-5, 22),
		])
		cloth.color = Color(0.43, 0.10, 0.08, 0.96)
		cloth.position = pos
		cloth.z_index = 1
		objects.add_child(cloth)
		var trim := Line2D.new()
		trim.points = PackedVector2Array([Vector2(-5, 2), Vector2(5, 2)])
		trim.width = 1.0
		trim.default_color = Color(0.86, 0.68, 0.36, 0.9)
		trim.position = pos
		trim.z_index = 2
		objects.add_child(trim)
	for pos in [Vector2(1830, 560), Vector2(2230, 560), Vector2(1830, 840), Vector2(2230, 840)]:
		var rune := Line2D.new()
		rune.points = PackedVector2Array([Vector2(0, -8), Vector2(0, 8)])
		rune.width = 1.0
		rune.default_color = Color(0.78, 0.58, 0.28, 0.8)
		rune.position = pos + Vector2(0, -2)
		rune.z_index = 2
		objects.add_child(rune)
	_prop(BONE_PILE, Vector2(1940, 960), 1.0)
	_prop(BONE_PILE, Vector2(2140, 960), 1.0)
	_prop(WHALE_BONES, Vector2(1900, 940), 0.7)

	# 玄武岩高台：岩柱、鲸骨地、碎石、枯树
	for pos in [Vector2(500, 1170), Vector2(700, 1170), Vector2(900, 1170), Vector2(1300, 1170), Vector2(1700, 1170), Vector2(420, 900), Vector2(1200, 700), Vector2(1500, 520)]:
		_prop(BASALT_COLUMN, pos, 1.0)
		add_blocker(Rect2(pos.x - 10, pos.y - 14, 20, 14))
	_prop(WHALE_BONES, Vector2(880, 1000), 1.2)
	add_blocker(Rect2(816, 990, 128, 12))
	_prop(BONE_PILE, Vector2(760, 1050), 1.0)
	_prop(BONE_PILE, Vector2(1040, 980), 1.0)
	_prop(WHALE_BONES, Vector2(1200, 1050), 0.9)
	add_blocker(Rect2(1136, 1040, 128, 12))
	for pos in [Vector2(420, 900), Vector2(980, 980), Vector2(1350, 760), Vector2(1600, 940)]:
		_prop(SEA_ROCK, pos, 1.3, pos.x > 900.0)
		add_blocker(Rect2(pos.x - 12, pos.y - 14, 24, 14))
	for pos in [Vector2(860, 640), Vector2(1160, 820), Vector2(1480, 620)]:
		_prop(DEAD_TREE, pos, 1.0, pos.x > 1000.0)
		add_blocker(Rect2(pos.x - 6, pos.y - 12, 12, 12))
	for pos in [Vector2(380, 1080), Vector2(1260, 1100), Vector2(1660, 1080)]:
		_prop(RUBBLE, pos, 1.2)

	# 潮门钥匙围栏：钥匙缩小放在小灯座上，微弱闪光
	_prop(ALTAR, TIDE_KEY_POS + Vector2(0, 4), 1.0)
	key_sprite = _prop(TIDE_KEY, TIDE_KEY_POS, 1.2)
	key_sprite.z_index = 4
	key_glow = add_sprite(GLOW, TIDE_KEY_POS + Vector2(0, -12), 1.1)
	key_glow.modulate = Color(1.0, 0.76, 0.3, 0.22)
	key_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	key_glow.z_index = 3
	var key_pulse := create_tween().set_loops()
	key_pulse.tween_property(key_glow, "modulate:a", 0.12, 1.4)
	key_pulse.tween_property(key_glow, "modulate:a", 0.24, 1.4)
	if Global.coast_tide_key:
		key_sprite.visible = false
		key_glow.visible = false
	key_gate = FENCE_GATE_SCENE.instantiate() as Node2D
	objects.add_child(key_gate)
	key_gate.call("setup", TIDE_FENCE_CENTER, TIDE_FENCE_WIDTH, TIDE_FENCE_GATE_WIDTH,
		Global.coast_tide_guardian_defeated or Global.coast_tide_key, TIDE_FENCE_DEPTH)

	# 灰烬崖：北侧可选探索区，守夜人残记
	for pos in [Vector2(400, 260), Vector2(700, 200), Vector2(1000, 260), Vector2(1300, 200), Vector2(1600, 260)]:
		_prop(BASALT_COLUMN, pos, 1.0)
		add_blocker(Rect2(pos.x - 10, pos.y - 14, 20, 14))
	_prop(DEAD_TREE, Vector2(520, 320), 1.0, true)
	add_blocker(Rect2(514, 308, 12, 12))
	_prop(DEAD_TREE, Vector2(1120, 340), 1.0, false)
	add_blocker(Rect2(1114, 328, 12, 12))
	_prop(DEAD_TREE, Vector2(1520, 300), 1.0, true)
	add_blocker(Rect2(1514, 288, 12, 12))
	_prop(DRAGONBONE, Vector2(1000, 300), 1.0)
	add_blocker(Rect2(970, 288, 60, 12))
	_prop(KEEPER_HUT, Vector2(1280, 320), 0.9)
	add_blocker(Rect2(1253, 302, 54, 18))
	_prop(GRAVESTONE, WATCH_LOG_POS, 1.4)
	_prop(BONE_PILE, Vector2(1160, 300), 1.0)
	_prop(BONE_PILE, Vector2(1320, 350), 1.0)
	for pos in [Vector2(820, 300), Vector2(1460, 280)]:
		_prop(LAVA_VENT, pos, 1.2)
		_glow(pos, Color(1.0, 0.36, 0.12, 0.25), 1.5)
	add_world_label("守夜人残记", WATCH_LOG_POS + Vector2(-55, -42), 7, Color(0.9, 0.84, 0.68))

	# 赤潮浅滩上的残骸
	for pos in [Vector2(520, 1450), Vector2(1220, 1470), Vector2(1420, 1540)]:
		_prop(DRIFTWOOD, pos, 1.1)
	for pos in [Vector2(470, 1360), Vector2(1300, 1300), Vector2(1780, 1500)]:
		_prop(BONE_PILE, pos, 1.0)
	for pos in [Vector2(610, 1330), Vector2(1170, 1420), Vector2(1820, 1360)]:
		_prop(LAVA_VENT, pos, 1.2)
		_glow(pos, Color(1.0, 0.36, 0.12, 0.25), 1.5)
	for pos in [Vector2(520, 1450), Vector2(1220, 1470), Vector2(1420, 1540)]:
		_prop(SEAWEED, pos, 1.0)


func _apply_progress_visuals() -> void:
	if Global.coast_chest_opened:
		cave_chest_sprite.visible = false
		cave_chest_label.visible = false
		cave_chest_sprite = null
	if Global.coast_vault_opened:
		vault_chest_sprite.visible = false
		vault_chest_label.visible = false
		vault_chest_sprite = null
	if Global.coast_lighthouse_lit:
		lighthouse_sprite.texture = BEACON_LIT
		_refresh_beam_visual()
		lighthouse_glow.modulate.a = 0.8
	if (Global.coast_lighthouse_lit and Global.coast_beam_aligned and Global.coast_tide_key) or Global.ska_defeated:
		_set_gate(true)


func _set_gate(open: bool) -> void:
	tide_gate_open = open
	if gate != null:
		for child in gate.get_children():
			if child is CollisionShape2D:
				child.set_deferred("disabled", open)
	if gate_visual == null:
		return
	var home: Vector2 = gate_visual.get_meta("home", gate_visual.position)
	if open:
		if gate_visual.visible:
			var tween := create_tween()
			tween.set_parallel(true)
			tween.tween_property(gate_visual, "position:y", gate_visual.position.y - 38.0, 0.5)
			tween.tween_property(gate_visual, "modulate:a", 0.0, 0.5)
			tween.chain().tween_callback(func() -> void:
				gate_visual.visible = false
				gate_visual.position = home
				gate_visual.modulate.a = 1.0
			)
	else:
		gate_visual.visible = true
		gate_visual.position = home
		gate_visual.modulate.a = 1.0


func _set_beam(on: bool) -> void:
	if beam != null:
		beam.visible = on
		var core = beam.get_meta("core", null)
		if core != null and is_instance_valid(core):
			core.visible = on


func _open_cave_chest() -> void:
	if Global.coast_chest_opened:
		return
	Global.coast_chest_opened = true
	Global.add_item("potion", 3)
	SaveGame.save_game("赤烬海岸")
	cave_chest_sprite.visible = false
	cave_chest_label.visible = false
	cave_chest_sprite = null
	hud.call("show_notice", "海蚀洞宝箱：获得血药 ×3")
	Sfx.play("pickup", 1.05, -2.0)
	refresh_objective()


func _open_vault_chest() -> void:
	if Global.coast_vault_opened:
		return
	Global.coast_vault_opened = true
	Global.add_item("potion", 2)
	SaveGame.save_game("赤烬海岸")
	vault_chest_sprite.visible = false
	vault_chest_label.visible = false
	vault_chest_sprite = null
	hud.call("show_notice", "沉船宝箱：获得血药 ×2")
	Sfx.play("pickup", 0.95, -2.0)
	refresh_objective()


func _build_enemies() -> void:
	for entry in [
		["gamehound", Vector2(700, 1500)],
		["gamehound", Vector2(1180, 1480)],
		["ferry_strangler", Vector2(1350, 1510)],
		["ash_feather", Vector2(1150, 1300)],
		["dragonfire_digger", Vector2(550, 1420)],
		["slag_skink", Vector2(1250, 1380)],
		["ash_feather", Vector2(900, 1050)],
		["dragonfire_digger", Vector2(1200, 900)],
		["slag_skink", Vector2(1550, 800)],
		["gamehound", Vector2(1550, 620)],
		["ferry_strangler", Vector2(450, 900)],
		["ash_feather", Vector2(1120, 260)],
		["slag_skink", Vector2(820, 320)],
		["lava_span_basilisk", TIDE_GUARD_POS],
	]:
		_spawn_enemy(str(entry[0]), entry[1])


func _spawn_enemy(kind: String, pos: Vector2) -> Node2D:
	if kind == "lava_span_basilisk" and (Global.coast_tide_key or Global.coast_tide_guardian_defeated):
		return null
	var enemy := ENEMY_SCENE.instantiate() as Node2D
	if enemy == null:
		return null
	enemy.call("configure", kind)
	enemy.position = pos
	objects.add_child(enemy)
	if kind == "lava_span_basilisk":
		enemy.call("set_leash_rect", Rect2(1360, 900, 180, 100))
		enemy.connect("died", _on_tide_guardian_died)
	return enemy


func _on_tide_guardian_died() -> void:
	if Global.coast_tide_guardian_defeated:
		return
	Global.coast_tide_guardian_defeated = true
	# 守关怪死亡后，围栏提示永久失效，任何情况下都不再触发。
	Global.coast_tide_fence_hint_seen = true
	SaveGame.save_game("赤烬海岸")
	if key_gate != null and is_instance_valid(key_gate):
		key_gate.call("open")
	hud.call("show_notice", "熔岩蛇蜥倒下了，钥匙围栏打开，可以取得潮门钥匙了")
	refresh_objective()
	Sfx.play("craft", 1.0, 1.5)


func _pick_tide_key() -> void:
	if Global.coast_tide_key or not Global.coast_tide_guardian_defeated:
		return
	Global.coast_tide_key = true
	SaveGame.save_game("赤烬海岸")
	key_sprite.visible = false
	key_glow.visible = false
	hud.call("show_item", "潮门钥匙", TIDE_KEY, 1)
	Sfx.play("pickup", 1.15, -2.0)
	_try_open_tide_gate()
	refresh_objective()
	Sfx.play("craft", 1.0, 1.5)


func _try_open_tide_gate() -> void:
	if Global.ska_defeated or tide_gate_open:
		return
	if Global.coast_lighthouse_lit and Global.coast_beam_aligned and Global.coast_tide_key:
		_set_gate(true)
		Sfx.play("door", 0.85, 0.0)
		hud.call("show_notice", "灯塔光束与潮门钥匙齐备，潮门开启")
		refresh_objective()
		Sfx.play("craft", 1.0, 1.5)


func _mirror_data(id: String) -> Dictionary:
	for data in MIRROR_DATA:
		if str(data["id"]) == id:
			return data
	return {}


func _build_mirrors() -> void:
	for data in MIRROR_DATA:
		var id := str(data["id"])
		var data_pos: Vector2 = data["pos"]
		var mirror := Node2D.new()
		mirror.set_script(MIRROR_SCRIPT)
		mirror.position = data_pos
		mirror.z_index = 3
		mirror.set("facing", int(data["initial"]))
		objects.add_child(mirror)
		mirrors[id] = mirror
		var aligned := bool(Global.get(str(data["flag"])))
		if aligned:
			mirror.call("set_facing", int(data["target_facing"]))
		mirror.call("set_aligned", aligned)

		var target: Vector2 = data["target"]
		var marker := add_sprite(GLOW, target + Vector2(0, -20), 1.8)
		marker.modulate = Color(1.0, 0.82, 0.38, 0.6) if aligned else Color(0.45, 0.75, 0.85, 0.3)
		marker.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		marker.z_index = 2
		mirror_markers[id] = marker
		add_world_label(str(data["label"]), data_pos + Vector2(-55, 16), 7, Color(0.88, 0.78, 0.58))
		mirror_alarm_ready[id] = 0

		if not aligned and not bool(Global.get(str(data["guard_flag"]))):
			_spawn_mirror_guard(data)


func _spawn_mirror_guard(data: Dictionary) -> void:
	var id := str(data["id"])
	var guard_pos: Vector2 = data["guard_pos"]
	var guard := _spawn_enemy(str(data["guard"]), guard_pos)
	if guard != null:
		guard.call("set_leash_rect", data["leash"])
		guard.connect("died", _on_mirror_guard_died.bind(id))
	for entry in data["adds"]:
		var add_pos: Vector2 = entry[1]
		_spawn_enemy(str(entry[0]), add_pos)


func _on_mirror_guard_died(id: String) -> void:
	var data := _mirror_data(id)
	if data.is_empty():
		return
	var flag := str(data["guard_flag"])
	if bool(Global.get(flag)):
		return
	Global.set(flag, true)
	SaveGame.save_game("赤烬海岸")
	hud.call("show_notice", "%s的守卫倒下了，现在可以转动铜镜" % str(data["label"]))
	refresh_objective()
	Sfx.play("craft", 1.0, 1.5)


func _rotate_mirror(id: String) -> void:
	var data := _mirror_data(id)
	if data.is_empty() or bool(Global.get(str(data["flag"]))):
		return
	if not bool(Global.get(str(data["guard_flag"]))):
		hud.call("show_notice", "铜镜被守卫镇住：只有击败守卫才能转动")
		return
	var mirror = mirrors.get(id)
	if mirror == null or not is_instance_valid(mirror):
		return
	var facing := (int(mirror.get("facing")) + 1) % 4
	mirror.call("set_facing", facing)
	Sfx.play("warn", 0.9, -8.0)
	if facing == int(data["target_facing"]):
		mirror.call("set_aligned", true)
		Global.set(str(data["flag"]), true)
		SaveGame.save_game("赤烬海岸")
		var marker = mirror_markers.get(id)
		if marker != null and is_instance_valid(marker):
			marker.modulate = Color(1.0, 0.82, 0.38, 0.7)
		hud.call("show_notice", "%s已对准光束（%d/3）" % [str(data["label"]), _aligned_mirror_count()])
		refresh_objective()
		_check_beam()
		Sfx.play("craft", 1.0, 1.5)
		return

	var now := Time.get_ticks_msec()
	if now >= int(mirror_alarm_ready.get(id, 0)):
		mirror_alarm_ready[id] = now + 6000
		_spawn_mirror_alarm(id)
		hud.call("show_notice", "铜镜方向错误，惊动了海兽")
	else:
		hud.call("show_notice", "铜镜方向不对，继续转动")


func _spawn_mirror_alarm(id: String) -> void:
	var data := _mirror_data(id)
	if data.is_empty():
		return
	var base: Vector2 = data["pos"]
	var offsets: Array = data.get("alarm_offsets", [Vector2(-70, 60), Vector2(70, 60), Vector2(0, 80)])
	for i in MIRROR_ALARM_KINDS.size():
		var offset: Vector2 = offsets[i % offsets.size()]
		var pos := Global.find_reachable_position(base + offset, 48.0)
		if pos == Vector2.INF:
			continue
		var enemy := _spawn_enemy(str(MIRROR_ALARM_KINDS[i]), pos)
		if enemy != null:
			enemy.set("awake", true)


func _aligned_mirror_count() -> int:
	var count := 0
	for data in MIRROR_DATA:
		if bool(Global.get(str(data["flag"]))):
			count += 1
	return count


func _check_beam() -> void:
	if _aligned_mirror_count() < MIRROR_DATA.size():
		refresh_objective()
		return
	if Global.coast_beam_aligned:
		return
	Global.coast_beam_aligned = true
	SaveGame.save_game("赤烬海岸")
	_refresh_beam_visual()
	hud.call("show_banner", "灯塔光束贯通", "三面铜镜已对准，潮门可以开启了", 2.8)
	refresh_objective()
	_try_open_tide_gate()


func _refresh_beam_visual() -> void:
	if not Global.coast_lighthouse_lit:
		_set_beam(false)
		return
	_set_beam(true)
	var aligned := Global.coast_beam_aligned
	if beam != null:
		beam.width = 9.0 if aligned else 5.0
		beam.default_color = Color(1.0, 0.76, 0.34, 0.32) if aligned else Color(0.5, 0.75, 0.9, 0.14)
		var core = beam.get_meta("core", null)
		if core != null and is_instance_valid(core):
			core.width = 3.0 if aligned else 1.5
			core.default_color = Color(1.0, 0.9, 0.55, 0.85) if aligned else Color(0.55, 0.8, 1.0, 0.4)


func _build_boss() -> void:
	if Global.ska_defeated:
		return
	boss = BOSS_SCENE.instantiate() as Node2D
	boss.position = BOSS_POS
	objects.add_child(boss)
	boss.connect("died", _on_boss_died)
	boss.connect("phase_changed", _on_boss_phase)


func _build_stele() -> void:
	stele = STELE_SCENE.instantiate() as Node2D
	stele.set("reveal_flag", "ska_defeated")
	stele.set("lit_flag", "third_stele_lit")
	stele.set("oath_boss_id", "ska")
	stele.set("reveal_notice", "誓火石碑显现")
	stele.set("lit_notice", "海潮誓火已点燃，赤烬海岸得到净化；龙骨山的方向传来龙吼")
	stele.set("victory_title", "赤烬海岸已净化")
	stele.set("victory_location", "赤烬海岸")
	stele.set("reveal_delay", 2.0)
	stele.position = STELE_POS
	stele.scale = Vector2(1.5, 1.5)
	stele.z_index = 5
	objects.add_child(stele)


func _build_nav_grid() -> void:
	nav_walkable.clear()
	nav_cols = int((NAV_MAX.x - NAV_MIN.x) / NAV_CELL)
	nav_rows = int((NAV_MAX.y - NAV_MIN.y) / NAV_CELL)
	nav_astar = AStarGrid2D.new()
	nav_astar.region = Rect2i(0, 0, nav_cols, nav_rows)
	nav_astar.cell_size = Vector2(NAV_CELL, NAV_CELL)
	nav_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	nav_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	nav_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	nav_astar.update()
	var nav_shape := RectangleShape2D.new()
	nav_shape.size = Vector2(12, 12)
	for y in nav_rows:
		for x in nav_cols:
			var center := NAV_MIN + (Vector2(x, y) + Vector2(0.5, 0.5)) * NAV_CELL
			var params := PhysicsShapeQueryParameters2D.new()
			params.shape = nav_shape
			params.transform = Transform2D(0.0, center + Vector2(0, -5))
			params.collision_mask = 1
			params.collide_with_areas = false
			var hits := get_world_2d().direct_space_state.intersect_shape(params, 1)
			var walkable := hits.is_empty()
			nav_walkable[Vector2i(x, y)] = walkable
			if not walkable:
				nav_astar.set_point_solid(Vector2i(x, y), true)


func _nav_cell_for(pos: Vector2) -> Vector2i:
	return Vector2i(
		clampi(int((pos.x - NAV_MIN.x) / NAV_CELL), 0, maxi(nav_cols - 1, 0)),
		clampi(int((pos.y - NAV_MIN.y) / NAV_CELL), 0, maxi(nav_rows - 1, 0))
	)


func _nav_walkable(cell: Vector2i) -> bool:
	return bool(nav_walkable.get(cell, false))


func _nav_nearest_walkable(cell: Vector2i) -> Vector2i:
	if _nav_walkable(cell):
		return cell
	for radius in range(1, 5):
		for dx in range(-radius, radius + 1):
			for dy in [-radius, radius]:
				var candidate := cell + Vector2i(dx, dy)
				if _nav_walkable(candidate):
					return candidate
		for dy in range(-radius + 1, radius):
			for dx in [-radius, radius]:
				var candidate := cell + Vector2i(dx, dy)
				if _nav_walkable(candidate):
					return candidate
	return cell


func find_path(from: Vector2, to: Vector2) -> Array:
	if nav_astar == null or nav_walkable.is_empty():
		return []
	var start := _nav_nearest_walkable(_nav_cell_for(from))
	var goal := _nav_nearest_walkable(_nav_cell_for(to))
	if not _nav_walkable(start) or not _nav_walkable(goal):
		return []
	if start == goal:
		return []
	var path: Array = []
	for id in nav_astar.get_id_path(start, goal):
		var cell := Vector2i(int(id.x), int(id.y))
		path.append(NAV_MIN + (Vector2(cell.x, cell.y) + Vector2(0.5, 0.5)) * NAV_CELL)
	return path


func has_line_of_sight(from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	query.collide_with_areas = false
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	return hit.is_empty()


func _build_objective_beacon() -> void:
	objective_beacon = add_sprite(GLOW, WRECK_DOOR_POS + Vector2(0, -42), 1.0)
	objective_beacon.modulate = Color(1.0, 0.72, 0.3, 0.32)
	objective_beacon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	objective_beacon.z_index = 3
	objective_beacon.scale = Vector2(1.0, 2.8)


func _update_objective_tracker(force: bool = false) -> void:
	if objective_beacon == null or player == null:
		return
	var info := _quest_target()
	var step := int(info["step"])
	if step >= 6:
		objective_beacon.visible = false
		_set_objective_tip(objective_base_tip, force)
		return
	var target: Vector2 = info["target"]
	var delta: Vector2 = target - player.global_position
	var arrow := _direction_arrow(delta)
	var distance := int(round(delta.length() / 10.0))
	var direction_text := "%s %s %d步" % [str(info["name"]), arrow, distance]
	var tip := direction_text if objective_base_tip.is_empty() else "%s · %s" % [objective_base_tip, direction_text]
	_set_objective_tip(tip, force)
	objective_beacon.visible = true
	objective_beacon.global_position = target + Vector2(0, -42)
	var pulse := 0.26 + 0.1 * absf(sin(float(Time.get_ticks_msec()) * 0.004))
	objective_beacon.modulate = Color(1.0, 0.72, 0.3, pulse)


func _set_objective_tip(tip: String, force: bool = false) -> void:
	if not force and tip == _objective_tip_cache:
		return
	_objective_tip_cache = tip
	set_tutorial(tip)


func _quest_target() -> Dictionary:
	if not Global.coast_lens_found:
		return {"name": "沉船湾", "target": WRECK_DOOR_POS, "step": 0}
	if not Global.coast_lighthouse_lit:
		return {"name": "灯塔", "target": LIGHTHOUSE_INTERACT, "step": 1}
	if not Global.coast_beam_aligned:
		return {"name": "铜镜", "target": _quest_mirror_target(), "step": 2}
	if not Global.coast_tide_key:
		var key_target: Vector2 = TIDE_KEY_POS if Global.coast_tide_guardian_defeated else TIDE_GUARD_POS
		return {"name": "潮门钥匙", "target": key_target, "step": 3}
	if not Global.ska_defeated:
		var target: Vector2 = BOSS_POS if boss_started else Vector2(1720, 700)
		return {"name": "龙骨祭坛", "target": target, "step": 4}
	if not Global.third_stele_lit:
		return {"name": "海潮誓火", "target": STELE_POS, "step": 5}
	return {"name": "已完成", "target": player.global_position, "step": 6}


func _quest_mirror_target() -> Vector2:
	for data in MIRROR_DATA:
		if bool(Global.get(str(data["flag"]))):
			continue
		if not bool(Global.get(str(data["guard_flag"]))):
			var guard_pos: Vector2 = data["guard_pos"]
			return guard_pos
		var mirror_pos: Vector2 = data["pos"]
		return mirror_pos
	return LIGHTHOUSE_INTERACT


func _direction_arrow(delta: Vector2) -> String:
	if delta.length() < 24.0:
		return "·"
	var ax := absf(delta.x)
	var ay := absf(delta.y)
	if ax > ay * 1.8:
		return "→" if delta.x > 0.0 else "←"
	if ay > ax * 1.8:
		return "↓" if delta.y > 0.0 else "↑"
	if delta.x > 0.0 and delta.y > 0.0:
		return "↘"
	if delta.x > 0.0 and delta.y < 0.0:
		return "↗"
	if delta.x < 0.0 and delta.y > 0.0:
		return "↙"
	return "↖"


func _talk_pilgrim() -> void:
	var text := ""
	if not Global.coast_lens_found:
		text = "灯塔熄灭后，透镜被冲进了东边的沉船。沿着路牌往东走，沉船南侧的舱门可以进去。"
	elif not Global.coast_lighthouse_lit:
		text = "拿到透镜了？回西边的灯塔，把它放回灯室。灯光能驱散灰烬雾，打开龙骨祭坛的潮门。"
	elif not Global.ska_defeated:
		text = "潮门开了。斯卡就在龙骨祭坛里，它能掀起赤潮。待在场地中央，别被边缘的熔岩吞掉。"
	else:
		text = "赤潮终于退了。去点燃这片海岸的誓火石碑吧，白鹿镇的公会还在等着你的消息。"
	hud.call("show_dialog", "迷途的朝圣者", text)
	pilgrim_talked = true


func start_boss_tide() -> void:
	if boss_tide_active:
		return
	boss_tide_active = true
	for layer in boss_tide_overlays:
		if layer != null and is_instance_valid(layer):
			layer.modulate.a = 0.85
	hud.call("show_notice", "赤潮上涨，场地边缘变得危险！")


func _update_boss_tide(delta: float) -> void:
	if not boss_tide_active:
		return
	boss_tide_damage_timer -= delta
	if boss_tide_damage_timer <= 0.0:
		boss_tide_damage_timer = 0.8
		if not _in_safe_circle(player.global_position) and _in_arena_circle(player.global_position):
			player.call("take_damage", 1)


func _update_boss_adds(delta: float) -> void:
	if not boss_started or Global.ska_defeated or boss == null or not is_instance_valid(boss):
		_clear_boss_adds()
		return
	_boss_adds = _live_boss_adds()
	_boss_add_timer -= delta
	if _boss_add_timer > 0.0 or _boss_adds.size() >= BOSS_ADD_CAP:
		return
	_boss_add_timer = BOSS_ADD_INTERVAL
	var spot := _find_boss_add_spot()
	if spot == Vector2.INF:
		return
	var kind := str(BOSS_ADD_KINDS[randi() % BOSS_ADD_KINDS.size()])
	var enemy := _spawn_enemy(kind, spot)
	if enemy != null:
		enemy.set("awake", true)
		enemy.call("set_leash_rect", ARENA_RECT)
		enemy.add_to_group("BossAdds")
		enemy.add_to_group("CoastBossAdds")
		_boss_adds.append(enemy)


func _live_boss_adds() -> Array[Node]:
	var alive: Array[Node] = []
	for node in _boss_adds:
		if is_instance_valid(node) and not bool(node.get("dead")):
			alive.append(node)
	return alive


func _find_boss_add_spot() -> Vector2:
	var start := randi() % BOSS_ADD_POINTS.size()
	for offset in BOSS_ADD_POINTS.size():
		var pos := BOSS_ADD_POINTS[(start + offset) % BOSS_ADD_POINTS.size()]
		if not ARENA_RECT.has_point(pos) or not _in_arena_circle(pos):
			continue
		if player != null and pos.distance_to(player.global_position) < 62.0:
			continue
		if boss != null and is_instance_valid(boss) and pos.distance_to(boss.global_position) < 72.0:
			continue
		var occupied := false
		for node in _boss_adds:
			if is_instance_valid(node) and pos.distance_to((node as Node2D).global_position) < 42.0:
				occupied = true
				break
		if occupied:
			continue
		var shape := CircleShape2D.new()
		shape.radius = 10.0
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = shape
		query.transform = Transform2D(0, pos)
		query.collision_mask = 1
		query.collide_with_areas = false
		if get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			return pos
	return Vector2.INF


func _clear_boss_adds() -> void:
	for node in _boss_adds:
		if is_instance_valid(node):
			node.queue_free()
	_boss_adds.clear()


func _in_safe_circle(pos: Vector2) -> bool:
	return pos.distance_to(ARENA_CENTER) <= ARENA_SAFE_RADIUS


func _in_arena_circle(pos: Vector2) -> bool:
	return pos.distance_to(ARENA_CENTER) <= ARENA_OUTER_RADIUS


func _tide_fence_open() -> bool:
	if Global.coast_tide_key or Global.coast_tide_guardian_defeated:
		return true
	return key_gate != null and is_instance_valid(key_gate) and bool(key_gate.get("opened"))


func _maybe_show_tide_fence_hint() -> void:
	if Global.coast_tide_fence_hint_seen or Global.coast_tide_guardian_defeated or Global.coast_tide_key:
		return
	if _tide_fence_open():
		return
	if player.global_position.distance_to(TIDE_FENCE_HINT_CENTER) > TIDE_FENCE_HINT_RADIUS:
		return
	Global.coast_tide_fence_hint_seen = true
	hud.call("show_dialog", "旁白", "潮门钥匙被围栏锁住了。先击败高台上的熔岩蛇蜥，才能打开围栏取得钥匙。")


func on_scene_process(delta: float) -> void:
	if player == null:
		return
	# 首次靠近围栏即提示，独立于交互判定，本次运行内只触发一次。
	_maybe_show_tide_fence_hint()
	foam_anim_timer += delta
	if foam_anim_timer >= 0.45:
		foam_anim_timer = 0.0
		foam_show_b = not foam_show_b
		for s in foam_nodes_a:
			s.visible = not foam_show_b
		for s in foam_nodes_b:
			s.visible = foam_show_b
	_update_boss_tide(delta)
	_update_boss_adds(delta)
	_update_objective_tracker()
	if Global.third_stele_lit and not objective_done:
		objective_done = true
		refresh_objective()
		return

	var interact_text := "[%s]" % Settings.binding_text("interact")

	if player_in_zone(RETURN_ZONE):
		hud.call("show_interaction", "%s %s" % [interact_text, RETURN_LABEL])
		if Input.is_action_just_pressed("interact"):
			Global.return_to_white_deer_town()
		return

	if player.global_position.distance_to(PILGRIM_POS) <= 42.0:
		hud.call("show_interaction", "%s 与迷途的朝圣者交谈" % interact_text)
		if Input.is_action_just_pressed("interact"):
			_talk_pilgrim()
		return

	if not watch_log_seen and player.global_position.distance_to(WATCH_LOG_POS) <= 40.0:
		hud.call("show_interaction", "%s 阅读守夜人残记" % interact_text)
		if Input.is_action_just_pressed("interact"):
			watch_log_seen = true
			hud.call("show_dialog", "守夜人残记", "赤潮不是海。龙骨山下的东西醒来后，海水就被染红了。灯塔的光能暂时压住它，但透镜必须从沉船里取回。")
		return

	for data in MIRROR_DATA:
		var mirror_pos: Vector2 = data["pos"]
		if player.global_position.distance_to(mirror_pos) > 58.0:
			continue
		var id := str(data["id"])
		if bool(Global.get(str(data["flag"]))):
			hud.call("show_interaction", "%s · 已对准" % str(data["label"]))
			return
		if not bool(Global.get(str(data["guard_flag"]))):
			hud.call("show_interaction", "%s · 只有击败守卫才能转动铜镜" % str(data["label"]))
			return
		hud.call("show_interaction", "%s 转动%s" % [interact_text, str(data["label"])])
		if Input.is_action_just_pressed("interact"):
			_rotate_mirror(id)
		return

	if player_in_zone(WRECK_DOOR_ZONE, PLAYER_BODY_RADIUS):
		hud.call("show_interaction", "%s 进入沉船" % interact_text)
		if Input.is_action_just_pressed("interact"):
			travel_to("res://scenes/coast/wreck_interior.tscn", "entrance")
		return

	if player_in_zone(LIGHTHOUSE_DOOR_ZONE, PLAYER_BODY_RADIUS):
		hud.call("show_interaction", "%s 进入灯塔" % interact_text)
		if Input.is_action_just_pressed("interact"):
			travel_to("res://scenes/coast/lighthouse_interior.tscn", "entrance")
		return

	if not Global.coast_tide_key and Global.coast_tide_guardian_defeated and player.global_position.distance_to(TIDE_KEY_POS) <= 36.0:
		hud.call("show_interaction", "%s 拾取潮门钥匙" % interact_text)
		if Input.is_action_just_pressed("interact"):
			_pick_tide_key()
		return

	if player.global_position.distance_to(CHECKPOINT) <= 42.0:
		hud.call("show_interaction", "%s 检查营火 · 记录检查点" % interact_text)
		if Input.is_action_just_pressed("interact"):
			_set_checkpoint()
		return

	if not Global.coast_chest_opened and cave_chest_sprite != null and player.global_position.distance_to(CAVE_CHEST_POS) <= 40.0:
		hud.call("show_interaction", "%s 打开海蚀洞宝箱" % interact_text)
		if Input.is_action_just_pressed("interact"):
			_open_cave_chest()
		return

	if not Global.coast_vault_opened and vault_chest_sprite != null and player.global_position.distance_to(VAULT_CHEST_POS) <= 40.0:
		hud.call("show_interaction", "%s 打开沉船宝箱" % interact_text)
		if Input.is_action_just_pressed("interact"):
			_open_vault_chest()
		return

	if not tide_gate_open and not Global.ska_defeated and player.global_position.distance_to(Vector2(1720, 700)) <= 56.0:
		hud.call("show_interaction", "潮门被锁住了：需要校准灯塔光束与潮门钥匙")
		return

	if (
		not boss_started
		and not Global.ska_defeated
		and tide_gate_open
		and boss != null
		and is_instance_valid(boss)
		and player.global_position.x > 1800.0
		and player.global_position.y > 400.0
		and player.global_position.y < 1000.0
	):
		_start_boss()
		return

	hud.call("clear_interaction")


func _set_checkpoint() -> void:
	checkpoint_pos = CHECKPOINT
	player.set_spawn_position(CHECKPOINT)
	SaveGame.save_game("赤烬海岸灯塔")
	hud.call("show_notice", "已记录检查点")


func _start_boss() -> void:
	boss_started = true
	boss_phase = 1
	_boss_add_timer = 2.0
	_set_gate(false)
	if boss != null and is_instance_valid(boss):
		boss.call("activate")
	Sfx.play("danger", 0.55, 0.0)
	hud.call("show_banner", "赤烬龙裔 · 斯卡", "赤烬海岸的守潮者", 2.2, "boss")
	refresh_objective()


func _on_boss_phase(new_phase: int) -> void:
	boss_phase = new_phase
	if new_phase >= 2:
		start_boss_tide()
		hud.call("show_banner", "赤潮上涨！", "斯卡进入第二阶段", 2.0, "boss")
		refresh_objective()


func _on_boss_died() -> void:
	Global.ska_defeated = true
	boss_started = false
	_clear_boss_adds()
	boss_tide_active = false
	for layer in boss_tide_overlays:
		if layer != null and is_instance_valid(layer):
			layer.modulate.a = 0.0
	_set_gate(true)
	SaveGame.save_game("赤烬海岸")
	hud.call("show_banner", "斯卡倒下了", "祭坛后的誓火石碑显现了", 2.6, "victory")
	refresh_objective()
	if player != null and is_instance_valid(player) and player.has_method("set_input_locked"):
		player.call("set_input_locked", false)


func on_after_revive() -> void:
	player.global_position = checkpoint_pos
	if boss_started and not Global.ska_defeated and boss != null and is_instance_valid(boss):
		_clear_boss_adds()
		boss.call("reset_fight")
	boss_started = false
	boss_phase = 1
	boss_tide_active = false
	for layer in boss_tide_overlays:
		if layer != null and is_instance_valid(layer):
			layer.modulate.a = 0.0
	if (Global.coast_lighthouse_lit and Global.coast_beam_aligned and Global.coast_tide_key) or Global.ska_defeated:
		_set_gate(true)
	refresh_objective()
