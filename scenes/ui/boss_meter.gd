extends Panel

const Growth := preload("res://scenes/ui/growth_skin.gd")
const SEGMENT_COLORS: Array[Color] = [
	Color("cb3c3a"),
	Color("e06b2f"),
	Color("d6b23c"),
	Color("5ba85a"),
	Color("42a8a8"),
]
const COPPER := Color("b98158")
const DARK := Color("23191c")

var bar: ProgressBar
var status: Label
var remaining_label: Label
var _heading: Label
var _compact := false
var _numbers: Label
var _lag: ProgressBar
var _damage: Tween
var _marks: Array[float] = []
var _segment_count := 1
var _active_segment := 0
var _styled_segment := -1


func setup(
	boss_name: String,
	maximum: int,
	marks: Array[float],
	segment_count: int = 1,
	phase_segment_count: int = 0,
	_phase_groups: Array[int] = []
) -> void:
	_marks = marks
	_segment_count = maxi(segment_count, 1)
	_active_segment = 0
	_styled_segment = -1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var root := get_parent() as Control
	add_theme_stylebox_override("panel", Growth.style(DARK, COPPER, 3))
	_heading = Growth.label(self, boss_name, Rect2(51, 2, 120, 15), 9)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var initial_phase := "第一阶段" if phase_segment_count > 0 else ""
	status = Growth.label(self, initial_phase, Rect2(10, 2, 47, 15), 6, Color("f29571"))
	_numbers = Growth.label(self, "", Rect2(165, 2, 47, 15), 6, Color("ead6b7"))
	_numbers.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lag = _meter(maximum, Color("ffce83"))
	bar = _meter(maximum, SEGMENT_COLORS[0])
	bar.draw.connect(_draw_marks)
	remaining_label = Growth.label(self, "", Rect2(0, 0, 24, 15), 8, Growth.TITLE)
	remaining_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	remaining_label.visible = _segment_count > 1
	root.resized.connect(_fit_width)
	_fit_width()
	refresh(maximum, maximum, 1 if phase_segment_count > 0 else 0, 0)


func _fit_width() -> void:
	var viewport_width := (get_parent() as Control).size.x
	# The two permanent HUD panels each occupy 97 logical pixels.
	_compact = viewport_width < 450
	var width := clampf(viewport_width - 206, 110, 222) if _compact else 222.0
	position = Vector2(roundf((viewport_width - width) / 2), 8)
	var bar_top := 28 if _compact else 18
	var meter_height := 5 if _compact else 7
	var inset := 6 if _compact else 10
	var suffix_width := 24.0 if _segment_count > 1 else 0.0
	var suffix_gap := 4.0 if _segment_count > 1 else 0.0
	var bar_width := width - inset * 2.0 - suffix_width - suffix_gap
	size = Vector2(width, float(bar_top) + meter_height + 4.0)
	_heading.position.x = 0
	_heading.size.x = width
	_heading.add_theme_font_size_override("font_size", 8 if _compact else 9)
	status.position = Vector2(6, 13) if _compact else Vector2(10, 2)
	_numbers.position = Vector2(width - 53, 13) if _compact else Vector2(width - 57, 2)
	_lag.position = Vector2(inset, bar_top)
	_lag.size = Vector2(bar_width, meter_height)
	bar.position = Vector2(inset, bar_top)
	bar.size = Vector2(bar_width, meter_height)
	remaining_label.position = Vector2(width - inset - suffix_width, bar_top - 4)
	remaining_label.size = Vector2(suffix_width, meter_height + 8)
	remaining_label.add_theme_font_size_override("font_size", 8 if _compact else 9)
	if bar != null:
		bar.queue_redraw()
	queue_redraw()


func _meter(maximum: int, tint: Color) -> ProgressBar:
	var meter := ProgressBar.new()
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.show_percentage = false
	meter.max_value = maximum
	meter.value = maximum
	meter.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	meter.add_theme_stylebox_override("fill", _fill_style(tint))
	add_child(meter)
	return meter


func _fill_style(tint: Color) -> StyleBoxFlat:
	var fill := Growth.style(tint)
	fill.border_width_top = 1
	fill.border_width_bottom = 1
	fill.border_color = tint.lightened(0.35)
	return fill


func _segment_color(index: int) -> Color:
	return SEGMENT_COLORS[clampi(index, 0, SEGMENT_COLORS.size() - 1)]


func _apply_segment_style() -> void:
	if _styled_segment == _active_segment:
		return
	_styled_segment = _active_segment
	var tint := _segment_color(_active_segment)
	bar.add_theme_stylebox_override("fill", _fill_style(tint))
	_lag.add_theme_stylebox_override("fill", _fill_style(tint.lightened(0.42)))


func refresh(current: int, maximum: int, phase := 0, active_segment := -1) -> void:
	if bar == null:
		return
	if active_segment >= 0:
		_active_segment = clampi(active_segment, 0, _segment_count - 1)
	if phase > 0:
		status.text = "第三阶段" if phase >= 3 else ("第二阶段" if phase == 2 else "第一阶段")
	var hp := clampi(current, 0, maximum)
	_numbers.text = "%d / %d" % [hp, maximum]
	remaining_label.text = "×%d" % maxi(_segment_count - _active_segment, 1) if _segment_count > 1 else ""
	_apply_segment_style()
	bar.max_value = maximum
	_lag.max_value = maximum
	var hit := hp < int(round(bar.value)) and is_visible_in_tree()
	bar.value = hp
	if _damage and _damage.is_valid():
		_damage.kill()
	if hit:
		_damage = create_tween()
		_damage.tween_property(_lag, "value", float(hp), 0.32).set_delay(0.06)
	else:
		_lag.value = hp
	bar.queue_redraw()


func _draw_marks() -> void:
	for ratio in _marks:
		var center := Vector2(roundf(bar.size.x * ratio), floorf(bar.size.y / 2))
		bar.draw_rect(Rect2(center - Vector2(1, center.y), Vector2(2, bar.size.y)), DARK)
		var diamond := PackedVector2Array([center + Vector2.UP * 3, center + Vector2.RIGHT * 3, center + Vector2.DOWN * 3, center + Vector2.LEFT * 3])
		bar.draw_colored_polygon(diamond, Growth.GOLD)
		bar.draw_rect(Rect2(center - Vector2.ONE, Vector2(2, 2)), DARK)


func _draw() -> void:
	if bar != null:
		var track := Rect2(bar.position, bar.size)
		draw_rect(track.grow(1), Color("0d0b0e"))
		draw_rect(track, Color("49232a"))
	if _compact:
		return
	for side in [-1, 1]:
		var x := 0.0 if side == -1 else size.x
		var wing := PackedVector2Array([Vector2(x, 18), Vector2(x + 6 * side, 16), Vector2(x + 13 * side, 6), Vector2(x + 7 * side, 21), Vector2(x, 23), Vector2(x, 18)])
		draw_colored_polygon(wing, Color("372633"))
		draw_polyline(wing, COPPER, 1)
		var gem := PackedVector2Array([Vector2(x, 17), Vector2(x + 4, 21), Vector2(x, 25), Vector2(x - 4, 21), Vector2(x, 17)])
		draw_colored_polygon(gem, Color("ab362a"))
		draw_polyline(gem, Growth.GOLD, 1)
		draw_rect(Rect2(x - 1, 19, 1, 1), Growth.TITLE)
