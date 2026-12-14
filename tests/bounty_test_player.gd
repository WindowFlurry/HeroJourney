extends Node2D

signal died
signal health_changed(current: int, maximum: int)
signal training_action(action_name: String)

var dead := false
var input_locked := false
var health := 100
var max_health := 100
var profession := "warrior"
var selected_quick_slot := 0


func take_damage(_amount: int, _from_boss: bool = false) -> void:
	pass


func get_save_data() -> Dictionary:
	return {
		"position": [global_position.x, global_position.y],
		"health": health,
		"max_health": max_health,
		"profession": profession,
	}


func set_input_locked(value: bool) -> void:
	input_locked = value


func get_profession_weapon_item() -> String:
	return "warrior_weapon"
