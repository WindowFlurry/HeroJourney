extends CharacterBody2D

signal died

const ORB_SCENE: PackedScene = preload("res://scenes/boss/orb.tscn")
const Mark = preload("res://scenes/boss/guardian_mark.gd")
const BELL_BAND := 15.0
const BEAM_WIDTH := 15.0
const CURSE_RADIUS := 36.0
var rays: Array[Vector2] = []
var bells: Array[float] = []
var cast_origin := Vector2.ZERO
var fight_number := 0
const ORB_BURST: Texture2D = preload("res://graphics/boss/orb_burst.png")
const FOG: Texture2D = preload("res://graphics/fx/fog_particle.png")
const SHOCKWAVE: Texture2D = preload("res://scenes/visual/assets/shockwave.png")
const GLOW_TEX: Texture2D = preload("res://graphics/fx/glow_white.png")

const ARENA := Rect2(300.0, 1340.0, 350.0, 110.0)
const HOME_POS := Vector2(520.0, 1400.0)
const STAFF_OFFSET := Vector2(-33, -103)
const COOLDOWNS := {"volley": 2.4, "beam": 4.2, "bell": 4.6, "curse": 4.2, "blink": 4.2}
const WINDUP := {"volley": 0.62, "beam": 0.9, "bell": 0.75, "curse": 0.85}

@export var max_health := 520
@export var move_speed := 34.0
@export var volley_damage := 1
@export var beam_damage := 2
@export var bell_damage := 1
@export var curse_damage := 2

@onready var sprite: Sprite2D = $Sprite
@onready var body_shape: CollisionShape2D = $CollisionShape2D

var health := 520
var active := false
var dead := false
var state := "idle"
var skill := ""
var last_skill := ""
var cast_timer := 0.0
var recover_timer := 0.0
var decision_timer := 1.0
var reset_timer := 0.0
var warning_clock := 0.0
var cooldowns := {"volley": 0.0, "beam": 0.0, "bell": 0.0, "curse": 0.0, "blink": 0.0}
var player
var arena_curtain
var home_position := HOME_POS
var aim_point := Vector2.ZERO
var curse_targets: Array[Vector2] = []
var warning_nodes: Array[Node] = []
var strafe_dir := 1.0
var strafe_timer := 0.0
var phase := 1
var ui_layer: CanvasLayer
var ui_panel: Panel
var ui_bar: ProgressBar
var ui_font: SystemFont
var player_connected := false
var revealed := false
var waiting_for_reveal := false
var reveal_timer := 0.0


func _ready() -> void:
	if Global.boss_defeated:
		queue_free()
		return
	collision_layer = 4
	collision_mask = 1
	player = get_tree().get_first_node_in_group("Player")
	arena_curtain = get_parent().get_node_or_null("ArenaCurtain")
	home_position = global_position
	health = max_health
	_build_ui()
	_update_frame(0)
	if player != null and not player_connected:
		player.died.connect(_on_player_died)
		player_connected = true
	visible = false
	remove_from_group("Enemies")
	set_physics_process(false)
	set_process(true)
	if Global.bridge_repaired:
		waiting_for_reveal = true
		reveal_timer = 0.35


func _process(delta: float) -> void:
	if revealed:
		return
	if not waiting_for_reveal:
		if Global.bridge_repaired:
			waiting_for_reveal = true
			reveal_timer = 3.2
			Sfx.play("warn", 0.8, -8.0)
		return
	reveal_timer -= delta
	if reveal_timer <= 0.0:
		_reveal_boss()


func _reveal_boss() -> void:
	if revealed:
		return
	revealed = true
	waiting_for_reveal = false
	visible = true
	set_process(false)
	set_physics_process(true)
	add_to_group("Enemies")
	sprite.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(sprite, "modulate:a", 1.0, 0.8)
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null:
		hud.call("show_banner", "浓雾退散", "灰袍守林人 · 莫尔显现", 2.4)
	Sfx.play("danger", 0.65, 0.0)


func _player_center() -> Vector2:
	return player.global_position + Vector2(0, -12)


func _player_on_island() -> bool:
	if player == null:
		return false
	var p: Vector2 = player.global_position
	var min_y := 1300.0 if active else 1308.0
	return p.y > min_y and p.x > 140.0 and p.x < 760.0


func _activate() -> void:
	if active or dead:
		return
	active = true
	reset_timer = 0.0
	state = "idle"
	decision_timer = 1.0
	_show_ui()
	if arena_curtain != null and arena_curtain.has_method("activate"):
		arena_curtain.call("activate")
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null:
		hud.call("show_banner", "灰袍守林人 · 莫尔", "白桦林地最后的钟声", 2.6, "boss")
	Sfx.play("danger", 0.6, 0.0)
	Music.play_boss("boss_level")


func _physics_process(delta: float) -> void:
	if dead:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
	if player == null or bool(player.get("dead")):
		velocity = Vector2.ZERO
		return
	if not active:
		velocity = Vector2.ZERO
		_update_idle_animation(delta)
		if _player_on_island():
			_activate()
		return
	if not _player_on_island():
		reset_timer += delta
		if reset_timer >= 1.2:
			_reset_fight()
		return
	reset_timer = 0.0

	for key in cooldowns:
		cooldowns[key] = maxf(0.0, cooldowns[key] - delta)

	match state:
		"idle":
			_do_idle(delta)
		"windup":
			_update_windup(delta)
		"recover":
			recover_timer -= delta
			if recover_timer <= 0.0:
				state = "idle"
				decision_timer = randf_range(0.55, 1.0)
	move_and_slide()
	global_position.x = clampf(global_position.x, ARENA.position.x, ARENA.end.x)
	global_position.y = clampf(global_position.y, ARENA.position.y, ARENA.end.y)
	_update_idle_animation(delta)
	_update_ui()


func _do_idle(delta: float) -> void:
	var to_player: Vector2 = player.global_position - global_position
	var distance := to_player.length()
	if distance < 118.0 and cooldowns["blink"] <= 0.0:
		_blink_away()
		return
	if distance < 145.0:
		velocity = -to_player.normalized() * move_speed
	elif distance > 250.0:
		velocity = to_player.normalized() * move_speed * 0.8
	else:
		strafe_timer -= delta
		if strafe_timer <= 0.0:
			strafe_dir = 1.0 if randf() < 0.5 else -1.0
			strafe_timer = randf_range(0.5, 0.9)
		velocity = to_player.normalized().orthogonal() * strafe_dir * move_speed * 0.55
	decision_timer -= delta
	if decision_timer <= 0.0:
		_try_attack()


func _try_attack() -> void:
	var distance: float = player.global_position.distance_to(global_position)
	var available: Array[String] = []
	for id in ["volley", "beam", "bell", "curse"]:
		if cooldowns[id] <= 0.0:
			if id == "bell" and distance > 210.0:
				continue
			available.append(id)
	if available.is_empty():
		decision_timer = 0.5
		return
	if available.size() > 1 and last_skill in available:
		available.erase(last_skill)
	_start_skill(str(available[randi() % available.size()]))


func _start_skill(id: String) -> void:
	state = "windup"
	skill = id
	last_skill = id
	velocity = Vector2.ZERO
	cast_timer = float(WINDUP[id])
	warning_clock = 0.0
	aim_point = _player_center()
	_clear_warnings()
	sprite.flip_h = aim_point.x > global_position.x
	if id in ["beam", "curse"]:
		Sfx.play("boss_warn", 1.0, -8.0)
	else:
		Sfx.play("warn", 1.05, -3.0)
	match id:
		"volley":
			_prepare_rays(false)
			_update_frame(2)
		"beam":
			_prepare_rays(true)
			_update_frame(2)
		"bell":
			_warning_rings()
			_update_frame(3)
		"curse":
			_prepare_curse()
			_update_frame(4)


func _update_windup(delta: float) -> void:
	cast_timer -= delta
	warning_clock += delta
	sprite.position.y = -60 - roundf(4.0 * sin(PI * warning_clock / WINDUP[skill]))
	if cast_timer <= 0.0:
		_execute_skill()


func _execute_skill() -> void:
	var finished := skill
	skill = ""
	sprite.position.y = -60
	match finished:
		"volley":
			_do_volley()
		"beam":
			_do_beam()
		"bell":
			_do_bell()
		"curse":
			_do_curse()
	var cooldown: float = float(COOLDOWNS.get(finished, 3.0))
	if phase >= 2:
		cooldown *= 0.72
	cooldowns[finished] = cooldown
	state = "recover"
	recover_timer = 0.95 if finished == "bell" else 0.7
	_update_frame(3 if finished == "bell" else 4)


func _do_volley() -> void:
	for dir in rays:
		var orb := ORB_SCENE.instantiate() as Node2D
		if orb == null:
			continue
		orb.set("direction", dir)
		orb.set("damage", volley_damage)
		orb.set("speed", 92.0 if phase == 1 else 108.0)
		orb.set("life", 4.0)
		orb.modulate = Color(0.45, 0.78, 1.0, 1.0)
		get_parent().add_child(orb)
		orb.global_position = cast_origin
		orb.add_to_group("BossEffects")
	Sfx.play("enemy_strike", 0.9, -3.0)


func _do_beam() -> void:
	var start := cast_origin
	var dir := rays[rays.size() / 2]
	var hits := 0
	for beam_dir in rays:
		var end := start + beam_dir * 700.0
		var beam := Line2D.new()
		beam.points = PackedVector2Array([start, end])
		beam.width = 8.0
		beam.default_color = Color(0.35, 0.82, 1.0, 0.9)
		beam.z_index = 3
		get_parent().add_child(beam)
		beam.add_to_group("BossEffects")
		var glow := Line2D.new()
		glow.points = PackedVector2Array([start, end])
		glow.width = 22.0
		glow.default_color = Color(0.2, 0.5, 1.0, 0.22)
		glow.z_index = 2
		get_parent().add_child(glow)
		glow.add_to_group("BossEffects")
		var t1 := beam.create_tween()
		t1.tween_property(beam, "modulate:a", 0.0, 0.38)
		t1.tween_callback(beam.queue_free)
		var t2 := glow.create_tween()
		t2.tween_property(glow, "modulate:a", 0.0, 0.38)
		t2.tween_callback(glow.queue_free)
		var closest := Geometry2D.get_closest_point_to_segment(_player_center(), start, end)
		if closest.distance_to(_player_center()) <= BEAM_WIDTH:
			hits += 1
	if hits > 0:
		player.call("take_damage", beam_damage, true)
		player.call("apply_knockback", dir, 220.0, 0.2)
		if player.has_method("_shake_screen"):
			player.call("_shake_screen", 3.2, 0.16)
	Sfx.play("enemy_strike", 0.75, -2.0)


func _do_bell() -> void:
	for index in bells.size():
		get_tree().create_timer(index * 0.36, false).timeout.connect(_bell_pulse.bind(bells[index], fight_number))
	Sfx.play("danger", 1.05, -4.0)


func _bell_pulse(radius: float, fight: int) -> void:
	if fight != fight_number or dead or not active or not is_instance_valid(player):
		return
	if absf(player.global_position.distance_to(global_position) - radius) <= BELL_BAND:
		player.call("take_damage", bell_damage, true)
		player.call("apply_knockback", (player.global_position - global_position).normalized(), 180.0, 0.18)
		if player.has_method("_shake_screen"):
			player.call("_shake_screen", 3.4, 0.18)
	_spawn_blue_burst(global_position)


func _prepare_curse() -> void:
	curse_targets.clear()
	var center: Vector2 = player.global_position
	var offsets := [Vector2.ZERO, Vector2(-68, -38), Vector2(68, 38), Vector2(0, 76)]
	var count := 4 if phase >= 2 else 3
	for i in count:
		var pos: Vector2 = center + Vector2(offsets[i])
		curse_targets.append(pos)
		var w = Mark.make(self, pos, Mark.ICE, cast_timer)
		w.sector(CURSE_RADIUS)
		warning_nodes.append(w)


func _do_curse() -> void:
	for pos in curse_targets:
		_spawn_blue_burst(pos)
		if player != null and player.global_position.distance_to(pos) <= CURSE_RADIUS:
			player.call("take_damage", curse_damage, true)
			if player.has_method("_shake_screen"):
				player.call("_shake_screen", 2.6, 0.14)
	curse_targets.clear()
	Sfx.play("enemy_strike", 0.8, -4.0)


func _blink_away() -> void:
	cooldowns["blink"] = 6.0
	velocity = Vector2.ZERO
	var away: Vector2 = global_position - player.global_position
	if away.length() <= 1.0:
		away = Vector2.RIGHT
	var target: Vector2 = player.global_position + away.normalized() * 190.0
	target.x = clampf(target.x, ARENA.position.x, ARENA.end.x)
	target.y = clampf(target.y, ARENA.position.y, ARENA.end.y)
	_spawn_smoke(global_position)
	global_position = target
	_spawn_smoke(global_position)
	Sfx.play("dash", 1.0, -6.0)
	decision_timer = 0.5


func _prepare_rays(beam: bool) -> void:
	rays.clear()
	cast_origin = global_position + STAFF_OFFSET * Vector2(-1 if sprite.flip_h else 1, 1)
	var axis := cast_origin.direction_to(aim_point)
	if axis == Vector2.ZERO:
		axis = Vector2.DOWN
	var pairs := (0 if beam else 1) + phase - 1
	for i in range(-pairs, pairs + 1):
		var dir := axis.rotated(deg_to_rad(i * (18.0 if beam else 13.0)))
		rays.append(dir)
		var line = Mark.make(self, cast_origin, Mark.ICE, cast_timer)
		line.lane(cast_origin + dir * (700 if beam else 260), BEAM_WIDTH if beam else 2.0)
		warning_nodes.append(line)


func _warning_rings() -> void:
	bells.assign([76.0, 134.0, 192.0] if phase == 2 else [76.0, 134.0])
	for i in bells.size():
		var ring = Mark.make(self, global_position, Mark.ICE, cast_timer + i * 0.36)
		ring.ring(bells[i], BELL_BAND)
		warning_nodes.append(ring)


func _spawn_ring(radius: float, color: Color, start_scale: float = 0.35) -> Sprite2D:
	var ring := Sprite2D.new()
	ring.texture = SHOCKWAVE
	var base := Vector2(radius * 2.0 / 128.0, radius * 2.0 / 128.0)
	ring.scale = base * start_scale
	ring.modulate = color
	ring.z_index = 20
	_ground_root().add_child(ring)
	ring.global_position = global_position
	ring.set_meta("base_scale", base)
	ring.add_to_group("BossEffects")
	return ring


func _spawn_blue_burst(pos: Vector2) -> void:
	var fx := Sprite2D.new()
	fx.texture = ORB_BURST
	fx.modulate = Color(0.4, 0.78, 1.0, 1.0)
	fx.z_index = 21
	get_parent().add_child(fx)
	fx.global_position = pos
	var t := fx.create_tween()
	t.set_parallel(true)
	t.tween_property(fx, "scale", Vector2(1.7, 1.7), 0.3)
	t.tween_property(fx, "modulate:a", 0.0, 0.35)
	t.chain().tween_callback(fx.queue_free)
	_burst(pos, Color(0.45, 0.78, 1.0, 0.85))


func _burst(pos: Vector2, color: Color) -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = 16
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = true
	p.z_index = 21
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-140, -140, 280, 280)
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 8.0
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 180.0
	mat.initial_velocity_min = 30.0
	mat.initial_velocity_max = 85.0
	mat.gravity = Vector3(0, 55, 0)
	mat.scale_min = 0.08
	mat.scale_max = 0.22
	mat.damping_min = 18.0
	mat.damping_max = 36.0
	mat.color = color
	p.process_material = mat
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	get_parent().add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)


func _spawn_smoke(pos: Vector2) -> void:
	var smoke := Sprite2D.new()
	smoke.texture = FOG
	smoke.modulate = Color(0.45, 0.55, 0.7, 0.7)
	smoke.scale = Vector2(0.7, 0.7)
	smoke.z_index = 1
	get_parent().add_child(smoke)
	smoke.global_position = pos + Vector2(0, -45)
	var t := smoke.create_tween()
	t.set_parallel(true)
	t.tween_property(smoke, "scale", Vector2(1.7, 1.7), 0.45)
	t.tween_property(smoke, "modulate:a", 0.0, 0.5)
	t.chain().tween_callback(smoke.queue_free)


func _ground_root() -> Node:
	var layers := get_node_or_null("../../Layers")
	return layers if layers != null else get_parent()


func _clear_warnings() -> void:
	for node in warning_nodes:
		if is_instance_valid(node):
			node.queue_free()
	warning_nodes.clear()


func _clear_effects() -> void:
	_clear_warnings()
	for node in get_tree().get_nodes_in_group("BossEffects"):
		if is_instance_valid(node):
			node.queue_free()


func _update_idle_animation(delta: float) -> void:
	if state != "idle" and state != "recover":
		return
	cast_timer += delta
	if cast_timer >= 0.8:
		cast_timer = 0.0
		_update_frame(1 if sprite.frame % 6 == 0 else 0)


func _update_frame(frame: int) -> void:
	if sprite != null:
		sprite.frame = (phase - 1) * 6 + clampi(frame, 0, 5)


func take_damage(amount: int) -> void:
	take_damage_from(amount, Vector2.INF)


func take_damage_from(amount: int, _source_pos: Vector2) -> void:
	if dead or not revealed:
		return
	if not active and _player_on_island():
		_activate()
	health = maxi(health - amount, 0)
	Mark.hit(sprite, Mark.ICE)
	_update_ui()
	Global.spawn_damage_number(global_position + Vector2(0, -128), amount)
	sprite.modulate = Color(0.65, 0.82, 1.0)
	var t := create_tween()
	t.tween_property(sprite, "modulate", Color.WHITE, 0.12)
	if phase < 2 and health > 0 and health <= int(max_health * 0.5):
		phase = 2
		_update_frame(sprite.frame % 6)
		Mark.pulse(sprite, Mark.ICE)
		var hud := get_tree().get_first_node_in_group("HUD")
		if hud != null:
			hud.call("show_notice", "第二道钟声 · 莫尔的法术增强", 1.6)
		Sfx.play("danger", 0.7, 0.0)
	if health <= 0:
		_die()


func get_hit_boxes() -> Array:
	var base := global_position
	return [
		{"rect": Rect2(base + Vector2(-22, -120), Vector2(44, 34)), "multiplier": 1.35, "region": "head"},
		{"rect": Rect2(base + Vector2(-34, -86), Vector2(68, 62)), "multiplier": 1.0, "region": "body"},
		{"rect": Rect2(base + Vector2(-26, -24), Vector2(52, 26)), "multiplier": 0.75, "region": "feet"},
	]


func get_hit_info(attacker_pos: Vector2, dir: Vector2, reach: float) -> Dictionary:
	return CombatHit.melee(get_hit_boxes(), attacker_pos, dir, reach)


func hit_test_projectile(point: Vector2, radius: float) -> Dictionary:
	return CombatHit.point(get_hit_boxes(), point, radius)


func is_hit_by_attack(attacker_pos: Vector2, dir: Vector2, reach: float) -> bool:
	return bool(get_hit_info(attacker_pos, dir, reach).get("hit", false))


func _die() -> void:
	if dead:
		return
	dead = true
	active = false
	Global.boss_defeated = true
	Global.enemy_killed.emit()
	QuestSystem.sync_from_flags()
	SaveGame.save_game("白桦林地")
	remove_from_group("Enemies")
	if body_shape != null:
		body_shape.set_deferred("disabled", true)
	_clear_effects()
	_hide_ui()
	_update_frame(5)
	Mark.pulse(sprite, Mark.ICE, true)
	if arena_curtain != null and arena_curtain.has_method("lift"):
		arena_curtain.call("lift")
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null:
		hud.call("show_banner", "灰袍守林人倒下了", "白桦林地的钟声终于停下", 3.0, "victory")
	Sfx.play("boss_death", 1.0, 0.0)
	Music.end_boss()
	died.emit()
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(self, "modulate:a", 0.0, 1.6)
	t.chain().tween_callback(queue_free)


func _on_player_died() -> void:
	if not revealed:
		return
	_reset_fight()


func _reset_fight() -> void:
	if dead:
		return
	fight_number += 1
	sprite.position.y = -60
	Music.end_boss()
	active = false
	state = "idle"
	phase = 1
	health = max_health
	decision_timer = 1.0
	reset_timer = 0.0
	cast_timer = 0.0
	for key in cooldowns:
		cooldowns[key] = 0.0
	global_position = home_position
	_clear_effects()
	_hide_ui()
	_update_frame(0)
	_update_ui()
	if arena_curtain != null and arena_curtain.has_method("lift_immediate"):
		arena_curtain.call("lift_immediate")


# ---------------- boss UI ----------------

func _build_ui() -> void:
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 2
	add_child(ui_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root)
	ui_panel = Panel.new()
	ui_panel.anchor_left = 0.5
	ui_panel.anchor_right = 0.5
	ui_panel.offset_left = -118
	ui_panel.offset_right = 118
	ui_panel.offset_top = 40
	ui_panel.offset_bottom = 55
	ui_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.045, 0.07, 0.94)
	style.border_color = Color(0.3, 0.6, 0.92)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	ui_panel.add_theme_stylebox_override("panel", style)
	root.add_child(ui_panel)
	var name_label := Label.new()
	name_label.text = "灰袍守林人 · 莫尔"
	name_label.position = Vector2(1, 0)
	name_label.size = Vector2(86, 15)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_override("font", ui_font)
	name_label.add_theme_font_size_override("font_size", 9)
	name_label.add_theme_color_override("font_color", Color(0.62, 0.86, 1.0))
	ui_panel.add_child(name_label)
	ui_bar = ProgressBar.new()
	ui_bar.max_value = max_health
	ui_bar.position = Vector2(88, 4)
	ui_bar.value = health
	ui_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.035, 0.06, 0.1, 1.0)
	bg.set_corner_radius_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.18, 0.52, 0.9, 1.0)
	fill.border_color = Color(0.55, 0.9, 1.0)
	fill.set_border_width_all(1)
	fill.set_corner_radius_all(2)
	ui_bar.add_theme_stylebox_override("background", bg)
	ui_bar.add_theme_stylebox_override("fill", fill)
	ui_panel.add_child(ui_bar)
	ui_bar.size = Vector2(143, 7)
	ui_layer.visible = false


func _show_ui() -> void:
	if ui_layer != null:
		ui_layer.visible = true
	if ui_panel != null:
		ui_panel.visible = true
	_update_ui()


func _hide_ui() -> void:
	if ui_layer != null:
		ui_layer.visible = false
	if ui_panel != null:
		ui_panel.visible = false


func _update_ui() -> void:
	if ui_bar != null:
		ui_bar.max_value = max_health
		ui_bar.value = health
