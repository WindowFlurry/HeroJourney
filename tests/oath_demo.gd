extends Node2D


func _ready() -> void:
	Global.reset_state()
	Global.profession = "warrior"
	Global.profession_skill_unlocked = true
	var player_scene: PackedScene = load("res://scenes/player/player.tscn")
	var player = player_scene.instantiate()
	add_child(player)
	player.global_position = Vector2(240, 150)
	await get_tree().process_frame
	OathChoice.offer("roland", "warrior")
