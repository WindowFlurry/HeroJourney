extends "res://tests/visual/capture_scene.gd"

const OUT := "res://docs/visual/captures/valos/"
const STEP := 1.0 / 60.0
var failed := false
var boss
var player


func _check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error("VALOS_FAIL " + label)
	else:
		print("CHECK_OK ", label)


func _run() -> void:
	_backup_save()
	if had_save and FileAccess.get_sha256(SAVE_PATH) != FileAccess.get_sha256(SAVE_BACKUP):
		quit(1)
		return
	var g := root.get_node("Global")
	g.reset_state()
	g.profession = "warrior"
	g.prologue_completed = true
	g.guild_registered = true
	root.get_node("SaveGame").pending_player_data = {}
	if change_scene_to_file("res://scenes/coast/final_island.tscn") != OK:
		_restore_save()
		quit(1)
		return
	await scene_changed
	await physics_frame
	boss = current_scene.get_node("Layers/Boss")
	player = get_first_node_in_group("Player")
	var hud := get_first_node_in_group("HUD")
	if hud.get("dialog_active"):
		hud.call("close_dialog")
	player.position = Vector2(514, 1295)
	player.set_physics_process(false)
	player.invulnerable_timer = 100.0
	boss.position = Vector2(520, 1245)
	boss._activate()
	boss.set_physics_process(false)
	if DisplayServer.get_name() == "headless":
		await _exercise()
	else:
		await _capture()
	_restore_save()
	print("VALOS_AIR_FAILED" if failed else "VALOS_AIR_OK")
	quit(1 if failed else 0)


func _until(next: String, limit := 720) -> int:
	for tick in limit:
		if boss.state == next:
			return tick
		boss._physics_process(STEP)
	_check(false, "timed out waiting for %s from %s" % [next, boss.state])
	return -1


func _exercise() -> void:
	var base_speed: float = boss.move_speed
	var body_layer: int = boss.collision_layer
	boss._start_skill("root")
	boss.take_damage(5000)
	_check(boss.health == 500 and boss.current_segment == 1 and boss.quest_phase == 1, "overkill stops at the next bar without skipping phase")
	boss.take_damage(500)
	_check(boss.health == 500 and boss.current_segment == 2 and boss.state == "awaken" and boss.root_warnings.is_empty(), "bar two enters phase two and cancels windup")
	_until("rain")
	_check(root.get_node("MinimapController")._read_boss_info().phase == 2, "air target stays on boss tracker")
	boss.take_damage(300)
	_check(boss.health == 500 and boss.collision_layer == 0 and not boss.is_in_group("Enemies"), "no air target or direct damage")
	_check(boss.get_hit_info(boss.position, Vector2.UP, 500).is_empty() and boss.hit_test_projectile(boss.position, 200).is_empty(), "melee and projectile miss")
	_until("locked")
	var locked: Vector2 = boss.air.target
	player.position += Vector2(0, 80)
	_until("grounded")
	_check(boss.position == locked and boss.collision_layer == body_layer and boss.is_in_group("Enemies"), "fixed landing, collision restored")
	var feet: Dictionary = boss.get_hit_info(locked + Vector2(0, 25), Vector2.UP, 34)
	_check(feet.get("multiplier") == 1.0 and not boss.hit_test_projectile(locked, 3).is_empty(), "full foot damage and projectile target")
	boss.take_damage(25)
	var duration := _until("sweep") * STEP
	_check(boss.health == 475 and absf(duration - 5.0) <= STEP + 0.001, "five-second counter window")
	_until("breath")
	_check(boss.cycle == 2, "rain then breath")
	var crossings := 0
	for index in 200:
		boss.air.elapsed = index * STEP
		if boss.air.tick_breath(player.position):
			crossings += 1
	_check(crossings == 1, "breath registers once per pass")
	boss.air.elapsed = 0.0
	boss.air.hit = false
	_until("grounded")
	boss.take_damage(475)
	_check(boss.health == 500 and boss.current_segment == 3 and boss.quest_phase == 2, "phase two keeps its second bar")
	boss.take_damage(500)
	_check(boss.health == 500 and boss.current_segment == 4 and boss.quest_phase == 3 and boss.broken and boss.state == "idle" and not boss.airborne and is_equal_approx(boss.move_speed, base_speed * 1.2), "fifth bar enters the grounded final phase")
	boss._reset_fight()
	_check(boss.health == 500 and boss.current_segment == 0 and boss.cycle == 0 and boss.move_speed == base_speed and not boss.broken, "restore first phase")
	for point in [Vector2(338, 1265), Vector2(70, 1200), Vector2(520, 1445), Vector2(963, 1200)]:
		var landing: Vector2 = boss._landing_point(point)
		_check(current_scene.contains_landing(landing) and point.distance_to(landing) <= 96, "valid near shore or pillar %s" % point)
	for role in ["warrior", "ranger", "mage"]:
		player.setup_profession(role)
		player.invulnerable_timer = 100.0
		player.position = Vector2(520, 1280)
		boss._activate()
		boss._set_airborne(false)
		boss.take_damage(500)
		boss.take_damage(500)
		_until("grounded")
		player.position = boss.position + Vector2(0, 28)
		player.mouse_direction = Vector2.UP
		player._attack_as_profession()
		await create_timer(0.25).timeout
		_check(boss.health < 500, role + " real normal attack connects")
		boss._reset_fight()
	boss._activate()
	boss._set_airborne(false)
	boss.take_damage(500)
	boss.take_damage(500)
	_until("rain")
	player.invulnerable_timer = 0
	player.take_damage(9999, true)
	_check(not boss.active and not boss.airborne and not boss.air.visible and boss.sprite.visible and boss.health == 500, "death cancels flight")
	get_first_node_in_group("HUD")._on_revive_pressed()
	_check(not player.dead and not current_scene.phase2_visual and boss.collision_layer == body_layer, "revive clears ignition and restores arena")
	player.invulnerable_timer = 100.0
	boss._activate()
	boss._set_airborne(false)
	boss.take_damage(500)
	boss.take_damage(500)
	_until("grounded")
	_check(boss.cycle == 1 and boss.quest_phase == 2, "fresh cycle after retry")
	boss.take_damage(500)
	boss.take_damage(500)
	boss.take_damage(500)
	_check(boss.dead and root.get_node("Global").valos_defeated, "final kill sets story flag")
	var ending := current_scene.get_node_or_null("JourneyEnding")
	_check(ending != null and paused and player.input_locked, "final kill immediately opens settlement")
	if ending == null:
		return
	await create_timer(1.4).timeout
	_check(ending._choices[0].has_focus(), "continue is selected")
	ending._choices[0].pressed.emit()
	await scene_changed
	_check(not paused and current_scene.scene_file_path.ends_with("white_deer_town_overworld.tscn"), "continue returns to town")


func _capture() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	await create_timer(3.0).timeout
	boss._set_airborne(false)
	boss.take_damage(500)
	boss.take_damage(500)
	boss.set_physics_process(true)
	var shots := {"rain": 0.65, "locked": 0.33, "grounded": 0.62, "sweep": 0.38, "breath": 1.91}
	for frame in 3600:
		await physics_frame
		if boss.state == "rain" and boss.air.elapsed < 2.9:
			player.position.x = 514 + sin(boss.air.elapsed * 2.0) * 68
		if boss.state == "locked" and boss.air.elapsed > 0.36:
			player.position.y = move_toward(player.position.y, boss.air.target.y + 68, 2.6)
		if shots.has(boss.state) and boss.air.elapsed >= shots[boss.state]:
			var label: String = boss.state
			shots.erase(label)
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			_check(image.save_png(OUT + "air_" + label + ".png") == OK, "shot " + label)
		if shots.is_empty():
			break
	_check(shots.is_empty(), "real-time flight cycle")
