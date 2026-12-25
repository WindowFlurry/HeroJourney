extends "res://scenes/prologue/prologue_scene_base.gd"

const START := Vector2(300, 1500)
const END := Vector2(6600, 2450)
const FINAL_ISLAND_RADIUS := 250.0
const FINAL_ISLAND_FLATTEN := 0.62
const SEA_SIZE := Vector2(7800, 3000)
const BOAT_SPEED := 230.0
const FINAL_SCENE := "res://scenes/coast/final_island.tscn"
const ROWBOAT: Texture2D = preload("res://graphics/coast/rowboat.png")
const SEA_ROCK: Texture2D = preload("res://graphics/coast/sea_rock.png")
const SHIPWRECK: Texture2D = preload("res://graphics/coast/shipwreck_small.png")
const GLOW: Texture2D = preload("res://graphics/fx/glow_white.png")
const RADAR_SCRIPT: Script = preload("res://scenes/coast/radar_display.gd")

const REEFS := [
	{"pos": Vector2(1250, 1650), "radius": 210.0, "scale": 4.0},
	{"pos": Vector2(2050, 2210), "radius": 245.0, "scale": 4.8},
	{"pos": Vector2(2650, 1040), "radius": 250.0, "scale": 4.8},
	{"pos": Vector2(3050, 2240), "radius": 230.0, "scale": 4.4},
	{"pos": Vector2(3800, 1540), "radius": 240.0, "scale": 4.6},
	{"pos": Vector2(4460, 840), "radius": 220.0, "scale": 4.2},
	{"pos": Vector2(4700, 2130), "radius": 250.0, "scale": 4.8},
	{"pos": Vector2(5380, 1310), "radius": 230.0, "scale": 4.4},
	{"pos": Vector2(5750, 2260), "radius": 245.0, "scale": 4.8},
	{"pos": Vector2(6120, 1760), "radius": 180.0, "scale": 3.8},
]
const WRECKS := [
	{"pos": Vector2(2300, 1540), "rotation": -0.28, "scale": 1.8},
	{"pos": Vector2(4210, 1160), "rotation": 0.35, "scale": 1.9},
	{"pos": Vector2(5180, 1900), "rotation": -0.18, "scale": 1.7},
]

var boat: Sprite2D
var radar_display: Control
var radar_active := false
var radar_seen := false
var arrived := false
var elapsed := 0.0


func on_scene_ready() -> void:
	player.global_position = START
	player.set_spawn_position(START)
	player.speed = BOAT_SPEED
	player.prologue_mode = true
	player.call("set_sailing_mode", true)
	boat = Sprite2D.new()
	boat.texture = ROWBOAT
	boat.scale = Vector2(2.0, 2.0)
	boat.position = Vector2(0, 10)
	boat.z_index = -1
	boat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player.add_child(boat)
	_select_radar_slot()
	_build_sea()
	_build_radar_ui()
	set_objective("驾驶小船前往烬冠岛")
	Settings.bindings_changed.connect(_refresh_radar_hint)
	_refresh_radar_hint()
	show_map_title("外海")
	if not Global.sea_route_intro_seen:
		Global.sea_route_intro_seen = true
		hud.call("show_dialog", "船夫", "雷达会标出白鹿镇码头和烬冠岛。用 %s 操舵，按 [%s] 打开龙潮雷达，船会停下；遇到黑礁就绕开。" % [_steering_keys(), Settings.binding_text("interact")])
	SaveGame.save_game("外海")


func _steering_keys() -> String:
	return "%s / %s / %s / %s" % [Settings.binding_text("up"), Settings.binding_text("left"), Settings.binding_text("down"), Settings.binding_text("right")]


func _refresh_radar_hint() -> void:
	set_tutorial("%s 操舵 · [%s] 开关龙潮雷达（扫描时停船）" % [_steering_keys(), Settings.binding_text("interact")])


func _input(event: InputEvent) -> void:
	if radar_active and event.is_action_pressed("pause"):
		_close_radar()
		get_viewport().set_input_as_handled()


func on_scene_process(delta: float) -> void:
	if arrived or player == null:
		return
	elapsed += delta
	player.global_position.x = clampf(player.global_position.x, 60.0, SEA_SIZE.x - 60.0)
	player.global_position.y = clampf(player.global_position.y, 60.0, SEA_SIZE.y - 60.0)
	if boat != null:
		if absf(player.velocity.x) > 1.0:
			boat.flip_h = player.velocity.x < 0.0
		boat.position.y = 10.0 + sin(elapsed * 3.0) * 2.0

	if radar_active:
		if Input.is_action_just_pressed("interact"):
			_close_radar()
		return

	if _has_radar():
		hud.call("show_interaction", "[%s] 开启龙潮雷达（船会停下）" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			_open_radar()
			return
	if _on_final_island(player.global_position):
		_arrive()


func _on_final_island(pos: Vector2) -> bool:
	# 与 _add_island(END, FINAL_ISLAND_RADIUS, ...) 的绘制轮廓完全一致。
	var rel := pos - END
	var flat := Vector2(rel.x, rel.y / FINAL_ISLAND_FLATTEN)
	var angle := flat.angle()
	var edge := FINAL_ISLAND_RADIUS + sin(angle * 3.0) * FINAL_ISLAND_RADIUS * 0.12
	return flat.length() <= edge


func on_after_revive() -> void:
	player.global_position = START
	_close_radar()


func _select_radar_slot() -> void:
	for i in Global.HOTBAR_SIZE:
		if str(Global.hotbar[i]) == "radar" and int(Global.hotbar_counts[i]) > 0:
			player.call("select_quick_slot", i)
			return


func _has_radar() -> bool:
	for i in Global.HOTBAR_SIZE:
		if str(Global.hotbar[i]) == "radar" and int(Global.hotbar_counts[i]) > 0:
			return true
	return int(Global.inventory.get("radar", 0)) > 0


func show_radar() -> void:
	if radar_active:
		_close_radar()
		return
	_open_radar()


func _open_radar() -> void:
	if radar_active or not _has_radar() or player == null:
		return
	radar_active = true
	hud.call("clear_interaction")
	player.call("set_input_locked", true)
	player.velocity = Vector2.ZERO
	radar_display.call("start_scan", player.global_position, START, END)
	Sfx.play("craft", 1.15, 1.0)


func _close_radar() -> void:
	if not radar_active:
		return
	radar_active = false
	if not radar_seen:
		radar_seen = true
		if hud != null:
			hud.call("show_notice", "雷达上的两个光点：一个是来路，一个是终点。", 4.0)
	if radar_display != null:
		radar_display.visible = false
		radar_display.set_process(false)
	if player != null:
		player.call("set_input_locked", false)


func _arrive() -> void:
	if arrived:
		return
	arrived = true
	player.call("set_input_locked", true)
	hud.call("show_banner", "抵达烬冠岛", "船底撞上黑色的火山岸", 3.0)
	await get_tree().create_timer(2.4, false).timeout
	if not is_inside_tree():
		return
	travel_to(FINAL_SCENE)


func _build_sea() -> void:
	var sea := ColorRect.new()
	sea.name = "Sea"
	sea.color = Color(0.075, 0.18, 0.24, 1.0)
	sea.position = Vector2.ZERO
	sea.size = SEA_SIZE
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sea.z_index = -20
	add_child(sea)
	var deep := ColorRect.new()
	deep.color = Color(0.04, 0.105, 0.15, 0.45)
	deep.position = Vector2(0, 900)
	deep.size = Vector2(SEA_SIZE.x, 1200)
	deep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deep.z_index = -19
	add_child(deep)
	for i in 90:
		var pos := Vector2(
			randf_range(100.0, SEA_SIZE.x - 100.0),
			randf_range(100.0, SEA_SIZE.y - 100.0)
		)
		var wave := Line2D.new()
		wave.points = PackedVector2Array([Vector2(-18, 0), Vector2(0, -4), Vector2(18, 0)])
		wave.width = 2.0
		wave.default_color = Color(0.45, 0.7, 0.78, randf_range(0.12, 0.32))
		wave.position = pos
		wave.z_index = -5
		add_child(wave)
	for reef in REEFS:
		var reef_pos: Vector2 = reef["pos"]
		_add_reef(reef_pos, float(reef["radius"]), float(reef["scale"]))
	for wreck in WRECKS:
		var wreck_pos: Vector2 = wreck["pos"]
		_add_wreck(wreck_pos, float(wreck["rotation"]), float(wreck["scale"]))
	_add_island(START, 190.0, Color(0.24, 0.28, 0.2, 1.0), "白鹿镇码头")
	_add_island(END, FINAL_ISLAND_RADIUS, Color(0.16, 0.08, 0.07, 1.0), "烬冠岛")


func _add_reef(pos: Vector2, radius: float, sprite_scale: float) -> void:
	for i in 5:
		var rock_pos := pos + Vector2(
			randf_range(-radius * 0.55, radius * 0.55),
			randf_range(-radius * 0.4, radius * 0.4)
		)
		var rock_scale := Vector2(
			sprite_scale * randf_range(0.7, 1.0),
			sprite_scale * randf_range(0.6, 0.9)
		)
		var rock := Sprite2D.new()
		rock.texture = SEA_ROCK
		rock.scale = rock_scale
		rock.position = rock_pos
		rock.z_index = 1
		rock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(rock)
		var body := StaticBody2D.new()
		body.name = "ReefRock"
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		var rock_size: Vector2 = SEA_ROCK.get_size()
		rect.size = rock_size * rock_scale * 0.9
		shape.shape = rect
		body.add_child(shape)
		body.position = rock_pos
		add_child(body)


func _add_wreck(pos: Vector2, rotation_value: float, sprite_scale: float) -> void:
	var body := StaticBody2D.new()
	body.name = "Wreck"
	body.collision_layer = 1
	body.collision_mask = 0
	body.rotation = rotation_value
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = SHIPWRECK.get_size() * sprite_scale * 0.9
	shape.shape = rect
	body.add_child(shape)
	add_child(body)
	body.global_position = pos
	var sprite := Sprite2D.new()
	sprite.texture = SHIPWRECK
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.rotation = rotation_value
	sprite.position = pos
	sprite.z_index = 2
	add_child(sprite)


func _add_island(pos: Vector2, radius: float, color: Color, island_name: String) -> void:
	var island := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 25:
		var a := TAU * float(i) / 24.0
		var r := radius + sin(a * 3.0) * radius * 0.12
		points.append(Vector2(cos(a) * r, sin(a) * r * FINAL_ISLAND_FLATTEN))
	island.polygon = points
	island.color = color
	island.position = pos
	island.z_index = -1
	add_child(island)
	if pos == END:
		var glow := Sprite2D.new()
		glow.texture = GLOW
		glow.modulate = Color(0.9, 0.25, 0.12, 0.32)
		glow.scale = Vector2(4.0, 2.4)
		glow.position = pos + Vector2(0, -40)
		glow.z_index = 0
		add_child(glow)
	var label := Label.new()
	label.text = island_name
	label.position = pos + Vector2(-70, -radius * 1.25)
	label.size = Vector2(140, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.48))
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02))
	label.add_theme_constant_override("outline_size", 3)
	label.z_index = 20
	add_child(label)


func _build_radar_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	radar_display = Control.new()
	radar_display.set_script(RADAR_SCRIPT)
	radar_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radar_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(radar_display)
	radar_display.finished.connect(_close_radar)
