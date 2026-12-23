extends Control

signal mode_toggle_requested

@onready var map_canvas: Control = $Panel/MapCanvas
@onready var title_label: Label = $Panel/TitleLabel
@onready var mode_label: Label = $Panel/ModeLabel
@onready var hover_info_label: Label = $Panel/HoverInfo
@onready var mode_hint_label: Label = $Panel/ModeHint

var _state: Dictionary = {}
var _hovered: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	map_canvas.set("is_full_map", true)
	map_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	map_canvas.gui_input.connect(_on_canvas_gui_input)
	map_canvas.mouse_exited.connect(_on_canvas_mouse_exited)


func open(value: Dictionary) -> void:
	visible = true
	_hovered = {}
	set_state(value)


func close() -> void:
	visible = false
	_hovered = {}


func set_state(value: Dictionary) -> void:
	_state = value
	map_canvas.call("set_state", value)
	var region: Dictionary = value.get("region", {})
	title_label.text = str(region.get("name", "地图"))
	var local_follow := not bool(value.get("fixed_view", false))
	mode_label.text = "局部跟随" if local_follow else "固定区域图"
	mode_hint_label.text = "点击地图切换：固定区域图" if local_follow else "点击地图切换：局部跟随"
	if not visible:
		return
	if _hovered.is_empty():
		_show_default_info()
	else:
		hover_info_label.text = "%s  ·  %s" % [
			str(_hovered.get("category", "")),
			str(_hovered.get("name", "")),
		]


func _show_default_info() -> void:
	var objective = _state.get("objective", {})
	if objective is Dictionary and not (objective as Dictionary).is_empty():
		hover_info_label.text = "◆ 主线目标  ·  %s" % str(objective.get("name", ""))
	else:
		hover_info_label.text = "移动鼠标到地图标记上查看名称"


func _on_canvas_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			accept_event()
			mode_toggle_requested.emit()
		return
	if event is InputEventMouseMotion:
		_update_hover((event as InputEventMouseMotion).position)


func _on_canvas_mouse_exited() -> void:
	_hovered = {}
	_show_default_info()


func _update_hover(local_position: Vector2) -> void:
	var found: Dictionary = map_canvas.call("marker_at", local_position)
	if found == _hovered:
		return
	_hovered = found
	if _hovered.is_empty():
		_show_default_info()
	else:
		hover_info_label.text = "%s  ·  %s" % [
			str(_hovered.get("category", "")),
			str(_hovered.get("name", "")),
		]
