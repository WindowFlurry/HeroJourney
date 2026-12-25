extends "res://scenes/visual/prologue_layers.gd"

const GROUND := preload("res://scenes/visual/assets/sacred/oracle_basin.png")
const STONE_WARRIOR := preload("res://scenes/visual/assets/sacred/sword.png")
const STONE_RANGER := preload("res://scenes/visual/assets/sacred/bow.png")
const STONE_MAGE := preload("res://scenes/visual/assets/sacred/staff.png")
const WATERFALL := preload("res://scenes/visual/assets/sacred/cascade.png")
const BEAM := preload("res://scenes/visual/assets/sacred/oracle_beam.png")
const POND := preload("res://scenes/visual/assets/sacred/mirror_pool.png")

var ritual_shade: Polygon2D
var player: Node2D
var hud: Node
var stone_light: PointLight2D
var stones: Array[Dictionary] = []
var animating := false
var active_stone := -1
var was_near_stone := false
var altar_light: PointLight2D
var mist_nodes: Array[Sprite2D] = []
var mist_bases: Array[Vector2] = []
var elapsed := 0.0

# 职业石碑选职业互动
var selection_mode := false
var selection_index := -1
var selection_committed := false
var touch_phase := false
var hud_signal_connected := false
var resonance_ring_outer: Line2D
var resonance_ring_inner: Line2D
var resonance_thread: Line2D
var ritual_time := 0.0
var bond_camera: Camera2D
var follow_camera: Camera2D
var original_center: Vector2
var resonance_thread_core: Line2D
var resonance_sigil: Node2D
var resonance_aura: Sprite2D
var resonance_particles: CPUParticles2D
var bond_sigil: Node2D
var select_dim: ColorRect
var select_dim_color := Color(0, 0, 0, 0)


func _ready() -> void:
	_hide_legacy_profession_stone()
	# Leave room above the player for the tall stone and the floating class emblem.
	_walker.get_node("Camera2D").position.y = -46
	_terrain(GROUND, "SacredValleyGround")
	_water(POND, Vector2(480, 180), 0.32)
	ritual_shade = Polygon2D.new()
	ritual_shade.polygon = PackedVector2Array([Vector2(-320, -230), Vector2(1280, -230), Vector2(1280, 770), Vector2(-320, 770)])
	ritual_shade.z_index = 5
	ritual_shade.color = Color(0.02, 0.04, 0.11, 0.0)
	add_child(ritual_shade)
	_add_profession_stones()
	_loop_sheet(WATERFALL, Vector2(762, 82), 8, 12.0, 4)
	_add_waterfall_spray()
	_trees(ALPINE, [Vector2(365, 199), Vector2(294, 363), Vector2(891, 168), Vector2(752, 128),
		Vector2(262, 254), Vector2(373, 530), Vector2(631, 551), Vector2(812, 455), Vector2(881, 360)])
	_trees(ROWAN, [Vector2(400, 495), Vector2(576, 493), Vector2(354, 330), Vector2(374, 231), Vector2(757, 483)])
	_add_lights()
	_add_atmosphere()


func _process(delta: float) -> void:
	elapsed += delta
	ritual_shade.color.a = move_toward(ritual_shade.color.a, 0.47 if selection_mode else 0.0, delta * 1.6)
	if altar_light != null:
		altar_light.energy = 0.86 * (0.93 + sin(elapsed * 9.0) * 0.05)
	for i in mist_nodes.size():
		if i < mist_bases.size():
			mist_nodes[i].position = mist_bases[i] + Vector2(sin(elapsed * 0.06 + i * 1.4) * 12.0, 0)
	if hud == null:
		hud = get_tree().get_first_node_in_group("HUD")
	_ensure_hud_signal()
	if selection_mode:
		ritual_time += delta
		_update_resonance()
	else:
		_update_stone_interaction()


func _hide_legacy_profession_stone() -> void:
	if world == null:
		return
	var stone := world.get_node_or_null("ProfessionStone") as Node2D
	if stone != null:
		stone.visible = false
		stone.set_process(false)


func _add_profession_stones() -> void:
	var data := [
		{"id": "warrior", "name": "战士", "pos": Vector2(480, 300), "tex": STONE_WARRIOR,
			"accent": Color(1.0, 0.70, 0.25)},
		{"id": "ranger", "name": "游侠", "pos": Vector2(700, 180), "tex": STONE_RANGER,
			"accent": Color(0.35, 0.95, 0.57)},
		{"id": "mage", "name": "法师", "pos": Vector2(700, 370), "tex": STONE_MAGE,
			"accent": Color(0.31, 0.72, 1.0)},
	]
	for d in data:
		var pos: Vector2 = d["pos"]
		var sprite := _sprite(d["tex"], pos, Vector2(55, 122), 6, self)
		var beam := Sprite2D.new()
		beam.texture = BEAM
		beam.centered = false
		beam.scale = Vector2(0.72, 0.84)
		beam.position = pos - Vector2(30, 188)
		beam.z_index = 5
		var accent: Color = d["accent"]
		beam.modulate = Color(accent.r, accent.g, accent.b, 0.08)
		beam.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var cm := CanvasItemMaterial.new()
		cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		beam.material = cm
		add_child(beam)
		var glow := Sprite2D.new()
		glow.texture = GLOW_TEX
		glow.centered = true
		glow.position = pos + Vector2(0, -94)
		glow.scale = Vector2(1.15, 0.95)
		glow.modulate = Color(accent.r, accent.g, accent.b, 0.09)
		glow.z_index = 6
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(glow)
		var aura := _sprite(GLOW_TEX, pos - Vector2(0, 54), Vector2(16, 16), 6, self)
		aura.scale = Vector2(1.9, 2.9)
		aura.material = cm
		aura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		aura.modulate = Color(accent, 0.27)
		d["aura"] = aura
		var ring := Sprite2D.new()
		ring.texture = GLOW_TEX
		ring.centered = true
		ring.position = pos
		ring.scale = Vector2(0.4, 0.28)
		ring.modulate = Color(accent.r, accent.g, accent.b, 0.0)
		ring.z_index = 7
		ring.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(ring)
		d["plate"] = _nameplate("%s职业石碑" % str(d["name"]), pos - Vector2(0, 8), 70, 9)
		var light := _point_light(pos - Vector2(0, 54), accent, 0.62, 0.94)
		d["rune_light"] = light
		d["sprite"] = sprite
		d["beam"] = beam
		d["glow"] = glow
		d["ring"] = ring
		d["top"] = pos + Vector2(0, -94)
		stones.append(d)


func _nearest_stone() -> int:
	if player == null:
		player = get_tree().get_first_node_in_group("Player") as Node2D
	if player == null:
		return -1
	var best := -1
	var best_dist := 68.0
	for i in stones.size():
		var dist: float = player.global_position.distance_to(stones[i]["pos"])
		if dist <= best_dist:
			best_dist = dist
			best = i
	return best


func _update_stone_interaction() -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("Player") as Node2D
	if hud == null:
		hud = get_tree().get_first_node_in_group("HUD")
	if player == null or hud == null:
		return
	active_stone = _nearest_stone()
	for i in stones.size():
		var on: bool = i == active_stone
		stones[i]["plate"].visible = not on
		stones[i]["aura"].modulate.a = 0.40 if on else 0.25
		stones[i]["rune_light"].energy = 0.95 if on else 0.62
		var beam: Sprite2D = stones[i]["beam"]
		var glow: Sprite2D = stones[i]["glow"]
		var sprite: Sprite2D = stones[i]["sprite"]
		beam.modulate.a = 0.55 if on else 0.08
		glow.modulate.a = 0.26 if on else 0.09
		sprite.modulate = Color(1.08, 1.08, 1.08, 1.0) if on else Color.WHITE
	if stone_light != null:
		var light_index := active_stone if active_stone >= 0 else 0
		stone_light.color = stones[light_index]["accent"]
		stone_light.position = stones[light_index]["top"]
		var base_energy := 0.98 if active_stone >= 0 else 0.32
		stone_light.energy = base_energy * (0.94 + sin(elapsed * 4.0) * 0.04)
	if animating:
		return
	if hud.get("dialog_active") == true or hud.get("select_active") == true:
		return
	if active_stone >= 0:
		var stone_name: String = stones[active_stone]["name"]
		hud.call("show_interaction", "[%s] 触摸%s职业石碑" % [_interact_key(), stone_name])
		if Input.is_action_just_pressed("interact"):
			_touch_stone(active_stone)
		was_near_stone = true
	elif was_near_stone:
		hud.call("clear_interaction")
		was_near_stone = false


func _touch_stone(index: int) -> void:
	if animating or index < 0 or index >= stones.size():
		return
	if player == null or hud == null:
		return
	if hud.get("dialog_active") == true or hud.get("select_active") == true:
		return
	animating = true
	player.call("set_input_locked", true)
	if hud != null:
		hud.call("clear_interaction")
	was_near_stone = false
	var d: Dictionary = stones[index]
	var ring: Sprite2D = d["ring"]
	var accent: Color = d["accent"]
	ring.scale = Vector2(0.4, 0.28)
	ring.modulate = Color(accent.r, accent.g, accent.b, 0.52)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(d["beam"], "modulate:a", 0.95, 0.35)
	tw.tween_property(d["glow"], "modulate:a", 0.62, 0.3)
	tw.tween_property(ring, "scale", Vector2(3.0, 2.1), 0.85)
	tw.tween_property(ring, "modulate:a", 0.0, 0.85)
	tw.tween_property(d["sprite"], "modulate", Color(1.22, 1.22, 1.22, 1.0), 0.3)
	_burst(d)
	selection_mode = true
	ritual_time = 0.0
	selection_index = index
	selection_committed = false
	touch_phase = true
	_start_resonance(d)
	await get_tree().create_timer(0.9).timeout
	if not is_instance_valid(self):
		return
	touch_phase = false
	if not selection_mode:
		d["sprite"].modulate = Color.WHITE
	animating = false
	_ensure_hud_signal()
	var quest := get_node_or_null("/root/QuestSystem")
	if quest != null:
		quest.call("open_profession_stone", str(d["id"]), hud)


func _burst(d: Dictionary) -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 24
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 0.75
	p.position = d["top"]
	p.local_coords = false
	p.visibility_rect = Rect2(-700, -500, 1800, 1200)
	p.z_index = 8
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var accent: Color = d["accent"]
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(12, 5, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 40.0
	m.initial_velocity_min = 8.0
	m.initial_velocity_max = 20.0
	m.gravity = Vector3(0, 3, 0)
	m.scale_min = 0.05
	m.scale_max = 0.12
	m.color = Color(accent.r, accent.g, accent.b, 0.9)
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)
	p.finished.connect(p.queue_free)


# ---------------------------------------------------------------- 选职业共鸣
func _ensure_hud_signal() -> void:
	if hud_signal_connected or hud == null:
		return
	if hud.has_signal("profession_selected"):
		hud.connect("profession_selected", Callable(self, "_on_profession_selected"))
		hud_signal_connected = true


func _stone_index_for(profession_id: String) -> int:
	for i in stones.size():
		if str(stones[i]["id"]) == profession_id:
			return i
	return selection_index


func _start_resonance(d: Dictionary) -> void:
	var accent: Color = d["accent"]
	_free_resonance()
	resonance_ring_outer = Line2D.new()
	resonance_ring_outer.width = 1.0
	resonance_ring_outer.default_color = Color(accent.r, accent.g, accent.b, 0.95)
	resonance_ring_outer.antialiased = false
	resonance_ring_outer.z_index = 7
	resonance_ring_outer.points = _ring_points(Vector2.ZERO, 73.0, 36.0)
	resonance_ring_outer.draw.connect(_draw_ring_marks)
	add_child(resonance_ring_outer)
	resonance_ring_inner = Line2D.new()
	resonance_ring_inner.width = 1.0
	resonance_ring_inner.default_color = Color(1.0, 0.94, 0.72, 0.65)
	resonance_ring_inner.antialiased = false
	resonance_ring_inner.z_index = 7
	resonance_ring_inner.points = _ring_points(Vector2.ZERO, 57.0, 28.0)
	add_child(resonance_ring_inner)
	resonance_thread = Line2D.new()
	resonance_thread.width = 2.0
	resonance_thread.default_color = Color(accent.r, accent.g, accent.b, 0.95)
	resonance_thread.antialiased = false
	resonance_thread.z_index = 12
	add_child(resonance_thread)
	resonance_thread_core = Line2D.new()
	resonance_thread_core.width = 0.75
	resonance_thread_core.default_color = Color(1.0, 0.94, 0.72, 0.9)
	resonance_thread_core.antialiased = false
	resonance_thread_core.z_index = 13
	add_child(resonance_thread_core)

	var sigil := Node2D.new()
	resonance_sigil = sigil
	sigil.position = d["top"] + Vector2(0, -20)
	sigil.z_index = 12
	var pid := str(d["id"])
	var acc := accent
	sigil.draw.connect(func() -> void:
		_draw_class_emblem(sigil, pid, acc)
	)
	add_child(sigil)

	resonance_aura = Sprite2D.new()
	resonance_aura.texture = GLOW_TEX
	resonance_aura.centered = true
	resonance_aura.position = player.global_position + Vector2(0, -10)
	resonance_aura.scale = Vector2(0.9, 0.9)
	resonance_aura.modulate = Color(accent.r, accent.g, accent.b, 0.34)
	resonance_aura.z_index = 9
	resonance_aura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(resonance_aura)

	var p := CPUParticles2D.new()
	resonance_particles = p
	p.texture = GLOW_TEX
	p.position = d["top"]
	p.z_index = 8
	p.amount = 24
	p.lifetime = 0.9
	p.explosiveness = 0.0
	p.direction = Vector2(0, -1)
	p.spread = 40.0
	p.gravity = Vector2(0, -25)
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 20.0
	p.scale_amount_min = 0.06
	p.scale_amount_max = 0.14
	p.color = Color(accent.r, accent.g, accent.b, 0.8)
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	p.emitting = true
	add_child(p)

	_recolor_resonance(accent)
	_set_stone_emphasis(selection_index, false)
	_update_resonance_geometry()
	if hud != null:
		var overlay := hud.get("select_overlay") as Control
		if overlay != null:
			for child in overlay.get_children():
				if child is ColorRect:
					select_dim = child as ColorRect
					select_dim_color = select_dim.color
					select_dim.color = Color(select_dim_color.r, select_dim_color.g, select_dim_color.b, 0.70)
					break
	Sfx.play("craft", 1.0, 1.0)


func _recolor_resonance(accent: Color) -> void:
	if resonance_ring_outer != null and is_instance_valid(resonance_ring_outer):
		resonance_ring_outer.default_color = Color(accent.r, accent.g, accent.b, 0.95)
	if resonance_ring_inner != null and is_instance_valid(resonance_ring_inner):
		resonance_ring_inner.default_color = Color(1.0, 0.94, 0.72, 0.65)
	if resonance_thread != null and is_instance_valid(resonance_thread):
		resonance_thread.default_color = Color(accent.r, accent.g, accent.b, 0.95)
	if resonance_thread_core != null and is_instance_valid(resonance_thread_core):
		resonance_thread_core.default_color = Color(1.0, 0.94, 0.72, 0.9)
	if resonance_aura != null and is_instance_valid(resonance_aura):
		resonance_aura.modulate = Color(accent.r, accent.g, accent.b, 0.34)
	if resonance_particles != null and is_instance_valid(resonance_particles):
		resonance_particles.color = Color(accent.r, accent.g, accent.b, 0.8)


func _update_resonance() -> void:
	if not selection_mode:
		return
	_update_resonance_geometry()
	var pulse := 0.9 + 0.1 * sin(elapsed * 6.5)
	if resonance_aura != null and is_instance_valid(resonance_aura):
		resonance_aura.modulate.a = 0.26 + 0.14 * pulse
	if resonance_sigil != null and is_instance_valid(resonance_sigil):
		resonance_sigil.scale = Vector2.ONE * (0.9 + 0.1 * sin(elapsed * 5.0))
		resonance_sigil.queue_redraw()
	if not selection_committed and not touch_phase and hud != null and not bool(hud.get("select_active")):
		_end_selection()


func _update_resonance_geometry() -> void:
	if selection_index < 0 or selection_index >= stones.size():
		return
	if player == null or not is_instance_valid(player):
		return
	var d: Dictionary = stones[selection_index]
	var t := ritual_time
	var bow := smoothstep(0.0, 0.28, t) * (1.0 - smoothstep(0.34, 0.82, t))
	var lift := 0.0
	var fade := 1.0
	if selection_committed:
		lift = smoothstep(0.65, 1.65, t) * (1.0 - smoothstep(2.8, 3.45, t))
		fade = 1.0 - smoothstep(2.78, 3.55, t)
		if is_instance_valid(bond_camera):
			var blend := smoothstep(0.0, 0.88, t) * (1.0 - smoothstep(2.45, 3.8, t))
			var stone: Vector2 = d["pos"]
			var low := maxf(stone.y, player.global_position.y) + 28.0
			var high := minf(stone.y - 152.0, player.global_position.y - 54.0)
			var center := Vector2((stone.x + player.global_position.x) * 0.5, (low + high) * 0.5)
			bond_camera.global_position = original_center.lerp(center, blend)
			var fit := minf(270.0 / (low - high), 480.0 / (absf(stone.x - player.global_position.x) + 130.0))
			bond_camera.zoom = follow_camera.zoom.lerp(Vector2.ONE * minf(1.0, fit), blend)
	player.call("ritual_pose", d["pos"], bow, lift)
	var chest: Vector2 = player.global_position + Vector2(0, -10) + player.get("ritual_offset")
	var center: Vector2 = d["pos"].lerp(player.global_position, 0.35)
	if resonance_ring_outer != null and is_instance_valid(resonance_ring_outer):
		resonance_ring_outer.position = center
	if resonance_ring_inner != null and is_instance_valid(resonance_ring_inner):
		resonance_ring_inner.position = center
	var p0: Vector2 = d["top"]
	var reach := smoothstep(0.06, 0.65, t)
	if selection_committed:
		p0.y -= 20.0 * smoothstep(0.0, 0.5, t)
		reach = 1.0
	for ring in [resonance_ring_outer, resonance_ring_inner]:
		ring.scale = Vector2.ONE * (1.0 + 0.35 * (1.0 - fade) if selection_committed else lerpf(0.25, 1.0, reach))
		ring.modulate.a = fade
	var pts := PackedVector2Array()
	for i in 33:
		pts.append(_bond_arc_point(p0, chest, reach * i / 32.0))
	for line in [resonance_thread, resonance_thread_core]:
		line.modulate.a = fade * reach
	if resonance_thread != null and is_instance_valid(resonance_thread):
		resonance_thread.points = pts
	if resonance_thread_core != null and is_instance_valid(resonance_thread_core):
		resonance_thread_core.points = pts
	if resonance_aura != null and is_instance_valid(resonance_aura):
		resonance_aura.position = chest
	if resonance_sigil != null and is_instance_valid(resonance_sigil):
		resonance_sigil.position = d["top"] + Vector2(0, -20)
	if resonance_particles != null and is_instance_valid(resonance_particles):
		resonance_particles.position = d["top"]


func _set_stone_emphasis(chosen: int, committed: bool) -> void:
	stone_light.position = stones[chosen]["top"]
	stone_light.color = stones[chosen]["accent"]
	stone_light.energy = 1.55
	for i in stones.size():
		var d: Dictionary = stones[i]
		var on := i == chosen
		d["plate"].visible = false
		d["aura"].modulate.a = 0.67 if on else 0.07
		d["rune_light"].energy = 1.65 if on else 0.18
		d["beam"].modulate.a = 0.95 if on else (0.045 if committed else 0.12)
		d["glow"].modulate.a = 0.62 if on else (0.045 if committed else 0.10)
		if on:
			d["sprite"].modulate = Color(1.18, 1.18, 1.18, 1.0)
		elif committed:
			d["sprite"].modulate = Color(0.45, 0.48, 0.55, 1.0)
		else:
			d["sprite"].modulate = Color(0.80, 0.82, 0.86, 1.0)
		d["ring"].modulate.a = 0.0


func _draw_class_emblem(node: Node2D, profession_id: String, accent: Color) -> void:
	var light := Color(1.0, 0.94, 0.72, 0.95)
	node.draw_circle(Vector2.ZERO, 10.0, Color(accent.r, accent.g, accent.b, 0.9), false, 1.0)
	if profession_id == "warrior":
		node.draw_line(Vector2(0, -7), Vector2(0, 6), light, 1.0, false)
		node.draw_line(Vector2(-5, 2), Vector2(5, 2), Color(accent.r, accent.g, accent.b, 1.0), 1.0, false)
		node.draw_line(Vector2(-1, 7), Vector2(1, 10), Color(accent.r, accent.g, accent.b, 1.0), 1.0, false)
	elif profession_id == "ranger":
		node.draw_arc(Vector2(-1, 0), 7.0, -1.2, 1.2, 12, light, 1.0, false)
		node.draw_line(Vector2(4, -7), Vector2(4, 7), Color(accent.r, accent.g, accent.b, 1.0), 1.0, false)
	else:
		node.draw_line(Vector2(0, -8), Vector2(0, 8), light, 1.0, false)
		node.draw_circle(Vector2(0, -9), 3.0, Color(accent.r, accent.g, accent.b, 0.95))
		node.draw_circle(Vector2(0, -9), 1.2, Color(1.0, 0.95, 0.75, 1.0))


func _draw_ring_marks() -> void:
	var ring := resonance_ring_outer
	for i in 12:
		var mark := (Vector2.from_angle(TAU * i / 12.0) * Vector2(73, 36)).round()
		ring.draw_rect(Rect2(mark - Vector2(1, 3), Vector2(2, 6)), ring.default_color)
		ring.draw_rect(Rect2(mark - Vector2(3, 1), Vector2(6, 2)), Color(1.0, 0.95, 0.75))


func _ring_points(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 65:
		var a := TAU * float(i) / 64.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _on_profession_selected(profession_id: String) -> void:
	if not selection_mode:
		return
	selection_committed = true
	ritual_time = 0.0
	follow_camera = player.get_node_or_null("Camera2D") as Camera2D
	if follow_camera and follow_camera.is_current():
		original_center = follow_camera.get_screen_center_position()
		bond_camera = Camera2D.new()
		bond_camera.zoom = follow_camera.zoom
		add_child(bond_camera)
		bond_camera.global_position = original_center
		bond_camera.make_current()
	var idx := _stone_index_for(profession_id)
	if idx >= 0:
		selection_index = idx
	if selection_index < 0 or selection_index >= stones.size():
		_end_selection()
		return
	var d: Dictionary = stones[selection_index]
	var accent: Color = d["accent"]
	_recolor_resonance(accent)
	_set_stone_emphasis(selection_index, true)
	if resonance_sigil != null and is_instance_valid(resonance_sigil):
		resonance_sigil.visible = false
	animating = true
	if hud != null and hud.has_method("begin_profession_animation"):
		hud.call("begin_profession_animation")
	if player != null:
		player.call("set_input_locked", true)

	var sigil := Node2D.new()
	bond_sigil = sigil
	var start_pos: Vector2 = d["top"] + Vector2(0, -20)
	sigil.position = start_pos
	sigil.scale = Vector2(0.7, 0.7)
	sigil.z_index = 14
	var pid := str(d["id"])
	var acc := accent
	sigil.draw.connect(func() -> void:
		_draw_class_emblem(sigil, pid, acc)
	)
	add_child(sigil)
	var target: Vector2 = player.global_position + Vector2(0, -15)

	# 1) 蓄力：石碑光柱、光环与符印逐渐增强（1.0s）
	var charge := create_tween().set_parallel(true)
	charge.tween_property(sigil, "scale", Vector2(1.15, 1.15), 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if d["beam"] != null and is_instance_valid(d["beam"]):
		charge.tween_property(d["beam"], "modulate:a", 1.0, 0.8)
	if d["glow"] != null and is_instance_valid(d["glow"]):
		charge.tween_property(d["glow"], "modulate:a", 0.85, 0.8)
	if d["ring"] != null and is_instance_valid(d["ring"]):
		d["ring"].scale = Vector2(0.4, 0.28)
		d["ring"].modulate.a = 0.55
		charge.tween_property(d["ring"], "scale", Vector2(3.6, 2.5), 0.95)
		charge.tween_property(d["ring"], "modulate:a", 0.0, 0.95)
	await get_tree().create_timer(1.0).timeout
	if not is_instance_valid(self):
		return

	# 2) 符印沿弧线飞向玩家（1.8s）
	var travel := create_tween().set_parallel(true)
	var sigil_ref: WeakRef = weakref(sigil)
	travel.tween_method(func(t: float) -> void:
		var active_sigil := sigil_ref.get_ref() as Node2D
		if active_sigil != null:
			active_sigil.position = _bond_arc_point(start_pos, target, t)
	, 0.0, 1.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	travel.tween_property(sigil, "rotation", TAU, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if resonance_aura != null and is_instance_valid(resonance_aura):
		travel.tween_property(resonance_aura, "scale", Vector2(1.35, 1.35), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(1.8).timeout
	if not is_instance_valid(self):
		return

	# 3) 符印融入玩家：爆发、音效与光晕扩张（0.6s）
	if is_instance_valid(sigil):
		sigil.position = target
	_burst({"top": player.global_position + Vector2(0, -20), "accent": accent})
	Sfx.play("heal", 0.9, 0.0)
	var absorb := create_tween().set_parallel(true)
	absorb.tween_property(sigil, "position:y", target.y + 5, 0.6).set_trans(Tween.TRANS_SINE)
	absorb.tween_property(sigil, "scale", Vector2(0.25, 0.25), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	absorb.tween_property(sigil, "modulate:a", 0.0, 0.6)
	if resonance_aura != null and is_instance_valid(resonance_aura):
		absorb.tween_property(resonance_aura, "scale", Vector2(2.2, 2.2), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.6).timeout
	if not is_instance_valid(self):
		return

	# 4) 光晕收束（0.6s）；全程玩家锁定且不弹对话，结束后再交还 HUD 显示结果对话
	await get_tree().create_timer(0.6).timeout
	if not is_instance_valid(self):
		return
	_end_selection()
	if hud != null and is_instance_valid(hud) and hud.has_method("finish_profession_animation"):
		hud.call("finish_profession_animation")
	elif player != null:
		player.call("set_input_locked", false)


func _bond_arc_point(start: Vector2, end: Vector2, t: float) -> Vector2:
	var control := (start + end) * 0.5 + Vector2(0, -44)
	var u := clampf(t, 0.0, 1.0)
	return start * (1.0 - u) * (1.0 - u) + control * 2.0 * (1.0 - u) * u + end * u * u


func _end_selection() -> void:
	if is_instance_valid(bond_camera):
		follow_camera.make_current()
		bond_camera.queue_free()
		bond_camera = null
	if is_instance_valid(player):
		player.call("end_ritual_pose")
	selection_mode = false
	selection_committed = false
	touch_phase = false
	selection_index = -1
	if select_dim != null and is_instance_valid(select_dim):
		select_dim.color = select_dim_color
	select_dim = null
	animating = false
	_free_resonance()
	if bond_sigil != null and is_instance_valid(bond_sigil):
		bond_sigil.queue_free()
	bond_sigil = null
	active_stone = -1
	was_near_stone = false
	for d in stones:
		d["sprite"].modulate = Color.WHITE
		d["beam"].modulate.a = 0.08
		d["glow"].modulate.a = 0.09
		d["ring"].modulate.a = 0.0


func _free_resonance() -> void:
	for node in [resonance_ring_outer, resonance_ring_inner, resonance_thread, resonance_thread_core,
			resonance_sigil, resonance_aura, resonance_particles]:
		if node != null and is_instance_valid(node):
			node.queue_free()
	resonance_ring_outer = null
	resonance_ring_inner = null
	resonance_thread = null
	resonance_thread_core = null
	resonance_sigil = null
	resonance_aura = null
	resonance_particles = null


func _interact_key() -> String:
	var settings := get_node_or_null("/root/Settings")
	if settings != null:
		return str(settings.call("binding_text", "interact"))
	return "E"


func _add_waterfall_spray() -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 12
	p.lifetime = 2.3
	p.preprocess = 2.3
	p.position = Vector2(820, 106)
	p.local_coords = false
	p.visibility_rect = Rect2(-700, -400, 1800, 1100)
	p.z_index = 6
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(24, 3, 1)
	m.direction = Vector3(0, 1, 0)
	m.spread = 5.0
	m.initial_velocity_min = 48.0
	m.initial_velocity_max = 62.0
	m.gravity = Vector3(0, 10, 0)
	m.scale_min = 0.025
	m.scale_max = 0.05
	m.color = Color(0.78, 0.94, 0.96, 0.5)
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


func _add_lights() -> void:
	stone_light = _point_light(Vector2(480, 250), Color(1.0, 0.84, 0.46), 0.36, 2.0)
	altar_light = _point_light(Vector2(760, 268), Color(1.0, 0.70, 0.30), 0.86, 1.35)
	_point_light(Vector2(820, 241), Color(0.34, 0.89, 1.0), 0.75, 1.5)
	for x in [723, 797]:
		_glow(Vector2(x, 271), Vector2(0.75, 0.72), Color(1.0, 0.62, 0.24, 0.28))


func _add_atmosphere() -> void:
	for mist_data in [[620, 330, 1.2, 0.42, 0.10], [470, 430, 1.0, 0.36, 0.07], [820, 260, 0.7, 0.4, 0.10]]:
		var x: float = mist_data[0]
		var y: float = mist_data[1]
		var sx: float = mist_data[2]
		var sy: float = mist_data[3]
		var a: float = mist_data[4]
		var mist := Sprite2D.new()
		mist.texture = FOG_CLOUD
		mist.centered = true
		mist.position = Vector2(x, y)
		mist.scale = Vector2(sx, sy)
		mist.modulate = Color(0.78, 0.88, 0.96, a)
		mist.z_index = 6
		mist.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(mist)
		mist_nodes.append(mist)
		mist_bases.append(mist.position)
	_add_gold_dust()
	_add_waterfall_mist()
	_add_altar_embers()


func _add_gold_dust() -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 64
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.position = Vector2(540, 280)
	p.local_coords = false
	p.visibility_rect = Rect2(-700, -400, 1800, 1100)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(170, 130, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 170.0
	m.initial_velocity_min = 0.2
	m.initial_velocity_max = 1.2
	m.gravity = Vector3.ZERO
	m.scale_min = 0.03
	m.scale_max = 0.08
	m.color = Color(1.0, 0.9, 0.62, 0.6)
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


func _add_waterfall_mist() -> void:
	var p := GPUParticles2D.new()
	p.texture = FOG_TEX
	p.amount = 16
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.position = Vector2(820, 250)
	p.local_coords = false
	p.visibility_rect = Rect2(-700, -400, 1800, 1100)
	p.z_index = 6
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(26, 6, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 35.0
	m.initial_velocity_min = 3.0
	m.initial_velocity_max = 8.0
	m.gravity = Vector3(0, 2, 0)
	m.scale_min = 0.12
	m.scale_max = 0.3
	m.color = Color(0.72, 0.88, 0.92, 0.12)
	p.process_material = m
	var mist_material := CanvasItemMaterial.new()
	mist_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mist_material
	add_child(p)


func _add_altar_embers() -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 12
	p.lifetime = 3.0
	p.preprocess = 3.0
	p.position = Vector2(760, 270)
	p.local_coords = false
	p.visibility_rect = Rect2(-700, -400, 1800, 1100)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(18, 3, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 30.0
	m.initial_velocity_min = 3.0
	m.initial_velocity_max = 8.0
	m.gravity = Vector3(0, 2, 0)
	m.scale_min = 0.05
	m.scale_max = 0.12
	m.color = Color(1.0, 0.64, 0.28, 0.8)
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


# ---------------------------------------------------------------- helpers
func _nameplate(text_value: String, center: Vector2, width: float, font_size: int) -> Panel:
	var panel := Panel.new()
	panel.position = center - Vector2(width * 0.5, 7.0)
	panel.size = Vector2(width, 14.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 30
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.18, 0.20, 0.22, 0.94)
	style.border_color = Color(0.44, 0.58, 0.62, 1.0)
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
	label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.9))
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.07))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	return panel
