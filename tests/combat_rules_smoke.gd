extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const BRIDGE_SCENE: PackedScene = preload("res://scenes/level/bridge.tscn")
const BOSS_SCENE: PackedScene = preload("res://scenes/boss/birch_mage.tscn")

var failures: Array[String] = []
var player


func _ready() -> void:
	Global.reset_state()
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame

	_test_scaled_profession_stats()
	_test_normal_attack_mana_cost()
	_test_armor_absorbs_until_depleted()
	await _test_boss_unlocked_without_amulet()

	if failures.is_empty():
		print("COMBAT_RULES_SMOKE_OK")
	else:
		for failure in failures:
			push_error("COMBAT_RULES_SMOKE_FAIL: " + failure)
		print("COMBAT_RULES_SMOKE_FAILED count=%d" % failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)


func _test_scaled_profession_stats() -> void:
	var expected := {
		"warrior": {"hp": 12, "armor": 6.0},
		"ranger": {"hp": 9, "armor": 4.0},
		"mage": {"hp": 8, "armor": 2.0},
	}
	for profession in expected:
		Global.reset_state()
		Global.set_profession(profession, true)
		player.call("setup_profession", profession)
		var runtime = player.get_node("SkillRuntime")
		_check(int(player.get("max_health")) == int(expected[profession]["hp"]), "%s health is one tenth floored" % profession)
		_check(is_equal_approx(float(runtime.get("base_armor_max")), float(expected[profession]["armor"])), "%s armor is one tenth floored" % profession)


func _test_normal_attack_mana_cost() -> void:
	for profession in ["ranger", "mage"]:
		Global.reset_state()
		Global.set_profession(profession, true)
		player.call("setup_profession", profession)
		var runtime = player.get_node("SkillRuntime")
		runtime.set("mana", 10.0)
		player.set("attack_cooldown", 0.0)
		player.call("_attack_as_profession")
		_check(is_equal_approx(float(runtime.get("mana")), 9.0), "%s normal attack spends one mana" % profession)
		runtime.set("mana", 0.5)
		player.set("attack_cooldown", 0.0)
		player.call("_attack_as_profession")
		_check(is_equal_approx(float(runtime.get("mana")), 0.5), "%s cannot attack without one mana" % profession)

	Global.reset_state()
	Global.set_profession("warrior", true)
	player.call("setup_profession", "warrior")
	var runtime = player.get_node("SkillRuntime")
	runtime.set("mana", 10.0)
	player.set("attack_cooldown", 0.0)
	player.call("_attack_as_profession")
	_check(is_equal_approx(float(runtime.get("mana")), 10.0), "warrior normal attack spends no mana")


func _test_armor_absorbs_until_depleted() -> void:
	Global.reset_state()
	Global.set_profession("warrior", true)
	player.call("setup_profession", "warrior")
	player.set("health", int(player.get("max_health")))
	player.set("invulnerable_timer", 0.0)
	player.set("dash_timer", 0.0)
	var runtime = player.get_node("SkillRuntime")
	var armor_before := float(runtime.get("base_armor"))
	player.call("take_damage", 3)
	_check(int(player.get("health")) == int(player.get("max_health")), "health stays full while armor absorbs the hit")
	_check(float(runtime.get("base_armor")) < armor_before, "armor decreases when absorbing damage")
	player.set("invulnerable_timer", 0.0)
	var health_before := int(player.get("health"))
	player.call("take_damage", 30)
	_check(float(runtime.call("get_total_armor")) <= 0.01, "armor is depleted before health damage")
	_check(int(player.get("health")) < health_before, "health drops only after armor is depleted")


func _test_boss_unlocked_without_amulet() -> void:
	Global.reset_state()
	Global.bridge_repaired = true
	Global.bridge_repair_stage = 3
	Global.boss_defeated = false
	player.set("dead", false)
	player.set("health", int(player.get("max_health")))
	_check(not Global.ITEM_NAMES.has("mask") and not Global.inventory.has("mask"), "ash amulet item is removed")
	var bridge := BRIDGE_SCENE.instantiate()
	add_child(bridge)
	await get_tree().process_frame
	var fog_blocker := bridge.get_node("FogBlocker/CollisionShape2D") as CollisionShape2D
	_check(fog_blocker != null and fog_blocker.disabled, "repaired bridge opens boss barrier without amulet")
	var boss := BOSS_SCENE.instantiate()
	add_child(boss)
	await get_tree().create_timer(0.55).timeout
	_check(bool(boss.get("revealed")), "birch boss reveals without amulet after bridge repair")
	boss.queue_free()
	bridge.queue_free()
	await get_tree().process_frame


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
