extends "res://scenes/prologue/prologue_scene_base.gd"

const VILLAGE_SCENE := "res://scenes/prologue/grayfir_village.tscn"

var door_position := Vector2(330, 318)


func on_scene_ready() -> void:
	resolve_spawn(door_position + Vector2(0, -42))
	player.set_spawn_position(door_position + Vector2(0, -42))
	set_objective("离开住宅，前往加雷斯的屋子")
	set_tutorial("[%s] 靠近门并离开住宅" % Settings.binding_text("interact"))


func on_scene_process(_delta: float) -> void:
	if player.global_position.distance_to(door_position) <= 34.0:
		hud.call("show_interaction", "[%s] 离开住宅" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			travel_to(VILLAGE_SCENE, "player_house")
	else:
		hud.call("clear_interaction")


func on_after_revive() -> void:
	player.global_position = door_position + Vector2(0, -42)

