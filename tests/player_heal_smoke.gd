extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")


func _ready() -> void:
	var player := PLAYER_SCENE.instantiate() as CharacterBody2D
	add_child(player)
	await get_tree().process_frame
	player.call("debug_set_health", 1)
	player.call("heal_by", 20)
	if int(player.get("health")) > 1:
		print("PLAYER_HEAL_BY_SMOKE_OK")
	else:
		push_error("PLAYER_HEAL_BY_SMOKE_FAIL")
	get_tree().quit()
