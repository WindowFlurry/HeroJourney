extends SceneTree

# 截取真实神谕山谷职业选择界面，供概念板使用。
const MAP := "res://scenes/maps/sacred_valley_overworld.tscn"
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://profession_select_capture_backup.json"

var had_save := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	var global := root.get_node_or_null("Global")
	var quest := root.get_node_or_null("QuestSystem")
	if global == null or quest == null:
		push_error("autoload missing")
		_finish()
		return
	global.reset_state()
	global.gareth_talked = true
	global.sacred_valley_intro_seen = true
	global.profession = ""
	global.profession_reselects = 0
	var err := change_scene_to_file(MAP)
	if err != OK:
		push_error("cannot load map")
		_finish()
		return
	await create_timer(1.6).timeout
	var hud := get_first_node_in_group("HUD")
	var player := get_first_node_in_group("Player") as Node2D
	if hud == null or player == null:
		push_error("hud/player missing")
		_finish()
		return
	player.global_position = Vector2(440, 300)
	await create_timer(0.2).timeout
	quest.call("open_profession_stone", "warrior", hud)
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var absolute := ProjectSettings.globalize_path("res://docs/visual/captures/profession_select_ui.png")
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	image.save_png(absolute)
	print("CAPTURE profession_select_ui")
	_finish()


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
	quit()
