extends Node2D

const WORLD_MAP := "res://scenes/level/game.tscn"


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(WORLD_MAP)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
