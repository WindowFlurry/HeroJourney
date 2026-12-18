extends "res://scenes/prologue/prologue_scene_base.gd"

const ROUTE_101 := "res://scenes/maps/route_101_overworld.tscn"
const SACRED_VALLEY := "res://scenes/maps/sacred_valley_overworld.tscn"
const ROUTE_120 := "res://scenes/maps/route_120_overworld.tscn"
const BIRCH_WOODLAND := "res://scenes/maps/birch_woodland_overworld.tscn"
const ROUTE_130 := "res://scenes/maps/route_130_overworld.tscn"
const OATHBREAK_ABBEY := "res://scenes/maps/oathbreak_abbey_overworld.tscn"
const ROUTE_140 := "res://scenes/maps/route_140_overworld.tscn"
const RED_ASH_COAST := "res://scenes/maps/red_ash_coast_overworld.tscn"

const MAP_TITLES := {
	"route_101": "101 · 神谕山径",
	"sacred_valley": "神谕山谷",
	"route_120": "120 · 白桦径",
	"route_130": "130 · 失誓朝圣路",
	"route_140": "140 · 赤烬驿道",
}

const MAP_DATA := {
	"route_101": {
		"default": Vector2(480, 380),
		"spawns": {"south": Vector2(480, 380), "north": Vector2(480, 132)},
		"objective": "穿过 101 神谕山径",
		"exits": [
			{"rect": Rect2(450.0, 409.0, 62.0, 48.0), "target": "res://scenes/maps/grayfir_village_overworld.tscn", "spawn": "route101"},
			{"rect": Rect2(454.0, 60.0, 52.0, 54.0), "target": SACRED_VALLEY, "spawn": "south"},
		],
	},
	"sacred_valley": {
		"default": Vector2(470, 500),
		"spawns": {"south": Vector2(470, 500)},
		"objective": "探索神谕山谷",
		"exits": [
			{"rect": Rect2(455.0, 510.0, 48.0, 30.0), "target": ROUTE_101, "spawn": "north"},
		],
	},
	"route_120": {
		"default": Vector2(470, 130),
		"spawns": {"north": Vector2(470, 130), "south": Vector2(470, 490)},
		"objective": "沿 120 白桦径前进",
		"exits": [
			{"rect": Rect2(440.0, 0.0, 62.0, 31.0), "target": "res://scenes/maps/white_deer_town_overworld.tscn", "spawn": "route_120"},
			{"rect": Rect2(440.0, 510.0, 62.0, 30.0), "target": BIRCH_WOODLAND, "spawn": "north"},
		],
	},
	"route_130": {
		"default": Vector2(470, 490),
		"spawns": {"south": Vector2(470, 490), "north": Vector2(470, 132)},
		"objective": "沿 130 失誓朝圣路前进",
		"exits": [
			{"rect": Rect2(440.0, 510.0, 62.0, 30.0), "target": "res://scenes/maps/white_deer_town_overworld.tscn", "spawn": "route_130"},
			{"rect": Rect2(455.0, 70.0, 34.0, 46.0), "target": OATHBREAK_ABBEY, "spawn": "south"},
		],
	},
	"route_140": {
		"default": Vector2(76, 290),
		"spawns": {"west": Vector2(76, 290), "east": Vector2(884, 290)},
		"objective": "沿 140 赤烬驿道前进",
		"exits": [
			{"rect": Rect2(0.0, 262.0, 25.0, 64.0), "target": "res://scenes/maps/white_deer_town_overworld.tscn", "spawn": "route_140"},
			{"rect": Rect2(936.0, 262.0, 24.0, 64.0), "target": RED_ASH_COAST, "spawn": "west"},
		],
	},
}

@export var map_id := ""


func on_scene_ready() -> void:
	show_map_title(str(MAP_TITLES.get(map_id, "")))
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
		var zone: Rect2 = edge["rect"]
		if player_in_zone(zone):
			travel_to(str(edge["target"]), str(edge["spawn"]))
			return


func on_after_revive() -> void:
	var data: Dictionary = MAP_DATA[map_id]
	player.global_position = data["default"]
