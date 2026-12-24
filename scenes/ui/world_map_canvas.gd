extends Control

# 世界地区总览画布：只绘制 7 个世界地区节点和 6 条连接道路，不展开局部地形。

const WORLD_BOUNDS := Rect2(0, 0, 1200, 520)
const NODE_SIZE := Vector2(180, 64)
const MAP_PADDING := 8.0
const ROUTE_FONT_SIZE := 4

const C_SEA := Color(0.0863, 0.1882, 0.2039, 1.0)
const C_LAND_MASS := Color(0.1608, 0.2392, 0.1804, 0.92)
const C_LAND_OUTLINE := Color(0.4627, 0.3922, 0.2275, 0.42)
const C_EMBER_MASS := Color(0.2275, 0.1490, 0.1294, 0.94)
const C_EMBER_OUTLINE := Color(0.5882, 0.2824, 0.2118, 0.58)
const C_BORDER := Color(0.7882, 0.6078, 0.3059, 1.0)
const C_BORDER_DARK := Color(0.4000, 0.2902, 0.1529, 1.0)
const C_CURRENT_FILL := Color(0.3020, 0.5804, 0.8000, 1.0)
const C_CURRENT_BORDER := Color(0.4667, 0.7216, 0.9098, 1.0)
const C_VISITED_FILL := Color(0.2392, 0.1765, 0.1137, 1.0)
const C_VISITED_BORDER := Color(0.7882, 0.6078, 0.3059, 1.0)
const C_UNVISITED_FILL := Color(0.1765, 0.1529, 0.1216, 1.0)
const C_UNVISITED_BORDER := Color(0.4627, 0.4196, 0.3569, 1.0)
const C_LOCKED_FILL := Color(0.1373, 0.1216, 0.1059, 1.0)
const C_LOCKED_BORDER := Color(0.3608, 0.3294, 0.2902, 1.0)
const C_LOCK_ICON := Color(0.7686, 0.7216, 0.6353, 1.0)
const C_ROUTE_LAND := Color(0.7882, 0.6078, 0.3059, 1.0)
const C_ROUTE_LAND_LIGHT := Color(0.9020, 0.7176, 0.4118, 0.78)
const C_ROUTE_OUTLINE := Color(0.0863, 0.0706, 0.0510, 0.96)
const C_SEA_ROUTE := Color(0.3608, 0.7216, 0.8039, 0.95)
const C_ROUTE_LOCKED := Color(0.4667, 0.4824, 0.4706, 0.62)
const C_GOAL := Color(0.9333, 0.7922, 0.4784, 1.0)
const C_TEXT := Color(0.9255, 0.8745, 0.7569, 1.0)
const C_CURRENT_TEXT := Color(0.9490, 0.9804, 1.0, 1.0)
const C_STATUS_CURRENT := Color(0.8078, 0.9176, 1.0, 1.0)
const C_STATUS_VISITED := Color(0.7725, 0.6745, 0.4980, 1.0)
const C_STATUS_MUTED := Color(0.5373, 0.4941, 0.4235, 1.0)

var _areas: Array[Dictionary] = []
var _routes: Array[Dictionary] = []
var state: Dictionary = {}
var _current_world_id := ""
var _current_route_id := ""
var _goal_world_id := ""
var _font: Font
var _bold_font: Font


func _ready() -> void:
	_ensure_fonts()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


func set_state(world_state: Dictionary) -> void:
	state = world_state
	_areas.clear()
	_routes.clear()
	var area_values = world_state.get("areas", [])
	if area_values is Array:
		for raw in area_values:
			if raw is Dictionary:
				_areas.append((raw as Dictionary).duplicate(true))
	var route_values = world_state.get("routes", [])
	if route_values is Array:
		for raw in route_values:
			if raw is Dictionary:
				_routes.append((raw as Dictionary).duplicate(true))
	_current_world_id = str(world_state.get("current_world_id", ""))
	_current_route_id = str(world_state.get("current_route_id", ""))
	_goal_world_id = str(world_state.get("goal_world_id", ""))
	queue_redraw()


func world_node_at(local_position: Vector2) -> Dictionary:
	if _areas.is_empty() or size.x <= 1.0 or size.y <= 1.0:
		return {}
	var xform := _transform_for_canvas()
	for index in range(_areas.size() - 1, -1, -1):
		var area: Dictionary = _areas[index]
		if _area_rect(area, xform).has_point(local_position):
			return area.duplicate(true)
	return {}


func world_route_at(local_position: Vector2) -> Dictionary:
	if _routes.is_empty() or size.x <= 1.0 or size.y <= 1.0:
		return {}
	var xform := _transform_for_canvas()
	for index in range(_routes.size() - 1, -1, -1):
		var route: Dictionary = _routes[index]
		var screen_points := _route_screen_points(route, xform)
		if screen_points.size() < 2:
			continue
		if _route_label_rect(route, screen_points).has_point(local_position):
			return route.duplicate(true)
		if _distance_to_polyline(local_position, screen_points) <= 4.5:
			return route.duplicate(true)
	return {}


func world_node_center(world_id: String) -> Vector2:
	var xform := _transform_for_canvas()
	for area in _areas:
		if str(area.get("id", "")) == world_id:
			return _area_rect(area, xform).get_center()
	return Vector2(-1.0, -1.0)


func world_route_center(route_id: String) -> Vector2:
	var xform := _transform_for_canvas()
	for route in _routes:
		if str(route.get("id", "")) == route_id:
			var screen_points := _route_screen_points(route, xform)
			if not screen_points.is_empty():
				return _polyline_midpoint(screen_points)
	return Vector2(-1.0, -1.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), C_SEA, true)
	if _areas.is_empty() or size.x <= 1.0 or size.y <= 1.0:
		_draw_border()
		return
	var xform := _transform_for_canvas()
	_draw_backdrop(xform)
	_draw_routes(xform)
	_draw_route_labels(xform)
	_draw_areas(xform)
	_draw_compass()
	_draw_border()


func _draw_backdrop(xform: Dictionary) -> void:
	var main_land := PackedVector2Array([
		Vector2(60, 220), Vector2(160, 70), Vector2(310, 105), Vector2(430, 70),
		Vector2(650, 70), Vector2(780, 110), Vector2(930, 160), Vector2(1030, 290),
		Vector2(960, 360), Vector2(780, 375), Vector2(700, 440), Vector2(560, 500),
		Vector2(420, 470), Vector2(340, 400), Vector2(160, 395), Vector2(70, 320),
	])
	var ember_land := PackedVector2Array([
		Vector2(940, 395), Vector2(1010, 350), Vector2(1105, 360),
		Vector2(1160, 415), Vector2(1135, 475), Vector2(1040, 495),
		Vector2(950, 460),
	])
	_draw_world_polygon(main_land, xform, C_LAND_MASS, C_LAND_OUTLINE)
	_draw_world_polygon(ember_land, xform, C_EMBER_MASS, C_EMBER_OUTLINE)


func _draw_world_polygon(
	polygon: PackedVector2Array,
	xform: Dictionary,
	fill: Color,
	outline: Color,
) -> void:
	var screen_points := _xform_points(polygon, xform)
	draw_colored_polygon(screen_points, fill)
	var closed := screen_points.duplicate()
	closed.append(screen_points[0])
	draw_polyline(closed, outline, 0.9, true)


func _draw_routes(xform: Dictionary) -> void:
	for route in _routes:
		var screen_points := _route_screen_points(route, xform)
		if screen_points.size() < 2:
			continue
		var is_sea := str(route.get("kind", "land")) == "sea"
		var current := bool(route.get("current", false))
		var unlocked := bool(route.get("unlocked", true))
		if is_sea:
			_draw_sea_route(screen_points, current, unlocked)
		else:
			_draw_land_route(screen_points, current)


func _draw_land_route(points: PackedVector2Array, current: bool) -> void:
	if current:
		draw_polyline(points, _alpha(C_CURRENT_BORDER, 0.30), 4.4, false)
		draw_polyline(points, C_CURRENT_FILL, 2.3, false)
		draw_polyline(points, C_CURRENT_BORDER, 0.65, false)
		return
	draw_polyline(points, C_ROUTE_OUTLINE, 3.4, false)
	draw_polyline(points, C_ROUTE_LAND, 1.9, false)
	draw_polyline(points, C_ROUTE_LAND_LIGHT, 0.55, false)


func _draw_sea_route(points: PackedVector2Array, current: bool, unlocked: bool) -> void:
	if current:
		_draw_dashed_polyline(points, _alpha(C_CURRENT_BORDER, 0.32), 3.8, 3.2, 2.6)
		_draw_dashed_polyline(points, C_CURRENT_FILL, 2.1, 3.2, 2.6)
		return
	if unlocked:
		_draw_dashed_polyline(points, C_ROUTE_OUTLINE, 2.7, 3.0, 2.6)
		_draw_dashed_polyline(points, C_SEA_ROUTE, 1.4, 3.0, 2.6)
		return
	_draw_dashed_polyline(points, C_ROUTE_LOCKED, 1.3, 2.8, 2.6)


func _draw_route_labels(xform: Dictionary) -> void:
	for route in _routes:
		var screen_points := _route_screen_points(route, xform)
		if screen_points.size() < 2:
			continue
		var label := str(route.get("label", ""))
		if label.is_empty():
			continue
		var is_sea := str(route.get("kind", "land")) == "sea"
		var current := bool(route.get("current", false))
		var unlocked := bool(route.get("unlocked", true))
		var label_rect := _route_label_rect(route, screen_points)
		var border := Color(0.40, 0.29, 0.15, 0.95)
		var text_color := C_TEXT
		if current:
			border = C_CURRENT_BORDER
			text_color = Color(0.86, 0.95, 1.0, 1.0)
		elif is_sea and unlocked:
			border = Color(0.29, 0.60, 0.67, 0.95)
			text_color = Color(0.60, 0.87, 0.92, 1.0)
		elif not unlocked:
			border = C_LOCKED_BORDER
			text_color = C_STATUS_MUTED
		var box := _style_box(Color(0.075, 0.063, 0.047, 0.96), border, 1, 3)
		draw_style_box(box, label_rect)
		_draw_centered_text(label_rect.get_center(), label, ROUTE_FONT_SIZE, text_color, false)


func _draw_areas(xform: Dictionary) -> void:
	for area in _areas:
		var rect := _area_rect(area, xform)
		var current := bool(area.get("current", false))
		var unlocked := bool(area.get("unlocked", true))
		var visited := bool(area.get("visited", false))
		var goal := bool(area.get("goal", false))
		if current:
			var glow := _style_box(_alpha(C_CURRENT_BORDER, 0.14), _alpha(C_CURRENT_BORDER, 0.88), 1, 4)
			draw_style_box(glow, rect.grow(2.2))
			var inner_glow := _style_box(Color(0.0, 0.0, 0.0, 0.0), _alpha(C_CURRENT_BORDER, 0.52), 1, 3)
			draw_style_box(inner_glow, rect.grow(1.0))

		var fill := C_UNVISITED_FILL
		var border := C_UNVISITED_BORDER
		var name_color := C_STATUS_MUTED
		var status_color := C_STATUS_MUTED
		var status := "未到访"
		if current:
			fill = C_CURRENT_FILL
			border = C_CURRENT_BORDER
			name_color = C_CURRENT_TEXT
			status_color = C_STATUS_CURRENT
			status = "当前地区"
		elif not unlocked:
			fill = C_LOCKED_FILL
			border = C_LOCKED_BORDER
			name_color = Color(0.5451, 0.5098, 0.4667, 1.0)
			status = "未解锁"
		elif visited:
			fill = C_VISITED_FILL
			border = C_VISITED_BORDER
			name_color = C_TEXT
			status_color = C_STATUS_VISITED
			status = "已到访"

		var box := _style_box(fill, border, 1, 3)
		box.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
		box.shadow_size = 2
		draw_style_box(box, rect)

		var name_center := Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.37)
		var status_center := Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.73)
		_draw_centered_text(name_center, str(area.get("name", "")), 7, name_color, true)
		_draw_centered_text(status_center, status, 4, status_color, false)

		if goal:
			_draw_goal_diamond(Vector2(rect.end.x - 1.0, rect.position.y + 1.0))
		if not unlocked and not current:
			_draw_lock_icon(Vector2(rect.end.x - 6.0, rect.position.y + 5.5))


func _draw_goal_diamond(center: Vector2) -> void:
	var outer := PackedVector2Array([
		center + Vector2(0.0, -3.8), center + Vector2(3.8, 0.0),
		center + Vector2(0.0, 3.8), center + Vector2(-3.8, 0.0),
	])
	var inner := PackedVector2Array([
		center + Vector2(0.0, -2.4), center + Vector2(2.4, 0.0),
		center + Vector2(0.0, 2.4), center + Vector2(-2.4, 0.0),
	])
	draw_colored_polygon(outer, Color(0.07, 0.055, 0.04, 0.98))
	draw_colored_polygon(inner, C_GOAL)


func _draw_lock_icon(center: Vector2) -> void:
	draw_arc(center + Vector2(0.0, -1.3), 1.8, PI, TAU, 8, C_LOCK_ICON, 0.9, false)
	draw_rect(Rect2(center + Vector2(-2.4, -0.5), Vector2(4.8, 3.8)), C_LOCK_ICON, true)


func _draw_compass() -> void:
	var n_center := Vector2(size.x - 12.0, 8.0)
	_draw_centered_text(n_center, "N", 5, C_GOAL, true)
	var tip := n_center + Vector2(0.0, 5.5)
	var arrow := PackedVector2Array([
		tip,
		tip + Vector2(-2.1, -3.8),
		tip + Vector2(0.0, -2.5),
		tip + Vector2(2.1, -3.8),
	])
	draw_colored_polygon(arrow, C_GOAL)
	draw_line(tip + Vector2(0.0, 0.5), tip + Vector2(0.0, 8.0), _alpha(C_GOAL, 0.76), 0.8, false)


func _draw_border() -> void:
	draw_rect(Rect2(0.5, 0.5, size.x - 1.0, size.y - 1.0), _alpha(C_BORDER_DARK, 0.95), false, 1.0)
	draw_rect(Rect2(1.5, 1.5, size.x - 3.0, size.y - 3.0), _alpha(C_BORDER, 0.26), false, 1.0)


func _transform_for_canvas() -> Dictionary:
	var usable := Vector2(maxf(size.x - MAP_PADDING * 2.0, 1.0), maxf(size.y - MAP_PADDING * 2.0, 1.0))
	var map_scale := minf(usable.x / WORLD_BOUNDS.size.x, usable.y / WORLD_BOUNDS.size.y)
	var drawn_size := WORLD_BOUNDS.size * map_scale
	var offset := (size - drawn_size) * 0.5 - WORLD_BOUNDS.position * map_scale
	return {
		"scale": map_scale,
		"offset": offset,
	}


func _area_rect(area: Dictionary, xform: Dictionary) -> Rect2:
	var center: Vector2 = area.get("pos", Vector2.ZERO) * float(xform["scale"]) + (xform["offset"] as Vector2)
	var rect_size := NODE_SIZE * float(xform["scale"])
	return Rect2(center - rect_size * 0.5, rect_size)


func _route_screen_points(route: Dictionary, xform: Dictionary) -> PackedVector2Array:
	var result := PackedVector2Array()
	var raw_points = route.get("pts", PackedVector2Array())
	if raw_points is PackedVector2Array:
		for point in raw_points:
			result.append(point * float(xform["scale"]) + (xform["offset"] as Vector2))
	return result


func _route_label_rect(route: Dictionary, screen_points: PackedVector2Array) -> Rect2:
	var center := _polyline_midpoint(screen_points)
	var text_size := _measure_text(str(route.get("label", "")), ROUTE_FONT_SIZE, false)
	var rect_size := Vector2(text_size.x + 6.0, 8.0)
	return Rect2(center - rect_size * 0.5, rect_size)


func _xform_points(points: PackedVector2Array, xform: Dictionary) -> PackedVector2Array:
	var result := PackedVector2Array()
	result.resize(points.size())
	for index in points.size():
		result[index] = points[index] * float(xform["scale"]) + (xform["offset"] as Vector2)
	return result


func _polyline_midpoint(points: PackedVector2Array) -> Vector2:
	if points.is_empty():
		return Vector2.ZERO
	var total := 0.0
	for index in range(points.size() - 1):
		total += points[index].distance_to(points[index + 1])
	if total <= 0.001:
		return points[0]
	var target := total * 0.5
	var walked := 0.0
	for index in range(points.size() - 1):
		var segment_length := points[index].distance_to(points[index + 1])
		if walked + segment_length >= target:
			if segment_length <= 0.001:
				return points[index]
			return points[index].lerp(points[index + 1], (target - walked) / segment_length)
		walked += segment_length
	return points[points.size() - 1]


func _distance_to_polyline(point: Vector2, points: PackedVector2Array) -> float:
	var best := INF
	for index in range(points.size() - 1):
		best = minf(best, _distance_to_segment(point, points[index], points[index + 1]))
	return best


func _distance_to_segment(point: Vector2, start: Vector2, end: Vector2) -> float:
	var segment := end - start
	var length_squared := segment.length_squared()
	if length_squared <= 0.0001:
		return point.distance_to(start)
	var t := clampf((point - start).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_to(start + segment * t)


func _draw_dashed_polyline(
	points: PackedVector2Array,
	color: Color,
	width: float,
	dash: float,
	gap: float,
) -> void:
	for index in range(points.size() - 1):
		var from := points[index]
		var to := points[index + 1]
		var length := from.distance_to(to)
		if length <= 0.01:
			continue
		var direction := (to - from) / length
		var cursor := 0.0
		while cursor < length:
			var segment_end := minf(cursor + dash, length)
			draw_line(from + direction * cursor, from + direction * segment_end, color, width, false)
			cursor += dash + gap


func _draw_centered_text(center: Vector2, text: String, font_size: int, color: Color, bold: bool) -> void:
	if text.is_empty():
		return
	_ensure_fonts()
	var font: Font = _bold_font if bold else _font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline := Vector2(center.x - text_size.x * 0.5, center.y + text_size.y * 0.32)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _measure_text(text: String, font_size: int, bold: bool) -> Vector2:
	_ensure_fonts()
	var font: Font = _bold_font if bold else _font
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)


func _ensure_fonts() -> void:
	if _font == null:
		_font = UISkin.body_font()
	if _bold_font == null:
		_bold_font = UISkin.title_font()


func _style_box(fill: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	return box


func _alpha(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, alpha)
