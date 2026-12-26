extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy/enemy.tscn")
const CAMPFIRE_SCENE: PackedScene = preload("res://scenes/level/craft_campfire.tscn")
const ENEMY_DROPS_SCRIPT: Script = preload("res://scenes/level/enemy_drops.gd")
const MANA_ORB_TEX: Texture2D = preload("res://graphics/items/mana_orb.png")
const HEALTH_ORB_TEX: Texture2D = preload("res://graphics/items/health_orb.png")

var failures: Array[String] = []
var player


class HintHud extends Node:
	var hint_text := ""
	var notice_text := ""

	func show_hint(text: String) -> void:
		hint_text = text

	func hide_hint() -> void:
		hint_text = ""

	func show_notice(text: String, _duration: float = 2.4) -> void:
		notice_text = text


class OrbIntroHud extends Node:
	var dialog_text := ""

	func show_dialog(_speaker: String, text: String) -> void:
		dialog_text = text


func _ready() -> void:
	Global.reset_state()
	Global.set_profession("warrior", true)
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame
	player.call("setup_profession", "warrior")
	player.set("health", int(player.get("max_health")))
	var runtime = player.get_node("SkillRuntime")
	runtime.set_process(false)
	_check(MANA_ORB_TEX.get_width() == 5 and MANA_ORB_TEX.get_height() == 5, "mana orb texture is 5x5 pixels")
	_check(HEALTH_ORB_TEX.get_width() == 5 and HEALTH_ORB_TEX.get_height() == 5, "health orb texture is 5x5 pixels")

	await _test_normal_enemy_drops()
	await _test_enemy_drops_probability()
	await _test_elite_enemy_drops_both()
	await _test_campfire_heals_without_restock()

	if failures.is_empty():
		print("DROP_ORB_SMOKE_OK")
	else:
		for failure in failures:
			push_error("DROP_ORB_SMOKE_FAIL: " + failure)
		print("DROP_ORB_SMOKE_FAILED count=%d" % failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)


func _test_normal_enemy_drops() -> void:
	_clear_orbs()
	var intro_hud := OrbIntroHud.new()
	intro_hud.add_to_group("HUD")
	add_child(intro_hud)
	player.set("health", int(player.get("max_health")))
	var runtime = player.get_node("SkillRuntime")
	runtime.set("mana", 0.0)
	var enemy := ENEMY_SCENE.instantiate() as Node2D
	enemy.position = player.position
	enemy.set("enemy_type", 0)
	add_child(enemy)
	enemy.call("_die")
	var orbs := get_tree().get_nodes_in_group("ResourceOrbs")
	_check(orbs.size() >= 1 and orbs.size() <= 2, "normal enemy drops one or two orbs")
	var normal_kinds: Array[String] = []
	for orb in orbs:
		normal_kinds.append(str(orb.get("orb_kind")))
	_check(normal_kinds.has("mana"), "normal enemy always drops a mana orb")
	_check(not normal_kinds.has("potion") and not normal_kinds.has("mana_potion"), "normal enemy never drops potion items")
	_check(int(Global.inventory.get("gland", 0)) == 0 and int(Global.inventory.get("shell", 0)) == 0 and int(Global.inventory.get("slime", 0)) == 0, "normal enemy drops no materials")
	await get_tree().create_timer(0.45).timeout
	_check(get_tree().get_nodes_in_group("ResourceOrbs").is_empty(), "mana orb is absorbed automatically")
	_check(int(round(float(runtime.get("mana")))) == 2, "absorbed mana orb restores two mana")
	_check(int(player.get("health")) == int(player.get("max_health")), "mana orb does not change health")
	_check(Global.orb_intro_seen, "first orb absorption records the tutorial as seen")
	_check(
		intro_hud.dialog_text.contains("生命球") and intro_hud.dialog_text.contains("法力球") and intro_hud.dialog_text.contains("2 点"),
		"first orb absorption introduces both health and mana orbs and their restore amount"
	)
	intro_hud.remove_from_group("HUD")
	intro_hud.queue_free()


func _test_enemy_drops_probability() -> void:
	_check(ENEMY_DROPS_SCRIPT.should_drop_normal_health_orb(0.0), "health orb chance accepts roll zero")
	_check(ENEMY_DROPS_SCRIPT.should_drop_normal_health_orb(0.0999), "health orb chance accepts roll below ten percent")
	_check(not ENEMY_DROPS_SCRIPT.should_drop_normal_health_orb(0.10), "health orb chance rejects roll at ten percent")
	_check(not ENEMY_DROPS_SCRIPT.should_drop_normal_health_orb(-0.1), "health orb chance rejects negative roll")

	_clear_orbs()
	ENEMY_DROPS_SCRIPT.spawn(self, player.position, 0, false, 0.05)
	var lucky := get_tree().get_nodes_in_group("ResourceOrbs")
	var lucky_kinds: Array[String] = []
	for orb in lucky:
		lucky_kinds.append(str(orb.get("orb_kind")))
	_check(lucky.size() == 2 and lucky_kinds.has("mana") and lucky_kinds.has("health"), "normal enemy luck roll drops mana and health orbs")
	_clear_orbs()
	await get_tree().process_frame

	ENEMY_DROPS_SCRIPT.spawn(self, player.position, 0, false, 0.10)
	var plain := get_tree().get_nodes_in_group("ResourceOrbs")
	_check(plain.size() == 1 and str(plain[0].get("orb_kind")) == "mana", "normal enemy miss roll drops mana orb only")
	_check(int(Global.inventory.get("potion", 0)) == 0 and int(Global.inventory.get("mana_potion", 0)) == 0, "enemy drops never add potion items")
	_clear_orbs()
	await get_tree().process_frame


func _test_elite_enemy_drops_both() -> void:
	_clear_orbs()
	player.set("health", 1)
	var runtime = player.get_node("SkillRuntime")
	runtime.set("mana", 0.0)
	var enemy := ENEMY_SCENE.instantiate() as Node2D
	enemy.position = player.position
	enemy.set("enemy_type", 2)
	add_child(enemy)
	enemy.call("_die")
	var orbs := get_tree().get_nodes_in_group("ResourceOrbs")
	_check(orbs.size() == 2, "elite enemy drops two orbs")
	var kinds: Array[String] = []
	for orb in orbs:
		kinds.append(str(orb.get("orb_kind")))
	_check(kinds.has("mana") and kinds.has("health"), "elite enemy drops mana orb and health orb")
	_check(int(Global.inventory.get("gland", 0)) == 0 and int(Global.inventory.get("shell", 0)) == 0 and int(Global.inventory.get("slime", 0)) == 0, "elite enemy drops no materials")
	await get_tree().create_timer(0.45).timeout
	_check(get_tree().get_nodes_in_group("ResourceOrbs").is_empty(), "elite orbs are absorbed automatically")
	_check(int(round(float(runtime.get("mana")))) == 2, "elite mana orb restores two mana")
	_check(int(player.get("health")) == 3, "elite health orb restores two health")


func _test_campfire_heals_without_restock() -> void:
	var hud := HintHud.new()
	hud.add_to_group("HUD")
	add_child(hud)
	var campfire := CAMPFIRE_SCENE.instantiate()
	add_child(campfire)
	await get_tree().process_frame
	player.set("health", 1)
	Global.inventory["potion"] = 3
	Global.inventory["mana_potion"] = 2
	campfire.set("near", true)
	campfire.call("_process", 1.0)
	_check(int(player.get("health")) > 1, "campfire still restores health")
	_check(int(Global.inventory["potion"]) == 3 and int(Global.inventory["mana_potion"]) == 2, "campfire does not restock potions")
	_check(hud.hint_text.is_empty(), "campfire shows no restock prompt")
	_check(hud.notice_text.is_empty(), "campfire shows no restock notice")
	_check(not campfire.has_method("_restock"), "campfire restock method is removed")
	_check(not hud.hint_text.contains("熔炼") and not hud.hint_text.contains("合成"), "campfire prompt no longer mentions crafting")
	_check(not InputMap.has_action("craft"), "crafting input action is removed")
	var has_craft_setting := false
	for entry in Settings.ACTIONS:
		if str(entry.get("action", "")) == "craft":
			has_craft_setting = true
	_check(not has_craft_setting, "crafting input is absent from settings")
	campfire.queue_free()
	hud.queue_free()


func _clear_orbs() -> void:
	for orb in get_tree().get_nodes_in_group("ResourceOrbs"):
		orb.queue_free()


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
