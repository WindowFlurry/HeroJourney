extends "res://tests/visual/capture_scene.gd"

# The first four views follow the concept boards. The last follows the player with HUD.
const VIEWS := {
	120: [[470, 134, 477, 135], [391, 214, 325, 186], [454, 341, 398, 317], [467, 477, 487, 405], [470, 509]],
	130: [[467, 483, 480, 405], [460, 365, 448, 313], [340, 274, 305, 220], [472, 158, 470, 135], [470, 104]],
	140: [[121, 293, 240, 254], [295, 305, 305, 356], [595, 278, 580, 199], [837, 293, 720, 202], [928, 292]],
}

var failed := false


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("isolated") and not OS.get_user_data_dir().contains("HeroRoadCapture"):
		push_error("Isolated user data directory required")
		quit(1)
		return
	var folder := "res://docs/visual/captures/stage_roads/" + ("before/" if args.has("before") else "after/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	_backup_save()
	if had_save and FileAccess.get_sha256(SAVE_PATH) != FileAccess.get_sha256(SAVE_BACKUP):
		push_error("Cannot verify save backup")
		quit(1)
		return
	for id in VIEWS:
		if args.has("single") and not args.has(str(id)):
			continue
		await _capture_road(id, folder)
	_restore_save()
	print("ROAD_CAPTURE_FAILED" if failed else "ROAD_CAPTURE_OK")
	quit(1 if failed else 0)


func _capture_road(id: int, folder: String) -> void:
	var g := root.get_node("Global")
	g.reset_state()
	g.guild_registered = true
	g.prologue_completed = true
	g.profession = {120: "ranger", 130: "mage", 140: "warrior"}[id]
	root.get_node("SaveGame").pending_player_data = {}
	if change_scene_to_file("res://scenes/maps/route_%d_overworld.tscn" % id) != OK:
		failed = true
		return
	await scene_changed
	await create_timer(0.7).timeout
	var player := current_scene.get_node("Player") as Node2D
	var camera := player.get_node("Camera2D") as Camera2D
	camera.position_smoothing_enabled = false
	var hud := current_scene.get_node("HUD") as CanvasLayer
	var skills := player.find_child("SkillHUD", true, false) as CanvasLayer
	var minimap := root.get_node("MinimapController/MinimapLayer") as CanvasLayer
	var lights := current_scene.find_children("*", "Light2D", true, false).size()
	var particles := 0
	for kind in ["GPUParticles2D", "CPUParticles2D"]:
		for fx in current_scene.find_children("*", kind, true, false):
			if fx.emitting:
				particles += fx.amount
	print(id, " lights=", lights, " particles=", particles)
	failed = failed or lights > 8 or particles > 300
	for i in VIEWS[id].size():
		var v: Array = VIEWS[id][i]
		player.global_position = Vector2(v[0], v[1])
		player.call("debug_set_health", 9999)
		camera.position = Vector2(v[2], v[3]) - player.global_position if v.size() == 4 else Vector2.ZERO
		hud.visible = v.size() == 2
		minimap.visible = hud.visible
		if skills != null:
			skills.visible = hud.visible
		if hud.visible:
			await create_timer(3.6).timeout
		await create_timer(0.22).timeout
		if i == 2:
			var start := Time.get_ticks_usec()
			var frames := Engine.get_process_frames()
			while Time.get_ticks_usec() - start < 1_500_000:
				await process_frame
			var fps := 1e6 * (Engine.get_process_frames() - frames) / (Time.get_ticks_usec() - start)
			print(id, " fps=", snappedf(fps, 0.1))
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var name := "%d_%d.png" % [id, i + 1]
		var status := image.save_png(folder + name)
		failed = failed or status != OK or image.get_size() != Vector2i(1920, 1080)
		print(name, " ", image.get_size(), " ", error_string(status))
