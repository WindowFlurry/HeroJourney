extends SceneTree

const GATE := "res://scenes/prologue/east_gate.tscn"
const ROAD := "res://scenes/maps/route_110_overworld.tscn"
var folder: String
var failed := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# Winning the gate fight writes a save. Never run this against the live profile.
	if not OS.get_user_data_dir().contains("HeroGateCapture"):
		push_error("Use a dedicated HeroGateCapture user data directory")
		quit(1)
		return
	var before := OS.get_cmdline_user_args().has("before")
	folder = "res://docs/visual/captures/gate_110/" + ("before/" if before else "after/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var g := root.get_node("Global")
	g.reset_state()
	g.gareth_talked = true
	g.profession = "warrior"
	g.tutorial_weapon_skill_done = true
	g.prologue_chest_opened = true
	if change_scene_to_file(GATE) != OK:
		quit(1)
		return
	await scene_changed
	var player := current_scene.get_node("Objects/Player") as Node2D
	var camera := player.get_node("Camera2D") as Camera2D
	var barrier := current_scene.get_node("Objects/GateBody/CollisionShape2D") as CollisionShape2D
	var gate := current_scene.get_node("Objects/EastGateVisuals/EastGateGate") as Sprite2D
	await _shot("return", player, Vector2(105, 180))
	player.position = Vector2(394, 181)
	await create_timer(1.8).timeout
	for wave in [1, 2]:
		var enemies := get_nodes_in_group("PrologueCombatant")
		print("WAVE ", wave, " count=", enemies.size())
		if enemies.size() != 3 or barrier.disabled or not gate.visible:
			failed = true
		await _shot("wave%d" % wave, player, Vector2(394, 181), Vector2(532, 183))
		if wave == 1:
			await _budget("east_gate")
		for enemy in enemies:
			enemy.call("take_damage", 9999)
		await create_timer(1.04 if wave == 1 else 1.82).timeout
	if not barrier.disabled or not g.east_gate_cleared or (not before and gate.visible):
		failed = true
	await _shot("open", player, Vector2(614, 184), Vector2(532, 183))
	camera.position = Vector2.ZERO
	player.global_position = Vector2(672, 183)
	for i in 180:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == ROAD:
			break
	if current_scene == null or current_scene.scene_file_path != ROAD:
		push_error("Gate did not lead to route 110")
		quit(1)
		return
	await create_timer(0.5).timeout
	player = current_scene.get_node("Player") as Node2D
	print("ROAD spawn=", player.position)
	failed = failed or player.position.distance_to(Vector2(76, 300)) > 3.0
	await _shot("west", player, Vector2(76, 300))
	await _shot("stag", player, Vector2(310, 280), Vector2(315, 251))
	await _shot("bridge", player, Vector2(476, 300), Vector2(490, 268))
	await _budget("route_110")
	await _shot("camp", player, Vector2(657, 263), Vector2(720, 223))
	await _shot("town", player, Vector2(829, 300), Vector2(720, 304))
	await _shot("east_hud", player, Vector2(885, 300))
	await _shot("west_hud", player, Vector2(26, 300))
	print("GATE_ROAD_FAILED" if failed else "GATE_ROAD_OK")
	quit(1 if failed else 0)


func _shot(key: String, player: Node2D, point: Vector2, center := Vector2.INF) -> void:
	player.global_position = point
	var camera := player.get_node("Camera2D") as Camera2D
	camera.position = center - point if center != Vector2.INF else Vector2.ZERO
	var hud := current_scene.get_node("HUD") as CanvasLayer
	var skills := player.find_child("SkillHUD", true, false) as CanvasLayer
	hud.visible = key.ends_with("_hud")
	root.get_node("MinimapController/MinimapLayer").visible = hud.visible
	if skills:
		skills.visible = hud.visible
	await create_timer(1.5 if hud.visible else 0.22).timeout
	if hud.visible:
		var prompt: String = hud.get("interaction_label").text
		print(key, " prompt=", prompt)
		if not prompt.contains("前往白鹿镇" if key == "east_hud" else "前往灰杉村"):
			failed = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var status := img.save_png(folder + key + ".png")
	print(key, " ", img.get_size(), " ", error_string(status))
	failed = failed or status != OK or img.get_size() != Vector2i(1920, 1080)


func _budget(area: String) -> void:
	var lights := current_scene.find_children("*", "Light2D", true, false).size()
	var particles := 0
	for kind in ["GPUParticles2D", "CPUParticles2D"]:
		for fx in current_scene.find_children("*", kind, true, false):
			if fx.emitting:
				particles += fx.amount
	var start := Time.get_ticks_usec()
	var frames := Engine.get_process_frames()
	while Time.get_ticks_usec() - start < 1_500_000:
		await process_frame
	var fps := 1e6 * (Engine.get_process_frames() - frames) / (Time.get_ticks_usec() - start)
	print(area, " lights=", lights, " particles=", particles, " fps=", snappedf(fps, 0.1))
	failed = failed or lights > 8 or particles > 300
