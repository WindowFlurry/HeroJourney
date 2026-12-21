extends SceneTree

# 三关氛围性能探针（非 headless，1920x1080）：
# 同一组固定机位采样平均/最低 FPS，并打印灯数 / 遮挡体 / 粒子 / 绘制调用。
# 用法：
#   Godot_v4.7.2-stable_win64.exe --path . --resolution 1920x1080 --script res://tests/visual/atmosphere_perf.gd

const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://atmosphere_perf_save_backup.json"

const TARGETS := [
	{"key": "birch", "scene": "res://scenes/maps/birch_woodland_overworld.tscn",
		"points": [Vector2(88, -80), Vector2(300, 350), Vector2(466, 1122), Vector2(520, 1400)]},
	{"key": "abbey", "scene": "res://scenes/maps/oathbreak_abbey_overworld.tscn",
		"points": [Vector2(888, 1270), Vector2(888, 850), Vector2(1440, 700), Vector2(-160, 900), Vector2(888, 230)]},
	{"key": "coast", "scene": "res://scenes/maps/red_ash_coast_overworld.tscn",
		"points": [Vector2(240, 1500), Vector2(760, 830), Vector2(950, 1430), Vector2(900, 320), Vector2(2030, 700)]},
]

const SETTLE_SECONDS := 0.7
const SAMPLE_SECONDS := 2.0
const MIN_TARGET_FPS := 60.0
const MAX_LEVEL_DELTA := 0.10

var had_save := false
var level_average := {}
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	for target in TARGETS:
		await _probe_level(target)
	_restore_save()
	if failures.is_empty():
		print("ATMOSPHERE_PERF_OK")
	else:
		for failure in failures:
			push_error("ATMOSPHERE_PERF_FAIL: " + failure)
		print("ATMOSPHERE_PERF_FAILED count=%d" % failures.size())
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


func _probe_level(target: Dictionary) -> void:
	var key: String = target["key"]
	var path: String = target["scene"]
	_prepare()
	var err := change_scene_to_file(path)
	if err != OK:
		failures.append("%s: cannot load scene" % key)
		return
	for i in 240:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			break
	for i in 6:
		await physics_frame
	await create_timer(0.4).timeout
	var counts := _collect_counts(current_scene)
	var player := get_first_node_in_group("Player") as Node2D
	var fps_values: Array[float] = []
	var min_values: Array[float] = []
	var index := 0
	for point in target["points"]:
		if player != null:
			player.global_position = point
			if player.has_method("debug_set_health"):
				player.call("debug_set_health", 9999)
		await create_timer(SETTLE_SECONDS).timeout
		var t0 := Time.get_ticks_usec()
		var f0 := Engine.get_process_frames()
		var worst := 9999.0
		var end_us := t0 + int(SAMPLE_SECONDS * 1_000_000.0)
		while Time.get_ticks_usec() < end_us:
			await process_frame
			var inst := Engine.get_frames_per_second()
			if inst > 0.0:
				worst = minf(worst, inst)
		var dt := float(Time.get_ticks_usec() - t0) / 1_000_000.0
		var avg := float(Engine.get_process_frames() - f0) / maxf(dt, 0.001)
		fps_values.append(avg)
		min_values.append(worst)
		var draw_calls := _draw_calls()
		print("PERF_POINT %s[%d] pos=%s avg=%.1f min=%.1f draw=%d lights=%d occluders=%d particles=%d/%d" % [
			key, index, str(point), avg, worst, draw_calls,
			int(counts["lights"]), int(counts["occluders"]),
			int(counts["particle_systems"]), int(counts["particle_total"]),
		])
		index += 1
	var sum := 0.0
	var worst_all := 9999.0
	for v in fps_values:
		sum += v
	for v in min_values:
		worst_all = minf(worst_all, v)
	var average := sum / maxf(float(fps_values.size()), 1.0)
	level_average[key] = average
	print("PERF_LEVEL %s avg=%.1f worst=%.1f lights=%d(level=%d,shadow=%d,boss=%d) occluders=%d particles=%d/%d crows=%d" % [
		key, average, worst_all, int(counts["lights"]), int(counts["level_lights"]),
		int(counts["shadow_lights"]), int(counts["boss_lights"]), int(counts["occluders"]),
		int(counts["particle_systems"]), int(counts["particle_total"]), int(counts["crows"]),
	])
	if average < MIN_TARGET_FPS:
		failures.append("%s avg fps below %.0f (got %.1f)" % [key, MIN_TARGET_FPS, average])
	# 与白桦基准均值相差不超过 10%。
	if level_average.has("birch"):
		var base: float = float(level_average["birch"])
		if base > 0.0 and absf(average - base) / base > MAX_LEVEL_DELTA:
			print("PERF_NOTE %s avg %.1f vs birch %.1f delta=%.1f%% (target <= %.0f%%)" % [
				key, average, base, absf(average - base) / base * 100.0, MAX_LEVEL_DELTA * 100.0,
			])


func _collect_counts(root_node: Node) -> Dictionary:
	var result := {
		"lights": 0, "level_lights": 0, "shadow_lights": 0, "boss_lights": 0,
		"occluders": 0, "particle_systems": 0, "particle_total": 0, "crows": 0,
	}
	if root_node == null:
		return result
	for node in root_node.find_children("*", "", true, false):
		if node is Light2D:
			result["lights"] += 1
			if _under_named(node, root_node, "BossVisuals"):
				result["boss_lights"] += 1
			else:
				result["level_lights"] += 1
				if (node as Light2D).shadow_enabled:
					result["shadow_lights"] += 1
		if node is LightOccluder2D:
			result["occluders"] += 1
		if node is GPUParticles2D and _under_named(node, root_node, "Visuals"):
			result["particle_systems"] += 1
			result["particle_total"] += (node as GPUParticles2D).amount
		var script: Script = node.get_script() as Script
		if script != null and script.resource_path.ends_with("crow.gd"):
			result["crows"] += 1
	return result


func _under_named(node: Node, stop_at: Node, name_to_find: String) -> bool:
	var cur := node.get_parent()
	while cur != null and cur != stop_at:
		if cur.name == name_to_find:
			return true
		cur = cur.get_parent()
	return false


func _draw_calls() -> int:
	if RenderingServer.has_method("get_rendering_info"):
		var info = RenderingServer.call("get_rendering_info", RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		return int(info)
	return -1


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
