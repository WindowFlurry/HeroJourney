extends Panel

const Growth := preload("res://scenes/ui/growth_skin.gd")
const RED := Color("cb3c3a")
const COPPER := Color("b98158")
const DARK := Color("23191c")

var bar: ProgressBar
var bars: Array[ProgressBar] = []
var status: Label
var _heading: Label
var _compact := false
var _numbers: Label
var _lags: Array[ProgressBar] = []
var _damage: Tween
var _marks: Array[float] = []
var _segment_count := 1
var _phase_segment_count := 0
var _phase_starts: Array[int] = []
var _active_segment := 0
var _fill_color := RED


func setup(
	boss_name: String,
	maximum: int,
	marks: Array[float],
	segment_count: int = 1,
	phase_segment_count: int = 0,
	phase_groups: Array[int] = []
) -> void:
	_marks = marks
	_segment_count = maxi(segment_count, 1)
	_phase_segment_count = clampi(phase_segment_count, 0, _segment_count)
	_phase_starts.clear()
	if not phase_groups.is_empty():
		var cursor := 0
		var valid_groups := true
		for group_size in phase_groups:
			if group_size <= 0:
				valid_groups = false
				break
			cursor += group_size
		if valid_groups and cursor == _segment_count:
			cursor = 0
			for group_size in phase_groups:
				_phase_starts.append(cursor)
				cursor += group_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var root := get_parent() as Control
	root.resized.connect(_fit_width)
	add_theme_stylebox_override("panel", Growth.style(DARK, COPPER, 3))
	_heading = Growth.label(self, boss_name, Rect2(51, 2, 120, 15), 9)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var initial_phase := "第一阶段" if _phase_segment_count > 0 else ""
	status = Growth.label(self, initial_phase, Rect2(10, 2, 47, 15), 6, Color("f29571"))
	_numbers = Growth.label(self, "", Rect2(165, 2, 47, 15), 6, Color("ead6b7"))
	_numbers.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bars.clear()
	_lags.clear()
	for i in _segment_count:
		var lag := _meter(maximum, Color("ffce83"))
		var meter := _meter(maximum, _fill_color)
		_lags.append(lag)
		bars.append(meter)
	bar = bars[0]
	if _segment_count == 1:
		bar.draw.connect(_draw_marks)
	_fit_width()
	refresh(maximum, maximum, 1 if _phase_segment_count > 0 else 0, 0)


func _fit_width() -> void:
	var viewport_width := (get_parent() as Control).size.x
	# The two permanent HUD panels each occupy 97 logical pixels.
	_compact = viewport_width < 450
	var width := clampf(viewport_width - 206, 110, 222) if _compact else 222.0
	position = Vector2(roundf((viewport_width - width) / 2), 8)
	var bar_top := 28 if _compact else 18
	var meter_height := 5 if _compact else 7
	var gap := 1
	if _segment_count > 1:
		meter_height = 4 if _compact else 5
	var total_y := float(bar_top)
	for i in _segment_count:
		if i > 0 and _phase_starts.has(i):
			total_y += 2.0
		total_y += meter_height
		if i < _segment_count - 1:
			total_y += gap
	size = Vector2(width, total_y + 4.0)
	_heading.position.x = 0
	_heading.size.x = width
	_heading.add_theme_font_size_override("font_size", 8 if _compact else 9)
	status.position = Vector2(6, 13) if _compact else Vector2(10, 2)
	_numbers.position = Vector2(width - 53, 13) if _compact else Vector2(width - 57, 2)
	var inset := 6 if _compact else 10
	var y := float(bar_top)
	for i in bars.size():
		if i > 0 and _phase_starts.has(i):
			y += 2.0
		for meter in [bars[i], _lags[i]]:
			meter.position = Vector2(inset, y)
			meter.size = Vector2(width - inset * 2, meter_height)
		y += meter_height + gap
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


func set_fill_color(tint: Color) -> void:
	_fill_color = tint
	for meter in bars:
		meter.add_theme_stylebox_override("fill", _fill_style(tint))
	if bar != null:
		queue_redraw()


func refresh(current: int, maximum: int, phase := 0, active_segment := -1) -> void:
	if bars.is_empty():
		return
	if active_segment >= 0:
		_active_segment = clampi(active_segment, 0, bars.size() - 1)
	if phase > 0:
		status.text = "第三阶段" if phase >= 3 else ("第二阶段" if phase == 2 else "第一阶段")
	var hp := clampi(current, 0, maximum)
	bar = bars[_active_segment]
	_numbers.text = "%d / %d" % [hp, maximum]
	var hit := false
	for i in bars.size():
		var target := hp if i == _active_segment else (0 if i < _active_segment else maximum)
		if i == _active_segment and target < bars[i].value and is_visible_in_tree():
			hit = true
		bars[i].max_value = maximum
		bars[i].value = target
		_lags[i].max_value = maximum
		if i != _active_segment:
			_lags[i].value = target
	if _damage and _damage.is_valid():
		_damage.kill()
	if hit:
		_damage = create_tween()
		_damage.tween_property(_lags[_active_segment], "value", float(hp), 0.32).set_delay(0.06)
	else:
		_lags[_active_segment].value = hp


func _draw_marks() -> void:
	for ratio in _marks:
		var center := Vector2(roundf(bar.size.x * ratio), floorf(bar.size.y / 2))
		bar.draw_rect(Rect2(center - Vector2(1, center.y), Vector2(2, bar.size.y)), DARK)
		var diamond := PackedVector2Array([center + Vector2.UP * 3, center + Vector2.RIGHT * 3, center + Vector2.DOWN * 3, center + Vector2.LEFT * 3])
		bar.draw_colored_polygon(diamond, Growth.GOLD)
		bar.draw_rect(Rect2(center - Vector2.ONE, Vector2(2, 2)), DARK)


func _draw() -> void:
	for meter in bars:
		var track := Rect2(meter.position, meter.size)
		draw_rect(track.grow(1), Color("0d0b0e"))
		draw_rect(track, Color("49232a"))
	if _compact:
		return
	for side in [-1, 1]:
		var x := 0 if side == -1 else 222
		var wing := PackedVector2Array([Vector2(x, 18), Vector2(x + 6 * side, 16), Vector2(x + 13 * side, 6), Vector2(x + 7 * side, 21), Vector2(x, 23), Vector2(x, 18)])
		draw_colored_polygon(wing, Color("372633"))
		draw_polyline(wing, COPPER, 1)
		var gem := PackedVector2Array([Vector2(x, 17), Vector2(x + 4, 21), Vector2(x, 25), Vector2(x - 4, 21), Vector2(x, 17)])
		draw_colored_polygon(gem, Color("ab362a"))
		draw_polyline(gem, Growth.GOLD, 1)
		draw_rect(Rect2(x - 1, 19, 1, 1), Growth.TITLE)
