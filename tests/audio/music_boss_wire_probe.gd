extends Node

# 验证 Boss 脚本真的会触发 Music.play_boss/end_boss（以莫尔为例）。


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")


func _run() -> void:
	await get_tree().process_frame
	var music := get_node("/root/Music")
	get_tree().change_scene_to_file("res://scenes/maps/birch_woodland_overworld.tscn")
	await get_tree().create_timer(2.0).timeout
	var scene := get_tree().current_scene
	var player := get_tree().get_first_node_in_group("Player") as Node2D
	if player != null:
		player.global_position = Vector2(400, 1350)
	var boss := scene.get_node_or_null("Layers/Boss")
	print("MUSIC_WIRE boss_found=", boss != null)
	if boss != null:
		boss.call("_activate")
		await get_tree().create_timer(1.6).timeout
		print("MUSIC_WIRE activated => ", music.call("debug_state"))
		boss.call("_reset_fight")
		await get_tree().create_timer(1.6).timeout
		print("MUSIC_WIRE reset => ", music.call("debug_state"))
	get_tree().quit()
