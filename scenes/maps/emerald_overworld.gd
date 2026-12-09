extends "res://scenes/prologue/prologue_scene_base.gd"

const ROUTE_101 := "res://scenes/maps/route_101_overworld.tscn"
const SACRED_VALLEY := "res://scenes/maps/sacred_valley_overworld.tscn"
const ROUTE_120 := "res://scenes/maps/route_120_overworld.tscn"
const BIRCH_WOODLAND := "res://scenes/maps/birch_woodland_overworld.tscn"
const ROUTE_130 := "res://scenes/maps/route_130_overworld.tscn"
const OATHBREAK_ABBEY := "res://scenes/maps/oathbreak_abbey_overworld.tscn"
const ROUTE_140 := "res://scenes/maps/route_140_overworld.tscn"
const RED_ASH_COAST := "res://scenes/maps/red_ash_coast_overworld.tscn"
const EMBER_CROWN_ISLAND := "res://scenes/maps/ember_crown_island_overworld.tscn"

const MAP_DATA := {
	"route_101": {
		"default": Vector2(480, 464),
		"spawns": {"south": Vector2(480, 464), "north": Vector2(480, 76)},
		"objective": "穿过 101 神谕山径",
		"exits": [
			{"side": "south", "limit": 510.0, "target": "res://scenes/maps/grayfir_village_overworld.tscn", "spawn": "route101"},
			{"side": "north", "limit": 30.0, "target": SACRED_VALLEY, "spawn": "south"},
		],
	},
	"sacred_valley": {
		"default": Vector2(470, 500),
		"spawns": {"south": Vector2(470, 500)},
		"objective": "探索神谕山谷",
		"exits": [{"side": "south", "limit": 510.0, "target": ROUTE_101, "spawn": "north"}],
	},
	"route_120": {
		"default": Vector2(470, 130),
		"spawns": {"north": Vector2(470, 130), "south": Vector2(470, 490)},
		"objective": "沿 120 白桦径前进",
		"exits": [
			{"side": "north", "limit": 30.0, "target": "res://scenes/maps/white_deer_town_overworld.tscn", "spawn": "route_120"},
			{"side": "south", "limit": 510.0, "target": BIRCH_WOODLAND, "spawn": "north"},
		],
	},
	"birch_woodland": {
		"default": Vector2(470, 464),
		"spawns": {"south": Vector2(470, 464), "east": Vector2(884, 280)},
		"objective": "探索白桦林地",
		"exits": [
			{"side": "south", "limit": 510.0, "target": ROUTE_120, "spawn": "north"},
		],
	},
	"route_130": {
		"default": Vector2(470, 490),
		"spawns": {"south": Vector2(470, 490), "north": Vector2(470, 76)},
		"objective": "沿 130 失誓朝圣路前进",
		"exits": [
			{"side": "south", "limit": 510.0, "target": "res://scenes/maps/white_deer_town_overworld.tscn", "spawn": "route_130"},
			{"side": "north", "limit": 30.0, "target": OATHBREAK_ABBEY, "spawn": "south"},
		],
	},
	"oathbreak_abbey": {
		"default": Vector2(90, 290),
		"spawns": {"west": Vector2(90, 290)},
		"objective": "调查失誓修道院",
		"exits": [{"side": "west", "limit": 24.0, "target": ROUTE_130, "spawn": "east"}],
	},
	"route_140": {
		"default": Vector2(76, 290),
		"spawns": {"west": Vector2(76, 290), "east": Vector2(884, 290)},
		"objective": "沿 140 赤烬驿道前进",
		"exits": [
			{"side": "west", "limit": 24.0, "target": "res://scenes/maps/white_deer_town_overworld.tscn", "spawn": "route_140"},
			{"side": "east", "limit": 936.0, "target": RED_ASH_COAST, "spawn": "west"},
		],
	},
	"red_ash_coast": {
		"default": Vector2(470, 76),
		"spawns": {"north": Vector2(470, 76), "east": Vector2(884, 300)},
		"objective": "探索赤烬海岸",
		"exits": [
			{"side": "north", "limit": 30.0, "target": ROUTE_140, "spawn": "south"},
			{"side": "east", "limit": 936.0, "target": EMBER_CROWN_ISLAND, "spawn": "west"},
		],
	},
	"ember_crown_island": {
		"default": Vector2(90, 300),
		"spawns": {"west": Vector2(90, 300)},
		"objective": "前往烬冠峰",
		"exits": [{"side": "west", "limit": 24.0, "target": RED_ASH_COAST, "spawn": "east"}],
	},
}

@export var map_id := ""


func on_scene_ready() -> void:
	var data: Dictionary = MAP_DATA[map_id]
	var default_spawn: Vector2 = data["default"]
	resolve_spawn(default_spawn, data.get("spawns", {}))
	player.set_spawn_position(default_spawn)
	set_objective(str(data["objective"]))
	set_tutorial("沿道路或出口继续探索")
	if map_id == "sacred_valley" and not Global.sacred_valley_intro_seen and Global.profession.is_empty():
		Global.sacred_valley_intro_seen = true
		hud.call("show_dialog", "旁白", "触摸职业石碑，选择战士、游侠或法师。离开山谷前可以重新选择一次。")


func on_scene_process(_delta: float) -> void:
	var data: Dictionary = MAP_DATA[map_id]
	for edge in data["exits"]:
		var reached := false
		match str(edge["side"]):
			"west":
				reached = player.global_position.x <= float(edge["limit"])
			"east":
				reached = player.global_position.x >= float(edge["limit"])
			"north":
				reached = player.global_position.y <= float(edge["limit"])
			"south":
				reached = player.global_position.y >= float(edge["limit"])
		if reached:
			travel_to(str(edge["target"]), str(edge["spawn"]))
			return


func on_after_revive() -> void:
	var data: Dictionary = MAP_DATA[map_id]
	player.global_position = data["default"]
