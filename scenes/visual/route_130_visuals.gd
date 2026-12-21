extends Node2D

# 130 失誓朝圣路视觉层。只改画面；出口/碰撞/任务/存档不动。

const GROUND := preload("res://scenes/visual/assets/route_130/route_130_ground.png")
const PILGRIM_WAYSTATION := preload("res://scenes/visual/assets/route_130/pilgrim_waystation.png")
const PILGRIM_RELICS := preload("res://scenes/visual/assets/route_130/pilgrim_relics.png")
const LIGHT_TEX := preload("res://graphics/camp/light_radial.png")
const GLOW_TEX := preload("res://graphics/fx/glow_white.png")
const FOG_TEX := preload("res://graphics/fx/fog_particle_light.png")


func _ready() -> void:
	_hide_legacy()
	_add_ground()
	_add_lights()
	_add_atmosphere()
	_add_pilgrim_setpieces()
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
	_light(Vector2(300, 250), Color(1.0, 0.66, 0.30), 0.48, 0.95)
	_light(Vector2(470, 150), Color(0.64, 0.76, 0.92), 0.22, 1.10)
	_light(Vector2(470, 460), Color(1.0, 0.74, 0.40), 0.24, 0.80)
	_glow(Vector2(300, 250), Vector2(1.3, 0.95), Color(1.0, 0.58, 0.24, 0.20))
	_glow(Vector2(470, 150), Vector2(1.8, 1.0), Color(0.44, 0.62, 0.74, 0.10))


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
	_add_fog(Vector2(470, 300), 10, 0.16)
	_add_fog(Vector2(300, 250), 6, 0.12)
	_add_dust(Vector2(300, 240), 12)


func _add_fog(pos: Vector2, amount: int, alpha: float) -> void:
	var p := GPUParticles2D.new()
	p.texture = FOG_TEX
	p.amount = amount
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-800, -500, 1800, 1100)
	p.z_index = 6
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(180, 80, 1)
	m.direction = Vector3(1, 0, 0)
	m.spread = 180.0
	m.initial_velocity_min = 0.3
	m.initial_velocity_max = 1.0
	m.gravity = Vector3.ZERO
	m.scale_min = 0.16
	m.scale_max = 0.42
	m.color = Color(0.66, 0.74, 0.80, alpha)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(0.66, 0.74, 0.80, alpha))
	m.color_ramp = ramp
	p.process_material = m
	add_child(p)


func _add_dust(pos: Vector2, amount: int) -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = amount
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-800, -500, 1800, 1100)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(18, 4, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 30.0
	m.initial_velocity_min = 0.4
	m.initial_velocity_max = 1.1
	m.gravity = Vector3(0, 0.2, 0)
	m.scale_min = 0.02
	m.scale_max = 0.05
	m.color = Color(0.88, 0.76, 0.48, 0.45)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(0.88, 0.76, 0.48, 0.45))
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


func _add_pilgrim_setpieces() -> void:
	# Mid-road pilgrim stops: a wayside pavilion on the west shoulder and a
	# relic cairn with oath ribbons on the east shoulder.
	_place_piece(PILGRIM_WAYSTATION, Vector2(380, 374), 3)
	_place_piece(PILGRIM_RELICS, Vector2(552, 348), 3)
	_light(Vector2(380, 330), Color(1.0, 0.70, 0.34), 0.42, 0.85)
	_glow(Vector2(380, 330), Vector2(0.55, 0.55), Color(1.0, 0.72, 0.36, 0.22))
	_glow(Vector2(556, 328), Vector2(0.26, 0.26), Color(1.0, 0.74, 0.40, 0.30))
	_add_candle_embers(Vector2(556, 327))


func _place_piece(texture: Texture2D, base: Vector2, z: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.position = base
	sprite.z_index = z
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	return sprite


func _add_candle_embers(pos: Vector2) -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 6
	p.lifetime = 2.6
	p.preprocess = 2.6
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-800, -500, 1800, 1100)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(2, 2, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 22.0
	m.initial_velocity_min = 1.5
	m.initial_velocity_max = 4.0
	m.gravity = Vector3(0, -0.4, 0)
	m.scale_min = 0.015
	m.scale_max = 0.032
	m.color = Color(1.0, 0.72, 0.38, 0.55)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(1.0, 0.72, 0.38, 0.55))
	m.color_ramp = ramp
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


func _add_nameplates() -> void:
	_direction_sign("↑ 失誓修道院", "↓ 白鹿镇", Vector2(470, 270))


func _direction_sign(top_text: String, bottom_text: String, center: Vector2) -> void:
	const WIDTH := 92.0
	const LINE_HEIGHT := 15.0
	var panel := Panel.new()
	panel.position = center - Vector2(WIDTH * 0.5, LINE_HEIGHT)
	panel.size = Vector2(WIDTH, LINE_HEIGHT * 2.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 30
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.18, 0.17, 0.15, 0.94)
	style.border_color = Color(0.52, 0.53, 0.48, 1.0)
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
		label.add_theme_color_override("font_color", Color(0.92, 0.88, 0.76))
		label.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.03))
		label.add_theme_constant_override("outline_size", 2)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(label)
	var pole := ColorRect.new()
	pole.color = Color(0.16, 0.16, 0.14, 0.95)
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
	style.bg_color = Color(0.18, 0.17, 0.15, 0.94)
	style.border_color = Color(0.52, 0.53, 0.48, 1.0)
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
	label.add_theme_color_override("font_color", Color(0.92, 0.88, 0.76))
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.03))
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
