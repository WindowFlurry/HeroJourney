extends "res://scenes/prologue/prologue_scene_base.gd"

const VILLAGE_SCENE := "res://scenes/prologue/grayfir_village.tscn"

var door_position := Vector2(425, 318)
# 与场景里 gate_closed 门贴图（48x24，缩放 1.7）的实际显示范围一致。
const DOOR_ZONE := Rect2(384.2, 297.6, 81.6, 40.8)
var chest_position := Vector2(295, 206)
var smith_position := Vector2(180, 150)


func on_scene_ready() -> void:
	show_map_title("铁匠铺")
	resolve_spawn(door_position + Vector2(0, -42))
	player.set_spawn_position(door_position + Vector2(0, -42))
	refresh_objective()


func refresh_objective() -> void:
	if Global.prologue_chest_opened and Global.tutorial_attack_done and Global.tutorial_weapon_skill_done:
		set_objective("前往东门")
		set_tutorial("补给已经领取，离开铁匠铺前往东门")
	elif Global.prologue_chest_opened:
		set_objective("返回中央广场完成训练")
		set_tutorial("尚未完成普通攻击训练")
	elif not Global.profession.is_empty() and Global.tutorial_weapon_skill_done:
		set_objective("打开补给宝箱")
		set_tutorial("[%s] 打开补给宝箱" % Settings.binding_text("interact"))
	else:
		set_objective("完成中央广场训练")
		set_tutorial("先返回广场选择职业并完成训练")


func on_scene_process(_delta: float) -> void:
	var near_chest: bool = player.global_position.distance_to(chest_position) <= 38.0
	var near_door: bool = player_in_zone(DOOR_ZONE, PLAYER_BODY_RADIUS)
	if near_chest and not Global.prologue_chest_opened:
		hud.call("show_interaction", "[%s] 打开补给宝箱" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			_open_chest()
	elif near_door:
		hud.call("show_interaction", "[%s] 返回灰杉村" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			travel_to(VILLAGE_SCENE, "blacksmith")
	else:
		hud.call("clear_interaction")


func _open_chest() -> void:
	if Global.profession.is_empty() or not Global.tutorial_weapon_skill_done:
		hud.call("show_notice", "先在中央广场完成职业选择与训练")
		return
	Global.prologue_chest_opened = true
	Global.add_item("potion", 2)
	Global.add_item("mana_potion", 2)
	Global.ensure_hotbar_defaults()
	player.set_spawn_position(door_position + Vector2(0, -42))
	hud.call("show_notice", "获得血药 ×2、法力药水 ×2", 3.0)
	SaveGame.save_game("灰杉村铁匠铺")
	refresh_objective()


func on_after_revive() -> void:
	player.global_position = door_position + Vector2(0, -42)

