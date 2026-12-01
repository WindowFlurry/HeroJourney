extends "res://scenes/prologue/prologue_scene_base.gd"

const VILLAGE_SCENE := "res://scenes/prologue/grayfir_village.tscn"

var door_position := Vector2(300, 330)
var training_center := Vector2(300, 205)
var stone_positions := {
	"warrior": Vector2(185, 125),
	"ranger": Vector2(300, 153),
	"mage": Vector2(415, 125),
}
var attack_hits := 0


func on_scene_ready() -> void:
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
	elif not Global.tutorial_skill_done:
		set_objective("使用一次职业技能")
		set_tutorial("[%s] 释放职业技能" % Settings.binding_text("dash"))
	elif not Global.tutorial_weapon_skill_done:
		set_objective("使用一次武器特技")
		set_tutorial("[%s] 使用武器特技" % Settings.binding_text("weapon_skill"))
	else:
		set_objective("前往铁匠铺领取补给")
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
			elif not Global.profession.is_empty() and Global.profession_reselects >= 1:
				hud.call("show_notice", "离开广场前只能重新选择一次职业")
			else:
				hud.call("open_profession_select", nearest_stone, not Global.profession.is_empty())
	elif player.global_position.distance_to(door_position) <= 34.0:
		hud.call("show_interaction", "[%s] 返回灰杉村" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			travel_to(VILLAGE_SCENE, "plaza")
	else:
		hud.call("clear_interaction")


func _on_profession_selected(profession_id: String) -> void:
	var previous := str(player.get("profession"))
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


func _on_training_action(action_name: String) -> void:
	if player.global_position.distance_to(training_center) > 85.0:
		return
	match action_name:
		"attack":
			if not Global.tutorial_attack_done:
				attack_hits += 1
				if attack_hits >= 2:
					Global.tutorial_attack_done = true
		"skill":
			if Global.tutorial_attack_done:
				Global.tutorial_skill_done = true
		"weapon_skill":
			if Global.tutorial_skill_done:
				Global.tutorial_weapon_skill_done = true
	refresh_objective()


func _profession_label(profession_id: String) -> String:
	return {"warrior": "战士", "ranger": "游侠", "mage": "法师"}.get(profession_id, "")


func on_after_revive() -> void:
	player.global_position = training_center

