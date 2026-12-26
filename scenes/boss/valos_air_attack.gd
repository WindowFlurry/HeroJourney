extends Node2D

# All points are in world space. A single physics clock drives both the warnings
# and the hits, so pausing or cancelling the attack cannot leave timers behind.
const DROP_INTERVAL := 0.45
const DROP_WARNING := 0.72
const DROP_RADIUS := 26.0
const BREATH_WARNING := 0.88
const BREATH_TRAVEL := 1.4
const BREATH_LINGER := 0.6
const BREATH_HALF_WIDTH := 28.0
const BREATH_LENGTH := 1080.0
const DIVE_HALF_WIDTH := 24.0
const SWEEP_RADIUS := 85.0
const FIRE := Color("ff582a")
const GOLD := Color("ffc65c")
const HOT := Color("fff1b4")
const INK := Color("562032")

var mode := ""
var elapsed := 0.0
var progress := 0.0
var origin := Vector2.ZERO
var target := Vector2.ZERO
var radius := 0.0
var axis := Vector2.RIGHT
var drops: Array[Vector2] = []
var landed := 0
var hit := false


func begin(next: String) -> void:
	mode = next
	elapsed = 0.0
	progress = 0.0
	if next == "rain":
		drops.clear()
		landed = 0
	if next in ["breath", "tracking"]:
		hit = false
	visible = not next.is_empty()
	queue_redraw()


func tick_rain(pos: Vector2, count: int) -> bool:
	if drops.size() < count and elapsed >= drops.size() * DROP_INTERVAL:
		drops.append(pos.round())
	if landed < drops.size() and elapsed >= landed * DROP_INTERVAL + DROP_WARNING:
		var center := drops[landed]
		landed += 1
		return pos.distance_to(center) <= DROP_RADIUS
	return false


func _front() -> float:
	return clampf((elapsed - BREATH_WARNING) / BREATH_TRAVEL, 0.0, 1.0) * BREATH_LENGTH


func breath_tip() -> Vector2:
	return origin + axis * _front()


func _tail() -> float:
	return maxf(0.0, (elapsed - BREATH_WARNING - BREATH_LINGER) / BREATH_TRAVEL) * BREATH_LENGTH


func tick_breath(pos: Vector2) -> bool:
	if hit or elapsed < BREATH_WARNING:
		return false
	var rel := pos - origin
	var along := rel.dot(axis)
	hit = absf(rel.cross(axis)) <= BREATH_HALF_WIDTH and along >= _tail() and along <= _front()
	return hit


func _draw() -> void:
	match mode:
		"rain":
			for index in drops.size():
				_draw_drop(drops[index], elapsed - index * DROP_INTERVAL)
		"breath":
			_draw_breath()
		"tracking", "locked", "dive":
			var locked := mode != "tracking"
			var color := GOLD if locked else FIRE
			var dir := origin.direction_to(target)
			var cross := dir.orthogonal()
			draw_line(origin, target, Color(1, 0.18, 0.04, 0.28), DIVE_HALF_WIDTH * 2.0)
			for sign_value in [-1, 1]:
				var offset: Vector2 = cross * DIVE_HALF_WIDTH * sign_value
				draw_line(origin + offset, target + offset, color, 1.0)
			for i in 5:
				var tip := origin + dir * (20.0 + 26.0 * i + fmod(elapsed * 65.0, 26.0))
				if tip.distance_to(target) > radius:
					draw_polyline([tip - dir * 7 + cross * 8, tip, tip - dir * 7 - cross * 8], color, 2)
			_ring(target, radius, progress if locked else 0.0, color)
		"sweep":
			_ring(target, SWEEP_RADIUS, progress, FIRE)
		"grounded":
			draw_arc(target, 33, 0, TAU, 44, Color(0.24, 0.11, 0.09, 0.8), 3)
			draw_arc(target, 33, -PI/2, TAU * (1.0 - progress) - PI/2, 44, GOLD, 2)
			for side in [-1, 1]:
				var p := target + Vector2(side * 43, 0)
				draw_polyline([p + Vector2(side * 5, -5), p, p + Vector2(side * 5, 5)], HOT, 2)


func _ring(pos: Vector2, size: float, amount: float, color: Color) -> void:
	draw_circle(pos, size, Color(1, 0.1, 0.02, 0.24))
	draw_circle(pos, size, INK, false, 4)
	draw_circle(pos, size, color, false, 2)
	draw_circle(pos, maxf(2, size * (1.0 - amount)), HOT, false, 1)
	for i in 4:
		var v := Vector2.RIGHT.rotated(i * PI / 2)
		draw_line(pos + v * (size - 4), pos + v * (size + 4), HOT, 2)


func _draw_drop(pos: Vector2, age: float) -> void:
	var t := age / DROP_WARNING
	if t < 1.0:
		_ring(pos, DROP_RADIUS, t, FIRE)
		var ball := (pos + Vector2(30, -126) * (1.0 - t * t)).round()
		for i in range(9, -1, -1):
			var at := ball + Vector2(i, -i * 3)
			draw_circle(at, 8 - i * 0.7, FIRE if i > 0 else INK)
			draw_circle(at, 6 - i * 0.5, GOLD)
		draw_circle(ball, 4, HOT)
	elif age < DROP_WARNING + 0.28:
		var k := (age - DROP_WARNING) / 0.28
		draw_circle(pos, DROP_RADIUS, Color(1, 0.38, 0.03, 0.6 * (1.0-k)))
		draw_circle(pos, 5 + 21 * k, GOLD, false, 3)
		for i in 9:
			var at := pos + Vector2.RIGHT.rotated(i * TAU / 9) * (8 + k * 24)
			draw_rect(Rect2(at.round(), Vector2(3, 3)), HOT)


func _draw_breath() -> void:
	var end := origin + axis * BREATH_LENGTH
	var normal := axis.orthogonal()
	var start := origin + axis * _tail()
	draw_line(start, end, Color(1, 0.15, 0.02, 0.25), BREATH_HALF_WIDTH * 2)
	for sign_value in [-1, 1]:
		var offset: Vector2 = normal * BREATH_HALF_WIDTH * sign_value
		draw_line(start + offset, end + offset, FIRE, 2)
		if elapsed < BREATH_WARNING:
			offset *= 1.0 - elapsed / BREATH_WARNING
			draw_line(start + offset, end + offset, GOLD, 1)
	for i in range(20, int(BREATH_LENGTH), 40):
		if i > _front():
			var p := origin + axis * i
			draw_polyline([p - axis * 8 + normal * 7, p, p - axis * 8 - normal * 7], GOLD, 2)
	if elapsed <= BREATH_WARNING:
		return
	var tip := breath_tip()
	draw_line(start, tip, Color("aa2730"), BREATH_HALF_WIDTH * 2)
	draw_line(start, tip, Color("e73b17"), 45)
	var frame := floori(elapsed * 16.0)
	for i in range(ceili(_tail() / 9) * 9, int(_front()), 9):
		var at := origin + axis * i
		var wave := sin(i * 1.773 + frame * 0.8)
		var flicker := cos(i * 0.465 - frame * 1.2)
		for s in [-1, 1]:
			var h: Vector2 = normal * s * (16.0 + wave * s * 8 + flicker * 3)
			var root := at - axis * 4
			draw_colored_polygon([root, root + h * 0.68, at + h - axis * 11, at + h * 0.82 + axis * 5, at + axis * 11], Color("ff791e"))
			draw_colored_polygon([root, at + h * 0.78 - axis * 5, at + h * 0.53 + axis * 6, at + axis * 10], GOLD)
		var ember := at + normal * (21 if wave > 0 else -21) + axis * flicker * 4
		draw_rect(Rect2(ember.round(), Vector2(2, 3)), HOT)
		draw_circle((at + normal * wave * 3).round(), roundf(5 + flicker * 2), HOT)
	if _front() < BREATH_LENGTH:
		var mouth := tip + Vector2(0, -70)
		for j in range(0, 71, 4):
			var center := mouth + Vector2(roundf(2 * sin(frame + j)), j)
			draw_circle(center, 4 + j * 0.23, FIRE)
			draw_circle(center, 2 + j * 0.15, GOLD)
			draw_circle(center, 1 + j * 0.08, HOT)
