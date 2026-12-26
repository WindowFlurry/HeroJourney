extends CharacterBody2D

signal died

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/prologue/prologue_projectile.tscn")
const ENEMY_DROPS: Script = preload("res://scenes/level/enemy_drops.gd")
const ENEMY_HEALTH_BAR: Script = preload("res://scenes/enemy/enemy_health_bar.gd")
const SHEETS := {
	"mourner": preload("res://scenes/visual/assets/actors/mourner_sheet.png"),
	"bone_gleaner": preload("res://scenes/visual/assets/actors/bone_gleaner_sheet.png"),
	"ember_crown": preload("res://scenes/visual/assets/actors/ember_crown_sheet.png"),
}
const STATS := {
	"mourner": {
		"health": 26,
		"damage": 1,
		"speed": 40.0,
		"range": 155.0,
		"cooldown": 1.4,
		"ranged": true,
		"color": Color(0.55, 0.72, 1.0),
		"size": Vector2(40, 40),
		"scale": 0.85,
		"aggro": 185.0,
		"deaggro": 380.0,
	},
	"bone_gleaner": {
		"health": 42,
		"damage": 1,
		"speed": 80.0,
		"range": 27.0,
		"cooldown": 1.2,
		"ranged": false,
		"color": Color(1.0, 0.68, 0.42),
		"size": Vector2(48, 40),
		"scale": 0.85,
		"aggro": 165.0,
		"deaggro": 340.0,
	},
	"ember_crown": {
		"health": 82,
		"damage": 1,
		"speed": 34.0,
		"range": 170.0,
		"cooldown": 1.5,
		"ranged": true,
		"color": Color(1.0, 0.42, 0.18),
		"size": Vector2(48, 48),
		"scale": 1.0,
		"aggro": 215.0,
		"deaggro": 430.0,
	},
}

const SCREAM_DEATH_KINDS := ["mourner", "ember_crown"]  # 哀嚎/尖啸类使用 monster_death_05
# 血条位置：各贴图可见内容顶部上方 12px，与通用小怪一致。
const HEALTH_BAR_Y := {
	"mourner": -41.0,
	"bone_gleaner": -41.0,
	"ember_crown": -55.0,
}

@export var enemy_kind := "mourner"

var max_health := 26
var health := 26
var damage := 1
var move_speed := 40.0
var attack_range := 155.0
var attack_cooldown := 2.1
var is_ranged := true
var projectile_color := Color(0.55, 0.72, 1.0)
var frame_size := Vector2(40, 40)
var visual_scale := 1.0
var base_tint := Color.WHITE
var aggro_range := 185.0
var deaggro_range := 380.0
var awake := false
var home := Vector2.ZERO
var idle_target := Vector2.ZERO
var idle_timer := 0.0
var retreat_timer := 0.0
var retreat_dir := Vector2.ZERO
var player: Node2D
var target: Node2D
var prefer_escort := randf() < 0.5
var target_is_escort := false
var nav: Node
var nav_path: Array[Vector2] = []
var nav_timer := 0.0
var nav_goal := Vector2.INF
var sprite: Sprite2D
var health_bar
var body_shape: CollisionShape2D
var dead := false
var facing_right := true
var attack_windup := 0.0
var cooldown_timer := 0.0
var walk_clock := 0.0
var attack_flash := 0.0


func configure(kind: String) -> void:
	enemy_kind = kind


func _ready() -> void:
	add_to_group("Enemies")
	player = get_tree().get_first_node_in_group("Player") as Node2D
	target = player
	nav = get_tree().get_first_node_in_group("MonasteryNav")
	collision_layer = 4
	collision_mask = 3
	home = global_position
	idle_target = home
	_build_visual()
	_configure_stats()
	health = max_health
	health_bar = ENEMY_HEALTH_BAR.new(float(HEALTH_BAR_Y.get(enemy_kind, -41.0)))
	add_child(health_bar)
	_update_health_bar()


func _build_visual() -> void:
	var sheet: Texture2D = SHEETS.get(enemy_kind, SHEETS["mourner"])
	var stats: Dictionary = STATS.get(enemy_kind, STATS["mourner"])
	visual_scale = float(stats.get("scale", 1.0))
	# Combat uses the original art dimensions. The display sheet is already scaled.
	frame_size = stats["size"]
	sprite = Sprite2D.new()
	sprite.texture = sheet
	sprite.hframes = 3
	sprite.vframes = 2
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(0, 3.0 - sheet.get_height() * 0.25)
	sprite.z_index = 3
	add_child(sprite)

	body_shape = CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	if enemy_kind == "ember_crown":
		capsule.radius = 10.0
		capsule.height = 22.0
		body_shape.position = Vector2(0, -11)
	else:
		capsule.radius = 8.0
		capsule.height = 18.0
		body_shape.position = Vector2(0, -9)
	body_shape.shape = capsule
	add_child(body_shape)


func _configure_stats() -> void:
	var stats: Dictionary = STATS.get(enemy_kind, STATS["mourner"])
	max_health = int(stats["health"])
	damage = int(stats["damage"])
	move_speed = float(stats["speed"])
	attack_range = float(stats["range"])
	attack_cooldown = float(stats["cooldown"])
	is_ranged = bool(stats["ranged"])
	projectile_color = stats["color"]
	aggro_range = float(stats["aggro"])
	deaggro_range = float(stats["deaggro"])
	base_tint = Color.WHITE
	if not is_ranged and randf() < 0.16:
		move_speed = maxf(move_speed * 1.55, 162.0)
		base_tint = Color(1.0, 0.78, 0.5)
	sprite.modulate = base_tint


func _physics_process(delta: float) -> void:
	if dead:
		return
	_update_target()
	if target == null or not is_instance_valid(target) or bool(target.get("dead")):
		velocity = Vector2.ZERO
		move_and_slide()
		return
	cooldown_timer = maxf(0.0, cooldown_timer - delta)
	attack_flash = maxf(0.0, attack_flash - delta)
	if attack_flash > 0.0:
		sprite.modulate = Color(1.25, 1.0, 0.9)
	elif cooldown_timer <= 0.1:
		sprite.modulate = base_tint
	if attack_windup > 0.0:
		attack_windup -= delta
		velocity = Vector2.ZERO
		if attack_windup <= 0.0:
			_execute_attack()
		_update_frame(2)
		move_and_slide()
		return

	if retreat_timer > 0.0:
		retreat_timer -= delta
		velocity = retreat_dir * move_speed * 0.85
		facing_right = velocity.x >= 0.0
		_update_frame(1)
		move_and_slide()
		return

	var to_target := target.global_position - global_position
	var distance := to_target.length()
	facing_right = to_target.x >= 0.0
	var has_los := _has_line_of_sight()
	if not awake:
		if distance <= aggro_range and has_los:
			awake = true
			Sfx.play_enemy_alert("warn", 1.35, -18.0)
		else:
			_idle_wander(delta)
			move_and_slide()
			return
	if distance > deaggro_range:
		awake = false
		nav_path.clear()
		nav_timer = 0.0
		_idle_wander(delta)
		move_and_slide()
		return
	if is_ranged:
		if has_los and distance < 80.0:
			velocity = -to_target.normalized() * move_speed * 0.9
			facing_right = velocity.x >= 0.0
			_update_frame(1)
			move_and_slide()
			if get_slide_collision_count() > 0 and cooldown_timer <= 0.0:
				velocity = Vector2.ZERO
				_start_attack()
				_update_frame(2)
			return
		if has_los and distance <= attack_range:
			velocity = Vector2.ZERO
			if cooldown_timer <= 0.0:
				_start_attack()
				_update_frame(2)
			else:
				_update_frame(0)
			move_and_slide()
			return
	else:
		if has_los and distance < attack_range - 4.0:
			velocity = -to_target.normalized() * move_speed * 0.9
			facing_right = velocity.x >= 0.0
			_update_frame(1)
			move_and_slide()
			if get_slide_collision_count() > 0 and cooldown_timer <= 0.0:
				velocity = Vector2.ZERO
				_start_attack()
				_update_frame(2)
			return
		if has_los and distance <= attack_range + 6.0:
			velocity = Vector2.ZERO
			if cooldown_timer <= 0.0:
				_start_attack()
				_update_frame(2)
			else:
				velocity = -to_target.normalized() * move_speed * 0.22
				_update_frame(1)
			move_and_slide()
			return
	_move_with_nav(delta, to_target)
	move_and_slide()


func _update_target() -> void:
	var escort := get_tree().get_first_node_in_group("EscortTarget") as Node2D
	var player_node := get_tree().get_first_node_in_group("Player") as Node2D
	if player_node != null and is_instance_valid(player_node):
		player = player_node
	var escort_ok := escort != null and is_instance_valid(escort) and not bool(escort.get("dead"))
	var player_ok := player != null and is_instance_valid(player) and not bool(player.get("dead"))
	if escort_ok and (prefer_escort or not player_ok):
		target = escort
		target_is_escort = true
	elif player_ok:
		target = player
		target_is_escort = false
	elif escort_ok:
		target = escort
		target_is_escort = true
	else:
		target = null
		target_is_escort = false


func _has_line_of_sight() -> bool:
	if nav != null and is_instance_valid(nav) and target != null:
		return bool(nav.call("has_line_of_sight", global_position, target.global_position))
	return true


func _idle_wander(delta: float) -> void:
	idle_timer -= delta
	if idle_timer <= 0.0:
		idle_timer = randf_range(2.4, 4.8)
		idle_target = home + Vector2(randf_range(-36.0, 36.0), randf_range(-28.0, 28.0))
	var to_target := idle_target - global_position
	if to_target.length() > 6.0:
		velocity = to_target.normalized() * move_speed * 0.35
		facing_right = velocity.x >= 0.0
		walk_clock += delta
		_update_frame(1)
	else:
		velocity = Vector2.ZERO
		_update_frame(0)


func _move_with_nav(delta: float, to_target: Vector2) -> void:
	var desired := to_target.normalized()
	if nav != null and is_instance_valid(nav) and target != null:
		var clear_path := bool(nav.call("has_line_of_sight", global_position, target.global_position))
		if clear_path:
			nav_path.clear()
			nav_timer = 0.0
		else:
			nav_timer -= delta
			if nav_timer <= 0.0 or nav_path.is_empty() or nav_goal.distance_to(target.global_position) > 40.0:
				var found: Array = nav.call("find_path", global_position, target.global_position)
				nav_path.clear()
				for point in found:
					nav_path.append(point)
				nav_goal = target.global_position
				nav_timer = 0.45
			while not nav_path.is_empty() and global_position.distance_to(nav_path[0]) < 10.0:
				nav_path.pop_front()
			if not nav_path.is_empty():
				desired = (nav_path[0] - global_position).normalized()
	velocity = desired * move_speed
	walk_clock += delta
	_update_frame(1 if velocity.length() > 1.0 else 0)


func _start_attack() -> void:
	attack_windup = 0.42 if enemy_kind != "ember_crown" else 0.65
	cooldown_timer = attack_cooldown
	attack_flash = attack_windup


func _execute_attack() -> void:
	if target == null or not is_instance_valid(target) or bool(target.get("dead")):
		return
	retreat_dir = (global_position - target.global_position).normalized()
	retreat_timer = 0.2 if is_ranged else 0.35
	var target_pos: Vector2 = target.global_position + Vector2(0, -12)
	var origin := global_position + Vector2(0, -22)
	var dir := (target_pos - origin).normalized()
	if is_ranged:
		var projectile := PROJECTILE_SCENE.instantiate() as Node2D
		if projectile != null:
			get_parent().add_child(projectile)
			projectile.global_position = origin
			projectile.call("setup_enemy_target", dir, 120.0 if enemy_kind == "mourner" else 145.0, damage, target_pos, target)
			projectile.set("projectile_color", projectile_color)
		Sfx.play("enemy_strike", 0.95, -10.0)
	else:
		if global_position.distance_to(target.global_position) <= attack_range + 14.0:
			target.call("take_damage", damage)
		Sfx.play("enemy_strike", 1.05, -8.0)


func _update_frame(column: int) -> void:
	if sprite == null:
		return
	var row := 0 if facing_right else 1
	sprite.frame = row * 3 + clampi(column, 0, 2)


func get_hit_boxes() -> Array:
	var top := global_position.y + 3.0 - frame_size.y * visual_scale
	return [
		{
			"rect": Rect2(global_position.x - frame_size.x * visual_scale * 0.42, top,
				frame_size.x * visual_scale * 0.84, frame_size.y * visual_scale - 3.0),
			"multiplier": 1.0,
			"region": "body",
		},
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
	awake = true
	health = maxi(health - amount, 0)
	_update_health_bar()
	Global.spawn_damage_number(global_position + Vector2(0, -frame_size.y * visual_scale * 0.85), amount)
	sprite.modulate = Color.WHITE
	attack_flash = 0.12
	if health <= 0:
		_die()


func _update_health_bar() -> void:
	if health_bar == null:
		return
	health_bar.set_ratio(float(health) / float(max_health))


func _die() -> void:
	if dead:
		return
	dead = true
	Global.record_defeat()
	remove_from_group("Enemies")
	if body_shape != null:
		body_shape.set_deferred("disabled", true)
	ENEMY_DROPS.spawn(get_parent(), global_position, 1, enemy_kind == "ember_crown")
	Global.enemy_killed.emit()
	died.emit()
	if enemy_kind in SCREAM_DEATH_KINDS:
		Sfx.play("enemy_death_scream", 0.95, -8.0)
	else:
		Sfx.play("enemy_death", 0.95, -8.0)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.35)
	tween.tween_property(sprite, "rotation", 0.2, 0.35)
	tween.chain().tween_callback(queue_free)
