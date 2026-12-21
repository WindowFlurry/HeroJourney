extends SceneTree

# 真实流程测试：地图内走到石碑 -> 按 F -> 检查契约动画（战后三选一 UI 已隐藏）。
# 用法（窗口模式，截图）：
# Godot --path . --resolution 1920x1080 --script res://tests/visual/test_stele_contract_flow.gd

const MAP := "res://scenes/maps/birch_woodland_overworld.tscn"
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://stele_flow_capture_backup.json"

var had_save := false
var global
var oath


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	global = root.get_node_or_null("Global")
	oath = root.get_node_or_null("OathChoice")
	if global == null or oath == null:
		push_error("autoload missing")
		_finish()
		return
	global.reset_state()
	global.boss_defeated = true
	global.first_stele_lit = false
	global.birch_intro_seen = true
	global.profession = "warrior"
	global.profession_skill_unlocked = true
	global.pending_oath_boss = ""
	global.pending_oath_cards.clear()
	global.town_return_pending = true
	oath.visible = false
	oath.choosing = false

	var err := change_scene_to_file(MAP)
	if err != OK:
		push_error("cannot load map")
		_finish()
		return
	await create_timer(1.8).timeout
	var player := get_first_node_in_group("Player") as Node2D
	var stele := get_first_node_in_group("OathSteles") as Node2D
	if player == null or stele == null:
		push_error("player/stele missing")
		_finish()
		return
	print("FLOW player=", player.global_position, " stele=", stele.global_position,
		" visible=", stele.visible, " allow=", stele.get("allow_interact"))
	player.global_position = stele.global_position + Vector2(-40, 0)
	player.set("velocity", Vector2.ZERO)
	await create_timer(0.2).timeout
	print("FLOW after teleport player=", player.global_position,
		" dist=", player.global_position.distance_to(stele.global_position),
		" locked=", player.get("input_locked"), " paused=", paused)
	print("FLOW stele state: processing=", stele.is_processing(), " inside=", stele.is_inside_tree(),
		" stele_player=", stele.get("player"), " hud=", stele.get("hud"),
		" allow=", stele.get("allow_interact"), " lit_flag=", global.first_stele_lit)

	# 模拟真实 F 键事件（action_press 在窗口模式不一定产生 just_pressed）
	var press := InputEventKey.new()
	press.physical_keycode = KEY_F
	press.keycode = KEY_F
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	print("FLOW during F: just=", Input.is_action_just_pressed("interact"),
		" pressed=", Input.is_action_pressed("interact"),
		" dist=", player.global_position.distance_to(stele.global_position))
	var release := InputEventKey.new()
	release.physical_keycode = KEY_F
	release.keycode = KEY_F
	release.pressed = false
	Input.parse_input_event(release)
	await create_timer(0.85).timeout
	print("FLOW during contract: contract=", stele.get("contract_active"),
		" time=", stele.get("contract_time"), " lit=", global.first_stele_lit)
	await _capture("res://docs/visual/captures/oath_contract_flow_mid.png")
	await create_timer(1.2).timeout
	print("FLOW after contract: oath_visible=", oath.visible, " pending=", global.pending_oath_boss,
		" contract=", stele.get("contract_active"))
	if bool(oath.visible):
		oath.call("_choose", 0)
	await create_timer(0.8).timeout
	print("FLOW done: contract=", stele.get("contract_active"),
		" input_locked=", player.get("input_locked"))
	await _capture("res://docs/visual/captures/oath_contract_flow_done.png")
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
