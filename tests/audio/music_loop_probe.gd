extends Node

# 验收 Boss 曲 2.5s 与修道院 8s 的循环交叉淡化。
# 直接 seek 到结尾附近，不必等完整曲目。


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")


func _run() -> void:
	await get_tree().process_frame
	var music := get_node("/root/Music")

	# final_island → boss_final，174s，2.5s 循环淡化
	get_tree().change_scene_to_file("res://scenes/coast/final_island.tscn")
	await get_tree().create_timer(2.0).timeout
	music.call("debug_seek", 170.0)
	await get_tree().create_timer(2.5).timeout
	print("MUSIC_LOOP boss_mid => ", music.call("debug_state"))
	await get_tree().create_timer(2.5).timeout
	print("MUSIC_LOOP boss_after => ", music.call("debug_state"))

	# route_130 → abbey，293s，8s 循环淡化
	get_tree().change_scene_to_file("res://scenes/maps/route_130_overworld.tscn")
	await get_tree().create_timer(2.0).timeout
	music.call("debug_seek", 284.0)
	await get_tree().create_timer(10.5).timeout
	print("MUSIC_LOOP abbey_after => ", music.call("debug_state"))
	get_tree().quit()
