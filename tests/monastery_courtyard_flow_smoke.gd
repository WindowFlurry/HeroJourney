extends SceneTree

# 修道院钟楼庭院 / 守钟流程冒烟测试：
# 1. 钟楼庭院面积约为原来一半，守钟完成前由闸门封锁，动画结束后才可进入。
# 2. 守钟开始后中央出现玩法说明，倒计时显示在顶部任务栏（旧左上角倒计时 UI 已删除）。
# 3. 严格顺序：守钟完成前守墓人 NPC 不出现，完成后才出现护送任务。

const SCENE_PATH := "res://scenes/maps/oathbreak_abbey_overworld.tscn"
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://monastery_courtyard_flow_smoke_backup.json"

var failures: Array[String] = []
var had_save := false
var finished := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	create_timer(90.0).timeout.connect(func() -> void:
		_finish("timeout after 90s")
	)
	await _test_flow()
	_finish()


func _finish(reason: String = "") -> void:
	if finished:
		return
	finished = true
	if not reason.is_empty():
		failures.append(reason)
	paused = false
	_restore_save()
	if failures.is_empty():
		print("MONASTERY_COURTYARD_FLOW_SMOKE_OK")
	else:
		for failure in failures:
			push_error("MONASTERY_COURTYARD_FAIL: " + failure)
		print("MONASTERY_COURTYARD_FLOW_SMOKE_FAILED count=%d" % failures.size())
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
	# 圣物室已解开；守钟楼尚未完成。
	g.monastery_chest_opened = true
	g.monastery_right_seal = false
	g.monastery_bell_solved = false
	g.monastery_escort_complete = false
	g.monastery_chapel_open = false
	root.get_node("SaveGame").pending_player_data = {}
	var qs := root.get_node_or_null("QuestSystem")
	if qs != null:
		qs.set("_last_announced_chapter", str(qs.call("current_chapter_id")))
	paused = false


func _load_scene() -> Node:
	var err := change_scene_to_file(SCENE_PATH)
	_check(err == OK, "monastery scene can load")
	if err != OK:
		return null
	var loaded := false
	for i in 180:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == SCENE_PATH:
			loaded = true
			break
	_check(loaded, "monastery scene loaded")
	if not loaded:
		return null
	for i in 8:
		await physics_frame
	await create_timer(0.25).timeout
	# 等开场地图标题横幅结束，避免后续守钟说明被排队。
	for i in 40:
		var hud := get_first_node_in_group("HUD")
		if hud == null or not bool(hud.get("_map_title_active")):
			break
		await create_timer(0.1).timeout
	return current_scene


func _test_flow() -> void:
	_prepare()
	var monastery := await _load_scene()
	if monastery == null:
		return
	var hud := get_first_node_in_group("HUD")
	var player := get_first_node_in_group("Player") as Node2D
	var objects := monastery.get("objects") as Node2D
	_check(hud != null, "HUD exists")
	_check(player != null, "player exists")
	_check(objects != null, "objects container exists")
	if hud == null or player == null or objects == null:
		return

	# ---- 庭院面积：约原来一半（608×800 → 608×384，约 48%） ----
	var constants: Dictionary = (monastery.get_script() as Script).get_script_constant_map()
	var courtyard_rect: Rect2 = constants.get("COURTYARD_RECT", Rect2())
	_check(courtyard_rect.size == Vector2(608, 384), "courtyard shrunk to 608x384 (got %s)" % str(courtyard_rect.size))
	var area_ratio := (courtyard_rect.size.x * courtyard_rect.size.y) / (608.0 * 800.0)
	_check(absf(area_ratio - 0.5) <= 0.1, "courtyard area is about half of original (ratio %.2f)" % area_ratio)

	# ---- 旧倒计时 UI 已删除 ----
	_check(monastery.get("bell_panel") == null and monastery.get("bell_label") == null, "old bell countdown UI removed")

	# ---- 守钟前：庭院闸门封锁，无法进入；守墓人 NPC 不出现 ----
	_check(not bool(monastery.get("courtyard_gate_open")), "courtyard gate initially closed")
	_check(not bool(monastery.get("courtyard_gate_opening")), "courtyard gate initially idle")
	var gate_root := monastery.get("courtyard_gate_root") as Node2D
	var gate_visual := monastery.get("courtyard_gate_visual") as Node2D
	_check(gate_root != null and gate_root.visible and gate_visual != null and gate_visual.visible, "courtyard gate visual is visible")
	_check(objects.get_node_or_null("EscortIlyne") == null, "escort NPC absent before bell defense")
	_check(not bool(root.get_node("Global").monastery_right_seal), "bell defense not yet completed")

	player.global_position = Vector2(1730, 670)
	for i in 2:
		await physics_frame
	var blocked = player.move_and_collide(Vector2(120.0, 0.0))
	_check(blocked != null, "closed gate blocks player from entering courtyard")
	_check(player.global_position.x < 1770.0, "player stays outside courtyard while gate closed (x=%.1f)" % player.global_position.x)

	# ---- 敲响三钟：屏幕中央玩法说明 + 任务栏倒计时 ----
	player.global_position = Vector2(1440, 650)
	player.call("debug_set_health", 100)
	await physics_frame
	monastery.call("_ring_bell", 1)
	monastery.call("_ring_bell", 0)
	monastery.call("_ring_bell", 2)
	await process_frame
	await process_frame
	_check(bool(monastery.get("bell_defense_active")), "bell defense starts after correct bell order")
	_check(bool(root.get_node("Global").monastery_right_seal) == false, "right seal not granted before 35s defense completes")
	_check(objects.get_node_or_null("EscortIlyne") == null, "escort NPC still absent during bell defense")

	var banner_label := hud.get("banner_label") as Label
	var banner_subtitle := hud.get("banner_subtitle") as Label
	_check(banner_label != null and banner_label.visible and banner_label.text.contains("守住钟楼"), "center banner explains bell defense (got %s)" % (banner_label.text if banner_label != null else "null"))
	_check(banner_subtitle != null and banner_subtitle.visible and banner_subtitle.text.contains("35") and banner_subtitle.text.contains("3 秒"), "center banner subtitle explains rules (got %s)" % (banner_subtitle.text if banner_subtitle != null else "null"))

	var objective_label := hud.get("objective_label") as Label
	var tutorial_label := hud.get("objective_tip_label") as Label
	_check(objective_label != null and objective_label.text.contains("守住钟楼") and objective_label.text.contains("剩余 35 秒"), "task bar top line shows countdown (got %s)" % (objective_label.text if objective_label != null else "null"))
	_check(tutorial_label != null and tutorial_label.visible and tutorial_label.text.contains("离开超过 3 秒"), "task bar second line shows defense rule (got %s)" % (tutorial_label.text if tutorial_label != null else "null"))
	_check(objective_label != null and objective_label.get_parent() == hud.get("objective_panel"), "countdown lives in the existing top task bar")

	# 倒计时每秒更新，且在任务栏内；离开房间时给出暂停警告。
	await create_timer(1.15).timeout
	_check(objective_label != null and objective_label.text.contains("剩余 34 秒"), "task bar countdown ticks down (got %s)" % (objective_label.text if objective_label != null else "null"))
	player.global_position = Vector2(888, 1000)
	for i in 6:
		await physics_frame
	_check(objective_label != null and objective_label.text.contains("回到钟楼房间内"), "leaving room warning replaces countdown in task bar (got %s)" % (objective_label.text if objective_label != null else "null"))
	_check(tutorial_label != null and tutorial_label.text.contains("守钟暂停"), "leaving room shows paused warning in task bar")
	player.global_position = Vector2(1440, 650)
	for i in 6:
		await physics_frame
	_check(objective_label != null and objective_label.text.contains("剩余") and objective_label.text.contains("守住钟楼"), "re-entering room restores countdown task bar")

	# ---- 35 秒完成：先播放闸门开启动画，动画期间仍不可进入 ----
	monastery.set("bell_defense_timer", 0.05)
	await create_timer(0.15).timeout
	_check(bool(root.get_node("Global").monastery_right_seal), "right seal granted after defense completes")
	_check(bool(monastery.get("courtyard_gate_opening")), "gate opening animation is playing")
	_check(not bool(monastery.get("courtyard_gate_open")), "gate not open during animation")

	player.global_position = Vector2(1730, 670)
	await physics_frame
	var blocked_during_anim = player.move_and_collide(Vector2(120.0, 0.0))
	_check(blocked_during_anim != null, "gate still blocks player during opening animation")

	await create_timer(1.15).timeout
	for i in 3:
		await physics_frame
	_check(bool(monastery.get("courtyard_gate_open")), "gate opens after animation finishes")
	_check(gate_root != null and not gate_root.visible, "gate visual hidden after opening")
	player.global_position = Vector2(1730, 670)
	await physics_frame
	var after_open = player.move_and_collide(Vector2(120.0, 0.0))
	_check(after_open == null and player.global_position.x > 1792.0, "player can enter courtyard after gate opens (x=%.1f)" % player.global_position.x)

	# ---- 守钟完成后才出现守墓人 NPC，任务栏切换到护送任务 ----
	_check(objects.get_node_or_null("EscortIlyne") != null, "escort NPC appears after bell defense completes")
	_check(not bool(root.get_node("Global").monastery_chapel_open), "chapel remains closed until escort completes")
	_check(objective_label != null and objective_label.text.contains("护送守墓人伊莲"), "task bar switches consistently to escort objective (got %s)" % (objective_label.text if objective_label != null else "null"))
	_check(objective_label != null and not objective_label.text.contains("剩余"), "countdown cleared from task bar after defense")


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
	source = null
	target = null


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
