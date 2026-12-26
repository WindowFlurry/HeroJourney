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
		"objective": "穿过 101 · 神谕山径",
		"exits": [
			{"rect": Rect2(428.0, 394.0, 104.0, 72.0), "target": "res://scenes/maps/grayfir_village_overworld.tscn", "spawn": "route101"},
			{"rect": Rect2(425.0, 54.0, 108.0, 68.0), "target": SACRED_VALLEY, "spawn": "south"},
		],
	},
	"sacred_valley": {
		"default": Vector2(470, 500),
		"spawns": {"south": Vector2(470, 500)},
		"objective": "探索神谕山谷",
		"exits": [
			{"rect": Rect2(438.0, 506.0, 64.0, 34.0), "target": ROUTE_101, "spawn": "north"},
		],
	},
	"route_120": {
		"default": Vector2(470, 130),
		"spawns": {"north": Vector2(470, 130), "south": Vector2(470, 490)},
		"objective": "沿 120 · 白桦径前进",
		"exits": [
			{"rect": Rect2(426.0, 30.0, 88.0, 65.0), "target": "res://scenes/maps/white_deer_town_overworld.tscn", "spawn": "route_120", "prompt": "前往白鹿镇"},
			{"rect": Rect2(426.0, 500.0, 88.0, 40.0), "target": BIRCH_WOODLAND, "spawn": "north", "prompt": "前往白桦林地"},
		],
	},
	"route_130": {
		"default": Vector2(470, 490),
		"spawns": {"south": Vector2(470, 490), "north": Vector2(470, 132)},
		"objective": "沿 130 · 失誓朝圣路前进",
		"exits": [
			{"rect": Rect2(426.0, 500.0, 88.0, 40.0), "target": "res://scenes/maps/white_deer_town_overworld.tscn", "spawn": "route_130", "prompt": "前往白鹿镇"},
			{"rect": Rect2(420.0, 40.0, 100.0, 82.0), "target": OATHBREAK_ABBEY, "spawn": "south", "prompt": "前往失誓修道院"},
		],
	},
	"route_140": {
		"default": Vector2(76, 290),
		"spawns": {"west": Vector2(76, 290), "east": Vector2(884, 290)},
		"objective": "沿 140 · 赤烬驿道前进",
		"exits": [
			{"rect": Rect2(0.0, 252.0, 42.0, 88.0), "target": "res://scenes/maps/white_deer_town_overworld.tscn", "spawn": "route_140", "prompt": "前往白鹿镇"},
			{"rect": Rect2(918.0, 252.0, 42.0, 88.0), "target": RED_ASH_COAST, "spawn": "west", "prompt": "前往赤烬海岸"},
		],
	},
}
# 白鹿镇与各关卡之间的道路出口需要按交互键确认，不再踩圈自动切图。
const CONFIRM_EXIT_MAPS := ["route_120", "route_130", "route_140"]

@export var map_id := ""
var _exit_prompt_active := false


func on_scene_ready() -> void:
	show_map_title(str(MAP_TITLES.get(map_id, "")))
	var data: Dictionary = MAP_DATA[map_id]
	var default_spawn: Vector2 = data["default"]
	resolve_spawn(default_spawn, data.get("spawns", {}))
	player.set_spawn_position(default_spawn)
	QuestSystem.state_changed.connect(_refresh_guidance)
	_refresh_guidance()
	if map_id == "sacred_valley" and not Global.sacred_valley_intro_seen and Global.profession.is_empty():
		Global.sacred_valley_intro_seen = true
		hud.call("show_dialog", "旁白", "触摸职业石碑，选择战士、游侠或法师。你可以反复回到石碑重新选择职业。")


func _refresh_guidance() -> void:
	var objective := str(MAP_DATA[map_id]["objective"])
	var tip := "沿道路或出口继续探索"
	if QuestSystem.story_finished():
		objective = QuestSystem.FREE_EXPLORE
		tip = ""
	elif map_id == "sacred_valley":
		if Global.profession.is_empty():
			objective = "触摸职业石碑，选择职业"
		else:
			objective = "从南门返回 101 · 神谕山径"
			tip = "职业石碑可供重新选择职业"
	elif map_id == "route_101":
		objective = "向北前往神谕山谷" if Global.profession.is_empty() else "向南返回灰杉村"
	elif map_id == "route_120" and Global.first_stele_lit:
		objective = "林地誓火已点燃，向北返回白鹿镇"
	elif map_id == "route_130" and Global.second_stele_lit:
		objective = "誓约誓火已点燃，向南返回白鹿镇"
	elif map_id == "route_140" and Global.third_stele_lit:
		objective = "海潮誓火已点燃，向西返回白鹿镇"
	set_objective(objective)
	set_tutorial(tip)


func on_scene_process(_delta: float) -> void:
	var data: Dictionary = MAP_DATA[map_id]
	var require_confirm := map_id in CONFIRM_EXIT_MAPS
	for edge in data["exits"]:
		var zone: Rect2 = edge["rect"]
		if not player_in_zone(zone):
			continue
		if require_confirm:
			var prompt := str(edge.get("prompt", "切换地图"))
			hud.call("show_interaction", "[%s] %s" % [Settings.binding_text("interact"), prompt])
			_exit_prompt_active = true
			if Input.is_action_just_pressed("interact"):
				hud.call("clear_interaction")
				_exit_prompt_active = false
				travel_to(str(edge["target"]), str(edge["spawn"]))
			return
		travel_to(str(edge["target"]), str(edge["spawn"]))
		return
	if _exit_prompt_active:
		hud.call("clear_interaction")
		_exit_prompt_active = false


func on_after_revive() -> void:
	var data: Dictionary = MAP_DATA[map_id]
	player.global_position = data["default"]
