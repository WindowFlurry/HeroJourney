extends "res://scenes/visual/stage_road_visuals.gd"

const GROUND := preload("res://scenes/visual/assets/east_gate/yard.png")
const LATCH := preload("res://scenes/visual/assets/east_gate/latch.png")
const HEARTH := preload("res://scenes/visual/assets/grayfir/hearth.png")

var gate_sprite: Sprite2D
var red_glow: Sprite2D


func _ready() -> void:
	_sprite(GROUND, Vector2(-320, -230), Vector2.ZERO, -20).name = "EastGateGround"
	var barrier := get_node("../GateBody") as StaticBody2D
	gate_sprite = _sprite(LATCH, barrier.position, LATCH.get_size() * 0.5, 2)
	gate_sprite.name = "EastGateGate"
	gate_sprite.visible = not Global.east_gate_cleared
	for y in [102, 284]:
		_hearth(Vector2(704, y))
		_light(Vector2(704, y - 10), Color(1.0, 0.59, 0.20), 0.58, 1.1, true)
		_add_embers(Vector2(704, y - 14), 8, 7.0)
		_add_smoke(Vector2(704, y - 22), 5, 0.15)
	_light(Vector2(55, 171), Color(1.0, 0.78, 0.36), 0.32, 1.2)
	_add_atmosphere()
	_add_nameplates()
	_add_player_shadow()


func _process(delta: float) -> void:
	super(delta)
	# Only follow the quest flag. The scene itself controls the barrier and travel.
	var closed := not Global.east_gate_cleared
	if gate_sprite.visible != closed:
		gate_sprite.visible = closed
		if Global.east_gate_cleared:
			var flash := create_tween()
			flash.tween_property(red_glow, "modulate:a", 0.58, 0.15)
			flash.tween_property(red_glow, "modulate:a", 0.08, 0.45)
	if not Global.east_gate_cleared:
		red_glow.modulate.a = 0.22 + sin(_clock * 1.6) * 0.035


func _add_atmosphere() -> void:
	red_glow = Sprite2D.new()
	red_glow.name = "DragonGlow"
	red_glow.texture = GLOW_TEX
	red_glow.centered = true
	red_glow.position = Vector2(762, 184)
	red_glow.scale = Vector2(5.2, 3.8)
	red_glow.modulate = Color(1.0, 0.24, 0.10, 0.08)
	red_glow.z_index = 1
	red_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	red_glow.material = additive
	add_child(red_glow)

	for spec in [
		[Vector2(790, 154), Vector2(2.6, 1.2), 0.12],
		[Vector2(820, 210), Vector2(3.4, 1.6), 0.10],
	]:
		var haze := Sprite2D.new()
		haze.texture = FOG_TEX
		haze.position = spec[0]
		haze.scale = spec[1]
		haze.modulate = Color(1.0, 0.52, 0.32, spec[2])
		haze.z_index = 6
		haze.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(haze)

	_add_embers(Vector2(798, 184), 14, 22.0)


func _add_embers(pos: Vector2, amount: int, extents: float) -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = amount
	p.lifetime = 2.8
	p.preprocess = 2.8
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-900, -500, 1800, 1000)
	p.z_index = 8
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(extents, 8, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 28.0
	m.initial_velocity_min = 4.0
	m.initial_velocity_max = 11.0
	m.gravity = Vector3(0, 2.5, 0)
	m.scale_min = 0.06
	m.scale_max = 0.15
	m.color = Color(1.0, 0.48, 0.16, 0.85)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(1.0, 0.48, 0.16, 0.85))
	m.color_ramp = ramp
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


func _add_smoke(pos: Vector2, amount: int, alpha: float) -> void:
	var p := GPUParticles2D.new()
	p.texture = FOG_TEX
	p.amount = amount
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-900, -500, 1800, 1000)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(5, 2, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 18.0
	m.initial_velocity_min = 2.0
	m.initial_velocity_max = 6.0
	m.gravity = Vector3.ZERO
	m.scale_min = 0.12
	m.scale_max = 0.32
	m.color = Color(0.62, 0.58, 0.52, alpha)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(0.62, 0.58, 0.52, alpha))
	m.color_ramp = ramp
	p.process_material = m
	add_child(p)


func _add_nameplates() -> void:
	_nameplate("← 灰杉村", Vector2(55, 148), 68, 9)
	_nameplate("白鹿镇 →", Vector2(684, 244), 70, 9)


func _nameplate(text_value: String, center: Vector2, width: float, font_size: int) -> void:
	var panel := Panel.new()
	panel.position = center - Vector2(width * 0.5, 8.0)
	panel.size = Vector2(width, 16.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 6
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


func _hearth(foot: Vector2) -> void:
	var fire := Sprite2D.new()
	fire.texture = HEARTH
	fire.hframes = 6
	fire.position = foot - Vector2(0, 19)
	fire.z_index = 4
	fire.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(fire)
	var anim := create_tween().set_loops()
	anim.tween_property(fire, "frame", 5, 0.55).from(0)
