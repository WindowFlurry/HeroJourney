extends "res://scenes/visual/stage_road_visuals.gd"

const GROUND := preload("res://scenes/visual/assets/route_110/crossing.png")
const STAG := preload("res://scenes/visual/assets/route_110/weathered_stag.png")
const TENT := preload("res://scenes/visual/assets/route_110/shelter.png")
const TOWER := preload("res://scenes/visual/assets/route_110/town_tower.png")
const VERGE := preload("res://scenes/visual/assets/route_110/verge.png")
const HEARTH := preload("res://scenes/visual/assets/grayfir/hearth.png")
const GLINT := preload("res://scenes/visual/shaders/shore_glint.gdshader")
const ROOTS := [Vector2(131, 205), Vector2(365, 189), Vector2(644, 120), Vector2(777, 167),
	Vector2(193, 471), Vector2(379, 486), Vector2(610, 519), Vector2(826, 492)]


func _ready() -> void:
	_road(GROUND)
	_add_river()
	for i in ROOTS.size():
		var tree := AtlasTexture.new()
		tree.atlas = VERGE
		tree.region = Rect2((i % 4) * 112, floori(i / 4.0) * 152, 112, 152)
		_canopy(tree, ROOTS[i], Vector2(56, 128))
	_canopy(STAG, Vector2(307, 221), Vector2(25, 88))
	_canopy(TENT, Vector2(603, 216), Vector2(72, 85))
	for y in [253, 387]:
		_canopy(TOWER, Vector2(890, y), Vector2(36, 136))
	_light(Vector2(661, 210), Color(1.0, 0.60, 0.20), 0.66, 1.35, true)
	_light(Vector2(862, 220), Color(1.0, 0.76, 0.40), 0.36, 0.95)
	_light(Vector2(307, 181), Color(0.82, 0.93, 0.96), 0.26, 1.1)
	var fire := _sprite(HEARTH, Vector2(661, 219), Vector2(20, 43), 4)
	fire.hframes = 6
	var anim := create_tween().set_loops()
	anim.tween_property(fire, "frame", 5, 0.55).from(0)
	_add_atmosphere()
	_direction_sign("110", "← 灰杉村", "白鹿镇 →", Vector2(389, 385))


func _add_river() -> void:
	# Keep highlights off the bridge deck between the river collision shapes.
	var mat := ShaderMaterial.new()
	mat.shader = GLINT
	for span in [Vector2(ORIGIN.y, 254), Vector2(332, GROUND.get_height() + ORIGIN.y)]:
		var origin := Vector2(450, span.x)
		var surface := _sprite(GROUND, origin, Vector2.ZERO, -19)
		surface.region_enabled = true
		surface.region_rect = Rect2(origin - ORIGIN, Vector2(56, span.y - span.x))
		surface.material = mat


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
