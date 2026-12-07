extends Node2D

var burst_color := Color(0.55, 0.8, 1.0, 0.9)
var max_radius := 34.0
var life := 0.35
var total_life := 0.35


func setup(radius: float, color: Color) -> void:
	max_radius = radius
	burst_color = color
	life = 0.35
	total_life = 0.35
	z_index = 2
	queue_redraw()


func _process(delta: float) -> void:
	life -= delta
	queue_redraw()
	if life <= 0.0:
		queue_free()


func _draw() -> void:
	var progress := clampf(1.0 - life / total_life, 0.0, 1.0)
	var radius := max_radius * progress
	var alpha := 1.0 - progress
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(burst_color, alpha), 2.0, false)
	draw_arc(Vector2.ZERO, radius * 0.65, 0.0, TAU, 16, Color(burst_color, alpha * 0.55), 1.0, false)
