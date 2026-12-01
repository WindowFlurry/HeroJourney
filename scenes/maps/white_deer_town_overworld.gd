extends "res://scenes/prologue/prologue_scene_base.gd"

const ROUTE_110 := "res://scenes/maps/route_110_overworld.tscn"
const ROUTE_120 := "res://scenes/maps/route_120_overworld.tscn"
const ROUTE_130 := "res://scenes/maps/route_130_overworld.tscn"
const ROUTE_140 := "res://scenes/maps/route_140_overworld.tscn"
const DEFAULT_SPAWN := Vector2(86, 300)


func on_scene_ready() -> void:
	QuestSystem.notify_area_entered("white_deer_town")
	Global.prologue_completed = true
	QuestSystem.sync_from_flags()
	resolve_spawn(DEFAULT_SPAWN, {
		"route_110": Vector2(86, 300),
		"route_120": Vector2(470, 76),
		"route_130": Vector2(884, 300),
		"route_140": Vector2(470, 500),
	})
	player.set_spawn_position(DEFAULT_SPAWN)
	set_objective("前往冒险者公会，与米拉交谈")
	set_tutorial("白鹿镇是白鹿地区的冒险者枢纽，公会位于镇中")
	hud.call("show_banner", "白鹿镇", "序章 · 灰杉村的黎明 已完成", 3.0)
	SaveGame.save_game("白鹿镇")


func on_scene_process(_delta: float) -> void:
	if player.global_position.x <= 22.0:
		travel_to(ROUTE_110, "white_deer")
	elif player.global_position.y <= 30.0:
		travel_to(ROUTE_120, "south")
	elif player.global_position.x >= 936.0:
		travel_to(ROUTE_130, "west")
	elif player.global_position.y >= 510.0:
		travel_to(ROUTE_140, "north")


func on_after_revive() -> void:
	player.global_position = DEFAULT_SPAWN

