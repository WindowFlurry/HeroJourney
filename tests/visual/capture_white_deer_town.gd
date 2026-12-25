extends "res://tests/visual/capture_scene.gd"

const MAP := "res://scenes/maps/white_deer_town_overworld.tscn"
# Design board views use fixed framing; the remaining shots use the gameplay camera.
const VIEWS := {
	"inn": [184, 204, 240, 151], "square": [445, 362, 467, 258],
	"guild": [721, 181, 720, 135], "market": [213, 456, 240, 398],
	"quay": [710, 438, 720, 395], "south": [470, 462, 510, 405],
	"west": [86, 300], "north": [470, 42], "east": [870, 300],
	"behind": [470, 263], "guild_hud": [725, 178], "forge_hud": [735, 424],
	"dock_hud": [860, 449], "square_hud": [470, 344], "south_hud": [470, 506],
}

var failed := false


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("isolated") and not OS.get_user_data_dir().contains("HeroTownCapture"):
		push_error("Isolated user data directory required")
		quit(1)
		return
	var folder := "res://docs/visual/captures/white_deer/" + ("before/" if args.has("before") else "after/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	_backup_save()
	if had_save and FileAccess.get_sha256(SAVE_PATH) != FileAccess.get_sha256(SAVE_BACKUP):
		quit(1)
		return
	var g := root.get_node("Global")
	g.reset_state()
	g.white_deer_intro_seen = true
	g.prologue_completed = true
	g.guild_registered = true
	g.profession = "warrior"
	root.get_node("SaveGame").pending_player_data = {}
	if change_scene_to_file(MAP) != OK:
		_restore_save()
		quit(1)
		return
	await scene_changed
	await create_timer(0.8).timeout
	var player := current_scene.get_node("Player") as Node2D
	var camera := player.get_node("Camera2D") as Camera2D
	var hud := current_scene.get_node("HUD") as CanvasLayer
	var skills := player.find_child("SkillHUD", true, false) as CanvasLayer
	var minimap := root.get_node("MinimapController/MinimapLayer") as CanvasLayer
	var original_position := camera.position
	var lights := current_scene.find_children("*", "Light2D", true, false).size()
	var visuals := current_scene.get_node("WhiteDeerVisuals")
	var statue := visuals.get_node("WhiteDeerStatue") as Sprite2D
	var expected_prompts := {"guild_hud": "进入冒险者公会", "forge_hud": "誓火锻魂", "dock_hud": "码头未开放", "south_hud": "白桦林地"}
	var count := 0
	for kind in ["GPUParticles2D", "CPUParticles2D"]:
		for fx in current_scene.find_children("*", kind, true, false):
			if fx.emitting:
				count += fx.amount
	print("TOWN lights=", lights, " particles=", count)
	failed = lights > 8 or count > 300
	for shot in VIEWS:
		var v: Array = VIEWS[shot]
		player.global_position = Vector2(v[0], v[1])
		camera.position = Vector2(v[2], v[3]) - player.global_position if v.size() == 4 else original_position
		hud.visible = shot.ends_with("_hud")
		minimap.visible = hud.visible
		if skills != null:
			skills.visible = hud.visible
		await create_timer(0.32).timeout
		if shot in ["square", "quay"]:
			var start := Time.get_ticks_usec()
			var frames := Engine.get_process_frames()
			while Time.get_ticks_usec() - start < 1_500_000:
				await process_frame
			print(shot, " FPS=", snappedf(1e6 * (Engine.get_process_frames() - frames) / (Time.get_ticks_usec() - start), 0.1))
		if hud.visible:
			var prompt := hud.get("interaction_label") as Label
			print(shot, " prompt=", prompt.text if prompt.visible else "-")
			if expected_prompts.has(shot) and (not prompt.visible or not prompt.text.contains(expected_prompts[shot])):
				failed = true
		if not args.has("before") and shot in ["behind", "square_hud"]:
			print(shot, " statue opacity=", statue.self_modulate.a)
			if (shot == "behind") != (statue.self_modulate.a < 0.5):
				failed = true
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var status := image.save_png(folder + shot + ".png")
		failed = failed or status != OK or image.get_size() != Vector2i(1920, 1080)
	_restore_save()
	print("TOWN_CAPTURE_FAILED" if failed else "TOWN_CAPTURE_OK ", folder, VIEWS.size())
	quit(1 if failed else 0)
