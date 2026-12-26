extends SceneTree

# 神谕山径 / 神谕山谷空气墙验收：
# 河道与山崖应阻挡玩家，桥面、出口和职业石碑区域保持可通行。
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://sacred_air_walls_smoke_backup.json"
const ROUTE_101 := "res://scenes/maps/route_101_overworld.tscn"
const SACRED_VALLEY := "res://scenes/maps/sacred_valley_overworld.tscn"

var had_save := false
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	_prepare()
	await _load(ROUTE_101)
	if current_scene == null or current_scene.scene_file_path != ROUTE_101:
		_fail("route_101 did not load")
		_finish()
		return
	var space: PhysicsDirectSpaceState2D = (current_scene as Node2D).get_world_2d().direct_space_state

	# 河道两侧不可涉水
	for pos in [Vector2(200, 240), Vector2(400, 240), Vector2(560, 240), Vector2(800, 240)]:
		_check(_blocked(space, pos), "route_101 water %s should block" % str(pos))
	# 左右山崖收紧
	for pos in [Vector2(100, 140), Vector2(100, 300), Vector2(150, 450), Vector2(300, 500),
			Vector2(800, 140), Vector2(850, 300), Vector2(800, 450), Vector2(700, 510),
			Vector2(100, 60), Vector2(700, 60)]:
		_check(_blocked(space, pos), "route_101 cliff %s should block" % str(pos))
	# 桥面与南北通道保持可通行
	for pos in [Vector2(480, 60), Vector2(480, 132), Vector2(480, 200), Vector2(480, 240),
			Vector2(480, 280), Vector2(450, 240), Vector2(510, 240), Vector2(480, 380),
			Vector2(558, 304), Vector2(300, 150), Vector2(650, 150), Vector2(260, 350),
			Vector2(680, 360), Vector2(480, 450)]:
		_check(_free(space, pos), "route_101 passage %s should stay open" % str(pos))

	_prepare()
	await _load(SACRED_VALLEY)
	if current_scene == null or current_scene.scene_file_path != SACRED_VALLEY:
		_fail("sacred_valley did not load")
		_finish()
		return
	space = (current_scene as Node2D).get_world_2d().direct_space_state

	# 四周山崖收紧
	for pos in [Vector2(100, 250), Vector2(150, 330), Vector2(200, 430), Vector2(300, 500),
			Vector2(480, 60), Vector2(700, 100), Vector2(400, 110), Vector2(900, 220),
			Vector2(880, 300), Vector2(700, 480), Vector2(650, 500)]:
		_check(_blocked(space, pos), "sacred_valley cliff %s should block" % str(pos))
	# 空地、三座职业石碑、南侧入口保持可通行
	for pos in [Vector2(470, 500), Vector2(470, 510), Vector2(480, 400), Vector2(480, 300),
			Vector2(700, 180), Vector2(700, 370), Vector2(400, 250), Vector2(600, 420),
			Vector2(480, 200), Vector2(260, 200), Vector2(300, 250)]:
		_check(_free(space, pos), "sacred_valley passage %s should stay open" % str(pos))

	if failures.is_empty():
		print("SACRED_AIR_WALLS_SMOKE_OK")
	else:
		print("SACRED_AIR_WALLS_SMOKE_FAILED count=%d" % failures.size())
	_finish()


func _prepare() -> void:
	var g := root.get_node("Global")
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


func _load(path: String) -> void:
	var err := change_scene_to_file(path)
	if err != OK:
		_fail("cannot load %s: %s" % [path, error_string(err)])
		return
	for i in 240:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			break
	for i in 8:
		await physics_frame


func _blocked(space: PhysicsDirectSpaceState2D, pos: Vector2) -> bool:
	return not _free_space(space, pos).is_empty()


func _free(space: PhysicsDirectSpaceState2D, pos: Vector2) -> bool:
	return _free_space(space, pos).is_empty()


func _free_space(space: PhysicsDirectSpaceState2D, pos: Vector2) -> Array:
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
	push_error("SACRED_AIR_WALLS_FAIL: " + message)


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
