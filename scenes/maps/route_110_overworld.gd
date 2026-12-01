extends "res://scenes/prologue/prologue_scene_base.gd"

const GRAYFIR := "res://scenes/maps/grayfir_village_overworld.tscn"
const WHITE_DEER := "res://scenes/maps/white_deer_town_overworld.tscn"
const DEFAULT_SPAWN := Vector2(76, 300)


func on_scene_ready() -> void:
	resolve_spawn(DEFAULT_SPAWN, {
		"grayfir": Vector2(76, 300),
		"white_deer": Vector2(884, 300),
	})
	player.set_spawn_position(DEFAULT_SPAWN)
	set_objective("沿 110 灰鹿古道前往白鹿镇")
	set_tutorial("道路向西返回灰杉村，向东前往白鹿镇")


func on_scene_process(_delta: float) -> void:
	if player.global_position.x <= 24.0:
		travel_to(GRAYFIR, "route_west")
	elif player.global_position.x >= 936.0:
		travel_to(WHITE_DEER, "route_110")


func on_after_revive() -> void:
	player.global_position = DEFAULT_SPAWN

