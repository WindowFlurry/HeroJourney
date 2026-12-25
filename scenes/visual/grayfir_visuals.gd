extends "res://scenes/visual/prologue_layers.gd"

const GROUND := preload("res://scenes/visual/assets/grayfir/harvest.png")
const HOUSE_PLAYER := preload("res://scenes/visual/assets/grayfir/cottage.png")
const HOUSE_GARETH := preload("res://scenes/visual/assets/grayfir/manor.png")
const HOUSE_FORGE := preload("res://scenes/visual/assets/grayfir/smithy.png")
const HOUSE_SHOP := preload("res://scenes/visual/assets/grayfir/market.png")
const SPRUCE := preload("res://scenes/visual/assets/grayfir/spruce.png")
const GOLDLEAF := preload("res://scenes/visual/assets/grayfir/goldleaf.png")
const TRAINING_DUMMY := preload("res://scenes/visual/assets/grayfir/target.png")
const CHEST := preload("res://scenes/visual/assets/grayfir/supplies.png")
const HEARTH := preload("res://scenes/visual/assets/grayfir/hearth.png")

var elapsed := 0.0
var fire_light: PointLight2D
var forge_light: PointLight2D
var training_marker: Panel
var mist_nodes: Array[Sprite2D] = []
var mist_bases: Array[Vector2] = []


func _ready() -> void:
	_walker.get_node("Camera2D").position.y = -35
	_hide_npc_labels()
	_terrain(GROUND, "GrayfirGround")
	_trees(SPRUCE, [Vector2(20, 205), Vector2(57, 245), Vector2(215, 174), Vector2(470, 137),
		Vector2(542, 129), Vector2(609, 144), Vector2(868, 215), Vector2(937, 179), Vector2(250, 451),
		Vector2(311, 448), Vector2(915, 425), Vector2(880, 457), Vector2(63, 501), Vector2(223, 521),
		Vector2(614, 504), Vector2(535, 469)])
	_trees(ROWAN, [Vector2(211, 407), Vector2(698, 485), Vector2(765, 417), Vector2(519, 177)])
	_trees(GOLDLEAF, [Vector2(32, 321), Vector2(301, 469), Vector2(815, 411), Vector2(767, 119)])
	_house(HOUSE_PLAYER, Vector2(167, 292))
	_house(HOUSE_GARETH, Vector2(385, 241))
	var forge := _house(HOUSE_FORGE, Vector2(435, 460))
	_house(HOUSE_SHOP, Vector2(739, 256))
	_loop_sheet(HEARTH, Vector2(565, 246), 6, 9.0, 5).name = "GrayfirCampfire"
	var flame := _loop_sheet(HEARTH, Vector2(415, 413), 6, 11.0, 0)
	flame.reparent(forge)
	_replace_dummy()
	_replace_chest()
	_add_nameplates()
	_add_lights()
	_add_atmosphere()
	_add_actor_shadows()


func _process(delta: float) -> void:
	elapsed += delta
	if training_marker != null:
		training_marker.modulate.a = 0.86 + 0.14 * sin(elapsed * 3.6)
	if fire_light != null:
		fire_light.energy = 0.95 * (0.93 + sin(elapsed * 11.0) * 0.05 + sin(elapsed * 17.0) * 0.03)
	if forge_light != null:
		forge_light.energy = 0.82 * (0.94 + sin(elapsed * 9.0 + 2.0) * 0.05)
	for i in mist_nodes.size():
		if i < mist_bases.size():
			mist_nodes[i].position = mist_bases[i] + Vector2(sin(elapsed * 0.08 + i * 1.7) * 14.0, 0)


# ---------------------------------------------------------------- legacy
func _hide_npc_labels() -> void:
	for child in world.get_children():
		# 加雷斯保留 quest_npc 自带的头顶名称标识，其余旧标签隐藏。
		if child.name == "GarethQuestNPC":
			continue
		if child is Node2D:
			for sub in child.get_children():
				if sub is Label:
					sub.visible = false


func _house(tex: Texture2D, foot: Vector2) -> Sprite2D:
	var house := _sprite(tex, foot, Vector2(108, 128), 10, world)
	house.add_to_group("YsortedBuildings")
	_canopies.append(house)
	return house


func _replace_dummy() -> void:
	var dummy := world.get_node("TrainingDummy") as Node2D
	for child in dummy.get_children():
		if child is Polygon2D:
			child.visible = false
	_sprite(TRAINING_DUMMY, Vector2.ZERO, Vector2(20, 44), 0, dummy)


func _replace_chest() -> void:
	var chest := world.get_node("SupplyChest") as Node2D
	chest.visible = false
	_sprite(CHEST, chest.position, Vector2(22, 18), 10, world)
	_glow(Vector2(760, 296), Vector2(1.15, 0.85), Color(1.0, 0.78, 0.32, 0.14))


# ---------------------------------------------------------------- nameplates
func _add_nameplates() -> void:
	_nameplate("101 · 神谕山径", Vector2(300, 30), 92, 9)
	_nameplate("110 · 灰鹿古道", Vector2(912, 286), 92, 9)
	_nameplate("新手补给", Vector2(760, 272), 48, 8)
	_add_training_marker()


func _add_training_marker() -> void:
	# 训练木桩头顶的醒目引导牌：亮金粗边 + 呼吸亮度，和其他路牌区分开。
	var centered := Panel.new()
	centered.name = "TrainingDummyMarker"
	centered.position = Vector2(646 - 40, 251)
	centered.size = Vector2(80, 15)
	centered.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centered.z_index = 31
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.30, 0.18, 0.05, 0.97)
	style.border_color = Color(1.0, 0.82, 0.32, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(2)
	centered.add_theme_stylebox_override("panel", style)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	var label := Label.new()
	label.text = "训练木桩"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.66))
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.01))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centered.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arrow := Label.new()
	arrow.text = "▼"
	arrow.position = Vector2(30, 13)
	arrow.size = Vector2(20, 10)
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arrow.add_theme_font_override("font", font)
	arrow.add_theme_font_size_override("font_size", 8)
	arrow.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	arrow.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.01))
	arrow.add_theme_constant_override("outline_size", 2)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centered.add_child(arrow)
	add_child(centered)
	training_marker = centered


func _nameplate(text_value: String, center: Vector2, width: float, font_size: int) -> void:
	var panel := Panel.new()
	panel.position = center - Vector2(width * 0.5, 7.5)
	panel.size = Vector2(width, 15.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 30
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.23, 0.16, 0.10, 0.94)
	style.border_color = Color(0.68, 0.50, 0.30, 1.0)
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


# ---------------------------------------------------------------- lighting
func _add_lights() -> void:
	fire_light = _point_light(Vector2(585, 282), Color(1.0, 0.50, 0.16), 0.95, 2.25)
	forge_light = _point_light(Vector2(435, 447), Color(1.0, 0.46, 0.12), 0.82, 1.75)
	for pos in [Vector2(167, 264), Vector2(385, 214), Vector2(739, 227), Vector2(300, 62)]:
		_point_light(pos, Color(1.0, 0.80, 0.42), 0.38, 1.3)
	_glow(Vector2(585, 281), Vector2(2.5, 1.85), Color(1.0, 0.48, 0.10, 0.34))


# ---------------------------------------------------------------- atmosphere
func _add_atmosphere() -> void:
	_add_smoke(Vector2(225, 170))
	_add_smoke(Vector2(453, 119))
	_add_smoke(Vector2(810, 134))
	_add_smoke(Vector2(493, 338))
	_add_embers(Vector2(585, 288))
	_add_smoke(Vector2(585, 266))
	_add_pollen()
	for i in 3:
		var mist := Sprite2D.new()
		mist.texture = FOG_CLOUD
		mist.centered = true
		mist.position = [Vector2(-80, 120), Vector2(1040, 430), Vector2(480, 620)][i]
		mist.scale = Vector2(1.05, 0.38)
		mist.modulate = Color(0.92, 0.92, 0.86, 0.075)
		mist.z_index = 6
		mist.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(mist)
		mist_nodes.append(mist)
		mist_bases.append(mist.position)


func _add_smoke(pos: Vector2) -> void:
	var p := GPUParticles2D.new()
	p.texture = FOG_TEX
	p.amount = 10
	p.lifetime = 6.5
	p.preprocess = 6.5
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-900, -500, 1800, 1200)
	p.z_index = 6
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(4, 1, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 18.0
	m.initial_velocity_min = 3.0
	m.initial_velocity_max = 8.0
	m.gravity = Vector3.ZERO
	m.scale_min = 0.16
	m.scale_max = 0.40
	m.color = Color(0.60, 0.60, 0.56, 0.34)
	var smoke_ramp := GradientTexture1D.new()
	smoke_ramp.gradient = _fade_gradient(Color(0.60, 0.60, 0.56, 0.34))
	m.color_ramp = smoke_ramp
	p.process_material = m
	add_child(p)


func _add_embers(pos: Vector2) -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 12
	p.lifetime = 2.2
	p.preprocess = 2.2
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-900, -500, 1800, 1200)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(12, 4, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 30.0
	m.initial_velocity_min = 5.0
	m.initial_velocity_max = 12.0
	m.gravity = Vector3(0, 3, 0)
	m.scale_min = 0.08
	m.scale_max = 0.18
	m.color = Color(1.0, 0.58, 0.18, 0.85)
	var ember_ramp := GradientTexture1D.new()
	ember_ramp.gradient = _fade_gradient(Color(1.0, 0.58, 0.18, 0.85))
	m.color_ramp = ember_ramp
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


func _add_pollen() -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 36
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.position = Vector2(480, 270)
	p.local_coords = false
	p.visibility_rect = Rect2(-900, -500, 1800, 1200)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(480, 270, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 180.0
	m.initial_velocity_min = 0.4
	m.initial_velocity_max = 1.6
	m.gravity = Vector3.ZERO
	m.scale_min = 0.03
	m.scale_max = 0.07
	m.color = Color(1.0, 0.90, 0.60, 0.55)
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


func _fade_gradient(color: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	g.colors = PackedColorArray([
		Color(color.r, color.g, color.b, 0.0),
		color,
		Color(color.r, color.g, color.b, 0.0),
	])
	return g


func _add_actor_shadows() -> void:
	var player := get_tree().get_first_node_in_group("Player")
	if player != null:
		_actor_shadow(player as Node2D, Vector2(0, 5), Vector2(0.34, 0.11))
	var gareth := world.get_node_or_null("GarethQuestNPC") as Node2D
	if gareth != null:
		_actor_shadow(gareth, Vector2(0, 4), Vector2(0.30, 0.10))


func _actor_shadow(parent: Node2D, offset: Vector2, size: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = GLOW_TEX
	s.centered = true
	s.position = offset
	s.scale = size
	s.modulate = Color(0, 0, 0, 0.34)
	s.z_index = -1
	s.show_behind_parent = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(s)
