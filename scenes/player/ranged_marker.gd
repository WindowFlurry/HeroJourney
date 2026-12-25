extends Node2D

# World-space decals. Their lifetime belongs to the trap or pending cast.
const RIM := Color("d5e4e4")
const IRON := Color("494652")
const EDGE := Color("282333")
const HEAT := Color("ff8e3a")
const HOT := Color("fff1ac")

var radius: float
var meteor := false
var remaining := 1.2


func _init(size: float, falling := false) -> void:
	radius = size
	meteor = falling
	z_index = 2 if falling else 1


func _draw() -> void:
	if meteor:
		_draw_meteor()
	else:
		_draw_trap()


func _draw_trap() -> void:
	for i in 8:
		var angle := i * TAU / 8
		draw_arc(Vector2.ZERO, radius, angle - 0.09, angle + 0.09, 4, Color(IRON, 0.68), 1)
	draw_line(Vector2(-11, 0), Vector2(11, 0), EDGE, 3)
	for side in [-1, 1]:
		var jaw := PackedVector2Array()
		for i in 15:
			var angle := PI * i / 14
			jaw.append(Vector2(11 * cos(angle), side * 7 * sin(angle)).round())
		draw_polyline(jaw, EDGE, 4)
		draw_polyline(jaw, RIM, 2)
		for x in [-6, 0, 6]:
			var y: int = side * (7 if x == 0 else 6)
			draw_colored_polygon([Vector2(x-2, y), Vector2(x, y-side*4), Vector2(x+2, y)], IRON)
			draw_line(Vector2(x-1, y), Vector2(x, y-side*3), RIM, 1)
	draw_circle(Vector2.ZERO, 4, EDGE)
	draw_circle(Vector2.ZERO, 3, Color("b5793d"))
	draw_line(Vector2(-2, -1), Vector2(1, -1), HOT, 1)


func _draw_meteor() -> void:
	draw_circle(Vector2.ZERO, radius, Color(0.86, 0.21, 0.04, 0.11))
	draw_circle(Vector2.ZERO, radius, Color(EDGE, 0.65), false, 2)
	draw_circle(Vector2.ZERO, radius, HEAT, false, 1)
	draw_arc(Vector2.ZERO, radius - 3, -PI/2, TAU * clampf(remaining / 1.2, 0, 1) - PI/2, 64, HOT, 2)
	for i in 4:
		var v := Vector2.from_angle(i * PI / 2)
		draw_line(v * 5, v * 12, HOT, 1)
	if remaining <= 0.52:
		var pos := Vector2(60, -188) * pow(remaining / 0.52, 1.55)
		for i in range(8, 0, -1):
			var at := (pos + Vector2(i, -3*i)).round()
			draw_circle(at, 9-i, Color(HEAT, 1 - i/10.0))
			draw_circle(at, (9-i)*0.5, HOT)
		draw_circle(pos.round(), 9, EDGE)
		draw_circle(pos.round(), 7, Color("b5341b"))
		draw_arc(pos.round(), 7, 0, PI, 12, HEAT, 3)
		draw_line(pos + Vector2(-4, 0), pos + Vector2(1, 5), HOT, 2)
