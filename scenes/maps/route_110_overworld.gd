extends "res://scenes/prologue/prologue_scene_base.gd"

const GRAYFIR := "res://scenes/maps/grayfir_village_overworld.tscn"
const WHITE_DEER := "res://scenes/maps/white_deer_town_overworld.tscn"
const DEFAULT_SPAWN := Vector2(76, 300)
# 路面色带 y≈274..331；东口与 white_deer_gate 门洞 x≈873..930 对齐。
const WEST_EXIT_ZONE := Rect2(0.0, 274.0, 25.0, 57.0)
const EAST_EXIT_ZONE := Rect2(873.0, 274.0, 57.0, 57.0)


func on_scene_ready() -> void:
	show_map_title("110 · 灰鹿古道")
	resolve_spawn(DEFAULT_SPAWN, {
		"grayfir": Vector2(76, 300),
		"white_deer": Vector2(840, 300),
	})
	player.set_spawn_position(DEFAULT_SPAWN)
	set_objective("沿 110 灰鹿古道前往白鹿镇")
	set_tutorial("道路向西返回灰杉村，向东前往白鹿镇")


func on_scene_process(_delta: float) -> void:
	if player_in_zone(WEST_EXIT_ZONE):
		travel_to(GRAYFIR, "route_west")
	elif player_in_zone(EAST_EXIT_ZONE):
		travel_to(WHITE_DEER, "route_110")


func on_after_revive() -> void:
	player.global_position = DEFAULT_SPAWN

