extends Node

# Headless smoke test for the oath reward system and Z unlock gate.
# Run with:
# Godot --headless --path . --script res://tests/oath_smoke.gd

var failures: Array[String] = []


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		print("FAIL: ", message)
	else:
		print("OK: ", message)


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	Engine.time_scale = 1.0
	var player_scene: PackedScene = load("res://scenes/player/player.tscn")
	_check(player_scene != null, "player scene loads")
	if player_scene == null:
		_finish()
		return
	var player = player_scene.instantiate()
	get_tree().root.add_child(player)
	await get_tree().process_frame

	Global.reset_state()
	Global.profession = "warrior"
	Global.profession_skill_unlocked = false
	player.call("setup_profession", "warrior")
	player.call("set_input_locked", false)
	player.set("dead", false)
	player.set("dash_cd_timer", 0.0)
	player.set("dash_timer", 0.0)
	player.call("_trigger_skill")
	_check(float(player.get("dash_timer")) <= 0.0, "Z is locked before East Gate")

	Global.profession_skill_unlocked = true
	player.set("dash_cd_timer", 0.0)
	player.set("dash_timer", 0.0)
	player.call("_trigger_skill")
	_check(float(player.get("dash_timer")) > 0.0, "Z works after East Gate")

	var moir_offer := OathData.offer_for("moir", "warrior")
	_check(moir_offer.size() == 3, "Moir offers three cards")
	_check(moir_offer[0] == "moir_warrior", "Moir offers warrior card")
	var roland_offer := OathData.offer_for("roland", "ranger")
	_check(roland_offer.size() == 3, "Roland offers three cards")
	_check(roland_offer[0] == "roland_ranger", "Roland offers ranger card")
	var ska_offer := OathData.offer_for("ska", "mage")
	_check(ska_offer.size() == 3, "Ska offers three cards")
	_check(ska_offer[0] == "ska_mage", "Ska offers mage card")

	var base_damage: int = int(player.call("get_weapon_damage"))
	Global.oaths.clear()
	Global.add_oath("moir_risk")
	var risk_damage: int = int(player.call("get_weapon_damage"))
	_check(risk_damage > base_damage, "Moir risk raises attack")
	var before_max: int = int(player.get("max_health"))
	player.call("apply_oath_stats", "moir_risk")
	_check(int(player.get("max_health")) < before_max, "Moir risk lowers max health")

	Global.oaths.clear()
	Global.add_oath("roland_survival")
	player.set("health", maxi(1, int(player.get("max_health")) / 4))
	player.set("dash_timer", 0.0)
	player.set("invulnerable_timer", 0.0)
	player.set("oath_shield", 0)
	player.set("oath_shield_cd", 0.0)
	player.call("take_damage", 10)
	_check(int(player.get("oath_shield")) == 8, "Roland survival grants shield at low health")

	Global.oaths.clear()
	Global.add_oath("moir_survival")
	player.set("oath_kill_count", 0)
	var moir_health_before := maxi(1, int(player.get("max_health")) / 2)
	player.set("health", moir_health_before)
	for i in 6:
		player.call("_on_enemy_killed")
	_check(int(player.get("health")) > moir_health_before, "Moir survival heals every six kills")

	Global.oaths.clear()
	Global.add_oath("ska_survival")
	var saved_max_health := int(player.get("max_health"))
	player.set("max_health", 100)
	player.set("health", 20)
	player.set("selected_quick_slot", 0)
	Global.hotbar[0] = "potion"
	Global.hotbar_counts[0] = 1
	Global.inventory["potion"] = 1
	player.call("_use_potion", true)
	_check(int(player.get("health")) >= 56, "Ska survival raises potion healing")
	player.set("max_health", saved_max_health)
	player.set("health", mini(int(player.get("health")), saved_max_health))

	Global.reset_state()
	Global.apply_save_data({"flags": {"east_gate_cleared": true}})
	_check(Global.profession_skill_unlocked, "old East Gate save unlocks Z")

	Global.reset_state()
	Global.profession = "warrior"
	Global.profession_skill_unlocked = true
	player.call("setup_profession", "warrior")
	var base_cd: float = float(player.call("get_skill_cooldown"))
	Global.add_oath("ska_warrior")
	var fast_cd: float = float(player.call("get_skill_cooldown"))
	_check(fast_cd < base_cd, "Ska warrior lowers charge cooldown")
	Global.oaths.clear()
	Global.add_oath("ska_risk")
	var before_defense: int = int(player.get("defense"))
	player.call("apply_oath_stats", "ska_risk")
	_check(int(player.get("defense")) == before_defense - 1, "Ska risk lowers defense")

	Global.oaths.clear()
	Global.add_oath("roland_warrior")
	player.set("oath_counter_timer", 0.0)
	var normal_damage: int = int(player.call("get_weapon_damage"))
	player.set("oath_counter_timer", 2.0)
	var counter_damage: int = int(player.call("get_weapon_damage"))
	_check(counter_damage > normal_damage, "Roland warrior empowers counter attack")
	player.set("oath_counter_timer", 0.0)

	Global.oaths.clear()
	Global.add_oath("roland_risk")
	player.set("health", int(player.get("max_health")))
	var full_damage: int = int(player.call("get_weapon_damage"))
	player.set("health", maxi(1, int(player.get("max_health")) / 2))
	var hurt_damage: int = int(player.call("get_weapon_damage"))
	_check(full_damage > hurt_damage, "Roland risk only works at full health")

	Global.oaths.clear()
	Global.add_oath("moir_ranger")
	Global.profession = "ranger"
	player.call("setup_profession", "ranger")
	player.set("dash_cd_timer", 0.0)
	player.set("dash_timer", 0.0)
	player.call("_trigger_skill")
	_check(float(player.get("oath_next_arrow_pierce")) > 0.0, "Moir ranger arms piercing arrow")

	Global.oaths.clear()
	Global.add_oath("ska_ranger")
	player.set("dash_cd_timer", 0.0)
	player.set("dash_timer", 0.0)
	player.call("_trigger_skill")
	_check(float(player.get("oath_haste_timer")) > 0.0, "Ska ranger arms attack speed")

	Global.oaths.clear()
	Global.add_oath("ska_mage")
	Global.profession = "mage"
	player.call("setup_profession", "mage")
	player.set("dash_cd_timer", 0.0)
	player.set("dash_timer", 0.0)
	player.call("_trigger_skill")
	_check(bool(player.get("oath_next_fireball_bonus")), "Ska mage arms bigger fireball")

	Global.oaths.clear()
	Global.add_oath("roland_ranger")
	Global.profession = "ranger"
	player.call("setup_profession", "ranger")
	player.set("weapon_skill_cd_timer", 0.0)
	player.set("input_locked", false)
	player.set("dead", false)
	for existing in get_tree().get_nodes_in_group("PrologueProjectiles"):
		existing.queue_free()
	player.call("_use_profession_weapon_skill")
	await get_tree().process_frame
	var arrow_count := get_tree().get_nodes_in_group("PrologueProjectiles").size()
	_check(arrow_count >= 5, "Roland ranger fires five arrows")

	var projectile_scene: PackedScene = load("res://scenes/prologue/prologue_projectile.tscn")
	var test_projectile = projectile_scene.instantiate()
	get_tree().root.add_child(test_projectile)
	await get_tree().process_frame
	test_projectile.call("setup_friendly", Vector2.RIGHT, 100.0, 24, Color.WHITE, 8.0, true, "orb", false, true, 1.0)
	test_projectile.call("_explode")
	await get_tree().process_frame
	_check(get_tree().get_nodes_in_group("PrologueProjectiles").size() >= 3, "Roland mage fireball splits")

	Global.reset_state()
	Global.profession = "warrior"
	Global.profession_skill_unlocked = true
	player.call("setup_profession", "warrior")
	player.set("input_locked", false)
	player.set("dead", false)
	player.set("dash_cd_timer", 0.0)
	player.set("dash_timer", 0.0)
	Global.add_oath("moir_warrior")
	var trail_target := Node2D.new()
	trail_target.set_script(load("res://tests/oath_trail_target.gd"))
	get_tree().root.add_child(trail_target)
	trail_target.global_position = player.global_position + Vector2(4, 0)
	player.call("_trigger_skill")
	player.set("dash_damage", 0)
	_check(float(player.get("dash_timer")) > 0.2, "Z base dash length increased")
	_check(int(player.get("collision_mask")) == 1, "Z dash passes through enemies")
	var trail = player.get("oath_fire_trail")
	_check(trail != null and is_instance_valid(trail), "Moir warrior spawns a real fire trail")
	await get_tree().process_frame
	if trail != null and is_instance_valid(trail):
		var trail_points = trail.get("points")
		_check(trail_points is Array and trail_points.size() > 0, "Fire trail records dash points")
	await get_tree().create_timer(3.3).timeout
	_check(int(trail_target.get("damage_taken")) == 6, "Fire trail deals 3 ticks of 2 damage")
	_check(int(player.get("collision_mask")) == 5, "Dash restores collision mask")
	trail_target.queue_free()

	Global.reset_state()
	Global.profession = "warrior"
	Global.profession_skill_unlocked = true
	OathChoice.queue_offer("moir", "warrior", 0.05)
	_check(not Global.pending_oath_boss.is_empty(), "oath queue saves a pending offer")
	await get_tree().create_timer(0.35).timeout
	_check(OathChoice.visible, "oath UI opens")
	_check(get_tree().paused, "oath UI pauses game")
	OathChoice.call("_choose", 0)
	await get_tree().process_frame
	_check(not get_tree().paused, "oath UI unpauses after choice")
	_check(Global.has_oath("moir_warrior"), "oath UI grants selected card")

	SaveGame.save_game("oath smoke test")
	_check(FileAccess.file_exists(SaveGame.PATH), "save call completes")
	SaveGame.load_into_global()
	_check(Global.has_oath("moir_warrior"), "chosen oath persists through save/load")

	_finish()


func _finish() -> void:
	if failures.is_empty():
		print("OATH_SMOKE_OK")
	else:
		print("OATH_SMOKE_FAILED: ", failures.size())
	get_tree().quit()
