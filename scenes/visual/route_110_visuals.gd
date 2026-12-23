extends Node2D

# 110 灰鹿古道视觉层：只负责画面，不改出口、碰撞、任务和存档。

const GROUND := preload("res://scenes/visual/assets/route_110/route_110_ground.png")
const DEER_STONE := preload("res://scenes/visual/assets/route_110/deer_stone.png")
const REST_STOP := preload("res://scenes/visual/assets/route_110/rest_stop.png")
const WHITE_DEER_GATE := preload("res://scenes/visual/assets/route_110/white_deer_gate.png")
const SIGNPOST := preload("res://scenes/visual/assets/route_110/signpost.png")

const LIGHT_TEX := preload("res://graphics/camp/light_radial.png")
const GLOW_TEX := preload("res://graphics/fx/glow_white.png")
const FOG_TEX := preload("res://graphics/fx/fog_particle_light.png")

var elapsed := 0.0
var rest_light: PointLight2D


func _ready() -> void:
	_hide_legacy()
	_add_ground()
	_add_landmarks()
	_add_lights()
	_add_atmosphere()
	_add_nameplates()
	_add_player_shadow()


func _process(delta: float) -> void:
	elapsed += delta
	if rest_light != null:
		rest_light.energy = 0.70 * (0.93 + sin(elapsed * 10.0) * 0.05 + sin(elapsed * 16.0) * 0.03)


func _hide_legacy() -> void:
	var parent := get_parent()
	if parent == null:
		return
	for child in parent.get_children():
		if child == self:
			continue
		if child is TileMapLayer or child is Label:
			child.visible = false
		elif child is Sprite2D:
			child.visible = false


func _add_ground() -> void:
	var ground := Sprite2D.new()
	ground.texture = GROUND
	ground.centered = false
	ground.position = Vector2(-320, -270)
	ground.z_index = -20
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ground)


func _add_landmarks() -> void:
	_place(DEER_STONE, Vector2(220, 120), 3)
	_place(REST_STOP, Vector2(550, 105), 4)
	_place(WHITE_DEER_GATE, Vector2(790, 170), 3)
	_place_base(SIGNPOST, Vector2(60, 260), 4)
	_place_base(SIGNPOST, Vector2(165, 330), 4)

	_glow(Vector2(660, 218), Vector2(1.5, 1.1), Color(1.0, 0.62, 0.24, 0.22))
	_glow(Vector2(900, 282), Vector2(1.2, 0.9), Color(1.0, 0.72, 0.34, 0.14))
	_glow(Vector2(478, 300), Vector2(2.2, 1.0), Color(0.48, 0.72, 0.74, 0.10))


func _add_lights() -> void:
	rest_light = _light(Vector2(660, 216), Color(1.0, 0.60, 0.20), 0.70, 1.35)
	_light(Vector2(900, 280), Color(1.0, 0.76, 0.40), 0.42, 1.0)
	_light(Vector2(60, 250), Color(1.0, 0.76, 0.40), 0.30, 0.85)


func _light(pos: Vector2, color: Color, energy: float, light_scale: float) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = LIGHT_TEX
	light.color = color
	light.energy = energy
	light.texture_scale = light_scale
	light.shadow_enabled = false
	light.position = pos
	add_child(light)
	return light


func _add_atmosphere() -> void:
	_add_embers(Vector2(660, 214), 12)
	_add_mist(Vector2(478, 340), 10, 0.20)
	_add_mist(Vector2(478, 130), 7, 0.14)


func _add_embers(pos: Vector2, amount: int) -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = amount
	p.lifetime = 2.4
	p.preprocess = 2.4
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-800, -500, 1800, 1100)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(9, 3, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 26.0
	m.initial_velocity_min = 4.0
	m.initial_velocity_max = 9.0
	m.gravity = Vector3(0, 2.0, 0)
	m.scale_min = 0.06
	m.scale_max = 0.14
	m.color = Color(1.0, 0.50, 0.16, 0.8)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(1.0, 0.50, 0.16, 0.8))
	m.color_ramp = ramp
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


func _add_mist(pos: Vector2, amount: int, alpha: float) -> void:
	var p := GPUParticles2D.new()
	p.texture = FOG_TEX
	p.amount = amount
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-800, -500, 1800, 1100)
	p.z_index = 6
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(18, 4, 1)
	m.direction = Vector3(1, 0, 0)
	m.spread = 180.0
	m.initial_velocity_min = 0.3
	m.initial_velocity_max = 1.3
	m.gravity = Vector3.ZERO
	m.scale_min = 0.18
	m.scale_max = 0.46
	m.color = Color(0.70, 0.78, 0.76, alpha)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(0.70, 0.78, 0.76, alpha))
	m.color_ramp = ramp
	p.process_material = m
	add_child(p)


func _fade(color: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	g.colors = PackedColorArray([
		Color(color.r, color.g, color.b, 0.0),
		color,
		Color(color.r, color.g, color.b, 0.0),
	])
	return g


func _add_nameplates() -> void:
	_direction_sign("← 灰杉村", "白鹿镇 →", Vector2(480, 296))


func _direction_sign(top_text: String, bottom_text: String, center: Vector2) -> void:
	const WIDTH := 92.0
	const LINE_HEIGHT := 15.0
	var panel := Panel.new()
	panel.position = center - Vector2(WIDTH * 0.5, LINE_HEIGHT)
	panel.size = Vector2(WIDTH, LINE_HEIGHT * 2.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 30
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.20, 0.15, 0.10, 0.94)
	style.border_color = Color(0.66, 0.48, 0.28, 1.0)
	style.set_border_width_all(1)
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	panel.add_theme_stylebox_override("panel", style)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	for i in 2:
		var label := Label.new()
		label.text = top_text if i == 0 else bottom_text
		label.position = Vector2(0, float(i) * LINE_HEIGHT)
		label.size = Vector2(WIDTH, LINE_HEIGHT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", font)
		label.add_theme_font_size_override("font_size", 9)
		label.add_theme_color_override("font_color", Color(0.97, 0.89, 0.69))
		label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02))
		label.add_theme_constant_override("outline_size", 2)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(label)
	var pole := ColorRect.new()
	pole.color = Color(0.18, 0.13, 0.09, 0.95)
	pole.position = Vector2(center.x - 2.0, center.y + LINE_HEIGHT)
	pole.size = Vector2(4.0, 18.0)
	pole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pole.z_index = 29
	add_child(pole)
	add_child(panel)


func _nameplate(text_value: String, center: Vector2, width: float, font_size: int) -> void:
	var panel := Panel.new()
	panel.position = center - Vector2(width * 0.5, 7.5)
	panel.size = Vector2(width, 15.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 30
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.20, 0.15, 0.10, 0.94)
	style.border_color = Color(0.66, 0.48, 0.28, 1.0)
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
	label.add_theme_color_override("font_color", Color(0.97, 0.89, 0.69))
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)


func _place(tex: Texture2D, pos: Vector2, z: int) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = pos
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)


func _place_base(tex: Texture2D, base: Vector2, z: int) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = true
	s.position = base - Vector2(0, tex.get_height() * 0.5)
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)


func _glow(pos: Vector2, size: Vector2, color: Color, z: int = 6) -> void:
	var s := Sprite2D.new()
	s.texture = GLOW_TEX
	s.centered = true
	s.position = pos
	s.scale = size
	s.modulate = color
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = cm
	add_child(s)


func _add_player_shadow() -> void:
	var player := get_tree().get_first_node_in_group("Player") as Node2D
	if player == null:
		return
	var s := Sprite2D.new()
	s.texture = GLOW_TEX
	s.centered = true
	s.position = Vector2(0, 5)
	s.scale = Vector2(0.34, 0.11)
	s.modulate = Color(0, 0, 0, 0.32)
	s.z_index = -1
	s.show_behind_parent = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	player.add_child(s)
