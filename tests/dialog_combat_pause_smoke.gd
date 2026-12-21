extends SceneTree

# 对话框战斗暂停冒烟测试：
# 1. 关卡 HUD（白桦林地）与序章 HUD（赤烬海岸）打开对话框时暂停场景树；
#    怪物前摇、弹道、受伤全部冻结，关闭后恢复。
# 2. 多页/排队对话框期间保持暂停，最后一段结束后才恢复。
# 3. 对话框期间 HUD 自身仍可输入（PROCESS_MODE_ALWAYS）。

const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://dialog_combat_pause_smoke_backup.json"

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
	await _test_level_hud()
	await _test_prologue_hud()
	_finish()


func _finish(reason: String = "") -> void:
	if finished:
		return
	finished = true
	if not reason.is_empty():
		failures.append(reason)
	_restore_save()
	if failures.is_empty():
		print("DIALOG_COMBAT_PAUSE_SMOKE_OK")
	else:
		for failure in failures:
			push_error("DIALOG_PAUSE_FAIL: " + failure)
		print("DIALOG_COMBAT_PAUSE_SMOKE_FAILED count=%d" % failures.size())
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
	paused = false


func _load_scene(path: String) -> bool:
	var err := change_scene_to_file(path)
	_check(err == OK, "scene can load: %s" % path)
	if err != OK:
		return false
	var loaded := false
	for i in 240:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			loaded = true
			break
	_check(loaded, "scene loaded: %s" % path)
	if not loaded:
		return false
	for i in 8:
		await physics_frame
	await _dismiss_dialogs()
	await create_timer(0.2).timeout
	return true


func _test_level_hud() -> void:
	_prepare()
	if not await _load_scene("res://scenes/maps/birch_woodland_overworld.tscn"):
		return
	var hud := get_first_node_in_group("HUD")
	var player := get_first_node_in_group("Player") as Node2D
	_check(hud != null, "birch: HUD exists")
	_check(player != null, "birch: player exists")
	if hud == null or player == null:
		return
	_check(not paused, "birch: unpaused after intro dialog dismissed")
	_check(hud.has_method("close_dialog"), "birch: level HUD exposes close_dialog")
	_check((hud as CanvasLayer).process_mode == Node.PROCESS_MODE_ALWAYS, "birch: HUD processes while paused")

	# 多页对话框：翻页期间保持暂停，最后一段结束才恢复。
	var long_text := "第一段足够长的测试文本。".repeat(12)
	hud.call("show_dialog", "测试", long_text)
	_check(paused and bool(hud.get("dialog_active")), "birch: long dialog pauses tree")
	var guard := 0
	while bool(hud.get("dialog_active")) and guard < 20:
		guard += 1
		var pages: Array = hud.get("dialog_pages")
		var was_final := int(hud.get("dialog_page")) >= pages.size() - 1
		hud.call("close_dialog")
		await process_frame
		if not was_final:
			_check(paused, "birch: still paused on dialog page %d" % guard)
	_check(not bool(hud.get("dialog_active")) and not paused, "birch: multi-page dialog resumes after last page")

	# 战斗冻结：主动让近战怪进入前摇，同时放出一枚敌方弹道。
	player.call("debug_set_health", 40)
	player.set("invulnerable_timer", 0.0)
	var spot := Vector2(740, 800)
	player.global_position = spot + Vector2(0, 10)
	var objects := current_scene.get_node_or_null("Objects")
	if objects == null:
		objects = current_scene
	var enemy_scene := load("res://scenes/enemy/enemy.tscn") as PackedScene
	var enemy := enemy_scene.instantiate()
	enemy.set("enemy_type", 0)
	enemy.set("region_tier", 1)
	enemy.set("aggro_timer", 5.0)
	enemy.position = spot
	objects.add_child(enemy)
	enemy.global_position = spot
	await physics_frame
	enemy.call("_start_windup", "melee")
	await physics_frame
	var projectile_scene := load("res://scenes/enemy/projectile.tscn") as PackedScene
	var projectile := projectile_scene.instantiate()
	objects.add_child(projectile)
	projectile.global_position = spot + Vector2(90, -40)
	projectile.call("setup", Vector2.UP, 80.0, 1)
	await physics_frame
	var windup_before := float(enemy.get("windup_time"))
	_check(windup_before > 0.05, "birch: enemy windup active before dialog")
	var enemy_pos_before: Vector2 = enemy.global_position
	var proj_pos_before: Vector2 = projectile.global_position
	var health_before := int(player.get("health"))

	hud.call("show_dialog", "暂停测试", "对话期间怪物不应行动。")
	await process_frame
	_check(paused, "birch: dialog pauses tree")
	_check(bool(hud.get("dialog_active")), "birch: dialog active")
	_check(bool(player.get("input_locked")), "birch: player locked")
	await create_timer(0.6, true).timeout

	_check(is_instance_valid(enemy) and absf(float(enemy.get("windup_time")) - windup_before) < 0.001, "birch: enemy windup frozen during dialog (%.3f -> %.3f)" % [windup_before, float(enemy.get("windup_time")) if is_instance_valid(enemy) else -1.0])
	_check(is_instance_valid(enemy) and enemy.global_position.distance_to(enemy_pos_before) < 0.001, "birch: enemy position frozen during dialog")
	_check(is_instance_valid(projectile) and projectile.global_position.distance_to(proj_pos_before) < 0.001, "birch: projectile frozen during dialog")
	_check(int(player.get("health")) == health_before and float(player.get("invulnerable_timer")) <= 0.0, "birch: no damage attempt during dialog")

	hud.call("close_dialog")
	await process_frame
	_check(not paused and not bool(hud.get("dialog_active")), "birch: dialog closes and resumes tree")
	await create_timer(0.7).timeout
	_check(is_instance_valid(enemy) and float(enemy.get("windup_time")) < windup_before - 0.1, "birch: enemy windup resumes after dialog (%.3f -> %.3f)" % [windup_before, float(enemy.get("windup_time")) if is_instance_valid(enemy) else -1.0])
	_check(is_instance_valid(enemy) and float(enemy.get("windup_time")) <= 0.0, "birch: enemy attack executed after dialog")
	_check(is_instance_valid(projectile) and projectile.global_position.distance_to(proj_pos_before) > 1.0, "birch: projectile resumes after dialog")


func _test_prologue_hud() -> void:
	_prepare()
	if not await _load_scene("res://scenes/maps/red_ash_coast_overworld.tscn"):
		return
	var hud := get_first_node_in_group("HUD")
	var player := get_first_node_in_group("Player") as Node2D
	_check(hud != null, "coast: HUD exists")
	_check(player != null, "coast: player exists")
	if hud == null or player == null:
		return
	_check(not paused, "coast: unpaused after intro dialog dismissed")
	_check((hud as CanvasLayer).process_mode == Node.PROCESS_MODE_ALWAYS, "coast: HUD processes while paused")

	# 排队对话框：关闭第一段后仍暂停，最后一段结束才恢复。
	hud.call("show_dialog", "甲", "第一段。")
	hud.call("show_dialog", "乙", "第二段。")
	await process_frame
	_check(paused and bool(hud.get("dialog_active")), "coast: queued dialog pauses tree")
	hud.call("close_dialog")
	await process_frame
	_check(bool(hud.get("dialog_active")) and paused, "coast: stays paused while queued dialog remains")
	hud.call("close_dialog")
	await process_frame
	_check(not bool(hud.get("dialog_active")) and not paused, "coast: resumes after queued dialog finishes")

	# 战斗冻结：主动让海岸怪进入攻击前摇。
	player.call("debug_set_health", 40)
	player.set("invulnerable_timer", 0.0)
	var spot := Vector2(430, 1500)
	player.global_position = spot + Vector2(0, 10)
	var objects := current_scene.get_node_or_null("Objects")
	if objects == null:
		objects = current_scene
	var enemy_scene := load("res://scenes/coast/coast_enemy.tscn") as PackedScene
	var enemy := enemy_scene.instantiate()
	enemy.call("configure", "gamehound")
	enemy.position = spot
	objects.add_child(enemy)
	enemy.global_position = spot
	await physics_frame
	enemy.call("_start_attack")
	await physics_frame
	var windup_before := float(enemy.get("attack_windup"))
	_check(windup_before > 0.05, "coast: coast enemy windup active before dialog")
	var enemy_pos_before: Vector2 = enemy.global_position
	var health_before := int(player.get("health"))

	hud.call("show_dialog", "迷途的朝圣者", "对话期间敌人也应当停下。")
	await process_frame
	_check(paused and bool(hud.get("dialog_active")), "coast: dialog pauses tree")
	await create_timer(0.6, true).timeout
	_check(is_instance_valid(enemy) and absf(float(enemy.get("attack_windup")) - windup_before) < 0.001, "coast: coast enemy windup frozen during dialog")
	_check(is_instance_valid(enemy) and enemy.global_position.distance_to(enemy_pos_before) < 0.001, "coast: coast enemy position frozen during dialog")
	_check(int(player.get("health")) == health_before and float(player.get("invulnerable_timer")) <= 0.0, "coast: no damage attempt during dialog")

	hud.call("close_dialog")
	await process_frame
	_check(not paused and not bool(hud.get("dialog_active")), "coast: dialog closes and resumes tree")
	await create_timer(0.7).timeout
	_check(is_instance_valid(enemy) and float(enemy.get("attack_windup")) < windup_before - 0.1, "coast: coast enemy windup resumes after dialog (%.3f -> %.3f)" % [windup_before, float(enemy.get("attack_windup")) if is_instance_valid(enemy) else -1.0])
	_check(is_instance_valid(enemy) and float(enemy.get("attack_windup")) <= 0.0, "coast: coast enemy attack executed after dialog")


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
		source = null
		target = null
		if FileAccess.file_exists(SAVE_BACKUP):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
	else:
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		if FileAccess.file_exists(SAVE_BACKUP):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
