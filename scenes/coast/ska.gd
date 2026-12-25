extends CharacterBody2D

signal died
signal phase_changed(phase: int)

const SHEET := preload("res://scenes/visual/assets/actors/ska_guardian.png")
const Mark = preload("res://scenes/boss/guardian_mark.gd")
const LAVA_POOL_SCENE: PackedScene = preload("res://scenes/coast/lava_pool.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/prologue/prologue_projectile.tscn")
# 统一 Boss 体型：斯卡可见高度约 108px（宽约 136px），内容底边贴地。
const CLAW_RADIUS := 98.0
const CLAW_ARC := 0.48
const POUNCE_WIDTH := 42.0

@export var max_health := 540
@export var move_speed := 44.0
@export var claw_damage := 2
@export var charge_damage := 1
@export var fire_damage := 1
@export var pool_damage := 1

var health := 540
var base_move_speed := 44.0
var phase := 1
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
var marks: Array[Node2D] = []
var hazards: Array[Node2D] = []
var fire_rays: Array[Vector2] = []
var pools: Array[Vector2] = []
var mouth := Vector2.ZERO
var landing := Vector2.ZERO
var step_clock := 0.0
var attack_number := 0
var attack_cd := 1.4
var charge_dir := Vector2.ZERO
var charge_hit := false
var charge_time := 0.0
var start_position := Vector2.ZERO
var phase_two_done := false
var ui_layer: CanvasLayer
var ui_panel: Panel
var ui_bar: ProgressBar
var ui_font: SystemFont

const ARENA_CENTER := Vector2(2030, 700)
const ARENA_SAFE_RADIUS := 190.0


func _ready() -> void:
	add_to_group("Enemies")
	collision_layer = 4
	collision_mask = 3
	start_position = global_position
	base_move_speed = move_speed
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
	sprite.z_index = 5
	add_child(sprite)
	body_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(72, 42)
	body_shape.shape = rect
	body_shape.position = Vector2(0, -21)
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
	style.bg_color = Color(0.055, 0.04, 0.035, 0.94)
	style.border_color = Color(0.7, 0.38, 0.18)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	ui_panel.add_theme_stylebox_override("panel", style)
	root.add_child(ui_panel)
	var name_label := Label.new()
	name_label.text = "赤烬龙裔 · 斯卡"
	name_label.position = Vector2(1, 0)
	name_label.size = Vector2(86, 15)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_override("font", ui_font)
	name_label.add_theme_font_size_override("font_size", 9)
	name_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.38))
	ui_panel.add_child(name_label)
	ui_bar = ProgressBar.new()
	ui_bar.position = Vector2(88, 4)
	ui_bar.max_value = max_health
	ui_bar.value = max_health
	ui_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.06, 0.04, 1.0)
	bg.set_corner_radius_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.78, 0.22, 0.08, 1.0)
	fill.border_color = Color(1.0, 0.6, 0.2)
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
	attack_cd = 1.4
	ui_panel.visible = true
	Sfx.play("danger", 0.55, 0.0)
	Music.play_boss("boss_level")


func reset_fight() -> void:
	if dead:
		return
	Music.end_boss()
	active = false
	state = "idle"
	health = max_health
	phase = 1
	phase_two_done = false
	move_speed = base_move_speed
	cast_timer = 0.0
	recover_timer = 0.0
	attack_cd = 1.4
	attack_number = 0
	skill = ""
	velocity = Vector2.ZERO
	ui_bar.get_theme_stylebox("fill").bg_color = Color(0.78, 0.22, 0.08)
	global_position = start_position
	_clear_warnings()
	ui_panel.visible = false
	sprite.modulate = Color.WHITE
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
	var to_player: Vector2 = player.global_position - global_position
	if state == "idle":
		facing_right = to_player.x >= 0.0
	step_clock += delta
	velocity = Vector2.ZERO
	match state:
		"idle":
			if to_player.length() > 138.0:
				velocity = to_player.normalized() * move_speed
			elif to_player.length() < 62:
				velocity = -to_player.normalized() * move_speed * 0.7
			_update_frame(int(step_clock * 4) % 2)
			if attack_cd <= 0.0:
				_choose_attack(to_player.length())
		"windup":
			cast_timer -= delta
			if cast_timer <= 0.0:
				_execute_skill()
		"charge":
			var prev := global_position
			charge_time += delta
			var wall := move_and_collide((landing - prev).limit_length(delta * 465.0))
			sprite.position.y = -60 - roundf(10.0 * sin(PI * minf(1, charge_time / 0.38)))
			var contact := Geometry2D.get_closest_point_to_segment(player.global_position, prev, global_position)
			if not charge_hit and contact.distance_to(player.global_position) <= POUNCE_WIDTH:
				charge_hit = true
				player.call("take_damage", charge_damage, true)
				player.call("apply_knockback", charge_dir, 240.0, 0.22)
			if wall or global_position.distance_to(landing) < 0.5 or charge_time >= 0.4:
				_recover()
		"recover":
			recover_timer -= delta
			if recover_timer < 0.45:
				_update_frame(0)
			if recover_timer <= 0.0:
				state = "idle"
	move_and_slide()
	global_position = ARENA_CENTER + (global_position - ARENA_CENTER).limit_length(ARENA_SAFE_RADIUS - 24.0)


func _choose_attack(distance: float) -> void:
	attack_number += 1
	if phase == 2 and attack_number % 4 == 0:
		_start_pools()
	elif distance <= CLAW_RADIUS and skill != "claw":
		_start_claw()
	elif skill != "charge" and (distance > 160.0 or skill == "fire" or phase == 2):
		_start_charge()
	else:
		_start_fire()


func _prepare(id: String, duration: float, pose: int) -> void:
	velocity = Vector2.ZERO
	state = "windup"
	skill = id
	cast_timer = duration
	charge_dir = global_position.direction_to(player.global_position)
	if charge_dir == Vector2.ZERO:
		charge_dir = Vector2.LEFT
	facing_right = charge_dir.x >= 0
	_update_frame(pose)
	marks.clear()
	hazards = hazards.filter(is_instance_valid)
	Sfx.play("boss_warn", 1.0, -7.0)


func _start_claw() -> void:
	_prepare("claw", 0.8, 4)
	var swipe = Mark.make(self, global_position, Mark.FIRE, cast_timer)
	swipe.sector(CLAW_RADIUS, charge_dir, CLAW_ARC)
	marks.append(swipe)


func _start_fire() -> void:
	_prepare("fire", 0.84, 2)
	mouth = global_position + Vector2(51 if facing_right else -51, -52)
	var axis := mouth.direction_to(player.global_position + Vector2(0, -12))
	if axis == Vector2.ZERO:
		axis = charge_dir
	fire_rays.clear()
	for i in range(-phase, phase + 1):
		var ray := axis.rotated(i * 0.23)
		fire_rays.append(ray)
		var path = Mark.make(self, mouth, Mark.FIRE, cast_timer)
		path.lane(mouth + ray * 265, 2.0)
		marks.append(path)


func _start_charge() -> void:
	_prepare("charge", 0.84, 4)
	var reach := 178.0 if phase == 2 else 140.0
	var target := global_position + charge_dir * minf(reach, global_position.distance_to(player.global_position) + 30)
	landing = ARENA_CENTER + (target - ARENA_CENTER).limit_length(ARENA_SAFE_RADIUS - 24.0)
	if landing.distance_to(global_position) < 8:
		_start_fire()
		return
	var path = Mark.make(self, global_position, Mark.FIRE, cast_timer)
	path.lane(landing, POUNCE_WIDTH)
	marks.append(path)


func _start_pools() -> void:
	_prepare("pools", 0.95, 2)
	pools.clear()
	for offset in [0, -72, 72]:
		var target: Vector2 = player.global_position + charge_dir.orthogonal() * offset
		var pos: Vector2 = ARENA_CENTER + (target - ARENA_CENTER).limit_length(ARENA_SAFE_RADIUS - 24)
		if pools.size() > 0 and pos.distance_to(pools[0]) < 54:
			continue
		pools.append(pos)
		var mark = Mark.make(self, pos, Mark.FIRE, cast_timer)
		mark.sector(29.0)
		marks.append(mark)


func _execute_skill() -> void:
	var offset := player.global_position - global_position
	_update_frame(3)
	match skill:
		"claw":
			if offset.length() <= CLAW_RADIUS and absf(charge_dir.angle_to(offset)) <= CLAW_ARC:
				player.call("take_damage", claw_damage, true)
				player.call("apply_knockback", charge_dir, 220.0, 0.2)
			Sfx.play("sword", 0.8, -2.0)
		"charge":
			charge_hit = false
			charge_time = 0.0
			state = "charge"
			Sfx.play("enemy_strike", 0.7, -2.0)
			return
		"fire":
			_update_frame(2)
			for ray in fire_rays:
				var projectile := PROJECTILE_SCENE.instantiate() as Node2D
				get_parent().add_child(projectile)
				projectile.global_position = mouth
				projectile.call("setup_enemy_target", ray, 165.0, fire_damage, mouth + ray * 265)
				projectile.set("projectile_color", Color(1.0, 0.38, 0.08))
				hazards.append(projectile)
			Sfx.play("enemy_strike", 0.7, -2.0)
		"pools":
			for pos in pools:
				var pool := LAVA_POOL_SCENE.instantiate() as Node2D
				get_parent().add_child(pool)
				pool.global_position = pos
				pool.call("setup", 29.0, pool_damage, 0.1, 2.65)
				hazards.append(pool)
			Sfx.play("danger", 0.8, -8.0)
	_recover()


func _recover() -> void:
	sprite.position.y = -60
	state = "recover"
	recover_timer = 0.75
	attack_cd = 1.82 if phase == 2 else 2.0


func _clear_warnings() -> void:
	sprite.position.y = -60
	for effect in marks + hazards:
		if is_instance_valid(effect):
			effect.queue_free()
	marks.clear()
	hazards.clear()


func _update_frame(column: int) -> void:
	sprite.flip_h = facing_right
	sprite.frame = (phase - 1) * 6 + column

func get_hit_boxes() -> Array:
	var base := global_position
	return [
		{"rect": Rect2(base + Vector2(-56, -108), Vector2(112, 40)), "multiplier": 1.35, "region": "head"},
		{"rect": Rect2(base + Vector2(-68, -68), Vector2(136, 44)), "multiplier": 1.0, "region": "body"},
		{"rect": Rect2(base + Vector2(-56, -24), Vector2(112, 25)), "multiplier": 0.75, "region": "feet"},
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
	health = maxi(health - amount, 0)
	Mark.hit(sprite, Mark.FIRE)
	_update_ui()
	Global.spawn_damage_number(global_position + Vector2(0, -116), amount)
	sprite.modulate = Color.WHITE
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color(1.0, 0.78, 0.62) if phase == 2 else Color.WHITE, 0.12)
	if health > 0 and health <= max_health * 0.5 and phase == 1 and not phase_two_done:
		_enter_phase_two()
	if health <= 0:
		_die()


func _enter_phase_two() -> void:
	phase_two_done = true
	phase = 2
	_update_frame(sprite.frame % 6)
	Mark.pulse(sprite, Mark.FIRE)
	move_speed += 6.0
	attack_cd = 0.9
	sprite.modulate = Color(1.0, 0.78, 0.62)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.95, 0.24, 0.06, 1.0)
	fill.border_color = Color(1.0, 0.8, 0.34)
	fill.set_border_width_all(1)
	fill.set_corner_radius_all(2)
	ui_bar.add_theme_stylebox_override("fill", fill)
	phase_changed.emit(2)
	Sfx.play("danger", 0.45, 2.0)


func _update_ui() -> void:
	if ui_bar != null:
		ui_bar.max_value = max_health
		ui_bar.value = health


func _die() -> void:
	if dead:
		return
	dead = true
	active = false
	_clear_warnings()
	remove_from_group("Enemies")
	if body_shape != null:
		body_shape.set_deferred("disabled", true)
	if ui_panel != null:
		ui_panel.visible = false
	died.emit()
	Mark.pulse(sprite, Mark.FIRE, true)
	Sfx.play("boss_death", 1.0, 0.0)
	Music.end_boss()
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 1.0)
	tween.tween_property(sprite, "rotation", 0.12, 1.0)
	tween.chain().tween_callback(queue_free)
