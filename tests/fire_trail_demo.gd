extends Node2D


func _ready() -> void:
	Global.reset_state()
	Global.profession = "warrior"
	Global.profession_skill_unlocked = true
	Global.add_oath("moir_warrior")
	var player_scene: PackedScene = load("res://scenes/player/player.tscn")
	var player = player_scene.instantiate()
	add_child(player)
	player.global_position = Vector2(240, 120)
	player.call("setup_profession", "warrior")
	player.set("mouse_direction", Vector2(0, 1))
	player.set("dash_cd_timer", 0.0)
	await get_tree().process_frame
	player.call("_trigger_skill")
