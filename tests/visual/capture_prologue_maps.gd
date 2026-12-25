extends "res://tests/visual/capture_scene.gd"

const MAPS := {
	"grayfir_village": {"home": Vector2(168, 330), "gareth": Vector2(385, 304),
		"north": Vector2(300, 117), "plaza": Vector2(560, 316), "forge": Vector2(435, 481), "east": Vector2(752, 334)},
	"route_101": {"gate": Vector2(480, 380), "stele": Vector2(554, 318), "bridge": Vector2(480, 232), "pass": Vector2(480, 132)},
	"sacred_valley": {"entry": Vector2(470, 500), "sword": Vector2(480, 332), "bow": Vector2(700, 210),
		"falls": Vector2(775, 280), "staff": Vector2(700, 400), "bond": Vector2(480, 332)},
}

var failed := false


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := "res://docs/visual/captures/prologue/" + ("before/" if args.has("before") else "after/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	_backup_save()
	if had_save and FileAccess.get_sha256(SAVE_PATH) != FileAccess.get_sha256(SAVE_BACKUP):
		quit(1)
		return
	for area in MAPS:
		if args.has("single") and not args.has(area):
			continue
		var g := root.get_node("Global")
		g.reset_state()
		g.prologue_intro_seen = true
		g.sacred_valley_intro_seen = true
		g.gareth_talked = area != "grayfir_village"
		root.get_node("SaveGame").pending_player_data = {}
		if change_scene_to_file("res://scenes/maps/%s_overworld.tscn" % area) != OK:
			failed = true
			break
		await scene_changed
		await create_timer(1.1).timeout
		var player := current_scene.get_node("World/Player") as Node2D
		var camera := player.get_node("Camera2D") as Camera2D
		camera.position_smoothing_enabled = false
		var hud := current_scene.get_node("HUD") as CanvasLayer
		var minimap := root.get_node("MinimapController/MinimapLayer") as CanvasLayer
		for shot in MAPS[area]:
			player.global_position = MAPS[area][shot]
			await create_timer(0.2).timeout
			if shot in ["sword", "bow", "staff", "bond"]:
				var visuals := current_scene.get_node("SacredValleyVisuals")
				var index: int = visuals.get("active_stone")
				if index != {"sword": 0, "bow": 1, "staff": 2, "bond": 0}[shot]:
					push_error("Wrong stone: " + shot)
					failed = true
				if shot == "bond":
					await _interact()
					await create_timer(0.46).timeout
					if not visuals.get("selection_mode"):
						push_error("Touch did not start resonance")
						failed = true
			if shot in ["plaza", "stele", "sword"]:
				minimap.visible = true
				hud.visible = true
				await create_timer(5.3 if shot == "plaza" else 1.8).timeout
				await _shot(folder + shot + "_hud.png")
				if shot == "stele":
					await _interact()
					var read: bool = current_scene.get_node("SacredPathVisuals").get("stele_read")
					print("STELE_READ ", read)
					failed = failed or not read
					_close_dialogs(hud)
			hud.visible = false
			minimap.visible = false
			await _shot(folder + shot + ".png")
			if shot in ["plaza", "bridge", "bond"]:
				var count := current_scene.find_children("*", "Light2D", true, false).size()
				var particles := 0
				for kind in ["GPUParticles2D", "CPUParticles2D"]:
					for fx in current_scene.find_children("*", kind, true, false):
						if fx.emitting:
							particles += fx.amount
				print(area, " lights=", count, " particles=", particles)
				failed = failed or count > 8 or particles > 300
			if shot in ["plaza", "bridge", "bow"]:
				var start := Time.get_ticks_usec()
				var frames := Engine.get_process_frames()
				while Time.get_ticks_usec() - start < 1_500_000:
					await process_frame
				var fps := 1e6 * (Engine.get_process_frames() - frames) / (Time.get_ticks_usec() - start)
				print(area, " fps=", snappedf(fps, 0.1))
		if area == "sacred_valley" and args.has("flow"):
			hud.visible = true
			await _check_professions(player, hud)
	_restore_save()
	print("PROLOGUE_CAPTURE_FAILED" if failed else "PROLOGUE_CAPTURE_OK")
	quit(1 if failed else 0)


func _interact() -> void:
	var key := InputMap.action_get_events("interact")[0].duplicate() as InputEvent
	key.set("pressed", true)
	Input.parse_input_event(key)
	await process_frame
	var release := key.duplicate() as InputEvent
	release.set("pressed", false)
	Input.parse_input_event(release)
	await process_frame


func _close_dialogs(hud: CanvasLayer) -> void:
	for page in 8:
		if not hud.get("dialog_active"):
			return
		hud.call("close_dialog")


func _check_professions(player: Node2D, hud: CanvasLayer) -> void:
	var g := root.get_node("Global")
	for shot in ["sword", "bow", "staff"]:
		if shot != "sword":
			player.global_position = MAPS.sacred_valley[shot]
			await create_timer(0.25).timeout
			await _interact()
		await create_timer(1.1).timeout
		var expected: String = {"sword": "warrior", "bow": "ranger", "staff": "mage"}[shot]
		if not hud.get("select_active") or hud.get("selected_profession") != expected:
			push_error("Wrong preselection: " + expected)
			failed = true
			return
		hud.call("_confirm_profession")
		await create_timer(4.5).timeout
		_close_dialogs(hud)
		await process_frame
		print("PROFESSION ", g.profession, " reselects=", g.profession_reselects, " locked=", player.get("input_locked"))
		if g.profession != expected or player.get("input_locked") or hud.get("profession_animation_running"):
			failed = true
	failed = failed or g.profession_reselects != 2


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var status := img.save_png(path)
	print(path, " ", img.get_size(), " ", error_string(status))
	failed = failed or status != OK or img.get_size() != Vector2i(1920, 1080)
