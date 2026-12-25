extends Node2D

# 白鹿镇视觉层：只负责画面，不改碰撞、四向出口、米拉/码头交互和存档。

const GROUND := preload("res://scenes/visual/assets/white_deer/white_deer_ground.png")
const STATUE_TEX := preload("res://scenes/visual/assets/white_deer/white_deer_statue.png")
const DOCK_WATER_MASK := preload("res://scenes/visual/assets/white_deer/dock_water_mask.png")
const WATER_SHADER := preload("res://scenes/visual/shaders/water.gdshader")
const LIGHT_TEX := preload("res://graphics/camp/light_radial.png")
const GLOW_TEX := preload("res://graphics/fx/glow_white.png")
const FOG_TEX := preload("res://graphics/fx/fog_particle_light.png")

var elapsed := 0.0
var forge_light: PointLight2D
var run_once := false


func _ready() -> void:
	_hide_legacy()
	_add_ground()
	_add_statue()
	_add_dock_water()
	_add_lights()
	_add_atmosphere()
	_add_nameplates()
	_add_player_shadow()
	call_deferred("_hide_runtime_ui")


func _process(delta: float) -> void:
	elapsed += delta
	if forge_light != null:
		forge_light.energy = 0.82 * (0.94 + sin(elapsed * 9.0) * 0.05 + sin(elapsed * 15.0 + 1.0) * 0.03)


func _hide_legacy() -> void:
	# The scene is rebuilt, but this keeps the layer safe on an older town scene.
	var parent := get_parent()
	if parent == null:
		return
	for child in parent.get_children():
		if child == self:
			continue
		if child.name == "World":
			for sub in child.get_children():
				if sub is TileMapLayer or sub is Label:
					sub.visible = false
				elif sub is Sprite2D:
					sub.visible = false
		elif child is TileMapLayer or child is Label:
			child.visible = false


func _hide_runtime_ui() -> void:
	var world := get_parent().get_node_or_null("World")
	if world == null:
		return
	for child in world.get_children():
		if child.name == "TownDock":
			# Keep _process alive for the dock interaction; only hide its old drawing.
			child.visible = false
		elif child is Label:
			var t := (child as Label).text
			if t == "↑ 失誓修道院" or t == "↓ 白桦林地" or t == "赤烬海岸 →":
				child.visible = false
		elif child.name == "MiraQuestNPC":
			for sub in child.get_children():
				if sub is Label:
					sub.visible = false
	if not run_once:
		run_once = true


func _add_ground() -> void:
	var ground := Sprite2D.new()
	ground.texture = GROUND
	ground.centered = false
	ground.position = Vector2(-320, -270)
	ground.z_index = -20
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ground)


func _add_statue() -> void:
	# Standalone statue sprite layered over the deerless baked fountain basin.
	# Basin centre is world (470, 300); sprite texture is 96x168, opaque
	# subject bbox x7-88, y2-161.
	var statue := Sprite2D.new()
	statue.name = "WhiteDeerStatue"
	statue.texture = STATUE_TEX
	statue.centered = false
	var s := 0.55
	statue.scale = Vector2(s, s)
	statue.position = Vector2(470.0 - 96.0 * s / 2.0, 300.0 - 161.0 * s + 12.0)
	statue.z_index = -10
	statue.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(statue)


func _add_dock_water() -> void:
	# Animated surface over the baked dock pool; the mask keeps pier, boat
	# and shoreline foam from the ground image untouched.
	var water := Sprite2D.new()
	water.name = "DockWater"
	water.texture = DOCK_WATER_MASK
	water.centered = false
	water.position = Vector2(744, 424)
	water.z_index = -19
	water.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("shimmer", 0.6)
	water.material = mat
	add_child(water)

	var glints := GPUParticles2D.new()
	glints.texture = GLOW_TEX
	glints.amount = 10
	glints.lifetime = 3.2
	glints.preprocess = 3.2
	glints.position = Vector2(855, 500)
	glints.local_coords = false
	glints.visibility_rect = Rect2(-800, -500, 1800, 1100)
	glints.z_index = 7
	glints.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(88, 42, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 90.0
	m.initial_velocity_min = 0.1
	m.initial_velocity_max = 0.5
	m.gravity = Vector3.ZERO
	m.scale_min = 0.03
	m.scale_max = 0.07
	m.color = Color(0.66, 0.92, 0.92, 0.42)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(0.66, 0.92, 0.92, 0.42))
	m.color_ramp = ramp
	glints.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glints.material = cm
	add_child(glints)


func _add_lights() -> void:
	forge_light = _light(Vector2(720, 370), Color(1.0, 0.48, 0.16), 0.82, 1.45)
	_light(Vector2(42, 270), Color(1.0, 0.76, 0.40), 0.44, 1.0)
	_light(Vector2(187, 130), Color(1.0, 0.76, 0.40), 0.34, 0.95)
	_light(Vector2(720, 130), Color(1.0, 0.78, 0.44), 0.38, 1.0)
	_light(Vector2(205, 390), Color(1.0, 0.72, 0.36), 0.30, 0.90)
	_light(Vector2(860, 430), Color(1.0, 0.78, 0.44), 0.34, 0.95)

	for spec in [
		[Vector2(42, 280), Vector2(1.3, 0.9), Color(1.0, 0.70, 0.32, 0.16)],
		[Vector2(720, 376), Vector2(1.7, 1.2), Color(1.0, 0.42, 0.12, 0.22)],
		[Vector2(470, 292), Vector2(1.4, 0.9), Color(0.52, 0.76, 0.76, 0.12)],
		[Vector2(860, 438), Vector2(1.2, 0.9), Color(1.0, 0.72, 0.36, 0.14)],
	]:
		_glow(spec[0], spec[1], spec[2])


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
	_add_smoke(Vector2(720, 340), 9, 0.22)
	_add_spray(Vector2(470, 292), 18)
	_add_leaves()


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
	m.emission_box_extents = Vector3(6, 3, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 18.0
	m.initial_velocity_min = 2.0
	m.initial_velocity_max = 5.0
	m.gravity = Vector3.ZERO
	m.scale_min = 0.12
	m.scale_max = 0.32
	m.color = Color(0.62, 0.58, 0.52, alpha)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(0.62, 0.58, 0.52, alpha))
	m.color_ramp = ramp
	p.process_material = m
	add_child(p)


func _add_spray(pos: Vector2, amount: int) -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = amount
	p.lifetime = 1.6
	p.preprocess = 1.6
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-800, -500, 1800, 1100)
	p.z_index = 8
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(6, 2, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 32.0
	m.initial_velocity_min = 6.0
	m.initial_velocity_max = 13.0
	m.gravity = Vector3(0, 8.0, 0)
	m.scale_min = 0.03
	m.scale_max = 0.08
	m.color = Color(0.72, 0.90, 0.92, 0.7)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(0.72, 0.90, 0.92, 0.7))
	m.color_ramp = ramp
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


func _add_leaves() -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 18
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector2(480, 260)
	p.local_coords = false
	p.visibility_rect = Rect2(-800, -500, 1800, 1100)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(300, 180, 1)
	m.direction = Vector3(1, 0.3, 0)
	m.spread = 40.0
	m.initial_velocity_min = 0.4
	m.initial_velocity_max = 1.2
	m.gravity = Vector3(0, 1.0, 0)
	m.scale_min = 0.035
	m.scale_max = 0.07
	m.color = Color(0.80, 0.64, 0.32, 0.45)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(0.80, 0.64, 0.32, 0.45))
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


func _add_nameplates() -> void:
	_nameplate("旅馆", Vector2(187, 62), 44, 9)
	_nameplate("冒险者公会", Vector2(720, 62), 76, 9)
	_nameplate("商店", Vector2(205, 330), 40, 9)
	_nameplate("铁匠铺", Vector2(740, 330), 48, 9)
	_nameplate("↑ 失誓修道院", Vector2(560, 36), 88, 9)
	_nameplate("↓ 白桦林地", Vector2(430, 500), 78, 9)
	_nameplate("赤烬海岸 →", Vector2(838, 286), 78, 9)
	_nameplate("白鹿镇码头", Vector2(860, 420), 78, 9)
	_nameplate("← 110 · 灰鹿古道", Vector2(42, 263), 92, 9)


func _nameplate(text_value: String, center: Vector2, width: float, font_size: int) -> void:
	var panel := Panel.new()
	panel.position = center - Vector2(width * 0.5, 7.5)
	panel.size = Vector2(width, 15.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 30
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.21, 0.17, 0.12, 0.94)
	style.border_color = Color(0.68, 0.54, 0.32, 1.0)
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
	label.add_theme_color_override("font_color", Color(0.98, 0.91, 0.74))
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
