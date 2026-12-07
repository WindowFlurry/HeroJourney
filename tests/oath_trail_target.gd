extends Node2D

var damage_taken := 0


func _ready() -> void:
	add_to_group("Enemies")


func take_damage_from(amount: int, _source_pos: Vector2) -> void:
	damage_taken += amount
