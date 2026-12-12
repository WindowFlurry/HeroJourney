extends Node

# 覆盖检查：所有可见/可玩场景都必须在 Music.TRACKS 里有条目。
# 然后实机切几个关键场景，确认新曲和 110 / 海路生效。

const SCENES := [
	"res://scenes/ui/main_menu.tscn",
	"res://scenes/level/game.tscn",
	"res://scenes/maps/grayfir_village_overworld.tscn",
	"res://scenes/maps/white_deer_town_overworld.tscn",
	"res://scenes/maps/route_101_overworld.tscn",
	"res://scenes/maps/sacred_valley_overworld.tscn",
	"res://scenes/maps/route_110_overworld.tscn",
	"res://scenes/maps/route_120_overworld.tscn",
	"res://scenes/maps/birch_woodland_overworld.tscn",
	"res://scenes/maps/route_130_overworld.tscn",
	"res://scenes/maps/oathbreak_abbey_overworld.tscn",
	"res://scenes/maps/route_140_overworld.tscn",
	"res://scenes/maps/red_ash_coast_overworld.tscn",
	"res://scenes/coast/coast.tscn",
	"res://scenes/coast/wreck_interior.tscn",
	"res://scenes/coast/lighthouse_interior.tscn",
	"res://scenes/coast/sea_route.tscn",
	"res://scenes/coast/final_island.tscn",
	"res://scenes/monastery/monastery.tscn",
	"res://scenes/prologue/east_gate.tscn",
	"res://scenes/maps/grayfir_region.tscn",
	"res://scenes/maps/white_deer_town_map.tscn",
	"res://scenes/maps/road_101_sacred_path.tscn",
	"res://scenes/maps/road_110_graydeer_way.tscn",
	"res://scenes/maps/road_120_birch_trail.tscn",
	"res://scenes/maps/road_130_oath_way.tscn",
	"res://scenes/maps/road_140_ash_way.tscn",
	"res://scenes/prologue/grayfir_village.tscn",
	"res://scenes/prologue/white_deer_town.tscn",
	"res://scenes/prologue/player_house.tscn",
	"res://scenes/prologue/blacksmith.tscn",
	"res://scenes/prologue/gareth_house.tscn",
	"res://scenes/prologue/plaza.tscn",
]

const SPOT_CHECKS := [
	["menu", "res://scenes/ui/main_menu.tscn"],
	["game", "res://scenes/level/game.tscn"],
	["white_deer", "res://scenes/maps/white_deer_town_overworld.tscn"],
	["route_110", "res://scenes/maps/route_110_overworld.tscn"],
	["sea_route", "res://scenes/coast/sea_route.tscn"],
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")


func _run() -> void:
	await get_tree().process_frame
	var music := get_node("/root/Music")
	var missing: Array[String] = []
	for path in SCENES:
		if not bool(music.call("has_track", path)):
			missing.append(path)
	print("MUSIC_COVER total=", SCENES.size(), " missing=", missing)
	for entry in SPOT_CHECKS:
		get_tree().change_scene_to_file(str(entry[1]))
		await get_tree().create_timer(2.0).timeout
		print("MUSIC_COVER ", entry[0], " => ", music.call("debug_state"))
	get_tree().quit()
