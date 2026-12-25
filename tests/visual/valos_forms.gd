extends "res://tests/visual/capture_scene.gd"

const OUT := "res://docs/visual/captures/valos/"
var failed := false


func _run() -> void:
	_backup_save()
	if had_save and FileAccess.get_sha256(SAVE_PATH) != FileAccess.get_sha256(SAVE_BACKUP):
		quit(1)
		return
	var g := root.get_node("Global")
	g.reset_state()
	g.profession = "warrior"
	g.prologue_completed = true
	root.get_node("SaveGame").pending_player_data = {}
	if change_scene_to_file("res://scenes/coast/final_island.tscn") != OK:
		_restore_save()
		quit(1)
		return
	await scene_changed
	await process_frame
	var boss := current_scene.get_node("Layers/Boss") as Node2D
	var player := get_first_node_in_group("Player") as Node2D
	var hud := get_first_node_in_group("HUD")
	if hud.get("dialog_active"):
		hud.call("close_dialog")
	player.set_physics_process(false)
	player.position = Vector2(496, 1287)
	var camera := player.get_node("Camera2D") as Camera2D
	camera.position_smoothing_enabled = false
	camera.position = Vector2(24, -102)
	boss.position = Vector2(520, 1245)
	boss.call("_activate")
	boss.set_physics_process(false)
	boss.set("summon_count", 3) # Keep the reference shot clear of summons.
	var boxes: Array = boss.call("get_hit_boxes")
	var sprite := boss.get_node("Sprite") as Sprite2D
	var before := OS.get_cmdline_user_args().has("before")
	for hp in [900, 406, 405, 136, 135, 1]:
		if hp != 900:
			boss.call("take_damage", int(boss.get("health")) - hp)
		boss.call("_physics_process", 0.0)
		var form := "sealed" if hp > 405 else ("ascendant" if hp > 135 else "shattered")
		if before:
			await _shot("before")
			break
		var texture := sprite.texture.resource_path.get_file()
		print("VALOS_HP ", hp, " ", texture)
		if texture != "valos_" + form + ".png" or boss.get("health") != hp:
			failed = true
		if hp > 405 and boxes != boss.call("get_hit_boxes"):
			failed = true
		if hp in [900, 405, 135]:
			await _shot(form)
		if hp == 405:
			for direction in 4:
				boss.set("direction_row", direction)
				for column in 13:
					boss.call("_set_frame", column)
					if sprite.frame != 13 * direction + column:
						failed = true
			boss.set("direction_row", 3)
			boss.call("_set_frame", 6)
			await _shot("side_claw")
			boss.set("direction_row", 0)
			boss.call("_set_frame", 0)
			# The next hits must go through the real landing window, not air immunity.
			player.set("invulnerable_timer", 30.0)
			for tick in 700:
				boss.call("_physics_process", 1.0 / 60.0)
				if boss.get("state") == "grounded":
					break
			if boss.get("state") != "grounded":
				failed = true
	if not before:
		boss.call("_reset_fight")
		if sprite.texture.resource_path.get_file() != "valos_sealed.png":
			failed = true
	_restore_save()
	print("VALOS_FORMS_FAILED" if failed else "VALOS_FORMS_OK")
	quit(1 if failed else 0)


func _shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(0.85).timeout
	_hide_game_ui()
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var image := root.get_texture().get_image()
	var result := image.save_png(OUT + label + ".png")
	print("VALOS_SHOT ", label, " ", image.get_size(), " ", error_string(result))
	if result != OK or image.get_size() != Vector2i(1920, 1080):
		failed = true
