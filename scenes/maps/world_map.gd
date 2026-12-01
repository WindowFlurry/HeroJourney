extends Node2D

const GRAYFIR := "res://scenes/maps/grayfir_region.tscn"
const SACRED_VALLEY := "res://scenes/maps/sacred_valley.tscn"
const WHITE_DEER_TOWN := "res://scenes/maps/white_deer_town_map.tscn"
const BIRCH_WOODLAND := "res://scenes/maps/birch_woodland.tscn"
const OATHBREAK_ABBEY := "res://scenes/maps/oathbreak_abbey.tscn"
const RED_ASH_COAST := "res://scenes/maps/red_ash_coast.tscn"
const EMBER_CROWN_ISLAND := "res://scenes/maps/ember_crown_island.tscn"
const ROAD_101 := "res://scenes/maps/road_101_sacred_path.tscn"
const ROAD_110 := "res://scenes/maps/road_110_graydeer_way.tscn"
const ROAD_120 := "res://scenes/maps/road_120_birch_trail.tscn"
const ROAD_130 := "res://scenes/maps/road_130_oath_way.tscn"
const ROAD_140 := "res://scenes/maps/road_140_ash_way.tscn"


func _ready() -> void:
	var player := get_node_or_null("Player") as Node2D
	if player != null:
		var spawn := get_node_or_null("PlayerSpawn") as Node2D
		player.global_position = spawn.global_position if spawn != null else Vector2(240, 135)
		var camera := player.get_node_or_null("Camera2D") as Camera2D
		if camera != null:
			camera.enabled = false
	var hud = get_node_or_null("HUD")
	if hud != null:
		hud.call("set_objective", "探索白鹿地区")
		hud.call("show_tutorial", "点击区域或道路进入地图")


func _open(path: String) -> void:
	get_tree().change_scene_to_file(path)


func _on_grayfir_pressed() -> void:
	_open(GRAYFIR)


func _on_sacred_valley_pressed() -> void:
	_open(SACRED_VALLEY)


func _on_white_deer_town_pressed() -> void:
	_open(WHITE_DEER_TOWN)


func _on_birch_woodland_pressed() -> void:
	_open(BIRCH_WOODLAND)


func _on_oathbreak_abbey_pressed() -> void:
	_open(OATHBREAK_ABBEY)


func _on_red_ash_coast_pressed() -> void:
	_open(RED_ASH_COAST)


func _on_ember_crown_island_pressed() -> void:
	_open(EMBER_CROWN_ISLAND)


func _on_road_101_pressed() -> void:
	_open(ROAD_101)


func _on_road_110_pressed() -> void:
	_open(ROAD_110)


func _on_road_120_pressed() -> void:
	_open(ROAD_120)


func _on_road_130_pressed() -> void:
	_open(ROAD_130)


func _on_road_140_pressed() -> void:
	_open(ROAD_140)

