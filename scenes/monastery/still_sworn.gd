extends CharacterBody2D

signal died

const SHEET := preload("res://scenes/visual/assets/actors/roland_guardian.png")
const Mark = preload("res://scenes/boss/guardian_mark.gd")
const ARENA := Rect2(440, 120, 920, 210)
const ARC := 0.63
const SLAM_RADIUS := 32.0
const COUNTER_RADIUS := 84.0
var slam_point := Vector2.ZERO
const CHARGE_WIDTH := 26.0
var phase := 1
var aim := Vector2.LEFT
var charge_hit := false
var charge_time := 0.0
var swing_count := 0
var step_clock := 0.0

@export var max_health := 540
@export var move_speed := 42.0
@export var slash_damage := 2
@export var charge_damage := 2
@export var counter_damage := 1
@export var slash_radius := 88.0
@export var slam_cooldown := 1.95
@export var charge_cooldown := 2.0
@export var shield_cooldown_time := 6.5

var health := 540
var active := false
var dead := false
var player: Node2D
var sprite: Sprite2D
var body_shape: CollisionShape2D
var facing_right := true
var state := "idle"
var skill := ""
var cast_timer := 0.0
var recover_timer := 0.0
var attack_cd := 1.2
var shield_cd := 3.0
var shielded := false
var shield_timer := 0.0
var shield_weakened := false
var start_position := Vector2.ZERO
var warning: Node2D
var ui_layer: CanvasLayer
var ui_panel: Panel
var ui_bar: ProgressBar
var ui_font: SystemFont
var charge_target := Vector2.ZERO


func _ready() -> void:
	add_to_group("Enemies")
	# 放到玩家碰撞掩码之外的层，玩家不会被 Boss 身体挡住；Boss 仍只和墙体碰撞。
	collision_layer = 8
	collision_mask = 1
	start_position = global_position
	player = get_tree().get_first_node_in_group("Player")
	_build_visual()
	_build_ui()
	health = max_health
	_update_ui()


func _build_visual() -> void:
	sprite = Sprite2D.new()
	sprite.texture = SHEET
	sprite.hframes = 6
	sprite.vframes = 2
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(0, -60)
	sprite.z_index = 4
	add_child(sprite)
	body_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40, 34)
	body_shape.shape = rect
	body_shape.position = Vector2(0, -17)
	add_child(body_shape)
	_update_frame(0)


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
	style.bg_color = Color(0.055, 0.045, 0.04, 0.94)
	style.border_color = Color(0.62, 0.48, 0.25)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	ui_panel.add_theme_stylebox_override("panel", style)
	root.add_child(ui_panel)
	var name_label := Label.new()
	name_label.text = "失誓骑士 · 罗兰"
	name_label.position = Vector2(1, 0)
	name_label.size = Vector2(86, 15)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_override("font", ui_font)
	name_label.add_theme_font_size_override("font_size", 9)
	name_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.48))
	ui_panel.add_child(name_label)
	ui_bar = ProgressBar.new()
	ui_bar.position = Vector2(88, 4)
	ui_bar.max_value = max_health
	ui_bar.value = max_health
	ui_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.08, 0.06, 1.0)
	bg.set_corner_radius_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.62, 0.18, 0.12, 1.0)
	fill.border_color = Color(0.95, 0.55, 0.22)
	fill.set_border_width_all(1)
	fill.set_corner_radius_all(2)
	ui_bar.add_theme_stylebox_override("background", bg)
	ui_bar.add_theme_stylebox_override("fill", fill)
	ui_panel.add_child(ui_bar)
	ui_bar.size = Vector2(143, 7)
	ui_panel.visible = false


func activate() -> void:
	if active or dead:
		return
	active = true
	state = "idle"
	attack_cd = 1.0
	shield_cd = 3.0
	ui_panel.visible = true
	Sfx.play("danger", 0.6, 0.0)
	Music.play_boss("boss_level")


func apply_shield_weakness() -> void:
	if shield_weakened:
		return
	shield_weakened = true
	shield_cooldown_time = 13.0


func reset_fight() -> void:
	if dead:
		return
	Music.end_boss()
	active = false
	state = "idle"
	health = max_health
	shielded = false
	shield_timer = 0.0
	cast_timer = 0.0
	recover_timer = 0.0
	attack_cd = 1.0
	shield_cd = 3.0
	phase = 1
	swing_count = 0
	sprite.modulate = Color.WHITE
	velocity = Vector2.ZERO
	global_position = start_position
	_clear_warnings()
	ui_panel.visible = false
	_update_frame(0)
	_update_ui()


func _physics_process(delta: float) -> void:
	if dead:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
	if player == null or bool(player.get("dead")):
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if not active:
		velocity = Vector2.ZERO
		_update_frame(0)
		move_and_slide()
		return

	attack_cd = maxf(0.0, attack_cd - delta)
	shield_cd = maxf(0.0, shield_cd - delta)
	var to_player := player.global_position - global_position
	if state == "idle":
		facing_right = to_player.x >= 0.0
	step_clock += delta
	velocity = Vector2.ZERO
	match state:
		"idle":
			var distance := to_player.length()
			if distance > 72:
				velocity = to_player.normalized() * move_speed
			elif distance < 44:
				velocity = -to_player.normalized() * move_speed * 0.7
			else:
				velocity = to_player.normalized().orthogonal() * sin(step_clock * 3.0) * 20.0
			_update_frame(int(step_clock * 5) % 2)
			if attack_cd <= 0.0:
				_choose_attack(distance)
		"windup":
			cast_timer -= delta
			if skill == "follow" and cast_timer < 0.47:
				_update_frame(2)
			if cast_timer <= 0.0:
				_execute_skill()
		"charge":
			var previous := global_position
			charge_time += delta
			var wall := move_and_collide((charge_target - previous).limit_length(540.0 * delta))
			var closest := Geometry2D.get_closest_point_to_segment(player.global_position, previous, global_position)
			if not charge_hit and closest.distance_to(player.global_position) <= CHARGE_WIDTH:
				charge_hit = true
				_strike(charge_damage, aim)
			if wall or global_position.distance_to(charge_target) < 0.5 or charge_time >= 0.4:
				_recover(charge_cooldown)
		"recover":
			recover_timer -= delta
			if recover_timer < 0.45:
				_update_frame(0)
			if recover_timer <= 0.0:
				state = "idle"
		"shield":
			shield_timer -= delta
			if shield_timer <= 0.0:
				shielded = false
				sprite.modulate = Color.WHITE
				if not shield_weakened and to_player.length() <= COUNTER_RADIUS and absf(aim.angle_to(to_player)) <= ARC:
					_strike(counter_damage, to_player.normalized())
				_update_frame(3)
				_recover(1.25)
	move_and_slide()


func _choose_attack(distance: float) -> void:
	if shield_cd <= 0.0 and distance <= 112.0:
		_start_shield()
	elif distance <= slash_radius:
		swing_count += 1
		if swing_count % 3 == 0:
			slam_point = player.global_position
			_prepare("slam", 0.92)
			warning.call("sector", SLAM_RADIUS)
		else:
			_start_slash()
	elif distance <= 216.0:
		_start_charge()


func _start_shield() -> void:
	state = "shield"
	velocity = Vector2.ZERO
	shielded = true
	shield_timer = 0.45 if shield_weakened else 1.1
	shield_cd = shield_cooldown_time
	sprite.modulate = Color(0.65, 0.8, 1.0)
	if not shield_weakened:
		aim = global_position.direction_to(player.global_position)
		if aim == Vector2.ZERO:
			aim = Vector2.LEFT
		warning = Mark.make(self, global_position, Mark.GOLD, shield_timer)
		warning.call("sector", COUNTER_RADIUS, aim, ARC)
	Sfx.play("warn", 0.8, -3.0)
	_update_frame(4)


func _prepare(id: String, seconds: float) -> void:
	state = "windup"
	skill = id
	velocity = Vector2.ZERO
	cast_timer = seconds
	aim = global_position.direction_to(player.global_position)
	if aim == Vector2.ZERO:
		aim = Vector2.LEFT
	facing_right = aim.x >= 0
	warning = Mark.make(self, slam_point if id == "slam" else global_position, Mark.GOLD, seconds)
	_update_frame(4 if id == "charge" else 2)
	Sfx.play("boss_warn", 1.0, -8.0)


func _start_slash() -> void:
	_prepare("slash", 0.72)
	warning.call("sector", slash_radius, aim, ARC)


func _start_charge() -> void:
	_prepare("charge", 0.82)
	var travel := minf(190, global_position.distance_to(player.global_position) + 44)
	charge_target = (global_position + aim * travel).clamp(ARENA.position, ARENA.end)
	if charge_target.distance_to(global_position) < 1:
		warning.queue_free()
		_start_slash()
		return
	warning.call("lane", charge_target, CHARGE_WIDTH)


func _execute_skill() -> void:
	var offset := player.global_position - global_position
	_update_frame(3)
	if skill == "charge":
		state = "charge"
		charge_hit = false
		charge_time = 0.0
		Sfx.play("enemy_strike", 0.8, -2.0)
		return
	if skill == "slam":
		if player.global_position.distance_to(slam_point) <= SLAM_RADIUS:
			_strike(slash_damage, offset.normalized())
		Sfx.play("enemy_strike", 0.75, -2.0)
	else:
		var combo := skill == "slash" and phase == 2 and swing_count % 3 == 1
		if offset.length() <= slash_radius and absf(aim.angle_to(offset)) <= ARC:
			_strike(1 if combo or skill == "follow" else slash_damage, aim)
		Sfx.play("sword", 0.9, -3.0)
		if combo:
			_prepare("follow", 0.68)
			warning.call("sector", slash_radius, aim, ARC)
			_update_frame(3)
			return
	_recover(slam_cooldown)


func _strike(amount: int, direction: Vector2) -> void:
	player.call("take_damage", amount, true)
	player.call("apply_knockback", direction, 210.0, 0.2)


func _recover(cooldown: float) -> void:
	state = "recover"
	recover_timer = 0.75
	attack_cd = cooldown - (0.22 if phase == 2 else 0.0)


func _clear_warnings() -> void:
	if is_instance_valid(warning):
		warning.queue_free()
	warning = null


func _update_frame(column: int) -> void:
	sprite.flip_h = facing_right
	sprite.frame = (phase - 1) * 6 + column

func get_hit_boxes() -> Array:
	var base := global_position
	return [
		{"rect": Rect2(base + Vector2(-42, -112), Vector2(84, 38)), "multiplier": 1.35, "region": "head"},
		{"rect": Rect2(base + Vector2(-52, -74), Vector2(104, 50)), "multiplier": 1.0, "region": "body"},
		{"rect": Rect2(base + Vector2(-44, -24), Vector2(88, 25)), "multiplier": 0.75, "region": "feet"},
	]


func get_hit_info(attacker_pos: Vector2, dir: Vector2, reach: float) -> Dictionary:
	return CombatHit.melee(get_hit_boxes(), attacker_pos, dir, reach)


func hit_test_projectile(point: Vector2, radius: float) -> Dictionary:
	return CombatHit.point(get_hit_boxes(), point, radius)


func is_hit_by_attack(attacker_pos: Vector2, dir: Vector2, reach: float) -> bool:
	return bool(get_hit_info(attacker_pos, dir, reach).get("hit", false))


func take_damage(amount: int) -> void:
	take_damage_from(amount, Vector2.INF)


func take_damage_from(amount: int, _source_pos: Vector2) -> void:
	if dead:
		return
	if not active:
		activate()
	var applied := 1 if shielded else amount
	health = maxi(health - applied, 0)
	Mark.hit(sprite, Mark.ICE if shielded else Mark.GOLD)
	if phase == 1 and health > 0 and health <= max_health / 2:
		phase = 2
		_update_frame(sprite.frame % 6)
		Mark.pulse(sprite, Mark.GOLD)
		Sfx.play("danger", 0.7, 0.0)
	_update_ui()
	Global.spawn_damage_number(global_position + Vector2(0, -120), applied)
	var tint := Color(0.65, 0.8, 1.0) if shielded else Color.WHITE
	sprite.modulate = tint
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", tint, 0.12)
	if health <= 0:
		_die()


func _update_ui() -> void:
	if ui_bar != null:
		ui_bar.max_value = max_health
		ui_bar.value = health


func _die() -> void:
	if dead:
		return
	dead = true
	active = false
	shielded = false
	_clear_warnings()
	remove_from_group("Enemies")
	if body_shape != null:
		body_shape.set_deferred("disabled", true)
	if ui_panel != null:
		ui_panel.visible = false
	died.emit()
	Mark.pulse(sprite, Mark.GOLD, true)
	Sfx.play("boss_death", 1.0, 0.0)
	Music.end_boss()
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.9)
	tween.tween_property(sprite, "rotation", 0.15, 0.9)
	tween.chain().tween_callback(queue_free)
