extends Node2D

const WORLD_MAP := "res://scenes/level/game.tscn"


func _on_back_pressed() -> void:
	if BountySystem != null and not BountySystem.can_change_scene():
		var hud := get_tree().get_first_node_in_group("HUD")
		if hud != null:
			hud.call("show_notice", "精英仍在追猎，无法离开此区域。", 2.4)
		return
	get_tree().change_scene_to_file(WORLD_MAP)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
