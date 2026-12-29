extends SceneTree

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://continue_game_smoke_save_backup.json"

var failures: Array[String] = []
var had_save := false
var finished := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	var save_game := root.get_node_or_null("SaveGame")
	if save_game == null:
		_finish("SaveGame autoload missing")
		return
	_check(
		str(save_game.call("resolve_continue_scene", "res://scenes/maps/road_120_birch_trail.tscn")) == "res://scenes/maps/route_120_overworld.tscn",
		"legacy road map remaps to the current overworld"
	)
	_check(
		str(save_game.call("resolve_continue_scene", "res://scenes/maps/white_deer_town_map.tscn")) == "res://scenes/maps/white_deer_town_overworld.tscn",
		"legacy white deer map remaps to the current overworld"
	)
	_check(
		str(save_game.call("resolve_continue_scene", "res://tests/prologue_flow_smoke.tscn")) == "res://scenes/level/game.tscn",
		"test scene paths never load from continue"
	)
	if not bool(save_game.call("has_save")):
		print("CONTINUE_GAME_SMOKE_OK no-save")
		_restore_save()
		quit(0)
		return
	var err := change_scene_to_file(MAIN_MENU)
	_check(err == OK, "main menu loads")
	if err != OK:
		_finish()
		return
	await _wait_scene(MAIN_MENU)
	var menu := current_scene
	var continue_button := menu.get("_continue_button") as Button
	_check(continue_button != null and not continue_button.disabled, "continue button is available")
	if continue_button == null or continue_button.disabled:
		_finish()
		return
	continue_button.emit_signal("pressed")
	await process_frame
	var slots_panel := menu.get("_save_slots_panel") as Control
	_check(slots_panel != null and slots_panel.visible, "continue opens the save slot panel")
	if slots_panel == null or not slots_panel.visible:
		_finish()
		return
	var slot_one := slots_panel.get_node_or_null("Box/Paper/Slot1") as Button
	_check(slot_one != null and not slot_one.disabled, "save slot 1 is selectable")
	if slot_one == null or slot_one.disabled:
		_finish()
		return
	slot_one.emit_signal("pressed")
	for i in 300:
		await process_frame
		if current_scene != null and current_scene != menu and current_scene.scene_file_path != MAIN_MENU:
			break
	await process_frame
	var expected := str(save_game.get("pending_scene_path"))
	var loaded := current_scene
	var loaded_path := loaded.scene_file_path if loaded != null else ""
	_check(not loaded_path.is_empty() and loaded_path != MAIN_MENU, "continue leaves the main menu")
	_check(loaded_path == expected, "continue loads the pending scene (%s != %s)" % [loaded_path, expected])
	_check(DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://scenes/maps")) and not loaded_path.contains("_region.tscn"), "continue does not open a removed overview map")
	_check(get_first_node_in_group("Player") != null, "continued scene contains the player")
	_check(not paused, "continued scene is not left paused")
	_finish()


func _wait_scene(path: String) -> void:
	for i in 180:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			await process_frame
			return
	_check(false, "scene did not load: " + path)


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
		print("CONTINUE_GAME_SMOKE_OK")
	else:
		for failure in failures:
			push_error("CONTINUE_GAME_SMOKE_FAIL: " + failure)
		print("CONTINUE_GAME_SMOKE_FAILED count=%d" % failures.size())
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
