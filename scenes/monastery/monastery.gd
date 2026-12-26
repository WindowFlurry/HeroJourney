extends "res://scenes/prologue/prologue_scene_base.gd"

const ENTRANCE_ART := preload("res://scenes/visual/assets/abbey/entrance.png")
const CHURCHYARD := preload("res://scenes/visual/assets/abbey/churchyard.png")
const CHAPEL := preload("res://scenes/visual/assets/abbey/chapel.png")
const RELIC := preload("res://scenes/visual/assets/abbey/relic.png")
const TOWER := preload("res://scenes/visual/assets/abbey/tower.png")
const COURT := preload("res://scenes/visual/assets/abbey/court.png")
const GARDEN := preload("res://scenes/visual/assets/abbey/garden.png")
const STEPS := preload("res://scenes/visual/assets/abbey/steps.png")
const PASSAGE := preload("res://scenes/visual/assets/abbey/passage.png")
const WALL := preload("res://scenes/visual/assets/abbey/wall.png")
const BUTTRESS := preload("res://scenes/visual/assets/abbey/buttress.png")
const CHAPEL_GATE := preload("res://scenes/visual/assets/abbey/chapel_gate.png")
const ROSE := preload("res://scenes/visual/assets/abbey/rose.png")
const PLINTH := preload("res://scenes/visual/assets/abbey/plinth.png")
const NAVE := preload("res://scenes/visual/assets/abbey/nave.png")
const PILLAR := preload("res://scenes/visual/assets/abbey/pillar.png")
const PEW := preload("res://scenes/visual/assets/abbey/pew.png")
const VOTIVES := preload("res://scenes/visual/assets/abbey/votives.png")
const CANDLE := preload("res://scenes/visual/assets/abbey/candle_off.png")
const CANDLE_LIT := preload("res://scenes/visual/assets/abbey/candle_on.png")
const OUTSKIRTS := preload("res://scenes/visual/assets/abbey/outskirts.png")
const GRAVESTONE := preload("res://scenes/visual/assets/abbey/grave.png")
const FENCE: Texture2D = preload("res://graphics/monastery/iron_fence.png")
const ALTAR := preload("res://scenes/visual/assets/abbey/altar.png")
const GLASS := preload("res://scenes/visual/assets/abbey/lancet.png")
const TOWER_WINDOW: Texture2D = preload("res://graphics/monastery/tower_window.png")
const EAST_WINDOW: Texture2D = preload("res://graphics/monastery/east_window.png")
const BANNER := preload("res://scenes/visual/assets/abbey/banner.png")
const DEAD_TREE := preload("res://scenes/visual/assets/abbey/tree.png")
const RUBBLE: Texture2D = preload("res://graphics/monastery/rubble.png")
const RELIQUARY := preload("res://scenes/visual/assets/abbey/chest.png")
const GLOW: Texture2D = preload("res://graphics/fx/glow_white.png")
const ESCORT_SHEET: Texture2D = preload("res://graphics/characters/npc_elaine_sheet.png")
const ESCORT_KEEPER_SCRIPT: Script = preload("res://scenes/monastery/escort_keeper.gd")
const POND := preload("res://scenes/visual/assets/abbey/water.png")
const FLOWER: Texture2D = preload("res://graphics/trees/white_birch/white_birch_flower.png")

const ENEMY_SCENE: PackedScene = preload("res://scenes/monastery/monastery_enemy.tscn")
const BOSS_SCENE: PackedScene = preload("res://scenes/monastery/still_sworn.tscn")
const STELE_SCENE: PackedScene = preload("res://scenes/level/oath_stele.tscn")
const BELL_NODE_SCRIPT: Script = preload("res://scenes/monastery/bell_node.gd")
const ABBEY_VISUALS_SCRIPT: Script = preload("res://scenes/visual/abbey_visuals.gd")
const WATER_SHADER: Shader = preload("res://scenes/visual/shaders/water.gdshader")

const NAV_CELL := 32
const NAV_MIN := Vector2(-300, 0)
const NAV_MAX := Vector2(2400, 1400)

const ENTRANCE := Vector2(888, 1270)
const RETURN_ZONE := Rect2(832.0, 1272.0, 112.0, 56.0)
const RETURN_LABEL := "返回 · 失誓朝圣路"
const CHAPEL_TARGET := Vector2(888, 368)
const BOSS_TARGET := Vector2(888, 230)
const STELE_POS := Vector2(888, 110)
const CHECKPOINT := Vector2(888, 850)
const CHEST_POS := Vector2(330, 650)
const LORE_POS := Vector2(230, 570)
const CHAPEL_DOOR_RECT := Rect2(848, 352, 80, 32)
const CANDLE_POSITIONS: Array[Vector2] = [
	Vector2(330, 1080),
	Vector2(220, 740),
	Vector2(1550, 740),
]
const BELL_POSITIONS: Array[Vector2] = [
	Vector2(1350, 650),
	Vector2(1440, 650),
	Vector2(1530, 650),
]
const BELL_ORDER: Array[int] = [1, 0, 2]
const BELL_CENTER := Vector2(1440, 650)
const BELL_ROOM_RECT := Rect2(1304, 440, 488, 420)
const BELL_DEFENSE_TIME := 35.0
const BELL_LEAVE_LIMIT := 3.0
# 东侧钟楼庭院缩小至原来约一半面积（原 608×800 → 608×384）。
const COURTYARD_RECT := Rect2(1792, 512, 608, 384)
const COURTYARD_GATE_RECT := Rect2(1760, 600, 32, 140)
const COURTYARD_GATE_CENTER := Vector2(1776, 670)
const COURTYARD_GATE_OPEN_TIME := 1.0
const ESCORT_START := Vector2(-220, 680)
const ESCORT_END := Vector2(2100, 720)
const ESCORT_WAYPOINTS: Array[Vector2] = [
	Vector2(-220, 680), Vector2(-40, 680), Vector2(80, 670), Vector2(240, 640),
	Vector2(500, 640), Vector2(888, 640), Vector2(1240, 640), Vector2(1440, 640),
	Vector2(1740, 640), Vector2(1900, 690), Vector2(2100, 720),
]
const AMBIENT_SPAWNS: Array[Vector2] = [
	Vector2(-200, 650), Vector2(-80, 950), Vector2(-200, 1150),
	Vector2(1950, 600), Vector2(2190, 780), Vector2(2050, 800),
	Vector2(650, 600), Vector2(1150, 600), Vector2(650, 1000), Vector2(1150, 1000),
]
const BOSS_ADD_INTERVAL := 5.0
const BOSS_ADD_CAP := 4
const BOSS_ADD_RECT := Rect2(520, 130, 760, 180)
const BOSS_ADD_POINTS: Array[Vector2] = [
	Vector2(580, 170), Vector2(730, 180), Vector2(1040, 180), Vector2(1200, 170),
	Vector2(560, 270), Vector2(760, 290), Vector2(1040, 290), Vector2(1216, 270),
]
const BELL_DOOR_SPAWN := Vector2(1284, 640)
const BELL_WINDOW_OUTSIDE := Vector2(1664, 590)
const BELL_WINDOW_LAND := Vector2(1552, 640)
const BELL_INNER_SPAWNS: Array[Vector2] = [
	Vector2(1350, 700), Vector2(1530, 700), Vector2(1440, 740),
]


class CourtyardGateVisual extends Node2D:
	const LEAF := preload("res://scenes/visual/assets/abbey/gate_leaf.png")
	const LOCK := preload("res://scenes/visual/assets/abbey/gate_lock.png")

	var open_progress := 0.0:
		set(value):
			open_progress = clampf(value, 0.0, 1.0)
			queue_redraw()

	func _draw() -> void:
		if open_progress >= 0.999:
			return
		var fade := clampf(1.0 - open_progress, 0.0, 1.0)
		var slide := roundf(open_progress * 58.0)
		var tint := Color(1, 1, 1, fade)
		draw_texture(LEAF, Vector2(-16, -69 - slide), tint)
		draw_texture(LEAF, Vector2(-16, 1 + slide), tint)
		if open_progress < 0.8:
			draw_texture(LOCK, Vector2(-14, -20), Color(1, 1, 1, 1.0 - open_progress / 0.8))


var boss
var boss_started := false
var chapel_door: StaticBody2D
var chapel_door_visual: Sprite2D
var checkpoint_pos := ENTRANCE
var lore_seen := false
var stele
var objective_done := false
var candles: Array = []
var nav_walkable := {}
var nav_cols := 0
var nav_rows := 0
var nav_astar: AStarGrid2D
var nav_panel: Panel
var nav_label: Label
var nav_beacon: Sprite2D
var bell_progress := 0
var bell_puzzle_solved := false
var bell_defense_active := false
var bell_defense_timer := 0.0
var bell_leave_timer := 0.0
var bell_spawn_clock := 0.0
var bell_spawn_pause := 0.0
var bell_spawn_batch := 0
var bell_nodes: Array = []
var bell_ring: Line2D
var bell_clue_seen := false
var bell_shown_second := -1
var bell_shown_leaving := false
var courtyard_gate: StaticBody2D
var courtyard_gate_root: Node2D
var courtyard_gate_visual: Node2D
var courtyard_gate_latch: Sprite2D
var courtyard_gate_open := false
var courtyard_gate_opening := false
var escort_npc: Node2D
var escort_sprite: Sprite2D
var escort_label: Label
var escort_bar_bg: ColorRect
var escort_bar_fill: ColorRect
var escort_start_sign: Label
var escort_end_sign: Label
var escort_active := false
var escort_index := 0
var escort_leave_timer := 0.0
var escort_warn_timer := 0.0
var escort_spawn_timer := 0.0
var escort_anim_clock := 0.0
var escort_restart_timer := 0.0
var ambient_timer := 4.0
var _boss_add_timer := 2.0
var _boss_adds: Array[Node] = []


func on_scene_ready() -> void:
	add_to_group("MonasteryNav")
	QuestSystem.notify_area_entered("oathbreak_abbey")
	build_monastery()
	_build_nav_ui()
	resolve_spawn(ENTRANCE)
	player.set_spawn_position(player.global_position)
	checkpoint_pos = player.global_position
	bell_puzzle_solved = Global.monastery_bell_solved or Global.monastery_right_seal
	bell_progress = BELL_ORDER.size() if bell_puzzle_solved else 0
	bell_defense_timer = BELL_DEFENSE_TIME
	_build_bell_event()
	show_map_title("失誓修道院")
	Settings.bindings_changed.connect(refresh_objective)
	refresh_objective()
	SaveGame.save_game("失誓修道院")
	if Global.second_stele_lit:
		objective_done = true
	await get_tree().physics_frame
	_build_nav_grid()
	_build_enemies()
	_build_boss()
	_build_stele()
	_setup_escort_state()
	refresh_objective()
	if _candle_count() >= 3 and boss != null and is_instance_valid(boss):
		boss.call("apply_shield_weakness")


func refresh_objective() -> void:
	var lit := _candle_count()
	if Global.second_stele_lit:
		set_objective("失誓修道院已净化")
		set_tutorial("祭坛旁的誓火石碑已经点燃")
	elif Global.roland_defeated:
		set_objective("点燃誓约誓火")
		set_tutorial("石碑在礼拜堂祭坛前")
	elif boss_started:
		set_objective("击败失誓骑士罗兰")
		if lit >= 3:
			set_tutorial("三盏残烛的圣火削弱了罗兰的护盾")
		else:
			set_tutorial("观察剑光与冲锋预警，护盾期间不要硬拼")
	elif Global.monastery_chest_opened and Global.monastery_right_seal and not Global.monastery_escort_complete:
		if escort_active:
			set_objective("护送守墓人伊莲到东侧钟楼庭院")
			set_tutorial("必须完成：保持在伊莲 120 步内；离她太远，护送会停下。")
		else:
			set_objective("前往西侧回廊花园，护送守墓人伊莲")
			set_tutorial("靠近伊莲按 [%s] 开始护送，经中殿到东侧钟楼庭院解锁礼拜堂" % Settings.binding_text("interact"))
	elif Global.monastery_chapel_open:
		set_objective("进入礼拜堂")
		set_tutorial("穿过礼拜堂大门，面对失誓骑士罗兰")
	elif Global.monastery_chest_opened and not Global.monastery_right_seal:
		if not bell_puzzle_solved:
			set_objective("按彩窗顺序敲响三座铜钟")
			set_tutorial("钟楼彩窗：中 → 左 → 右")
		elif bell_defense_active:
			bell_shown_second = -1
			bell_shown_leaving = false
			_sync_bell_countdown(true)
		else:
			set_objective("回到钟楼重新守钟")
			set_tutorial("在钟楼中央按 [%s] 重新开始" % Settings.binding_text("interact"))
	elif Global.monastery_right_seal and not Global.monastery_chest_opened:
		set_objective("前往圣物室解开封印")
		set_tutorial("圣物室在礼拜堂左侧 · 残烛 %d/3" % lit)
	else:
		set_objective("打开圣物室与钟楼的封印")
		set_tutorial("圣物室在左；钟楼在右，按彩窗顺序敲钟 · 残烛 %d/3" % lit)


func _build_nav_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 7
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	nav_panel = Panel.new()
	nav_panel.position = Vector2(8, 6)
	nav_panel.size = Vector2(80, 23)
	nav_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.035, 0.03, 0.86)
	style.border_color = Color(0.73, 0.55, 0.24, 0.68)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	nav_panel.add_theme_stylebox_override("panel", style)
	root.add_child(nav_panel)
	nav_label = Label.new()
	nav_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nav_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nav_label.add_theme_font_override("font", hud.ui_font)
	nav_label.add_theme_font_size_override("font_size", 6)
	nav_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.64))
	nav_label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.01, 0.95))
	nav_label.add_theme_constant_override("outline_size", 2)
	nav_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_panel.add_child(nav_label)
	nav_panel.visible = false

	nav_beacon = Sprite2D.new()
	nav_beacon.texture = GLOW
	nav_beacon.scale = Vector2(1.6, 1.6)
	nav_beacon.modulate = Color(1.0, 0.72, 0.3, 0.0)
	nav_beacon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	nav_beacon.z_index = 3
	nav_beacon.visible = false
	objects.add_child(nav_beacon)


func _update_nav_ui() -> void:
	if nav_panel == null or nav_beacon == null or player == null:
		return
	if Global.second_stele_lit or bool(player.get("dead")):
		nav_panel.visible = false
		nav_beacon.visible = false
		return
	var info := _nav_target()
	if info.is_empty():
		nav_panel.visible = false
		nav_beacon.visible = false
		return
	var target: Vector2 = info["target"]
	var delta: Vector2 = target - player.global_position
	nav_panel.visible = true
	nav_label.text = "%s %s %d步" % [
		str(info["name"]),
		_direction_arrow(delta),
		int(round(delta.length() / 10.0)),
	]
	nav_beacon.visible = true
	nav_beacon.global_position = target + Vector2(0, -42)
	var pulse := 0.2 + 0.1 * absf(sin(float(Time.get_ticks_msec()) * 0.004))
	nav_beacon.modulate = Color(1.0, 0.72, 0.3, pulse)


func _nav_target() -> Dictionary:
	if Global.second_stele_lit:
		return {}
	if Global.roland_defeated:
		return {"name": "石碑", "target": STELE_POS}
	if boss_started:
		var boss_target := BOSS_TARGET
		if boss != null and is_instance_valid(boss):
			boss_target = boss.global_position
		return {"name": "罗兰", "target": boss_target}
	if Global.monastery_chest_opened and Global.monastery_right_seal and not Global.monastery_escort_complete:
		if escort_active and escort_npc != null and is_instance_valid(escort_npc):
			return {"name": "伊莲", "target": escort_npc.global_position}
		return {"name": "守墓人", "target": ESCORT_START}
	if Global.monastery_chapel_open:
		return {"name": "礼拜堂", "target": CHAPEL_TARGET}
	if not Global.monastery_chest_opened:
		return {"name": "圣物室", "target": CHEST_POS}
	if not Global.monastery_right_seal:
		return {"name": "钟楼", "target": BELL_CENTER}
	return {"name": "礼拜堂", "target": CHAPEL_TARGET}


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


func build_monastery() -> void:
	objects.y_sort_enabled = true
	_surface(OUTSKIRTS, NAV_MIN - Vector2(240, 135), NAV_MAX - NAV_MIN + Vector2(480, 270), -3)
	# 场景氛围（CanvasModulate / 主光 / 补光 / 后期）统一由 abbey_visuals.gd 的 Mood 提供。

	# Pixel art uses world units. Only the original blockers define navigation.
	_surface(ENTRANCE_ART, Vector2(608, 1216))
	_surface(CHURCHYARD, Vector2(288, 928))
	_surface(CHAPEL, Vector2(376, 64))
	_surface(NAVE, Vector2(504, 384))
	_surface(RELIC, Vector2(184, 512))
	_surface(TOWER, BELL_ROOM_RECT.position)
	_surface(COURT, COURTYARD_RECT.position)
	_surface(GARDEN, Vector2(-300, 384))
	_surface(PASSAGE, Vector2(48, 600))
	for y in [352, 896, 1184]:
		_surface(STEPS, Vector2(848, y))
	for x in [472, 1272]:
		_surface(PASSAGE, Vector2(x, 608), Vector2(32, 64))

	# 外墙
	_wall(Rect2(48, 32, 1680, 16))
	_wall(Rect2(48, 32, 16, 568))
	_wall(Rect2(48, 740, 16, 604))
	_wall(Rect2(1712, 32, 16, 376))
	_wall(Rect2(1712, 892, 16, 452))
	_wall(Rect2(48, 1328, 800, 16))
	_wall(Rect2(928, 1328, 800, 16))
	_wall(Rect2(848, 1328, 80, 16))

	# 礼拜堂
	_wall(Rect2(344, 48, 1088, 16))
	_wall(Rect2(344, 64, 32, 288))
	_wall(Rect2(1400, 64, 32, 288))
	_wall(Rect2(344, 352, 504, 32))
	_wall(Rect2(928, 352, 504, 32))

	# 中殿
	_wall(Rect2(472, 384, 32, 224))
	_wall(Rect2(472, 672, 32, 224))
	_wall(Rect2(1272, 384, 32, 224))
	_wall(Rect2(1272, 672, 32, 224))

	# 侧室
	_wall(Rect2(152, 480, 320, 32))
	_wall(Rect2(152, 512, 32, 88))
	_wall(Rect2(152, 740, 32, 60))
	_wall(Rect2(152, 800, 320, 32))

	# 墓地与中殿、入口之间的墙
	_wall(Rect2(256, 896, 592, 32))
	_wall(Rect2(928, 896, 592, 32))
	_wall(Rect2(256, 928, 32, 256))
	_wall(Rect2(1488, 928, 32, 256))
	_wall(Rect2(256, 1184, 592, 32))
	_wall(Rect2(928, 1184, 592, 32))

	# 入口庭院两侧
	_wall(Rect2(576, 1216, 32, 112))
	_wall(Rect2(1168, 1216, 32, 112))

	# 西侧回廊花园
	_wall(Rect2(-300, 384, 348, 16))
	_wall(Rect2(-300, 384, 16, 960))
	_wall(Rect2(-300, 1328, 348, 16))
	_wall(Rect2(48, 584, 136, 16))
	_wall(Rect2(48, 740, 136, 16))
	# 删除南侧外墓园，只保留西侧花园与东侧庭院
	_wall(Rect2(-300, 1344, 2700, 16))
	# 东侧钟楼与缩小后的钟楼庭院（仅保留约一半面积，入口由钟楼东门闸栏封锁）
	_wall(Rect2(1272, 408, 520, 32))
	_wall(Rect2(1272, 860, 520, 32))
	_wall(Rect2(1760, 440, 32, 160))
	_wall(Rect2(1760, 740, 32, 156))
	_wall(Rect2(1792, 496, 608, 16))
	_wall(Rect2(1792, 896, 608, 16))
	# 地图外圈
	_wall(Rect2(-300, 0, 2700, 16))
	_wall(Rect2(-300, 0, 16, 1400))
	_wall(Rect2(2384, 0, 16, 1400))

	_build_chapel_door()
	_build_courtyard_gate()
	_build_props()
	_build_visuals()


func _build_visuals() -> void:
	if get_node_or_null("Visuals") != null:
		return
	var visuals := Node2D.new()
	visuals.name = "Visuals"
	visuals.set_script(ABBEY_VISUALS_SCRIPT)
	add_child(visuals)


func _surface(tex: Texture2D, origin: Vector2, extent := Vector2.ZERO, depth := -2) -> void:
	var surface := add_sprite(tex, origin)
	surface.centered = false
	surface.z_index = depth
	if extent != Vector2.ZERO:
		surface.region_enabled = true
		surface.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		surface.region_rect = Rect2(Vector2.ZERO, extent)


func _wall(rect: Rect2) -> void:
	var stone := WALL if rect.size.x > rect.size.y else BUTTRESS
	_surface(stone, rect.position, rect.size, -1)
	add_blocker(rect)


func _prop(tex: Texture2D, pos: Vector2, prop_scale: float = 2.0, flip: bool = false) -> Sprite2D:
	var sprite := add_sprite(tex, pos, prop_scale)
	sprite.position = pos + Vector2(0, 2.0 - tex.get_height() * prop_scale * 0.5)
	sprite.flip_h = flip
	sprite.z_index = 1
	if tex in [PILLAR, GRAVESTONE, DEAD_TREE, PEW, ALTAR, RELIQUARY, FENCE]:
		_add_contact_shadow(pos, tex.get_width() * prop_scale, 0.40 if tex == ALTAR else 0.32)
	return sprite


func _add_contact_shadow(pos: Vector2, width: float, alpha: float = 0.34) -> void:
	var shadow := add_sprite(GLOW, pos + Vector2(0, 1.0), 1.0)
	var sx := clampf(width / 32.0, 0.7, 2.4)
	shadow.scale = Vector2(sx * 0.95, 0.26 + sx * 0.10)
	shadow.modulate = Color(0.0, 0.0, 0.0, alpha)
	shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	shadow.z_index = 0


func _glow(pos: Vector2, color: Color, glow_scale: float = 2.0) -> void:
	var sprite := add_sprite(GLOW, pos + Vector2(0, -16), glow_scale)
	sprite.modulate = color
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.z_index = 2


func _build_props() -> void:
	# 入口庭院
	_prop(PILLAR, Vector2(824, 1216), 1.0)
	_prop(PILLAR, Vector2(952, 1216), 1.0)
	_prop(FENCE, Vector2(1040, 1250), 2.0, false)
	_prop(DEAD_TREE, Vector2(650, 1258), 1.0, true)
	_prop(DEAD_TREE, Vector2(1126, 1258), 1.0, false)
	_prop(RUBBLE, Vector2(700, 1296), 1.5)
	_prop(RUBBLE, Vector2(1076, 1296), 1.5)
	for pos in [Vector2(790, 1276), Vector2(986, 1276)]:
		_prop(VOTIVES, pos, 1.0)
		_glow(pos, Color(1.0, 0.55, 0.2, 0.35), 1.8)

	# 墓地
	for pos in [
		Vector2(380, 980), Vector2(520, 1020), Vector2(700, 970),
		Vector2(1100, 980), Vector2(1260, 1020), Vector2(1400, 980),
		Vector2(420, 1120), Vector2(1080, 1120), Vector2(1330, 1130),
	]:
		_prop(GRAVESTONE, pos, 1.0, pos.x > 888.0)
	for pos in [Vector2(320, 1150), Vector2(1450, 1150), Vector2(600, 1150)]:
		_prop(FENCE, pos, 2.0, false)
	_prop(DEAD_TREE, Vector2(300, 950), 1.0, true)
	_prop(DEAD_TREE, Vector2(1470, 950), 1.0, false)
	_prop(DEAD_TREE, Vector2(760, 1150), 1.0, true)
	_prop(DEAD_TREE, Vector2(1010, 1150), 1.0, false)
	_prop(RUBBLE, Vector2(640, 1080), 1.5)
	_prop(RUBBLE, Vector2(1180, 1080), 1.5)
	_prop(RUBBLE, Vector2(900, 1120), 1.5)

	# 中殿
	for pos in [Vector2(620, 430), Vector2(620, 850), Vector2(1156, 430), Vector2(1156, 850)]:
		_prop(PILLAR, pos, 1.0)
		add_blocker(Rect2(pos.x - 8, pos.y - 18, 16, 18))
	for y in [430, 470, 540, 700, 770, 830]:
		for x in [690, 1086]:
			_prop(PEW, Vector2(x, y), 1.0, x > 888.0)
			add_blocker(Rect2(x - 28, y - 8, 56, 14))
	_prop(BANNER, Vector2(560, 430), 1.0)
	_prop(BANNER, Vector2(1216, 430), 1.0, true)
	for pos in [Vector2(560, 610), Vector2(1216, 610)]:
		_prop(VOTIVES, pos, 1.0)
		_glow(pos, Color(1.0, 0.55, 0.2, 0.35), 1.8)

	# 侧室
	_prop(RELIQUARY, CHEST_POS, 1.0)
	add_world_label("补给", CHEST_POS + Vector2(-55, -52), 7, Color(1.0, 0.84, 0.5))
	_prop(GRAVESTONE, LORE_POS, 1.0)
	add_world_label("老骑士手记", LORE_POS + Vector2(-55, 0), 7, Color(0.86, 0.82, 0.7))
	for pos in [Vector2(400, 600), Vector2(1580, 600)]:
		_prop(VOTIVES, pos, 1.0)
		_glow(pos, Color(1.0, 0.55, 0.2, 0.35), 1.8)

	# 存档点
	_prop(ALTAR, CHECKPOINT, 1.0)
	add_world_label("存档点", CHECKPOINT + Vector2(-55, -79), 7, Color(1.0, 0.86, 0.55))

	# 礼拜堂
	_prop(ALTAR, Vector2(888, 150), 1.0)
	for pos in [Vector2(470, 200), Vector2(470, 310), Vector2(1306, 200), Vector2(1306, 310)]:
		_prop(PILLAR, pos, 1.0)
	_prop(ROSE, Vector2(888, 92), 1.0)
	for pos in [Vector2(600, 82), Vector2(1176, 82)]:
		_prop(GLASS, pos, 1.0)
		_glow(pos + Vector2(0, 24), Color(0.45, 0.65, 1.0, 0.25), 2.4)
	for pos in [Vector2(440, 110), Vector2(1336, 110)]:
		_prop(BANNER, pos, 1.0, pos.x > 888.0)
	for pos in [Vector2(500, 320), Vector2(1276, 320), Vector2(700, 300), Vector2(1076, 300)]:
		_prop(VOTIVES, pos, 1.0)
		_glow(pos, Color(1.0, 0.55, 0.2, 0.35), 1.8)

	_build_candles()
	_build_expansion_props()


func _build_expansion_props() -> void:
	# 西侧回廊花园：石柱、长椅、残烛、花坛边线。
	for x in [-250, -200, -150, 0]:
		for y in [500, 700, 900, 1100, 1260]:
			_prop(PILLAR, Vector2(x, y), 1.0)
	for pos in [Vector2(-210, 620), Vector2(-80, 620), Vector2(-210, 980), Vector2(-80, 980)]:
		_prop(PEW, pos, 1.0)
	for pos in [Vector2(-240, 460), Vector2(-80, 460), Vector2(-240, 1290), Vector2(-80, 1290)]:
		_prop(DEAD_TREE, pos, 1.0)
	for pos in [Vector2(-220, 760), Vector2(-70, 1080)]:
		_prop(VOTIVES, pos, 1.0)
		_glow(pos, Color(1.0, 0.56, 0.24, 0.30), 1.6)
	var pond := _prop(POND, Vector2(-160, 820), 1.0)
	pond.z_index = -1
	_prop(PLINTH, Vector2(-220, 768), 1.0).z_index = 0
	var pond_material := ShaderMaterial.new()
	pond_material.shader = WATER_SHADER
	pond_material.set_shader_parameter("shimmer", 0.38)
	pond.material = pond_material
	_glow(pond.position, Color(0.45, 0.72, 0.72, 0.16), 2.4)
	var pond_body := StaticBody2D.new()
	pond_body.collision_layer = 1
	pond_body.collision_mask = 0
	var pond_shape := CollisionShape2D.new()
	# The 180x120 texture keeps the original 150x100 at 1.2x footprint and anchor.
	var pond_polygon := ConvexPolygonShape2D.new()
	pond_polygon.points = PackedVector2Array([
		Vector2(84.9, 0.0), Vector2(78.0, 20.9), Vector2(62.4, 36.0),
		Vector2(45.4, 45.4), Vector2(29.7, 51.4), Vector2(14.4, 53.9),
		Vector2(0.0, 54.9), Vector2(-14.4, 53.9), Vector2(-29.7, 51.4),
		Vector2(-46.7, 46.7), Vector2(-63.4, 36.6), Vector2(-79.1, 21.2),
		Vector2(-86.4, 0.0), Vector2(-80.3, -21.5), Vector2(-64.2, -37.1),
		Vector2(-46.7, -46.7), Vector2(-30.5, -52.7), Vector2(-14.8, -55.1),
		Vector2(0.0, -56.4), Vector2(14.8, -55.1), Vector2(30.5, -52.7),
		Vector2(46.7, -46.7), Vector2(64.2, -37.1), Vector2(79.1, -21.2),
	])
	pond_shape.shape = pond_polygon
	pond_shape.position = pond.position
	pond_body.add_child(pond_shape)
	add_child(pond_body)
	for pos in [Vector2(-230, 820), Vector2(-80, 820), Vector2(-230, 880), Vector2(-80, 880)]:
		_prop(PEW, pos, 1.0)
	for pos in [Vector2(-250, 560), Vector2(-60, 560), Vector2(-250, 1220), Vector2(-60, 1220)]:
		_prop(FLOWER, pos, 1.4)
	for pos in [Vector2(-190, 880), Vector2(-130, 880), Vector2(-190, 940), Vector2(-130, 940)]:
		_prop(FLOWER, pos, 1.1)

	# 东侧钟楼庭院（已缩小约一半，仅保留庭院边缘装饰，中央留给护送终点）。
	for x in [1856, 2336]:
		for y in [572, 836]:
			_prop(PILLAR, Vector2(x, y), 1.0)
	for pos in [Vector2(1940, 560), Vector2(2260, 560)]:
		_prop(BANNER, pos, 1.0)
	for pos in [Vector2(1920, 828), Vector2(2280, 828)]:
		_prop(VOTIVES, pos, 1.0)
		_glow(pos, Color(1.0, 0.56, 0.24, 0.30), 1.7)
	for pos in [Vector2(1880, 790), Vector2(2310, 760)]:
		_prop(RUBBLE, pos, 1.7)
	for pos in [Vector2(2010, 580), Vector2(2160, 580), Vector2(2010, 826), Vector2(2160, 826)]:
		_prop(GRAVESTONE, pos, 1.0)
	for pos in [Vector2(2090, 560), Vector2(2240, 548)]:
		_prop(DEAD_TREE, pos, 1.0)
	_prop(BANNER, Vector2(2100, 594), 1.0)

	# 钟楼内部补充装饰，保持钟位和三钟逻辑不动。
	for x in [1340, 1740]:
		for y in [480, 800]:
			_prop(PILLAR, Vector2(x, y), 1.0)
	for pos in [Vector2(1380, 500), Vector2(1700, 500), Vector2(1380, 820), Vector2(1700, 820)]:
		_prop(BANNER, pos, 1.0)
	for pos in [Vector2(1320, 700), Vector2(1696, 700)]:
		_prop(VOTIVES, pos, 1.0)
		_glow(pos, Color(1.0, 0.56, 0.24, 0.28), 1.5)
	for pos in [Vector2(1400, 840), Vector2(1660, 840)]:
		_prop(PEW, pos, 1.0)


func _build_candles() -> void:
	candles.clear()
	for i in CANDLE_POSITIONS.size():
		var pos := CANDLE_POSITIONS[i]
		var candle_sprite := _prop(CANDLE, pos, 1.0)
		var glow := add_sprite(GLOW, pos + Vector2(0, -39), 1.9)
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		glow.z_index = 2
		var label := add_world_label("残烛", pos + Vector2(-55, -60), 7, Color(0.78, 0.75, 0.68))
		candles.append({
			"pos": pos,
			"sprite": candle_sprite,
			"glow": glow,
			"label": label,
		})
		_refresh_candle_visual(i)


func _is_candle_lit(index: int) -> bool:
	return (int(Global.monastery_candles_lit) & (1 << index)) != 0


func _candle_count() -> int:
	var count := 0
	for i in CANDLE_POSITIONS.size():
		if _is_candle_lit(i):
			count += 1
	return count


func _refresh_candle_visual(index: int) -> void:
	if index < 0 or index >= candles.size():
		return
	var entry: Dictionary = candles[index]
	var lit := _is_candle_lit(index)
	var candle_sprite: Sprite2D = entry["sprite"]
	candle_sprite.texture = CANDLE_LIT if lit else CANDLE
	candle_sprite.modulate = Color(1.5, 1.3, 1.0) if lit else Color(0.8, 0.8, 0.85)
	var glow: Sprite2D = entry["glow"]
	glow.modulate = Color(1.0, 0.55, 0.2, 0.38) if lit else Color(0.0, 0.0, 0.0, 0.0)
	var label: Label = entry["label"]
	label.text = "残烛（已燃）" if lit else "残烛"
	label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55) if lit else Color(0.78, 0.75, 0.68))


func _light_candle(index: int) -> void:
	if _is_candle_lit(index):
		return
	Global.monastery_candles_lit |= (1 << index)
	_refresh_candle_visual(index)
	Sfx.play("heal", 1.15, -3.0)
	if index >= 0 and index < candles.size():
		var lit_glow: Sprite2D = candles[index]["glow"]
		lit_glow.modulate.a = 0.85
		var glow_tween := create_tween()
		glow_tween.tween_property(lit_glow, "modulate:a", 0.38, 0.55).set_trans(Tween.TRANS_SINE)
	var count := _candle_count()
	player.call("heal_by", 20)
	player.call("apply_holy_blessing", 60.0, 3)
	SaveGame.save_game("失誓修道院")
	if count >= 3:
		if boss != null and is_instance_valid(boss):
			boss.call("apply_shield_weakness")
		hud.call("show_notice", "三盏残烛的圣火汇聚：攻击 +3，罗兰的护盾被削弱")
	else:
		hud.call("show_notice", "残烛已点燃（%d/3）：恢复 20 生命，攻击 +3（60 秒）" % count)
	refresh_objective()


func _build_bell_event() -> void:
	# 钟楼双窗：北墙塔窗 + 东墙彩窗，均嵌在墙体边界内，不再放在地面。
	var north_window := _prop(TOWER_WINDOW, Vector2(1592, 438), 1.0)
	north_window.modulate = Color(1.5, 1.45, 1.15)
	var east_window := add_sprite(EAST_WINDOW, Vector2(1776, 520), 1.0)
	east_window.z_index = 1
	east_window.modulate = Color(1.5, 1.45, 1.15)
	for i in BELL_POSITIONS.size():
		var bell := Node2D.new()
		bell.set_script(BELL_NODE_SCRIPT)
		bell.position = BELL_POSITIONS[i]
		bell.z_index = 1
		bell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		objects.add_child(bell)
		bell.set("bell_index", i)
		bell_nodes.append(bell)
		add_world_label(["左钟", "中钟", "右钟"][i], BELL_POSITIONS[i] + Vector2(-55, 6), 7, Color(0.86, 0.8, 0.62))

	bell_ring = Line2D.new()
	bell_ring.width = 2.0
	bell_ring.default_color = Color(0.95, 0.72, 0.3, 0.5)
	bell_ring.z_index = 1
	bell_ring.visible = false
	var room_end := BELL_ROOM_RECT.position + BELL_ROOM_RECT.size
	for point in [
		BELL_ROOM_RECT.position,
		Vector2(room_end.x, BELL_ROOM_RECT.position.y),
		room_end,
		Vector2(BELL_ROOM_RECT.position.x, room_end.y),
		BELL_ROOM_RECT.position,
	]:
		bell_ring.add_point(point)
	objects.add_child(bell_ring)
	_refresh_bell_visuals()


func _refresh_bell_visuals() -> void:
	var next := -1
	if not bell_puzzle_solved and bell_progress < BELL_ORDER.size():
		next = BELL_ORDER[bell_progress]
	for i in bell_nodes.size():
		bell_nodes[i].call("set_state", i == next, bell_puzzle_solved)
	if bell_ring != null:
		bell_ring.visible = bell_defense_active


func _bell_countdown_seconds() -> int:
	return int(ceil(maxf(bell_defense_timer, 0.0)))


func _sync_bell_countdown(force: bool = false) -> void:
	if not bell_defense_active or hud == null:
		return
	var seconds := _bell_countdown_seconds()
	var leaving := bell_leave_timer > 0.0
	if not force and seconds == bell_shown_second and leaving == bell_shown_leaving:
		return
	bell_shown_second = seconds
	bell_shown_leaving = leaving
	if leaving:
		hud.call("show_hint", "守钟暂停 · 剩余 %d 秒 · 离开超过 3 秒会失败" % seconds)
	else:
		hud.call("show_hint", "守住钟楼 · 剩余 %d 秒 · 离开超过 3 秒会失败" % seconds)


func _ring_bell(index: int) -> void:
	if bell_puzzle_solved or Global.monastery_right_seal:
		return
	var expected := BELL_ORDER[bell_progress]
	if index != expected:
		bell_progress = 0
		_refresh_bell_visuals()
		hud.call("show_notice", "钟声乱了，守墓人被引来！")
		Sfx.play("warn", 0.8, -6.0)
		_spawn_bell_intruders(3)
		return

	var bell_pitch := 1.0 + float(bell_progress) * 0.12
	bell_progress += 1
	Sfx.play("craft", bell_pitch, 2.0)
	if bell_progress >= BELL_ORDER.size():
		bell_puzzle_solved = true
		Global.monastery_bell_solved = true
		SaveGame.save_game("失誓修道院")
		_refresh_bell_visuals()
		_start_bell_defense()
	else:
		hud.call("show_notice", "钟声正确（%d/%d）" % [bell_progress, BELL_ORDER.size()])
		_refresh_bell_visuals()


func _spawn_bell_intruders(count: int) -> void:
	for i in count:
		var pos := _bell_door_pos()
		var enemy := _spawn_enemy("bone_gleaner", pos)
		if enemy != null:
			enemy.set("awake", true)
			enemy.add_to_group("BellDefenseEnemies")


func _start_bell_defense() -> void:
	if bell_defense_active or Global.monastery_right_seal:
		return
	bell_defense_active = true
	bell_defense_timer = BELL_DEFENSE_TIME
	bell_leave_timer = 0.0
	bell_spawn_clock = 0.8
	bell_spawn_pause = 0.0
	bell_spawn_batch = 0
	bell_shown_second = -1
	bell_shown_leaving = false
	_refresh_bell_visuals()
	hud.call("clear_interaction")
	# 三钟敲对后，先在屏幕中央给出守钟玩法说明；倒计时随后显示在下方提示条。
	hud.call("show_banner", "钟声齐鸣 · 守住钟楼", "留在钟楼房间内 35 秒；离开超过 3 秒会失败", 2.8)
	refresh_objective()


func _update_bell_defense(delta: float) -> void:
	if player == null or not is_instance_valid(player) or bool(player.get("dead")):
		_fail_bell_defense()
		return
	if not BELL_ROOM_RECT.has_point(player.global_position):
		bell_leave_timer += delta
		_sync_bell_countdown()
		if bell_leave_timer >= BELL_LEAVE_LIMIT:
			_fail_bell_defense()
		return

	bell_leave_timer = 0.0
	bell_defense_timer -= delta
	_update_bell_spawner(delta)
	_sync_bell_countdown()
	if bell_defense_timer <= 0.0:
		_complete_bell_defense()


func _update_bell_spawner(delta: float) -> void:
	if bell_spawn_pause > 0.0:
		bell_spawn_pause -= delta
		return
	bell_spawn_clock -= delta
	if bell_spawn_clock > 0.0:
		return
	_spawn_bell_batch()
	bell_spawn_batch += 1
	bell_spawn_clock = randf_range(2.8, 4.5)
	if bell_spawn_batch % 4 == 0:
		bell_spawn_pause = randf_range(4.0, 6.0)


func _spawn_bell_batch() -> void:
	if _bell_enemy_count() >= 12:
		return
	if bell_spawn_batch % 3 == 0:
		_spawn_bell_window_climber()
	else:
		_spawn_bell_enemy("bone_gleaner", _bell_door_pos())
	if bell_spawn_batch > 0 and bell_spawn_batch % 3 == 0:
		_spawn_bell_enemy("bone_gleaner", _bell_door_pos())
	if bell_spawn_batch > 0 and bell_spawn_batch % 6 == 0:
		_spawn_bell_enemy("mourner", _bell_inner_pos())
	if bell_spawn_batch > 0 and bell_spawn_batch % 9 == 0:
		_spawn_bell_enemy("ember_crown", _bell_inner_pos())


func _bell_door_pos() -> Vector2:
	return BELL_DOOR_SPAWN + Vector2(0, randf_range(-18.0, 18.0))


func _bell_inner_pos() -> Vector2:
	return BELL_INNER_SPAWNS[randi() % BELL_INNER_SPAWNS.size()]


func _spawn_bell_window_climber() -> void:
	if _bell_enemy_count() >= 12:
		return
	var enemy := _spawn_enemy("bone_gleaner", BELL_WINDOW_OUTSIDE)
	if enemy == null:
		return
	enemy.set("awake", true)
	enemy.add_to_group("BellDefenseEnemies")
	enemy.add_to_group("BellWindowClimbers")
	enemy.global_position = BELL_WINDOW_OUTSIDE
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	var shape := enemy.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape != null:
		shape.set_deferred("disabled", true)
	var start := BELL_WINDOW_OUTSIDE
	var elapsed := 0.0
	while elapsed < 0.65:
		if not is_instance_valid(enemy):
			return
		elapsed += get_process_delta_time()
		enemy.global_position = start.lerp(BELL_WINDOW_LAND, clampf(elapsed / 0.65, 0.0, 1.0))
		await get_tree().process_frame
	if not is_instance_valid(enemy):
		return
	enemy.global_position = BELL_WINDOW_LAND
	enemy.process_mode = Node.PROCESS_MODE_INHERIT
	if shape != null and is_instance_valid(shape):
		shape.set_deferred("disabled", false)


func _spawn_bell_enemy(kind: String, pos: Vector2) -> void:
	var enemy := _spawn_enemy(kind, pos)
	if enemy != null:
		enemy.set("awake", true)
		enemy.add_to_group("BellDefenseEnemies")


func _fail_bell_defense() -> void:
	bell_defense_active = false
	bell_defense_timer = BELL_DEFENSE_TIME
	bell_leave_timer = 0.0
	bell_spawn_clock = 0.0
	bell_spawn_pause = 0.0
	bell_spawn_batch = 0
	bell_shown_second = -1
	bell_shown_leaving = false
	_clear_bell_enemies()
	_refresh_bell_visuals()
	hud.call("hide_hint")
	hud.call("show_notice", "离开钟楼太久，守钟失败；回到钟楼中央按 [%s] 重新开始" % Settings.binding_text("interact"))
	refresh_objective()


func _complete_bell_defense() -> void:
	bell_defense_active = false
	bell_defense_timer = 0.0
	bell_leave_timer = 0.0
	bell_shown_second = -1
	bell_shown_leaving = false
	Global.monastery_right_seal = true
	Global.monastery_bell_solved = true
	SaveGame.save_game("失誓修道院")
	_clear_bell_enemies()
	_refresh_bell_visuals()
	_open_courtyard_gate()
	hud.call("hide_hint")
	hud.call("show_banner", "钟楼封印解除", "东侧钟楼庭院闸门正在开启", 2.6)
	_try_open_chapel()
	refresh_objective()


func _bell_enemy_count() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group("BellDefenseEnemies"):
		if is_instance_valid(node) and not bool(node.get("dead")):
			count += 1
	return count


func _clear_bell_enemies() -> void:
	for node in get_tree().get_nodes_in_group("BellDefenseEnemies"):
		if is_instance_valid(node):
			node.queue_free()


func _build_chapel_door() -> void:
	chapel_door = add_blocker(CHAPEL_DOOR_RECT)
	chapel_door_visual = _prop(CHAPEL_GATE, Vector2(888, 382), 1.0)
	chapel_door_visual.z_index = 2
	var open := Global.monastery_chapel_open or Global.roland_defeated or Global.second_stele_lit
	_set_chapel_door(open)


func _set_chapel_door(open: bool) -> void:
	if chapel_door != null:
		for child in chapel_door.get_children():
			if child is CollisionShape2D:
				child.set_deferred("disabled", open)
	if chapel_door_visual != null:
		chapel_door_visual.visible = not open


func _courtyard_gate_should_be_open() -> bool:
	return Global.monastery_right_seal or Global.roland_defeated or Global.second_stele_lit


func _build_courtyard_gate() -> void:
	courtyard_gate = add_blocker(COURTYARD_GATE_RECT)
	courtyard_gate_root = Node2D.new()
	courtyard_gate_root.name = "CourtyardGate"
	courtyard_gate_root.position = COURTYARD_GATE_CENTER
	objects.add_child(courtyard_gate_root)
	courtyard_gate_visual = CourtyardGateVisual.new()
	courtyard_gate_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	courtyard_gate_visual.name = "GateVisual"
	courtyard_gate_visual.z_index = 4
	courtyard_gate_root.add_child(courtyard_gate_visual)
	courtyard_gate_latch = Sprite2D.new()
	courtyard_gate_latch.texture = GLOW
	courtyard_gate_latch.position = Vector2.ZERO
	courtyard_gate_latch.scale = Vector2(1.8, 1.8)
	courtyard_gate_latch.modulate = Color(1.0, 0.72, 0.28, 0.35)
	courtyard_gate_latch.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	courtyard_gate_latch.z_index = 5
	courtyard_gate_root.add_child(courtyard_gate_latch)
	if _courtyard_gate_should_be_open():
		_set_courtyard_gate_open_instant()


func _set_courtyard_gate_open_instant() -> void:
	courtyard_gate_open = true
	courtyard_gate_opening = false
	if courtyard_gate_root != null:
		courtyard_gate_root.visible = false
	_disable_courtyard_gate_collision()


func _disable_courtyard_gate_collision() -> void:
	if courtyard_gate == null:
		return
	for child in courtyard_gate.get_children():
		if child is CollisionShape2D:
			child.set_deferred("disabled", true)


func _open_courtyard_gate() -> void:
	if courtyard_gate_open or courtyard_gate_opening:
		return
	courtyard_gate_opening = true
	Sfx.play("door", 0.9, 0.0)
	if courtyard_gate_root == null or courtyard_gate_visual == null:
		_finish_courtyard_gate_open()
		return
	# 闸门先播放开启动画，动画结束后才解除碰撞，期间玩家仍无法进入庭院。
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(courtyard_gate_visual, "open_progress", 1.0, COURTYARD_GATE_OPEN_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if courtyard_gate_latch != null:
		tween.tween_property(courtyard_gate_latch, "scale", Vector2(2.6, 2.6), COURTYARD_GATE_OPEN_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(courtyard_gate_latch, "modulate", Color(1.0, 0.92, 0.62, 0.0), COURTYARD_GATE_OPEN_TIME)
	tween.chain().tween_callback(_finish_courtyard_gate_open)


func _finish_courtyard_gate_open() -> void:
	courtyard_gate_opening = false
	courtyard_gate_open = true
	if courtyard_gate_root != null:
		courtyard_gate_root.visible = false
	_disable_courtyard_gate_collision()
	if hud != null:
		hud.call("show_notice", "钟楼庭院闸门已开启", 2.0)
	_refresh_nav_after_gate_open()


func _refresh_nav_after_gate_open() -> void:
	await get_tree().physics_frame
	if is_inside_tree() and not Global.second_stele_lit:
		_build_nav_grid()


func _build_enemies() -> void:
	for entry in [
		["bone_gleaner", Vector2(500, 1020)],
		["bone_gleaner", Vector2(1300, 1040)],
		["mourner", Vector2(820, 980)],
		["bone_gleaner", Vector2(600, 760)],
		["mourner", Vector2(1180, 760)],
		["bone_gleaner", Vector2(800, 470)],
		["mourner", Vector2(1000, 470)],
		["bone_gleaner", Vector2(380, 560)],
		["bone_gleaner", Vector2(360, 730)],
		["bone_gleaner", Vector2(1500, 580)],
		["ember_crown", Vector2(1430, 740)],
		# 扩展区域巡逻怪
		["bone_gleaner", Vector2(-200, 650)],
		["mourner", Vector2(-80, 950)],
		["ember_crown", Vector2(-200, 1150)],
		["bone_gleaner", Vector2(1950, 600)],
		["mourner", Vector2(2190, 780)],
		["bone_gleaner", Vector2(2050, 800)],
		["bone_gleaner", Vector2(650, 600)],
		["mourner", Vector2(1150, 600)],
		["bone_gleaner", Vector2(650, 1000)],
		["bone_gleaner", Vector2(1150, 1000)],
		# 护送路线沿途与各区域的额外密度
		["bone_gleaner", Vector2(-220, 800)],
		["mourner", Vector2(-90, 1050)],
		["bone_gleaner", Vector2(1900, 800)],
		["mourner", Vector2(2140, 760)],
		["bone_gleaner", Vector2(750, 750)],
		["bone_gleaner", Vector2(1300, 900)],
	]:
		_spawn_enemy(str(entry[0]), entry[1])


func _spawn_enemy(kind: String, pos: Vector2) -> Node2D:
	var enemy := ENEMY_SCENE.instantiate() as Node2D
	if enemy == null:
		return null
	enemy.call("configure", kind)
	enemy.position = pos
	objects.add_child(enemy)
	return enemy


func _build_boss() -> void:
	if Global.roland_defeated:
		return
	boss = BOSS_SCENE.instantiate() as Node2D
	boss.position = Vector2(888, 230)
	objects.add_child(boss)
	boss.connect("died", _on_boss_died)


func _build_stele() -> void:
	stele = STELE_SCENE.instantiate() as Node2D
	stele.set("reveal_flag", "roland_defeated")
	stele.set("lit_flag", "second_stele_lit")
	stele.set("oath_boss_id", "roland")
	stele.set("reveal_notice", "誓火石碑显现")
	stele.set("lit_notice", "誓火石碑已点燃，失誓修道院得到净化")
	stele.set("victory_title", "失誓修道院已净化")
	stele.set("victory_location", "失誓修道院")
	stele.set("reveal_delay", 2.0)
	stele.position = Vector2(888, 110)
	stele.scale = Vector2(1.5, 1.5)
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
	for y in nav_rows:
		for x in nav_cols:
			var center := NAV_MIN + (Vector2(x, y) + Vector2(0.5, 0.5)) * NAV_CELL
			var params := PhysicsPointQueryParameters2D.new()
			params.position = center + Vector2(0, -5)
			params.collision_mask = 1
			params.collide_with_areas = false
			var hits := get_world_2d().direct_space_state.intersect_point(params, 1)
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


func on_scene_process(delta: float) -> void:
	if player == null:
		return
	_update_nav_ui()
	if Global.second_stele_lit and not objective_done:
		objective_done = true
		refresh_objective()
		return
	if escort_restart_timer > 0.0:
		escort_restart_timer -= delta
		if escort_restart_timer <= 0.0:
			_restart_escort()
		return
	if not Global.second_stele_lit and not boss_started and not bell_defense_active:
		_update_ambient_spawns(delta)
	if boss_started and not Global.roland_defeated:
		_update_boss_adds(delta)
	else:
		_clear_boss_adds()
	if escort_active:
		_update_escort(delta)
		return
	if escort_npc != null and is_instance_valid(escort_npc) and not Global.monastery_escort_complete:
		if player.global_position.distance_to(escort_npc.global_position) <= 52.0:
			hud.call("show_interaction", "[%s] 开始护送守墓人" % Settings.binding_text("interact"))
			if Input.is_action_just_pressed("interact"):
				_start_escort()
			return
	if bell_defense_active:
		_update_bell_defense(delta)
		return

	var interact_text := "[%s]" % Settings.binding_text("interact")

	if not courtyard_gate_open and not courtyard_gate_opening and player.global_position.distance_to(COURTYARD_GATE_CENTER) <= 72.0:
		var gate_hint := "钟楼庭院栅门紧闭：守住钟楼 35 秒后开启"
		if bell_puzzle_solved:
			gate_hint = "钟楼庭院栅门紧闭：回到钟楼重新守钟后开启"
		hud.call("show_interaction", gate_hint)
		return

	for i in candles.size():
		if _is_candle_lit(i):
			continue
		var candle_pos: Vector2 = candles[i]["pos"]
		if player.global_position.distance_to(candle_pos) <= 38.0:
			hud.call("show_interaction", "%s 点燃残烛" % interact_text)
			if Input.is_action_just_pressed("interact"):
				_light_candle(i)
			return

	if not Global.monastery_right_seal and not bell_clue_seen and player.global_position.distance_to(BELL_CENTER) <= 150.0:
		bell_clue_seen = true
		hud.call("show_notice", "彩窗上的钟声顺序：中 → 左 → 右")

	if not Global.monastery_right_seal:
		if bell_puzzle_solved:
			if player.global_position.distance_to(BELL_CENTER) <= 64.0:
				hud.call("show_interaction", "%s 重新守钟" % interact_text)
				if Input.is_action_just_pressed("interact"):
					_start_bell_defense()
				return
		else:
			for i in BELL_POSITIONS.size():
				if player.global_position.distance_to(BELL_POSITIONS[i]) <= 48.0:
					hud.call("show_interaction", "%s 敲响%s" % [interact_text, ["左钟", "中钟", "右钟"][i]])
					if Input.is_action_just_pressed("interact"):
						_ring_bell(i)
					return

	if not Global.monastery_chest_opened and player.global_position.distance_to(CHEST_POS) <= 40.0:
		hud.call("show_interaction", "%s 领取圣物室补给" % interact_text)
		if Input.is_action_just_pressed("interact"):
			_open_chest()
		return

	if player.global_position.distance_to(CHECKPOINT) <= 42.0:
		hud.call("show_interaction", "%s 检查蜡烛" % interact_text)
		if Input.is_action_just_pressed("interact"):
			_set_checkpoint()
		return

	if not lore_seen and player.global_position.distance_to(LORE_POS) <= 40.0:
		hud.call("show_interaction", "%s 阅读老骑士手记" % interact_text)
		if Input.is_action_just_pressed("interact"):
			lore_seen = true
			hud.call("show_dialog", "老骑士手记", "罗兰曾是最忠诚的银誓骑士。封印碎裂后，他仍守在礼拜堂，拒绝承认誓约已经背弃。别让他的剑再替龙焰守门。")
		return

	if player_in_zone(RETURN_ZONE):
		hud.call("show_interaction", "%s %s" % [interact_text, RETURN_LABEL])
		if Input.is_action_just_pressed("interact"):
			Global.return_to_white_deer_town()
		return

	if (
		not boss_started
		and not Global.roland_defeated
		and Global.monastery_chapel_open
		and boss != null
		and player.global_position.y < 340.0
		and player.global_position.x > 360.0
		and player.global_position.x < 1416.0
	):
		_start_boss()
		return

	hud.call("clear_interaction")


func _open_chest() -> void:
	Global.monastery_chest_opened = true
	Global.add_item("potion", 2)
	SaveGame.save_game("失誓修道院")
	hud.call("show_notice", "圣物室封印已解除，获得血药 ×2")
	Sfx.play("pickup", 1.0, -2.0)
	_try_open_chapel()
	refresh_objective()


func _try_open_chapel() -> void:
	if Global.monastery_chapel_open:
		return
	if not Global.monastery_chest_opened or not Global.monastery_right_seal:
		return
	if not Global.monastery_escort_complete:
		_spawn_escort_if_needed()
		refresh_objective()
		return
	Global.monastery_chapel_open = true
	SaveGame.save_game("失誓修道院")
	_set_chapel_door(true)
	Sfx.play("door", 0.9, 0.0)
	hud.call("show_notice", "两处封印都已解除，礼拜堂大门开启")
	refresh_objective()


func _setup_escort_state() -> void:
	if Global.roland_defeated or Global.second_stele_lit:
		Global.monastery_escort_complete = true
		return
	if Global.monastery_chapel_open and not Global.monastery_chest_opened:
		Global.monastery_chapel_open = false
		_set_chapel_door(false)
	# 旧存档若已开门但尚未击败 Boss，也补上强制护送；完成后才会再次开启。
	if Global.monastery_chapel_open and not Global.monastery_escort_complete:
		Global.monastery_chapel_open = false
		_set_chapel_door(false)
	if Global.monastery_escort_complete:
		_try_open_chapel()
		return
	_spawn_escort_if_needed()


func _spawn_escort_if_needed() -> void:
	if Global.monastery_escort_complete or escort_npc != null:
		return
	if Global.monastery_chapel_open:
		Global.monastery_escort_complete = true
		return
	# 严格顺序：必须先完成守钟楼（monastery_right_seal）并解开圣物室封印，守墓人才会出现。
	if not Global.monastery_right_seal or not Global.monastery_chest_opened:
		return
	_create_escort()


func _create_escort() -> void:
	escort_npc = Node2D.new()
	escort_npc.name = "EscortIlyne"
	escort_npc.position = ESCORT_START
	escort_npc.z_index = 10
	escort_npc.set_script(ESCORT_KEEPER_SCRIPT)
	escort_npc.call("setup", 100)
	escort_npc.connect("health_changed", _on_escort_health_changed)
	escort_npc.connect("defeated", _on_escort_defeated)
	objects.add_child(escort_npc)

	escort_sprite = Sprite2D.new()
	escort_sprite.texture = ESCORT_SHEET
	escort_sprite.material = preload("res://scenes/visual/actor_ink.tres")
	escort_sprite.hframes = 4
	escort_sprite.vframes = 1
	escort_sprite.frame = 0
	escort_sprite.position = Vector2(0, -16)
	escort_sprite.scale = Vector2(1.0, 1.0)
	escort_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
	escort_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	escort_sprite.z_index = 1
	escort_npc.add_child(escort_sprite)

	var glow := Sprite2D.new()
	glow.texture = GLOW
	glow.position = Vector2(9, -9)
	glow.scale = Vector2(1.2, 1.2)
	glow.modulate = Color(0.78, 0.58, 0.26, 0.20)
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glow.z_index = 0
	escort_npc.add_child(glow)

	escort_label = Label.new()
	escort_label.text = "守墓人 伊莲"
	escort_label.position = Vector2(-60, -62)
	escort_label.size = Vector2(120, 16)
	escort_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	escort_label.add_theme_font_override("font", hud.ui_font)
	escort_label.add_theme_font_size_override("font_size", 8)
	escort_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.62))
	escort_label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.01, 0.95))
	escort_label.add_theme_constant_override("outline_size", 2)
	escort_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	escort_label.z_index = 21
	escort_npc.add_child(escort_label)

	escort_bar_bg = ColorRect.new()
	escort_bar_bg.position = Vector2(-25, -46)
	escort_bar_bg.size = Vector2(50, 6)
	escort_bar_bg.color = Color(0.12, 0.07, 0.06, 0.92)
	escort_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	escort_bar_bg.z_index = 20
	escort_npc.add_child(escort_bar_bg)
	escort_bar_fill = ColorRect.new()
	escort_bar_fill.position = Vector2(-23, -44)
	escort_bar_fill.size = Vector2(46, 2)
	escort_bar_fill.color = Color(0.82, 0.36, 0.24, 1.0)
	escort_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	escort_bar_fill.z_index = 21
	escort_npc.add_child(escort_bar_fill)

	escort_start_sign = add_world_label("护送起点", ESCORT_START + Vector2(-58, -125), 8, Color(0.76, 0.86, 1.0))
	escort_end_sign = add_world_label("护送终点 · 钟楼庭院", Vector2(2010, 660), 8, Color(0.76, 0.86, 1.0))
	hud.call("show_notice", "西侧回廊花园出现守墓人：靠近她，按 [%s] 开始护送" % Settings.binding_text("interact"), 3.2)

func _start_escort() -> void:
	if escort_npc == null or not is_instance_valid(escort_npc) or escort_active:
		return
	if not Global.monastery_right_seal or not Global.monastery_chest_opened:
		return
	escort_active = true
	escort_restart_timer = 0.0
	escort_index = 1
	escort_leave_timer = 0.0
	escort_warn_timer = 0.0
	escort_spawn_timer = 4.0
	escort_anim_clock = 0.0
	escort_npc.call("reset_health")
	escort_npc.add_to_group("EscortTarget")
	hud.call("clear_interaction")
	hud.call("show_banner", "守墓人的请求", "护送伊莲到东侧钟楼庭院；未完成前大门不会开启", 2.8)
	hud.call("show_dialog", "伊莲", "钟声把亡者惊醒了……请护送我到东侧钟楼庭院。沿西侧回廊经中殿前往，别离我超过 120 步。")
	refresh_objective()


func _update_escort(delta: float) -> void:
	if not escort_active or escort_npc == null or not is_instance_valid(escort_npc):
		return
	var dist: float = player.global_position.distance_to(escort_npc.global_position)
	if dist > 120.0:
		escort_leave_timer += delta
		escort_warn_timer -= delta
		if escort_warn_timer <= 0.0:
			escort_warn_timer = 2.5
			hud.call("show_notice", "离伊莲太远了（超过 120 步），护送暂停；回到她身边", 2.0)
		return
	escort_leave_timer = 0.0
	escort_warn_timer = 0.0
	if escort_index >= ESCORT_WAYPOINTS.size():
		_complete_escort()
		return
	var target: Vector2 = ESCORT_WAYPOINTS[escort_index]
	var old_pos := escort_npc.global_position
	escort_npc.global_position = escort_npc.global_position.move_toward(target, 34.0 * delta)
	if escort_sprite != null:
		var moving := escort_npc.global_position.distance_to(old_pos) > 0.05
		if moving:
			escort_sprite.frame = 1 + int(escort_anim_clock * 7.0) % 3
			escort_anim_clock += delta
		else:
			escort_sprite.frame = 0
		if absf(target.x - old_pos.x) > 1.0:
			escort_sprite.flip_h = target.x < old_pos.x
	if escort_npc.global_position.distance_to(target) <= 2.0:
		escort_index += 1
		if escort_index >= ESCORT_WAYPOINTS.size():
			_complete_escort()
			return

	escort_spawn_timer -= delta
	if escort_spawn_timer <= 0.0:
		escort_spawn_timer = 6.0
		if _escort_enemy_count() < 4:
			var kind := "mourner" if randi() % 3 == 0 else "bone_gleaner"
			var pos := escort_npc.global_position + Vector2(randf_range(-80, 80), randf_range(-55, 55))
			var enemy := _spawn_enemy(kind, pos)
			if enemy != null:
				enemy.set("awake", true)
				enemy.add_to_group("EscortAmbush")


func _complete_escort() -> void:
	if not escort_active:
		return
	escort_active = false
	if escort_npc != null and is_instance_valid(escort_npc):
		escort_npc.remove_from_group("EscortTarget")
	hud.call("clear_interaction")
	Global.monastery_escort_complete = true
	SaveGame.save_game("失誓修道院")
	_clear_escort_ambush()
	_clear_escort_visuals()
	hud.call("show_banner", "活人的誓约", "伊莲抵达东侧钟楼庭院，最后一道封印解除", 2.8)
	_try_open_chapel()
	refresh_objective()


func _reset_escort() -> void:
	if not escort_active:
		return
	escort_active = false
	if escort_npc != null and is_instance_valid(escort_npc):
		escort_npc.remove_from_group("EscortTarget")
	_clear_escort_ambush()
	_clear_escort_visuals()
	_spawn_escort_if_needed()
	hud.call("show_notice", "护送失败：回到西侧回廊花园重新开始", 3.0)
	refresh_objective()


func _clear_escort_ambush() -> void:
	for node in get_tree().get_nodes_in_group("EscortAmbush"):
		if is_instance_valid(node):
			node.queue_free()


func _escort_enemy_count() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group("EscortAmbush"):
		if is_instance_valid(node) and not bool(node.get("dead")):
			count += 1
	return count


func _clear_escort_visuals() -> void:
	if escort_npc != null and is_instance_valid(escort_npc):
		escort_npc.remove_from_group("EscortTarget")
		escort_npc.queue_free()
	escort_npc = null
	escort_sprite = null
	escort_label = null
	escort_bar_bg = null
	escort_bar_fill = null
	if escort_start_sign != null and is_instance_valid(escort_start_sign):
		escort_start_sign.queue_free()
	escort_start_sign = null
	if escort_end_sign != null and is_instance_valid(escort_end_sign):
		escort_end_sign.queue_free()
	escort_end_sign = null


func _on_escort_health_changed(current: int, maximum: int) -> void:
	if escort_bar_fill != null and is_instance_valid(escort_bar_fill):
		var ratio: float = clampf(float(current) / maxf(float(maximum), 1.0), 0.0, 1.0)
		escort_bar_fill.size = Vector2(46.0 * ratio, 2.0)
		if ratio <= 0.3:
			escort_bar_fill.color = Color(1.0, 0.24, 0.18, 1.0)
		elif ratio <= 0.6:
			escort_bar_fill.color = Color(1.0, 0.56, 0.22, 1.0)
		else:
			escort_bar_fill.color = Color(0.82, 0.36, 0.24, 1.0)
	if escort_label != null and is_instance_valid(escort_label):
		escort_label.text = "守墓人 伊莲 %d/%d" % [current, maximum]


func _on_escort_defeated() -> void:
	if not escort_active:
		return
	escort_active = false
	escort_restart_timer = 2.2
	if escort_npc != null and is_instance_valid(escort_npc):
		escort_npc.remove_from_group("EscortTarget")
	_clear_escort_ambush()
	hud.call("clear_interaction")
	hud.call("show_banner", "护送失败", "伊莲倒下了，护送将重新开始", 2.2)
	refresh_objective()


func _restart_escort() -> void:
	escort_restart_timer = 0.0
	if escort_npc == null or not is_instance_valid(escort_npc):
		_spawn_escort_if_needed()
		return
	if player != null:
		if bool(player.get("dead")):
			player.call("revive_at_camp")
		elif player.has_method("_heal_to_full"):
			player.call("_heal_to_full")
		else:
			player.call("heal_by", 9999)
		player.global_position = ESCORT_START
	escort_npc.global_position = ESCORT_START
	escort_npc.call("reset_health")
	escort_active = false
	escort_index = 1
	escort_leave_timer = 0.0
	escort_warn_timer = 0.0
	escort_spawn_timer = 4.0
	escort_anim_clock = 0.0
	escort_npc.add_to_group("EscortTarget")
	escort_active = true
	escort_restart_timer = 0.0
	hud.call("show_banner", "护送重新开始", "伊莲已恢复，回到西侧花园起点", 2.2)
	refresh_objective()


func _update_ambient_spawns(delta: float) -> void:
	if Global.second_stele_lit or boss_started:
		return
	ambient_timer -= delta
	if ambient_timer > 0.0:
		return
	ambient_timer = 4.0
	var live := 0
	for node in get_tree().get_nodes_in_group("MonasteryAmbient"):
		if is_instance_valid(node) and not bool(node.get("dead")):
			live += 1
	if live >= 12:
		return
	var pos: Vector2 = AMBIENT_SPAWNS[randi() % AMBIENT_SPAWNS.size()]
	var kind := "mourner" if randi() % 4 == 0 else "bone_gleaner"
	var enemy := _spawn_enemy(kind, pos)
	if enemy != null:
		enemy.add_to_group("MonasteryAmbient")
		enemy.set("awake", true)


func _update_boss_adds(delta: float) -> void:
	if not boss_started or Global.roland_defeated or boss == null or not is_instance_valid(boss):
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
	var kind := "mourner" if randi() % 4 == 0 else "bone_gleaner"
	var enemy := _spawn_enemy(kind, spot)
	if enemy != null:
		enemy.set("awake", true)
		enemy.add_to_group("BossAdds")
		enemy.add_to_group("MonasteryBossAdds")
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
		if not BOSS_ADD_RECT.has_point(pos):
			continue
		if player != null and pos.distance_to(player.global_position) < 58.0:
			continue
		if boss != null and is_instance_valid(boss) and pos.distance_to(boss.global_position) < 64.0:
			continue
		if not _nav_walkable(_nav_cell_for(pos)):
			continue
		var occupied := false
		for node in _boss_adds:
			if is_instance_valid(node) and pos.distance_to((node as Node2D).global_position) < 40.0:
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


func _set_checkpoint() -> void:
	checkpoint_pos = CHECKPOINT
	player.set_spawn_position(CHECKPOINT)
	SaveGame.save_game("失誓修道院回廊")
	hud.call("show_notice", "已记录检查点")


func _start_boss() -> void:
	boss_started = true
	_boss_add_timer = 2.0
	_set_chapel_door(false)
	if boss != null:
		boss.call("activate")
	Sfx.play("danger", 0.55, 0.0)
	hud.call("show_banner", "失誓骑士罗兰", "失誓修道院的守门人", 2.2, "boss")
	refresh_objective()


func _on_boss_died() -> void:
	Global.roland_defeated = true
	boss_started = false
	_clear_boss_adds()
	SaveGame.save_game("失誓修道院")
	_set_chapel_door(true)
	hud.call("show_banner", "失誓骑士罗兰倒下了", "祭坛前的誓火石碑显现了", 2.6, "victory")
	refresh_objective()
	if player != null and is_instance_valid(player) and player.has_method("set_input_locked"):
		player.call("set_input_locked", false)


func on_after_revive() -> void:
	if escort_active:
		_reset_escort()
	player.global_position = checkpoint_pos
	if boss_started and not Global.roland_defeated and boss != null and is_instance_valid(boss):
		_clear_boss_adds()
		boss.call("reset_fight")
		boss_started = false
		_set_chapel_door(true)
	refresh_objective()
