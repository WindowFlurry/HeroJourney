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
		set_tutorial("尚未完成攻击与职业技能训练")
	elif not Global.profession.is_empty() and Global.tutorial_weapon_skill_done:
		set_objective("打开补给宝箱")
		set_tutorial("[%s] 打开补给宝箱 · [%s] 配置技能" % [
			Settings.binding_text("interact"),
			Settings.binding_text("character_menu"),
		])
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
	elif near_chest:
		hud.call("show_interaction", "[%s] 休整 · 补满药水" % Settings.binding_text("interact"))
		if Input.is_action_just_pressed("interact"):
			_restock()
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
	var weapon_item := str(player.call("get_profession_weapon_item"))
	if int(Global.inventory.get(weapon_item, 0)) <= 0:
		Global.add_item(weapon_item, 1)
	if int(Global.inventory.get("recruit_armor", 0)) <= 0 and str(Global.equipment["chest"].get("id", "")).is_empty():
		Global.add_item("recruit_armor", 1)
		Global.move_item_to_equipment("chest", {"kind": "inventory_item", "item_id": "recruit_armor"})
	Global.add_item("potion", 2)
	Global.add_item("mana_potion", 2)
	if int(Global.inventory.get("silver_oath_sigil", 0)) <= 0:
		Global.add_item("silver_oath_sigil", 1)
	Global.ensure_hotbar_defaults()
	player.call("equip_base_armor")
	player.set_spawn_position(door_position + Vector2(0, -42))
	hud.call("show_notice", "获得生命药水、法力药水与补给", 3.0)
	SaveGame.save_game("灰杉村铁匠铺")
	refresh_objective()


func _restock() -> void:
	var added := Global.restock_consumables()
	if int(added.get("potion", 0)) + int(added.get("mana_potion", 0)) > 0:
		hud.call("show_notice", "休整完毕：生命药水 ×%d、法力药水 ×%d" % [
			Global.owned_item_count("potion"),
			Global.owned_item_count("mana_potion"),
		], 2.2)
		Sfx.play("heal")
		SaveGame.save_game("灰杉村铁匠铺")
	else:
		hud.call("show_notice", "药水已满", 1.6)


func on_after_revive() -> void:
	player.global_position = door_position + Vector2(0, -42)

