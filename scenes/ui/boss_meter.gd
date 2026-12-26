extends Panel

const Growth := preload("res://scenes/ui/growth_skin.gd")
const RED := Color("cb3c3a")
const COPPER := Color("b98158")
const DARK := Color("23191c")

var bar: ProgressBar
var status: Label
var _heading: Label
var _compact := false
var _numbers: Label
var _lag: ProgressBar
var _damage: Tween
var _marks: Array[float] = []


func setup(boss_name: String, maximum: int, marks: Array[float]) -> void:
	_marks = marks
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var root := get_parent() as Control
	root.resized.connect(_fit_width)
	add_theme_stylebox_override("panel", Growth.style(DARK, COPPER, 3))
	_heading = Growth.label(self, boss_name, Rect2(51, 2, 120, 15), 9)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status = Growth.label(self, "第一阶段" if not marks.is_empty() else "", Rect2(10, 2, 47, 15), 6, Color("f29571"))
	_numbers = Growth.label(self, "", Rect2(165, 2, 47, 15), 6, Color("ead6b7"))
	_numbers.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lag = _meter(maximum, Color("ffce83"))
	bar = _meter(maximum, RED)
	bar.draw.connect(_draw_marks)
	_fit_width()
	refresh(maximum, maximum)


func _fit_width() -> void:
	var viewport_width := (get_parent() as Control).size.x
	# The two permanent HUD panels each occupy 97 logical pixels.
	_compact = viewport_width < 450
	var width := clampf(viewport_width - 206, 110, 222) if _compact else 222.0
	position = Vector2(roundf((viewport_width - width) / 2), 8)
	size = Vector2(width, 38 if _compact else 31)
	_heading.position.x = 0
	_heading.size.x = width
	_heading.add_theme_font_size_override("font_size", 8 if _compact else 9)
	status.position = Vector2(6, 13) if _compact else Vector2(10, 2)
	_numbers.position = Vector2(width - 53, 13) if _compact else Vector2(width - 57, 2)
	var inset := 6 if _compact else 10
	for meter in [bar, _lag]:
		meter.position = Vector2(inset, 28 if _compact else 18)
		meter.size = Vector2(width - inset * 2, 5 if _compact else 7)
	queue_redraw()


func _meter(maximum: int, tint: Color) -> ProgressBar:
	var meter := ProgressBar.new()
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.show_percentage = false
	meter.max_value = maximum
	meter.value = maximum
	meter.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	var fill := Growth.style(tint)
	fill.border_width_top = 1
	fill.border_width_bottom = 1
	fill.border_color = tint.lightened(0.35)
	meter.add_theme_stylebox_override("fill", fill)
	add_child(meter)
	return meter


func refresh(current: int, maximum: int, phase := 0) -> void:
	if phase > 0:
		status.text = "第二阶段" if phase == 2 else "第一阶段"
	var hp := clampi(current, 0, maximum)
	if hp == bar.value and maximum == bar.max_value and not _numbers.text.is_empty():
		return
	_numbers.text = "%d / %d" % [hp, maximum]
	var hit := hp < bar.value and maximum == bar.max_value and is_visible_in_tree()
	bar.max_value = maximum
	bar.value = hp
	_lag.max_value = maximum
	if _damage and _damage.is_valid():
		_damage.kill()
	if hit:
		_damage = create_tween()
		_damage.tween_property(_lag, "value", float(hp), 0.32).set_delay(0.06)
	else:
		_lag.value = hp


func _draw_marks() -> void:
	for ratio in _marks:
		var center := Vector2(roundf(bar.size.x * ratio), floorf(bar.size.y / 2))
		bar.draw_rect(Rect2(center - Vector2(1, center.y), Vector2(2, bar.size.y)), DARK)
		var diamond := PackedVector2Array([center + Vector2.UP * 3, center + Vector2.RIGHT * 3, center + Vector2.DOWN * 3, center + Vector2.LEFT * 3])
		bar.draw_colored_polygon(diamond, Growth.GOLD)
		bar.draw_rect(Rect2(center - Vector2.ONE, Vector2(2, 2)), DARK)


func _draw() -> void:
	var track := Rect2(bar.position, bar.size)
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
