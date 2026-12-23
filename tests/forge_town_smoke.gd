extends SceneTree

const TOWN := "res://scenes/maps/white_deer_town_overworld.tscn"
const FORGE_POS := Vector2(735, 420)
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://forge_town_smoke_save_backup.json"

var failures: Array[String] = []
var had_save := false
var finished := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	create_timer(30.0).timeout.connect(func() -> void:
		_finish("timeout after 30s")
	)
	var global = root.get_node_or_null("Global")
	var quest = root.get_node_or_null("QuestSystem")
	var forge = root.get_node_or_null("WeaponForge")
	if global == null or quest == null or forge == null:
		_finish("required autoloads missing")
		return
	global.reset_state()
	quest.reset_state(false)
	global.white_deer_intro_seen = true
	global.prologue_completed = true
	global.guild_registered = true
	global.profession = "ranger"
	global.set_profession("ranger", true)
	global.boss_defeated = true
	global.first_stele_lit = true
	quest.sync_from_flags()
	forge.sync_rank_from_guardians()
	_check(int(forge.oath_forge_rank) == 1, "town test starts at forge rank I")

	var err := change_scene_to_file(TOWN)
	_check(err == OK, "white deer town loads")
	if err != OK:
		_finish()
		return
	await _wait_scene(TOWN)
	await _dismiss_dialogs()
	var player := get_first_node_in_group("Player") as Node2D
	_check(player != null, "player exists in white deer town")
	if player == null:
		_finish()
		return
	player.global_position = FORGE_POS
	player.set("input_locked", false)
	for i in 8:
		await physics_frame
	await process_frame
	var hud := get_first_node_in_group("HUD")
	var label: Label = null
	if hud != null:
		label = hud.get("interaction_label") as Label
	_check(label != null and label.visible and label.text.contains("白鹿镇铁匠铺"), "forge interaction prompt appears in town")

	Input.action_press("interact")
	await process_frame
	await process_frame
	Input.action_release("interact")
	await process_frame
	_check(paused, "opening forge interface pauses the game")
	var forge_ui: Control = null
	if hud != null:
		forge_ui = hud.find_child("WeaponForgeUI", true, false) as Control
	_check(forge_ui != null and forge_ui.visible, "forge interface opens from town interaction")
	if forge_ui != null:
		var status_label := forge_ui.get("status_label") as Label
		_check(status_label != null and status_label.text.contains("当前职业：游侠"), "forge interface reads current ranger profession")
		forge_ui.call("close")
		await process_frame
		_check(not paused, "closing forge interface resumes game")
	_finish()


func _wait_scene(path: String) -> void:
	for i in 120:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			await physics_frame
			return
	_check(false, "scene did not load: " + path)


func _dismiss_dialogs() -> void:
	await create_timer(0.3).timeout
	var hud := get_first_node_in_group("HUD")
	if hud == null:
		return
	for i in 12:
		if not bool(hud.get("dialog_active")):
			return
		hud.call("close_dialog")
		await process_frame
		await process_frame


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)


func _finish(extra: String = "") -> void:
	if finished:
		return
	finished = true
	if not extra.is_empty():
		failures.append(extra)
	_restore_save()
	if failures.is_empty():
		print("FORGE_TOWN_SMOKE_OK")
	else:
		for failure in failures:
			push_error("FORGE_TOWN_SMOKE_FAIL: " + failure)
		print("FORGE_TOWN_SMOKE_FAILED count=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _backup_save() -> void:
	had_save = FileAccess.file_exists(SAVE_PATH)
	if not had_save:
		return
	var source := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var target := FileAccess.open(SAVE_BACKUP, FileAccess.WRITE)
	if source != null and target != null:
		target.store_buffer(source.get_buffer(source.get_length()))
	if source != null:
		source.close()
	if target != null:
		target.close()


func _restore_save() -> void:
	if had_save and FileAccess.file_exists(SAVE_BACKUP):
		var source := FileAccess.open(SAVE_BACKUP, FileAccess.READ)
		var target := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if source != null and target != null:
			target.store_buffer(source.get_buffer(source.get_length()))
		if source != null:
			source.close()
		if target != null:
			target.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
	elif not had_save and FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
