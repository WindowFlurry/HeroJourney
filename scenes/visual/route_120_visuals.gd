extends Node2D

# 120 白桦径视觉层。只改画面；河流碰撞由场景节点负责，任务/出口/存档不动。

const GROUND := preload("res://scenes/visual/assets/route_120/route_120_ground.png")
const FALLEN_LOG := preload("res://scenes/visual/assets/route_120/fallen_birch_log.png")
const MUSHROOM := preload("res://scenes/visual/assets/route_120/mushroom_cluster.png")
const REEDS_A := preload("res://scenes/visual/assets/route_120/river_reeds_a.png")
const REEDS_B := preload("res://scenes/visual/assets/route_120/river_reeds_b.png")
const MOSSY_ROCK := preload("res://scenes/visual/assets/route_120/mossy_roadside_rock.png")
const WILDFLOWER := preload("res://scenes/visual/assets/route_120/wildflower_patch.png")
const CARVED_STUMP := preload("res://scenes/visual/assets/route_120/birch_stump_carved.png")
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
	_light(Vector2(330, 176), Color(1.0, 0.74, 0.38), 0.34, 0.85)
	_glow(Vector2(330, 176), Vector2(1.0, 0.85), Color(1.0, 0.68, 0.30, 0.16))


func _light(pos: Vector2, color: Color, energy: float, light_scale: float) -> void:
	var light := PointLight2D.new()
	light.texture = LIGHT_TEX
	light.color = color
	light.energy = energy
	light.texture_scale = light_scale
	light.shadow_enabled = false
	light.position = pos
	add_child(light)


func _add_atmosphere() -> void:
	_add_mist(Vector2(205, 300), 8, 0.16)
	_add_mist(Vector2(470, 400), 5, 0.10)
	_add_leaves()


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
	m.initial_velocity_max = 1.2
	m.gravity = Vector3.ZERO
	m.scale_min = 0.16
	m.scale_max = 0.38
	m.color = Color(0.78, 0.85, 0.82, alpha)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(0.78, 0.85, 0.82, alpha))
	m.color_ramp = ramp
	p.process_material = m
	add_child(p)


func _add_leaves() -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 20
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector2(480, 260)
	p.local_coords = false
	p.visibility_rect = Rect2(-800, -500, 1800, 1100)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(280, 180, 1)
	m.direction = Vector3(1, 0.35, 0)
	m.spread = 35.0
	m.initial_velocity_min = 0.4
	m.initial_velocity_max = 1.1
	m.gravity = Vector3(0, 1.0, 0)
	m.scale_min = 0.03
	m.scale_max = 0.06
	m.color = Color(0.86, 0.88, 0.74, 0.5)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(0.86, 0.88, 0.74, 0.5))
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
	# 稀疏分布在道路两侧与溪岸，不改碰撞；玩家 z_index 更高，可正常走过。
	# 溪岸香蒲：沿河岸高低交替、拉开间距。
	_place_detail(REEDS_A, Vector2(236, 130), 2)
	_place_detail(REEDS_B, Vector2(238, 230), 2)
	_place_detail(REEDS_A, Vector2(235, 335), 2)
	_place_detail(REEDS_B, Vector2(237, 430), 2)
	# 路西侧：倒木 + 蘑菇 + 刻痕树桩小景，以及分散的野花与苔石。
	_place_detail(CARVED_STUMP, Vector2(302, 345), 2)
	_place_detail(FALLEN_LOG, Vector2(382, 335), 2)
	_place_detail(MUSHROOM, Vector2(426, 345), 2)
	_place_detail(WILDFLOWER, Vector2(402, 140), 2)
	_place_detail(MOSSY_ROCK, Vector2(392, 205), 2)
	# 路东侧：苔石作停顿，野花零星点缀。
	_place_detail(MOSSY_ROCK, Vector2(522, 310), 2)
	_place_detail(WILDFLOWER, Vector2(548, 170), 2)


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
	_direction_sign("↑ 白鹿镇", "↓ 白桦林地", Vector2(460, 285))
	_nameplate("120", Vector2(470, 360), 48, 8)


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
