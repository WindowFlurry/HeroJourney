extends SceneTree

# 三关氛围统一冒烟测试：白桦林地（基准）/ 失誓修道院 / 赤烬海岸。
# 核对：统一 Mood+后期、常态 4 盏 Light2D（1 投影）、遮挡体 ≤20、
# Visuals 下 5 套粒子共 66 个、4 只乌鸦、2 层环境音、GlobalFog。

const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://three_level_atmosphere_smoke_backup.json"

const TARGETS := [
	{"key": "birch", "scene": "res://scenes/maps/birch_woodland_overworld.tscn", "region": "birch", "boss_visuals": true, "crows": 4},
	{"key": "abbey", "scene": "res://scenes/maps/oathbreak_abbey_overworld.tscn", "region": "abbey", "boss_visuals": false, "crows": 0},
	{"key": "coast", "scene": "res://scenes/maps/red_ash_coast_overworld.tscn", "region": "coast", "boss_visuals": false, "crows": 4},
]

var failures: Array[String] = []
var had_save := false
var finished := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	create_timer(180.0).timeout.connect(func() -> void:
		_finish("timeout after 180s")
	)
	for target in TARGETS:
		await _test_level(target)
	_finish()


func _finish(reason: String = "") -> void:
	if finished:
		return
	finished = true
	if not reason.is_empty():
		failures.append(reason)
	_restore_save()
	if failures.is_empty():
		print("THREE_LEVEL_ATMOSPHERE_SMOKE_OK")
	else:
		for failure in failures:
			push_error("ATMOSPHERE_SMOKE_FAIL: " + failure)
		print("THREE_LEVEL_ATMOSPHERE_SMOKE_FAILED count=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _prepare() -> void:
	var g := root.get_node_or_null("Global")
	if g == null:
		return
	g.reset_state()
	g.prologue_intro_seen = true
	g.white_deer_intro_seen = true
	g.coast_intro_seen = true
	g.birch_intro_seen = true
	g.sea_route_intro_seen = true
	g.sacred_valley_intro_seen = true
	g.profession = "warrior"
	g.prologue_completed = true
	g.prologue_travel = false
	g.prologue_scene_spawn = ""
	g.town_return_pending = false
	root.get_node("SaveGame").pending_player_data = {}


func _test_level(target: Dictionary) -> void:
	var key: String = target["key"]
	var path: String = target["scene"]
	_prepare()
	var err := change_scene_to_file(path)
	_check(err == OK, "%s: scene can load" % key)
	if err != OK:
		return
	var loaded := false
	for i in 180:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			loaded = true
			break
	_check(loaded, "%s: scene loaded" % key)
	if not loaded:
		return
	for i in 6:
		await physics_frame
	await _dismiss_dialogs()
	await create_timer(0.35).timeout

	var root_node := current_scene
	# ---- Mood / 后期 / CanvasModulate ----
	var mood := root_node.get_node_or_null("Mood")
	var post: CanvasLayer = null
	_check(mood != null, "%s: has Mood node" % key)
	if mood != null:
		var canvas: CanvasModulate = mood.get("canvas_modulate")
		_check(canvas != null, "%s: Mood creates CanvasModulate" % key)
		var sun: DirectionalLight2D = mood.get("sun")
		var fill: PointLight2D = mood.get("fill_light")
		_check(sun != null and not sun.shadow_enabled, "%s: Mood key light has shadows off" % key)
		_check(fill != null and not fill.shadow_enabled, "%s: Mood fill light has shadows off" % key)
		post = mood.get("_post_layer") as CanvasLayer
		_check(post != null and post.layer == 1, "%s: Mood post layer exists at layer 1" % key)
		if post != null:
			var grade_rect := post.get_node_or_null("GradeRect") as ColorRect
			_check(grade_rect != null, "%s: GradeRect exists" % key)
			if grade_rect != null and grade_rect.material is ShaderMaterial:
				var shader := (grade_rect.material as ShaderMaterial).shader
				_check(shader != null and shader.resource_path.ends_with("grade.gdshader"), "%s: post uses grade.gdshader" % key)
		_check(str(mood.get("region")) == str(target["region"]), "%s: Mood region = %s" % [key, str(target["region"])])

	var canvas_count := 0
	var fog: CanvasLayer = root_node.get_node_or_null("GlobalFog")
	_check(fog != null and fog.layer == 1, "%s: GlobalFog overlay exists" % key)
	if fog != null:
		_check(fog.get_node_or_null("Overlay") is ColorRect, "%s: GlobalFog has Overlay ColorRect" % key)

	# ---- 统计节点 ----
	var level_lights := 0
	var level_points := 0
	var level_directionals := 0
	var level_shadows := 0
	var all_lights := 0
	var boss_lights := 0
	var occluders := 0
	var visual_particles := 0
	var visual_particle_total := 0
	var particles_local_ok := true
	var crows := 0
	for node in root_node.find_children("*", "", true, false):
		if node is CanvasModulate:
			canvas_count += 1
		if node is Light2D:
			all_lights += 1
			if _under_named(node, root_node, "BossVisuals"):
				boss_lights += 1
			else:
				level_lights += 1
				if node is PointLight2D:
					level_points += 1
				elif node is DirectionalLight2D:
					level_directionals += 1
				if (node as Light2D).shadow_enabled:
					level_shadows += 1
		if node is LightOccluder2D:
			occluders += 1
		if node is GPUParticles2D and _under_named(node, root_node, "Visuals"):
			visual_particles += 1
			visual_particle_total += (node as GPUParticles2D).amount
			if (node as GPUParticles2D).local_coords:
				particles_local_ok = false
		var script: Script = node.get_script() as Script
		if script != null and script.resource_path.ends_with("crow.gd"):
			crows += 1

	_check(canvas_count == 1, "%s: exactly one CanvasModulate (got %d)" % [key, canvas_count])
	_check(level_lights == 4, "%s: 4 normal Light2D (got %d)" % [key, level_lights])
	_check(level_points == 3, "%s: 3 normal PointLight2D (got %d)" % [key, level_points])
	_check(level_directionals == 1, "%s: 1 normal DirectionalLight2D (got %d)" % [key, level_directionals])
	_check(level_shadows == 1, "%s: exactly 1 shadow-casting local light (got %d)" % [key, level_shadows])
	if bool(target["boss_visuals"]):
		_check(boss_lights == 2, "%s: BossVisuals keeps its 2 extra lights (got %d)" % [key, boss_lights])
	else:
		_check(all_lights == 4, "%s: no extra lights beyond the 4 (got %d)" % [key, all_lights])
	_check(occluders <= 20, "%s: occluders <= 20 (got %d)" % [key, occluders])
	_check(occluders >= 2, "%s: occluders created (got %d)" % [key, occluders])
	_check(visual_particles == 5, "%s: 5 GPUParticles2D under Visuals (got %d)" % [key, visual_particles])
	_check(visual_particle_total == 66, "%s: 66 particles total under Visuals (got %d)" % [key, visual_particle_total])
	_check(particles_local_ok, "%s: particles use local_coords=false" % key)
	_check(crows == int(target["crows"]), "%s: %d reactive crows (got %d)" % [key, int(target["crows"]), crows])

	# ---- 环境音 ----
	var ambience := root_node.get_node_or_null("Ambience")
	_check(ambience != null, "%s: has Ambience node" % key)
	if ambience != null:
		_check(str(ambience.get("region")) == str(target["region"]), "%s: ambience region = %s" % [key, str(target["region"])])
		var players: Dictionary = ambience.get("_players")
		_check(players != null and players.size() == 2, "%s: 2 ambience layers playing" % key)
		var cfg: Dictionary = ambience.get("_config")
		_check(not cfg.is_empty(), "%s: ambience region config loaded" % key)

	# ---- HUD 在后期层之上 ----
	var hud := get_first_node_in_group("HUD")
	_check(hud != null, "%s: HUD exists" % key)
	if hud != null and post != null:
		_check(int((hud as CanvasLayer).layer) > post.layer, "%s: HUD draws above post layer" % key)
	print("ATMOSPHERE_LEVEL_OK %s lights=%d(level=%d,shadow=%d,boss=%d) occluders=%d particles=%d/%d crows=%d" % [
		key, all_lights, level_lights, level_shadows, boss_lights, occluders, visual_particles, visual_particle_total, crows,
	])


func _under_named(node: Node, stop_at: Node, name_to_find: String) -> bool:
	var cur := node.get_parent()
	while cur != null and cur != stop_at:
		if cur.name == name_to_find:
			return true
		cur = cur.get_parent()
	return false


func _dismiss_dialogs() -> void:
	for i in 12:
		var hud := get_first_node_in_group("HUD")
		if hud == null:
			return
		if not bool(hud.get("dialog_active")):
			return
		if hud.has_method("close_dialog"):
			hud.call("close_dialog")
		await process_frame
		await process_frame


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)


func _backup_save() -> void:
	had_save = FileAccess.file_exists(SAVE_PATH)
	if not had_save:
		return
	var source := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var target := FileAccess.open(SAVE_BACKUP, FileAccess.WRITE)
	if source != null and target != null:
		target.store_buffer(source.get_buffer(source.get_length()))


func _restore_save() -> void:
	if had_save and FileAccess.file_exists(SAVE_BACKUP):
		var source := FileAccess.open(SAVE_BACKUP, FileAccess.READ)
		var target := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if source != null and target != null:
			target.store_buffer(source.get_buffer(source.get_length()))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
	else:
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		if FileAccess.file_exists(SAVE_BACKUP):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
