extends Node2D

const WHITE_BIRCH_SCENE: PackedScene = preload("res://scenes/level/white_birch.tscn")
const STUMP: Texture2D = preload("res://graphics/trees/white_birch/white_birch_stump.png")
const LOG: Texture2D = preload("res://graphics/trees/white_birch/white_birch_log.png")
const FLOWER: Texture2D = preload("res://graphics/trees/white_birch/white_birch_flower.png")
const FERN: Texture2D = preload("res://graphics/trees/white_birch/white_birch_fern.png")
const TRACKING_QUEST_SCRIPT: Script = preload("res://scenes/level/tracking_quest.gd")
const PICKUP_SCENE: PackedScene = preload("res://scenes/level/pickup_item.tscn")
const BRIDGE_NOTICE_SCENE: PackedScene = preload("res://scenes/level/bridge_notice.tscn")
const MATERIAL_ICON: Texture2D = preload("res://graphics/items/material.png")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy/enemy.tscn")
const BRIDGE_NOTICE_POS := Vector2(466, 1122)
const RETURN_ZONE := Rect2(40.0, -136.0, 96.0, 44.0)
const RETURN_LABEL := "返回 · 白桦径"
const MATERIAL_CACHES := [
	{"pos": Vector2(-140, 900), "flag": "bridge_crate_west", "label": "建材"},
	{"pos": Vector2(500, 780), "flag": "bridge_crate_east", "label": "建材"},
]
const EAST_RECT := Rect2(560, 470, 760, 720)
# Passage layout between the central forest and EastLand (shared with
# scenes/visual/birch_visuals.gd so the coast visuals skip these land cells).
# Water strips keep only two narrow land passages: rows 35-40 (north) and 63-68 (south).
const EAST_CARVE_COLS := [35, 36, 37]
const EAST_CARVE_ROWS := [29, 30, 31, 32, 33, 34, 41, 42, 43, 44, 60, 61, 62, 69, 70, 71, 72, 73]
const EAST_TREE_SPOTS := [
	Vector2(650, 545), Vector2(770, 520), Vector2(900, 525), Vector2(1040, 545),
	Vector2(1180, 570), Vector2(1290, 650), Vector2(660, 870), Vector2(800, 900),
	Vector2(1280, 900), Vector2(700, 1100), Vector2(900, 1160), Vector2(1100, 1140),
]
const EAST_DETAIL_SPOTS := [
	Vector2(720, 850), Vector2(1000, 650), Vector2(1240, 760), Vector2(760, 1000),
]
const EAST_ENEMY_SPOTS := [
	{"pos": Vector2(740, 800), "type": 0, "tier": 1},
	{"pos": Vector2(900, 650), "type": 1, "tier": 1},
	{"pos": Vector2(1080, 900), "type": 0, "tier": 2},
	{"pos": Vector2(1040, 1150), "type": 1, "tier": 2},
]
const BOSS_ADD_INTERVAL := 4.5
const BOSS_ADD_CAP := 4
const BOSS_ADD_RECT := Rect2(300, 1320, 350, 130)
const BOSS_ADD_POINTS: Array[Vector2] = [
	Vector2(340, 1360), Vector2(690, 1360), Vector2(380, 1420),
	Vector2(650, 1420), Vector2(520, 1330), Vector2(440, 1400),
]
const BIRCH_TIER1_HEALTH_MULTIPLIER := 3.1
const BIRCH_TIER2_HEALTH_MULTIPLIER := 4.0
const BIRCH_BOSS_ADD_HEALTH_MULTIPLIER := 2.6

# A/B/C 常见，D/E 稀有；五种都会出现
const BIRCH_STYLE_POOL := [0, 0, 0, 1, 1, 2, 2, 3, 4]
const BIRCH_STYLE_SIZES := [
	Vector2(32, 56),
	Vector2(44, 56),
	Vector2(32, 32),
	Vector2(48, 56),
	Vector2(32, 56),
]
const STUMP_SIZE := Vector2(32, 22)
const LOG_SIZE := Vector2(48, 18)
const THICK_STUMPS := 3
const THICK_LOGS := 2

var rng := RandomNumberGenerator.new()
var objects: Node2D
var return_player: Node2D
var return_hud: Node
var was_near_return := false
var birch_rects: Array[Rect2] = []
var thick_rects: Array[Rect2] = []
var brown_rects: Array[Rect2] = []
var _boss_add_timer := 1.8
var _boss_adds: Array[Node] = []


func _ready() -> void:
	rng.seed = 20261120
	objects = get_node_or_null("Objects")
	if objects == null:
		return
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null:
		if hud.has_method("show_map_title"):
			hud.call("show_map_title", "白桦林地", 2.4)
		elif hud.has_method("show_banner"):
			hud.call("show_banner", "白桦林地", "", 2.4)
	# 从白鹿镇道路进入时固定落在白桦林地的北侧入口；读档时保留存档位置。
	if Global.prologue_travel:
		var player := get_node_or_null("Objects/Player") as Node2D
		if player != null:
			player.global_position = Vector2(88, -80)
			if player.has_method("set_spawn_position"):
				player.call("set_spawn_position", Vector2(88, -80))
	_build_bridge_notice()
	_build_east_extension()
	await _build_white_birch_forest()
	if not is_inside_tree():
		return
	_build_level_quests()
	if hud != null and not Global.birch_intro_seen:
		Global.birch_intro_seen = true
		hud.call("show_dialog", "旁白", "修桥需要三份建材。戴上烬符才能穿过浓雾；雾散之后，灰袍守林人会出现。")
	SaveGame.save_game("白桦林地")


func _process(delta: float) -> void:
	if objects != null:
		_update_boss_adds(delta)
	if return_player == null or not is_instance_valid(return_player):
		return_player = get_tree().get_first_node_in_group("Player") as Node2D
	if return_hud == null or not is_instance_valid(return_hud):
		return_hud = get_tree().get_first_node_in_group("HUD")
	if return_player == null or return_hud == null:
		return
	if bool(return_player.get("dead")) or _return_modal_open():
		if was_near_return:
			was_near_return = false
			return_hud.call("clear_interaction")
		return
	if RETURN_ZONE.has_point(return_player.global_position):
		was_near_return = true
		return_hud.call("show_interaction", "[%s] %s" % [Settings.binding_text("interact"), RETURN_LABEL])
		if Input.is_action_just_pressed("interact"):
			was_near_return = false
			Global.return_to_white_deer_town()
	elif was_near_return:
		was_near_return = false
		return_hud.call("clear_interaction")


func _return_modal_open() -> bool:
	if return_hud == null:
		return false
	for property_name in ["crafting_open", "character_open", "dialog_active", "select_active", "test_menu_open", "death_open"]:
		if return_hud.get(property_name) == true:
			return true
	if return_hud.has_method("dialog_blocks_input") and bool(return_hud.call("dialog_blocks_input")):
		return true
	var death_panel := return_hud.get("death_panel") as Control
	return death_panel != null and death_panel.visible


func _build_bridge_notice() -> void:
	var notice := BRIDGE_NOTICE_SCENE.instantiate() as Node2D
	if notice == null:
		return
	notice.position = BRIDGE_NOTICE_POS
	objects.add_child(notice)
	notice.global_position = BRIDGE_NOTICE_POS


func _build_east_extension() -> void:
	var layers := get_node_or_null("Layers")
	if layers == null:
		return
	var water := layers.get_node_or_null("WaterWorld") as TileMapLayer
	var land := layers.get_node_or_null("LandExtension") as TileMapLayer
	if land == null or land.tile_set == null:
		return

	var start_cell := land.local_to_map(EAST_RECT.position)
	var end_cell := land.local_to_map(EAST_RECT.position + EAST_RECT.size)

	var east_land := TileMapLayer.new()
	east_land.name = "EastLand"
	east_land.tile_set = land.tile_set
	east_land.z_index = 0
	layers.add_child(east_land)

	var cells: Array[Vector2i] = []
	for y in range(start_cell.y, end_cell.y):
		for x in range(start_cell.x, end_cell.x):
			var cell := Vector2i(x, y)
			if EAST_CARVE_COLS.has(x) and EAST_CARVE_ROWS.has(y):
				# Keep these cells as water: they form the inlets that narrow
				# the two passages into the eastern woodland.
				for layer in layers.get_children():
					if layer is TileMapLayer and layer != water:
						(layer as TileMapLayer).erase_cell(cell)
				if water != null:
					water.set_cell(cell, 0, Vector2i(0, 0))
				continue
			if water != null:
				water.erase_cell(cell)
			cells.append(cell)
	if not cells.is_empty():
		east_land.set_cells_terrain_connect(cells, 0, 0, false)

	for spot in EAST_TREE_SPOTS:
		var birch := WHITE_BIRCH_SCENE.instantiate() as Node2D
		if birch == null:
			continue
		birch.set("style_index", int(BIRCH_STYLE_POOL[rng.randi_range(0, BIRCH_STYLE_POOL.size() - 1)]))
		birch.set("scale_override", rng.randf_range(0.95, 1.08))
		birch.position = spot
		objects.add_child(birch)
	for i in EAST_DETAIL_SPOTS.size():
		var spot: Vector2 = EAST_DETAIL_SPOTS[i]
		_add_sprite(STUMP if i % 2 == 0 else LOG, spot, 1.0, rng.randf() < 0.5)
	for i in 10:
		var detail := Vector2(rng.randf_range(600.0, 1280.0), rng.randf_range(520.0, 1160.0))
		if _ground_free(detail):
			_add_sprite(FLOWER if i % 2 == 0 else FERN, detail, rng.randf_range(0.9, 1.1), rng.randf() < 0.5)
	for entry in EAST_ENEMY_SPOTS:
		_spawn_east_enemy(entry)


func _spawn_east_enemy(entry: Dictionary) -> void:
	var enemy := ENEMY_SCENE.instantiate() as Node2D
	if enemy == null:
		return
	var pos: Vector2 = entry["pos"]
	enemy.set("enemy_type", int(entry["type"]))
	enemy.set("region_tier", int(entry["tier"]))
	enemy.set("health_multiplier", BIRCH_TIER2_HEALTH_MULTIPLIER if int(entry["tier"]) >= 2 else BIRCH_TIER1_HEALTH_MULTIPLIER)
	enemy.position = pos
	objects.add_child(enemy)
	enemy.global_position = pos


func _update_boss_adds(delta: float) -> void:
	var boss := get_node_or_null("Layers/Boss") as Node2D
	if boss == null or Global.boss_defeated or not bool(boss.get("active")) or bool(boss.get("dead")):
		_clear_boss_adds()
		_boss_add_timer = 1.8
		return
	_boss_adds = _live_boss_adds()
	_boss_add_timer -= delta
	if _boss_add_timer > 0.0 or _boss_adds.size() >= BOSS_ADD_CAP:
		return
	_boss_add_timer = BOSS_ADD_INTERVAL
	var spot := _find_boss_add_spot(boss.global_position)
	if spot != Vector2.INF:
		_spawn_boss_add(spot)


func _live_boss_adds() -> Array[Node]:
	var alive: Array[Node] = []
	for node in _boss_adds:
		if is_instance_valid(node) and not bool(node.get("dead")):
			alive.append(node)
	return alive


func _find_boss_add_spot(boss_pos: Vector2) -> Vector2:
	var start := randi() % BOSS_ADD_POINTS.size()
	for offset in BOSS_ADD_POINTS.size():
		var pos := BOSS_ADD_POINTS[(start + offset) % BOSS_ADD_POINTS.size()]
		if not BOSS_ADD_RECT.has_point(pos):
			continue
		if return_player != null and is_instance_valid(return_player) and pos.distance_to(return_player.global_position) < 58.0:
			continue
		if pos.distance_to(boss_pos) < 64.0:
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


func _spawn_boss_add(pos: Vector2) -> void:
	var enemy := ENEMY_SCENE.instantiate() as Node2D
	if enemy == null:
		return
	enemy.set("enemy_type", randi() % 2)
	enemy.set("region_tier", 2)
	enemy.set("health_multiplier", BIRCH_BOSS_ADD_HEALTH_MULTIPLIER)
	enemy.position = pos
	objects.add_child(enemy)
	enemy.global_position = pos
	enemy.set("aggro_timer", 999.0)
	enemy.add_to_group("BossAdds")
	enemy.add_to_group("BirchBossAdds")
	_boss_adds.append(enemy)


func _clear_boss_adds() -> void:
	for node in _boss_adds:
		if is_instance_valid(node):
			node.queue_free()
	_boss_adds.clear()


func _build_level_quests() -> void:
	if Global.bridge_repaired:
		return
	for entry in MATERIAL_CACHES:
		var flag := str(entry["flag"])
		if bool(Global.get(flag)):
			continue
		_spawn_material_cache(Vector2(entry["pos"]), flag, str(entry["label"]))

	var tracking := Node2D.new()
	tracking.name = "TrackingQuest"
	tracking.set_script(TRACKING_QUEST_SCRIPT)
	tracking.position = Vector2.ZERO
	objects.add_child(tracking)


func _spawn_material_cache(pos: Vector2, flag: String, label_text: String) -> void:
	var cache_pos := _reachable(pos)
	var pickup := PICKUP_SCENE.instantiate() as Node2D
	if pickup == null:
		return
	pickup.set("flag_name", flag)
	pickup.set("pickup_notice", "获得建材")
	pickup.position = cache_pos
	objects.add_child(pickup)
	pickup.global_position = cache_pos
	pickup.call("setup", "material", "建材", Color(0.95, 0.78, 0.35), MATERIAL_ICON)
	_add_cache_label(pickup, label_text, Vector2(-55, -42))
	_spawn_cache_guards(cache_pos)


func _spawn_cache_guards(pos: Vector2) -> void:
	var plans := [
		{"type": 0, "offset": Vector2(-80, 10)},
		{"type": 1, "offset": Vector2(80, 4)},
	]
	for plan in plans:
		var enemy := ENEMY_SCENE.instantiate() as Node2D
		if enemy == null:
			continue
		var offset: Vector2 = plan["offset"]
		var enemy_pos := _reachable(pos + offset)
		enemy.set("enemy_type", int(plan["type"]))
		enemy.set("region_tier", 1)
		enemy.set("health_multiplier", BIRCH_TIER1_HEALTH_MULTIPLIER)
		enemy.position = enemy_pos
		objects.add_child(enemy)
		enemy.global_position = enemy_pos


func _reachable(point: Vector2) -> Vector2:
	var pos := Global.find_reachable_position(point, 72.0)
	return point if pos == Vector2.INF else pos


func _add_cache_label(parent: Node2D, text: String, offset: Vector2) -> void:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	var label := Label.new()
	label.text = text
	label.position = offset
	label.size = Vector2(110, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 7)
	label.add_theme_color_override("font_color", Color(0.95, 0.82, 0.5))
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.01, 0.95))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 20
	parent.add_child(label)


func _build_white_birch_forest() -> void:
	var brown_trees := get_tree().get_nodes_in_group("Trees")
	var spots: Array[Vector2] = []
	for tree in brown_trees:
		if not is_instance_valid(tree):
			continue
		var node := tree as Node2D
		if node == null:
			continue
		if rng.randf() < 0.22:
			brown_rects.append(Rect2(node.global_position - Vector2(16, 16), Vector2(32, 32)))
			continue
		spots.append(node.global_position + Vector2(0, 13))
		node.queue_free()

	# 等旧树碰撞移除后再做落点检测
	await get_tree().process_frame

	for pos in spots:
		var style := int(BIRCH_STYLE_POOL[rng.randi_range(0, BIRCH_STYLE_POOL.size() - 1)])
		var s := rng.randf_range(0.95, 1.05)
		if _spawn_birch(pos, style, s):
			if rng.randf() < 0.35:
				var extra := pos + Vector2(
					rng.randf_range(-55.0, 55.0),
					rng.randf_range(-24.0, 24.0)
				)
				var extra_style := int(BIRCH_STYLE_POOL[rng.randi_range(0, BIRCH_STYLE_POOL.size() - 1)])
				var extra_scale := rng.randf_range(0.95, 1.05)
				_spawn_birch(extra, extra_style, extra_scale)
			_add_small_details(pos)

	_scatter_thick_debris(spots)


func _spawn_birch(pos: Vector2, style: int, sprite_scale: float) -> bool:
	if not _ground_free(pos):
		return false
	var rect := _birch_rect(pos, style, sprite_scale).grow(2.0)
	if _overlaps_any(rect, birch_rects):
		return false
	if _overlaps_any(rect, brown_rects):
		return false
	if _overlaps_any(rect, thick_rects):
		return false

	var birch := WHITE_BIRCH_SCENE.instantiate() as Node2D
	if birch == null:
		return false
	birch.set("style_index", style)
	birch.set("scale_override", sprite_scale)
	birch.position = pos
	objects.add_child(birch)
	birch_rects.append(rect)
	return true


func _birch_rect(pos: Vector2, style: int, sprite_scale: float) -> Rect2:
	var size: Vector2 = BIRCH_STYLE_SIZES[clampi(style, 0, BIRCH_STYLE_SIZES.size() - 1)]
	var w := size.x * sprite_scale
	var h := size.y * sprite_scale
	return Rect2(pos.x - w * 0.5, pos.y + 3.0 * sprite_scale - h, w, h)


func _scatter_thick_debris(spots: Array[Vector2]) -> void:
	var candidates: Array[Vector2] = []
	for pos in spots:
		for i in 3:
			candidates.append(pos + Vector2(
				rng.randf_range(-80.0, 80.0),
				rng.randf_range(-40.0, 40.0)
			))
	for i in 30:
		candidates.append(Vector2(rng.randf_range(-320.0, 540.0), rng.randf_range(200.0, 980.0)))

	var stump_placed := 0
	var log_placed := 0
	for pos in candidates:
		if stump_placed >= THICK_STUMPS and log_placed >= THICK_LOGS:
			break
		if not _ground_free(pos):
			continue
		if stump_placed < THICK_STUMPS:
			var stump_rect := _detail_rect(pos, STUMP_SIZE).grow(2.0)
			if not _overlaps_any(stump_rect, birch_rects) and not _overlaps_any(stump_rect, brown_rects) and not _overlaps_any(stump_rect, thick_rects):
				_add_sprite(STUMP, pos, 1.0, rng.randf() < 0.5)
				thick_rects.append(stump_rect)
				stump_placed += 1
				continue
		if log_placed < THICK_LOGS:
			var log_rect := _detail_rect(pos, LOG_SIZE).grow(2.0)
			if not _overlaps_any(log_rect, birch_rects) and not _overlaps_any(log_rect, brown_rects) and not _overlaps_any(log_rect, thick_rects):
				_add_sprite(LOG, pos, 1.0, rng.randf() < 0.5)
				thick_rects.append(log_rect)
				log_placed += 1


func _add_small_details(pos: Vector2) -> void:
	if rng.randf() < 0.40:
		var flower_pos := _offset_spot(pos, 30.0, 15.0)
		if flower_pos != Vector2.INF:
			_add_sprite(FLOWER, flower_pos, rng.randf_range(0.9, 1.1), rng.randf() < 0.5)
	if rng.randf() < 0.40:
		var fern_pos := _offset_spot(pos, 32.0, 16.0)
		if fern_pos != Vector2.INF:
			_add_sprite(FERN, fern_pos, rng.randf_range(0.9, 1.1), rng.randf() < 0.5)


func _offset_spot(pos: Vector2, radius: float, height: float) -> Vector2:
	for i in 4:
		var candidate := pos + Vector2(
			rng.randf_range(-radius, radius),
			rng.randf_range(-height, height)
		)
		if _ground_free(candidate):
			return candidate
	return Vector2.INF


func _detail_rect(pos: Vector2, size: Vector2) -> Rect2:
	return Rect2(pos.x - size.x * 0.5, pos.y + 2.0 - size.y, size.x, size.y)


func _overlaps_any(rect: Rect2, list: Array[Rect2]) -> bool:
	for other in list:
		if rect.intersects(other):
			return true
	return false


func _ground_free(pos: Vector2) -> bool:
	var params := PhysicsPointQueryParameters2D.new()
	params.position = pos + Vector2(0, -5)
	params.collision_mask = 1
	params.collide_with_areas = false
	var hits := get_world_2d().direct_space_state.intersect_point(params, 1)
	return hits.is_empty()


func _add_sprite(tex: Texture2D, pos: Vector2, sprite_scale: float, flip: bool) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.position = pos + Vector2(0, 2.0 - tex.get_height() * 0.5)
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.flip_h = flip
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_index = 0
	objects.add_child(sprite)

