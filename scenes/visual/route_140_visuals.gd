extends Node2D

# 140 赤烬驿道视觉层。只改画面；熔岩裂隙碰撞由场景节点负责。

const GROUND := preload("res://scenes/visual/assets/route_140/route_140_ground.png")
const CHARRED_SIGNPOST := preload("res://scenes/visual/assets/route_140/charred_signpost.png")
const EMBER_CAIRN := preload("res://scenes/visual/assets/route_140/ember_cairn.png")
const SCORCHED_CARGO := preload("res://scenes/visual/assets/route_140/scorched_cargo_debris.png")
const CHARRED_STUMP := preload("res://scenes/visual/assets/route_140/charred_stump.png")
const DEAD_BRAMBLE := preload("res://scenes/visual/assets/route_140/dead_bramble.png")
const RUNE_WAYSTONE := preload("res://scenes/visual/assets/route_140/rune_waystone.png")
const LIGHT_TEX := preload("res://graphics/camp/light_radial.png")
const GLOW_TEX := preload("res://graphics/fx/glow_white.png")
const FOG_TEX := preload("res://graphics/fx/fog_particle_light.png")


func _ready() -> void:
	_hide_legacy()
	_add_ground()
	_add_lights()
	_add_roadside_details()
	_add_atmosphere()
	_add_nameplates()
	_add_player_shadow()


func _hide_legacy() -> void:
	var parent := get_parent()
	if parent == null:
		return
	for child in parent.get_children():
		if child == self:
			continue
		if child is TileMapLayer or child is Label or child is Sprite2D:
			child.visible = false


func _add_ground() -> void:
	var ground := Sprite2D.new()
	ground.texture = GROUND
	ground.centered = false
	ground.position = Vector2(-320, -270)
	ground.z_index = -20
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ground)


func _add_lights() -> void:
	_light(Vector2(610, 210), Color(1.0, 0.56, 0.20), 0.52, 1.10)
	_light(Vector2(884, 290), Color(1.0, 0.30, 0.12), 0.32, 1.35)
	_light(Vector2(76, 250), Color(1.0, 0.72, 0.36), 0.24, 0.80)
	_glow(Vector2(610, 210), Vector2(1.4, 1.0), Color(1.0, 0.50, 0.18, 0.20))
	_glow(Vector2(884, 290), Vector2(2.4, 1.4), Color(0.86, 0.24, 0.10, 0.20))


func _light(pos: Vector2, color: Color, energy: float, scale: float) -> void:
	var light := PointLight2D.new()
	light.texture = LIGHT_TEX
	light.color = color
	light.energy = energy
	light.texture_scale = scale
	light.shadow_enabled = false
	light.position = pos
	add_child(light)


func _add_atmosphere() -> void:
	_add_ash(Vector2(470, 300), 18)
	_add_smoke(Vector2(610, 200), 8, 0.20)
	_add_embers(Vector2(884, 290), 12)


func _add_ash(pos: Vector2, amount: int) -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = amount
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-800, -500, 1800, 1100)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(260, 200, 1)
	m.direction = Vector3(1, 0.25, 0)
	m.spread = 40.0
	m.initial_velocity_min = 0.4
	m.initial_velocity_max = 1.0
	m.gravity = Vector3(0, 0.4, 0)
	m.scale_min = 0.02
	m.scale_max = 0.05
	m.color = Color(0.76, 0.70, 0.60, 0.38)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(0.76, 0.70, 0.60, 0.38))
	m.color_ramp = ramp
	p.process_material = m
	add_child(p)


func _add_smoke(pos: Vector2, amount: int, alpha: float) -> void:
	var p := GPUParticles2D.new()
	p.texture = FOG_TEX
	p.amount = amount
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-800, -500, 1800, 1100)
	p.z_index = 8
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(6, 2, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 18.0
	m.initial_velocity_min = 2.0
	m.initial_velocity_max = 5.0
	m.gravity = Vector3.ZERO
	m.scale_min = 0.12
	m.scale_max = 0.30
	m.color = Color(0.52, 0.47, 0.42, alpha)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(0.52, 0.47, 0.42, alpha))
	m.color_ramp = ramp
	p.process_material = m
	add_child(p)


func _add_embers(pos: Vector2, amount: int) -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = amount
	p.lifetime = 2.5
	p.preprocess = 2.5
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-800, -500, 1800, 1100)
	p.z_index = 8
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(32, 4, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 24.0
	m.initial_velocity_min = 4.0
	m.initial_velocity_max = 9.0
	m.gravity = Vector3(0, 1.5, 0)
	m.scale_min = 0.04
	m.scale_max = 0.10
	m.color = Color(1.0, 0.42, 0.14, 0.8)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(1.0, 0.42, 0.14, 0.8))
	m.color_ramp = ramp
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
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


func _add_roadside_details() -> void:
	# 沿驿道两侧稀疏布置，避开原有驿站、残车与熔岩裂隙；不改碰撞。
	# 路北侧路肩。
	_place_detail(CHARRED_STUMP, Vector2(155, 248), 2)
	_place_detail(CHARRED_STUMP, Vector2(335, 248), 2)
	_place_detail(RUNE_WAYSTONE, Vector2(452, 250), 2)
	_place_detail(SCORCHED_CARGO, Vector2(700, 252), 2)
	_place_detail(DEAD_BRAMBLE, Vector2(860, 246), 2)
	# 路南侧路肩。
	_place_detail(DEAD_BRAMBLE, Vector2(230, 345), 2)
	_place_detail(CHARRED_SIGNPOST, Vector2(505, 345), 2)
	_place_detail(EMBER_CAIRN, Vector2(585, 372), 2)
	_place_detail(CHARRED_STUMP, Vector2(795, 343), 2)
	# 余烬与符文的小范围暖光（仅叠加发光贴图，不增加 PointLight2D）。
	_glow(Vector2(585, 363), Vector2(0.50, 0.32), Color(1.0, 0.48, 0.18, 0.16))
	_glow(Vector2(452, 230), Vector2(0.35, 0.55), Color(1.0, 0.55, 0.24, 0.14))
	_add_embers(Vector2(585, 360), 6)


func _place_detail(texture: Texture2D, base: Vector2, z: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.position = base
	sprite.z_index = z
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	return sprite


func _add_nameplates() -> void:
	_direction_sign("← 白鹿镇", "赤烬海岸 →", Vector2(480, 290))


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
		label.add_theme_color_override("font_color", Color(0.97, 0.88, 0.68))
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
	label.add_theme_color_override("font_color", Color(0.97, 0.88, 0.68))
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)


func _glow(pos: Vector2, size: Vector2, color: Color) -> void:
	var s := Sprite2D.new()
	s.texture = GLOW_TEX
	s.centered = true
	s.position = pos
	s.scale = size
	s.modulate = color
	s.z_index = 7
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
