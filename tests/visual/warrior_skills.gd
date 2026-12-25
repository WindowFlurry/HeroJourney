extends "res://tests/visual/capture_scene.gd"

const OUT := "res://docs/visual/captures/warrior/"
const SKILLS := ["warrior_breach_charge", "warrior_horizontal_slash", "warrior_shield_shock", "warrior_counter_stance"]
var player
var skills
var failed := false
var before := false
var sfx
var cursor := 0


func _run() -> void:
	_backup_save()
	if had_save and FileAccess.get_sha256(SAVE_PATH) != FileAccess.get_sha256(SAVE_BACKUP):
		quit(1)
		return
	before = OS.get_cmdline_user_args().has("before")
	var g := root.get_node("Global")
	g.reset_state()
	g.set_profession("warrior", true)
	for i in mini(SKILLS.size(), 3):
		g.learn_skill(SKILLS[i], true)
		g.set_skill_slot("warrior", i, SKILLS[i])
	root.get_node("SaveGame").pending_player_data = {}
	if change_scene_to_file("res://scenes/prologue/plaza.tscn") != OK:
		_restore_save()
		quit(1)
		return
	await scene_changed
	await process_frame
	player = get_first_node_in_group("Player")
	sfx = root.get_node("Sfx")
	skills = player.get_node("SkillRuntime")
	player.set_input_locked(false)
	player.set_process(false)
	player.set_physics_process(false)
	player.get_node("Camera2D").position_smoothing_enabled = false
	player.position = Vector2(336, 208)
	player.mouse_direction = Vector2.RIGHT
	player.aim_direction = Vector2.RIGHT
	_hide_game_ui()
	cursor = sfx._next
	await _cast(1, "slash", 0.06)
	_audio(["swing_sword", "hit_blade"], "one slash impact")
	await _cast(2, "shield", 0.10)
	_audio(["hit_blunt", "hurt_shield"], "shield impact")
	if not before:
		_check(player.warrior_fx.shock_radius == 90 and skills.base_armor == 5, "expanded shield")
	g.set_skill_slot("warrior", 2, "warrior_counter_stance")
	skills.refresh_loadout()
	await _cast(2, "guard", 0.20)
	_audio(["hurt_shield"], "raise shield")
	var hp: int = player.health
	player.invulnerable_timer = 0.0
	player.take_damage(1)
	_audio(["hit_blade"], "block before riposte")
	_check(player.health == hp and skills.counter_stance_time == 0, "parry")
	await _shot("block", 0.03)
	await _shot("counter", 0.065)
	_audio(["swing_sword"], "riposte beat")
	await _wait(0.4)
	player.position = Vector2(251, 232)
	player.set_physics_process(true)
	await _cast(0, "charge", 0.15)
	_audio(["dash"], "charge wind")
	await _wait(0.17)
	_audio(["hurt_shield"], "miss grants armor only")
	player.set_physics_process(false)
	_check(skills.temporary_armor == 1.0, "charge armor")
	if not before:
		player.position = Vector2(302, 208)
		player.set_physics_process(true)
		skills.cooldowns[0] = 0.0
		await _cast(0, "charge_hit", 0.14)
		await _wait(0.18)
		player.set_physics_process(false)
		_audio(["dash", "hit_blunt", "hurt_shield"], "charge through dummy")
	player.position = Vector2(336, 208)
	player.set_equipped_weapon_item("oathforged_sword")
	skills.cast_pause_remaining = 0.0
	skills.mana = 60
	_check(skills.use_weapon_skill(), "sword focus")
	await _shot("focus", 0.145)
	_audio(["swing_sword", "hit_blade"], "blade focus")
	if not before:
		await _verify()
	_restore_save()
	print("WARRIOR_SKILLS_FAILED" if failed else "WARRIOR_SKILLS_OK")
	quit(1 if failed else 0)


func _verify() -> void:
	var fx = player.warrior_fx
	var model: Sprite2D = player.class_sprite
	_check(model.texture == fx.SHEET and model.frame == 14, "focus pose")
	player._play_profession_attack_animation()
	_check(model.texture != fx.SHEET, "normal attack can interrupt focus")
	await _wait(0.45)
	skills.reset_combat_resources()
	player.mouse_direction = Vector2.LEFT
	player.aim_direction = Vector2.LEFT
	player.position = Vector2(300, 208)
	skills._cast_horizontal_slash()
	_check(model.frame == 3 and not fx.contact.is_finite(), "left slash misses")
	_audio(["swing_sword"], "no impact on miss")
	var targets := get_nodes_in_group("TrainingDummies")
	for index in targets.size():
		targets[index].position = player.position + Vector2(-40 - index * 12, 8)
	skills._cast_horizontal_slash()
	_check(targets.size() == 2 and targets[0].shake > 0 and targets[1].shake > 0, "both dummies hit")
	_audio(["swing_sword", "hit_blade"], "one impact for two targets")
	for target in targets:
		target.position = target.base_position
	skills.base_armor = 0
	skills.shield_shock_empowered = true
	skills._cast_shield_shock()
	_check(fx.shock_radius == 62 and fx.empowered, "sword resonance separate from expanded radius")
	_audio(["hit_blunt", "hurt_shield"], "unarmored shield")
	skills._execute_active("warrior_counter_stance")
	_audio(["hurt_shield"], "stance starts")
	await _wait(0.16)
	player.direction = Vector2.LEFT
	await _wait(0.06)
	_check(model.texture != fx.SHEET, "guard permits movement")
	player.direction = Vector2.ZERO
	await _wait(0.06)
	_check(model.texture == fx.SHEET and model.frame == 11, "guard returns on stop")
	skills._tick_timers(2.5)
	await _wait(0.05)
	_check(not fx.guarding and model.texture != fx.SHEET, "guard expires")
	_audio([], "no false parry")
	var g := root.get_node("Global")
	g.learn_skill("warrior_war_intent", true)
	g.set_skill_slot("warrior", 2, "warrior_war_intent")
	skills.refresh_loadout()
	player.aim_direction = Vector2.RIGHT
	player.mouse_direction = Vector2.RIGHT
	player.position = Vector2(336, 208)
	skills.resource_value = 49
	await _wait(0.05)
	_check(fx.tier == 0, "below intent threshold")
	skills._gain_war_intent(1)
	await _wait(0.05)
	_check(fx.tier == 1, "intent 50")
	_audio(["hurt_shield"], "intent threshold 50 once")
	skills._gain_war_intent(35)
	await _shot("intent", 0.08)
	_check(fx.tier == 2 and model.texture != fx.SHEET, "intent 85 without pose lock")
	_audio(["hurt_shield"], "intent threshold 85 once")
	skills.resource_value = 0
	await _wait(0.06)
	_audio([], "no sound on decay")
	skills.mana = 0
	_check(not skills.cast_slot(1) and fx.action == &"", "failed cast has no pose")
	_audio([], "no sound on failed cast")
	player.setup_profession("ranger")
	_check(model.texture.resource_path.ends_with("player_ranger.png") and not fx.guarding, "class switch")


func _audio(ids: Array, label: String) -> void:
	if before or DisplayServer.get_name() == "headless":
		return
	var sounds := []
	while cursor != sfx._next:
		var channel: AudioStreamPlayer = sfx._players[cursor]
		sounds.append(channel.stream.resource_path.get_file().get_basename())
		cursor = (cursor + 1) % sfx.POOL_SIZE
	_check(sounds == ids, label + " " + str(sounds))


func _check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error("WARRIOR_FAIL " + label)
	else:
		print("CHECK_OK ", label)


func _cast(slot: int, label: String, delay: float) -> void:
	skills.cast_pause_remaining = 0.0
	player.mouse_direction = Vector2.RIGHT
	_check(skills.cast_slot(slot), label)
	if not before:
		_check(player.class_sprite.texture == player.warrior_fx.SHEET, label + " pose on cast")
	await _shot(label, delay)


func _wait(seconds: float) -> void:
	var time := 0.0
	while time < seconds:
		await process_frame
		var dt: float = player.get_process_delta_time()
		player._update_class_model(dt)
		time += dt


func _shot(label: String, delay: float) -> void:
	await _wait(delay)
	if DisplayServer.get_name() == "headless":
		return
	_hide_game_ui()
	await RenderingServer.frame_post_draw
	var folder := OUT + ("before/" if before else "after/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var image := root.get_texture().get_image()
	var result := image.save_png(folder + label + ".png")
	_check(result == OK and image.get_size() == Vector2i(1920, 1080), "shot " + label)
