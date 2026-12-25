extends "res://scenes/visual/stage_road_visuals.gd"

const GROUND := preload("res://scenes/visual/assets/route_130/road.png")
const BELL := preload("res://scenes/visual/assets/route_130/broken_bell.png")
const PILGRIM_WAYSTATION := preload("res://scenes/visual/assets/route_130/pilgrim_waystation.png")
const PILGRIM_RELICS := preload("res://scenes/visual/assets/route_130/pilgrim_relics.png")


func _ready() -> void:
	_road(GROUND)
	_canopy(BELL, Vector2(330, 251), Vector2(70, 145))
	_canopy(PILGRIM_WAYSTATION, Vector2(373, 382), Vector2(44, 100))
	_place_detail(PILGRIM_RELICS, Vector2(560, 360), 3)
	_direction_sign("130", "↑ 失誓修道院", "↓ 白鹿镇", Vector2(400, 315))
	_light(Vector2(330, 243), Color(1.0, 0.66, 0.30), 0.51, 1.2, true)
	_light(Vector2(470, 94), Color(0.54, 0.79, 1.0), 0.36, 1.38)
	_light(Vector2(373, 331), Color(1.0, 0.70, 0.34), 0.40, 0.85, true)
	_glow(Vector2(330, 245), Vector2(1.3, 0.95), Color(1.0, 0.58, 0.24, 0.20))
	_glow(Vector2(373, 331), Vector2(0.55, 0.55), Color(1.0, 0.72, 0.36, 0.22))
	_glow(Vector2(548, 342), Vector2(0.5, 0.5), Color(1.0, 0.74, 0.40, 0.30))
	_add_fog(Vector2(495, 298), 10, 0.13)
	_add_fog(Vector2(343, 203), 6, 0.12)
	_add_dust(Vector2(470, 100), 18)
	_add_candle_embers(Vector2(548, 342))
	_add_candle_embers(Vector2(330, 243))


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
	m.emission_box_extents = Vector3(28, 9, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 30.0
	m.initial_velocity_min = 2.0
	m.initial_velocity_max = 5.5
	m.gravity = Vector3(0, 0.2, 0)
	m.scale_min = 0.02
	m.scale_max = 0.05
	m.color = Color(0.46, 0.86, 1.0, 0.65)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(0.46, 0.86, 1.0, 0.65))
	m.color_ramp = ramp
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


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
