extends Node2D

const ELITE := preload("res://scenes/visual/assets/hud/elite.png")
var _elite: bool
var _ratio := 1.0
var _lag := 1.0
var _tween: Tween


func _init(bar_y: float = -28.0, elite := false) -> void:
	name = "HealthBar"
	z_index = 5
	position.y = bar_y
	_elite = elite
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func set_ratio(ratio: float) -> void:
	var next := clampf(ratio, 0.0, 1.0)
	if next == _ratio:
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	if next < _ratio and is_inside_tree():
		_tween = create_tween()
		_tween.tween_method(_show_lag, _lag, next, 0.24)
	else:
		_lag = next
	_ratio = next
	queue_redraw()


func _show_lag(value: float) -> void:
	_lag = value
	queue_redraw()


func _draw() -> void:
	if _elite:
		draw_texture(ELITE, Vector2(-25, -13))
	else:
		draw_rect(Rect2(-14, -3, 28, 5), Color("191115"))
	var width := 40 if _elite else 26
	var height := 4 if _elite else 3
	var bar := Rect2(-width * 0.5, -2, width, height)
	draw_rect(bar, Color("49272b"))
	bar.size.x = roundf(width * _lag)
	draw_rect(bar, Color("ffda98"))
	bar.size.x = roundf(width * _ratio)
	draw_rect(bar, Color("c33834"))
	bar.size.y = 1
	draw_rect(bar, Color("ff7460"))
