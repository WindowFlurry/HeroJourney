extends "res://scenes/visual/stage_road_visuals.gd"

const GROUND := preload("res://scenes/visual/assets/route_140/road.png")
const FLAMES := preload("res://scenes/visual/assets/grayfir/hearth.png")
const CHARRED_SIGNPOST := preload("res://scenes/visual/assets/route_140/charred_signpost.png")
const EMBER_CAIRN := preload("res://scenes/visual/assets/route_140/ember_cairn.png")
const SCORCHED_CARGO := preload("res://scenes/visual/assets/route_140/scorched_cargo_debris.png")
const CHARRED_STUMP := preload("res://scenes/visual/assets/route_140/charred_stump.png")
const DEAD_BRAMBLE := preload("res://scenes/visual/assets/route_140/dead_bramble.png")
const RUNE_WAYSTONE := preload("res://scenes/visual/assets/route_140/rune_waystone.png")


func _ready() -> void:
	_road(GROUND)
	_add_roadside_details()
	_direction_sign("140", "← 白鹿镇", "赤烬海岸 →", Vector2(451, 388))
	_light(Vector2(616, 207), Color(1.0, 0.56, 0.20), 0.65, 1.25, true)
	_light(Vector2(76, 250), Color(1.0, 0.72, 0.36), 0.24, 0.80)
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", 9.0)
	for i in 6:
		var flame := AtlasTexture.new()
		flame.atlas = FLAMES
		flame.region = Rect2(i * 40, 0, 40, 48)
		frames.add_frame("default", flame)
	for pos in [Vector2(616, 217), Vector2(904, 201), Vector2(904, 324)]:
		var fire := AnimatedSprite2D.new()
		fire.sprite_frames = frames
		fire.position = pos - Vector2(0, 19)
		fire.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fire.z_index = 4
		add_child(fire)
		fire.play("default")
		fire.frame = int(pos.y) % 6
		if pos.x == 904:
			_light(pos - Vector2(0, 9), Color(1.0, 0.42, 0.11), 0.52, 0.95, true)
	# Source the hot spots from the existing four static obstacles.
	for i in range(1, 5):
		var lava := get_node("../World/Lava%d" % i) as StaticBody2D
		_add_embers(to_local(lava.global_position), 7)
	_add_ash(Vector2(470, 300), 24)
	_add_smoke(Vector2(610, 200), 8, 0.20)
	_add_embers(Vector2(616, 214), 12)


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
