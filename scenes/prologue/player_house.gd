extends "res://scenes/prologue/prologue_scene_base.gd"

const VILLAGE_SCENE := "res://scenes/prologue/grayfir_village.tscn"

var door_position := Vector2(330, 318)
# 与场景里 gate_closed 门贴图（48x24，缩放 1.7）的实际显示范围一致。
const DOOR_ZONE := Rect2(289.2, 297.6, 81.6, 40.8)


func on_scene_ready() -> void:
	show_map_title("玩家住宅")
	resolve_spawn(door_position + Vector2(0, -42))
	player.set_spawn_position(door_position + Vector2(0, -42))
	set_objective("离开住宅，前往加雷斯的屋子")
	set_tutorial("[%s] 靠近门并离开住宅" % Settings.binding_text("interact"))


func on_scene_process(_delta: float) -> void:
	if player_in_zone(DOOR_ZONE, PLAYER_BODY_RADIUS):
		hud.call("show_interaction", "[%s] 离开住宅" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			travel_to(VILLAGE_SCENE, "player_house")
	else:
		hud.call("clear_interaction")


func on_after_revive() -> void:
	player.global_position = door_position + Vector2(0, -42)

