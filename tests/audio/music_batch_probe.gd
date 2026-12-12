extends Node

# 批量验收探针：逐张地图切场景，打印当前曲目/循环淡化/增益。
# 只读游戏状态；最后测一次 Boss 覆盖与恢复。

const SCENES := [
	["route_101", "res://scenes/maps/route_101_overworld.tscn"],
	["sacred_valley", "res://scenes/maps/sacred_valley_overworld.tscn"],
	["route_130", "res://scenes/maps/route_130_overworld.tscn"],
	["abbey", "res://scenes/maps/oathbreak_abbey_overworld.tscn"],
	["route_120", "res://scenes/maps/route_120_overworld.tscn"],
	["birch", "res://scenes/maps/birch_woodland_overworld.tscn"],
	["route_140", "res://scenes/maps/route_140_overworld.tscn"],
	["coast", "res://scenes/maps/red_ash_coast_overworld.tscn"],
	["wreck_interior", "res://scenes/coast/wreck_interior.tscn"],
	["lighthouse_interior", "res://scenes/coast/lighthouse_interior.tscn"],
	["east_gate", "res://scenes/prologue/east_gate.tscn"],
	["final_island", "res://scenes/coast/final_island.tscn"],
	["monastery_scene", "res://scenes/monastery/monastery.tscn"],
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")


func _run() -> void:
	await get_tree().process_frame
	var music := get_node_or_null("/root/Music")
	var bus := AudioServer.get_bus_index("Music")
	print("MUSIC_BATCH autoload=", music != null, " music_bus=", bus, " bus_db=", AudioServer.get_bus_volume_db(bus))
	for entry in SCENES:
		get_tree().change_scene_to_file(str(entry[1]))
		await get_tree().create_timer(2.0).timeout
		print("MUSIC_BATCH ", entry[0], " => ", music.call("debug_state"))
	get_tree().change_scene_to_file("res://scenes/maps/birch_woodland_overworld.tscn")
	await get_tree().create_timer(1.8).timeout
	music.call("play_boss", "boss_level")
	await get_tree().create_timer(1.4).timeout
	print("MUSIC_BATCH override => ", music.call("debug_state"))
	music.call("end_boss")
	await get_tree().create_timer(1.6).timeout
	print("MUSIC_BATCH resume => ", music.call("debug_state"))
	get_tree().quit()
