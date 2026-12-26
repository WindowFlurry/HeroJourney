extends SceneTree

# 潮门钥匙围栏提示验收：首次靠近触发一次；本次运行内不再触发；守关怪死后永不触发。
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://tide_fence_hint_smoke_backup.json"
const COAST_SCENE := "res://scenes/maps/red_ash_coast_overworld.tscn"
const FENCE_CENTER := Vector2(1450, 830)
const FAR_POS := Vector2(240, 1500)

var had_save := false
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	var global := root.get_node_or_null("Global")
	if global == null:
		_fail("Global autoload missing")
		_finish()
		return

	# 1. 首次靠近围栏（与围栏保持一定距离）触发且只触发一次。
	_prepare_flags(global, false)
	await _load_coast()
	var scene := current_scene
	if scene == null:
		_fail("coast scene missing")
		_finish()
		return
	var player := get_first_node_in_group("Player") as Node2D
	var hud = scene.get("hud")
	if player == null or hud == null:
		_fail("player or hud missing")
		_finish()
		return

	var approach_pos := FENCE_CENTER + Vector2(0, 100)
	player.global_position = approach_pos
	await _wait_frames(6)
	_check(bool(hud.get("dialog_active")), "first approach should open dialog")
	_check(bool(global.get("coast_tide_fence_hint_seen")), "seen flag should be set")
	await _dismiss_dialog(hud)

	# 离开后再靠近，不再触发。
	player.global_position = FAR_POS
	await _wait_frames(4)
	player.global_position = approach_pos
	await _wait_frames(6)
	_check(not bool(hud.get("dialog_active")), "second approach must not open dialog")
	_check(current_scene.get("tide_fence_hint_in_range") == null, "legacy in-range flag should be gone")

	# 2. 同一运行内重进场景，不再触发。
	await _load_coast()
	scene = current_scene
	player = get_first_node_in_group("Player") as Node2D
	hud = scene.get("hud")
	player.global_position = approach_pos
	await _wait_frames(6)
	_check(not bool(hud.get("dialog_active")), "re-entering scene must not open dialog again")

	# 3. 守关怪先死亡：即使标记被清掉，也永不触发。
	_prepare_flags(global, false)
	await _load_coast()
	scene = current_scene
	player = get_first_node_in_group("Player") as Node2D
	hud = scene.get("hud")
	scene.call("_on_tide_guardian_died")
	await _wait_frames(2)
	global.set("coast_tide_fence_hint_seen", false)
	player.global_position = approach_pos
	await _wait_frames(6)
	_check(not bool(hud.get("dialog_active")), "guardian dead must block dialog even if flag cleared")
	player.global_position = FAR_POS
	await _wait_frames(2)
	player.global_position = approach_pos
	await _wait_frames(6)
	_check(not bool(hud.get("dialog_active")), "guardian dead must stay blocked after leaving and returning")

	# 4. 已触发后守关怪死亡，再靠近也不触发。
	_prepare_flags(global, false)
	await _load_coast()
	scene = current_scene
	player = get_first_node_in_group("Player") as Node2D
	hud = scene.get("hud")
	player.global_position = approach_pos
	await _wait_frames(6)
	_check(bool(hud.get("dialog_active")), "fresh scene should open dialog on approach")
	await _dismiss_dialog(hud)
	scene.call("_on_tide_guardian_died")
	await _wait_frames(2)
	player.global_position = FAR_POS
	await _wait_frames(2)
	player.global_position = approach_pos
	await _wait_frames(6)
	_check(not bool(hud.get("dialog_active")), "must not reopen after guardian death")

	if failures.is_empty():
		print("TIDE_FENCE_HINT_SMOKE_OK")
	else:
		print("TIDE_FENCE_HINT_SMOKE_FAILED count=%d" % failures.size())
	_finish()


func _prepare_flags(global: Node, hint_seen: bool) -> void:
	global.set("coast_intro_seen", true)
	global.set("coast_lens_found", true)
	global.set("coast_lighthouse_lit", true)
	global.set("coast_beam_aligned", true)
	global.set("coast_tide_guardian_defeated", false)
	global.set("coast_tide_key", false)
	global.set("coast_tide_fence_hint_seen", hint_seen)
	global.set("ska_defeated", false)
	global.set("third_stele_lit", false)


func _load_coast() -> void:
	change_scene_to_file(COAST_SCENE)
	for i in 240:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == COAST_SCENE:
			break
	await _wait_frames(10)


func _wait_frames(count: int) -> void:
	for i in count:
		await process_frame


func _dismiss_dialog(hud) -> void:
	var guard := 0
	while bool(hud.get("dialog_active")) and guard < 12:
		hud.call("close_dialog")
		await process_frame
		guard += 1


func _check(ok: bool, message: String) -> void:
	if not ok:
		_fail(message)


func _fail(message: String) -> void:
	failures.append(message)
	push_error("TIDE_FENCE_HINT_FAIL: " + message)


func _backup_save() -> void:
	had_save = FileAccess.file_exists(SAVE_PATH)
	if not had_save:
		return
	var source := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var target := FileAccess.open(SAVE_BACKUP, FileAccess.WRITE)
	if target != null:
		target.store_buffer(source.get_buffer(source.get_length()))


func _restore_save() -> void:
	if had_save and FileAccess.file_exists(SAVE_BACKUP):
		var source := FileAccess.open(SAVE_PATH, FileAccess.READ)
		var target := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if target != null:
			target.store_buffer(source.get_buffer(source.get_length()))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))


func _finish() -> void:
	_restore_save()
	quit(0 if failures.is_empty() else 1)
