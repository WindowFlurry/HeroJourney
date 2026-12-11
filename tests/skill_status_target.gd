extends Node2D

signal died

@export var maximum_health := 500
@export var boss_target := false
@export var boss_name := "Boss"

var max_health := 500
var health := 500
var move_speed := 80.0
var attack_cooldown := 0.0
var windup_time := 0.0
var velocity := Vector2.ZERO
var dead := false
var state := "idle"
var recover_timer := 0.0
var is_boss := false
var damage_taken := 0
var hit_count := 0


func _ready() -> void:
	max_health = maximum_health
	health = max_health
	is_boss = boss_target
	name = boss_name if boss_target else "SkillTarget"
	add_to_group("Enemies")


func take_damage(amount: int) -> void:
	take_damage_from(amount, Vector2.ZERO)


func take_damage_from(amount: int, _source_pos: Vector2) -> void:
	if dead:
		return
	damage_taken += amount
	hit_count += 1
	health = maxi(0, health - amount)
	if health <= 0:
		dead = true
		remove_from_group("Enemies")
		died.emit()


func apply_stagger(duration: float) -> void:
	attack_cooldown = maxf(attack_cooldown, duration)
	windup_time = 0.0


func get_hit_boxes() -> Array:
	return [{"rect": Rect2(global_position + Vector2(-10, -20), Vector2(20, 20)), "multiplier": 1.0, "region": "body"}]


func hit_test_projectile(point: Vector2, radius: float) -> Dictionary:
	return {"hit": point.distance_to(global_position + Vector2(0, -10)) <= radius + 12.0, "multiplier": 1.0}
