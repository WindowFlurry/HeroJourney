extends "res://tests/visual/capture_scene.gd"

# Pass -- before for a baseline, or -- birch / coast / island for one region.
const MAPS := {
	"birch": "res://scenes/maps/birch_woodland_overworld.tscn",
	"coast": "res://scenes/maps/red_ash_coast_overworld.tscn",
	"island": "res://scenes/coast/final_island.tscn",
}
const POINTS := {
	"birch": {"camp": Vector2(65, -45), "path": Vector2(135, 350), "trail": Vector2(813, 759),
		"cache": Vector2(1180, 1065), "outpost": Vector2(210, 1064), "bridge": Vector2(400, 1146),
		"repaired": Vector2(400, 1146), "moir": Vector2(455, 1434)},
	"coast": {"beach": Vector2(240, 1500), "wreck": Vector2(950, 1455), "lamp_off": Vector2(700, 812),
		"lamp_on": Vector2(700, 812), "cave": Vector2(408, 543), "cliff": Vector2(1112, 270),
		"gate": Vector2(1600, 743), "open": Vector2(1600, 743), "ska": Vector2(1980, 750), "tide": Vector2(1980, 750)},
	"island": {"south": Vector2(520, 1410), "north": Vector2(596, 1100), "phase1": Vector2(520, 1270),
		"phase2": Vector2(520, 1270)},
}

var before := false
var failed := false


func _check(value: bool, detail: String) -> void:
	if not value:
		failed = true
		push_error("THREE_MAP_CHECK_FAILED: " + detail)
	else:
		print("CHECK_OK ", detail)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	before = args.has("before")
	_backup_save()
	if had_save and (not FileAccess.file_exists(SAVE_BACKUP) or FileAccess.get_sha256(SAVE_PATH) != FileAccess.get_sha256(SAVE_BACKUP)):
		push_error("Save backup unavailable")
		quit(1)
		return
	for key in MAPS:
		if args.is_empty() or before or args.has(key):
			await _capture_map(key)
	_restore_save()
	print("THREE_MAP_CAPTURE_FAILED" if failed else "THREE_MAP_CAPTURE_OK")
	quit(1 if failed else 0)


func _capture_map(key: String) -> void:
	var g := root.get_node("Global")
	g.reset_state()
	g.birch_intro_seen = true
	g.coast_intro_seen = true
	g.prologue_completed = true
	g.profession = "warrior"
	root.get_node("SaveGame").pending_player_data = {}
	if change_scene_to_file(MAPS[key]) != OK:
		failed = true
		return
	await scene_changed
	await create_timer(0.9).timeout
	var scene := current_scene
	var player := get_first_node_in_group("Player") as Node2D
	var hud := get_first_node_in_group("HUD")
	if player == null:
		failed = true
		return
	if hud != null and hud.get("dialog_active"):
		hud.call("close_dialog")
	var camera := player.get_node("Camera2D") as Camera2D
	camera.position_smoothing_enabled = false
	_hide_game_ui()
	var folder := "res://docs/visual/captures/three_maps/" + ("before/" if before else "after/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for shot in POINTS[key]:
		player.global_position = POINTS[key][shot]
		player.call("debug_set_health", 9999)
		camera.position = Vector2.ZERO
		match shot:
			"cache":
				var trail := scene.get_node("Objects/TrackingQuest")
				for step in 4:
					trail.call("_confirm_trace")
					if hud.get("dialog_active"):
						hud.call("close_dialog")
				_check(trail.get("cache") != null, "four tracks reveal the third supply")
			"bridge":
				_check(scene.get_node("Layers/BrokenBridge/Broken").visible, "broken bridge visible")
				camera.position.y = 51
			"repaired":
				camera.position.y = 51
				var bridge := scene.get_node("Layers/BrokenBridge")
				for pickup in get_nodes_in_group("Pickups"):
					if pickup.get("item_id") == "material":
						pickup.call("collect")
				_check(g.inventory.get("material", 0) == 3, "three material pickups")
				for stage in 3:
					bridge.call("_start_channel")
					bridge.call("_complete_stage")
				await create_timer(3.0).timeout
				_check(g.bridge_repaired and bridge.get_node("Repaired").visible and not scene.get_node("BossFog").visible, "bridge restored and fog dissipated")
			"moir":
				scene.get_node("Layers/Boss").set_physics_process(false)
				camera.position = Vector2(28, -52)
				await create_timer(1.6).timeout
				_hide_game_ui()
			"wreck":
				camera.position.y = -48
			"lamp_off", "lamp_on":
				camera.position.y = -52
				if shot == "lamp_on":
					g.coast_lighthouse_lit = true
					g.coast_lens_found = true
					scene.call("_apply_progress_visuals")
			"cave":
				for id in ["cave", "cliff", "wreck"]:
					var mirror: Node = scene.get("mirrors")[id]
					var facing: int = mirror.get("facing")
					scene.call("_rotate_mirror", id)
					_check(mirror.get("facing") == facing, "guard locks " + id)
					scene.call("_on_mirror_guard_died", id)
					for turn in 4:
						scene.call("_rotate_mirror", id)
						if mirror.get("aligned"):
							break
				_check(g.coast_beam_aligned and not scene.get("tide_gate_open"), "three mirrors aligned; gate still locked")
			"gate":
				scene.call("_pick_tide_key")
				_check(not g.coast_tide_key, "key guarded")
				scene.call("_on_tide_guardian_died")
				await create_timer(0.6).timeout
			"open":
				scene.call("_pick_tide_key")
				await create_timer(0.65).timeout
				_check(scene.get("tide_gate_open") and not scene.get("gate_visual").visible, "gate open after key")
			"tide":
				scene.call("start_boss_tide")
				await create_timer(0.7).timeout
			"south":
				var valos := scene.get_node("Layers/Boss")
				valos.call("_activate")
				_hide_game_ui()
				valos.set_physics_process(false)
				valos.position = Vector2(520, 1340)
				_check(valos.get("quest_phase") == 1, "Valos phase 1")
				_check(scene.get_node("Layers").find_children("*", "StaticBody2D", true, false).size() == 80, "72 island edges and 8 covers")
				camera.position.y = -105
			"phase1":
				var boss := scene.get_node("Layers/Boss") as Node2D
				boss.position = Vector2(520, 1245)
				player.global_position = Vector2(490, 1282)
				camera.position = Vector2(30, -72)
			"phase2":
				player.global_position = Vector2(490, 1282)
				camera.position = Vector2(30, -72)
				var boss := scene.get_node("Layers/Boss")
				boss.call("_set_airborne", false)
				boss.call("take_damage", 500)
				boss.call("take_damage", 500)
				boss.call("_physics_process", 0.0)
				await create_timer(1.35).timeout
				_check(scene.get("phase2_visual") and boss.get("quest_phase") == 2, "two first-phase bars trigger ignition")
				if not before:
					_check(scene.get_node("Layers/Fissures").modulate.a >= 0.99, "fissure fade completed")
		if shot in ["ska", "tide"]:
			camera.position = Vector2(50, -50)
		if shot == "moir":
			camera.position = Vector2(28, -85)
		await create_timer(0.14).timeout
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var status := image.save_png(folder + key + "_" + shot + ".png")
		failed = failed or status != OK or image.get_size() != Vector2i(1920, 1080)
		print("SHOT ", key, "_", shot, " ", image.get_size(), " ", error_string(status))
		if shot in ["phase1", "phase2"]:
			var begin := Time.get_ticks_usec()
			var frames := Engine.get_process_frames()
			while Time.get_ticks_usec() - begin < 2_000_000:
				await process_frame
			var fps := 1e6 * (Engine.get_process_frames() - frames) / (Time.get_ticks_usec() - begin)
			print("ISLAND_FPS ", shot, " ", snappedf(fps, 0.1))
	# Check the normal follow camera with the gameplay HUD, independently of the art shots.
	camera.position = Vector2.ZERO
	hud.visible = true
	if key == "island":
		scene.get_node("Layers/Boss").call("_show_ui")
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var hud_image := root.get_texture().get_image()
	var hud_status := hud_image.save_png(folder + key + "_hud.png")
	failed = failed or hud_status != OK
	print("HUD ", key, " ", error_string(hud_status))
