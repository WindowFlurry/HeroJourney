extends "res://scenes/prologue/prologue_scene_base.gd"

const START := Vector2(300, 1500)
const END := Vector2(6600, 2450)
const FINAL_ISLAND_RADIUS := 250.0
const FINAL_ISLAND_FLATTEN := 0.62
const SEA_SIZE := Vector2(7800, 3000)
const BOAT_SPEED := 230.0
const FINAL_SCENE := "res://scenes/coast/final_island.tscn"
const ROWBOAT := preload("res://scenes/visual/assets/tide/skiff.png")
const SWELL := preload("res://scenes/visual/assets/tide/swell.png")
const GLINT := preload("res://scenes/visual/shaders/shore_glint.gdshader")
const HARBOR := preload("res://scenes/visual/assets/tide/harbor.png")
const CALDERA := preload("res://scenes/visual/assets/tide/caldera.png")
const SHIPWRECK := preload("res://scenes/visual/assets/coast/galleon.png")
const ROCKS := [preload("res://scenes/visual/assets/tide/reef0.png"),
	preload("res://scenes/visual/assets/tide/reef1.png"), preload("res://scenes/visual/assets/tide/reef2.png")]
# Preserve the original physics footprints independently of the new sprites.
const ROCK_SIZE := Vector2(32, 24)
const WRECK_SIZE := Vector2(192, 128)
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
var arrived := false
var elapsed := 0.0
var wake: Array[Vector2] = []
var sample_clock := 0.0


func on_scene_ready() -> void:
	player.global_position = START
	player.set_spawn_position(START)
	player.speed = BOAT_SPEED
	player.prologue_mode = true
	player.call("set_sailing_mode", true)
	boat = Sprite2D.new()
	boat.texture = ROWBOAT
	boat.position = Vector2(0, 2)
	boat.z_index = -1
	boat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player.add_child(boat)
	_build_sea()
	set_objective("驾驶小船前往烬冠岛")
	set_tutorial("%s 操舵 · 避开黑礁与沉船，驶向烬冠岛" % _steering_keys())
	show_map_title("外海")
	if not Global.sea_route_intro_seen:
		Global.sea_route_intro_seen = true
		hud.call("show_dialog", "船夫", "用 %s 操舵，避开黑礁与沉船，驶向烬冠岛。" % _steering_keys())
	SaveGame.save_game("外海")


func _steering_keys() -> String:
	return "%s / %s / %s / %s" % [Settings.binding_text("up"), Settings.binding_text("left"), Settings.binding_text("down"), Settings.binding_text("right")]


func on_scene_process(delta: float) -> void:
	if arrived or player == null:
		return
	elapsed += delta
	player.global_position.x = clampf(player.global_position.x, 60.0, SEA_SIZE.x - 60.0)
	player.global_position.y = clampf(player.global_position.y, 60.0, SEA_SIZE.y - 60.0)
	if boat != null:
		if absf(player.velocity.x) > 1.0:
			boat.flip_h = player.velocity.x < 0.0
		boat.position.y = 2.0 + roundf(sin(elapsed * 3.0) * 2.0)
	_update_wake(delta)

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


func _update_wake(delta: float) -> void:
	sample_clock += delta
	if sample_clock < 0.035:
		return
	sample_clock = fmod(sample_clock, 0.035)
	var pos: Vector2 = player.global_position
	if not wake.is_empty() and wake[0].distance_to(pos) > 60:
		wake.clear()
	if not radar_active and player.velocity.length_squared() > 1.0:
		wake.push_front(pos)
		if wake.size() > 14:
			wake.pop_back()
	elif not wake.is_empty():
		wake.pop_back()
	queue_redraw()


func _draw() -> void:
	for i in range(1, wake.size()):
		var side := wake[i].direction_to(wake[i - 1]).orthogonal()
		for sign_dir in [-1, 1]:
			var pos: Vector2 = wake[i] + side * sign_dir * (11 + i * 1.45 + sin(i * 2.0 + elapsed * 7.0))
			var foam := Color(0.74, 0.96, 0.93, 0.85 * (1.0 - i / 14.0))
			draw_rect(Rect2(pos.round(), Vector2(6, 1)), foam)
			draw_rect(Rect2(pos.round() + Vector2(3, 2), Vector2(2, 1)), foam)


func _build_sea() -> void:
	var sea := Sprite2D.new()
	sea.name = "Sea"
	sea.texture = SWELL
	sea.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sea.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sea.region_enabled = true
	# Extend by a viewport margin for sailing along the map boundary.
	sea.region_rect = Rect2(Vector2.ZERO, SEA_SIZE + Vector2(512, 320))
	sea.position = SEA_SIZE * 0.5
	sea.z_index = -20
	var sheen := ShaderMaterial.new()
	sheen.shader = GLINT
	sea.material = sheen
	add_child(sea)
	for reef in REEFS:
		var reef_pos: Vector2 = reef["pos"]
		_add_reef(reef_pos, float(reef["radius"]), float(reef["scale"]))
	for wreck in WRECKS:
		var wreck_pos: Vector2 = wreck["pos"]
		_add_wreck(wreck_pos, float(wreck["rotation"]), float(wreck["scale"]))
	_add_island(START, HARBOR, 190.0, "白鹿镇码头")
	_add_island(END, CALDERA, FINAL_ISLAND_RADIUS, "烬冠岛")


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
		rock.texture = ROCKS[i % ROCKS.size()]
		rock.scale = ROCK_SIZE * rock_scale / Vector2(144, 96)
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
		rect.size = ROCK_SIZE * rock_scale * 0.9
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
	rect.size = WRECK_SIZE * sprite_scale * 0.9
	shape.shape = rect
	body.add_child(shape)
	add_child(body)
	body.global_position = pos
	var sprite := Sprite2D.new()
	sprite.texture = SHIPWRECK
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = WRECK_SIZE * sprite_scale / SHIPWRECK.get_size()
	sprite.rotation = rotation_value
	sprite.position = pos
	sprite.z_index = 2
	add_child(sprite)


func _add_island(pos: Vector2, texture: Texture2D, radius: float, island_name: String) -> void:
	var island := add_sprite(texture, pos)
	island.z_index = -1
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
