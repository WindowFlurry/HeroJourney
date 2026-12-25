extends Control

signal finished

const SCAN_TIME := 2.8
const HOLD_TIME := 1.3
const GREEN := Color(0.35, 1.0, 0.55, 1.0)
const GREEN_DIM := Color(0.2, 0.8, 0.42, 0.65)
const MAIN_COLOR := Color(0.45, 0.9, 1.0, 1.0)
const FINAL_COLOR := Color(1.0, 0.4, 0.3, 1.0)

var sweep := 0.0
var scanning := false
var hold_timer := 0.0
var boat_pos := Vector2.ZERO
var main_pos := Vector2.ZERO
var final_pos := Vector2.ZERO
var revealed: Array[bool] = [false, false]
var font: SystemFont


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	visible = false
	set_process(false)


func start_scan(boat: Vector2, main: Vector2, final: Vector2) -> void:
	boat_pos = boat
	main_pos = main
	final_pos = final
	sweep = 0.0
	scanning = true
	hold_timer = 0.0
	revealed = [false, false]
	visible = true
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if scanning:
		sweep += (TAU / SCAN_TIME) * delta
		_reveal_passed()
		if sweep >= TAU:
			sweep = TAU
			scanning = false
			hold_timer = HOLD_TIME
	else:
		hold_timer -= delta
		if hold_timer <= 0.0:
			visible = false
			set_process(false)
			finished.emit()
			return
	queue_redraw()


func _reveal_passed() -> void:
	var targets := [main_pos, final_pos]
	for i in 2:
		if revealed[i]:
			continue
		var angle := fposmod((targets[i] - boat_pos).angle(), TAU)
		if sweep >= angle:
			revealed[i] = true


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.35
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.025, 0.58))
	# outer console
	draw_circle(center, radius + 16.0, Color(0.015, 0.075, 0.055, 0.95))
	draw_arc(center, radius + 16.0, 0.0, TAU, 80, Color(0.25, 0.75, 0.45, 0.9), 2.0)
	draw_circle(center, radius, Color(0.02, 0.12, 0.08, 0.92))
	draw_arc(center, radius, 0.0, TAU, 80, GREEN_DIM, 2.0)
	for i in [0.33, 0.66]:
		draw_arc(center, radius * i, 0.0, TAU, 64, Color(0.2, 0.7, 0.42, 0.28), 1.0)
	draw_line(center + Vector2(-radius, 0), center + Vector2(radius, 0), Color(0.2, 0.7, 0.42, 0.25), 1.0)
	draw_line(center + Vector2(0, -radius), center + Vector2(0, radius), Color(0.2, 0.7, 0.42, 0.25), 1.0)
	# sweep trail
	var direction := Vector2(cos(sweep), sin(sweep))
	for i in range(8, -1, -1):
		var a := sweep - i * 0.045
		var line_color := Color(GREEN.r, GREEN.g, GREEN.b, 0.05 + (8 - i) * 0.035)
		draw_line(center, center + Vector2(cos(a), sin(a)) * radius, line_color, 2.0)
	draw_line(center, center + direction * radius, GREEN, 2.0)
	draw_circle(center + direction * radius, 3.0, GREEN)
	# boat
	draw_circle(center, 4.0, Color(0.9, 0.95, 0.9, 1.0))
	draw_arc(center, 8.0, 0.0, TAU, 24, Color(0.6, 0.9, 0.7, 0.55), 1.0)
	# targets
	var targets := [main_pos, final_pos]
	var colors := [MAIN_COLOR, FINAL_COLOR]
	var names := ["白鹿镇码头", "烬冠岛"]
	var max_distance := maxf(main_pos.distance_to(boat_pos), final_pos.distance_to(boat_pos))
	if max_distance <= 1.0:
		max_distance = 1.0
	var map_scale := radius * 0.78 / max_distance
	for i in 2:
		if not revealed[i]:
			continue
		var relative: Vector2 = targets[i] - boat_pos
		var point: Vector2 = center + relative * map_scale
		var offset: Vector2 = point - center
		if offset.length() > radius * 0.82:
			point = center + offset.normalized() * radius * 0.82
		draw_circle(point, 7.0, Color(colors[i].r, colors[i].g, colors[i].b, 0.25))
		draw_circle(point, 4.0, colors[i])
		draw_circle(point, 2.0, Color(1, 1, 1, 0.85))
		draw_string(font, point + Vector2(9, -5), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, colors[i])
	# Keep the legend clear of the objective and skill bars.
	var legend := Vector2(16, center.y - 24)
	draw_string(font, legend, "龙潮雷达", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GREEN)
	for i in names.size():
		var row := legend + Vector2(3, 15 + i * 13)
		draw_circle(row, 2.5, colors[i])
		draw_string(font, row + Vector2(7, 3), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 7, colors[i])
	draw_string(font, legend + Vector2(0, 49), "按 [%s] 关闭" % Settings.binding_text("interact"), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.76, 0.94, 0.8))
