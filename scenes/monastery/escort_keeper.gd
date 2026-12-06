extends Node2D

signal health_changed(current: int, maximum: int)
signal defeated

var max_health := 100
var health := 100
var dead := false


func setup(max_hp: int = 100) -> void:
	max_health = maxi(max_hp, 1)
	health = max_health
	dead = false
	health_changed.emit(health, max_health)


func take_damage(amount: int) -> void:
	if dead or amount <= 0:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	if health <= 0:
		dead = true
		defeated.emit()


func reset_health() -> void:
	health = max_health
	dead = false
	health_changed.emit(health, max_health)
