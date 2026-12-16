extends Node2D

# 101 神谕山径视觉层：山门、石碑、石桥、雾/落叶、清晰的石碑交互。
# 不改出口、出生点、碰撞或任务/存档；岩壁不加静态碰撞（按确认先不加）。

const GROUND := preload("res://scenes/visual/assets/sacred/sacred_path_ground.png")
const GATE := preload("res://scenes/visual/assets/sacred/gate_101.png")
const STELE := preload("res://scenes/visual/assets/sacred/stele_101.png")
const LANTERN := preload("res://scenes/visual/assets/sacred/stone_lantern.png")
const BRIDGE := preload("res://scenes/visual/assets/sacred/bridge_101.png")
const THRESHOLD := preload("res://scenes/visual/assets/sacred/threshold_101.png")
const DEAD_TREE := preload("res://scenes/visual/assets/sacred/dead_tree.png")
const STREAM := preload("res://scenes/visual/assets/sacred/sacred_path_stream.png")
const LEAF := preload("res://scenes/visual/assets/sacred/leaf.png")

const FIR_A := preload("res://scenes/visual/assets/grayfir/fir_a.png")
const FIR_B := preload("res://scenes/visual/assets/grayfir/fir_b.png")
const FIR_C := preload("res://scenes/visual/assets/grayfir/fir_c.png")
const BIRCH_A := preload("res://graphics/trees/white_birch/white_birch_a_single.png")
const BIRCH_D := preload("res://graphics/trees/white_birch/white_birch_d_broad.png")
const DECOR := preload("res://graphics/tilesets/decoration.png")
const FERN := preload("res://graphics/trees/white_birch/white_birch_fern.png")
const FLOWER := preload("res://graphics/trees/white_birch/white_birch_flower.png")

const LIGHT_TEX := preload("res://graphics/camp/light_radial.png")
const GLOW_TEX := preload("res://graphics/fx/glow_white.png")
const FOG_TEX := preload("res://graphics/fx/fog_particle_light.png")
const FOG_CLOUD := preload("res://scenes/visual/assets/fog_cloud.png")
const WATER_SHADER := preload("res://scenes/visual/shaders/water_surface.gdshader")

const STELE_TEXT := "碑上刻着三行旧字：执剑者守土，执弓者望风，执杖者问星。山径只问来者是否愿意独自走完。"

var player: Node2D
var hud: Node
var gate_lights: Array[PointLight2D] = []
var stele_light: PointLight2D
var north_light: PointLight2D
var mist_nodes: Array[Sprite2D] = []
var mist_bases: Array[Vector2] = []
var elapsed := 0.0
var stele_read := false
var was_near_stele := false
var rng := RandomNumberGenerator.new()
var world: Node2D


func _ready() -> void:
	rng.seed = 101
	world = get_parent().get_node_or_null("World") as Node2D
	_add_ground()
	_add_stream()
	_add_structures()
	_add_trees()
	_add_decor()
	_add_nameplates()
	_add_lights()
	_add_atmosphere()


func _process(delta: float) -> void:
	elapsed += delta
	for i in gate_lights.size():
		gate_lights[i].energy = 0.55 * (0.95 + sin(elapsed * 9.0 + i * 1.7) * 0.04)
	if stele_light != null:
		stele_light.energy = 0.34 * (0.94 + sin(elapsed * 5.0) * 0.04)
	for i in mist_nodes.size():
		if i < mist_bases.size():
			mist_nodes[i].position = mist_bases[i] + Vector2(sin(elapsed * 0.07 + i * 1.3) * 12.0, 0)
	_update_stele_interaction()


func _add_ground() -> void:
	var ground := Sprite2D.new()
	ground.name = "SacredPathGround"
	ground.texture = GROUND
	ground.centered = false
	ground.position = Vector2(-320, -230)
	ground.z_index = -20
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ground)


func _add_stream() -> void:
	var stream := Sprite2D.new()
	stream.name = "MountainStream"
	stream.texture = STREAM
	stream.centered = true
	stream.position = Vector2(480, 230)
	stream.z_index = 1
	stream.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stream.modulate = Color(0.45, 0.62, 0.68, 1.0)
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("shimmer", 0.25)
	stream.material = mat
	add_child(stream)


func _add_structures() -> void:
	_place(GATE, Vector2(480, 448), Vector2(62, 100), 4)
	_place(STELE, Vector2(558, 300), Vector2(40, 90), 4)
	_place(LANTERN, Vector2(520, 300), Vector2(15, 45), 4)
	_place(LANTERN, Vector2(428, 446), Vector2(15, 45), 4)
	_place(LANTERN, Vector2(532, 446), Vector2(15, 45), 4)
	_place(BRIDGE, Vector2(480, 230), Vector2(55, 50), 4)
	_place(THRESHOLD, Vector2(480, 104), Vector2(55, 44), 3)
	for p in [Vector2(250, 260), Vector2(710, 320), Vector2(350, 470), Vector2(650, 480), Vector2(345, 80)]:
		_place_ysorted(DEAD_TREE, p, Vector2(22, 58))


func _add_trees() -> void:
	for p in [
		Vector2(300, 120), Vector2(285, 200), Vector2(315, 280), Vector2(290, 360),
		Vector2(305, 440), Vector2(325, 510), Vector2(660, 110), Vector2(690, 190),
		Vector2(650, 270), Vector2(680, 350), Vector2(660, 430), Vector2(690, 500),
		Vector2(370, 100), Vector2(590, 100), Vector2(410, 160), Vector2(550, 160),
	]:
		_fir(p, Color(0.82, 0.9, 1.0, 1.0))
	for p in [Vector2(262, 260), Vector2(640, 300), Vector2(330, 380), Vector2(700, 430)]:
		_place_birch(BIRCH_A if rng.randf() < 0.5 else BIRCH_D, p, Color(0.78, 0.86, 0.94, 1.0))


func _add_decor() -> void:
	for i in range(34):
		var x := rng.randf_range(330.0, 640.0)
		var y := rng.randf_range(40.0, 540.0)
		if absf(x - 480.0) < 42.0 and y > 210.0 and y < 250.0:
			continue
		var cell := _decor_cell(rng.randi_range(0, 3), 1 if rng.randf() < 0.45 else 0)
		_place(cell, Vector2(x, y), Vector2(8, 8), 3, Color(0.8, 0.88, 0.95, 0.9))
	for p in [Vector2(420, 320), Vector2(540, 380), Vector2(380, 260), Vector2(600, 260), Vector2(440, 170), Vector2(520, 150)]:
		_place(FERN, p, Vector2(8, 14), 3, Color(0.78, 0.88, 0.9, 0.9))
	for p in [Vector2(430, 300), Vector2(590, 330), Vector2(400, 460)]:
		_place(FLOWER, p, Vector2(6, 6), 3, Color(0.82, 0.86, 0.92, 0.9))


func _add_nameplates() -> void:
	_nameplate("101 · 神谕山径", Vector2(480, 400), 96, 9)
	_text_label("101", Vector2(558, 252), 9, Color(0.86, 0.9, 0.9))
	_text_label("↓ 灰杉村", Vector2(480, 520), 9, Color(0.82, 0.88, 0.92))
	_text_label("↑ 神谕山谷", Vector2(480, 50), 9, Color(0.82, 0.88, 0.92))


func _add_lights() -> void:
	gate_lights.append(_point_light(Vector2(428, 410), Color(1.0, 0.68, 0.32), 0.55, 0.9))
	gate_lights.append(_point_light(Vector2(532, 410), Color(1.0, 0.68, 0.32), 0.55, 0.9))
	stele_light = _point_light(Vector2(558, 266), Color(0.72, 0.86, 1.0), 0.34, 0.85)
	north_light = _point_light(Vector2(480, 96), Color(0.7, 0.85, 1.0), 0.45, 1.7)
	_glow(Vector2(428, 410), Vector2(1.1, 0.8), Color(1.0, 0.62, 0.28, 0.28))
	_glow(Vector2(532, 410), Vector2(1.1, 0.8), Color(1.0, 0.62, 0.28, 0.26))
	_glow(Vector2(558, 258), Vector2(1.0, 0.9), Color(0.56, 0.82, 0.96, 0.20))
	_glow(Vector2(480, 96), Vector2(2.6, 1.6), Color(0.58, 0.78, 1.0, 0.16))
	_glow(Vector2(480, 108), Vector2(1.2, 0.8), Color(1.0, 0.84, 0.52, 0.12))


func _add_atmosphere() -> void:
	_add_mist(Vector2(430, 190), Vector2(1.2, 0.42), 0.11)
	_add_mist(Vector2(520, 130), Vector2(1.25, 0.44), 0.13)
	_add_mist(Vector2(470, 350), Vector2(0.9, 0.3), 0.07)
	_add_leaves()
	_add_dust()


func _add_mist(pos: Vector2, size: Vector2, alpha: float) -> void:
	var mist := Sprite2D.new()
	mist.texture = FOG_CLOUD
	mist.centered = true
	mist.position = pos
	mist.scale = size
	mist.modulate = Color(0.82, 0.88, 0.94, alpha)
	mist.z_index = 6
	mist.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(mist)
	mist_nodes.append(mist)
	mist_bases.append(pos)


func _add_leaves() -> void:
	var p := GPUParticles2D.new()
	p.texture = LEAF
	p.amount = 44
	p.lifetime = 10.0
	p.preprocess = 10.0
	p.position = Vector2(480, 270)
	p.local_coords = false
	p.visibility_rect = Rect2(-700, -500, 1800, 1200)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(480, 270, 1)
	m.direction = Vector3(0.6, 0.3, 0)
	m.spread = 20.0
	m.initial_velocity_min = 6.0
	m.initial_velocity_max = 16.0
	m.gravity = Vector3(2, 5, 0)
	m.scale_min = 0.6
	m.scale_max = 1.2
	m.color = Color(1, 1, 1, 0.8)
	p.process_material = m
	add_child(p)


func _add_dust() -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 26
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector2(480, 270)
	p.local_coords = false
	p.visibility_rect = Rect2(-700, -500, 1800, 1200)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(460, 250, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 180.0
	m.initial_velocity_min = 0.3
	m.initial_velocity_max = 1.3
	m.gravity = Vector3.ZERO
	m.scale_min = 0.03
	m.scale_max = 0.07
	m.color = Color(1.0, 0.9, 0.7, 0.55)
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


# ---------------------------------------------------------------- interaction
func _update_stele_interaction() -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("Player") as Node2D
	if hud == null:
		hud = get_tree().get_first_node_in_group("HUD")
	if player == null or hud == null:
		return
	if hud.get("dialog_active") == true:
		return
	var near := player.global_position.distance_to(Vector2(558, 304)) <= 54.0
	if near:
		var prompt := "阅读 101 碑文"
		if stele_read:
			prompt = "重读 101 碑文"
		hud.call("show_interaction", "[%s] %s" % [_interact_key(), prompt])
		if Input.is_action_just_pressed("interact"):
			hud.call("show_dialog", "101 石碑", STELE_TEXT)
			stele_read = true
		was_near_stele = true
	elif was_near_stele:
		hud.call("clear_interaction")
		was_near_stele = false


func _interact_key() -> String:
	var settings := get_node_or_null("/root/Settings")
	if settings != null:
		return str(settings.call("binding_text", "interact"))
	return "E"


# ---------------------------------------------------------------- helpers
func _place(texture: Texture2D, base: Vector2, anchor: Vector2, z: int, modulate := Color.WHITE) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.centered = false
	s.offset = -anchor
	s.position = base
	s.z_index = z
	s.modulate = modulate
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	return s


func _place_ysorted(texture: Texture2D, base: Vector2, anchor: Vector2, modulate := Color.WHITE) -> Sprite2D:
	var s := _place(texture, base, anchor, 10, modulate)
	if world != null:
		s.reparent(world, false)
		s.z_index = 10
		s.add_to_group("YsortedTrees")
	return s


func _place_birch(texture: Texture2D, base: Vector2, modulate: Color) -> void:
	shadow(base + Vector2(2, 0), 8, 3, 44)
	_place_ysorted(texture, base, Vector2(texture.get_width() * 0.5, texture.get_height()), modulate)


func _fir(base: Vector2, modulate: Color) -> void:
	var tex: Texture2D = [FIR_A, FIR_B, FIR_C][rng.randi_range(0, 2)]
	_place_ysorted(tex, base, Vector2(tex.get_width() * 0.5, tex.get_height() - 10.0), modulate)


func _decor_cell(col: int, row: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = DECOR
	at.region = Rect2(col * 16, row * 16, 16, 16)
	return at


func _shadow_tex() -> Texture2D:
	return GLOW_TEX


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
	style.bg_color = Color(0.20, 0.19, 0.16, 0.94)
	style.border_color = Color(0.52, 0.54, 0.56, 1.0)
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
	label.add_theme_color_override("font_color", Color(0.92, 0.92, 0.88))
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)


func _text_label(text_value: String, center: Vector2, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text_value
	label.position = center - Vector2(50, 7)
	label.size = Vector2(100, 14)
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
