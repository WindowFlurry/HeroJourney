extends SceneTree

# 游戏内契约动画截图验证：真实白桦林地 + 真实石碑绘制。
# 不接入正式流程，只用于确认特效与现有石碑/玩家对齐。

const MAP := "res://scenes/maps/birch_woodland_overworld.tscn"
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://stele_contract_capture_backup.json"

var had_save := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	var global := root.get_node_or_null("Global")
	if global == null:
		push_error("Global autoload missing")
		_finish()
		return
	global.boss_defeated = true
	global.first_stele_lit = true
	global.birch_intro_seen = true
	global.profession = "warrior"
	global.profession_skill_unlocked = true
	var err := change_scene_to_file(MAP)
	if err != OK:
		push_error("cannot load map")
		_finish()
		return
	await create_timer(1.8).timeout
	var player := get_first_node_in_group("Player") as Node2D
	var stele := get_first_node_in_group("OathSteles") as Node2D
	if player == null or stele == null:
		push_error("player or stele missing")
		_finish()
		return
	player.global_position = stele.global_position + Vector2(-40, 0)
	stele.set("allow_interact", true)
	stele.set("visible", true)
	stele.call("_set_lit_visual")
	await create_timer(0.25).timeout
	stele.call("_play_contract_animation")
	await create_timer(0.85).timeout
	await _capture("res://docs/visual/captures/oath_contract_ingame_mid.png")
	await create_timer(1.2).timeout
	await _capture("res://docs/visual/captures/oath_contract_ingame_done.png")
	_finish()


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var absolute := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	image.save_png(absolute)
	print("CAPTURE ", path)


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
