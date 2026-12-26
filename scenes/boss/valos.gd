extends "res://scenes/boss/boss.gd"

const ASCENDANT := preload("res://scenes/visual/assets/valos/valos_ascendant.png")
const SHATTERED := preload("res://scenes/visual/assets/valos/valos_shattered.png")
const AirAttack := preload("res://scenes/boss/valos_air_attack.gd")
const AWAKEN_TIME := 2.5
const TRACK_TIME := 0.8
const SWEEP_TIME := 0.72
const BOSS_NAME := "赤冠之龙 · 瓦洛斯"

@export_group("Phase 2")
@export_range(0.4, 1.5) var takeoff_duration := 0.8
@export_range(30, 90) var flight_height := 54.0
@export_range(3, 8) var meteor_count := 5
@export_range(1, 4) var meteor_damage := 2
@export_range(1, 4) var breath_damage := 3
@export_range(350, 900) var dive_speed := 650.0
@export_range(0.4, 1.2) var dive_warning_time := 0.64
@export_range(35, 65) var landing_radius := 52.0
@export_range(3, 8) var landing_stun_time := 5.0

var quest_phase := 0
var airborne := false
var broken := false
var cycle := 0
var flight_clock := 0.0
var takeoff_point := Vector2.ZERO
var title: Label
var air := AirAttack.new()
@onready var wings: Sprite2D = $Flight
@onready var sealed_sheet: Texture2D = $Sprite.texture
@onready var home := global_position
@onready var base_speed := move_speed
@onready var ground_layer := collision_layer


func _ready() -> void:
	air.name = "AirAttack"
	air.top_level = true
	air.z_index = 5
	air.hide()
	add_child(air)
	if Global.valos_defeated:
		queue_free()
		return
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("Enemies")
	player = get_tree().get_first_node_in_group("Player")
	arena_curtain = get_parent().get_node_or_null("ArenaCurtain")
	total_segments = 5
	current_segment = 0
	health = max_health
	reset_on_leave = false
	move_bounds = Rect2(282, 1046, 490, 364)
	_build_ui(BOSS_NAME, [], 5, 2, [2, 2, 1])
	title = ui_panel.status
	_hide_glows()
	_set_frame(F_IDLE_A)
	if player != null and not player_connected:
		player.died.connect(_on_player_died)
		player_connected = true


func _player_on_island() -> bool:
	if player == null:
		return false
	var p: Vector2 = player.global_position
	return p.x > 219.0 and p.x < 821.0 and p.y > 976.0 and p.y < 1459.0


func _activate() -> void:
	# FinalIsland creates its player after the boss enters the tree.
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
		if player == null:
			return
		if not player.died.is_connected(_on_player_died):
			player.died.connect(_on_player_died)
		player_connected = true
	super._activate()
	if active and quest_phase < 1:
		quest_phase = 1
		if QuestSystem.final_boss_phase < 1:
			QuestSystem.notify_final_boss_phase(1)
		var hud := get_tree().get_first_node_in_group("HUD")
		if hud != null:
			hud.call("show_banner", "赤冠之龙 · 瓦洛斯", "第一阶段 · 赤冠苏醒", 2.4, "boss")


func _physics_process(delta: float) -> void:
	if dead or (is_instance_valid(player) and player.get("dead") == true):
		return
	if active and quest_phase == 2 and not airborne and collision_layer == 0:
		_restore_body_if_clear()
	if not active or quest_phase < 2 or (broken and state != "grounded"):
		super._physics_process(delta)
		return
	air.elapsed += delta
	flight_clock += delta
	match state:
		"awaken":
			_set_frame(F_CLAW_SLAM if air.elapsed < 1.0 else F_CLAW_UP)
			if air.elapsed >= AWAKEN_TIME:
				_takeoff()
		"takeoff", "rain", "breath":
			_fly(delta)
		"tracking", "locked", "dive":
			_dive(delta)
		"grounded":
			air.progress = minf(air.elapsed / landing_stun_time, 1.0)
			if air.progress >= 1.0:
				if broken:
					_resume_ground_ai()
				else:
					_change("sweep", "焚翼横扫")
					_set_frame(F_CLAW_UP)
					Sfx.play("boss_warn", 1.0, -8.0)
		"sweep":
			air.progress = minf(air.elapsed / SWEEP_TIME, 1.0)
			if air.progress >= 1.0:
				_sweep()
	if active:
		air.queue_redraw()
		queue_redraw()


func get_hit_boxes() -> Array:
	if airborne or dead:
		return []
	var boxes := super.get_hit_boxes()
	if state == "grounded":
		for box in boxes:
			if box.region == "feet":
				box.multiplier = 1.0
	return boxes


func take_damage(amount: int) -> void:
	if dead or airborne or amount <= 0:
		return
	if not active:
		_activate()
		if not active:
			return
	summon_count = SUMMON_THRESHOLDS.size()
	health = maxi(health - amount, 0)
	_update_ui()
	Global.spawn_damage_number(global_position + Vector2(randf_range(-10.0, 10.0), -160.0), amount)
	if health <= 0:
		if current_segment < total_segments - 1:
			current_segment += 1
			health = max_health
			_advance_valos_segment()
			return
		current_segment = total_segments - 1
		_die()
		return
	sprite.modulate = Color(1.0, 0.55, 0.55)
	var t := create_tween()
	t.tween_property(sprite, "modulate", Color.WHITE, 0.15)


func _advance_valos_segment() -> void:
	if current_segment == 2 and quest_phase < 2:
		_awaken()
		_update_ui()
		return
	if current_segment == 4:
		_enter_phase_three()
		return
	_set_frame(F_IDLE_A)
	_update_ui()


func _summon_cubs() -> void:
	if health > int(max_health * SUMMON_THRESHOLDS[1]):
		super._summon_cubs()


func _change(next: String, caption: String) -> void:
	state = next
	air.begin(next)
	title.text = caption


func _set_airborne(value: bool) -> void:
	airborne = value
	# Skill targeting also uses Enemies directly, without consulting hit boxes.
	if value and is_in_group("Enemies"):
		remove_from_group("Enemies")
		add_to_group("AirborneBoss")
	elif not value and is_in_group("AirborneBoss"):
		remove_from_group("AirborneBoss")
		add_to_group("Enemies")
	collision_layer = 0 if value else ground_layer
	ui_panel.set_fill_color(Color("83788d") if value else Color("e85425"))
	queue_redraw()


func _awaken() -> void:
	quest_phase = 2
	velocity = Vector2.ZERO
	moving = false
	skill = ""
	pose_col = -1
	pose_timer = 0.0
	_clear_warnings()
	_clear_summons()
	_clear_effects()
	_hide_glows()
	root_targets.clear()
	direction_row = ROW_FRONT
	sprite.texture = ASCENDANT
	_set_frame(F_CLAW_SLAM)
	_set_airborne(true)
	_change("awaken", "赤冠焚天")
	if QuestSystem.final_boss_phase < 2:
		QuestSystem.notify_final_boss_phase(2)
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null:
		hud.call("show_banner", BOSS_NAME, "第二阶段 · 赤冠焚天", 1.8, "boss")
	Sfx.play("danger", 0.8, -3.0)


func _takeoff() -> void:
	cycle += 1
	takeoff_point = global_position
	flight_clock = 0.0
	_set_airborne(true)
	_change("takeoff", "升空")
	sprite.hide()
	wings.show()
	_pose_flight(0.0)
	_spawn_impact(global_position)


func _pose_flight(height: float) -> void:
	wings.frame = int(flight_clock * 12.0) % 8
	wings.scale = Vector2.ONE * lerpf(1.0, 0.5, height)
	wings.position.y = roundf(-84.0 * wings.scale.y - (flight_height + 4.0 * sin(9.4 * flight_clock)) * height)


func _fly(delta: float) -> void:
	var pos: Vector2 = player.global_position
	var side := 1.0 if cycle % 2 == 1 else -1.0
	var perch := pos + Vector2(135 * side, 72)
	if state == "takeoff":
		var t := smoothstep(0, takeoff_duration, air.elapsed)
		global_position = takeoff_point.lerp(perch, t)
		_pose_flight(t)
		if t >= 1.0:
			if cycle % 2 == 1:
				_change("rain", "末日火雨")
			else:
				_change("breath", "焚天龙息")
				air.axis = Vector2.RIGHT if cycle % 4 == 2 else Vector2.DOWN
				air.origin = pos - air.axis * AirAttack.BREATH_LENGTH * 0.5
				Sfx.play("boss_warn", 1.0, -8.0)
		return
	_pose_flight(1.0)
	var finished := false
	if state == "rain":
		perch.x += sin(air.elapsed * 2.0) * 38.0
		if air.tick_rain(pos, meteor_count):
			player.take_damage(meteor_damage, true)
		finished = air.elapsed >= (meteor_count - 1) * AirAttack.DROP_INTERVAL + AirAttack.DROP_WARNING + 0.4
	else:
		if air.elapsed >= AirAttack.BREATH_WARNING - 0.55:
			perch = air.breath_tip() + Vector2(0, 38)
		if air.tick_breath(pos):
			player.take_damage(breath_damage, true)
		finished = air.elapsed >= AirAttack.BREATH_WARNING + AirAttack.BREATH_TRAVEL + AirAttack.BREATH_LINGER
	# Receiving damage can synchronously emit player.died and reset the fight.
	if not active:
		return
	global_position = global_position.move_toward(perch, delta * (900 if state == "breath" else 350))
	if finished:
		_change("tracking", "赤冠俯冲")
		air.radius = landing_radius
		air.target = pos
		air.origin = global_position


func _dive(delta: float) -> void:
	if state == "tracking":
		var pos: Vector2 = player.global_position
		var side := 1 if cycle % 2 else -1
		global_position = global_position.move_toward(pos + Vector2(side * 186, 75), 1250 * delta)
		air.origin = global_position
		air.target = pos
		if air.elapsed >= TRACK_TIME:
			air.target = _landing_point(pos)
			_change("locked", "俯冲锁定")
			Sfx.play("warn")
	elif state == "locked":
		air.progress = minf(air.elapsed / dive_warning_time, 1.0)
		if air.progress >= 1.0:
			_change("dive", "赤冠俯冲")
	else:
		var prev := global_position
		global_position = prev.move_toward(air.target, dive_speed * delta)
		var remaining := global_position.distance_to(air.target)
		var height := remaining / maxf(1, air.origin.distance_to(air.target))
		air.progress = 1.0
		_pose_flight(height)
		var pos: Vector2 = player.global_position
		var closest := Geometry2D.get_closest_point_to_segment(pos, prev, global_position)
		if not air.hit and (closest.distance_to(pos) <= AirAttack.DIVE_HALF_WIDTH or (remaining == 0 and pos.distance_to(air.target) <= landing_radius)):
			air.hit = true
			player.take_damage(slam_damage, true)
		if active and remaining == 0:
			_land()
		return
	_pose_flight(1.0)


func _landing_point(pos: Vector2) -> Vector2:
	var arena := get_tree().current_scene
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = body_shape.shape
	query.collision_mask = collision_mask
	query.margin = 3.0
	var world := get_world_2d().direct_space_state
	for distance in range(0, 241, 16):
		for n in (1 if distance == 0 else 16):
			var point := (pos + Vector2.UP.rotated(n * TAU / 16) * distance).round()
			if arena.has_method("contains_landing"):
				if not arena.contains_landing(point):
					continue
			elif not move_bounds.has_point(point):
				continue
			query.transform = Transform2D(0, point + body_shape.position)
			if not world.intersect_shape(query, 1).is_empty():
				continue
			if distance > 0 and not world.intersect_ray(PhysicsRayQueryParameters2D.create(pos, point, collision_mask)).is_empty():
				continue
			return point
	return takeoff_point


func _land() -> void:
	wings.hide()
	sprite.show()
	_set_airborne(false)
	_restore_body_if_clear()
	direction_row = ROW_FRONT
	_set_frame(F_CLAW_SLAM)
	_change("grounded", "虚弱")
	_spawn_impact(global_position)
	Sfx.play("enemy_strike", 0.8, -2.0)


func _restore_body_if_clear() -> void:
	# A missed dodge must not pin the player between the landing body and a pillar.
	var touching := body_shape.shape.get_rect().grow(10).has_point(body_shape.to_local(player.global_position))
	collision_layer = 0 if touching else ground_layer


func _sweep() -> void:
	var diff: Vector2 = player.global_position - global_position
	if diff.length() <= AirAttack.SWEEP_RADIUS:
		player.take_damage(slam_damage, true)
		if not active:
			return
		player.apply_knockback(diff, 155.0, 0.15)
	Sfx.play("enemy_strike", 1.0, -3.0)
	_takeoff()


func _enter_phase_three() -> void:
	quest_phase = 3
	broken = true
	velocity = Vector2.ZERO
	moving = false
	skill = ""
	pose_col = -1
	pose_timer = 0.0
	_clear_warnings()
	_clear_effects()
	_clear_summons()
	air.begin("")
	wings.hide()
	sprite.show()
	_set_airborne(false)
	sprite.texture = SHATTERED
	move_speed = base_speed * 1.2
	var arena := get_tree().current_scene
	if arena != null and arena.has_method("contains_landing"):
		# The original patrol rectangle covers only the altar, not the full shore.
		move_bounds = Rect2(0, 860, 1080, 700)
	direction_row = ROW_FRONT
	state = "idle"
	decision_timer = 0.55
	title.text = "第三阶段"
	_set_frame(F_IDLE_A)
	_update_ui()
	_fx_burst(global_position + Vector2.UP * 100, Color.ORANGE, true, 24)
	_shake(3.5, 0.2)
	if QuestSystem.final_boss_phase < 3:
		QuestSystem.notify_final_boss_phase(3)
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null:
		hud.call("show_banner", BOSS_NAME, "第三阶段 · 断翼残王", 1.8, "boss")
	Sfx.play("danger", 0.7, -3.0)


func _resume_ground_ai() -> void:
	air.begin("")
	title.text = "断翼残王"
	state = "idle"
	decision_timer = 0.55
	_set_frame(F_IDLE_A)


func _execute_skill() -> void:
	var used := skill
	super._execute_skill()
	if broken and active:
		cooldowns[used] *= 0.85


func _draw() -> void:
	if not airborne or not wings.visible:
		return
	var span := 1.0 + 0.16 * sin(flight_clock * 9.4)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(span, 1))
	draw_colored_polygon(PackedVector2Array([Vector2(-64, 2), Vector2(-45, -12), Vector2(-16, -6), Vector2(0, -12), Vector2(16, -6), Vector2(45, -12), Vector2(64, 2), Vector2(35, 0), Vector2(15, 6), Vector2(0, 16), Vector2(-15, 6), Vector2(-35, 0)]), Color(0.07, 0.025, 0.09, 0.65))


func _reset_fight() -> void:
	super._reset_fight()
	if not dead:
		_set_airborne(false)
		air.begin("")
		wings.hide()
		sprite.show()
		quest_phase = 0
		cycle = 0
		broken = false
		global_position = home
		move_speed = base_speed
		move_bounds = Rect2(282, 1046, 490, 364)
		title.text = "第一阶段"
		ui_panel.set_fill_color(BossMeter.RED)
		_update_ui()
		sprite.texture = sealed_sheet
		_set_frame(F_IDLE_A)


func _die() -> void:
	if dead:
		return
	dead = true
	Global.record_defeat()
	air.begin("")
	active = false
	state = "dying"
	remove_from_group("Enemies")
	_clear_warnings()
	_clear_effects()
	_clear_summons()
	_hide_ui()
	velocity = Vector2.ZERO
	health = 0
	Global.enemy_killed.emit()
	QuestSystem.notify_final_boss_defeated()
	Sfx.play("danger", 0.35, 0.0)
	Sfx.play("boss_death", 1.0, 0.0)
	for glow in [glow1, glow2, glow3]:
		glow.visible = true
		glow.modulate.a = 1.0
	death_fog.emitting = true
	var ending := preload("res://scenes/ui/journey_ending.tscn").instantiate()
	ending.connect("explore_requested", Global.return_to_white_deer_town, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	get_tree().current_scene.add_child(ending)
