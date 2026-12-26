extends "res://scenes/prologue/prologue_scene_base.gd"

const VILLAGE_SCENE := "res://scenes/prologue/grayfir_village.tscn"

var door_position := Vector2(300, 330)
# 与场景里 gate_closed 门贴图（48x24，缩放 1.6）的实际显示范围一致。
const DOOR_ZONE := Rect2(261.6, 310.8, 76.8, 38.4)
var training_center := Vector2(300, 205)
var stone_positions := {
	"warrior": Vector2(185, 125),
	"ranger": Vector2(300, 153),
	"mage": Vector2(415, 125),
}
var attack_hits := 0


func on_scene_ready() -> void:
	show_map_title("中央广场")
	resolve_spawn(door_position + Vector2(0, -38))
	player.set_spawn_position(training_center)
	hud.profession_selected.connect(_on_profession_selected)
	player.training_action.connect(_on_training_action)
	refresh_objective()


func refresh_objective() -> void:
	if Global.profession.is_empty():
		set_objective("在中央广场选择职业")
		set_tutorial("[%s] 触摸职业石碑" % Settings.binding_text("interact"))
	elif not Global.tutorial_attack_done:
		set_objective("攻击训练木桩（%d/2）" % mini(attack_hits, 2))
		set_tutorial("[%s] 攻击训练木桩" % Settings.binding_text("action"))
	else:
		set_objective("前往铁匠铺领取药水")
		set_tutorial("离开广场，前往村庄东侧的铁匠铺")


func on_scene_process(_delta: float) -> void:
	var nearest_stone := ""
	var nearest_distance := INF
	for profession_id in stone_positions:
		var distance: float = player.global_position.distance_to(stone_positions[profession_id])
		if distance <= 40.0 and distance < nearest_distance:
			nearest_distance = distance
			nearest_stone = profession_id
	if not nearest_stone.is_empty():
		hud.call("show_interaction", "[%s] 触摸%s石碑" % [
			Settings.binding_text("interact"),
			_profession_label(nearest_stone),
		])
		if Input.is_action_just_pressed("interact"):
			if not Global.gareth_talked:
				hud.call("show_notice", "先前往加雷斯的屋子了解情况")
			else:
				hud.call("open_profession_select", nearest_stone, not Global.profession.is_empty())
	elif player_in_zone(DOOR_ZONE, PLAYER_BODY_RADIUS):
		hud.call("show_interaction", "[%s] 返回灰杉村" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			travel_to(VILLAGE_SCENE, "plaza")
	else:
		hud.call("clear_interaction")


func _on_profession_selected(profession_id: String) -> void:
	var previous := str(player.get("profession"))
	var was_initial := previous.is_empty()
	if not previous.is_empty() and previous != profession_id:
		Global.profession_reselects += 1
	player.call("setup_profession", profession_id)
	Global.profession = profession_id
	var weapon_item := str(player.call("get_profession_weapon_item"))
	if int(Global.inventory.get(weapon_item, 0)) <= 0:
		Global.add_item(weapon_item, 1)
	if Global.hotbar[0].is_empty() or Global.hotbar[0] in ["warrior_weapon", "ranger_weapon", "mage_weapon"]:
		Global.move_item_to_hotbar(0, {"kind": "inventory_item", "item_id": weapon_item})
	player.set_spawn_position(training_center)
	SaveGame.save_game("灰杉村中央广场")
	refresh_objective()
	if hud != null:
		var profession_name := _profession_label(profession_id)
		var text := QuestSystem.profession_intro_text(profession_id) if was_initial else "你重新选择了%s之路。\n职业被动已自动生效；主动技能可在技能界面查看和配置。" % profession_name
		hud.call("show_dialog", "%s职业石碑" % profession_name, text)


func _on_training_action(action_name: String) -> void:
	if player.global_position.distance_to(training_center) > 85.0:
		return
	match action_name:
		"attack":
			if not Global.tutorial_attack_done:
				attack_hits += 1
				if attack_hits >= 2:
					Global.tutorial_attack_done = true
		"weapon_skill":
			if Global.tutorial_attack_done:
				Global.tutorial_weapon_skill_done = true
	refresh_objective()


func _profession_label(profession_id: String) -> String:
	return {"warrior": "战士", "ranger": "游侠", "mage": "法师"}.get(profession_id, "")


func on_after_revive() -> void:
	player.global_position = training_center

