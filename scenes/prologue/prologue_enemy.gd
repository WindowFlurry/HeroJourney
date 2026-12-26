extends CharacterBody2D

signal died
signal boss_health_changed(current: int, maximum: int)

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/prologue/prologue_projectile.tscn")
const TEX_MELEE: Texture2D = preload("res://graphics/enemies/enemy_melee.png")
const TEX_RANGED: Texture2D = preload("res://graphics/enemies/enemy_ranged.png")
const TEX_ELITE: Texture2D = preload("res://graphics/enemies/enemy_elite.png")
const TEX_BOSS: Texture2D = preload("res://graphics/boss/boss_sheet.png")
const ENEMY_DROPS: Script = preload("res://scenes/level/enemy_drops.gd")
const ENEMY_HEALTH_BAR: Script = preload("res://scenes/enemy/enemy_health_bar.gd")

@onready var sprite: Sprite2D = $Sprite
@onready var normal_shape: CollisionShape2D = $NormalShape
@onready var boss_shape: CollisionShape2D = $BossShape
@onready var boss_bar: ColorRect = $BossBar
@onready var hp_fill: ColorRect = $BossBar/BossFill

const NORMAL_STATS := {
	"melee": {"health": 22, "damage": 1, "speed": 48.0, "range": 18.0, "tint": Color(1.0, 0.58, 0.28)},
	"ranged": {"health": 16, "damage": 1, "speed": 38.0, "range": 132.0, "tint": Color(1.0, 0.38, 0.2)},
	"elite": {"health": 46, "damage": 1, "speed": 44.0, "range": 23.0, "tint": Color(0.95, 0.24, 0.16)},
}
# 与通用敌人 enemy.gd 使用同一套体型标准：普通怪约玩家 1 倍（高约 20px），精英高约 36px。
const NORMAL_VISUAL_SCALES := {"melee": 1.55, "ranged": 1.4, "elite": 1.75}
const NORMAL_HITBOX := {
	"melee": {"size": Vector2(29.0, 26.0), "center_y": -19.5},
	"ranged": {"size": Vector2(32.0, 26.0), "center_y": -20.8},
	"elite": {"size": Vector2(36.0, 38.0), "center_y": -25.0},
}
# 血条位置：各贴图可见内容顶部上方 12px，与通用小怪一致；Boss 继续用 BossBar。
const NORMAL_HEALTH_BAR_Y := {"melee": -51.7, "ranged": -52.4, "elite": -65.0}

@export var enemy_kind := "melee"
@export var is_boss := false
@export var max_health := 22
@export var move_speed := 48.0
@export var attack_damage := 1
@export var attack_range := 18.0

var health := 22
var dead := false
var player: Node2D
var base_tint := Color.WHITE
var health_bar
var attack_cooldown := 0.6
var windup_timer := 0.0
var facing := Vector2.DOWN
var walk_clock := 0.0
var move_frame := 0
var boss_busy := false
var boss_attack_index := 0
var boss_cycle_timer := 1.2
var warning_visual: Node2D


func configure(kind: String) -> void:
	enemy_kind = kind
	is_boss = kind == "boss"


func _ready() -> void:
	add_to_group("Enemies")
	player = get_tree().get_first_node_in_group("Player") as Node2D
	collision_layer = 4
	collision_mask = 3
	_configure_visual()
	_configure_stats()
	health = max_health
	_update_health_bar()
	_update_boss_health()


func _configure_visual() -> void:
	sprite.hframes = 13 if is_boss else 26
	sprite.vframes = 4
	sprite.texture = TEX_BOSS if is_boss else (
		TEX_ELITE if enemy_kind == "elite" else (
			TEX_RANGED if enemy_kind == "ranged" else TEX_MELEE
		)
	)
	if is_boss:
		sprite.position = Vector2(0, -69)
		sprite.scale = Vector2(0.8, 0.8)
	else:
		var visual_scale := float(NORMAL_VISUAL_SCALES.get(enemy_kind, 1.1))
		sprite.material = preload("res://scenes/visual/actor_ink.tres")
		sprite.position = Vector2(0, -18)
		sprite.scale = Vector2(visual_scale, visual_scale)
		health_bar = ENEMY_HEALTH_BAR.new(float(NORMAL_HEALTH_BAR_Y.get(enemy_kind, -52.0)), enemy_kind == "elite")
		add_child(health_bar)
	sprite.frame = 0
	normal_shape.disabled = is_boss
	boss_shape.disabled = not is_boss
	boss_bar.visible = is_boss


func _configure_stats() -> void:
	if is_boss:
		max_health = 500
		move_speed = 31.0
		attack_damage = 1
		attack_range = 72.0
		base_tint = Color(1.0, 0.8, 0.72)
		sprite.modulate = base_tint
		return
	var stats: Dictionary = NORMAL_STATS.get(enemy_kind, NORMAL_STATS["melee"])
	max_health = int(stats["health"])
	attack_damage = int(stats["damage"])
	move_speed = float(stats["speed"])
	attack_range = float(stats["range"])
	base_tint = stats["tint"]
	sprite.modulate = base_tint
	var capsule := CapsuleShape2D.new()
	match enemy_kind:
		"elite":
			capsule.radius = 10.0
			capsule.height = 24.0
			normal_shape.position = Vector2(0, -12)
		"ranged":
			capsule.radius = 8.0
			capsule.height = 18.0
			normal_shape.position = Vector2(0, -9)
		_:
			capsule.radius = 7.0
			capsule.height = 16.0
			normal_shape.position = Vector2(0, -9)
	normal_shape.shape = capsule


func _physics_process(delta: float) -> void:
	if dead:
		return
	if player == null:
		player = get_tree().get_first_node_in_group("Player") as Node2D
	if player == null or bool(player.get("dead")):
		velocity = Vector2.ZERO
		move_and_slide()
		return

	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	if windup_timer > 0.0:
		windup_timer -= delta
		velocity = Vector2.ZERO
		sprite.modulate = Color(1.0, 0.35, 0.2) if fmod(windup_timer, 0.18) < 0.09 else base_tint
		if windup_timer <= 0.0:
			sprite.modulate = base_tint
			_execute_normal_attack()
		move_and_slide()
		return

	if is_boss:
		_process_boss(delta)
	else:
		_process_normal(delta)
	_update_animation(delta)
	move_and_slide()


func _process_normal(delta: float) -> void:
	var to_player := player.global_position - global_position
	var distance := to_player.length()
	facing = _cardinal(to_player)
	if distance <= attack_range:
		velocity = Vector2.ZERO
		if attack_cooldown <= 0.0:
			_start_normal_windup()
		return

	var desired := to_player.normalized()
	if enemy_kind == "ranged" and distance < 78.0:
		desired = -desired
	elif enemy_kind == "ranged" and distance < attack_range - 10.0:
		desired = desired.orthogonal() * (1.0 if int(Time.get_ticks_msec() / 1500.0) % 2 == 0 else -1.0)
	velocity = desired * move_speed
	walk_clock += delta


func _start_normal_windup() -> void:
	windup_timer = 0.56 if enemy_kind == "elite" else 0.34
	attack_cooldown = 0.85 if enemy_kind == "elite" else (1.4 if enemy_kind == "ranged" else 1.2)
	sprite.modulate = Color(1.0, 0.3, 0.16)


func _execute_normal_attack() -> void:
	if enemy_kind == "ranged":
		if player != null:
			var target: Vector2 = player.global_position + Vector2(0, -12)
			var origin := global_position + Vector2(0, -22)
			var dir := (target - origin).normalized()
			_spawn_enemy_projectile(dir, target)
		return
	if player != null and global_position.distance_to(player.global_position) <= attack_range + 12.0:
		player.call("take_damage", attack_damage)
	Sfx.play("enemy_strike", 1.1, -8.0)


func _spawn_enemy_projectile(dir: Vector2, target: Vector2) -> void:
	var projectile := PROJECTILE_SCENE.instantiate() as Node2D
	if projectile == null:
		return
	get_parent().add_child(projectile)
	projectile.global_position = global_position + Vector2(0, -22)
	projectile.call("setup_enemy_target", dir, 118.0, attack_damage, target)


func _process_boss(delta: float) -> void:
	if boss_busy:
		velocity = Vector2.ZERO
		_update_animation(delta)
		return
	boss_cycle_timer -= delta
	var to_player := player.global_position - global_position
	facing = _cardinal(to_player)
	if to_player.length() > 98.0:
		velocity = to_player.normalized() * move_speed
		walk_clock += delta
	else:
		velocity = Vector2.ZERO
	if boss_cycle_timer <= 0.0:
		_start_boss_attack()


func _start_boss_attack() -> void:
	if boss_busy or dead or player == null:
		return
	boss_busy = true
	velocity = Vector2.ZERO
	var attacks := ["charge", "fireball", "wing"]
	var chosen: String = str(attacks[boss_attack_index % attacks.size()])
	boss_attack_index += 1
	match chosen:
		"charge":
			await _boss_charge()
		"fireball":
			await _boss_fireball()
		_:
			await _boss_wing()
	if dead:
		return
	var recovery := 0.9 if health > max_health / 2 else 0.65
	await get_tree().create_timer(recovery, false).timeout
	if dead:
		return
	boss_busy = false
	var haste := 1.0 if health > max_health / 2 else 0.85
	boss_cycle_timer = 0.75 * haste


func _boss_charge() -> void:
	if player == null:
		return
	var origin := global_position
	var target: Vector2 = player.global_position
	var dir := (target - origin).normalized()
	facing = _cardinal(dir)
	var length := minf(origin.distance_to(target) + 70.0, 170.0)
	var warning := Polygon2D.new()
	warning.polygon = PackedVector2Array([
		Vector2(0, -9), Vector2(length, -9), Vector2(length, 9), Vector2(0, 9)
	])
	warning.color = Color(1.0, 0.18, 0.06, 0.34)
	warning.rotation = dir.angle()
	warning.z_index = 1
	get_parent().add_child(warning)
	warning.global_position = origin + Vector2(0, -10)
	warning_visual = warning
	_set_boss_frame(6)
	Sfx.play("warn", 0.72)
	await get_tree().create_timer(0.6, false).timeout
	if not is_instance_valid(warning):
		return
	warning.queue_free()
	warning_visual = null
	if dead or player == null:
		return
	var start := global_position + Vector2(0, -10)
	var end := start + dir * length
	var tween := create_tween()
	tween.tween_property(self, "global_position", global_position + dir * length, 0.3)
	await tween.finished
	if player != null:
		var closest := Geometry2D.get_closest_point_to_segment(player.global_position, start, end)
		if closest.distance_to(player.global_position) <= 22.0:
			player.call("take_damage", 2)
	Sfx.play("enemy_strike", 0.72, -2.0)
	_set_boss_frame(0)


func _boss_fireball() -> void:
	if player == null:
		return
	_set_boss_frame(8)
	var glow := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 20:
		points.append(Vector2.from_angle(TAU * i / 20.0) * 10.0)
	glow.polygon = points
	glow.color = Color(1.0, 0.28, 0.05, 0.38)
	glow.z_index = 3
	add_child(glow)
	glow.position = Vector2(0, -92)
	var tween := glow.create_tween()
	tween.set_parallel(true)
	tween.tween_property(glow, "scale", Vector2(2.2, 2.2), 0.5)
	tween.tween_property(glow, "modulate:a", 0.1, 0.5)
	Sfx.play("boss_warn", 1.0, -8.0)
	await get_tree().create_timer(0.5, false).timeout
	if is_instance_valid(glow):
		glow.queue_free()
	if dead or player == null:
		return
	var origin := global_position + Vector2(0, -92)
	var target: Vector2 = player.global_position + Vector2(0, -12)
	var projectile := PROJECTILE_SCENE.instantiate() as Node2D
	if projectile != null:
		get_parent().add_child(projectile)
		projectile.global_position = origin
		projectile.call("setup_enemy_target", (target - origin).normalized(), 112.0, 1, target)
	_set_boss_frame(0)


func _boss_wing() -> void:
	var warning := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 40:
		points.append(Vector2.from_angle(TAU * i / 40.0) * 82.0)
	warning.polygon = points
	warning.color = Color(1.0, 0.2, 0.05, 0.28)
	warning.z_index = 1
	get_parent().add_child(warning)
	warning.global_position = global_position + Vector2(0, -10)
	warning_visual = warning
	_set_boss_frame(7)
	Sfx.play("warn", 0.62, -2.0)
	await get_tree().create_timer(0.8, false).timeout
	if is_instance_valid(warning):
		warning.queue_free()
	warning_visual = null
	if dead or player == null:
		return
	if player.global_position.distance_to(global_position) <= 82.0:
		player.call("take_damage", 2)
	Sfx.play("enemy_strike", 0.62, 0.0)
	_set_boss_frame(0)


func _set_boss_frame(column: int) -> void:
	if sprite != null:
		var row := 0
		if absf(facing.x) > absf(facing.y):
			row = 3 if facing.x > 0.0 else 2
		elif facing.y < 0.0:
			row = 1
		sprite.frame = row * 13 + column


func _update_animation(delta: float) -> void:
	if sprite == null:
		return
	if is_boss:
		if not boss_busy:
			move_frame = int(walk_clock * 6.0) % 4
			_set_boss_frame(2 + move_frame if velocity.length() > 1.0 else 0)
		return
	var row := 0
	if absf(facing.x) > absf(facing.y):
		row = 3 if facing.x > 0.0 else 2
	elif facing.y < 0.0:
		row = 1
	var column := 2 + (int(walk_clock * 7.0) % 4) if velocity.length() > 1.0 else 0
	sprite.frame = row * 26 + column


func is_hit_by_attack(attacker_pos: Vector2, dir: Vector2, reach: float) -> bool:
	var center: Vector2
	var extents: Vector2
	if is_boss:
		center = global_position + Vector2(0, -57)
		extents = Vector2(22, 58)
	else:
		var config: Dictionary = NORMAL_HITBOX.get(enemy_kind, NORMAL_HITBOX["melee"])
		var size: Vector2 = config["size"]
		center = global_position + Vector2(0, float(config["center_y"]))
		extents = size * 0.5
	var local := attacker_pos - center
	if absf(local.x) <= extents.x and absf(local.y) <= extents.y:
		return true
	var closest := center + Vector2(clampf(local.x, -extents.x, extents.x), clampf(local.y, -extents.y, extents.y))
	var offset := closest - attacker_pos
	if offset.length() > reach:
		return false
	return offset.length() < 0.5 or offset.normalized().dot(dir) > 0.0


func take_damage(amount: int) -> void:
	take_damage_from(amount, Vector2.INF)


func take_damage_from(amount: int, _source_pos: Vector2) -> void:
	if dead:
		return
	health = maxi(health - amount, 0)
	Global.spawn_damage_number(global_position + Vector2(0, -124 if is_boss else (-50.0 if enemy_kind == "elite" else (-40.0 if enemy_kind == "ranged" else -38.0))), amount)
	if not is_boss:
		var tween := create_tween()
		sprite.modulate = Color.WHITE
		tween.tween_property(sprite, "modulate", base_tint, 0.13)
	_update_health_bar()
	_update_boss_health()
	if health <= 0:
		_die()


func _update_health_bar() -> void:
	if health_bar == null:
		return
	health_bar.set_ratio(float(health) / float(max_health))


func apply_stagger(duration: float) -> void:
	attack_cooldown = maxf(attack_cooldown, duration)
	windup_timer = 0.0


func _update_boss_health() -> void:
	if not is_boss:
		return
	if hp_fill != null:
		hp_fill.size.x = 48.0 * float(health) / float(max_health)
	boss_health_changed.emit(health, max_health)


func _die() -> void:
	if dead:
		return
	dead = true
	Global.record_defeat()
	velocity = Vector2.ZERO
	remove_from_group("Enemies")
	normal_shape.set_deferred("disabled", true)
	boss_shape.set_deferred("disabled", true)
	if is_instance_valid(warning_visual):
		warning_visual.queue_free()
	if is_boss:
		Sfx.play("boss_death", 1.0, 0.0)
	else:
		Sfx.play("enemy_death", 1.05, -8.0)
	if not is_boss:
		ENEMY_DROPS.spawn(get_parent(), global_position, 0, enemy_kind == "elite")
	died.emit()
	if is_boss:
		boss_health_changed.emit(0, max_health)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.9 if is_boss else 0.25)
	tween.tween_property(sprite, "rotation", 0.18, 0.9 if is_boss else 0.25)
	tween.chain().tween_callback(queue_free)


func _cardinal(value: Vector2) -> Vector2:
	if value == Vector2.ZERO:
		return facing
	if absf(value.x) > absf(value.y):
		return Vector2(signf(value.x), 0.0)
	return Vector2(0.0, signf(value.y))

