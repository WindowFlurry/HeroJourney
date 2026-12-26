extends "res://scenes/prologue/prologue_scene_base.gd"

const GRAYFIR := "res://scenes/maps/grayfir_village_overworld.tscn"
const WHITE_DEER := "res://scenes/maps/white_deer_town_overworld.tscn"
const DEFAULT_SPAWN := Vector2(76, 300)
# 路面色带 y≈268..338；东口覆盖 white_deer_gate 门楼附近 x850..930。
# 右墙左移后玩家贴墙停在 x≈924，仍在东口感应区内可看到返回提示。
# 到达点 (76,300)/(840,300) 保持在感应区外。
const WEST_EXIT_ZONE := Rect2(0.0, 266.0, 42.0, 72.0)
const EAST_EXIT_ZONE := Rect2(850.0, 252.0, 80.0, 88.0)

var _exit_prompt_active := false


func on_scene_ready() -> void:
	show_map_title("110 · 灰鹿古道")
	resolve_spawn(DEFAULT_SPAWN, {
		"grayfir": Vector2(76, 300),
		"white_deer": Vector2(840, 300),
	})
	player.set_spawn_position(DEFAULT_SPAWN)
	set_objective(QuestSystem.FREE_EXPLORE if QuestSystem.story_finished() else "沿 110 · 灰鹿古道前往白鹿镇")
	set_tutorial("道路向西返回灰杉村，向东前往白鹿镇")


func on_scene_process(_delta: float) -> void:
	var prompt := ""
	var target_scene := ""
	var target_spawn := ""
	if player_in_zone(WEST_EXIT_ZONE):
		prompt = "前往灰杉村"
		target_scene = GRAYFIR
		target_spawn = "route_west"
	elif player_in_zone(EAST_EXIT_ZONE):
		prompt = "前往白鹿镇"
		target_scene = WHITE_DEER
		target_spawn = "route_110"
	if prompt.is_empty():
		if _exit_prompt_active:
			hud.call("clear_interaction")
			_exit_prompt_active = false
		return
	hud.call("show_interaction", "[%s] %s" % [Settings.binding_text("interact"), prompt])
	_exit_prompt_active = true
	if Input.is_action_just_pressed("interact"):
		hud.call("clear_interaction")
		_exit_prompt_active = false
		travel_to(target_scene, target_spawn)


func on_after_revive() -> void:
	player.global_position = DEFAULT_SPAWN

