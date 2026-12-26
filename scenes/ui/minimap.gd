extends Control

signal open_full_map_requested
const FieldSkin := preload("res://scenes/ui/field_skin.gd")
const COMPASS := preload("res://scenes/visual/assets/hud/north.png")
var _frame := FieldSkin.style()

const C_BOSS := Color(0.7569, 0.2627, 0.1922, 1.0)
const C_SAFE_REGION := Color(0.4078, 0.6157, 0.3490, 1.0)

@onready var map_canvas: Control = $MapCanvas
@onready var title_label: Label = $Title
@onready var mode_label: Label = $ModeLabel
@onready var footer_exit_label: Label = $FooterExit
@onready var task_panel: Panel = $TaskPanel
@onready var task_label: Label = $TaskPanel/TaskLabel

var _task_title: Label
var _journal_key: Label
var _boss_active := false
var _encounter_locked := false
var _danger_border := false
var _boss_phase := 1
var _alert_flash := 0.0
var _safe_zone := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	FieldSkin.image(self, COMPASS, Rect2(68, 16, 15, 15))
	title_label.add_theme_color_override("font_color", FieldSkin.GOLD)
	footer_exit_label.add_theme_color_override("font_color", FieldSkin.TEXT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	gui_input.connect(_on_gui_input)
	task_panel.add_theme_stylebox_override("panel", FieldSkin.style())
	task_panel.draw.connect(_draw_task_trim)
	_task_title = FieldSkin.label(task_panel, Rect2(14, 3, 56, 11), 7, FieldSkin.GOLD)
	_journal_key = FieldSkin.keycap(task_panel, Vector2(0, 4), 5, Vector2(10, 9))
	Settings.bindings_changed.connect(_refresh_map_hint)
	_refresh_map_hint()
	set_process(true)
	queue_redraw()


func _refresh_map_hint() -> void:
	FieldSkin.set_key(_journal_key, Settings.binding_text("quest_log"), 39, 5, 10)
	_journal_key.position.x = task_panel.size.x - _journal_key.size.x - 5
	_fit_task_title()
	var hint: Label = $FooterHint
	hint.text = "%s 地区总览" % Settings.binding_text("world_map")
	var width := hint.get_theme_font("font").get_string_size(hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 5).x
	hint.offset_left = minf(58.0, hint.offset_right - ceilf(width) - 1.0)
	footer_exit_label.offset_right = hint.offset_left - 1.0


func _process(delta: float) -> void:
	if _alert_flash > 0.0:
		_alert_flash = maxf(_alert_flash - delta * 1.8, 0.0)
		queue_redraw()


func set_state(value: Dictionary) -> void:
	if map_canvas != null:
		map_canvas.call("set_state", value)
	var region: Dictionary = value.get("region", {})
	title_label.text = str(region.get("name", "地图"))
	mode_label.text = "局部"
	footer_exit_label.text = str(value.get("footer_exit", ""))
	set_objective_hint(str(value.get("objective_hint", "")), str(value.get("objective_title", "当前目标")))
	var active := bool(value.get("boss_active", false))
	_encounter_locked = bool(value.get("encounter_locked", false))
	_danger_border = bool(value.get("danger_border", false))
	var phase := int(value.get("boss_phase", 1))
	if active and (not _boss_active or phase != _boss_phase):
		_alert_flash = 1.0
	_boss_active = active
	_boss_phase = phase
	_safe_zone = bool(value.get("safe_zone", false))
	queue_redraw()


func set_objective_hint(text_value: String, heading := "当前目标") -> void:
	if task_label.text == text_value and heading == _task_title.text:
		return
	task_panel.visible = not text_value.is_empty()
	_task_title.text = heading
	_fit_task_title()
	task_label.text = text_value
	task_label.add_theme_font_size_override("font_size", 5 if text_value.length() > 23 else 6)


func _fit_task_title() -> void:
	var available := _journal_key.position.x - 16
	var font := _task_title.get_theme_font("font")
	var pixels := 7
	while pixels > 5 and font.get_string_size(_task_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > available:
		pixels -= 1
	_task_title.add_theme_font_size_override("font_size", pixels)
	_task_title.size.x = available


func _draw_task_trim() -> void:
	var points := PackedVector2Array([Vector2(9, 5), Vector2(13, 9), Vector2(9, 13), Vector2(5, 9), Vector2(9, 5)])
	task_panel.draw_polyline(points, FieldSkin.GOLD, 1)
	task_panel.draw_rect(Rect2(8, 8, 2, 2), FieldSkin.GOLD)
	task_panel.draw_rect(Rect2(6, 15, task_panel.size.x - 12, 1), Color("745b39"))


func _draw() -> void:
	draw_style_box(_frame, Rect2(Vector2.ZERO, size))
	if _safe_zone:
		draw_circle(Vector2(62, 8), 2, C_SAFE_REGION)
	if _alert_flash > 0.0:
		var alpha := _alert_flash * 0.92
		draw_rect(Rect2(1.0, 1.0, size.x - 2.0, size.y - 2.0), _alpha(C_BOSS, alpha), false, 1.7)
		draw_rect(Rect2(2.0, 2.0, size.x - 4.0, size.y - 4.0), _alpha(C_BOSS, alpha * 0.5), false, 1.0)
	elif _boss_active or _encounter_locked:
		draw_rect(Rect2(1.0, 1.0, size.x - 2.0, size.y - 2.0), _alpha(C_BOSS, 0.48), false, 1.1)
	elif _danger_border:
		draw_rect(Rect2(1.0, 1.0, size.x - 2.0, size.y - 2.0), _alpha(C_BOSS, 0.30), false, 1.0)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			accept_event()
			open_full_map_requested.emit()


func _alpha(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, alpha)
