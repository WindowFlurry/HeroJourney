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
var _hovered: Dictionary = {}
var _last_world_id := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	map_canvas.set("is_full_map", true)
	map_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	world_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	map_canvas.gui_input.connect(_on_detail_gui_input)
	map_canvas.mouse_exited.connect(_on_detail_mouse_exited)
	world_canvas.gui_input.connect(_on_world_gui_input)
	world_canvas.mouse_exited.connect(_on_world_mouse_exited)
	back_button.pressed.connect(_on_back_pressed)
	UISkin.apply_button(back_button, 5, true)
	back_button.focus_mode = Control.FOCUS_NONE


func open(value: Dictionary) -> void:
	visible = true
	_hovered = {}
	_last_world_id = ""
	if value.has("areas") or str(value.get("level", "")) == "overview":
		set_overview_state(value)
	else:
		set_detail_state(value)


func open_detail(world_state: Dictionary, detail_state: Dictionary) -> void:
	visible = true
	_hovered = {}
	_last_world_id = ""
	_overview_state = world_state
	set_detail_state(detail_state)


func close() -> void:
	visible = false
	_hovered = {}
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
	_hovered = {}
	map_canvas.visible = false
	world_canvas.visible = true
	world_canvas.call("set_state", world_state)
	back_button.visible = false
	title_label.text = "世界地区总览"
	breadcrumb_label.text = "选择已到访地区查看细节 · 当前地区使用蓝色高亮"
	mode_label.text = "世界地区总览"
	mode_hint_label.text = "点击地区查看细节"
	close_hint_label.text = "%s / Esc 关闭" % Settings.binding_text("world_map")
	_show_overview_default_info()


func set_detail_state(detail_state: Dictionary) -> void:
	_level = "detail"
	_detail_state = detail_state
	_hovered = {}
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
	if not world_id.is_empty():
		_last_world_id = world_id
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
	_show_detail_default_info()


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


func _show_overview_default_info() -> void:
	var area := _find_overview_area(_last_world_id)
	if not area.is_empty():
		hover_info_label.text = "上次查看 · %s" % _world_area_hover_text(area)
		return
	hover_info_label.text = "选择已到访地区查看细节"


func _show_detail_default_info() -> void:
	var objective = _detail_state.get("objective", {})
	if objective is Dictionary and not (objective as Dictionary).is_empty():
		hover_info_label.text = "◆ 主线目标  ·  %s" % str(objective.get("name", ""))
	else:
		hover_info_label.text = "悬停查看标记 · 点击已解锁休息点传送"


func _on_world_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			accept_event()
			world_clicked.emit(mouse_event.position)
		return
	if event is InputEventMouseMotion:
		_update_world_hover((event as InputEventMouseMotion).position)


func _on_world_mouse_exited() -> void:
	_hovered = {}
	_show_overview_default_info()


func _update_world_hover(local_position: Vector2) -> void:
	var area := world_node_at(local_position)
	if not area.is_empty():
		_hovered = area
		hover_info_label.text = _world_area_hover_text(area)
		return
	var route := world_route_at(local_position)
	if not route.is_empty():
		_hovered = route
		hover_info_label.text = _world_route_hover_text(route)
		return
	_hovered = {}
	_show_overview_default_info()


func _on_detail_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			accept_event()
			var found = map_canvas.call("marker_at", mouse_event.position)
			var marker: Dictionary = found if found is Dictionary else {}
			if not marker.is_empty():
				marker_clicked.emit(str(_detail_state.get("region_id", "")), marker)
		return
	if event is InputEventMouseMotion:
		_update_detail_hover((event as InputEventMouseMotion).position)


func _on_detail_mouse_exited() -> void:
	_hovered = {}
	_show_detail_default_info()


func _update_detail_hover(local_position: Vector2) -> void:
	var found = map_canvas.call("marker_at", local_position)
	var hit: Dictionary = found if found is Dictionary else {}
	if hit == _hovered:
		return
	_hovered = hit
	if _hovered.is_empty():
		_show_detail_default_info()
	elif str(_hovered.get("kind", "")) == "safe":
		var unlocked := bool(_hovered.get("unlocked", false))
		hover_info_label.text = "%s  ·  %s  ·  %s" % [
			str(_hovered.get("category", "存档 / 休整")),
			str(_hovered.get("name", "")),
			"点击传送" if unlocked else "未解锁",
		]
	else:
		hover_info_label.text = "%s  ·  %s" % [
			str(_hovered.get("category", "")),
			str(_hovered.get("name", "")),
		]


func _on_back_pressed() -> void:
	back_requested.emit()


func _find_overview_area(world_id: String) -> Dictionary:
	var values = _overview_state.get("areas", [])
	if values is Array:
		for raw in values:
			if raw is Dictionary and str((raw as Dictionary).get("id", "")) == world_id:
				return raw
	return {}


func _world_area_hover_text(area: Dictionary) -> String:
	var text := str(area.get("name", ""))
	if bool(area.get("goal", false)):
		text += " · 主线目标"
	if not bool(area.get("current", false)) and not bool(area.get("unlocked", true)):
		text += " · 未解锁 · 完成三处誓火后开放"
	elif bool(area.get("current", false)):
		text += " · 当前地区"
	elif bool(area.get("visited", false)):
		text += " · 已到访"
	else:
		text += " · 未到访"
	return text


func _world_route_hover_text(route: Dictionary) -> String:
	var status := "点击查看"
	if not bool(route.get("unlocked", true)):
		status = "未解锁"
	elif bool(route.get("current", false)):
		status = "当前道路 · 点击查看"
	return "路线 · %s · %s" % [str(route.get("label", "")), status]
