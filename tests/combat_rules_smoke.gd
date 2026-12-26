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
	_test_no_mana_regeneration()
	_test_bow_gale_mana_refund()
	_test_armor_regen_rules()
	_test_armor_absorbs_until_depleted()
	_test_mana_persists_between_maps()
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
		"warrior": {"hp": 12, "mana": 60.0, "armor": 6.0},
		"ranger": {"hp": 9, "mana": 90.0, "armor": 4.0},
		"mage": {"hp": 8, "mana": 130.0, "armor": 2.0},
	}
	for profession in expected:
		Global.reset_state()
		Global.set_profession(profession, true)
		player.call("setup_profession", profession)
		var runtime = player.get_node("SkillRuntime")
		_check(int(player.get("max_health")) == int(expected[profession]["hp"]), "%s has its scaled profession health" % profession)
		_check(is_equal_approx(float(runtime.get("max_mana")), float(expected[profession]["mana"])), "%s has its profession mana" % profession)
		_check(is_equal_approx(float(runtime.get("base_armor_max")), float(expected[profession]["armor"])), "%s has its scaled profession armor" % profession)
		_check(is_equal_approx(float(runtime.get("armor_regen_rate")), 1.0), "%s armor regenerates one point per second" % profession)
		_check(is_equal_approx(float(runtime.get("armor_regen_delay")), 5.0), "%s armor regen delay is five seconds" % profession)
	Global.reset_state()
	player.call("apply_save_data", {
		"max_health": 3,
		"health": 3,
		"mana": 50.0,
		"profession": "ranger",
		"base_armor_equipped": false,
	})
	var legacy_runtime = player.get_node("SkillRuntime")
	_check(int(player.get("max_health")) == 9 and int(player.get("health")) == 9, "legacy flattened profession save restores ranger health")
	_check(is_equal_approx(float(legacy_runtime.get("max_mana")), 90.0), "legacy profession save restores ranger mana")
	_check(is_equal_approx(float(legacy_runtime.get("base_armor_max")), 4.0), "legacy profession save restores ranger armor")


func _test_normal_attack_mana_cost() -> void:
	Global.reset_state()
	Global.set_profession("ranger", true)
	player.call("setup_profession", "ranger")
	var ranger_runtime = player.get_node("SkillRuntime")
	ranger_runtime.set("mana", 10.0)
	player.set("attack_cooldown", 0.0)
	player.call("_attack_as_profession")
	_check(is_equal_approx(float(ranger_runtime.get("mana")), 10.0), "ranger normal attack spends no mana")
	ranger_runtime.set("mana", 0.0)
	ranger_runtime.set("armor_regen_wait", 0.0)
	player.set("attack_cooldown", 0.0)
	player.call("_attack_as_profession")
	_check(is_equal_approx(float(ranger_runtime.get("mana")), 0.0), "ranger can attack with zero mana")
	_check(is_equal_approx(float(ranger_runtime.get("armor_regen_wait")), 5.0), "zero-mana ranger attack still fires")

	Global.reset_state()
	Global.set_profession("mage", true)
	player.call("setup_profession", "mage")
	var mage_runtime = player.get_node("SkillRuntime")
	mage_runtime.set("mana", 10.0)
	player.set("attack_cooldown", 0.0)
	player.call("_attack_as_profession")
	_check(is_equal_approx(float(mage_runtime.get("mana")), 9.0), "mage normal attack spends one mana")
	mage_runtime.set("mana", 0.5)
	player.set("attack_cooldown", 0.0)
	player.call("_attack_as_profession")
	_check(is_equal_approx(float(mage_runtime.get("mana")), 0.5), "mage cannot attack without one mana")

	Global.reset_state()
	Global.set_profession("warrior", true)
	player.call("setup_profession", "warrior")
	var runtime = player.get_node("SkillRuntime")
	runtime.set("mana", 10.0)
	player.set("attack_cooldown", 0.0)
	player.call("_attack_as_profession")
	_check(is_equal_approx(float(runtime.get("mana")), 10.0), "warrior normal attack spends no mana")


func _test_no_mana_regeneration() -> void:
	for profession in ["warrior", "ranger", "mage"]:
		Global.reset_state()
		Global.set_profession(profession, true)
		player.call("setup_profession", profession)
		player.set("dead", false)
		var runtime = player.get_node("SkillRuntime")
		runtime.set("mana", 12.0)
		runtime.call("_tick_vitals", 10.0)
		_check(is_equal_approx(float(runtime.get("mana")), 12.0), "%s does not regenerate mana automatically" % profession)

	Global.reset_state()
	Global.set_profession("mage", true)
	player.call("setup_profession", "mage")
	Global.learn_skill("mage_frost_nova", true)
	Global.set_skill_slot("mage", 1, "mage_frost_nova")
	var runtime = player.get_node("SkillRuntime")
	runtime.call("refresh_loadout")
	runtime.set("resource_value", 100.0)
	runtime.set("resource_surge_time", 0.0)
	runtime.set("mana", 20.0)
	_check(int(runtime.call("_effective_mana_cost", 20)) == 16, "full arcane reduces skill mana cost by 20 percent")
	runtime.call("_tick_vitals", 10.0)
	_check(is_equal_approx(float(runtime.get("mana")), 20.0), "arcane does not regenerate mana")
	runtime.call("_tick_passives", 0.016)
	_check(float(runtime.get("resource_surge_time")) > 0.0, "full arcane starts surge")
	_check(int(runtime.call("_effective_mana_cost", 20)) == 13, "arcane surge reduces skill mana cost by 35 percent")
	runtime.call("_tick_vitals", 10.0)
	_check(is_equal_approx(float(runtime.get("mana")), 20.0), "arcane surge does not regenerate mana")

	runtime.set("resource_surge_time", 0.0)
	runtime.set("resource_value", 100.0)
	runtime.set("mana", 100.0)
	player.set("dead", false)
	player.set("input_locked", false)
	player.set("sailing_mode", false)
	runtime.get("cooldowns")[1] = 0.0
	var cast_ok := bool(runtime.call("cast_slot", 1))
	_check(cast_ok and is_equal_approx(float(runtime.get("mana")), 84.0), "skill cast uses arcane-discounted mana cost")


func _test_bow_gale_mana_refund() -> void:
	Global.reset_state()
	Global.set_profession("ranger", true)
	player.call("setup_profession", "ranger")
	player.set("dead", false)
	var runtime = player.get_node("SkillRuntime")
	var target := Node2D.new()
	add_child(target)
	runtime.set("mana", 20.0)
	runtime.call("on_projectile_hit", "weapon_bow_gale", target, 5)
	_check(is_equal_approx(float(runtime.get("mana")), 25.0), "bow gale hit restores five mana")
	runtime.set("mana", 20.0)
	runtime.call("on_projectile_wall", "weapon_bow_gale")
	_check(is_equal_approx(float(runtime.get("mana")), 25.0), "bow gale wall hit restores five mana")
	target.queue_free()


func _test_armor_regen_rules() -> void:
	for profession in ["warrior", "ranger", "mage"]:
		Global.reset_state()
		Global.set_profession(profession, true)
		player.call("setup_profession", profession)
		player.set("dead", false)
		var runtime = player.get_node("SkillRuntime")
		var max_armor := 4.0
		runtime.set("base_armor_max", max_armor)
		runtime.set("base_armor", 1.0)
		runtime.set("base_armor", max_armor - 3.0)
		runtime.set("armor_regen_wait", 5.0)
		runtime.set("_armor_regen_progress", 0.0)
		runtime.call("_tick_vitals", 4.9)
		_check(is_equal_approx(float(runtime.get("base_armor")), max_armor - 3.0), "%s armor waits five seconds after combat" % profession)
		runtime.call("_tick_vitals", 0.1)
		_check(is_equal_approx(float(runtime.get("base_armor")), max_armor - 3.0), "%s armor regen has no partial point at five seconds" % profession)
		runtime.call("_tick_vitals", 0.9)
		_check(is_equal_approx(float(runtime.get("base_armor")), max_armor - 3.0), "%s armor needs one full second per point" % profession)
		runtime.call("_tick_vitals", 0.1)
		_check(is_equal_approx(float(runtime.get("base_armor")), max_armor - 2.0), "%s armor regenerates one point per second" % profession)
		runtime.call("_tick_vitals", 1.0)
		_check(is_equal_approx(float(runtime.get("base_armor")), max_armor - 1.0), "%s armor continues regenerating one point per second" % profession)

		runtime.set("base_armor", max_armor - 2.0)
		runtime.set("armor_regen_wait", 0.0)
		runtime.set("_armor_regen_progress", 0.5)
		runtime.set("mana", runtime.get("max_mana"))
		player.set("attack_cooldown", 0.0)
		player.call("_attack_as_profession")
		_check(is_equal_approx(float(runtime.get("armor_regen_wait")), 5.0), "%s attack resets armor regen delay" % profession)
		_check(is_equal_approx(float(runtime.get("_armor_regen_progress")), 0.0), "%s attack clears armor regen progress" % profession)

		runtime.set("base_armor", max_armor)
		runtime.set("armor_regen_wait", 0.0)
		runtime.set("_armor_regen_progress", 0.5)
		player.set("invulnerable_timer", 0.0)
		player.set("dash_timer", 0.0)
		player.call("take_damage", 1)
		_check(is_equal_approx(float(runtime.get("armor_regen_wait")), 5.0), "%s incoming hit resets armor regen delay" % profession)
		_check(is_equal_approx(float(runtime.get("_armor_regen_progress")), 0.0), "%s incoming hit clears armor regen progress" % profession)


func _test_armor_absorbs_until_depleted() -> void:
	Global.reset_state()
	Global.set_profession("warrior", true)
	player.call("setup_profession", "warrior")
	player.set("health", int(player.get("max_health")))
	player.set("invulnerable_timer", 0.0)
	player.set("dash_timer", 0.0)
	var runtime = player.get_node("SkillRuntime")
	var armor_before := float(runtime.get("base_armor"))
	player.call("take_damage", 1)
	_check(int(player.get("health")) == int(player.get("max_health")), "health stays full while armor absorbs the hit")
	_check(float(runtime.get("base_armor")) < armor_before, "armor decreases when absorbing damage")
	player.set("invulnerable_timer", 0.0)
	var health_before := int(player.get("health"))
	player.call("take_damage", 30)
	_check(float(runtime.call("get_total_armor")) <= 0.01, "armor is depleted before health damage")
	_check(int(player.get("health")) < health_before, "health drops only after armor is depleted")


func _test_mana_persists_between_maps() -> void:
	Global.reset_state()
	Global.set_profession("mage", true)
	player.call("setup_profession", "mage")
	var runtime = player.get_node("SkillRuntime")
	runtime.set("mana", 37.0)
	var payload: Dictionary = player.call("get_save_data")
	_check(is_equal_approx(float(payload.get("mana", -1.0)), 37.0), "player data stores current mana")
	SaveGame.pending_player_data = payload
	var next_player = PLAYER_SCENE.instantiate()
	add_child(next_player)
	var next_runtime = next_player.get_node("SkillRuntime")
	_check(is_equal_approx(float(next_runtime.get("mana")), 37.0), "scene transition restores current mana")
	SaveGame.pending_player_data = {}
	next_player.free()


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
