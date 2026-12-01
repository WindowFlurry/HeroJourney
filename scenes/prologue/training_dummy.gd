extends Node2D

var dead := false
var shake := 0.0
var base_position := Vector2.ZERO


func _ready() -> void:
	add_to_group("Enemies")
	add_to_group("TrainingDummies")
	base_position = position


func _process(delta: float) -> void:
	if shake > 0.0:
		shake -= delta
		position.x = base_position.x + sin(shake * 85.0) * 2.8 * maxf(shake, 0.0)
	else:
		position = base_position


func is_hit_by_attack(attacker_pos: Vector2, dir: Vector2, reach: float) -> bool:
	var center := global_position + Vector2(0, -16)
	var offset := center - attacker_pos
	if offset.length() > reach + 8.0:
		return false
	return offset.length() < 0.5 or offset.normalized().dot(dir) > -0.12


func take_damage(amount: int) -> void:
	take_damage_from(amount, Vector2.INF)


func take_damage_from(amount: int, _source_pos: Vector2) -> void:
	shake = 0.18
	Global.spawn_damage_number(global_position + Vector2(0, -28), amount, Color(1.0, 0.82, 0.42))

