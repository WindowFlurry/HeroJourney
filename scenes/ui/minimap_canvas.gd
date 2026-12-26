extends Control

# 小地图绘制画布：固定北朝上，只绘制预定义的简化区域几何与导航标记。

const C_PANEL := Color(0.1216, 0.1020, 0.0784, 1.0)
const C_PANEL_LIGHT := Color(0.1686, 0.1294, 0.0941, 1.0)
const C_BORDER := Color(0.7882, 0.6078, 0.3059, 1.0)
const C_BORDER_DARK := Color(0.4000, 0.2902, 0.1529, 1.0)
const C_LAND := Color(0.2314, 0.2980, 0.2000, 1.0)
const C_LAND_DARK := Color(0.1882, 0.2549, 0.1922, 1.0)
const C_WATER := Color(0.1373, 0.3059, 0.3216, 1.0)
const C_WATER_LIGHT := Color(0.2902, 0.5686, 0.6078, 1.0)
const C_ROAD := Color(0.6902, 0.5373, 0.3020, 1.0)
const C_ROAD_LIGHT := Color(0.8667, 0.7059, 0.4235, 1.0)
const C_STRUCTURE := Color(0.2431, 0.1882, 0.1294, 1.0)
const C_STRUCTURE_LINE := Color(0.5529, 0.4275, 0.2863, 1.0)
const C_HAZARD := Color(0.6902, 0.1922, 0.1059, 1.0)
const C_HAZARD_HOT := Color(0.9725, 0.5098, 0.1961, 1.0)
const C_PLAYER := Color(0.4392, 0.8627, 0.9216, 1.0)
const C_PLAYER_OUTLINE := Color(0.0706, 0.2588, 0.3059, 1.0)
const C_OBJECTIVE := Color(0.9333, 0.7922, 0.4784, 1.0)
const C_EXIT := Color(0.4078, 0.6157, 0.3490, 1.0)
const C_SAFE := Color(0.9020, 0.4588, 0.1843, 1.0)
const C_BOSS := Color(0.7569, 0.2627, 0.1922, 1.0)
const C_UNKNOWN := Color(0.5373, 0.4941, 0.4235, 1.0)
const C_OPTIONAL := Color(0.5843, 0.5529, 0.5059, 1.0)
const C_FACILITY := Color(0.8235, 0.6824, 0.3961, 1.0)
const C_FOG := Color(0.0471, 0.0392, 0.0314, 1.0)
const C_COMPLETED := Color(0.5608, 0.8588, 0.5529, 1.0)
const C_COMPLETED_CHECK := Color(0.7451, 0.9608, 0.7098, 1.0)
const C_CARPET := Color(0.4902, 0.1765, 0.1882, 1.0)

var state: Dictionary = {}
var is_full_map := false

var _font: Font
var _hover_candidates: Array[Dictionary] = []
var _selection: Dictionary = {}
var _terrain_textures: Dictionary = {}
const ATLAS := {
	"grayfir_village": preload("res://scenes/visual/assets/field_atlas/grayfir_village.png"),
	"east_gate": preload("res://scenes/visual/assets/field_atlas/east_gate.png"),
	"white_deer_town": preload("res://scenes/visual/assets/field_atlas/white_deer_town.png"),
	"sacred_valley": preload("res://scenes/visual/assets/field_atlas/sacred_valley.png"),
	"route_101": preload("res://scenes/visual/assets/field_atlas/route_101.png"),
	"route_110": preload("res://scenes/visual/assets/field_atlas/route_110.png"),
	"route_120": preload("res://scenes/visual/assets/field_atlas/route_120.png"),
	"route_130": preload("res://scenes/visual/assets/field_atlas/route_130.png"),
	"route_140": preload("res://scenes/visual/assets/field_atlas/route_140.png"),
	"birch_woodland": preload("res://scenes/visual/assets/field_atlas/birch_woodland.png"),
	"coast": preload("res://scenes/visual/assets/field_atlas/coast.png"),
	"wreck_interior": preload("res://scenes/visual/assets/field_atlas/wreck_interior.png"),
	"lighthouse_interior": preload("res://scenes/visual/assets/field_atlas/lighthouse_interior.png"),
	"final_island": preload("res://scenes/visual/assets/field_atlas/final_island.png"),
}


func _ready() -> void:
	_font = UISkin.body_font()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_STOP if is_full_map else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func set_state(new_state: Dictionary) -> void:
	state = new_state
	queue_redraw()


func select_marker(marker: Dictionary) -> void:
	_selection = marker
	queue_redraw()


func marker_at(local_position: Vector2) -> Dictionary:
	for index in range(_hover_candidates.size() - 1, -1, -1):
		var candidate: Dictionary = _hover_candidates[index]
		if local_position.distance_to(candidate.get("screen_pos", Vector2.ZERO)) <= float(candidate.get("radius", 5.0)):
			return candidate
	return {}


func get_hover_candidates() -> Array[Dictionary]:
	return _hover_candidates.duplicate(true)


func _draw() -> void:
	_hover_candidates.clear()
	draw_rect(Rect2(Vector2.ZERO, size), C_PANEL_LIGHT, true)
	var region: Dictionary = state.get("region", {})
	if region.is_empty() or size.x <= 1.0 or size.y <= 1.0:
		_draw_border()
		return
	var xform := _transform_for(state)
	_draw_base(region)
	_draw_terrain(region, xform)
	if not ATLAS.has(region.id):
		_draw_roads(region, xform)
	elif region.id == "birch_woodland":
		var bridge := preload("res://scenes/visual/assets/birch/bridge_whole.png") if Global.bridge_repaired else preload("res://scenes/visual/assets/birch/bridge_broken.png")
		var extent := bridge.get_size() * float(xform.scale)
		draw_texture_rect(bridge, Rect2(_to_screen(Vector2(400, 1216), xform) - extent * 0.5, extent), false)
	_draw_hazards(region, xform)
	_draw_fog(region, xform)
	_draw_escort_route(region, xform)
	_draw_danger_rects(region, xform)
	_draw_arena(region, xform)
	_draw_all_markers(region, xform)
	_draw_objective(xform)
	_draw_player(xform)
	if is_full_map and not _selection.is_empty():
		_draw_selection(_selection.screen_pos, maxf(8, _selection.radius + 2))
	_draw_border()


func _draw_selection(center: Vector2, radius: float) -> void:
	var gold := Color("ffe19a")
	draw_circle(center, radius, Color(gold, 0.12))
	draw_arc(center, radius, 0, TAU, 32, Color("241b14"), 3.0)
	draw_arc(center, radius, 0, TAU, 32, gold, 1.0)
	for axis in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		draw_line(center + axis * radius, center + axis * (radius + 3), gold, 1.0)


func _draw_base(region: Dictionary) -> void:
	var base_name := str(region.get("base", "land"))
	var base_color := C_LAND_DARK
	match base_name:
		"water":
			base_color = Color(0.0706, 0.1765, 0.2157, 1.0)
		"interior":
			base_color = Color(0.1059, 0.0902, 0.0745, 1.0)
		"volcano":
			base_color = Color(0.1373, 0.0941, 0.0863, 1.0)
		_:
			base_color = C_LAND_DARK
	var region_id := str(region.get("id", ""))
	if base_name == "land":
		match region_id:
			"route_140", "ember_crown_island":
				base_color = Color(0.1529, 0.1059, 0.0863, 1.0)
			"coast", "final_island":
				base_color = Color(0.1216, 0.1725, 0.1765, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), base_color, true)


func _draw_terrain(region: Dictionary, xform: Dictionary) -> void:
	if ATLAS.has(region.id):
		var area: Rect2 = region.bounds
		var rect := Rect2(_to_screen(area.position, xform), area.size * float(xform.scale))
		draw_rect(Rect2(Vector2.ZERO, size), Color("142022"))
		draw_texture_rect(ATLAS[region.id], rect, false)
		draw_rect(rect, Color("a89361"), false, 1.0)
		return
	var terrain_path := str(region.get("terrain_texture", ""))
	if not terrain_path.is_empty():
		var texture := _terrain_texture(terrain_path)
		if texture != null:
			var bounds: Rect2 = region.get("bounds", Rect2())
			var top_left := _to_screen(bounds.position, xform)
			draw_texture_rect(texture, Rect2(top_left, bounds.size * float(xform["scale"])), false)
	var land_color: Color = region.get("land_color", C_LAND)
	if region.get("base") == "interior":
		land_color = Color("52545a") if region.id == "monastery" else Color("73523e")
	if region.id == "sea_route":
		draw_texture_rect(preload("res://scenes/visual/assets/tide/swell.png"), Rect2(Vector2.ZERO, size), false, Color(0.7, 0.84, 0.88))
	var outline := _alpha(C_ROAD_LIGHT, 0.42)
	for polygon in region.get("land", []):
		_draw_filled_polygon(polygon, xform, land_color, outline, 0.7)
	for ellipse in region.get("land_circles", []):
		var center: Vector2 = ellipse.get("center", Vector2.ZERO)
		var radii: Vector2 = ellipse.get("radii", Vector2.ONE * float(ellipse.get("radius", 32.0)))
		_draw_world_ellipse(center, radii, xform, land_color, _alpha(C_ROAD_LIGHT, 0.30))
	for rect in region.get("land_rects", []):
		_draw_world_rect(rect, xform, land_color, true, _alpha(C_ROAD_LIGHT, 0.34))
		var room := Rect2(_to_screen(rect.position, xform), rect.size * float(xform.scale))
		if room.size.x > 10 and room.size.y > 10:
			draw_rect(room.grow(-2), Color(0.08, 0.06, 0.06, 0.42), false, 1.0)
			for y in range(5, int(room.size.y) - 2, 5):
				var a := room.position + Vector2(2, y)
				draw_line(a, a + Vector2(room.size.x - 4, 0), Color(0, 0, 0, 0.14))
				for x in range(6 + y % 10, int(room.size.x) - 4, 11):
					draw_line(a + Vector2(x, 0), a + Vector2(x, -4), Color(0, 0, 0, 0.14))
	for polygon in region.get("water", []):
		_draw_filled_polygon(polygon, xform, C_WATER, _alpha(C_WATER_LIGHT, 0.72), 0.8)
	for ellipse in region.get("water_circles", []):
		var center: Vector2 = ellipse.get("center", Vector2.ZERO)
		var radii: Vector2 = ellipse.get("radii", Vector2.ONE * float(ellipse.get("radius", 32.0)))
		_draw_world_ellipse(center, radii, xform, C_WATER, _alpha(C_WATER_LIGHT, 0.80))
	for rect in region.get("blocks", []):
		_draw_world_rect(rect, xform, C_STRUCTURE, true, C_STRUCTURE_LINE)
	for reef in region.get("reefs", []):
		var reef_pos := _to_screen(reef.get("center", Vector2.ZERO), xform)
		var reef_radius := maxf(float(reef.get("radius", 80.0)) * float(xform["scale"]), 0.9)
		var extent := Vector2(2.4, 1.8) * reef_radius
		draw_texture_rect(preload("res://scenes/visual/assets/tide/reef1.png"), Rect2(reef_pos - extent * 0.5, extent), false)


func _draw_roads(region: Dictionary, xform: Dictionary) -> void:
	var px_scale := float(xform["scale"])
	for raw in region.get("roads", []):
		if not (raw is Dictionary):
			continue
		var road: Dictionary = raw
		var kind := str(road.get("kind", "road"))
		if kind == "escort":
			continue
		var pts: PackedVector2Array = _xform_points(road.get("pts", PackedVector2Array()), xform)
		if pts.size() < 2:
			continue
		var width := maxf(float(road.get("width", 12.0)) * px_scale, 0.9)
		if kind == "water":
			draw_polyline(pts, _alpha(C_WATER, 0.95), width + 1.3, false)
			draw_polyline(pts, C_WATER_LIGHT, width, false)
			continue
		if kind == "carpet":
			draw_polyline(pts, Color(0.0784, 0.0549, 0.0431, 0.95), width + 1.2, false)
			draw_polyline(pts, C_CARPET, width, false)
			draw_polyline(pts, _alpha(C_ROAD_LIGHT, 0.72), maxf(width * 0.25, 0.65), false)
			continue
		var outline := _alpha(Color(0.0706, 0.0549, 0.0392, 1.0), 0.95)
		draw_polyline(pts, outline, width + 1.4, false)
		draw_polyline(pts, C_ROAD, width, false)
		if kind != "bridge":
			draw_polyline(pts, _alpha(C_ROAD_LIGHT, 0.68), maxf(width * 0.28, 0.65), false)


func _draw_hazards(region: Dictionary, xform: Dictionary) -> void:
	for rect in region.get("hazards", []):
		_draw_world_rect(rect, xform, C_HAZARD, true, C_HAZARD_HOT)


func _draw_fog(region: Dictionary, xform: Dictionary) -> void:
	var cell := float(region.get("fog_cell", 64.0))
	if cell <= 0.0:
		return
	var bounds: Rect2 = region.get("bounds", Rect2())
	var explored = state.get("explored", {})
	if not (explored is Dictionary) or bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return
	var view_rect: Rect2 = xform.get("view_rect", bounds)
	var visible_world := view_rect.intersection(bounds)
	if visible_world.size.x <= 0.0 or visible_world.size.y <= 0.0:
		return
	var cols := maxi(ceili(bounds.size.x / cell), 1)
	var rows := maxi(ceili(bounds.size.y / cell), 1)
	var first_col := clampi(floori((visible_world.position.x - bounds.position.x) / cell), 0, cols - 1)
	var last_col := clampi(floori((visible_world.end.x - 0.001 - bounds.position.x) / cell), 0, cols - 1)
	var first_row := clampi(floori((visible_world.position.y - bounds.position.y) / cell), 0, rows - 1)
	var last_row := clampi(floori((visible_world.end.y - 0.001 - bounds.position.y) / cell), 0, rows - 1)
	var px_scale := float(xform["scale"])
	var offset: Vector2 = xform["offset"]
	for cy in range(first_row, last_row + 1):
		for cx in range(first_col, last_col + 1):
			var index := cy * cols + cx
			if explored.has(index):
				continue
			var world_cell := Rect2(
				bounds.position + Vector2(cx, cy) * cell,
				Vector2(cell, cell)
			).intersection(bounds)
			var screen_rect := Rect2(world_cell.position * px_scale + offset, world_cell.size * px_scale)
			draw_rect(screen_rect, _alpha(C_FOG, 0.42), true)


func _draw_escort_route(region: Dictionary, xform: Dictionary) -> void:
	if bool(state.get("escort_complete", false)):
		return
	for raw in region.get("roads", []):
		if not (raw is Dictionary) or str(raw.get("kind", "")) != "escort":
			continue
		var pts := _xform_points(raw.get("pts", PackedVector2Array()), xform)
		if pts.size() < 2:
			continue
		var active := bool(state.get("escort_active", false))
		var color := _alpha(C_SAFE if active else C_OBJECTIVE, 0.86 if active else 0.46)
		_draw_dashed_polyline(pts, _alpha(C_FOG, 0.76), 2.4, 3.2, 2.4)
		_draw_dashed_polyline(pts, color, 1.4, 2.8, 2.6)
	var end_value = region.get("escort_end", null)
	if bool(state.get("escort_active", false)) and end_value is Vector2:
		var end_screen := _to_screen(end_value, xform)
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
		draw_arc(end_screen, 4.0 + pulse * 1.4, 0.0, TAU, 18, _alpha(C_SAFE, 0.65 + pulse * 0.3), 1.1, false)


func _draw_arena(region: Dictionary, xform: Dictionary) -> void:
	if not bool(state.get("boss_active", false)):
		return
	var arena_value = region.get("arena", null)
	if not (arena_value is Rect2):
		return
	var arena: Rect2 = arena_value
	var color := _alpha(C_BOSS, 0.92)
	var fill := _alpha(C_BOSS, 0.11)
	var top_left := _to_screen(arena.position, xform)
	var screen_rect := Rect2(top_left, arena.size * float(xform["scale"]))
	draw_rect(screen_rect, fill, true)
	_draw_dashed_rect(screen_rect, color, 1.0, 3.0, 2.0)


func _draw_danger_rects(region: Dictionary, xform: Dictionary) -> void:
	var px_scale := float(xform["scale"])
	var offset: Vector2 = xform["offset"]
	for raw in state.get("danger_rects", []):
		if raw is Rect2:
			var rect: Rect2 = raw
			var screen_rect := Rect2(rect.position * px_scale + offset, rect.size * px_scale)
			draw_rect(screen_rect, _alpha(C_BOSS, 0.11), true)
			_draw_dashed_rect(screen_rect, _alpha(C_BOSS, 0.78), 0.9, 3.0, 2.0)
	var encounter_value = region.get("encounter_rect", null)
	if encounter_value is Rect2:
		var encounter: Rect2 = encounter_value
		var screen_encounter := Rect2(encounter.position * px_scale + offset, encounter.size * px_scale)
		var locked := bool(state.get("encounter_locked", false))
		var color := _alpha(C_BOSS, 0.88) if locked else Color(0.47, 0.20, 0.15, 0.52)
		draw_rect(screen_encounter, _alpha(C_BOSS, 0.07 if locked else 0.015), true)
		_draw_dashed_rect(screen_encounter, color, 0.95 if locked else 0.6, 4.0, 2.6)


func _terrain_texture(path: String) -> Texture2D:
	if not _terrain_textures.has(path):
		_terrain_textures[path] = load(path)
	return _terrain_textures[path] as Texture2D


func _draw_soft_glow(center: Vector2, radius: float, color: Color, k: float) -> void:
	var r := radius * k
	draw_circle(center, r * 2.05, _alpha(color, 0.10))
	draw_circle(center, r * 1.55, _alpha(color, 0.16))


func _draw_check_badge(center: Vector2, radius: float, k: float) -> void:
	var r := radius * k
	draw_circle(center, r * 1.15, Color(0.0784, 0.2196, 0.1216, 0.98))
	draw_arc(center, r * 1.15, 0.0, TAU, 14, C_COMPLETED, maxf(0.7, 0.55 * k), false)
	var check := PackedVector2Array([
		center + Vector2(-r * 0.46, r * 0.04),
		center + Vector2(-r * 0.12, r * 0.38),
		center + Vector2(r * 0.50, -r * 0.36),
	])
	draw_polyline(check, C_COMPLETED_CHECK, maxf(0.8, 0.68 * k), true)


func _draw_completed_task(center: Vector2, k: float) -> void:
	_draw_soft_glow(center, 4.1, C_OBJECTIVE, k)
	var r := 3.2 * k
	draw_arc(center, r + 1.5 * k, 0.0, TAU, 18, _alpha(C_OBJECTIVE, 0.85), maxf(0.7, 0.75 * k), false)
	var diamond := PackedVector2Array([
		center + Vector2(0.0, -r), center + Vector2(r, 0.0),
		center + Vector2(0.0, r), center + Vector2(-r, 0.0),
	])
	draw_colored_polygon(diamond, C_FACILITY)
	draw_polyline(_closed(diamond), Color(1.0, 0.96, 0.84, 0.95), maxf(0.7, 0.75 * k), true)
	_draw_check_badge(center + Vector2(r * 0.88, -r * 0.88), 2.0, k)


func _draw_uncompleted_task(center: Vector2, k: float) -> void:
	var r := 2.9 * k
	var diamond := PackedVector2Array([
		center + Vector2(0.0, -r), center + Vector2(r, 0.0),
		center + Vector2(0.0, r), center + Vector2(-r, 0.0),
	])
	draw_colored_polygon(diamond, _alpha(C_FOG, 0.84))
	draw_polyline(_closed(diamond), _alpha(C_FACILITY, 0.58), maxf(0.7, 0.8 * k), true)
	draw_circle(center, maxf(0.8, 0.9 * k), _alpha(C_FACILITY, 0.45))


func _draw_completed_circle(center: Vector2, color: Color, k: float) -> void:
	_draw_soft_glow(center, 4.0, C_OBJECTIVE, k)
	var r := 3.0 * k
	draw_arc(center, r + 1.4 * k, 0.0, TAU, 18, _alpha(C_OBJECTIVE, 0.85), maxf(0.7, 0.75 * k), false)
	draw_circle(center, r, color)
	draw_arc(center, r, 0.0, TAU, 16, Color(0.94, 1.0, 1.0, 0.88), maxf(0.6, 0.6 * k), false)
	draw_line(center + Vector2(-r * 0.42, 0.0), center + Vector2(r * 0.42, 0.0), Color(0.07, 0.2, 0.24, 0.95), maxf(0.7, 0.8 * k), false)
	draw_line(center + Vector2(0.0, -r * 0.42), center + Vector2(0.0, r * 0.42), Color(0.07, 0.2, 0.24, 0.95), maxf(0.7, 0.8 * k), false)
	_draw_check_badge(center + Vector2(r * 0.92, -r * 0.92), 2.0, k)


func _draw_uncompleted_circle(center: Vector2, color: Color, k: float) -> void:
	var r := 2.6 * k
	draw_circle(center, r, _alpha(C_FOG, 0.72))
	draw_arc(center, r, 0.0, TAU, 14, _alpha(color, 0.84), maxf(0.7, 0.8 * k), false)
	draw_line(center + Vector2(-r * 0.48, 0.0), center + Vector2(r * 0.48, 0.0), _alpha(color, 0.78), maxf(0.6, 0.7 * k), false)
	draw_line(center + Vector2(0.0, -r * 0.48), center + Vector2(0.0, r * 0.48), _alpha(color, 0.78), maxf(0.6, 0.7 * k), false)


func _draw_all_markers(region: Dictionary, xform: Dictionary) -> void:
	var markers: Array = state.get("markers", [])
	var explored = state.get("explored", {})
	var icon_scale := 1.65 if is_full_map else 1.0
	for marker in markers:
		if not (marker is Dictionary):
			continue
		var kind := str(marker.get("kind", ""))
		if kind in ["facility", "profession", "mirror", "dock", "key", "optional"]:
			if str(marker.get("visibility", "always")) == "explored" and not _is_explored_at(region, explored, marker.get("pos", Vector2.ZERO)):
				continue
			_draw_simple_marker(marker, xform, icon_scale)
	for marker in markers:
		if not (marker is Dictionary):
			continue
		var kind := str(marker.get("kind", ""))
		if kind in ["exit", "safe"]:
			_draw_waypoint_marker(marker, xform, icon_scale)
	for marker in markers:
		if not (marker is Dictionary) or str(marker.get("kind", "")) != "boss":
			continue
		_draw_boss_marker(marker, xform, icon_scale)
	for marker in markers:
		if not (marker is Dictionary) or str(marker.get("kind", "")) != "unknown":
			continue
		_draw_unknown_marker(marker, region, xform, icon_scale)


func _draw_symbol(center: Vector2, rows: Array, color: Color) -> void:
	var unit := 1.4 if is_full_map else 0.85
	draw_circle(center, 4.6 * unit, Color("191b1e"))
	draw_arc(center, 4.6 * unit, 0, TAU, 20, color.darkened(0.28), 0.7)
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				draw_rect(Rect2(center + Vector2(x - 3.5, y - 3.5) * unit, Vector2.ONE * unit), color)


func _draw_simple_marker(marker: Dictionary, xform: Dictionary, k: float) -> void:
	var kind := str(marker.get("kind", ""))
	var screen_pos := _to_screen(marker.get("pos", Vector2.ZERO), xform)
	if not _inside_map(screen_pos, 2.0):
		return
	match kind:
		"profession":
			var color: Color = marker.get("color", C_FACILITY)
			draw_circle(screen_pos, 2.8 * k, _alpha(C_FOG, 0.92))
			draw_arc(screen_pos, 2.8 * k, 0.0, TAU, 16, color, 1.1 * k, false)
			draw_circle(screen_pos, 1.05 * k, color)
		"mirror", "key":
			var completed := bool(marker.get("completed", marker.get("active", false)))
			if completed:
				_draw_completed_circle(screen_pos, C_PLAYER, k)
			else:
				_draw_uncompleted_circle(screen_pos, C_UNKNOWN, k)
		"dock":
			var active := bool(marker.get("active", false))
			var color := C_PLAYER if active else C_UNKNOWN
			draw_circle(screen_pos, 2.5 * k, _alpha(C_FOG, 0.88))
			draw_arc(screen_pos, 2.5 * k, 0.0, TAU, 14, color, 1.0 * k, false)
			draw_line(screen_pos + Vector2(-1.3, 0) * k, screen_pos + Vector2(1.3, 0) * k, color, 0.8 * k, false)
			draw_line(screen_pos + Vector2(0, -1.3) * k, screen_pos + Vector2(0, 1.3) * k, color, 0.8 * k, false)
		"optional":
			var tracked := bool(marker.get("tracked", false))
			var color := C_OBJECTIVE if tracked else C_OPTIONAL
			draw_circle(screen_pos, 2.6 * k, _alpha(C_FOG, 0.90))
			draw_arc(screen_pos, 2.6 * k, 0.0, TAU, 14, color, 0.9 * k, false)
			_draw_centered_text(screen_pos + Vector2(0, 0.3 * k), "!", int(round(4.0 * k)), color)
		_:
			if bool(marker.get("has_state", false)):
				var completed := bool(marker.get("completed", false))
				if completed:
					_draw_completed_task(screen_pos, k)
				else:
					_draw_uncompleted_task(screen_pos, k)
			elif marker.has("flag"):
				var lit := bool(marker.get("active", false))
				var lit_color := C_OBJECTIVE if lit else C_UNKNOWN
				draw_circle(screen_pos, 2.5 * k, _alpha(C_FOG, 0.92))
				draw_circle(screen_pos, 1.45 * k, lit_color)
				if lit:
					draw_arc(screen_pos, 3.3 * k, 0.0, TAU, 16, _alpha(C_OBJECTIVE, 0.78), 0.9 * k, false)
			elif marker.get("id") in ["smith", "forge"]:
				_draw_symbol(screen_pos, [".......", "..#####", "#######", ".#####.", "...##..", "..####.", "......."], Color("ffc888"))
			elif marker.get("id") == "shop":
				_draw_symbol(screen_pos, ["..###..", ".#####.", "#######", ".#.#.#.", ".#...#.", ".#####.", "......."], Color("ffe199"))
			else:
				draw_circle(screen_pos, 1.9 * k, _alpha(C_FOG, 0.86))
				draw_circle(screen_pos, 1.25 * k, C_FACILITY)
				draw_circle(screen_pos, 0.52 * k, _alpha(C_FOG, 0.92))
			if bool(marker.get("highlight", false)):
				var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.010)
				var flashing := bool(marker.get("flash", false))
				var ring_radius := (3.5 + (pulse * 1.3 if flashing else 0.0)) * k
				var ring_alpha := (0.42 + 0.48 * pulse) if flashing else 0.9
				draw_arc(screen_pos, ring_radius, 0.0, TAU, 18, _alpha(C_OBJECTIVE, ring_alpha), 0.9 * k, false)
	_hover_candidates.append({
		"id": str(marker.get("id", "")),
		"kind": kind,
		"name": str(marker.get("name", "")),
		"category": str(marker.get("category", "")),
		"screen_pos": screen_pos,
		"radius": maxf(4.2, 4.5 * k),
	})


func _draw_waypoint_marker(marker: Dictionary, xform: Dictionary, k: float) -> void:
	var kind := str(marker.get("kind", ""))
	var screen_pos := _to_screen(marker.get("pos", Vector2.ZERO), xform)
	if not _inside_map(screen_pos, 2.0):
		return
	if kind == "exit":
		_draw_symbol(screen_pos, ["..###..", ".#####.", ".##.##.", ".#...#.", ".#...#.", "##...##", "......."], Color("afe6bc"))
	else:
		var last_safe := bool(marker.get("is_last_safe", false))
		var unlocked := bool(marker.get("unlocked", last_safe))
		var flame := PackedVector2Array([
			screen_pos + Vector2(0.0, -3.4) * k,
			screen_pos + Vector2(2.2, -0.2) * k,
			screen_pos + Vector2(1.4, 2.6) * k,
			screen_pos + Vector2(-1.4, 2.6) * k,
			screen_pos + Vector2(-2.2, -0.2) * k,
		])
		if last_safe:
			_draw_soft_glow(screen_pos, 4.4, C_SAFE, k)
			draw_arc(screen_pos, 4.4 * k, 0.0, TAU, 18, _alpha(C_OBJECTIVE, 0.92), 0.9 * k, false)
			draw_circle(screen_pos, 3.2 * k, _alpha(C_FOG, 0.90))
			draw_colored_polygon(flame, C_SAFE)
			draw_polyline(_closed(flame), C_OBJECTIVE, 0.65 * k, false)
			draw_circle(screen_pos + Vector2(0.0, 0.9) * k, 0.65 * k, C_OBJECTIVE)
			_draw_check_badge(screen_pos + Vector2(3.0, -3.0) * k, 2.0, k)
		elif unlocked:
			draw_circle(screen_pos, 3.1 * k, _alpha(C_FOG, 0.86))
			draw_colored_polygon(flame, C_SAFE)
			draw_polyline(_closed(flame), C_OBJECTIVE, maxf(0.65, 0.65 * k), false)
			draw_circle(screen_pos + Vector2(0.0, 0.9) * k, 0.65 * k, C_OBJECTIVE)
			draw_arc(screen_pos, 4.1 * k, 0.0, TAU, 16, _alpha(C_SAFE, 0.62), maxf(0.55, 0.55 * k), false)
		else:
			draw_circle(screen_pos, 3.1 * k, _alpha(C_FOG, 0.72))
			draw_polyline(_closed(flame), _alpha(C_SAFE, 0.42), maxf(0.65, 0.75 * k), true)
			draw_circle(screen_pos + Vector2(0.0, 0.9) * k, 0.6 * k, _alpha(C_SAFE, 0.35))
			_draw_lock_badge(screen_pos + Vector2(2.9, -2.6) * k, maxf(0.72, 0.72 * k))
	var candidate := marker.duplicate(true)
	candidate["screen_pos"] = screen_pos
	candidate["radius"] = maxf(4.6, 5.0 * k)
	_hover_candidates.append(candidate)


func _draw_lock_badge(center: Vector2, k: float) -> void:
	draw_arc(center + Vector2(0.0, -1.2) * k, 1.2 * k, PI, TAU, 8, _alpha(C_UNKNOWN, 0.95), maxf(0.55, 0.55 * k), false)
	var body := Rect2(center + Vector2(-1.8, -0.2) * k, Vector2(3.6, 3.0) * k)
	draw_rect(body, _alpha(C_FOG, 0.95), true)
	draw_rect(body, _alpha(C_UNKNOWN, 0.92), false, maxf(0.45, 0.45 * k))


func _draw_boss_marker(marker: Dictionary, xform: Dictionary, k: float) -> void:
	var actual_screen := _to_screen(marker.get("pos", Vector2.ZERO), xform)
	var completed := bool(marker.get("completed", false))
	if completed:
		if not _inside_map(actual_screen, 3.0) and not is_full_map:
			return
		_draw_soft_glow(actual_screen, 4.6, C_BOSS, k)
		var done_color := _alpha(C_BOSS.darkened(0.32), 0.86)
		var done_radius := 2.5 * k
		draw_circle(actual_screen, done_radius, done_color)
		draw_rect(Rect2(actual_screen + Vector2(-done_radius * 0.62, done_radius * 0.30), Vector2(done_radius * 1.24, done_radius * 0.85)), done_color, true)
		draw_circle(actual_screen + Vector2(-done_radius * 0.40, -done_radius * 0.05), done_radius * 0.24, _alpha(C_FOG, 0.90))
		draw_circle(actual_screen + Vector2(done_radius * 0.40, -done_radius * 0.05), done_radius * 0.24, _alpha(C_FOG, 0.90))
		_draw_check_badge(actual_screen + Vector2(3.1, -3.1) * k, 2.1, k)
		_hover_candidates.append({
			"id": str(marker.get("id", "")),
			"kind": "boss",
			"name": str(marker.get("name", "")),
			"category": "已击败",
			"screen_pos": actual_screen,
			"radius": maxf(5.2, 5.4 * k),
		})
		return
	var active := bool(marker.get("active", false))
	var screen_pos := actual_screen
	var at_edge := not _inside_map(screen_pos, 3.0)
	if not active and not is_full_map:
		var threat_dir := actual_screen - size * 0.5
		if threat_dir.length() < 0.001:
			threat_dir = Vector2(0.1, -0.1)
		screen_pos = _clamp_to_map_edge(size * 0.5 + threat_dir, 5.2 * k)
		at_edge = true
	elif at_edge:
		screen_pos = _clamp_to_map_edge(actual_screen, 5.2 * k)
	if active:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.011)
		draw_circle(screen_pos, (5.3 + pulse * 1.2) * k, _alpha(C_BOSS, 0.13 + pulse * 0.10))
	var radius := 2.5 * k
	var color := C_BOSS if active or not at_edge else _alpha(C_BOSS, 0.72)
	draw_circle(screen_pos, radius, color)
	draw_rect(Rect2(screen_pos + Vector2(-radius * 0.62, radius * 0.30), Vector2(radius * 1.24, radius * 0.85)), color, true)
	draw_circle(screen_pos + Vector2(-radius * 0.40, -radius * 0.05), radius * 0.24, _alpha(C_FOG, 0.96))
	draw_circle(screen_pos + Vector2(radius * 0.40, -radius * 0.05), radius * 0.24, _alpha(C_FOG, 0.96))
	if at_edge:
		_draw_centered_text(screen_pos + Vector2(0.0, 0.3 * k), "!", int(round(4.2 * k)), _alpha(C_FOG, 0.95))
	_hover_candidates.append({
		"id": str(marker.get("id", "")),
		"kind": "boss",
		"name": str(marker.get("name", "")),
		"category": str(marker.get("category", "")),
		"screen_pos": screen_pos,
		"radius": maxf(5.2, 5.4 * k),
	})


func _draw_unknown_marker(
	marker: Dictionary,
	region: Dictionary,
	xform: Dictionary,
	k: float,
) -> void:
	var screen_pos := _to_screen(marker.get("pos", Vector2.ZERO), xform)
	if not _inside_map(screen_pos, 3.0):
		return
	var explored := _is_explored_at(region, state.get("explored", {}), marker.get("pos", Vector2.ZERO))
	if explored:
		draw_circle(screen_pos, 1.05 * k, _alpha(C_UNKNOWN, 0.68))
	else:
		_draw_centered_text(screen_pos + Vector2(0.0, 0.2 * k), "?", int(round(6.4 * k)), C_UNKNOWN)
	_hover_candidates.append({
		"id": str(marker.get("id", "unknown")),
		"kind": "unknown",
		"name": "未知地点",
		"category": "已探索" if explored else "未探索",
		"screen_pos": screen_pos,
		"radius": maxf(4.5, 4.8 * k),
	})


func _draw_objective(xform: Dictionary) -> void:
	var objective = state.get("objective", {})
	if not (objective is Dictionary) or (objective as Dictionary).is_empty():
		return
	var target: Vector2 = objective.get("pos", Vector2.ZERO)
	if bool(state.get("boss_active", false)) and _is_active_boss_target(target):
		return
	var actual_screen := _to_screen(target, xform)
	var k := 1.62 if is_full_map else 1.0
	if _is_boss_marker_target(target) and _inside_map(actual_screen, 9.0 * k):
		var boss_pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		var boss_ring := (7.0 + boss_pulse * 1.6) * k
		draw_circle(actual_screen, boss_ring * 1.25, _alpha(C_OBJECTIVE, 0.09 + 0.05 * (1.0 - boss_pulse)))
		draw_arc(actual_screen, boss_ring, 0.0, TAU, 22, _alpha(C_OBJECTIVE, 0.72), maxf(0.8, 0.85 * k), false)
		return
	if not bool(objective.get("clamp_to_edge", true)) and not _inside_map(actual_screen, 5.2 * k):
		return
	var player_screen := _to_screen(state.get("player_pos", target), xform)
	var screen_pos := actual_screen
	var edge_direction := Vector2.ZERO
	if not _inside_map(actual_screen, 5.2 * k):
		var objective_margin := 9.0 * k
		screen_pos = _clamp_to_map_edge(actual_screen, objective_margin)
		edge_direction = (actual_screen - screen_pos).normalized()
		if edge_direction.length() < 0.1:
			edge_direction = (actual_screen - size * 0.5).normalized()
		if screen_pos.distance_to(player_screen) < 8.2 * k:
			var away := (screen_pos - player_screen).normalized()
			if away.length() < 0.1:
				away = edge_direction
			screen_pos = _clamp_to_map_edge(screen_pos + away * 8.5 * k, objective_margin)
	var radius := 3.7 * k
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	draw_circle(screen_pos, (radius + 2.6 + pulse * 1.2) * k, _alpha(C_OBJECTIVE, 0.08 + 0.05 * (1.0 - pulse)))
	draw_arc(screen_pos, (radius + 1.4 + pulse * 1.1) * k, 0.0, TAU, 20, _alpha(C_OBJECTIVE, 0.34 + 0.34 * (1.0 - pulse)), maxf(0.7, 0.7 * k), false)
	var diamond := PackedVector2Array([
		screen_pos + Vector2(0, -radius),
		screen_pos + Vector2(radius, 0),
		screen_pos + Vector2(0, radius),
		screen_pos + Vector2(-radius, 0),
	])
	draw_colored_polygon(diamond, _alpha(C_FOG, 0.92))
	draw_polyline(_closed(diamond), C_OBJECTIVE, 1.05 * k, false)
	var inner_radius := radius * 0.42
	var inner := PackedVector2Array([
		screen_pos + Vector2(0, -inner_radius),
		screen_pos + Vector2(inner_radius, 0),
		screen_pos + Vector2(0, inner_radius),
		screen_pos + Vector2(-inner_radius, 0),
	])
	draw_colored_polygon(inner, C_OBJECTIVE)
	if edge_direction.length() > 0.1:
		var perp := edge_direction.orthogonal()
		var arrow_base := screen_pos + edge_direction * (radius + 0.5 * k)
		var arrow := PackedVector2Array([
			arrow_base + edge_direction * (2.6 * k),
			arrow_base + perp * (1.9 * k),
			arrow_base - perp * (1.9 * k),
		])
		draw_colored_polygon(arrow, C_OBJECTIVE)
	_hover_candidates.append({
		"id": "objective",
		"kind": "objective",
		"name": str(objective.get("name", "主线目标")),
		"category": str(objective.get("category", "主线目标")),
		"screen_pos": screen_pos,
		"radius": maxf(5.0, 5.4 * k),
	})


func _is_boss_marker_target(target: Vector2) -> bool:
	for marker in state.get("markers", []):
		if marker is Dictionary and str(marker.get("kind", "")) == "boss":
			if bool(marker.get("completed", false)):
				continue
			if target.distance_to(marker.get("pos", Vector2.INF)) <= 18.0:
				return true
	return false


func _is_active_boss_target(target: Vector2) -> bool:
	return _is_boss_marker_target(target)


func _draw_player(xform: Dictionary) -> void:
	if not bool(state.get("player_visible", true)):
		return
	var center := _to_screen(state.get("player_pos", Vector2.ZERO), xform)
	if not _inside_map(center, 2.0):
		center = _clamp_to_map_edge(center, 3.0)
	var direction: Vector2 = state.get("player_dir", Vector2.DOWN)
	if direction.length() < 0.05:
		direction = Vector2.DOWN
	direction = direction.normalized()
	var perp := direction.orthogonal()
	var arrow_size := 4.7 if is_full_map else 3.3
	var dead := bool(state.get("player_dead", false))
	var alpha := 0.52 if dead else 1.0
	if not dead:
		draw_circle(center, arrow_size * 1.42, Color("102b36e6"))
		draw_arc(center, arrow_size * 1.35, 0.0, TAU, 20, _alpha(C_PLAYER, 0.83), 0.8, false)
	var points := PackedVector2Array([
		center + direction * arrow_size,
		center - direction * arrow_size * 0.76 + perp * arrow_size * 0.68,
		center - direction * arrow_size * 0.34,
		center - direction * arrow_size * 0.76 - perp * arrow_size * 0.68,
	])
	var outline := PackedVector2Array([
		center + direction * arrow_size * 1.28,
		center - direction * arrow_size * 0.95 + perp * arrow_size * 0.86,
		center - direction * arrow_size * 0.50,
		center - direction * arrow_size * 0.95 - perp * arrow_size * 0.86,
	])
	draw_colored_polygon(outline, _alpha(C_PLAYER_OUTLINE, 0.96 * alpha))
	draw_colored_polygon(points, _alpha(C_PLAYER, alpha))


func _draw_border() -> void:
	draw_rect(Rect2(0.5, 0.5, size.x - 1.0, size.y - 1.0), _alpha(C_BORDER_DARK, 0.95), false, 1.0)
	draw_rect(Rect2(1.5, 1.5, size.x - 3.0, size.y - 3.0), _alpha(C_BORDER, 0.26), false, 1.0)
	var length := 7 if is_full_map else 4
	for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		var origin: Vector2 = Vector2.ONE * 1.5 + corner * (size - Vector2.ONE * 3)
		var inward: Vector2 = Vector2.ONE - corner * 2
		draw_line(origin, origin + Vector2.RIGHT * inward.x * length, C_OBJECTIVE, 1.0)
		draw_line(origin, origin + Vector2.DOWN * inward.y * length, C_OBJECTIVE, 1.0)


func _transform_for(current_state: Dictionary) -> Dictionary:
	var region: Dictionary = current_state.get("region", {})
	var bounds: Rect2 = region.get("bounds", Rect2(0, 0, 1, 1))
	var safe_bounds := Rect2(
		bounds.position,
		Vector2(maxf(bounds.size.x, 1.0), maxf(bounds.size.y, 1.0))
	)
	var fitted := is_full_map
	if fitted:
		var fit_scale := minf(size.x / safe_bounds.size.x, size.y / safe_bounds.size.y)
		var drawn_size := safe_bounds.size * fit_scale
		var letterbox := (size - drawn_size) * 0.5
		var fit_offset := letterbox - safe_bounds.position * fit_scale
		return {
			"scale": fit_scale,
			"offset": fit_offset,
			"view_rect": safe_bounds,
			"fitted": true,
		}
	var local_width := maxf(float(region.get("local_width", 360.0)), 1.0)
	var px_scale := size.x / local_width
	var view_size := Vector2(local_width, size.y / maxf(px_scale, 0.0001))
	var player_pos: Vector2 = current_state.get("player_pos", safe_bounds.get_center())
	var view_pos := player_pos - view_size * 0.5
	if safe_bounds.size.x <= view_size.x:
		view_pos.x = safe_bounds.position.x - (view_size.x - safe_bounds.size.x) * 0.5
	else:
		view_pos.x = clampf(view_pos.x, safe_bounds.position.x, safe_bounds.end.x - view_size.x)
	if safe_bounds.size.y <= view_size.y:
		view_pos.y = safe_bounds.position.y - (view_size.y - safe_bounds.size.y) * 0.5
	else:
		view_pos.y = clampf(view_pos.y, safe_bounds.position.y, safe_bounds.end.y - view_size.y)
	return {
		"scale": px_scale,
		"offset": -view_pos * px_scale,
		"view_rect": Rect2(view_pos, view_size),
		"fitted": false,
	}


func _to_screen(world_pos: Vector2, xform: Dictionary) -> Vector2:
	return world_pos * float(xform["scale"]) + (xform["offset"] as Vector2)


func _xform_points(points: PackedVector2Array, xform: Dictionary) -> PackedVector2Array:
	var result := PackedVector2Array()
	result.resize(points.size())
	for index in points.size():
		result[index] = _to_screen(points[index], xform)
	return result


func _draw_filled_polygon(
	polygon: PackedVector2Array,
	xform: Dictionary,
	fill: Color,
	outline: Color,
	line_width: float,
) -> void:
	if polygon.size() < 3:
		return
	var screen_points := _xform_points(polygon, xform)
	draw_colored_polygon(screen_points, fill)
	draw_polyline(_closed(screen_points), outline, line_width, false)


func _draw_world_ellipse(
	center: Vector2,
	radii: Vector2,
	xform: Dictionary,
	fill: Color,
	outline: Color,
) -> void:
	var points := PackedVector2Array()
	for index in 28:
		var angle := TAU * float(index) / 28.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	var screen_points := _xform_points(points, xform)
	draw_colored_polygon(screen_points, fill)
	draw_polyline(_closed(screen_points), outline, 0.8, false)


func _draw_world_rect(rect: Rect2, xform: Dictionary, fill: Color, filled: bool, outline: Color) -> void:
	var top_left := _to_screen(rect.position, xform)
	var screen_rect := Rect2(top_left, rect.size * float(xform["scale"]))
	draw_rect(screen_rect, fill, filled)
	draw_rect(screen_rect, outline, false, 0.8)


func _is_explored_at(region: Dictionary, explored, world_pos: Vector2) -> bool:
	if not (explored is Dictionary):
		return false
	var cell := float(region.get("fog_cell", 64.0))
	if cell <= 0.0:
		return true
	var bounds: Rect2 = region.get("bounds", Rect2())
	var cols := maxi(ceili(bounds.size.x / cell), 1)
	var rows := maxi(ceili(bounds.size.y / cell), 1)
	var col := clampi(floori((world_pos.x - bounds.position.x) / cell), 0, cols - 1)
	var row := clampi(floori((world_pos.y - bounds.position.y) / cell), 0, rows - 1)
	return (explored as Dictionary).has(row * cols + col)


func _inside_map(point: Vector2, margin: float = 0.0) -> bool:
	return point.x >= margin and point.y >= margin and point.x <= size.x - margin and point.y <= size.y - margin


func _clamp_to_map_edge(point: Vector2, margin: float) -> Vector2:
	var rect := Rect2(Vector2(margin, margin), Vector2(maxf(size.x - margin * 2.0, 0.0), maxf(size.y - margin * 2.0, 0.0)))
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return size * 0.5
	var center := size * 0.5
	var direction := point - center
	if direction.length() < 0.001:
		return center
	var half := rect.size * 0.5
	var tx := half.x / maxf(absf(direction.x), 0.001)
	var ty := half.y / maxf(absf(direction.y), 0.001)
	var t := minf(tx, ty)
	return center + direction * t


func _draw_dashed_polyline(
	points: PackedVector2Array,
	color: Color,
	width: float,
	dash: float,
	gap: float,
) -> void:
	for index in range(points.size() - 1):
		_draw_dashed_segment(points[index], points[index + 1], color, width, dash, gap)


func _draw_dashed_segment(
	from: Vector2,
	to: Vector2,
	color: Color,
	width: float,
	dash: float,
	gap: float,
) -> void:
	var length := from.distance_to(to)
	if length <= 0.01:
		return
	var direction := (to - from) / length
	var cursor := 0.0
	while cursor < length:
		var segment_end := minf(cursor + dash, length)
		draw_line(from + direction * cursor, from + direction * segment_end, color, width, false)
		cursor += dash + gap


func _draw_dashed_rect(rect: Rect2, color: Color, width: float, dash: float, gap: float) -> void:
	var points := PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
		rect.position,
	])
	_draw_dashed_polyline(points, color, width, dash, gap)


func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var result := points.duplicate()
	if result.size() > 0:
		result.append(result[0])
	return result


func _draw_centered_text(center: Vector2, text: String, font_size: int, color: Color) -> void:
	if _font == null:
		return
	var text_size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline := Vector2(center.x - text_size.x * 0.5, center.y + text_size.y * 0.32)
	draw_string(_font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _alpha(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, alpha)
