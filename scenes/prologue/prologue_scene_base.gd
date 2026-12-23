extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const HUD_SCENE: PackedScene = preload("res://scenes/prologue/prologue_hud.tscn")
const PAUSE_SCENE: PackedScene = preload("res://scenes/ui/pause_menu.tscn")
const GRASS: Texture2D = preload("res://graphics/tilesets/grass.png")
const SOIL: Texture2D = preload("res://graphics/tilesets/soil.png")
const WOOD_FLOOR: Texture2D = preload("res://graphics/camp/camp_floor.png")
const TREE: Texture2D = preload("res://graphics/tilesets/trees.png")
const PLAYER_SHEET: Texture2D = preload("res://graphics/characters/player_animations.png")
const MOUNTAIN: Texture2D = preload("res://graphics/tilesets/mountain.png")
const PLAYER_BODY_RADIUS := 5.0
const MAP_TITLE_DURATION := 2.4

var objects: Node2D
var player
var hud
var loaded_from_save := false
var transitioning := false
var _last_bounty_lock_notice_ms := -9999


func _ready() -> void:
	Global.town_return_pending = false
	loaded_from_save = not SaveGame.pending_player_data.is_empty()
	_create_runtime()
	player.prologue_mode = true
	# 行走/奔跑速度由 player.gd 的 BASE_MOVE_SPEED / RUN_SPEED_MULTIPLIER 统一提供。
	if not Global.profession.is_empty():
		player.call("setup_profession", Global.profession, false)
	hud.revive_requested.connect(_on_revive_requested)
	on_scene_ready()
	QuestSystem.call_deferred("announce_current_chapter")


func _create_runtime() -> void:
	player = get_node_or_null("Player")
	if player == null:
		player = get_node_or_null("World/Player")
	objects = get_node_or_null("Objects") as Node2D
	if player == null:
		if objects == null:
			objects = Node2D.new()
			objects.name = "Objects"
			add_child(objects)
		player = objects.get_node_or_null("Player")
		if player == null:
			player = PLAYER_SCENE.instantiate()
			objects.add_child(player)
	player.z_index = 10
	hud = get_node_or_null("HUD")
	if hud == null:
		hud = HUD_SCENE.instantiate()
		add_child(hud)
	if get_node_or_null("PauseMenu") == null:
		var pause_menu := PAUSE_SCENE.instantiate()
		pause_menu.name = "PauseMenu"
		add_child(pause_menu)


func on_scene_ready() -> void:
	pass


func _process(delta: float) -> void:
	if transitioning:
		return
	var modal_open := false
	for property_name in ["dialog_active", "select_active", "test_menu_open", "character_open", "death_open"]:
		if hud.get(property_name) == true:
			modal_open = true
			break
	if modal_open:
		hud.call("clear_interaction")
		return
	if hud.has_method("dialog_blocks_input") and bool(hud.call("dialog_blocks_input")):
		hud.call("clear_interaction")
		return
	on_scene_process(delta)


func on_scene_process(_delta: float) -> void:
	pass


func player_in_zone(zone: Rect2, body_radius: float = 0.0) -> bool:
	if player == null:
		return false
	var check_zone := zone.grow(body_radius) if body_radius > 0.0 else zone
	return check_zone.has_point(player.global_position)


func show_map_title(map_name: String) -> void:
	if hud == null:
		return
	if hud.has_method("show_map_title"):
		hud.call("show_map_title", map_name, MAP_TITLE_DURATION)
	elif hud.has_method("show_banner"):
		hud.call("show_banner", map_name, "", MAP_TITLE_DURATION)


func resolve_spawn(default_position: Vector2, entries: Dictionary = {}) -> void:
	var spawn_id := Global.prologue_scene_spawn
	if Global.prologue_travel:
		# 场景切换时按目标场景的入口/默认点出生，不能沿用上一个场景的坐标
		player.global_position = entries.get(spawn_id, default_position)
	elif not spawn_id.is_empty() and entries.has(spawn_id):
		player.global_position = entries[spawn_id]
	elif not loaded_from_save:
		player.global_position = default_position
	Global.prologue_scene_spawn = ""
	Global.prologue_travel = false


func travel_to(scene_path: String, spawn_id: String = "") -> void:
	if transitioning:
		return
	if BountySystem != null and not BountySystem.can_change_scene():
		var now := Time.get_ticks_msec()
		if hud != null and now - _last_bounty_lock_notice_ms >= 1500:
			_last_bounty_lock_notice_ms = now
			hud.call("show_notice", "精英仍在追猎，无法离开此区域。", 2.4)
		return
	transitioning = true
	SaveGame.pending_player_data = player.call("get_save_data")
	Global.prologue_scene_spawn = spawn_id
	Global.prologue_travel = true
	var err := get_tree().change_scene_to_file(scene_path)
	if err != OK:
		# 场景加载失败时恢复状态，避免关卡切换后卡死在黑屏/无输入状态。
		transitioning = false
		Global.prologue_travel = false
		Global.prologue_scene_spawn = ""
		push_error("无法切换场景 %s：%s" % [scene_path, error_string(err)])
		if hud != null:
			hud.call("show_notice", "无法进入下一个区域")


func show_tip_later(title: String, body: String, delay: float = 3.2) -> void:
	var timer := get_tree().create_timer(maxf(delay, 0.1))
	timer.timeout.connect(_show_tip_after_delay.bind(title, body))


func _show_tip_after_delay(title: String, body: String) -> void:
	if is_inside_tree() and hud != null:
		hud.call("show_center_tip", title, body, 4.6)


func set_objective(text: String) -> void:
	hud.call("set_objective", text)


func set_tutorial(text: String) -> void:
	hud.call("show_tutorial", text)


func add_tile_area(
	rect: Rect2,
	texture: Texture2D,
	tile_choices: Array[Vector2i],
	tile_scale: int = 2,
	rng_seed: int = 1,
	offset: Vector2i = Vector2i.ZERO,
) -> TileMapLayer:
	var tile_source := TileSetAtlasSource.new()
	tile_source.texture = texture
	tile_source.texture_region_size = Vector2i(16, 16)
	for coords in tile_choices:
		tile_source.create_tile(coords)
	var tile_set := TileSet.new()
	tile_set.add_source(tile_source, 0)
	var layer := TileMapLayer.new()
	layer.tile_set = tile_set
	layer.position = rect.position
	layer.scale = Vector2(tile_scale, tile_scale)
	layer.z_index = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var cols := ceili(rect.size.x / (16.0 * tile_scale))
	var rows := ceili(rect.size.y / (16.0 * tile_scale))
	for y in rows:
		for x in cols:
			var coords: Vector2i = tile_choices[rng.randi_range(0, tile_choices.size() - 1)]
			layer.set_cell(Vector2i(x, y) + offset, 0, coords)
	objects.add_child(layer)
	return layer


func add_blocker(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size * 0.5
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	objects.add_child(body)
	return body


func add_tree(pos: Vector2, tree_scale: float = 1.3, flip: bool = false) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = TREE
	atlas.region = Rect2(0 if not flip else 32, 0, 32, 32)
	var sprite := Sprite2D.new()
	sprite.texture = atlas
	sprite.position = pos
	sprite.scale = Vector2.ONE * tree_scale
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	objects.add_child(sprite)


func add_sprite(texture: Texture2D, pos: Vector2, sprite_scale: float = 1.0, tint: Color = Color.WHITE) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = pos
	sprite.scale = Vector2.ONE * sprite_scale
	sprite.modulate = tint
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	objects.add_child(sprite)
	return sprite


func add_atlas_sprite(
	texture: Texture2D,
	region: Rect2,
	pos: Vector2,
	sprite_scale: float = 1.0,
	tint: Color = Color.WHITE,
) -> Sprite2D:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = region
	return add_sprite(atlas, pos, sprite_scale, tint)


func add_person(pos: Vector2, tint: Color = Color.WHITE, frame: int = 0) -> Sprite2D:
	var atlas := AtlasTexture.new()
	atlas.atlas = PLAYER_SHEET
	atlas.region = Rect2((frame % 26) * 48, 0, 48, 48)
	var sprite := Sprite2D.new()
	sprite.texture = atlas
	sprite.position = pos
	sprite.scale = Vector2(1.4, 1.4)
	sprite.modulate = tint
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_index = 3
	objects.add_child(sprite)
	return sprite


func add_world_label(text: String, pos: Vector2, size: int = 9, color: Color = Color(1.0, 0.86, 0.55)) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size = Vector2(110, 18)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", hud.ui_font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.01, 0.95))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 20
	objects.add_child(label)
	return label


func _on_revive_requested() -> void:
	player.call("revive_at_camp")
	player.call("set_input_locked", false)
	on_after_revive()


func on_after_revive() -> void:
	pass

