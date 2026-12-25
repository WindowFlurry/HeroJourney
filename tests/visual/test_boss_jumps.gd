extends SceneTree

# 验证测试模式三个“小Boss 直达”入口能真正进入对应战斗。
const CASES := [
	{"id": "boss_birch", "path": "res://scenes/maps/birch_woodland_overworld.tscn", "label": "莫尔"},
	{"id": "boss_roland", "path": "res://scenes/maps/oathbreak_abbey_overworld.tscn", "label": "罗兰"},
	{"id": "boss_ska", "path": "res://scenes/maps/red_ash_coast_overworld.tscn", "label": "斯卡"},
]
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://boss_jump_smoke_backup.json"

var had_save := false
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	var test_jump := root.get_node_or_null("TestJump")
	if test_jump == null:
		_fail("TestJump autoload missing")
		_finish()
		return
	for case in CASES:
		test_jump.call("_jump_to_boss", str(case["id"]))
		await _wait_scene(str(case["path"]))
		await create_timer(1.6).timeout
		_check_boss(case)
	_finish()


func _check_boss(case: Dictionary) -> void:
	var scene := current_scene
	if scene == null or scene.scene_file_path != str(case["path"]):
		_fail("%s: scene did not load" % case["label"])
		return
	var player := get_first_node_in_group("Player") as Node2D
	if player == null:
		_fail("%s: player missing" % case["label"])
		return
	_check(_player_standing_free(player), "%s: player spawn overlaps collision" % str(case["label"]))
	match str(case["id"]):
		"boss_birch":
			var boss := scene.find_child("Boss", true, false)
			_check(boss != null, "%s: boss node missing" % case["label"])
			if boss != null:
				_check(bool(boss.visible), "%s: boss not visible" % case["label"])
				_check(bool(boss.get("active")), "%s: boss not active" % case["label"])
		"boss_roland", "boss_ska":
			var boss = scene.get("boss")
			_check(boss != null, "%s: boss object missing" % case["label"])
			_check(bool(scene.get("boss_started")), "%s: boss fight not started" % case["label"])
	print("JUMP %s player=%s" % [case["label"], player.global_position])


func _wait_scene(path: String) -> void:
	for i in 240:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			await physics_frame
			return
	_fail("timeout loading " + path)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_fail(message)


func _player_standing_free(player: Node2D) -> bool:
	# 出生点不能压在碰撞层 1（水面/墙体）里，否则角色无法移动。
	var query := PhysicsPointQueryParameters2D.new()
	query.position = player.global_position
	query.collision_mask = 1
	query.collide_with_bodies = true
	query.collide_with_areas = false
	return player.get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


func _fail(message: String) -> void:
	failures.append(message)
	push_error("BOSS_JUMP_FAIL: " + message)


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
		var source := FileAccess.open(SAVE_BACKUP, FileAccess.READ)
		var target := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if target != null:
			target.store_buffer(source.get_buffer(source.get_length()))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))


func _finish() -> void:
	if failures.is_empty():
		print("BOSS_JUMPS_SMOKE_OK")
	else:
		print("BOSS_JUMPS_SMOKE_FAILED count=%d" % failures.size())
	_restore_save()
	quit(0 if failures.is_empty() else 1)
