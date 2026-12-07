extends Node2D

# 战士「余烬冲锋」留下的真实火径。
# 沿冲锋路径记录点，持续约 3 秒，每秒对踩在火径上的敌人造成 2 点伤害，共 3 次。

const TICK_INTERVAL := 1.0
const TICK_COUNT := 3
const DAMAGE := 2
const RADIUS := 18.0
const LIFE := 3.2

var points: Array[Vector2] = []
var tick_index := 0
var tick_timer := 0.05
var life := LIFE


func start(pos: Vector2) -> void:
	z_index = 1
	points.clear()
	points.append(pos)
	tick_index = 0
	tick_timer = 0.05
	life = LIFE
	queue_redraw()


func add_point(pos: Vector2) -> void:
	if points.is_empty():
		points.append(pos)
		queue_redraw()
		return
	if points[points.size() - 1].distance_to(pos) >= 10.0:
		points.append(pos)
		queue_redraw()


func _process(delta: float) -> void:
	life -= delta
	tick_timer -= delta
	if tick_timer <= 0.0 and tick_index < TICK_COUNT:
		tick_timer = TICK_INTERVAL
		tick_index += 1
		_damage_tick()
	if life <= 0.0:
		queue_free()
	else:
		queue_redraw()


func _damage_tick() -> void:
	if points.is_empty():
		return
	var hit_this_tick := {}
	for node in get_tree().get_nodes_in_group("Enemies"):
		var enemy := node as Node2D
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		var id := enemy.get_instance_id()
		if hit_this_tick.has(id):
			continue
		var center := enemy.global_position
		if enemy.get("is_boss") == true:
			center += Vector2(0, -66)
		elif enemy.is_in_group("TrainingDummies"):
			center += Vector2(0, -16)
		else:
			center += Vector2(0, -11)
		var hit_radius := RADIUS + (24.0 if enemy.get("is_boss") == true else 5.0)
		var hit_point := global_position
		var hit := false
		for point in points:
			if center.distance_to(point) <= hit_radius:
				hit = true
				hit_point = point
				break
		if not hit:
			continue
		hit_this_tick[id] = true
		if enemy.has_method("take_damage_from"):
			enemy.call("take_damage_from", DAMAGE, hit_point)
		else:
			enemy.call("take_damage", DAMAGE)


func _draw() -> void:
	if points.is_empty():
		return
	var fade := clampf(life / LIFE, 0.0, 1.0)
	for i in range(1, points.size()):
		draw_line(points[i - 1], points[i], Color(1.0, 0.32, 0.04, 0.34 * fade), 6.0, false)
	for i in points.size():
		var point := points[i]
		var pulse := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.012 + float(i))
		draw_circle(point, 10.0, Color(1.0, 0.3, 0.04, 0.13 * fade))
		var size := (8.0 if i % 2 == 0 else 6.0) * pulse
		draw_rect(
			Rect2(point - Vector2(size, size) * 0.5, Vector2(size, size)),
			Color(1.0, 0.38, 0.05, 0.7 * fade)
		)
		draw_rect(
			Rect2(point - Vector2(2.5, 2.5), Vector2(5.0, 5.0)),
			Color(1.0, 0.88, 0.3, 0.95 * fade)
		)
		draw_rect(
			Rect2(point + Vector2(-1.5, -size), Vector2(3.0, 4.0)),
			Color(1.0, 0.55, 0.08, 0.75 * fade)
		)
