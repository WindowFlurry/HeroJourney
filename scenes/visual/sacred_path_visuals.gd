extends "res://scenes/visual/prologue_layers.gd"

const GROUND := preload("res://scenes/visual/assets/sacred/pilgrim_path.png")
const STREAM := preload("res://scenes/visual/assets/sacred/torrent.png")
const LEAF := preload("res://scenes/visual/assets/sacred/leaf.png")

const STELE_TEXT := "碑上刻着三行旧字：执剑者守土，执弓者望风，执杖者问星。山径只问来者是否愿意独自走完。"

var player: Node2D
var hud: Node
var gate_lights: Array[PointLight2D] = []
var stele_light: PointLight2D
var north_light: PointLight2D
var mist_nodes: Array[Sprite2D] = []
var mist_bases: Array[Vector2] = []
var elapsed := 0.0
var stele_read := false
var was_near_stele := false


func _ready() -> void:
	_terrain(GROUND, "SacredPathGround")
	_water(STREAM, Vector2(0, 160), 0.54)
	_trees(ALPINE, [Vector2(365, 173), Vector2(611, 167), Vector2(365, 412),
		Vector2(612, 390), Vector2(332, 528), Vector2(645, 565)])
	_add_lights()
	_add_atmosphere()


func _process(delta: float) -> void:
	elapsed += delta
	for i in gate_lights.size():
		gate_lights[i].energy = 0.55 * (0.95 + sin(elapsed * 9.0 + i * 1.7) * 0.04)
	if stele_light != null:
		stele_light.energy = 0.34 * (0.94 + sin(elapsed * 5.0) * 0.04)
	for i in mist_nodes.size():
		if i < mist_bases.size():
			mist_nodes[i].position = mist_bases[i] + Vector2(sin(elapsed * 0.07 + i * 1.3) * 12.0, 0)
	_update_stele_interaction()


func _add_lights() -> void:
	gate_lights.append(_point_light(Vector2(428, 410), Color(1.0, 0.68, 0.32), 0.55, 0.9))
	gate_lights.append(_point_light(Vector2(532, 410), Color(1.0, 0.68, 0.32), 0.55, 0.9))
	stele_light = _point_light(Vector2(558, 266), Color(0.72, 0.86, 1.0), 0.34, 0.85)
	north_light = _point_light(Vector2(480, 96), Color(0.7, 0.85, 1.0), 0.45, 1.7)
	_glow(Vector2(428, 410), Vector2(1.1, 0.8), Color(1.0, 0.62, 0.28, 0.28))
	_glow(Vector2(532, 410), Vector2(1.1, 0.8), Color(1.0, 0.62, 0.28, 0.26))
	_glow(Vector2(558, 258), Vector2(1.0, 0.9), Color(0.56, 0.82, 0.96, 0.20))
	_glow(Vector2(480, 96), Vector2(2.6, 1.6), Color(0.58, 0.78, 1.0, 0.16))
	_glow(Vector2(480, 108), Vector2(1.2, 0.8), Color(1.0, 0.84, 0.52, 0.12))


func _add_atmosphere() -> void:
	_add_mist(Vector2(430, 190), Vector2(1.2, 0.42), 0.11)
	_add_mist(Vector2(520, 130), Vector2(1.25, 0.44), 0.13)
	_add_mist(Vector2(470, 350), Vector2(0.9, 0.3), 0.07)
	_add_leaves()
	_add_dust()


func _add_mist(pos: Vector2, size: Vector2, alpha: float) -> void:
	var mist := Sprite2D.new()
	mist.texture = FOG_CLOUD
	mist.centered = true
	mist.position = pos
	mist.scale = size
	mist.modulate = Color(0.82, 0.88, 0.94, alpha)
	mist.z_index = 6
	mist.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(mist)
	mist_nodes.append(mist)
	mist_bases.append(pos)


func _add_leaves() -> void:
	var p := GPUParticles2D.new()
	p.texture = LEAF
	p.amount = 44
	p.lifetime = 10.0
	p.preprocess = 10.0
	p.position = Vector2(480, 270)
	p.local_coords = false
	p.visibility_rect = Rect2(-700, -500, 1800, 1200)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(480, 270, 1)
	m.direction = Vector3(0.6, 0.3, 0)
	m.spread = 20.0
	m.initial_velocity_min = 6.0
	m.initial_velocity_max = 16.0
	m.gravity = Vector3(2, 5, 0)
	m.scale_min = 0.6
	m.scale_max = 1.2
	m.color = Color(1, 1, 1, 0.8)
	p.process_material = m
	add_child(p)


func _add_dust() -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 26
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector2(480, 270)
	p.local_coords = false
	p.visibility_rect = Rect2(-700, -500, 1800, 1200)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(460, 250, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 180.0
	m.initial_velocity_min = 0.3
	m.initial_velocity_max = 1.3
	m.gravity = Vector3.ZERO
	m.scale_min = 0.03
	m.scale_max = 0.07
	m.color = Color(1.0, 0.9, 0.7, 0.55)
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


# ---------------------------------------------------------------- interaction
func _update_stele_interaction() -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("Player") as Node2D
	if hud == null:
		hud = get_tree().get_first_node_in_group("HUD")
	if player == null or hud == null:
		return
	if hud.get("dialog_active") == true:
		return
	var near := player.global_position.distance_to(Vector2(558, 304)) <= 54.0
	if near:
		var prompt := "阅读 101 碑文"
		if stele_read:
			prompt = "重读 101 碑文"
		hud.call("show_interaction", "[%s] %s" % [_interact_key(), prompt])
		if Input.is_action_just_pressed("interact"):
			hud.call("show_dialog", "101 石碑", STELE_TEXT)
			stele_read = true
		was_near_stele = true
	elif was_near_stele:
		hud.call("clear_interaction")
		was_near_stele = false


func _interact_key() -> String:
	var settings := get_node_or_null("/root/Settings")
	if settings != null:
		return str(settings.call("binding_text", "interact"))
	return "E"
