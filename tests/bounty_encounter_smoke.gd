extends Node2D

const ENCOUNTER_SCENE: PackedScene = preload("res://scenes/bounty/bounty_encounter.tscn")
const TEST_PLAYER_SCRIPT: Script = preload("res://tests/bounty_test_player.gd")

var failures: Array[String] = []
var player: Node2D


func _ready() -> void:
	player = Node2D.new()
	player.set_script(TEST_PLAYER_SCRIPT)
	player.name = "TestPlayer"
	player.global_position = Vector2(470, 520)
	player.add_to_group("Player")
	add_child(player)
	await get_tree().process_frame

	await _test_normal_respawn_and_cap()
	await _test_player_death_during_elite_warning()
	_resource_test_elite_warning_and_death()
	await _test_elite_completion()

	if failures.is_empty():
		print("BOUNTY_ENCOUNTER_SMOKE_OK")
	else:
		for failure in failures:
			push_error("BOUNTY_ENCOUNTER_SMOKE_FAIL: " + failure)
		print("BOUNTY_ENCOUNTER_SMOKE_FAILED count=%d" % failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)


func _test_normal_respawn_and_cap() -> void:
	_setup_world("gold")
	_force_active("route_120", "R120_STUMP_E", 0)
	var encounter := ENCOUNTER_SCENE.instantiate()
	encounter.set("region_id", "route_120")
	add_child(encounter)
	await get_tree().create_timer(0.25).timeout
	_check(encounter.get("owned_enemies").size() <= 4, "encounter never exceeds four normals")
	_check(encounter.get("owned_enemies").size() == 4, "active bounty starts with four normals")
	var first_enemy = encounter.get("owned_enemies")[0]
	var home: Vector2 = first_enemy.get("spawn_position")
	await get_tree().create_timer(0.8).timeout
	_check(first_enemy.global_position.distance_to(home) <= float(first_enemy.get("activity_radius")) + 8.0, "unaggroed normal stays inside activity radius")
	player.global_position = first_enemy.global_position + Vector2(48, 0)
	first_enemy.set("aggro_timer", 2.0)
	await get_tree().create_timer(0.2).timeout
	player.global_position = Vector2(20, 20)
	await get_tree().create_timer(0.9).timeout
	_check(bool(first_enemy.get("leash_returning")), "normal enemy leashes after leaving aggro range")
	player.global_position = Vector2(470, 520)
	first_enemy.call("take_damage", 99999)
	await get_tree().create_timer(0.1).timeout
	_check(encounter.call("_alive_count") <= 4, "single death keeps encounter at or below cap")
	await get_tree().create_timer(6.15).timeout
	_check(int(encounter.call("_alive_count")) == 4, "single normal respawns after six seconds")
	for enemy in encounter.get("owned_enemies").duplicate():
		if is_instance_valid(enemy) and not bool(enemy.get("dead")):
			enemy.call("take_damage", 99999)
	await get_tree().create_timer(6.2).timeout
	_check(int(encounter.call("_alive_count")) == 4, "simultaneous deaths respawn independently")
	_check(not bool(encounter.get("elite_sequence_started")), "normal target seven-charge path does not trigger elite")
	_check(not bool(encounter.call("_is_legal_spawn_point", Vector2(-40, -40))), "spawn validation rejects points outside encounter")
	encounter.queue_free()
	await get_tree().process_frame


func _test_player_death_during_elite_warning() -> void:
	_setup_world("gold")
	_force_active("route_120", "R120_STUMP_E", 7)
	var encounter := ENCOUNTER_SCENE.instantiate()
	encounter.set("region_id", "route_120")
	add_child(encounter)
	await get_tree().create_timer(0.05).timeout
	encounter.call("_on_player_died")
	player.set("dead", true)
	await get_tree().create_timer(0.7).timeout
	_check(encounter.get("elite_enemy") == null, "death cancels the pending elite entrance")
	player.set("dead", false)
	await get_tree().create_timer(1.8).timeout
	var elite_count := 0
	for enemy in encounter.get("owned_enemies"):
		if is_instance_valid(enemy) and bool(enemy.get("is_bounty_elite")):
			elite_count += 1
	_check(elite_count == 1, "revive retriggers exactly one elite")
	BountySystem.set_region_locked("route_120", false)
	BountySystem.set_elite_present("route_120", false)
	encounter.queue_free()
	await get_tree().process_frame


func _resource_test_elite_warning_and_death() -> void:
	_setup_world("gold")
	_force_active("route_120", "R120_STUMP_E", 7)
	_elite_encounter = ENCOUNTER_SCENE.instantiate()
	_elite_encounter.set("region_id", "route_120")
	add_child(_elite_encounter)


var _elite_encounter


func _test_elite_completion() -> void:
	await get_tree().create_timer(0.72).timeout
	_check(BountySystem.has_encounter_lock(), "elite warning locks the encounter")
	var elite = _elite_encounter.get("elite_enemy")
	_check(elite != null and is_instance_valid(elite), "elite spawns after seven normal kills")
	if elite != null and is_instance_valid(elite):
		_check(bool(elite.get("bounty_invulnerable")), "elite is invulnerable during entrance")
	await get_tree().create_timer(0.8).timeout
	if elite != null and is_instance_valid(elite):
		_check(not bool(elite.get("bounty_invulnerable")), "elite becomes vulnerable after entrance")
	_check(not BountySystem.can_change_scene(), "scene changes are blocked during elite combat")
	BountySystem.set_region_locked("route_120", false)
	_check(BountySystem.can_change_scene(), "clearing runtime lock restores scene changes")
	BountySystem.set_region_locked("route_120", true)
	_elite_encounter.call("_on_player_died")
	_check(not BountySystem.has_encounter_lock(), "player death clears the lock")
	_elite_encounter.queue_free()
	await get_tree().process_frame

	_setup_world("gold")
	_force_active("route_120", "R120_STUMP_E", 7)
	var encounter := ENCOUNTER_SCENE.instantiate()
	encounter.set("region_id", "route_120")
	add_child(encounter)
	await get_tree().create_timer(1.45).timeout
	var reloaded_elite = encounter.get("elite_enemy")
	_check(reloaded_elite != null and is_instance_valid(reloaded_elite), "elite re-enters after reload")
	if reloaded_elite != null and is_instance_valid(reloaded_elite):
		reloaded_elite.call("take_damage", 999999)
	await get_tree().create_timer(0.15).timeout
	var slot := BountySystem.accepted_for_region("route_120")
	_check(str(slot.get("state", "")) == "ready", "elite death marks bounty ready")
	_check(not BountySystem.has_encounter_lock(), "elite death releases the lock")
	encounter.queue_free()
	await get_tree().process_frame


func _setup_world(rank_id: String) -> void:
	Global.reset_state()
	Global.gareth_talked = true
	Global.profession = "warrior"
	Global.guild_registered = true
	Global.east_gate_cleared = true
	QuestSystem._initialize_adventure_rank(rank_id)
	BountySystem.reset_state(false)


func _force_active(region_id: String, template_id: String, elite_charge: int) -> void:
	var slot := BountySystem._slot_from_template(0, template_id)
	slot["state"] = "active"
	slot["progress_kills"] = elite_charge
	slot["elite_charge"] = elite_charge
	slot["elite_required"] = 7 if str(slot.get("kind", "normal")) == "elite" else 0
	slot["elite_defeated"] = false
	BountySystem.import_state({
		"slots": [slot, BountySystem._slot_from_template(1, "R110_BOAR_N"), BountySystem._slot_from_template(2, "R140_BEE_N")],
		"tracked_slot": 0,
	})


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
