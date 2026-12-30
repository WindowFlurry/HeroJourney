extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const STATUS_TARGET_SCRIPT: Script = preload("res://tests/skill_status_target.gd")
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://skill_system_smoke_save_backup.json"

var failures: Array[String] = []
var player
var runtime
var had_save := false


func _ready() -> void:
	_backup_save()
	await get_tree().process_frame
	_check(SkillCatalog.SKILLS.size() == 18, "catalog has 18 skills")
	_check(SkillCatalog.validate_catalog(), "catalog validation passes")
	_check(Global.SKILL_SLOT_COUNT == 3, "skill slots are fixed at three")
	for profession_id in ["warrior", "ranger", "mage"]:
		_check(SkillCatalog.active_skills(profession_id).size() == 4, "%s has 4 active skills" % profession_id)
		_check(SkillCatalog.passive_skills(profession_id).size() == 1, "%s has 1 passive skill" % profession_id)
		_check(not SkillCatalog.resource_passive_for(profession_id).is_empty(), "%s has a profession passive" % profession_id)
		for skill_id in SkillCatalog.active_skills(profession_id):
			_check(int(SkillCatalog.get_skill(skill_id).get("contribution_cost", 0)) > 0, "%s active %s costs contribution" % [profession_id, skill_id])

	player = PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame
	runtime = player.get_node("SkillRuntime")
	for profession_id in ["warrior", "ranger", "mage"]:
		await _check_profession(profession_id)
	await _check_weapon_skills()
	await _check_cheat_skill_grants()
	_check_hud_visibility()
	await _check_armor_and_migration()
	await _check_statuses_and_boss_stability()

	if failures.is_empty():
		print("SKILL_SYSTEM_SMOKE_OK")
	else:
		for failure in failures:
			push_error("SKILL_SYSTEM_SMOKE_FAIL: " + failure)
		print("SKILL_SYSTEM_SMOKE_FAILED count=%d" % failures.size())
	_restore_save()
	get_tree().quit(1 if not failures.is_empty() else 0)


func _backup_save() -> void:
	had_save = FileAccess.file_exists(SAVE_PATH)
	if not had_save:
		return
	var source := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var target := FileAccess.open(SAVE_BACKUP, FileAccess.WRITE)
	if source != null and target != null:
		target.store_buffer(source.get_buffer(source.get_length()))


func _restore_save() -> void:
	if had_save and FileAccess.file_exists(SAVE_BACKUP):
		var source := FileAccess.open(SAVE_BACKUP, FileAccess.READ)
		var target := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if source != null and target != null:
			target.store_buffer(source.get_buffer(source.get_length()))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
	elif not had_save and FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _check_profession(profession_id: String) -> void:
	Global.reset_state()
	player.set("dead", false)
	player.set("input_locked", false)
	player.set("sailing_mode", false)
	player.call("setup_profession", profession_id)
	var passive_id := SkillCatalog.resource_passive_for(profession_id)
	_check(Global.has_learned_skill(passive_id, profession_id), "%s passive is granted on profession selection" % profession_id)
	_check(not Global.set_skill_slot(profession_id, 0, passive_id), "%s passive cannot occupy a skill slot" % profession_id)
	_check(Global.skill_slots[profession_id] == ["", "", ""], "%s skill slots start empty" % profession_id)
	for active_id in SkillCatalog.active_skills(profession_id):
		_check(not Global.has_learned_skill(active_id, profession_id), "%s does not grant active %s for free" % [profession_id, active_id])
	for skill_id in SkillCatalog.profession_skills(profession_id):
		Global.learn_skill(skill_id, true)
		_check(Global.has_learned_skill(skill_id, profession_id), "%s learned %s" % [profession_id, skill_id])
	var first_skill := str(SkillCatalog.profession_skills(profession_id)[0])
	_check(not Global.set_skill_slot(profession_id, 3, first_skill), "%s rejects a fourth skill slot" % profession_id)
	for skill_id in SkillCatalog.active_skills(profession_id):
		Global.set_skill_slot(profession_id, 0, skill_id)
		runtime.set("mana", runtime.get("max_mana"))
		runtime.set("cast_pause_remaining", 0.0)
		runtime.get("cooldowns")[0] = 0.0
		player.set("dead", false)
		player.set("input_locked", false)
		player.set("sailing_mode", false)
		player.set("health", player.get("max_health"))
		var mana_before := float(runtime.get("mana"))
		var ok := bool(runtime.call("cast_slot", 0))
		_check(ok, "%s cast succeeds" % skill_id)
		_check(float(runtime.get("mana")) < mana_before, "%s spends mana" % skill_id)
		_check(float(runtime.get("cooldowns")[0]) > 0.0, "%s starts cooldown" % skill_id)
		await get_tree().process_frame
	for skill_id in SkillCatalog.passive_skills(profession_id):
		var data := SkillCatalog.get_skill(skill_id)
		_check(str(data.get("description", "")) != "", "%s has description" % skill_id)
	Global.import_skill_state({}, "warrior")
	_check(Global.has_learned_skill("warrior_war_intent", "warrior"), "legacy migration grants profession passive")
	_check(not Global.has_learned_skill("warrior_breach_charge", "warrior"), "legacy migration does not grant active skills")
	_check(Global.skill_slots["warrior"] == ["", "", ""], "legacy migration leaves active slots empty")
	Global.reset_state()
	Global.guild_registered = true
	Global.guild_contribution_points = 100
	Global.set_profession("mage", true)
	var points_before := Global.guild_contribution_points
	_check(not Global.purchase_skill("mage_ember_sigil"), "passive cannot be purchased from guild")
	_check(Global.purchase_skill("mage_frost_nova"), "guild purchase unlocks skill")
	_check(Global.guild_contribution_points < points_before, "guild purchase spends contribution points")
	_check(not Global.purchase_skill("mage_frost_nova"), "guild purchase cannot duplicate skill")


func _check_weapon_skills() -> void:
	for profession_id in ["warrior", "ranger", "mage"]:
		Global.set_profession(profession_id, true)
		player.call("setup_profession", profession_id)
		runtime = player.get_node("SkillRuntime")
		_check(str(runtime.call("get_weapon_skill_id")).is_empty(), "%s starter weapon has no weapon skill" % profession_id)
		_check(not bool(runtime.call("use_weapon_skill")), "%s starter weapon cannot cast a weapon skill" % profession_id)

	var weapon_cases := [
		{"profession": "warrior", "item": "oathforged_sword", "skill": "weapon_sword_focus"},
		{"profession": "ranger", "item": "windstring_bow", "skill": "weapon_bow_gale"},
		{"profession": "mage", "item": "ember_arch_staff", "skill": "weapon_staff_ember"},
	]
	for entry in weapon_cases:
		var profession_id := str(entry["profession"])
		Global.set_profession(profession_id, true)
		player.call("setup_profession", profession_id)
		_check(bool(player.call("set_equipped_weapon_item", str(entry["item"]))), "%s high-tier weapon equips" % profession_id)
		runtime = player.get_node("SkillRuntime")
		_check(str(runtime.call("get_weapon_skill_id")) == str(entry["skill"]), "%s high-tier weapon exposes matching skill" % profession_id)
		runtime.set("mana", runtime.get("max_mana"))
		runtime.set("weapon_cooldown", 0.0)
		player.set("dead", false)
		player.set("input_locked", false)
		var ok := bool(runtime.call("use_weapon_skill"))
		_check(ok, "%s high-tier weapon skill works" % profession_id)
		if str(SkillCatalog.get_skill(str(entry["skill"])).get("type", "")) == "active":
			_check(float(runtime.get("weapon_cooldown")) > 0.0, "%s active weapon skill starts cooldown" % profession_id)


func _check_cheat_skill_grants() -> void:
	Global.reset_state()
	Global.set_profession("warrior", true)
	var cheat := Control.new()
	cheat.set_script(load("res://scenes/level/debug_panel.gd"))
	add_child(cheat)
	await get_tree().process_frame
	_check(not Global.has_learned_skill("warrior_shield_shock", "warrior"), "cheat starts without target skill")
	_check(bool(cheat.call("_grant_skill_by_id", "warrior_shield_shock")), "cheat grants selected skill")
	_check(Global.has_learned_skill("warrior_shield_shock", "warrior"), "cheat granted skill is learned")
	_check(not bool(cheat.call("_grant_skill_by_id", "warrior_shield_shock")), "cheat does not duplicate a learned skill")
	cheat.call("_grant_all_current_skills")
	for skill_id in SkillCatalog.profession_skills("warrior"):
		_check(Global.has_learned_skill(skill_id, "warrior"), "cheat grants all warrior skill %s" % skill_id)
	cheat.queue_free()

	Global.reset_state()
	Global.set_profession("warrior", true)
	if TestJump.get("overlay") == null:
		TestJump.call("_ensure_ui")
	TestJump.set("selected_profession", "warrior")
	TestJump.call("_refresh_skill_choices")
	var test_picker: OptionButton = TestJump.get("skill_picker")
	_check(test_picker != null and test_picker.get_item_count() == 5, "Tab test menu lists 5 profession skills")
	if test_picker != null:
		for i in test_picker.get_item_count():
			if str(test_picker.get_item_metadata(i)) == "warrior_shield_shock":
				test_picker.select(i)
				break
		TestJump.call("_grant_selected_skill")
		_check(Global.has_learned_skill("warrior_shield_shock", "warrior"), "Tab test menu grants selected skill")
	TestJump.call("_grant_all_skills")
	for skill_id in SkillCatalog.profession_skills("warrior"):
		_check(Global.has_learned_skill(skill_id, "warrior"), "Tab test menu grants all warrior skill %s" % skill_id)


func _check_hud_visibility() -> void:
	Global.reset_state()
	Global.set_profession("warrior", true)
	player.call("setup_profession", "warrior")
	player.set("dead", false)
	runtime = player.get_node("SkillRuntime")
	runtime.set("combat_time", 99.0)
	_check(bool(runtime.call("can_configure_skills")), "skills can be configured outside rest points and during combat")
	runtime.call("_sync_hud_visibility")
	var hud_root: Control = runtime.get("_hud_root")
	_check(hud_root != null and hud_root.visible, "skill HUD is visible during normal play")
	get_tree().paused = true
	_check(bool(runtime.call("can_configure_skills")), "skills can be configured while the character menu pauses the game")
	runtime.call("_sync_hud_visibility")
	_check(hud_root != null and not hud_root.visible, "skill HUD hides while the game is paused")
	get_tree().paused = false
	runtime.call("_sync_hud_visibility")
	_check(hud_root != null and hud_root.visible, "skill HUD returns after unpausing")


func _check_armor_and_migration() -> void:
	Global.set_profession("warrior", true)
	player.call("setup_profession", "warrior")
	runtime = player.get_node("SkillRuntime")
	runtime.set("base_armor_max", 4.0)
	runtime.set("base_armor", 4.0)
	var cap := float(runtime.get("base_armor_max")) * 1.5
	runtime.call("add_temporary_armor", 999.0, 10.0)
	_check(float(runtime.call("get_total_armor")) <= cap + 0.01, "temporary armor cap is 150%")
	var result: Dictionary = runtime.call("absorb_player_damage", 5.0)
	_check(absf(float(result.get("absorbed", 0.0)) - 5.0) < 0.01, "armor absorbs damage before HP")
	_check(float(result.get("hp", 0.0)) == 0.0, "HP takes no damage while armor remains")
	var remaining_armor := float(runtime.call("get_total_armor"))
	var overflow_result: Dictionary = runtime.call("absorb_player_damage", remaining_armor + 3.0)
	_check(absf(float(overflow_result.get("hp", 0.0)) - 3.0) < 0.01, "HP takes damage only after armor is depleted")
	_check(float(overflow_result.get("absorbed", 0.0)) >= remaining_armor - 0.01, "remaining armor absorbs the last hit before overflow")
	_check(int(SaveGame.CURRENT_VERSION) == 6, "save version is 6")
	Global.learn_skill("warrior_breach_charge", true)
	var exported: Dictionary = Global.export_skill_state()
	Global.import_skill_state(exported, "warrior")
	_check(Global.has_learned_skill("warrior_breach_charge", "warrior"), "skill state round-trip preserves learned skills")
	_check(Global.has_learned_skill("warrior_war_intent", "warrior"), "skill state round-trip preserves passive")
	_check(Global.skill_slots["warrior"].size() == 3, "skill slots are fixed to three entries")
	Global.import_skill_state({
		"learned": {"warrior": ["warrior_guard_step", "warrior_counter_stance", "warrior_war_intent"], "ranger": [], "mage": [], "weapon": []},
		"slots": {"warrior": ["warrior_war_intent", "warrior_counter_stance", "", ""], "ranger": ["", "", "", ""], "mage": ["", "", "", ""], "weapon": ["", "", "", ""]},
		"grants": {"warrior": true, "ranger": false, "mage": false},
		"contribution_points": 3,
	}, "warrior")
	_check(not Global.has_learned_skill("warrior_guard_step", "warrior"), "removed legacy skill is discarded on load")
	_check(Global.has_learned_skill("warrior_counter_stance", "warrior"), "kept skill survives old-save migration")
	_check(Global.has_learned_skill("warrior_war_intent", "warrior"), "old save keeps learned passive")
	_check(not Global.skill_slots["warrior"].has("warrior_war_intent"), "old save clears passive from skill slots")
	_check(Global.skill_slots["warrior"][1] == "warrior_counter_stance", "old save keeps active skill in slot")
	_check(Global.guild_contribution_points == 9, "removed legacy skill refunds contribution points once")
	var exchange := (load("res://scenes/ui/skill_exchange.tscn") as PackedScene).instantiate() as Control
	add_child(exchange)
	await get_tree().process_frame
	_check(exchange.get("list_box") != null, "guild skill exchange scene builds")
	exchange.call("open", player)
	_check(str(exchange.get("title_label").text).contains("技能兑换"), "guild skill exchange opens")
	_check(exchange.get("list_box").get_child_count() == 4, "skill exchange lists only 4 active profession skills")
	exchange.call("close")
	_check(not get_tree().paused, "skill exchange closes without leaving the game paused")
	exchange.queue_free()


func _check_statuses_and_boss_stability() -> void:
	Global.reset_state()
	Global.set_profession("mage", true)
	player.call("setup_profession", "mage")
	runtime = player.get_node("SkillRuntime")
	for skill_id in SkillCatalog.profession_skills("mage"):
		Global.learn_skill(skill_id, true)
	Global.set_skill_slot("mage", 0, "mage_blink")
	Global.set_skill_slot("mage", 1, "mage_frost_nova")
	runtime.call("initialize", "mage")
	runtime.call("refresh_loadout")
	_check(bool(runtime.get("has_arcane")), "learned passive is active without occupying a slot")
	runtime.call("clear_skill_effects")
	var effect_node := Node2D.new()
	effect_node.global_position = Vector2(12, 12)
	add_child(effect_node)
	effect_node.add_to_group("Enemies")
	_check(not bool(runtime.call("_is_damageable_enemy", effect_node)), "effect-only Enemies nodes are ignored")
	runtime.call("_area_damage", effect_node.global_position, 26.0, 10, "mage_blink", ["奥术"])
	effect_node.queue_free()

	var normal := Node2D.new()
	normal.set_script(STATUS_TARGET_SCRIPT)
	normal.set("maximum_health", 100)
	normal.set("boss_target", false)
	normal.global_position = Vector2(30, 0)
	add_child(normal)
	runtime.call("_apply_control", normal, "freeze", 0.8, 0.0)
	await get_tree().create_timer(0.2).timeout
	_check(float(normal.get("move_speed")) <= 0.01, "freeze stops normal enemy movement")
	runtime.call("_apply_burn", normal, 2.0, ["火焰"], 1)
	var burn_stack_one := int(runtime.get("statuses")[normal.get_instance_id()].get("burn_stacks", 0))
	runtime.call("_apply_burn", normal, 2.0, ["火焰"], 1)
	var burn_stack_two := int(runtime.get("statuses")[normal.get_instance_id()].get("burn_stacks", 0))
	_check(burn_stack_one == 1 and burn_stack_two == 1, "burn duration refreshes without removed elemental affinity")
	var damage_before := int(normal.get("damage_taken"))
	await get_tree().create_timer(0.7).timeout
	_check(int(normal.get("damage_taken")) > damage_before, "burn deals periodic damage")
	var mark_before := int(normal.get("damage_taken"))
	runtime.call("_apply_defense_break", normal, 0.2, 3.0)
	runtime.call("_deal_damage", normal, 10, "mage_charged_orb", ["奥术"])
	_check(int(normal.get("damage_taken")) - mark_before >= 12, "defense break increases incoming damage")

	var boss := Node2D.new()
	boss.set_script(STATUS_TARGET_SCRIPT)
	boss.set("maximum_health", 500)
	boss.set("boss_target", true)
	boss.global_position = Vector2(60, 0)
	add_child(boss)
	runtime.call("_apply_control", boss, "freeze", 1.0, 30.0)
	await get_tree().process_frame
	_check(float(boss.get("move_speed")) > 0.0, "boss is slowed instead of frozen")
	_check(runtime.get("boss_stability").has(boss.get_instance_id()), "boss stability entry exists")
	var stability_entry: Dictionary = runtime.get("boss_stability")[boss.get_instance_id()]
	_check(float(stability_entry.get("value", 100.0)) < 100.0, "control reduces boss stability")
	normal.queue_free()
	boss.queue_free()


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
