extends "res://scenes/prologue/prologue_scene_base.gd"

const MAP_SCALE := 0.7
const SPAWN := Vector2(520, 1410)
const ISLAND_CENTER := Vector2(520, 1200)
const ISLAND_RX := 490.0
const ISLAND_RY := 280.0
const FINAL_BOSS_NAME := "赤冠之龙 · 瓦洛斯"
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy/enemy.tscn")
const BOSS_ADD_INTERVAL := 5.0
const BOSS_ADD_CAP := 4
const BOSS_ADD_RECT := Rect2(290, 1060, 470, 330)
const BOSS_ADD_POINTS: Array[Vector2] = [
	Vector2(380, 1120), Vector2(660, 1120), Vector2(320, 1240), Vector2(720, 1240),
	Vector2(430, 1340), Vector2(620, 1300), Vector2(520, 1080),
]

# Keep the entire island below units, including Valos's extended wings and projectiles.
const GROUND_Z := -4
const DETAIL_Z := -3
const SHADOW_Z := -2
const PROP_Z := -1

const GROUND: Texture2D = preload("res://scenes/visual/assets/final_island/blackshore.png")
const IGNITION := preload("res://scenes/visual/assets/final_island/ignition.png")
const GLINT := preload("res://scenes/visual/shaders/shore_glint.gdshader")
const PILLAR: Texture2D = preload("res://scenes/visual/assets/final_island/bound_pillar.png")
const SHARD: Texture2D = preload("res://scenes/visual/assets/final_island/low_shard.png")
const DRAGON_SKULL: Texture2D = preload("res://scenes/visual/assets/final_island/dragon_skull_refined.png")
const RIBCAGE: Texture2D = preload("res://scenes/visual/assets/final_island/ribcage_refined.png")
const LAVA_VENT: Texture2D = preload("res://scenes/visual/assets/final_island/lava_vent_refined.png")
const BRAZIER: Texture2D = preload("res://scenes/visual/assets/final_island/fire_bowl.png")
const DRAGONBONE: Texture2D = preload("res://graphics/coast/dragonbone.png")
const BONE_PILE: Texture2D = preload("res://graphics/coast/bone_pile.png")
const DEAD_TREE: Texture2D = preload("res://scenes/visual/assets/abbey/tree.png")
const RUBBLE: Texture2D = preload("res://graphics/monastery/rubble.png")
const GLOW: Texture2D = preload("res://graphics/fx/glow_white.png")
const LIGHT_RADIAL: Texture2D = preload("res://graphics/camp/light_radial.png")
const FOG_PARTICLE: Texture2D = preload("res://graphics/fx/fog_particle_light.png")

var lava_light: PointLight2D
var center_glow: Sprite2D
var embers_particle: GPUParticles2D
var phase2_visual := false
var fissures: Sprite2D
var shoreline: PackedVector2Array
var ignition_tween: Tween
var duel_camera: Camera2D
var normal_zoom: Vector2
var normal_offset: Vector2
var _boss_add_timer := 2.4
var _boss_adds: Array[Node] = []


func _s(pos: Vector2) -> Vector2:
	return ISLAND_CENTER + (pos - ISLAND_CENTER) * MAP_SCALE


func on_scene_ready() -> void:
	duel_camera = player.get_node("Camera2D")
	normal_zoom = duel_camera.zoom
	normal_offset = duel_camera.position
	QuestSystem.notify_area_entered("ember_crown_island")
	_build_island()
	resolve_spawn(SPAWN)
	player.set_spawn_position(SPAWN)
	show_map_title("烬冠岛")
	QuestSystem.state_changed.connect(_refresh_guidance)
	_refresh_guidance()
	if not Global.valos_defeated:
		hud.call("show_dialog", "旁白", "龙骨上的余温还没散，银誓的锁链已开始崩裂。瓦洛斯升空后，先躲开龙焰和俯冲。等他落地，便是反击的时机。")
	SaveGame.save_game("烬冠岛")


func _refresh_guidance() -> void:
	if Global.valos_defeated:
		set_objective(QuestSystem.FREE_EXPLORE if QuestSystem.story_finished() else "瓦洛斯已被击败")
		set_tutorial("")
	else:
		set_objective("击败%s" % FINAL_BOSS_NAME)
		set_tutorial("最终决战 · 避开俯冲，趁落地反击")


func on_scene_process(delta: float) -> void:
	_update_phase_visuals(delta)
	_update_boss_adds(delta)


func _update_boss_adds(delta: float) -> void:
	var boss := get_node_or_null("Layers/Boss") as Node2D
	if boss == null or Global.valos_defeated or not bool(boss.get("active")) or bool(boss.get("dead")):
		_clear_boss_adds()
		_boss_add_timer = 2.4
		return
	_boss_adds = _live_boss_adds()
	_boss_add_timer -= delta
	if _boss_add_timer > 0.0 or _boss_adds.size() >= BOSS_ADD_CAP:
		return
	_boss_add_timer = BOSS_ADD_INTERVAL
	var spot := _find_boss_add_spot(boss.global_position)
	if spot != Vector2.INF:
		_spawn_boss_add(spot)


func _live_boss_adds() -> Array[Node]:
	var alive: Array[Node] = []
	for node in _boss_adds:
		if is_instance_valid(node) and not bool(node.get("dead")):
			alive.append(node)
	return alive


func _find_boss_add_spot(boss_pos: Vector2) -> Vector2:
	var start := randi() % BOSS_ADD_POINTS.size()
	for offset in BOSS_ADD_POINTS.size():
		var pos := BOSS_ADD_POINTS[(start + offset) % BOSS_ADD_POINTS.size()]
		if not BOSS_ADD_RECT.has_point(pos) or not contains_landing(pos):
			continue
		if player != null and pos.distance_to(player.global_position) < 62.0:
			continue
		if pos.distance_to(boss_pos) < 72.0:
			continue
		var occupied := false
		for node in _boss_adds:
			if is_instance_valid(node) and pos.distance_to((node as Node2D).global_position) < 42.0:
				occupied = true
				break
		if occupied:
			continue
		var shape := CircleShape2D.new()
		shape.radius = 10.0
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = shape
		query.transform = Transform2D(0, pos)
		query.collision_mask = 1
		query.collide_with_areas = false
		if get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			return pos
	return Vector2.INF


func _spawn_boss_add(pos: Vector2) -> void:
	var enemy := ENEMY_SCENE.instantiate() as Node2D
	if enemy == null or objects == null:
		return
	enemy.set("enemy_type", randi() % 2)
	enemy.set("region_tier", 2)
	enemy.set("health_multiplier", 1.8)
	enemy.position = pos
	objects.add_child(enemy)
	enemy.global_position = pos
	enemy.set("aggro_timer", 999.0)
	enemy.add_to_group("BossAdds")
	enemy.add_to_group("FinalIslandBossAdds")
	_boss_adds.append(enemy)


func _clear_boss_adds() -> void:
	for node in _boss_adds:
		if is_instance_valid(node):
			node.queue_free()
	_boss_adds.clear()


func _update_phase_visuals(delta: float) -> void:
	var boss := get_node_or_null("Layers/Boss")
	if boss == null:
		return
	var hot := int(boss.get("quest_phase")) >= 2
	if hot:
		# At 1080p this is a 3x pixel grid. Keep the player in view while making
		# space above the landing marker for the wings and the counter window.
		var bias := 8.0 if boss.airborne else clampf(player.position.y - boss.position.y + 16.0, 0.0, 68.0)
		duel_camera.position.y = move_toward(duel_camera.position.y, normal_offset.y - bias, 175 * delta)
	if hot == phase2_visual:
		return
	if hot:
		phase2_visual = true
		duel_camera.zoom = normal_zoom * 0.75
		ignition_tween = create_tween()
		ignition_tween.tween_property(fissures, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE)
		if lava_light != null:
			lava_light.energy = minf(lava_light.energy * 1.35, 1.6)
			lava_light.color = Color(1.0, 0.46, 0.16)
		if center_glow != null:
			center_glow.modulate = Color(1.0, 0.28, 0.08, 0.23)
			center_glow.scale = Vector2(6.8, 4.3)
		if embers_particle != null:
			embers_particle.amount = 65
	else:
		phase2_visual = false
		duel_camera.zoom = normal_zoom
		duel_camera.position = normal_offset
		ignition_tween.kill()
		fissures.modulate.a = 0.0
		lava_light.energy = 0.52
		lava_light.color = Color(1.0, 0.42, 0.14)
		center_glow.modulate = Color(1.0, 0.22, 0.05, 0.12)
		center_glow.scale = Vector2(5.0, 3.0)
		embers_particle.amount = 45


func on_after_revive() -> void:
	player.global_position = SPAWN
	_clear_boss_adds()
	_update_phase_visuals(0.0)


func _build_island() -> void:
	var layers := get_node_or_null("Layers")
	if layers == null:
		layers = self
	var modulate_node := CanvasModulate.new()
	modulate_node.color = Color(0.88, 0.80, 0.85)
	add_child(modulate_node)
	var ground := Sprite2D.new()
	ground.texture = GROUND
	ground.position = ISLAND_CENTER
	ground.z_index = GROUND_Z
	var sea := ShaderMaterial.new()
	sea.shader = GLINT
	ground.material = sea
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layers.add_child(ground)
	# Only the fissures and rosette change. Keep them under targeting decals and units.
	fissures = Sprite2D.new()
	fissures.name = "Fissures"
	fissures.position = ISLAND_CENTER
	fissures.texture = IGNITION
	fissures.modulate.a = 0.0
	fissures.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fissures.z_index = DETAIL_Z
	layers.add_child(fissures)
	_build_outline_walls(layers)
	_build_cover(layers)
	_build_props(layers)
	_build_lighting_and_atmosphere(layers)


func _island_points(count: int = 72) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in count:
		var a := TAU * float(i) / float(count)
		var rx := ISLAND_RX + sin(a * 5.0) * 26.6
		var ry := ISLAND_RY + cos(a * 3.0) * 19.6
		points.append(ISLAND_CENTER + Vector2(cos(a) * rx, sin(a) * ry))
	return points


func _build_outline_walls(parent: Node) -> void:
	var points := _island_points()
	shoreline = points
	for i in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(a.distance_to(b) + 12.0, 16.0)
		shape.shape = rect
		body.add_child(shape)
		body.position = (a + b) * 0.5
		body.rotation = (b - a).angle()
		parent.add_child(body)


func contains_landing(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point, shoreline)


func _build_cover(parent: Node) -> void:
	# 掩体坐标与战斗碰撞尺寸保持原值；重绘贴图按相近的可见尺寸显示。
	for data in [
		[_s(Vector2(255, 1360)), PILLAR, Vector2(64.8, 72.9)],
		[_s(Vector2(785, 1340)), PILLAR, Vector2(62.64, 70.47)],
		[_s(Vector2(330, 1040)), PILLAR, Vector2(58.32, 65.61)],
		[_s(Vector2(720, 1010)), PILLAR, Vector2(60.48, 68.04)],
		[_s(Vector2(185, 1190)), SHARD, Vector2(50.4, 31.75)],
		[_s(Vector2(855, 1210)), SHARD, Vector2(54.0, 34.02)],
		[_s(Vector2(405, 1470)), SHARD, Vector2(43.2, 27.22)],
		[_s(Vector2(640, 1450)), SHARD, Vector2(45.0, 28.35)],
	]:
		_add_cover(parent, data[0], data[1], data[2])


func _add_cover(parent: Node, pos: Vector2, texture: Texture2D, collision_size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = collision_size
	shape.shape = rect
	body.add_child(shape)
	body.position = pos
	parent.add_child(body)
	var away: Vector2 = pos - ISLAND_CENTER
	if away.length() < 1.0:
		away = Vector2(0, 1)
	away = away.normalized()
	_soft_shadow(parent, pos + away * 14.0 + Vector2(2, 5), collision_size * 0.024, 0.46)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = pos
	sprite.z_index = PROP_Z
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(sprite)


func _soft_shadow(parent: Node, pos: Vector2, size: Vector2, alpha: float = 0.42) -> void:
	var s := Sprite2D.new()
	s.texture = GLOW
	s.position = pos
	s.scale = size
	s.modulate = Color(0.02, 0.02, 0.03, alpha)
	s.z_index = SHADOW_Z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(s)


func _build_props(parent: Node) -> void:
	_prop(parent, DRAGON_SKULL, _s(Vector2(690, 1280)), false, Color(0.79, 0.79, 0.92))
	_soft_shadow(parent, _s(Vector2(700, 1296)), Vector2(2.6, 0.85), 0.42)
	_prop(parent, RIBCAGE, _s(Vector2(300, 1260)), true, Color(0.79, 0.79, 0.92))
	_soft_shadow(parent, _s(Vector2(296, 1274)), Vector2(2.6, 0.78), 0.40)
	_prop(parent, DEAD_TREE, _s(Vector2(155, 1050)), false, Color(0.64, 0.56, 0.60))
	_prop(parent, DEAD_TREE, _s(Vector2(910, 1080)), true, Color(0.64, 0.56, 0.60))
	_prop(parent, BRAZIER, _s(Vector2(395, 1050)), false, Color.WHITE)
	_prop(parent, BRAZIER, _s(Vector2(650, 1035)), true, Color.WHITE)
	_prop(parent, LAVA_VENT, _s(Vector2(255, 1500)), false, Color.WHITE)
	_prop(parent, LAVA_VENT, _s(Vector2(785, 1510)), true, Color.WHITE)
	_prop(parent, BONE_PILE, _s(Vector2(430, 1540)), true, Color(0.82, 0.74, 0.68))
	_prop(parent, RUBBLE, _s(Vector2(850, 1260)), false, Color(0.78, 0.70, 0.68))
	_prop(parent, BONE_PILE, _s(Vector2(300, 1510)), false, Color(0.82, 0.74, 0.68))
	_prop(parent, DEAD_TREE, _s(Vector2(145, 1460)), true, Color(0.64, 0.56, 0.60))
	_prop(parent, RUBBLE, _s(Vector2(900, 1450)), true, Color(0.78, 0.70, 0.68))
	_prop(parent, BRAZIER, _s(Vector2(385, 1530)), false, Color.WHITE)
	_prop(parent, BRAZIER, _s(Vector2(655, 1530)), true, Color.WHITE)
	center_glow = Sprite2D.new()
	center_glow.texture = GLOW
	center_glow.modulate = Color(1.0, 0.22, 0.05, 0.12)
	center_glow.scale = Vector2(5.0, 3.0)
	center_glow.position = Vector2(520, 1200)
	center_glow.z_index = DETAIL_Z
	parent.add_child(center_glow)
	for pos in [Vector2(395, 1050), Vector2(650, 1035), Vector2(255, 1500), Vector2(785, 1510), Vector2(385, 1530), Vector2(655, 1530)]:
		var glow := Sprite2D.new()
		glow.texture = GLOW
		glow.modulate = Color(1.0, 0.28, 0.1, 0.28)
		glow.scale = Vector2(1.6, 1.6)
		glow.position = _s(pos) + Vector2(0, -10)
		glow.z_index = SHADOW_Z
		parent.add_child(glow)


func _prop(parent: Node, texture: Texture2D, pos: Vector2, flip: bool, tint: Color = Color.WHITE) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = pos
	sprite.flip_h = flip
	sprite.modulate = tint
	# Bones are scenery, not cover. They must not obscure Valos or warning markers.
	sprite.z_index = PROP_Z if texture == BRAZIER else DETAIL_Z
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(sprite)


func _build_lighting_and_atmosphere(parent: Node) -> void:
	lava_light = _add_point_light(parent, ISLAND_CENTER, Color(1.0, 0.42, 0.14), 0.52, 6.0)
	for pos in [Vector2(395, 1050), Vector2(650, 1035), Vector2(385, 1530), Vector2(655, 1530)]:
		_add_point_light(parent, _s(pos) + Vector2(0, -14), Color(1.0, 0.56, 0.22), 0.50, 2.2)
	_add_point_light(parent, _s(Vector2(520, 860)), Color(0.48, 0.42, 0.85), 0.34, 7.0)
	embers_particle = _add_particles(parent, GLOW, 45, 3.8, Vector2(520, 1200), Vector2(84, 49),
		Vector3(0, -1, 0), 150.0, 4.0, 11.0, Vector3(0, 1.2, 0), 0.04, 0.09, Color(1.0, 0.56, 0.22, 0.75), true, 8)
	_add_particles(parent, FOG_PARTICLE, 18, 9.0, _s(Vector2(520, 1240)), Vector2(301, 105),
		Vector3(1, 0, 0), 180.0, 0.2, 0.8, Vector3.ZERO, 0.08, 0.22, Color(0.62, 0.60, 0.72, 0.11), false, 7)
	_add_particles(parent, GLOW, 42, 8.0, Vector2(520, 1200), Vector2(266, 126),
		Vector3(1, 0.15, 0), 40.0, 0.3, 1.0, Vector3(0, 0.2, 0), 0.025, 0.05, Color(0.85, 0.78, 0.70, 0.32), false, 7)


func _add_point_light(parent: Node, pos: Vector2, color: Color, energy: float, light_scale: float) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = LIGHT_RADIAL
	light.position = pos
	light.color = color
	light.energy = energy
	light.texture_scale = light_scale
	light.shadow_enabled = false
	light.z_index = 5
	parent.add_child(light)
	return light


func _add_particles(
	parent: Node, tex: Texture2D, amount: int, life: float, pos: Vector2, box: Vector2,
	direction: Vector3, spread: float, vmin: float, vmax: float, gravity: Vector3,
	smin: float, smax: float, color: Color, additive: bool, z: int
) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.texture = tex
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-400, -300, 1900, 1400)
	p.z_index = z
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(box.x, box.y, 1.0)
	m.direction = direction
	m.spread = spread
	m.initial_velocity_min = vmin
	m.initial_velocity_max = vmax
	m.gravity = gravity
	m.scale_min = smin
	m.scale_max = smax
	m.color = color
	p.process_material = m
	if additive:
		var cm := CanvasItemMaterial.new()
		cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = cm
	parent.add_child(p)
	return p
