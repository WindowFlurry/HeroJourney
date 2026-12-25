extends "res://scenes/visual/stage_road_visuals.gd"

# The town and its approach roads share the same terrain origin and actor layers.
const GROUND := preload("res://scenes/visual/assets/white_deer/crossroads.png")
const STATUE := preload("res://scenes/visual/assets/white_deer/spring_stag.png")
const JETS := preload("res://scenes/visual/assets/white_deer/spring_jets.png")
const WATER := preload("res://scenes/visual/assets/white_deer/water_glints.png")
const GLINT := preload("res://scenes/visual/shaders/shore_glint.gdshader")
const INN := preload("res://scenes/visual/assets/white_deer/inn_front.png")
const GUILD := preload("res://scenes/visual/assets/white_deer/guild_front.png")
const MARKET := preload("res://scenes/visual/assets/white_deer/shop_front.png")
const FORGE := preload("res://scenes/visual/assets/white_deer/forge_front.png")
const FIRE := preload("res://scenes/visual/assets/grayfir/hearth.png")
const TREES := preload("res://scenes/visual/assets/white_deer/orchard.png")
const TOWERS := preload("res://scenes/visual/assets/white_deer/watchtowers.png")
const SKIFF := preload("res://scenes/visual/assets/white_deer/skiff.png")
const TREE_ROOTS := [
	Vector2(40, 155), Vector2(309, 133), Vector2(392, 102), Vector2(577, 115), Vector2(900, 170),
	Vector2(49, 497), Vector2(362, 498), Vector2(555, 510), Vector2(623, 513), Vector2(88, 412),
]

var _skiff: Sprite2D


func _ready() -> void:
	# Keep tall landmarks clear of the quest banner when approaching from the south.
	_player.get_node("Camera2D").position.y = -46
	_sprite(GROUND, ORIGIN, Vector2.ZERO, -20).name = "TownGround"
	_add_player_shadow()
	_add_buildings()
	_add_dock_water()
	_add_lights()
	_add_atmosphere()
	_add_nameplates()
	call_deferred("_hide_runtime_dock")


func _hide_runtime_dock() -> void:
	# The parent creates the interaction after our _ready. Only replace its drawing.
	var dock := get_node_or_null("../World/TownDock") as Node2D
	if dock != null:
		dock.hide()


func _process(delta: float) -> void:
	super(delta)
	_skiff.position.y = 439.0 + roundf(sin(_clock * 1.85))


func _cell(sheet: Texture2D, size: Vector2, index: int, columns: int) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = sheet
	tex.region = Rect2(Vector2(index % columns, floori(float(index) / columns)) * size, size)
	return tex


func _add_buildings() -> void:
	for i in TREE_ROOTS.size():
		_canopy(_cell(TREES, Vector2(112, 152), i, 5), TREE_ROOTS[i], Vector2(56, 128))
	var side := _cell(TOWERS, Vector2(72, 136), 0, 3)
	for x in [58, 919]:
		for y in [254, 382]:
			_canopy(side, Vector2(x, y), Vector2(36, 120))
	for x in [422, 518]:
		_canopy(_cell(TOWERS, Vector2(72, 136), 1, 3), Vector2(x, 66), Vector2(36, 120))
		_canopy(_cell(TOWERS, Vector2(72, 136), 2, 3), Vector2(x, 530), Vector2(36, 120))
	# Bottom edges match the four existing World collision rectangles.
	for spec in [[INN, 187, 151], [GUILD, 720, 154], [MARKET, 205, 408], [FORGE, 740, 408]]:
		_canopy(spec[0], Vector2(spec[1], spec[2]), Vector2(130, 156))
	_loop("ForgeFlame", FIRE, 6, 10.0, Vector2(720, 361), 5)


func _loop(title: String, sheet: Texture2D, count: int, fps: float, origin: Vector2, z: int) -> void:
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", fps)
	var size := Vector2(sheet.get_width() / float(count), sheet.get_height())
	for i in count:
		frames.add_frame("default", _cell(sheet, size, i, count))
	var anim := AnimatedSprite2D.new()
	anim.name = title
	anim.sprite_frames = frames
	anim.centered = false
	anim.position = origin
	anim.z_index = z
	anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(anim)
	anim.play("default")


func _add_dock_water() -> void:
	var water := _sprite(WATER, Vector2(399, 262), Vector2.ZERO, -19)
	water.name = "DockWater"
	var mat := ShaderMaterial.new()
	mat.shader = GLINT
	water.material = mat
	_skiff = _sprite(SKIFF, Vector2(810, 439), Vector2.ZERO, 1)
	_skiff.name = "MooredSkiff"
	_loop("FountainJets", JETS, 8, 9.0, Vector2(406, 268), 2)
	var statue := _sprite(STATUE, Vector2(470, 300), Vector2(31, 102), 4)
	statue.name = "WhiteDeerStatue"
	_foreground.append(statue)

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
	# Six local lights plus two Mood lights. The pier lamps share a pool of light.
	_light(Vector2(740, 393), Color(1.0, 0.48, 0.16), 0.80, 1.55, true)
	_light(Vector2(470, 295), Color(0.50, 0.87, 0.92), 0.22, 1.5)
	_light(Vector2(187, 125), Color(1.0, 0.76, 0.40), 0.32, 1.15)
	_light(Vector2(720, 130), Color(1.0, 0.78, 0.44), 0.34, 1.12)
	_light(Vector2(205, 380), Color(1.0, 0.72, 0.36), 0.28, 0.90)
	_light(Vector2(860, 382), Color(1.0, 0.78, 0.44), 0.32, 1.05)
	_glow(Vector2(740, 394), Vector2(1.9, 1.5), Color(1.0, 0.42, 0.12, 0.27))


func _add_atmosphere() -> void:
	_add_smoke(Vector2(800, 277), 9, 0.24)
	for x in [420, 520]:
		for y in [288, 306]:
			_add_spray(Vector2(x, y), 6)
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


func _add_nameplates() -> void:
	_nameplate("旅馆", Vector2(187, 84), 40, 9)
	_nameplate("冒险者公会", Vector2(720, 90), 72, 9)
	_nameplate("商店", Vector2(205, 360), 40, 9)
	_nameplate("铁匠铺", Vector2(740, 357), 48, 9)
	_nameplate("↑ 失誓修道院", Vector2(470, 5), 88, 9)
	_nameplate("↓ 白桦林地", Vector2(380, 496), 78, 9)
	_nameplate("赤烬海岸 →", Vector2(888, 263), 78, 9)
	_nameplate("白鹿镇码头", Vector2(936, 421), 72, 9)
	_nameplate("← 110 · 灰鹿古道", Vector2(58, 263), 92, 9)


func _nameplate(text_value: String, center: Vector2, width: float, font_size: int) -> void:
	var panel := Panel.new()
	panel.position = center - Vector2(width * 0.5, 8.0)
	panel.size = Vector2(width, 16.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 8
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
