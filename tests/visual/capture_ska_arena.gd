extends SceneTree

# 截取斯卡竞技场最终版：Phase 1 与 Phase 2（赤潮环）。
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://ska_arena_capture_backup.json"

var had_save := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	var test_jump := root.get_node_or_null("TestJump")
	if test_jump == null:
		push_error("capture_ska_arena: TestJump missing")
		_finish(1)
		return
	test_jump.call("_jump_to_boss", "boss_ska")
	for i in 300:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == "res://scenes/maps/red_ash_coast_overworld.tscn":
			break
	await create_timer(3.2).timeout
	var scene := current_scene
	if scene == null:
		push_error("capture_ska_arena: scene missing")
		_finish(1)
		return
	var boss = scene.get("boss")
	if boss != null and is_instance_valid(boss):
		boss.set("attack_cd", 999.0)
		boss.set("state", "idle")
		for i in 30:
			if not bool(boss.get("warning_on")):
				break
			await process_frame
	print("SKA_CAPTURE boss_started=", scene.get("boss_started"), " camera=", scene.get("arena_camera"),
		" safe_center=", scene.call("_in_safe_circle", Vector2(2030, 700)),
		" safe_edge=", scene.call("_in_safe_circle", Vector2(2030, 895)),
		" arena_edge=", scene.call("_in_arena_circle", Vector2(2030, 940)),
		" tide_layers=", (scene.get("boss_tide_overlays") as Array).size())
	var skulls := 0
	for node in scene.find_children("*", "Sprite2D", true, false):
		var spr := node as Sprite2D
		if spr.texture != null and "dragon_skull" in spr.texture.resource_path:
			skulls += 1
	print("SKA_CAPTURE skull_sprites=", skulls)
	await RenderingServer.frame_post_draw
	_save("res://docs/visual/captures/ska_arena_final_phase1.png")
	if boss != null and is_instance_valid(boss):
		boss.call("take_damage", 300)
		boss.set("attack_cd", 999.0)
		boss.set("state", "idle")
	await create_timer(2.8).timeout
	for i in 30:
		if boss == null or not is_instance_valid(boss) or not bool(boss.get("warning_on")):
			break
		await process_frame
	await RenderingServer.frame_post_draw
	_save("res://docs/visual/captures/ska_arena_final_phase2.png")
	_finish(0)


func _save(path: String) -> void:
	var image := root.get_texture().get_image()
	var absolute := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	image.save_png(absolute)
	print("CAPTURE ", path, " ", image.get_width(), "x", image.get_height())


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


func _finish(code: int) -> void:
	_restore_save()
	quit(code)
