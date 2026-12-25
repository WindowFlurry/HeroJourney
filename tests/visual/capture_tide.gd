extends "res://tests/exit_zone_smoke.gd"

var folder: String


func _run() -> void:
	if not OS.get_user_data_dir().contains("HeroTide_"):
		quit(2)
		return
	folder = "res://docs/visual/captures/tide/" + ("before/" if OS.get_cmdline_user_args().has("before") else "after/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for room in [WRECK_INTERIOR, LIGHTHOUSE_INTERIOR]:
		var wreck: bool = room == WRECK_INTERIOR
		var id := "wreck" if wreck else "lamp"
		_prepare({"coast_lens_found": not wreck})
		await _load_scene(room)
		var enemies := get_nodes_in_group("Enemies")
		_check(enemies.size() == (1 if wreck else 3), id + " guards")
		for enemy in enemies:
			enemy.set_physics_process(false)
		await _place(Vector2(259, 325))
		await _shot(id + "_battle", Vector2(320, 267))
		var gate = current_scene.get("lens_gate" if wreck else "fence_gate")
		_check(not gate.opened, id + " locked")
		for enemy in enemies:
			enemy.call("take_damage", 9999)
		await create_timer(0.75).timeout
		_check(gate.opened and gate.gate_blocker.get_child(0).disabled, id + " opens")
		await _place(Vector2(320, 156))
		await _shot(id + "_ready", Vector2(320, 135))
		print(id, " prompt ", _interaction_text())
		for down in [true, false]:
			var key := InputEventKey.new()
			key.keycode = KEY_F
			key.physical_keycode = KEY_F
			key.pressed = down
			Input.parse_input_event(key)
			await _step(3)
		await _dismiss_dialogs()
		await _step(32)
		_check(_global().get("coast_lens_found" if wreck else "coast_lighthouse_lit"), id + " interaction")
		await _shot(id + "_done", Vector2(320, 135))
		_player().get_node("Camera2D").position = Vector2.ZERO
		await _place(Vector2(320, 375))
		await create_timer(3.5).timeout
		await _shot(id + "_hud")
	_prepare({"sea_route_intro_seen": true})
	_global().add_item("radar", 1)
	await _load_scene(SEA_ROUTE)
	await _shot("port")
	var rocks := 0
	var wrecks := 0
	for child in current_scene.get_children():
		if child is StaticBody2D:
			if child.rotation == 0: rocks += 1
			else: wrecks += 1
	_check(rocks == 50 and wrecks == 3, "reef and wreck count")
	await _place(Vector2(1050, 1650))
	await _shot("reef")
	await _place(Vector2(2085, 1540))
	await _shot("hull")
	await _place(Vector2(2910, 1510))
	Input.action_press("right")
	await _step(18)
	await _shot("wake")
	Input.action_release("right")
	current_scene.call("show_radar")
	await _step(32)
	_check(current_scene.get("radar_active") and _player().get("input_locked"), "radar locks steering")
	await _shot("radar")
	current_scene.call("show_radar")
	_check(not _player().get("input_locked"), "steering restored")
	await _place(Vector2(6240, 2450))
	await _shot("island")
	await _place(Vector2(6370, 2450))
	_check(await _wait_scene(FINAL_ISLAND, 220), "arrival")
	print("TIDE_OK" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)


func _shot(id: String, center := Vector2.INF) -> void:
	var camera := _player().get_node("Camera2D") as Camera2D
	camera.position_smoothing_enabled = false
	if center != Vector2.INF:
		camera.global_position = center
	for layer in [current_scene.get_node("HUD"), root.get_node_or_null("MinimapController/MinimapLayer"), _player().find_child("SkillHUD", true, false)]:
		if layer: layer.visible = id.ends_with("_hud")
	await _step(3)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	_check(img.save_png(folder + id + ".png") == OK and img.get_size() == Vector2i(1920, 1080), id)
	print(id, " ", _player().global_position)
