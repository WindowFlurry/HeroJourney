extends Node

# 小地图控制器：跨场景维护当前区域、探索网格、安全点、Boss 状态和完整地图开关。

const MINIMAP_SCENE: PackedScene = preload("res://scenes/ui/minimap.tscn")
const FULL_MAP_SCENE: PackedScene = preload("res://scenes/ui/full_map.tscn")
const LOCAL_LAYER := 2
const FULL_MAP_LAYER := 100
const STATE_INTERVAL := 0.05
const FOG_INTERVAL := 0.10
const REVEAL_CELL_RADIUS := 3

var local_layer: CanvasLayer
var full_map_layer: CanvasLayer
var minimap_view: Control
var full_map_view: Control

var current_region_id := ""
var _last_scene_ref: Node
var _state: Dictionary = {}
var _state_clock := 0.0
var _fog_clock := 0.0
var _full_map_open := false
var _full_map_level := "closed"
var _world_state: Dictionary = {}
var _detail_state: Dictionary = {}
var _selected_world_id := ""
var _selected_region_id := ""
var _paused_before_map := false
var _music_paused_for_map := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	local_layer = CanvasLayer.new()
	local_layer.name = "MinimapLayer"
	local_layer.layer = LOCAL_LAYER
	local_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(local_layer)
	minimap_view = MINIMAP_SCENE.instantiate() as Control
	local_layer.add_child(minimap_view)
	minimap_view.visible = false
	minimap_view.connect("open_full_map_requested", Callable(self, "open_full_map"))

	full_map_layer = CanvasLayer.new()
	full_map_layer.name = "FullMapLayer"
	full_map_layer.layer = FULL_MAP_LAYER
	full_map_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(full_map_layer)
	full_map_view = FULL_MAP_SCENE.instantiate() as Control
	full_map_layer.add_child(full_map_view)
	full_map_view.visible = false
	full_map_view.connect("back_requested", Callable(self, "back_to_overview"))
	full_map_view.connect("world_clicked", Callable(self, "_on_world_clicked"))


func _input(event: InputEvent) -> void:
	if get_tree().has_group("JourneyEnding"):
		return
	if _is_action_press(event, "world_map"):
		if current_region_id.is_empty():
			return
		if _full_map_open and event is InputEventMouseButton:
			var mouse_event := event as InputEventMouseButton
			if mouse_event.button_index == MOUSE_BUTTON_LEFT and _full_map_panel_contains(mouse_event.position):
				return
		get_viewport().set_input_as_handled()
		toggle_full_map()
		return
	if _full_map_open:
		if _is_action_press(event, "ui_cancel"):
			get_viewport().set_input_as_handled()
			if _full_map_level == "detail":
				back_to_overview()
			else:
				close_full_map()
			return
		if _is_action_press(event, "pause"):
			get_viewport().set_input_as_handled()
			close_full_map()


func _is_action_press(event: InputEvent, action: StringName) -> bool:
	if event is InputEventKey:
		var key := event as InputEventKey
		return key.pressed and not key.echo and key.is_action_pressed(action)
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		return mouse.pressed and mouse.is_action_pressed(action)
	return false


func _full_map_panel_contains(global_position: Vector2) -> bool:
	if full_map_view == null:
		return false
	var panel := full_map_view.get_node_or_null("Panel") as Control
	return panel != null and panel.visible and panel.get_global_rect().has_point(global_position)


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != _last_scene_ref:
		_on_scene_changed(scene)
	_state_clock -= delta
	if _state_clock <= 0.0 and not _full_map_open:
		_state_clock = STATE_INTERVAL
		_fog_clock -= STATE_INTERVAL
		_refresh_state(false)


func _on_scene_changed(scene: Node) -> void:
	_last_scene_ref = scene
	if _full_map_open:
		close_full_map()
	var scene_path := ""
	if scene != null:
		scene_path = scene.scene_file_path
	current_region_id = MinimapData.region_id_for_scene(scene_path, scene)
	_state = {}
	_world_state = {}
	_detail_state = {}
	_selected_world_id = ""
	_selected_region_id = ""
	_state_clock = 0.0
	_fog_clock = 0.0
	if current_region_id.is_empty():
		minimap_view.visible = false
		full_map_view.call("close")
		return
	_ensure_explored(current_region_id)
	minimap_view.visible = true
	_refresh_state(true)


func _refresh_state(force_reveal: bool) -> void:
	if current_region_id.is_empty():
		return
	var region: Dictionary = MinimapData.get_region(current_region_id)
	if region.is_empty():
		return
	var bounds: Rect2 = region.get("bounds", Rect2())
	var player := get_tree().get_first_node_in_group("Player") as Node2D
	var player_pos := bounds.get_center()
	var player_dir := Vector2.DOWN
	var player_dead := false
	var player_visible := player != null
	if player != null:
		player_pos = player.global_position
		var mouse_dir = player.get("mouse_direction")
		if mouse_dir is Vector2 and (mouse_dir as Vector2).length() > 0.05:
			player_dir = (mouse_dir as Vector2).normalized()
		else:
			var aim_dir = player.get("aim_direction")
			if aim_dir is Vector2 and (aim_dir as Vector2).length() > 0.05:
				player_dir = (aim_dir as Vector2).normalized()
		player_dead = bool(player.get("dead"))
	if player_visible and (force_reveal or _fog_clock <= 0.0):
		_fog_clock = FOG_INTERVAL
		_reveal_near(current_region_id, player_pos)
	_update_last_safe(region, player_pos)

	var boss_info: Dictionary = _read_boss_info()
	var markers: Array[Dictionary] = MinimapData.build_markers(current_region_id, boss_info)
	var objective: Dictionary = MinimapData.objective_for(current_region_id, player_pos)
	var escort_active := false
	var escort_complete := Global.monastery_escort_complete
	var scene := get_tree().current_scene
	if scene != null:
		var escort_value = scene.get("escort_active")
		if escort_value != null:
			escort_active = bool(escort_value)
	if current_region_id == "monastery" and escort_active and not escort_complete:
		objective = {
			"id": "objective",
			"kind": "objective",
			"pos": Vector2(2100, 720),
			"name": "护送伊莲至钟楼庭院",
			"category": "主线目标",
			"target_world_id": "monastery",
		}
	var boss_present := false
	for marker in markers:
		if str(marker.get("kind", "")) == "boss":
			boss_present = true
			break
	var danger_rects: Array[Rect2] = []
	for raw in region.get("danger_rects", []):
		if raw is Dictionary:
			var entry: Dictionary = raw
			var required_flag := str(entry.get("flag", ""))
			var clear_flag := str(entry.get("clear_flag", ""))
			if (required_flag.is_empty() or _flag_on(required_flag)) and (clear_flag.is_empty() or not _flag_on(clear_flag)):
				var rect_value = entry.get("rect", null)
				if rect_value is Rect2:
					danger_rects.append(rect_value)
	var encounter_locked := false
	if BountySystem != null:
		encounter_locked = BountySystem.is_elite_present(current_region_id)
		if not encounter_locked:
			var locked_regions = BountySystem.locked_regions()
			encounter_locked = locked_regions is Array and locked_regions.has(current_region_id)
	var safe_zone := MinimapData.is_safe_region(current_region_id)
	if not safe_zone and player_visible:
		for zone in get_tree().get_nodes_in_group("SafeZones"):
			if zone.has_method("contains_point") and bool(zone.call("contains_point", player_pos)):
				safe_zone = true
				break
	_state = {
		"region_id": current_region_id,
		"region": region,
		"player_pos": player_pos,
		"player_dir": player_dir,
		"player_visible": player_visible,
		"player_dead": player_dead,
		"markers": markers,
		"objective": objective,
		"boss_active": bool(boss_info.get("active", false)),
		"boss_present": boss_present,
		"boss_phase": int(boss_info.get("phase", 1)),
		"danger_rects": danger_rects,
		"danger_border": bool(region.get("danger_border", false)),
		"encounter_locked": encounter_locked,
		"explored": _explored_dictionary(current_region_id),
		"escort_active": escort_active,
		"escort_complete": escort_complete,
		"safe_zone": safe_zone,
		"footer_exit": _nearest_exit_name(markers, player_pos, str(region.get("name", ""))),
	}
	minimap_view.visible = not _full_map_open
	minimap_view.call("set_state", _state)
	if _full_map_open and _full_map_level == "detail" and _selected_region_id == current_region_id:
		_detail_state = MinimapData.build_region_detail_state(current_region_id, _state)
		full_map_view.call("set_detail_state", _detail_state)


func _read_boss_info() -> Dictionary:
	var info := {"active": false, "phase": 1}
	for node in get_tree().get_nodes_in_group("Enemies") + get_tree().get_nodes_in_group("AirborneBoss"):
		if not is_instance_valid(node):
			continue
		var layer_value = node.get("ui_layer")
		if not (layer_value is CanvasLayer):
			continue
		if bool(node.get("active")):
			info["active"] = true
		var phase := 1
		var quest_phase = node.get("quest_phase")
		var phase_value = node.get("phase")
		if quest_phase != null:
			phase = maxi(phase, int(quest_phase))
		if phase_value != null:
			phase = maxi(phase, int(phase_value))
		info["phase"] = phase
	return info


func _update_last_safe(region: Dictionary, player_pos: Vector2) -> void:
	for raw in region.get("safes", []):
		if not (raw is Dictionary):
			continue
		var safe: Dictionary = raw
		var radius := float(safe.get("radius", 26.0))
		var safe_pos: Vector2 = safe.get("pos", Vector2.INF)
		if player_pos.distance_to(safe_pos) <= radius:
			var marker_id := "%s:%s" % [current_region_id, str(safe.get("id", ""))]
			if Global.last_safe_marker != marker_id:
				Global.last_safe_marker = marker_id
			return


func _ensure_explored(region_id: String) -> void:
	if not Global.explored_regions.has(region_id) or not (Global.explored_regions[region_id] is Array):
		Global.explored_regions[region_id] = []


func _reveal_near(region_id: String, world_pos: Vector2) -> void:
	_ensure_explored(region_id)
	var region: Dictionary = MinimapData.get_region(region_id)
	var bounds: Rect2 = region.get("bounds", Rect2())
	var cell := float(region.get("fog_cell", 64.0))
	if cell <= 0.0 or bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return
	var cols := maxi(ceili(bounds.size.x / cell), 1)
	var rows := maxi(ceili(bounds.size.y / cell), 1)
	var center_col := clampi(floori((world_pos.x - bounds.position.x) / cell), 0, cols - 1)
	var center_row := clampi(floori((world_pos.y - bounds.position.y) / cell), 0, rows - 1)
	var cells: Array = Global.explored_regions[region_id]
	for row in range(center_row - REVEAL_CELL_RADIUS, center_row + REVEAL_CELL_RADIUS + 1):
		if row < 0 or row >= rows:
			continue
		for col in range(center_col - REVEAL_CELL_RADIUS, center_col + REVEAL_CELL_RADIUS + 1):
			if col < 0 or col >= cols:
				continue
			var index := row * cols + col
			if not cells.has(index):
				cells.append(index)


func _explored_dictionary(region_id: String) -> Dictionary:
	var lookup := {}
	var cells = Global.explored_regions.get(region_id, [])
	if cells is Array:
		for value in cells:
			lookup[int(value)] = true
	return lookup


func _nearest_exit_name(markers: Array[Dictionary], player_pos: Vector2, fallback: String) -> String:
	var best_distance := INF
	var best_name := fallback
	for marker in markers:
		if str(marker.get("kind", "")) != "exit":
			continue
		var marker_pos: Vector2 = marker.get("pos", Vector2.INF)
		var distance := player_pos.distance_to(marker_pos)
		if distance < best_distance:
			best_distance = distance
			best_name = str(marker.get("name", fallback))
	return best_name


func _flag_on(flag_name: String) -> bool:
	var value = Global.get(flag_name)
	return value != null and bool(value)


func toggle_full_map() -> void:
	if _full_map_open:
		close_full_map()
	else:
		open_full_map()


func open_full_map() -> void:
	if _full_map_open or current_region_id.is_empty():
		return
	_refresh_state(false)
	if _state.is_empty():
		return
	_world_state = MinimapData.build_world_overview_state(current_region_id, _state.get("objective", {}))
	_detail_state = {}
	_selected_world_id = ""
	_selected_region_id = ""
	_full_map_level = "overview"
	_full_map_open = true
	minimap_view.visible = false
	_paused_before_map = get_tree().paused
	_music_paused_for_map = false
	if not _paused_before_map:
		get_tree().paused = true
		if Music != null and Music.has_method("set_ui_paused"):
			Music.set_ui_paused(true)
			_music_paused_for_map = true
	full_map_view.call("open", _world_state)


func close_full_map() -> void:
	if not _full_map_open:
		return
	_full_map_open = false
	_full_map_level = "closed"
	_selected_world_id = ""
	_selected_region_id = ""
	_detail_state = {}
	full_map_view.call("close")
	minimap_view.visible = not current_region_id.is_empty()
	if not _paused_before_map:
		get_tree().paused = false
		if _music_paused_for_map and Music != null and Music.has_method("set_ui_paused"):
			Music.set_ui_paused(false)
	_paused_before_map = false
	_music_paused_for_map = false


func back_to_overview() -> void:
	if not _full_map_open or _full_map_level != "detail":
		return
	_world_state = MinimapData.build_world_overview_state(current_region_id, _state.get("objective", {}))
	_detail_state = {}
	_selected_world_id = ""
	_selected_region_id = ""
	_full_map_level = "overview"
	full_map_view.call("set_overview_state", _world_state)


func show_region_detail(world_id: String) -> bool:
	if not _full_map_open or _full_map_level != "overview":
		return false
	var area: Dictionary = MinimapData.get_world_area(world_id)
	if area.is_empty():
		return false
	var area_name := str(area.get("name", "地区"))
	var current_world_id := MinimapData.world_area_id_for_region(current_region_id)
	if world_id != current_world_id and not MinimapData.is_world_area_unlocked(world_id):
		full_map_view.call("show_notice", "%s · 未解锁 · 完成三处誓火后开放" % area_name)
		return false
	if world_id != current_world_id and not MinimapData.is_world_area_visited(world_id):
		full_map_view.call("show_notice", "%s · 尚未到访" % area_name)
		return false
	var region_id := MinimapData.detail_region_for_world(world_id, current_region_id)
	if region_id.is_empty():
		return false
	var detail_state: Dictionary = MinimapData.build_region_detail_state(region_id, _state)
	if detail_state.is_empty():
		return false
	_detail_state = detail_state
	_selected_world_id = world_id
	_selected_region_id = region_id
	_full_map_level = "detail"
	full_map_view.call("set_detail_state", _detail_state)
	return true


func show_route_detail(route_id: String) -> bool:
	if not _full_map_open or _full_map_level != "overview":
		return false
	if route_id.is_empty() or route_id != MinimapData.route_id_for_region(current_region_id):
		return false
	var detail_state: Dictionary = MinimapData.build_region_detail_state(route_id, _state)
	if detail_state.is_empty():
		return false
	_detail_state = detail_state
	_selected_world_id = ""
	_selected_region_id = route_id
	_full_map_level = "detail"
	full_map_view.call("set_detail_state", _detail_state)
	return true


func handle_region_click(local_position: Vector2) -> bool:
	if not _full_map_open or _full_map_level != "overview":
		return false
	var raw = full_map_view.call("world_node_at", local_position)
	if not (raw is Dictionary) or (raw as Dictionary).is_empty():
		return false
	var area: Dictionary = raw
	var world_id := str(area.get("id", ""))
	var area_name := str(area.get("name", "地区"))
	var is_current := bool(area.get("current", false))
	if not is_current and not bool(area.get("unlocked", false)):
		full_map_view.call("show_notice", "%s · 未解锁 · 完成三处誓火后开放" % area_name)
		return false
	if not bool(area.get("clickable", false)):
		full_map_view.call("show_notice", "%s · 尚未到访" % area_name)
		return false
	return show_region_detail(world_id)


func handle_current_route_click(local_position: Vector2 = Vector2(-1.0, -1.0)) -> bool:
	if not _full_map_open or _full_map_level != "overview":
		return false
	var current_route_id := MinimapData.route_id_for_region(current_region_id)
	if current_route_id.is_empty():
		return false
	if local_position.x >= 0.0 and local_position.y >= 0.0:
		var raw = full_map_view.call("world_route_at", local_position)
		if not (raw is Dictionary) or (raw as Dictionary).is_empty():
			return false
		var route: Dictionary = raw
		if str(route.get("id", "")) != current_route_id or not bool(route.get("current", false)):
			return false
	return show_route_detail(current_route_id)


func _on_world_clicked(local_position: Vector2) -> void:
	if not _full_map_open or _full_map_level != "overview":
		return
	var raw_area = full_map_view.call("world_node_at", local_position)
	if raw_area is Dictionary and not (raw_area as Dictionary).is_empty():
		handle_region_click(local_position)
		return
	var raw_route = full_map_view.call("world_route_at", local_position)
	if not (raw_route is Dictionary) or (raw_route as Dictionary).is_empty():
		return
	var route: Dictionary = raw_route
	if bool(route.get("current", false)):
		handle_current_route_click(local_position)
		return
	var state_text := "未解锁" if not bool(route.get("unlocked", true)) else "未到达"
	full_map_view.call("show_notice", "路线 · %s · 仅当前道路可查看细节（%s）" % [
		str(route.get("label", "")),
		state_text,
	])


func refresh_now() -> void:
	_refresh_state(true)


func get_current_region_id() -> String:
	return current_region_id


func get_state() -> Dictionary:
	return _state


func is_full_map_open() -> bool:
	return _full_map_open


func get_full_map_level() -> String:
	return _full_map_level


func get_selected_world_id() -> String:
	return _selected_world_id


func get_selected_region_id() -> String:
	return _selected_region_id


func get_world_state() -> Dictionary:
	return _world_state


func get_detail_state() -> Dictionary:
	return _detail_state
