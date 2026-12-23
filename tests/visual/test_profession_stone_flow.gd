extends SceneTree

# 真实流程：神谕山谷职业石碑 -> F -> 简短共鸣动画 -> 选职业界面 -> 确认 -> 约 4 秒绑定动画（期间玩家锁定、不弹对话）。
const MAP := "res://scenes/maps/sacred_valley_overworld.tscn"
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://profession_flow_capture_backup.json"

var had_save := false
var global
var visuals
var hud
var player


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	global = root.get_node_or_null("Global")
	if global == null:
		push_error("Global missing")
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
	player = get_first_node_in_group("Player")
	hud = get_first_node_in_group("HUD")
	visuals = current_scene.get_node_or_null("SacredValleyVisuals")
	if player == null or hud == null or visuals == null:
		push_error("missing nodes")
		_finish()
		return
	player.global_position = Vector2(440, 300)
	await create_timer(0.2).timeout
	var press := InputEventKey.new()
	press.physical_keycode = KEY_F
	press.keycode = KEY_F
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	var release := InputEventKey.new()
	release.physical_keycode = KEY_F
	release.keycode = KEY_F
	release.pressed = false
	Input.parse_input_event(release)
	await create_timer(0.45).timeout
	print("FLOW touch: selection_mode=", visuals.get("selection_mode"),
		" touch_phase=", visuals.get("touch_phase"))
	await _capture("res://docs/visual/captures/profession_stone_touch.png")
	await create_timer(0.85).timeout
	print("FLOW after F: select_active=", hud.get("select_active"),
		" selection_mode=", visuals.get("selection_mode"),
		" selected=", hud.get("selected_profession"))
	await _capture("res://docs/visual/captures/profession_stone_resonance.png")
	# 故意选另一座石碑的职业，验证颜色/纹章会切换到法师
	hud.set("selected_profession", "mage")
	hud.call("_confirm_profession")
	await create_timer(0.25).timeout
	print("FLOW after confirm: selection_mode=", visuals.get("selection_mode"),
		" committed=", visuals.get("selection_committed"),
		" index=", visuals.get("selection_index"),
		" profession=", global.profession,
		" input_locked=", player.get("input_locked"),
		" dialog_active=", hud.get("dialog_active"),
		" animation_running=", hud.get("profession_animation_running"))
	await _capture("res://docs/visual/captures/profession_stone_bond.png")
	await create_timer(2.0).timeout
	print("FLOW mid animation: selection_mode=", visuals.get("selection_mode"),
		" input_locked=", player.get("input_locked"),
		" dialog_active=", hud.get("dialog_active"))
	await _capture("res://docs/visual/captures/profession_stone_bond_mid.png")
	await create_timer(2.4).timeout
	print("FLOW done: selection_mode=", visuals.get("selection_mode"),
		" profession=", global.profession,
		" input_locked=", player.get("input_locked"),
		" dialog_active=", hud.get("dialog_active"),
		" animation_running=", hud.get("profession_animation_running"))
	# 连续重选两次也必须允许：旧限制在第一次重选后（reselects >= 1）会拒绝再次打开。
	if bool(hud.get("dialog_active")):
		hud.call("close_dialog")
	await create_timer(0.3).timeout
	var quest = root.get_node_or_null("QuestSystem")
	if quest != null:
		quest.call("open_profession_stone", "ranger", hud)
	await create_timer(1.1).timeout
	var first_reselect_open := bool(hud.get("select_active"))
	hud.set("selected_profession", "ranger")
	if first_reselect_open:
		hud.call("_confirm_profession")
	await create_timer(5.0).timeout
	if bool(hud.get("dialog_active")):
		hud.call("close_dialog")
	await create_timer(0.3).timeout
	if quest != null:
		quest.call("open_profession_stone", "warrior", hud)
	await create_timer(1.1).timeout
	var second_reselect_open := bool(hud.get("select_active"))
	hud.set("selected_profession", "warrior")
	if second_reselect_open:
		hud.call("_confirm_profession")
	await create_timer(5.0).timeout
	var second_ok: bool = first_reselect_open and second_reselect_open and global.profession == "warrior" and global.profession_reselects >= 2
	print("FLOW repeated reselect: first_open=", first_reselect_open,
		" second_open=", second_reselect_open,
		" profession=", global.profession,
		" reselects=", global.profession_reselects,
		" ok=", second_ok)
	if not second_ok:
		push_error("PROFESSION_RESELECT_FLOW_FAIL")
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
