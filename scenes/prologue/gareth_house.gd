extends "res://scenes/prologue/prologue_scene_base.gd"

const VILLAGE_SCENE := "res://scenes/prologue/grayfir_village.tscn"

var door_position := Vector2(330, 318)
# 与场景里 gate_closed 门贴图（48x24，缩放 1.7）的实际显示范围一致。
const DOOR_ZONE := Rect2(289.2, 297.6, 81.6, 40.8)
var gareth_position := Vector2(238, 155)
var dialog_context := ""


func on_scene_ready() -> void:
	show_map_title("加雷斯的屋子")
	resolve_spawn(door_position + Vector2(0, -42))
	player.set_spawn_position(door_position + Vector2(0, -42))
	hud.dialog_finished.connect(_on_dialog_finished)
	refresh_objective()


func refresh_objective() -> void:
	if Global.gareth_talked:
		set_objective("前往中央广场选择职业")
		set_tutorial("离开屋子，沿村庄道路前往中央广场")
	else:
		set_objective("与加雷斯爵士交谈")
		set_tutorial("[%s] 与加雷斯交谈" % Settings.binding_text("interact"))


func on_scene_process(_delta: float) -> void:
	var near_gareth: bool = player.global_position.distance_to(gareth_position) <= 38.0
	var near_door: bool = player_in_zone(DOOR_ZONE, PLAYER_BODY_RADIUS)
	if near_gareth:
		hud.call("show_interaction", "[%s] 与加雷斯交谈" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			_talk_to_gareth()
	elif near_door:
		hud.call("show_interaction", "[%s] 离开屋子" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			travel_to(VILLAGE_SCENE, "gareth_house")
	else:
		hud.call("clear_interaction")


func _talk_to_gareth() -> void:
	dialog_context = "intro"
	Global.gareth_talked = true
	hud.call(
		"show_dialog",
		"加雷斯爵士",
		"丰收祭开始了。先去中央广场触摸职业石碑，确定你今后的战斗方式。完成训练后，铁匠奥托会为你准备好补给。"
	)
	refresh_objective()
	SaveGame.save_game("加雷斯的屋子")


func _on_dialog_finished() -> void:
	if dialog_context == "intro":
		dialog_context = ""
		refresh_objective()


func on_after_revive() -> void:
	player.global_position = door_position + Vector2(0, -42)
