extends SceneTree

# 白鹿镇码头水域空气墙验收：水域阻挡，栈桥与岸边通道保持可通行。
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://white_deer_dock_wall_smoke_backup.json"
const TOWN_SCENE := "res://scenes/maps/white_deer_town_overworld.tscn"

var had_save := false
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	_prepare()
	var err := change_scene_to_file(TOWN_SCENE)
	if err != OK:
		_fail("cannot load town: %s" % error_string(err))
		_finish()
		return
	for i in 240:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == TOWN_SCENE:
			break
	for i in 8:
		await physics_frame
	if current_scene == null or current_scene.scene_file_path != TOWN_SCENE:
		_fail("white_deer town did not load")
		_finish()
		return
	var space: PhysicsDirectSpaceState2D = (current_scene as Node2D).get_world_2d().direct_space_state

	# 水域内部应阻挡
	for pos in [Vector2(660, 520), Vector2(700, 510), Vector2(720, 480), Vector2(800, 450),
			Vector2(900, 450), Vector2(940, 500), Vector2(860, 500)]:
		_check(_blocked(space, pos), "dock water %s should block" % str(pos))
	# 栈桥与北侧/东侧岸边通道保持可通行
	for pos in [Vector2(860, 430), Vector2(836, 450), Vector2(888, 450), Vector2(840, 466),
			Vector2(840, 395), Vector2(900, 395), Vector2(860, 390), Vector2(850, 360),
			Vector2(850, 385), Vector2(890, 400)]:
		_check(_free(space, pos), "dock passage %s should stay open" % str(pos))

	if failures.is_empty():
		print("WHITE_DEER_DOCK_WALL_SMOKE_OK")
	else:
		print("WHITE_DEER_DOCK_WALL_SMOKE_FAILED count=%d" % failures.size())
	_finish()


func _prepare() -> void:
	var g := root.get_node("Global")
	g.reset_state()
	g.prologue_intro_seen = true
	g.white_deer_intro_seen = true
	g.prologue_completed = true
	g.prologue_travel = false
	g.prologue_scene_spawn = ""
	g.town_return_pending = false
	root.get_node("SaveGame").pending_player_data = {}


func _blocked(space: PhysicsDirectSpaceState2D, pos: Vector2) -> bool:
	return not _query(space, pos).is_empty()


func _free(space: PhysicsDirectSpaceState2D, pos: Vector2) -> bool:
	return _query(space, pos).is_empty()


func _query(space: PhysicsDirectSpaceState2D, pos: Vector2) -> Array:
	var params := PhysicsPointQueryParameters2D.new()
	params.position = pos
	params.collision_mask = 1
	params.collide_with_areas = false
	params.collide_with_bodies = true
	return space.intersect_point(params, 4)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_fail(message)


func _fail(message: String) -> void:
	failures.append(message)
	push_error("WHITE_DEER_DOCK_WALL_FAIL: " + message)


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
		var source := FileAccess.open(SAVE_PATH, FileAccess.READ)
		var target := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if source != null and target != null:
			target.store_buffer(source.get_buffer(source.get_length()))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
	else:
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		if FileAccess.file_exists(SAVE_BACKUP):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))


func _finish() -> void:
	_restore_save()
	quit(0 if failures.is_empty() else 1)
