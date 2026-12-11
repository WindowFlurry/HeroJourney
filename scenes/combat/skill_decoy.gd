extends Node2D

var health := 10.0
var life := 5.0


func _ready() -> void:
	z_index = 2
	queue_redraw()


func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()


func take_damage(amount: int) -> void:
	health -= float(amount)
	modulate = Color(1.0, 0.42, 0.32, modulate.a)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color(1.0, 0.8, 0.55, 1.0), 0.12)
	if health <= 0.0:
		queue_free()


func take_damage_from(amount: int, _source_pos: Vector2) -> void:
	take_damage(amount)


func _draw() -> void:
	draw_circle(Vector2(0, -13), 10.0, Color(0.7, 0.48, 0.22, 0.9))
	draw_rect(Rect2(-7, -5, 14, 17), Color(0.38, 0.24, 0.12, 0.95))
	draw_line(Vector2(-5, -27), Vector2(5, -20), Color(0.95, 0.72, 0.32, 0.9), 2.0)
