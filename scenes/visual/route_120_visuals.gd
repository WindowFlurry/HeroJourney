extends "res://scenes/visual/stage_road_visuals.gd"

const GROUND := preload("res://scenes/visual/assets/route_120/road.png")
const BIRCHES := preload("res://scenes/visual/assets/route_120/birches.png")
const LEAF := preload("res://scenes/visual/assets/sacred/leaf.png")
const GLINT := preload("res://scenes/visual/shaders/shore_glint.gdshader")
const ROOTS := [
	Vector2(122, 198), Vector2(139, 368), Vector2(306, 139), Vector2(379, 133),
	Vector2(545, 107), Vector2(609, 150), Vector2(571, 254), Vector2(635, 276),
	Vector2(326, 300), Vector2(352, 426), Vector2(314, 458), Vector2(576, 449),
	Vector2(603, 512), Vector2(365, 553), Vector2(812, 362), Vector2(797, 178),
	Vector2(387, 546), Vector2(553, 546),
]


func _ready() -> void:
	_road(GROUND)
	# Restrict the glint pass to the river, including the camera margins.
	var water := _sprite(GROUND, Vector2(177, ORIGIN.y), Vector2.ZERO, -19)
	water.region_enabled = true
	water.region_rect = Rect2(177 - ORIGIN.x, 0, 56, GROUND.get_height())
	var mat := ShaderMaterial.new()
	mat.shader = GLINT
	water.material = mat
	for i in ROOTS.size():
		var tree := AtlasTexture.new()
		tree.atlas = BIRCHES
		tree.region = Rect2((i % 6) * 112, floori(i / 6.0) * 152, 112, 152)
		_canopy(tree, ROOTS[i], Vector2(56, 128))
	_light(Vector2(330, 169), Color(1.0, 0.72, 0.31), 0.43, 0.88, true)
	_glow(Vector2(330, 169), Vector2(1.0, 0.85), Color(1.0, 0.68, 0.30, 0.18))
	_add_atmosphere()
	_direction_sign("120", "↑ 白鹿镇", "↓ 白桦林地", Vector2(531, 326))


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
	var leaves := GPUParticles2D.new()
	leaves.texture = LEAF
	leaves.amount = 42
	leaves.lifetime = 7.0
	leaves.preprocess = 7.0
	leaves.position = Vector2(452, 218)
	leaves.visibility_rect = Rect2(-480, -300, 960, 680)
	leaves.z_index = 7
	leaves.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(330, 245, 1)
	m.direction = Vector3(1, 0.6, 0)
	m.spread = 24.0
	m.initial_velocity_min = 7.0
	m.initial_velocity_max = 14.0
	m.gravity = Vector3(0, 2.0, 0)
	m.scale_min = 0.6
	m.scale_max = 1.0
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade(Color(1.0, 0.92, 0.70, 0.85))
	m.color_ramp = ramp
	leaves.process_material = m
	add_child(leaves)
