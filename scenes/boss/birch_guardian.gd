extends "res://scenes/boss/boss.gd"

var home_position := Vector2.ZERO


func _ready() -> void:
	super._ready()
	if is_queued_for_deletion():
		return
	home_position = global_position


func _player_on_island() -> bool:
	if player == null:
		return false
	return player.global_position.distance_to(global_position) <= 245.0


func _do_idle(delta: float) -> void:
	var to_player: Vector2 = player.global_position - global_position
	moving = to_player.length() > 58.0
	if moving:
		velocity = to_player.normalized() * move_speed
		move_and_slide()
		global_position = global_position.clamp(
			home_position - Vector2(150, 105),
			home_position + Vector2(110, 105)
		)
	else:
		velocity = Vector2.ZERO
	decision_timer -= delta
	if decision_timer <= 0.0:
		_try_start_skill()
