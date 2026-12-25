extends Control

signal open_full_map_requested

const C_PANEL := Color(0.1216, 0.1020, 0.0784, 0.97)
const C_BORDER := Color(0.7882, 0.6078, 0.3059, 1.0)
const C_BORDER_DARK := Color(0.4000, 0.2902, 0.1529, 0.95)
const C_GOLD_LIGHT := Color(0.9333, 0.7922, 0.4784, 1.0)
const C_BOSS := Color(0.7569, 0.2627, 0.1922, 1.0)
const C_SAFE_REGION := Color(0.4078, 0.6157, 0.3490, 1.0)

@onready var map_canvas: Control = $MapCanvas
@onready var title_label: Label = $Title
@onready var mode_label: Label = $ModeLabel
@onready var footer_exit_label: Label = $FooterExit

var _boss_active := false
var _encounter_locked := false
var _danger_border := false
var _boss_phase := 1
var _alert_flash := 0.0
var _safe_zone := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	gui_input.connect(_on_gui_input)
	Settings.bindings_changed.connect(_refresh_map_hint)
	_refresh_map_hint()
	set_process(true)
	queue_redraw()


func _refresh_map_hint() -> void:
	var hint: Label = $FooterHint
	hint.text = "%s 地区总览" % Settings.binding_text("world_map")
	var width := hint.get_theme_font("font").get_string_size(hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 4).x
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


func _draw() -> void:
	var outer := Rect2(0.5, 0.5, size.x - 1.0, size.y - 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), C_PANEL, true)
	draw_rect(outer, C_BORDER, false, 1.0)
	draw_rect(Rect2(2.0, 2.0, size.x - 4.0, size.y - 4.0), C_BORDER_DARK, false, 1.0)
	draw_line(Vector2(4.0, 10.5), Vector2(size.x - 4.0, 10.5), C_BORDER_DARK, 1.0, false)
	draw_line(Vector2(4.0, 52.5), Vector2(size.x - 4.0, 52.5), C_BORDER_DARK, 1.0, false)
	if _safe_zone:
		draw_circle(Vector2(53.0, 5.0), 1.7, C_SAFE_REGION)
	# 固定北朝上：指针永远指向屏幕上方。
	var north := PackedVector2Array([
		Vector2(81.0, 1.5),
		Vector2(78.2, 6.2),
		Vector2(81.0, 5.0),
		Vector2(83.8, 6.2),
	])
	draw_colored_polygon(north, C_GOLD_LIGHT)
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
