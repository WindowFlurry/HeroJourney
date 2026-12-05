extends Node2D

# 神谕山谷视觉层：古石阵、静水池、瀑布、祭坛、职业石碑金色光柱。
# 保留职业石碑 (480,300) 的交互；只替换视觉，不加静态碰撞。

const GROUND := preload("res://scenes/visual/assets/sacred/sacred_valley_ground.png")
const STONE_WARRIOR := preload("res://scenes/visual/assets/sacred/profession_warrior.png")
const STONE_RANGER := preload("res://scenes/visual/assets/sacred/profession_ranger.png")
const STONE_MAGE := preload("res://scenes/visual/assets/sacred/profession_mage.png")
const STONE_BASE := preload("res://scenes/visual/assets/sacred/profession_base.png")
const STANDING_A := preload("res://scenes/visual/assets/sacred/standing_stone_a.png")
const STANDING_B := preload("res://scenes/visual/assets/sacred/standing_stone_b.png")
const ALTAR := preload("res://scenes/visual/assets/sacred/altar_stone.png")
const WATERFALL := preload("res://scenes/visual/assets/sacred/waterfall_sheet.png")
const BEAM := preload("res://scenes/visual/assets/sacred/oracle_beam.png")
const POND := preload("res://scenes/lookdev/assets/pond_water.png")
const RIPPLES := preload("res://scenes/visual/assets/sacred/valley_pool_ripples.png")
const PILLAR := preload("res://graphics/monastery/pillar.png")
const BRAZIER := preload("res://graphics/coast/brazier.png")
const CANDLE := preload("res://graphics/monastery/candle.png")

const FIR_A := preload("res://scenes/visual/assets/grayfir/fir_a.png")
const FIR_B := preload("res://scenes/visual/assets/grayfir/fir_b.png")
const FIR_C := preload("res://scenes/visual/assets/grayfir/fir_c.png")
const BIRCH_A := preload("res://graphics/trees/white_birch/white_birch_a_single.png")
const BIRCH_C := preload("res://graphics/trees/white_birch/white_birch_c_young.png")
const DECOR := preload("res://graphics/tilesets/decoration.png")
const FERN := preload("res://graphics/trees/white_birch/white_birch_fern.png")
const FLOWER := preload("res://graphics/trees/white_birch/white_birch_flower.png")

const LIGHT_TEX := preload("res://graphics/camp/light_radial.png")
const GLOW_TEX := preload("res://graphics/fx/glow_white.png")
const FOG_TEX := preload("res://graphics/fx/fog_particle_light.png")
const FOG_CLOUD := preload("res://scenes/visual/assets/fog_cloud.png")
const WATER_SHADER := preload("res://scenes/visual/shaders/water_flat.gdshader")

var player: Node2D
var hud: Node
var stone_light: PointLight2D
var stones: Array[Dictionary] = []
var animating := false
var active_stone := -1
var was_near_stone := false
var altar_light: PointLight2D
var side_lights: Array[PointLight2D] = []
var mist_nodes: Array[Sprite2D] = []
var mist_bases: Array[Vector2] = []
var elapsed := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 511
	_hide_legacy_profession_stone()
	_add_ground()
	_add_pool()
	_add_profession_stones()
	_add_standing_stones()
	_add_altar()
	_add_waterfall()
	_add_trees()
	_add_decor()
	_add_nameplates()
	_add_lights()
	_add_atmosphere()


func _process(delta: float) -> void:
	elapsed += delta
	if altar_light != null:
		altar_light.energy = 0.86 * (0.93 + sin(elapsed * 9.0) * 0.05)
	for i in side_lights.size():
		side_lights[i].energy = 0.46 * (0.92 + sin(elapsed * 11.0 + i * 1.9) * 0.05)
	for i in mist_nodes.size():
		if i < mist_bases.size():
			mist_nodes[i].position = mist_bases[i] + Vector2(sin(elapsed * 0.06 + i * 1.4) * 12.0, 0)
	_update_stone_interaction()


func _hide_legacy_profession_stone() -> void:
	var world := get_parent().get_node_or_null("World")
	if world == null:
		return
	var stone := world.get_node_or_null("ProfessionStone") as Node2D
	if stone != null:
		stone.visible = false
		stone.set_process(false)


func _add_ground() -> void:
	var ground := Sprite2D.new()
	ground.name = "SacredValleyGround"
	ground.texture = GROUND
	ground.centered = false
	ground.position = Vector2(-320, -230)
	ground.z_index = -20
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ground)


func _add_pool() -> void:
	var water := Sprite2D.new()
	water.name = "ValleyPool"
	water.texture = POND
	water.centered = true
	water.position = Vector2(620, 290)
	water.scale = Vector2(2.0, 1.68)
	water.z_index = 2
	water.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	water.modulate = Color(0.9, 0.96, 1.0, 1.0)
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("deep_color", Vector3(0.035, 0.12, 0.15))
	mat.set_shader_parameter("shallow_color", Vector3(0.08, 0.24, 0.27))
	mat.set_shader_parameter("flatten", 0.88)
	water.material = mat
	add_child(water)
	var ripples := Sprite2D.new()
	ripples.texture = RIPPLES
	ripples.centered = true
	ripples.position = Vector2(620, 290)
	ripples.z_index = 3
	ripples.modulate = Color(0.72, 0.94, 1.0, 0.55)
	ripples.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ripples)
	_glow(Vector2(530, 300), Vector2(0.9, 2.4), Color(1.0, 0.84, 0.48, 0.22))
	_glow(Vector2(620, 290), Vector2(1.8, 1.0), Color(0.24, 0.52, 0.6, 0.10))


func _add_profession_stones() -> void:
	var data := [
		{"id": "warrior", "name": "战士", "pos": Vector2(480, 300), "tex": STONE_WARRIOR,
			"accent": Color(0.90, 0.64, 0.34), "label": Vector2(480, 338), "base": false},
		{"id": "ranger", "name": "游侠", "pos": Vector2(700, 180), "tex": STONE_RANGER,
			"accent": Color(0.49, 0.78, 0.52), "label": Vector2(668, 228), "base": true},
		{"id": "mage", "name": "法师", "pos": Vector2(700, 370), "tex": STONE_MAGE,
			"accent": Color(0.46, 0.69, 0.90), "label": Vector2(668, 418), "base": true},
	]
	for d in data:
		var pos: Vector2 = d["pos"]
		if bool(d["base"]):
			_place(STONE_BASE, pos, Vector2(44, 26), 3)
		var sprite := _place(d["tex"], pos, Vector2(48, 130), 6, Color.WHITE, 0.82)
		var beam := Sprite2D.new()
		beam.texture = BEAM
		beam.centered = false
		beam.scale = Vector2(0.55, 0.55)
		beam.position = pos - Vector2(42 * 0.55, 224 * 0.55)
		beam.z_index = 5
		var accent: Color = d["accent"]
		beam.modulate = Color(accent.r, accent.g, accent.b, 0.08)
		beam.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var cm := CanvasItemMaterial.new()
		cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		beam.material = cm
		add_child(beam)
		var glow := Sprite2D.new()
		glow.texture = GLOW_TEX
		glow.centered = true
		glow.position = pos + Vector2(0, -94)
		glow.scale = Vector2(1.15, 0.95)
		glow.modulate = Color(accent.r, accent.g, accent.b, 0.09)
		glow.z_index = 6
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(glow)
		var ring := Sprite2D.new()
		ring.texture = GLOW_TEX
		ring.centered = true
		ring.position = pos
		ring.scale = Vector2(0.4, 0.28)
		ring.modulate = Color(accent.r, accent.g, accent.b, 0.0)
		ring.z_index = 7
		ring.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(ring)
		_nameplate("%s职业石碑" % str(d["name"]), d["label"], 84, 9)
		d["sprite"] = sprite
		d["beam"] = beam
		d["glow"] = glow
		d["ring"] = ring
		d["top"] = pos + Vector2(0, -94)
		stones.append(d)


func _nearest_stone() -> int:
	if player == null:
		player = get_tree().get_first_node_in_group("Player") as Node2D
	if player == null:
		return -1
	var best := -1
	var best_dist := 68.0
	for i in stones.size():
		var dist: float = player.global_position.distance_to(stones[i]["pos"])
		if dist <= best_dist:
			best_dist = dist
			best = i
	return best


func _update_stone_interaction() -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("Player") as Node2D
	if hud == null:
		hud = get_tree().get_first_node_in_group("HUD")
	if player == null or hud == null:
		return
	active_stone = _nearest_stone()
	for i in stones.size():
		var on: bool = i == active_stone
		var beam: Sprite2D = stones[i]["beam"]
		var glow: Sprite2D = stones[i]["glow"]
		var sprite: Sprite2D = stones[i]["sprite"]
		beam.modulate.a = 0.55 if on else 0.08
		glow.modulate.a = 0.26 if on else 0.09
		sprite.modulate = Color(1.08, 1.08, 1.08, 1.0) if on else Color.WHITE
	if stone_light != null:
		var light_index := active_stone if active_stone >= 0 else 0
		stone_light.position = stones[light_index]["top"]
		var base_energy := 0.98 if active_stone >= 0 else 0.32
		stone_light.energy = base_energy * (0.94 + sin(elapsed * 4.0) * 0.04)
	if animating:
		return
	if hud.get("dialog_active") == true or hud.get("select_active") == true:
		return
	if active_stone >= 0:
		var stone_name: String = stones[active_stone]["name"]
		hud.call("show_interaction", "[%s] 触摸%s职业石碑" % [_interact_key(), stone_name])
		if Input.is_action_just_pressed("interact"):
			_touch_stone(active_stone)
		was_near_stone = true
	elif was_near_stone:
		hud.call("clear_interaction")
		was_near_stone = false


func _touch_stone(index: int) -> void:
	if animating or index < 0 or index >= stones.size():
		return
	if player == null or hud == null:
		return
	if hud.get("dialog_active") == true or hud.get("select_active") == true:
		return
	animating = true
	player.call("set_input_locked", true)
	var d: Dictionary = stones[index]
	var ring: Sprite2D = d["ring"]
	var accent: Color = d["accent"]
	ring.scale = Vector2(0.4, 0.28)
	ring.modulate = Color(accent.r, accent.g, accent.b, 0.52)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(d["beam"], "modulate:a", 0.95, 0.35)
	tw.tween_property(d["glow"], "modulate:a", 0.62, 0.3)
	tw.tween_property(ring, "scale", Vector2(3.0, 2.1), 0.85)
	tw.tween_property(ring, "modulate:a", 0.0, 0.85)
	tw.tween_property(d["sprite"], "modulate", Color(1.22, 1.22, 1.22, 1.0), 0.3)
	_burst(d)
	await get_tree().create_timer(0.9).timeout
	if not is_instance_valid(self):
		return
	d["sprite"].modulate = Color.WHITE
	animating = false
	var quest := get_node_or_null("/root/QuestSystem")
	if quest != null:
		quest.call("open_profession_stone", str(d["id"]), hud)


func _burst(d: Dictionary) -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 24
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 0.75
	p.position = d["top"]
	p.local_coords = false
	p.visibility_rect = Rect2(-700, -500, 1800, 1200)
	p.z_index = 8
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var accent: Color = d["accent"]
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(12, 5, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 40.0
	m.initial_velocity_min = 8.0
	m.initial_velocity_max = 20.0
	m.gravity = Vector3(0, 3, 0)
	m.scale_min = 0.05
	m.scale_max = 0.12
	m.color = Color(accent.r, accent.g, accent.b, 0.9)
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)
	p.finished.connect(p.queue_free)


func _interact_key() -> String:
	var settings := get_node_or_null("/root/Settings")
	if settings != null:
		return str(settings.call("binding_text", "interact"))
	return "E"


func _add_standing_stones() -> void:
	var spots := [
		Vector2(550, 180), Vector2(550, 370),
	]
	for i in spots.size():
		var tex := STANDING_A if i % 2 == 0 else STANDING_B
		shadow(spots[i] + Vector2(2, 0), 14, 5, 55)
		_place(tex, spots[i], Vector2(29, 112), 4, Color(0.85, 0.95, 1.0, 1.0), 0.9)
		_glow(spots[i] + Vector2(0, -56), Vector2(0.45, 0.45), Color(0.5, 0.86, 0.9, 0.16))


func _add_altar() -> void:
	_place(ALTAR, Vector2(760, 296), Vector2(62, 64), 5, Color.WHITE, 0.95)
	_place(BRAZIER, Vector2(760, 292), Vector2(12, 32), 6)
	_place(BRAZIER, Vector2(718, 300), Vector2(12, 32), 6)
	_place(BRAZIER, Vector2(802, 300), Vector2(12, 32), 6)
	for x in [742, 778]:
		_place(CANDLE, Vector2(x, 300), Vector2(6, 20), 6)
	_glow(Vector2(760, 266), Vector2(1.3, 1.0), Color(1.0, 0.66, 0.28, 0.28))
	_glow(Vector2(718, 286), Vector2(0.6, 0.6), Color(1.0, 0.62, 0.24, 0.22))
	_glow(Vector2(802, 286), Vector2(0.6, 0.6), Color(1.0, 0.62, 0.24, 0.22))


func _add_waterfall() -> void:
	var frames := SpriteFrames.new()
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", 9.0)
	for i in 3:
		var at := AtlasTexture.new()
		at.atlas = WATERFALL
		at.region = Rect2(i * 72, 0, 72, 156)
		frames.add_frame("default", at)
	var anim := AnimatedSprite2D.new()
	anim.sprite_frames = frames
	anim.centered = false
	anim.offset = Vector2(-36, -156)
	anim.position = Vector2(820, 250)
	anim.z_index = 5
	anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(anim)
	anim.play("default")
	_glow(Vector2(820, 246), Vector2(1.0, 0.7), Color(0.62, 0.9, 0.94, 0.18))


func _add_trees() -> void:
	for p in [Vector2(210, 170), Vector2(188, 260), Vector2(216, 350), Vector2(198, 440),
			Vector2(760, 188), Vector2(788, 274), Vector2(770, 360), Vector2(744, 452),
			Vector2(300, 506), Vector2(660, 506)]:
		_fir(p, Color(0.84, 0.92, 1.0, 1.0))
	for p in [Vector2(424, 210), Vector2(424, 392), Vector2(760, 388)]:
		shadow(p + Vector2(2, 0), 8, 3, 45)
		_place(PILLAR, p, Vector2(8, 48), 4, Color(0.8, 0.88, 0.96, 1.0))
	for p in [Vector2(392, 470), Vector2(576, 480)]:
		shadow(p + Vector2(2, 0), 8, 3, 44)
		_place(BIRCH_A if p.x < 480 else BIRCH_C, p, Vector2(16, 56), 2, Color(0.8, 0.88, 0.96, 1.0))


func _add_decor() -> void:
	for i in range(42):
		var x := rng.randf_range(200.0, 760.0)
		var y := rng.randf_range(100.0, 520.0)
		if Vector2(x, y).distance_to(Vector2(620, 290)) < 170.0:
			continue
		var cell := _decor_cell(rng.randi_range(0, 3), 1 if rng.randf() < 0.45 else 0)
		_place(cell, Vector2(x, y), Vector2(8, 8), 3, Color(0.78, 0.88, 0.92, 0.85))
	for p in [Vector2(470, 206), Vector2(770, 206), Vector2(470, 374), Vector2(770, 374), Vector2(500, 420)]:
		_place(FERN, p, Vector2(8, 14), 3, Color(0.75, 0.86, 0.86, 0.9))
	for p in [Vector2(440, 250), Vector2(800, 320), Vector2(540, 440)]:
		_place(FLOWER, p, Vector2(6, 6), 3, Color(0.8, 0.86, 0.9, 0.9))


func _add_nameplates() -> void:
	_text_label("神谕山谷", Vector2(480, 60), 11, Color(0.86, 0.9, 0.9))
	_text_label("↓ 101 神谕山径", Vector2(480, 520), 9, Color(0.82, 0.88, 0.94))


func _add_lights() -> void:
	stone_light = _point_light(Vector2(480, 250), Color(1.0, 0.84, 0.46), 0.36, 2.0)
	altar_light = _point_light(Vector2(760, 268), Color(1.0, 0.70, 0.30), 0.86, 1.35)
	side_lights.append(_point_light(Vector2(718, 286), Color(1.0, 0.62, 0.24), 0.46, 0.8))
	side_lights.append(_point_light(Vector2(802, 286), Color(1.0, 0.62, 0.24), 0.46, 0.8))
	_glow(Vector2(480, 250), Vector2(1.2, 1.0), Color(1.0, 0.82, 0.46, 0.22))


func _add_atmosphere() -> void:
	for mist_data in [[620, 330, 1.2, 0.42, 0.10], [470, 430, 1.0, 0.36, 0.07], [820, 260, 0.7, 0.4, 0.10]]:
		var x: float = mist_data[0]
		var y: float = mist_data[1]
		var sx: float = mist_data[2]
		var sy: float = mist_data[3]
		var a: float = mist_data[4]
		var mist := Sprite2D.new()
		mist.texture = FOG_CLOUD
		mist.centered = true
		mist.position = Vector2(x, y)
		mist.scale = Vector2(sx, sy)
		mist.modulate = Color(0.78, 0.88, 0.96, a)
		mist.z_index = 6
		mist.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(mist)
		mist_nodes.append(mist)
		mist_bases.append(mist.position)
	_add_gold_dust()
	_add_waterfall_mist()
	_add_altar_embers()


func _add_gold_dust() -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 64
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.position = Vector2(540, 280)
	p.local_coords = false
	p.visibility_rect = Rect2(-700, -400, 1800, 1100)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(170, 130, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 170.0
	m.initial_velocity_min = 0.2
	m.initial_velocity_max = 1.2
	m.gravity = Vector3.ZERO
	m.scale_min = 0.03
	m.scale_max = 0.08
	m.color = Color(1.0, 0.9, 0.62, 0.6)
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


func _add_waterfall_mist() -> void:
	var p := GPUParticles2D.new()
	p.texture = FOG_TEX
	p.amount = 16
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.position = Vector2(820, 250)
	p.local_coords = false
	p.visibility_rect = Rect2(-700, -400, 1800, 1100)
	p.z_index = 6
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(26, 6, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 35.0
	m.initial_velocity_min = 3.0
	m.initial_velocity_max = 8.0
	m.gravity = Vector3(0, 2, 0)
	m.scale_min = 0.12
	m.scale_max = 0.3
	m.color = Color(0.72, 0.88, 0.92, 0.26)
	p.process_material = m
	add_child(p)


func _add_altar_embers() -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 12
	p.lifetime = 3.0
	p.preprocess = 3.0
	p.position = Vector2(760, 270)
	p.local_coords = false
	p.visibility_rect = Rect2(-700, -400, 1800, 1100)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(18, 3, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 30.0
	m.initial_velocity_min = 3.0
	m.initial_velocity_max = 8.0
	m.gravity = Vector3(0, 2, 0)
	m.scale_min = 0.05
	m.scale_max = 0.12
	m.color = Color(1.0, 0.64, 0.28, 0.8)
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


# ---------------------------------------------------------------- helpers
func _place(texture: Texture2D, base: Vector2, anchor: Vector2, z: int, modulate := Color.WHITE, sprite_scale := 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.centered = false
	s.offset = -anchor
	s.position = base
	s.scale = Vector2(sprite_scale, sprite_scale)
	s.z_index = z
	s.modulate = modulate
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	return s


func _fir(base: Vector2, modulate: Color) -> void:
	var tex: Texture2D = [FIR_A, FIR_B, FIR_C][rng.randi_range(0, 2)]
	shadow(base + Vector2(2, 0), 10, 3, 50)
	_place(tex, base, Vector2(tex.get_width() * 0.5, tex.get_height() - 10.0), 2, modulate)


func _decor_cell(col: int, row: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = DECOR
	at.region = Rect2(col * 16, row * 16, 16, 16)
	return at


func shadow(pos: Vector2, rx: float, ry: float, alpha: int) -> void:
	var s := Sprite2D.new()
	s.texture = GLOW_TEX
	s.centered = true
	s.position = pos
	s.scale = Vector2(rx / 16.0, ry / 16.0)
	s.modulate = Color(0, 0, 0, alpha / 255.0)
	s.z_index = 1
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(s)


func _point_light(pos: Vector2, color: Color, energy: float, tex_scale: float) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = LIGHT_TEX
	light.color = color
	light.energy = energy
	light.texture_scale = tex_scale
	light.shadow_enabled = false
	light.position = pos
	add_child(light)
	return light


func _glow(pos: Vector2, size: Vector2, color: Color) -> void:
	var glow := Sprite2D.new()
	glow.texture = GLOW_TEX
	glow.centered = true
	glow.position = pos
	glow.scale = size
	glow.modulate = color
	glow.z_index = 6
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(glow)


func _nameplate(text_value: String, center: Vector2, width: float, font_size: int) -> void:
	var panel := Panel.new()
	panel.position = center - Vector2(width * 0.5, 7.0)
	panel.size = Vector2(width, 14.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 30
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.18, 0.20, 0.22, 0.94)
	style.border_color = Color(0.44, 0.58, 0.62, 1.0)
	style.set_border_width_all(1)
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.9))
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.07))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)


func _text_label(text_value: String, center: Vector2, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text_value
	label.position = center - Vector2(60, 7)
	label.size = Vector2(120, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.07))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 30
	add_child(label)
