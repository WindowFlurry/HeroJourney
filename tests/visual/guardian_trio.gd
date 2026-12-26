extends "res://tests/visual/test_boss_jumps.gd"


func _run() -> void:
	if not OS.get_user_data_dir().contains("HeroTrio_"):
		quit(2)
		return
	var before := OS.get_cmdline_user_args().has("before")
	var folder := "res://docs/visual/captures/guardians/" + ("before/" if before else "after/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for entry in CASES:
		var id: String = entry.id
		root.get_node("TestJump").call("_jump_to_boss", id)
		await _wait_scene(entry.path)
		await create_timer(1.6).timeout
		_check_boss(entry)
		var hero := get_first_node_in_group("Player") as Node2D
		var boss: Node2D = current_scene.find_child("Boss", true, false) if id == "boss_birch" else current_scene.get("boss")
		boss.set_physics_process(false)
		boss.call("_clear_warnings")
		hero.global_position = boss.global_position + Vector2(-112, 10)
		hero.set("invulnerable_timer", 30.0)
		var camera := Camera2D.new()
		current_scene.add_child(camera)
		camera.global_position = boss.global_position + Vector2(-55, -36)
		camera.make_current()
		await create_timer(4.6).timeout
		boss.call("_update_frame", 0)
		await _shot(folder + id)
		if before:
			continue
		boss.call("take_damage", int(boss.get("max_health")))
		_check(boss.get("phase") == 2, id + " phase")
		await create_timer(2.85).timeout
		match id:
			"boss_birch": boss.call("_start_skill", "beam")
			"boss_roland": boss.call("_start_charge")
			"boss_ska": boss.call("_start_fire")
		boss.set_physics_process(true)
		await create_timer(0.46).timeout
		await _shot(folder + id + "_cast")
		await create_timer(0.64).timeout
		await _shot(folder + id + "_release")
		boss.call("_reset_fight" if id == "boss_birch" else "reset_fight")
		_check(boss.get("phase") == 1 and boss.get("health") == boss.get("max_health"), id + " reset")
		boss.call("_activate" if id == "boss_birch" else "activate")
		boss.call("take_damage", 999)
		boss.call("take_damage", 999)
		var flag: String = {"boss_birch": "boss_defeated", "boss_roland": "roland_defeated", "boss_ska": "ska_defeated"}[id]
		_check(root.get_node("Global").get(flag) and boss.get("dead"), id + " victory")
		await create_timer(0.24).timeout
		await _shot(folder + id + "_fall")
		await create_timer(1.5).timeout
		_check(not is_instance_valid(boss), id + " cleanup")
	print("TRIO_OK" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(path + ".png") == OK, path)
