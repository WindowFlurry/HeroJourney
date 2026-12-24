extends Node2D

const BRONZE := preload("res://scenes/visual/assets/abbey/bell.png")
const GOLD := preload("res://scenes/visual/assets/abbey/bell_gold.png")

var bell_index := 0
var highlighted := false
var active := false


func set_state(is_highlighted: bool, is_active: bool) -> void:
	highlighted = is_highlighted
	active = is_active
	queue_redraw()


func _draw() -> void:
	var tint := Color(1.7, 1.42, 1.0) if highlighted else Color.WHITE
	draw_texture(GOLD if highlighted or active else BRONZE, Vector2(-32, -88), tint)
	if highlighted:
		draw_arc(Vector2(0, -25), 29.0, 3.55, 5.88, 24, Color(1.6, 1.35, 0.7), 1.0)
