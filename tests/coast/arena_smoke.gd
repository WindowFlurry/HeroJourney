extends SceneTree

# 斯卡竞技场重制验收：无骷髅、圆形安全区/赤潮环、固定镜头、赤潮伤害边界。
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://ska_arena_smoke_backup.json"

var had_save := false
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	var test_jump := root.get_node_or_null("TestJump")
	if test_jump == null:
		_fail("TestJump missing")
		_finish()
		return
	test_jump.call("_jump_to_boss", "boss_ska")
	for i in 300:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == "res://scenes/maps/red_ash_coast_overworld.tscn":
			break
	await create_timer(1.8).timeout
	var scene := current_scene
	if scene == null:
		_fail("scene missing")
		_finish()
		return
	var player := get_first_node_in_group("Player") as Node2D
	if player == null:
		_fail("player missing")
		_finish()
		return

	_check(bool(scene.get("boss_started")), "boss did not start")
	_check(scene.get("arena_camera") == null, "unexpected arena camera")
	var player_cam := player.get_node_or_null("Camera2D") as Camera2D
	_check(player_cam != null and player_cam.enabled, "player camera should stay enabled")
	_check(bool(scene.call("_in_safe_circle", Vector2(2030, 700))), "center should be safe")
	_check(not bool(scene.call("_in_safe_circle", Vector2(2030, 895))), "edge should not be safe")
	_check(bool(scene.call("_in_arena_circle", Vector2(2030, 940))), "outer ring should be arena")
	_check(not bool(scene.call("_in_arena_circle", Vector2(2030, 955))), "outside arena should be false")
	_check((scene.get("boss_tide_overlays") as Array).size() == 1, "tide ring missing")

	var skulls := 0
	for node in scene.find_children("*", "Sprite2D", true, false):
		var spr := node as Sprite2D
		if spr.texture != null and "dragon_skull" in spr.texture.resource_path:
			skulls += 1
	_check(skulls == 0, "dragon skull still present")

	# 赤潮伤害：安全环外、竞技场内应受伤；环内不应受伤。
	scene.set("boss_tide_active", true)
	scene.set("boss_tide_damage_timer", 0.0)
	var runtime = player.get_node_or_null("SkillRuntime")
	if runtime != null:
		runtime.set("base_armor", 0.0)
		runtime.set("temporary_armor", 0.0)
	player.global_position = Vector2(2030, 940)
	var before := int(player.get("health"))
	scene.call("_update_boss_tide", 1.0)
	var after := int(player.get("health"))
	_check(after < before, "tide did not damage player outside safe ring")
	player.global_position = Vector2(2030, 700)
	scene.set("boss_tide_damage_timer", 0.0)
	var inside_before := int(player.get("health"))
	scene.call("_update_boss_tide", 1.0)
	_check(int(player.get("health")) == inside_before, "tide damaged player inside safe ring")

	var boss = scene.get("boss")
	_check(boss != null, "boss node missing")
	if boss != null and is_instance_valid(boss):
		boss.call("take_damage", 999)
	await create_timer(1.0).timeout
	_check(scene.get("arena_camera") == null, "unexpected arena camera after boss death")
	_check(player_cam != null and player_cam.enabled, "player camera changed after boss death")

	if failures.is_empty():
		print("SKA_ARENA_SMOKE_OK")
	else:
		print("SKA_ARENA_SMOKE_FAILED count=%d" % failures.size())
	_finish()


func _check(ok: bool, message: String) -> void:
	if not ok:
		_fail(message)


func _fail(message: String) -> void:
	failures.append(message)
	push_error("SKA_ARENA_FAIL: " + message)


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
	_restore_save()
	quit(0 if failures.is_empty() else 1)
