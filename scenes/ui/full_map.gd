extends Control

signal back_requested
signal world_clicked(local_position: Vector2)
signal marker_clicked(region_id: String, marker: Dictionary)

@onready var map_canvas: Control = $Panel/MapCanvas
@onready var world_canvas: Control = $Panel/WorldMapCanvas
@onready var title_label: Label = $Panel/TitleLabel
@onready var breadcrumb_label: Label = $Panel/Breadcrumb
@onready var mode_label: Label = $Panel/ModeLabel
@onready var hover_info_label: Label = $Panel/HoverInfo
@onready var mode_hint_label: Label = $Panel/ModeHint
@onready var close_hint_label: Label = $Panel/CloseHint
@onready var back_button: Button = $Panel/BackButton

var _level := "closed"
var _overview_state: Dictionary = {}
var _detail_state: Dictionary = {}
var _selected: Dictionary = {}
@onready var teleport_button: Button = $Panel/TeleportButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	map_canvas.set("is_full_map", true)
	map_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	world_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	map_canvas.gui_input.connect(_on_detail_gui_input)
	world_canvas.gui_input.connect(_on_world_gui_input)
	teleport_button.pressed.connect(_on_teleport_pressed)
	UISkin.apply_button(teleport_button, 6, true)
	back_button.pressed.connect(_on_back_pressed)
	UISkin.apply_button(back_button, 5, true)
	back_button.focus_mode = Control.FOCUS_NONE


func open(value: Dictionary) -> void:
	visible = true
	if value.has("areas") or str(value.get("level", "")) == "overview":
		set_overview_state(value)
	else:
		set_detail_state(value)


func open_detail(world_state: Dictionary, detail_state: Dictionary) -> void:
	visible = true
	_overview_state = world_state
	set_detail_state(detail_state)


func close() -> void:
	visible = false
	_select_marker({})
	_level = "closed"


func set_state(value: Dictionary) -> void:
	if value.has("areas") or str(value.get("level", "")) == "overview":
		set_overview_state(value)
	else:
		set_detail_state(value)


func set_overview_state(world_state: Dictionary) -> void:
	_level = "overview"
	_overview_state = world_state
	_detail_state = {}
	_select_marker({})
	map_canvas.visible = false
	world_canvas.visible = true
	world_canvas.call("set_state", world_state)
	back_button.visible = false
	title_label.text = "世界地区总览"
	breadcrumb_label.text = "选择已到访地区查看细节 · 当前地区使用蓝色高亮"
	mode_label.text = "世界地区总览"
	mode_hint_label.text = "点击地区查看细节"
	close_hint_label.text = "%s / Esc 关闭" % Settings.binding_text("world_map")


func set_detail_state(detail_state: Dictionary) -> void:
	_level = "detail"
	_detail_state = detail_state
	_select_marker({})
	world_canvas.visible = false
	map_canvas.visible = true
	map_canvas.call("set_state", detail_state)
	back_button.visible = true
	var region: Dictionary = detail_state.get("region", {})
	var region_name := str(region.get("name", "地图"))
	var region_id := str(detail_state.get("region_id", ""))
	var world_id := MinimapData.world_area_id_for_region(region_id)
	var world_name := MinimapData.world_area_name(world_id)
	var is_current_region := bool(detail_state.get("is_current_region", true))
	title_label.text = region_name
	if not world_id.is_empty():
		breadcrumb_label.text = "世界地区总览 / %s" % world_name
		mode_label.text = "%s · 地区细节" % world_name
	elif is_current_region:
		breadcrumb_label.text = "世界地区总览 / 当前道路"
		mode_label.text = "当前道路 · 地区细节"
	else:
		breadcrumb_label.text = "世界地区总览 / 道路地图"
		mode_label.text = "道路地图 · 地区细节"
	mode_hint_label.text = "Esc 返回上一层"
	close_hint_label.text = "%s 关闭" % Settings.binding_text("world_map")


func show_notice(text: String) -> void:
	hover_info_label.text = text


func world_node_at(local_position: Vector2) -> Dictionary:
	var found = world_canvas.call("world_node_at", local_position)
	return found if found is Dictionary else {}


func world_route_at(local_position: Vector2) -> Dictionary:
	var found = world_canvas.call("world_route_at", local_position)
	return found if found is Dictionary else {}


func get_level() -> String:
	return _level


func get_overview_state() -> Dictionary:
	return _overview_state


func get_detail_state() -> Dictionary:
	return _detail_state


func get_world_node_center(world_id: String) -> Vector2:
	return world_canvas.call("world_node_center", world_id)


func get_world_route_center(route_id: String) -> Vector2:
	return world_canvas.call("world_route_center", route_id)


func _select_marker(marker: Dictionary) -> void:
	_selected = marker
	map_canvas.call("select_marker", marker)
	teleport_button.visible = marker.get("kind") == "safe" and bool(marker.get("unlocked", false))
	if marker.is_empty():
		hover_info_label.text = ""
		return
	var parts := PackedStringArray()
	for key in ["category", "name"]:
		var part := str(marker.get(key, "")).strip_edges()
		if not part.is_empty() and not parts.has(part):
			parts.append(part)
	if marker.get("kind") == "safe" and not teleport_button.visible:
		parts.append("未解锁")
	hover_info_label.text = "  ·  ".join(parts)


func _on_world_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		_select_marker({})
		world_clicked.emit(event.position)


func _on_detail_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		_select_marker(map_canvas.call("marker_at", event.position))


func _on_teleport_pressed() -> void:
	if _level == "detail" and teleport_button.is_visible_in_tree() and not _selected.is_empty():
		marker_clicked.emit(str(_detail_state.get("region_id", "")), _selected)


func _on_back_pressed() -> void:
	back_requested.emit()
