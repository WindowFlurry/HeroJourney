extends "res://tests/visual/capture_scene.gd"

const OUT := "res://docs/visual/captures/ranged/"
var player
var skills
var sfx
var before := false
var failed := false
var cursor := 0
var catalog


func _run() -> void:
	_backup_save()
	if had_save and FileAccess.get_sha256(SAVE_PATH) != FileAccess.get_sha256(SAVE_BACKUP):
		quit(1)
		return
	before = OS.get_cmdline_user_args().has("before")
	var g := root.get_node("Global")
	g.reset_state()
	g.set_profession("ranger", true)
	root.get_node("SaveGame").pending_player_data = {}
	if change_scene_to_file("res://scenes/prologue/plaza.tscn") != OK:
		_restore_save()
		quit(1)
		return
	await scene_changed
	await process_frame
	player = get_first_node_in_group("Player")
	skills = player.get_node("SkillRuntime")
	sfx = root.get_node("Sfx")
	catalog = root.get_node("SkillCatalog")
	player.set_process(false)
	player.set_physics_process(false)
	player.set_input_locked(false)
	player.get_node("Camera2D").position_smoothing_enabled = false
	_hide_game_ui()
	for role in ["ranger", "mage"]:
		player.setup_profession(role)
		for id in catalog.profession_skills(role):
			g.learn_skill(id, true)
		var ids: Array = catalog.active_skills(role)
		for i in mini(ids.size(), 3):
			g.set_skill_slot(role, i, ids[i])
		player.position = Vector2(288, 192)
		player.mouse_direction = Vector2.RIGHT
		player.aim_direction = Vector2.RIGHT
		player.last_direction = Vector2.RIGHT
		await _wait(0.18)
		if role == "ranger":
			await _ranger()
		else:
			await _mage()
		if not before:
			await _passive(role)
	_restore_save()
	print("RANGED_SKILLS_FAILED" if failed else "RANGED_SKILLS_OK")
	quit(1 if failed else 0)


func _cast(slot: int) -> void:
	skills.cast_pause_remaining = 0.0
	skills.mana = skills.max_mana
	cursor = sfx._next
	_check(skills.cast_slot(slot), skills.get_slot_skill(slot))
	if not before:
		_check(player.class_sprite.texture == player.ranged_fx.sheet, "pose starts on cast")


func _ranger() -> void:
	player.set_physics_process(true)
	_cast(0)
	await _shot("roll", 0.13)
	_audio(["roll_cloth"])
	await _wait(0.24)
	player.set_physics_process(false)
	player.position = Vector2(288, 192)
	await _wait(0.08)
	_cast(1)
	_check(get_nodes_in_group("PrologueProjectiles").size() == 3, "simultaneous triple shot")
	await _shot("triple", 0.13)
	_audio(["bow_release"])
	await _wait(0.38)
	_audio(["hit_arrow"])
	_cast(2)
	await _shot("pierce", 0.12)
	_audio(["bow_release"])
	await _wait(0.42)
	_audio(["hit_arrow"])
	player.set_equipped_weapon_item("windstring_bow")
	skills.cast_pause_remaining = 0.0
	_check(skills.use_weapon_skill(), "gale")
	await _shot("gale", 0.12)
	_audio(["bow_release", "dash"])
	await _wait(0.42)
	var g := root.get_node("Global")
	var ids: Array = catalog.active_skills("ranger")
	g.set_skill_slot("ranger", 2, str(ids[3]))
	skills.refresh_loadout()
	_aim_at(Vector2(331, 210))
	_cast(2)
	_restore_camera()
	await _shot("trap", 0.12)
	_audio(["trap_set"])
	var trap: Dictionary = skills.traps.back()
	var dummy := current_scene.get_node("Objects/TrainingDummy2")
	var previous: Vector2 = dummy.base_position
	dummy.base_position = trap.position + Vector2(0, 16)
	dummy.position = dummy.base_position
	await _shot("snap", 0.055)
	_check(trap.triggered, "triggered trap")
	_audio(["trap_snap"])
	dummy.base_position = previous
	await _wait(0.32)
	if not before:
		skills._place_trap("bear", Vector2(300, 250), 18.0, 35.0)
		var marker = skills.traps.back().visual
		skills._tick_traps_and_zones(12.1)
		_check(marker.is_queued_for_deletion() and skills.traps.is_empty(), "trap timeout")
		_audio([])
		player.mouse_direction = Vector2.LEFT
		skills._execute_active("ranger_triple_shot")
		_check(player.class_sprite.frame == 9, "left shot")
		var arrows := get_nodes_in_group("PrologueProjectiles")
		for arrow in arrows:
			if arrow.get_meta("source_skill_id", "") == "ranger_triple_shot":
				arrow._damage_enemy(dummy)
				arrow.queue_free()
		_audio(["bow_release", "hit_arrow"])
	skills.clear_skill_effects()


func _mage() -> void:
	player.set_physics_process(true)
	_cast(0)
	await _shot("blink", 0.04)
	_audio(["dash"])
	await _wait(0.28)
	_audio(["staff_cast"])
	player.set_physics_process(false)
	player.position = Vector2(288, 192)
	await _wait(0.10)
	_cast(1)
	await _shot("charge", 0.46)
	_audio(["charge"])
	_check(skills.pending_casts.size() == 1, "orb held")
	await _shot("orb", 0.30)
	_audio(["staff_cast"])
	_check(skills.pending_casts.is_empty(), "orb released")
	await _wait(0.6)
	_audio(["hit_magic"])
	_cast(2)
	await _shot("frost", 0.12)
	_audio(["frost_crack"])
	await _wait(0.36)
	var g := root.get_node("Global")
	var ids: Array = catalog.active_skills("mage")
	g.set_skill_slot("mage", 2, str(ids[3]))
	skills.refresh_loadout()
	player.set_equipped_weapon_item("ember_arch_staff")
	_aim_at(Vector2(368, 192))
	_cast(2)
	_restore_camera()
	_audio(["staff_cast"])
	await _shot("meteor", 1.06)
	_audio(["meteor_fall"])
	if not before:
		_check(is_instance_valid(skills.pending_casts[0].marker), "warning through final 0.2s")
	await _shot("impact", 0.21)
	_audio(["hit_magic", "meteor_impact"])
	_check(skills.pending_casts.is_empty(), "meteor landed")
	if not before:
		skills._execute_active("mage_meteor")
		var marker = skills.pending_casts.back().marker
		skills.clear_skill_effects()
		_check(marker.is_queued_for_deletion(), "cancel clears meteor")
		skills._execute_active("mage_charged_orb")
		skills._execute_active("mage_frost_nova")
		skills._tick_pending_casts(0.66)
		_check(player.ranged_fx.action == &"frost", "delayed shot respects new action")


func _passive(role: String) -> void:
	var g := root.get_node("Global")
	g.set_skill_slot(role, 2, catalog.resource_passive_for(role))
	skills.refresh_loadout()
	player.position = Vector2(288, 192)
	await _wait(0.7)
	cursor = sfx._next
	skills.combat_time = 6.0
	if role == "ranger":
		skills._gain_focus(60)
		await _wait(0.06)
		_check(player.ranged_fx.tier == 1, "focus 60")
		_audio(["bow_release"])
		skills._gain_focus(40)
		await _shot("focus", 0.07)
		_audio(["bow_release"])
		_check(player.ranged_fx.tier == 2 and skills.consume_focus_full_pierce(), "focus 100")
	else:
		skills._gain_arcane(100)
		await _shot("surge", 0.07)
		_audio(["charge"])
		_check(player.ranged_fx.tier == 1 and skills.resource_surge_time > 0, "arcane surge")
		skills._tick_timers(3.1)
	await _wait(0.06)
	_check(player.ranged_fx.tier == 0, "passive cleared")
	skills.mana = 0.0
	skills.cast_pause_remaining = 0.0
	_check(not skills.cast_slot(1) and player.ranged_fx.action == &"", "failed cast no pose")
	_audio([])


func _audio(expected: Array) -> void:
	if before or DisplayServer.get_name() == "headless":
		return
	var actual := []
	while cursor != sfx._next:
		var channel: AudioStreamPlayer = sfx._players[cursor]
		actual.append(channel.stream.resource_path.get_file().get_basename())
		cursor = (cursor + 1) % sfx.POOL_SIZE
	_check(actual == expected, "SFX %s expected %s" % [actual, expected])


func _aim_at(point: Vector2) -> void:
	# Offset the view for one synchronous cast without moving the OS cursor.
	var camera: Camera2D = player.get_node("Camera2D")
	camera.position += point - player.get_global_mouse_position()
	camera.force_update_scroll()
	_check(player.get_global_mouse_position().distance_to(point) < 1.5, "aim " + str(point))


func _restore_camera() -> void:
	var camera: Camera2D = player.get_node("Camera2D")
	camera.position = Vector2.ZERO
	camera.force_update_scroll()


func _wait(seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < seconds:
		await process_frame
		var dt: float = player.get_process_delta_time()
		player._update_class_model(dt)
		elapsed += dt


func _shot(label: String, delay: float) -> void:
	await _wait(delay)
	if DisplayServer.get_name() == "headless":
		return
	_hide_game_ui()
	await RenderingServer.frame_post_draw
	var folder := OUT + ("before/" if before else "after/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var image := root.get_texture().get_image()
	_check(image.save_png(folder + label + ".png") == OK and image.get_size() == Vector2i(1920, 1080), "shot " + label)


func _check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error("RANGED_FAIL " + label)
	else:
		print("CHECK_OK ", label)
