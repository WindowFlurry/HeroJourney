extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const FORGE_UI_SCENE: PackedScene = preload("res://scenes/ui/weapon_forge_ui.tscn")
const CHARACTER_UI_SCENE: PackedScene = preload("res://scenes/prologue/character_ui.tscn")
const STATUS_TARGET_SCRIPT: Script = preload("res://tests/skill_status_target.gd")
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://weapon_forge_smoke_save_backup.json"

var failures: Array[String] = []
var player
var runtime
var had_save := false


func _ready() -> void:
	_backup_save()
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame
	runtime = player.get_node("SkillRuntime")

	_test_rank_from_guardian_flags()
	_test_claim_upgrade_and_profession_switch()
	_test_legacy_migration()
	_test_action_tier_mechanics()
	_test_minimap_feedback()
	await _test_ui_and_save_round_trip()

	if failures.is_empty():
		print("WEAPON_FORGE_SMOKE_OK")
	else:
		for failure in failures:
			push_error("WEAPON_FORGE_SMOKE_FAIL: " + failure)
		print("WEAPON_FORGE_SMOKE_FAILED count=%d" % failures.size())
	_restore_save()
	get_tree().quit(0 if failures.is_empty() else 1)


func _backup_save() -> void:
	had_save = FileAccess.file_exists(SAVE_PATH)
	if not had_save:
		return
	var source := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var target := FileAccess.open(SAVE_BACKUP, FileAccess.WRITE)
	if source != null and target != null:
		target.store_buffer(source.get_buffer(source.get_length()))
	if source != null:
		source.close()
	if target != null:
		target.close()


func _restore_save() -> void:
	if had_save and FileAccess.file_exists(SAVE_BACKUP):
		var source := FileAccess.open(SAVE_BACKUP, FileAccess.READ)
		var target := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if source != null and target != null:
			target.store_buffer(source.get_buffer(source.get_length()))
		if source != null:
			source.close()
		if target != null:
			target.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
	elif not had_save and FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _reset_profile(profession_id: String) -> void:
	Global.reset_state()
	Global.set_profession(profession_id, true)
	player.global_position = Vector2.ZERO
	player.set("dead", false)
	player.set("input_locked", false)
	player.set("sailing_mode", false)
	player.call("setup_profession", profession_id)
	runtime = player.get_node("SkillRuntime")
	runtime.call("clear_skill_effects")
	runtime.set("mana", runtime.get("max_mana"))
	runtime.set("cast_pause_remaining", 0.0)
	runtime.set("weapon_cooldown", 0.0)
	_clear_targets()
	_clear_projectiles()


func _set_forge_tier(item_id: String, tier: int) -> void:
	var tiers: Dictionary = WeaponForge.get("forged_weapon_tiers")
	tiers[item_id] = tier
	WeaponForge.set("forged_weapon_tiers", tiers)


func _complete_guardian(guardian_id: String) -> void:
	match guardian_id:
		"birch":
			Global.boss_defeated = true
			Global.first_stele_lit = true
		"monastery":
			Global.roland_defeated = true
			Global.second_stele_lit = true
		"coast":
			Global.ska_defeated = true
			Global.third_stele_lit = true
	QuestSystem.sync_from_flags()
	WeaponForge.sync_rank_from_guardians()


func _test_rank_from_guardian_flags() -> void:
	Global.reset_state()
	WeaponForge.sync_rank_from_guardians()
	_check(WeaponForge.oath_forge_rank == 0, "forge rank starts at zero")
	Global.boss_defeated = true
	QuestSystem.sync_from_flags()
	WeaponForge.sync_rank_from_guardians()
	_check(WeaponForge.oath_forge_rank == 0, "defeated boss without lit oath does not grant forge rank")
	Global.first_stele_lit = true
	QuestSystem.sync_from_flags()
	WeaponForge.sync_rank_from_guardians()
	_check(WeaponForge.oath_forge_rank == 1, "first completed guardian grants forge rank I")
	_complete_guardian("coast")
	_check(WeaponForge.oath_forge_rank == 2, "guardians can be completed out of order for rank II")
	_complete_guardian("monastery")
	_check(WeaponForge.oath_forge_rank == 3, "all three guardians grant forge rank III")
	_check(QuestSystem.guardian_completed_count() == 3, "quest system counts completed guardian flag pairs")


func _test_claim_upgrade_and_profession_switch() -> void:
	_reset_profile("warrior")
	_complete_guardian("birch")
	var result := WeaponForge.claim_weapon("oathforged_sword")
	_check(bool(result.get("ok", false)), "rank I warrior can claim oathforged sword")
	_check(WeaponForge.get_tier("oathforged_sword") == 1, "claimed sword is tier I")
	_check(bool(result.get("equipped", false)), "current profession weapon auto-equips")
	_check(str(player.call("get_equipped_weapon_item")) == "oathforged_sword", "player equips oathforged sword")
	_check(str(player.call("get_weapon_name")) == "誓钢长剑", "weapon name reflects equipped high-tier weapon")
	_check(bool(player.call("has_weapon_skill")), "oathforged sword unlocks weapon skill")
	var duplicate := WeaponForge.claim_weapon("oathforged_sword")
	_check(not bool(duplicate.get("ok", true)), "duplicate claim is rejected")
	_check(int(Global.inventory.get("oathforged_sword", 0)) == 1, "duplicate claim does not duplicate weapon item")

	player.call("setup_profession", "ranger")
	_check(str(player.call("get_equipped_weapon_item")) == "ranger_weapon", "switching to ranger without bow uses starter weapon")
	_check(WeaponForge.get_tier("oathforged_sword") == 1, "switching profession keeps other weapon tier")
	var bow_result := WeaponForge.claim_weapon("windstring_bow")
	_check(bool(bow_result.get("ok", false)), "ranger can claim bow at same forge rank")
	_check(WeaponForge.get_tier("windstring_bow") == 1, "claimed bow is tier I")
	_check(str(player.call("get_equipped_weapon_item")) == "windstring_bow", "bow auto-equips for ranger")

	_complete_guardian("coast")
	_check(WeaponForge.has_claimable_weapon("ranger"), "rank II makes current bow upgradeable")
	WeaponForge.claim_weapon("windstring_bow")
	_check(WeaponForge.get_tier("windstring_bow") == 2, "bow upgrades to tier II")
	_check(WeaponForge.get_tier("oathforged_sword") == 1, "bow upgrade does not change sword tier")
	player.call("setup_profession", "warrior")
	_check(str(player.call("get_equipped_weapon_item")) == "oathforged_sword", "owned high-tier weapon auto-equips after switching back")
	WeaponForge.claim_weapon("oathforged_sword")
	_check(WeaponForge.get_tier("oathforged_sword") == 2, "sword upgrades to tier II")

	_complete_guardian("monastery")
	WeaponForge.claim_weapon("oathforged_sword")
	_check(WeaponForge.get_tier("oathforged_sword") == 3, "sword reaches tier III")
	player.call("setup_profession", "mage")
	var staff_result := WeaponForge.claim_weapon("ember_arch_staff")
	_check(bool(staff_result.get("ok", false)), "rank III mage can claim staff directly")
	_check(WeaponForge.get_tier("ember_arch_staff") == 3, "unclaimed staff jumps to current forge rank III")
	_check(WeaponForge.weapon_reward_claimed.has("ember_arch_staff:1"), "direct tier III claim records stage I")
	_check(WeaponForge.weapon_reward_claimed.has("ember_arch_staff:2"), "direct tier III claim records stage II")
	_check(WeaponForge.weapon_reward_claimed.has("ember_arch_staff:3"), "direct tier III claim records stage III")
	_check(not bool(WeaponForge.claim_weapon("ember_arch_staff").get("ok", true)), "max-tier duplicate claim is rejected")

	_reset_profile("warrior")
	_complete_guardian("birch")
	var library_result := WeaponForge.claim_weapon("windstring_bow")
	_check(bool(library_result.get("ok", false)), "non-current profession weapon can be stored")
	_check(not bool(library_result.get("equipped", true)), "non-current profession weapon is not equipped")
	_check(WeaponForge.get_tier("windstring_bow") == 1, "stored weapon records its tier")
	_check(str(player.call("get_equipped_weapon_item")) == "warrior_weapon", "storing another weapon leaves current equipment unchanged")


func _test_legacy_migration() -> void:
	Global.reset_state()
	Global.inventory["ember_arch_staff"] = 1
	Global.boss_defeated = true
	Global.first_stele_lit = true
	WeaponForge.import_state({}, {"equipped_weapon_item": "ember_arch_staff"})
	_check(WeaponForge.oath_forge_rank == 1, "old save derives forge rank from completed guardian flags")
	_check(WeaponForge.get_tier("ember_arch_staff") == 1, "old save high-tier weapon migrates to tier I")
	_check(WeaponForge.weapon_reward_claimed.has("ember_arch_staff:1"), "migrated weapon records claimed stage")
	_check(WeaponForge.get_tier("oathforged_sword") == 0, "migration does not invent other weapons")

	WeaponForge.import_state({
		"oath_forge_rank": 2,
		"forged_weapon_tiers": {"oathforged_sword": 2, "windstring_bow": 0, "ember_arch_staff": 0},
		"weapon_reward_claimed": ["oathforged_sword:1", "oathforged_sword:2"],
	}, {})
	_check(WeaponForge.oath_forge_rank == 2, "saved forge rank is preserved even without current flags")
	_check(WeaponForge.get_tier("oathforged_sword") == 2, "saved weapon tier is preserved")


func _test_action_tier_mechanics() -> void:
	_test_bow_tiers()
	_test_warrior_tiers()
	_test_staff_tiers()
	_clear_targets()
	_clear_projectiles()


func _test_bow_tiers() -> void:
	_reset_profile("ranger")
	_set_forge_tier("windstring_bow", 2)
	player.call("set_equipped_weapon_item", "windstring_bow")
	Global.learn_skill("ranger_evasive_roll", true)
	runtime.call("refresh_loadout")
	var first := _spawn_target(player.global_position + Vector2(150, 0))
	var second := _spawn_target(first.global_position + Vector2(80, 0))
	runtime.get("cooldowns")[0] = 4.0
	runtime.set("mana", 10.0)
	runtime.set("bow_gale_first_hit", true)
	runtime.call("on_projectile_hit", "weapon_bow_gale", first, 10)
	_check(is_equal_approx(float(runtime.get("mana")), 15.0), "bow gale hit restores five mana")
	var statuses: Dictionary = runtime.get("statuses")
	var first_status: Dictionary = statuses.get(first.get_instance_id(), {})
	_check(float(first_status.get("defense_break", 0.0)) >= 0.19, "bow gale tier II first hit applies defense break")
	_check(float(runtime.get("cooldowns")[0]) < 2.6, "bow gale tier II reduces evasive roll cooldown")

	runtime.get("cooldowns")[0] = 4.0
	runtime.set("mana", 10.0)
	runtime.call("on_projectile_hit", "weapon_bow_gale", first, 10)
	_check(is_equal_approx(float(runtime.get("cooldowns")[0]), 4.0), "bow gale cooldown reduction only happens on first hit")
	_check(is_equal_approx(float(runtime.get("mana")), 15.0), "later bow gale hits still restore mana")

	_set_forge_tier("windstring_bow", 3)
	_clear_projectiles()
	runtime.call("clear_skill_effects")
	runtime.set("bow_gale_first_hit", true)
	runtime.call("on_projectile_hit", "weapon_bow_gale", first, 10)
	var split_found := false
	for projectile in get_tree().get_nodes_in_group("PrologueProjectiles"):
		if str(projectile.get_meta("source_skill_id", "")) == "weapon_bow_gale_split":
			split_found = true
	_check(split_found, "bow gale tier III spawns a side wind arrow")
	_clear_targets()
	_clear_projectiles()


func _test_warrior_tiers() -> void:
	_reset_profile("warrior")
	_set_forge_tier("oathforged_sword", 2)
	player.call("set_equipped_weapon_item", "oathforged_sword")
	runtime.call("refresh_loadout")
	runtime.set("mana", 60.0)
	runtime.set("cast_pause_remaining", 0.0)
	runtime.set("weapon_cooldown", 0.0)
	var used := bool(runtime.call("use_weapon_skill"))
	_check(used, "tier II sword skill activates")
	_check(float(runtime.get("sword_focus_time")) >= 6.9, "tier II sword focus lasts seven seconds")

	runtime.call("clear_skill_effects")
	player.set("mouse_direction", Vector2.RIGHT)
	runtime.set("counter_stance_time", 1.0)
	var far_target := _spawn_target(player.global_position + Vector2(95, 0))
	_check(bool(runtime.call("try_counter_block")), "counter stance triggers block")
	_check(int(far_target.get("damage_taken")) > 0, "tier II counter releases a stronger sword wave")

	_clear_targets()
	runtime.call("clear_skill_effects")
	_set_forge_tier("oathforged_sword", 3)
	player.set("mouse_direction", Vector2.RIGHT)
	var wave_a := _spawn_target(player.global_position + Vector2(55, 0))
	var wave_b := _spawn_target(player.global_position + Vector2(70, 6))
	runtime.set("sword_focus_time", 0.01)
	runtime.call("_tick_timers", 0.05)
	_check(int(wave_a.get("damage_taken")) > 0 and int(wave_b.get("damage_taken")) > 0, "tier III sword focus expiry releases area sword wave")
	_check(bool(runtime.get("shield_shock_empowered")), "multi-hit sword wave empowers next shield shock")
	var boss := _spawn_target(player.global_position + Vector2(30, 0), true)
	runtime.call("_cast_shield_shock")
	_check(not bool(runtime.get("shield_shock_empowered")), "empowered shield shock consumes its bonus")
	var stability: Dictionary = runtime.get("boss_stability")
	var boss_entry: Dictionary = stability.get(boss.get_instance_id(), {})
	_check(float(boss_entry.get("value", 100.0)) <= 70.1, "empowered shield shock increases stability damage")
	_clear_targets()


func _test_staff_tiers() -> void:
	_reset_profile("mage")
	_set_forge_tier("ember_arch_staff", 1)
	player.call("set_equipped_weapon_item", "ember_arch_staff")
	var primary := _spawn_target(player.global_position + Vector2(150, 0))
	var near_target := _spawn_target(primary.global_position + Vector2(50, 0))
	runtime.call("_deal_damage", primary, 20, "mage_meteor", ["火焰"])
	_check(int(primary.get("damage_taken")) > 0, "staff fire hit damages primary target")
	_check(int(near_target.get("damage_taken")) == 0, "tier I ember explosion does not reach distant neighbor")

	_set_forge_tier("ember_arch_staff", 2)
	runtime.call("clear_skill_effects")
	primary.set("damage_taken", 0)
	near_target.set("damage_taken", 0)
	runtime.call("_deal_damage", primary, 20, "mage_meteor", ["火焰"])
	_check(int(near_target.get("damage_taken")) > 0, "tier II ember explosion expands radius")

	runtime.call("clear_skill_effects")
	runtime.call("_cast_meteor", primary.global_position)
	var statuses: Dictionary = runtime.get("statuses")
	var meteor_status: Dictionary = statuses.get(primary.get_instance_id(), {})
	var burn_left := float(meteor_status.get("burn_until", 0.0)) - Time.get_ticks_msec() / 1000.0
	_check(burn_left > 5.0, "tier II meteor burn lasts six seconds")

	runtime.call("clear_skill_effects")
	_set_forge_tier("ember_arch_staff", 3)
	var chain_target := _spawn_target(primary.global_position + Vector2(66, 0))
	runtime.call("_apply_burn", primary, 3.0, ["火焰"], 1)
	primary.set("damage_taken", 0)
	chain_target.set("damage_taken", 0)
	runtime.call("_deal_damage", primary, 20, "mage_meteor", ["火焰"])
	_check(int(chain_target.get("damage_taken")) > 0, "tier III fire hit on burning target triggers chain detonation")
	_clear_targets()


func _test_minimap_feedback() -> void:
	_reset_profile("ranger")
	_complete_guardian("birch")
	var forge_marker := _find_marker(MinimapData.build_markers("white_deer_town", {}), "forge")
	_check(bool(forge_marker.get("active", false)), "forge marker is active while current profession has claimable weapon")
	_check(bool(forge_marker.get("highlight", false)), "claimable forge marker is highlighted on minimap")
	var stele_marker := _find_marker(MinimapData.build_markers("birch_woodland", {}), "stele")
	_check(bool(stele_marker.get("active", false)), "lit oath stele stays marked as completed")
	_check(str(stele_marker.get("category", "")).contains("锻魂"), "stele marker hover text explains forge contribution")
	WeaponForge.claim_weapon("windstring_bow")
	forge_marker = _find_marker(MinimapData.build_markers("white_deer_town", {}), "forge")
	_check(not bool(forge_marker.get("active", false)), "forge marker clears after claiming current tier")
	_complete_guardian("monastery")
	WeaponForge.queue_rank_up_notice(2)
	var rank_notice := WeaponForge.consume_rank_up_notice()
	_check(rank_notice.contains("II"), "rank-up notice includes new forge rank")
	_check(WeaponForge.is_forge_marker_flashing(), "forge marker starts flashing after rank-up notice")
	forge_marker = _find_marker(MinimapData.build_markers("white_deer_town", {}), "forge")
	_check(bool(forge_marker.get("active", false)), "forge marker remains active while rank II upgrade is available")


func _find_marker(markers: Array[Dictionary], marker_id: String) -> Dictionary:
	for marker in markers:
		if str(marker.get("id", "")) == marker_id:
			return marker
	return {}


func _test_ui_and_save_round_trip() -> void:
	_reset_profile("ranger")
	_complete_guardian("birch")
	_complete_guardian("monastery")
	var forge_ui := FORGE_UI_SCENE.instantiate() as Control
	add_child(forge_ui)
	await get_tree().process_frame
	forge_ui.call("open", player)
	var status_label := forge_ui.get("status_label") as Label
	var detail_title := forge_ui.get("detail_title") as Label
	var action_button := forge_ui.get("action_button") as Button
	_check(status_label != null and status_label.text.contains("誓火锻魂 II"), "forge UI shows current forge rank")
	_check(status_label.text.contains("当前职业：游侠"), "forge UI shows current profession")
	_check(detail_title != null and detail_title.text.contains("风弦猎弓"), "forge UI highlights current profession weapon")
	_check(action_button != null and not action_button.disabled and action_button.text.contains("领取 II"), "forge UI offers direct tier II claim")
	var claimed := bool(forge_ui.call("claim_selected"))
	_check(claimed, "forge UI claim succeeds")
	_check(WeaponForge.get_tier("windstring_bow") == 2, "forge UI claim upgrades bow to tier II")
	_check(str(player.call("get_equipped_weapon_item")) == "windstring_bow", "forge UI claim auto-equips current weapon")
	var result_label := forge_ui.get("result_label") as Label
	_check(result_label != null and result_label.text.contains("风弦猎弓 II"), "forge UI shows claim result")
	forge_ui.call("close")
	_check(not get_tree().paused, "closing forge UI restores pause state")
	forge_ui.queue_free()

	var character_ui := CHARACTER_UI_SCENE.instantiate() as Control
	add_child(character_ui)
	await get_tree().process_frame
	character_ui.call("open", player)
	var weapon_summary := character_ui.get("weapon_summary_label") as Label
	_check(weapon_summary != null and weapon_summary.text.contains("誓火锻魂 II"), "character UI shows forge rank")
	_check(weapon_summary.text.contains("风弦猎弓 II"), "character UI shows weapon stage")
	_check(weapon_summary.text.contains("弓·风矢"), "character UI shows weapon skill")
	character_ui.call("close")
	character_ui.queue_free()

	runtime.call("_update_hud")
	var weapon_label := runtime.get("_weapon_label") as Label
	_check(weapon_label != null and weapon_label.text.contains("II"), "HUD weapon skill bar shows weapon stage")

	SaveGame.save_game("锻造测试")
	var saved: Dictionary = SaveGame.call("_read_save")
	_check(int(saved.get("version", 0)) == 6, "save uses version 6")
	var saved_forge = saved.get("weapon_forge", {})
	_check(saved_forge is Dictionary and int(saved_forge.get("oath_forge_rank", 0)) == 2, "save serializes forge rank")
	WeaponForge.reset_state()
	_check(SaveGame.load_into_global(), "save loads back into global state")
	_check(WeaponForge.oath_forge_rank == 2, "loaded save restores forge rank")
	_check(WeaponForge.get_tier("windstring_bow") == 2, "loaded save restores weapon tier")
	SaveGame.pending_player_data = {}


func _spawn_target(position_value: Vector2, boss: bool = false) -> Node2D:
	var target := Node2D.new()
	target.set_script(STATUS_TARGET_SCRIPT)
	target.set("maximum_health", 500 if boss else 120)
	target.set("boss_target", boss)
	add_child(target)
	target.global_position = position_value
	return target


func _clear_targets() -> void:
	for node in get_tree().get_nodes_in_group("Enemies"):
		node.remove_from_group("Enemies")
		node.queue_free()


func _clear_projectiles() -> void:
	for node in get_tree().get_nodes_in_group("PrologueProjectiles"):
		node.remove_from_group("PrologueProjectiles")
		node.queue_free()


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
