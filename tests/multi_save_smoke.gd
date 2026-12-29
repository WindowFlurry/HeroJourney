extends SceneTree

const PLAYER_SCENE_PATH := "res://scenes/player/player.tscn"
const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const PAUSE_MENU := "res://scenes/ui/pause_menu.tscn"
const SLOT_PATHS := [
	"user://savegame_slot_2.json",
	"user://savegame_slot_3.json",
]
const BACKUP_PATHS := [
	"user://multi_save_smoke_backup_2.json",
	"user://multi_save_smoke_backup_3.json",
]

var failures: Array[String] = []
var had_files: Array[bool] = []
var finished := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_slots()
	var save_game := root.get_node_or_null("SaveGame")
	var global := root.get_node_or_null("Global")
	if save_game == null or global == null:
		_finish("autoload missing")
		return
	save_game.set("active_slot", 2)
	for slot in [2, 3]:
		save_game.call("delete_save", slot)

	_check(str(save_game.call("slot_path", 1)) == "user://savegame.json", "slot 1 keeps the legacy path")
	_check(str(save_game.call("slot_path", 2)) != str(save_game.call("slot_path", 1)), "slot 2 has its own path")
	_check(str(save_game.call("slot_path", 3)) != str(save_game.call("slot_path", 2)), "slot 3 has its own path")

	var player_scene := load(PLAYER_SCENE_PATH) as PackedScene
	var player := player_scene.instantiate()
	root.add_child(player)
	await process_frame
	var quests := root.get_node_or_null("QuestSystem")
	var bounties := root.get_node_or_null("BountySystem")
	_check(quests != null and not quests.has_method("_request_autosave"), "quest auto-save helper is removed")
	_check(bounties != null and not bounties.has_method("_autosave_progress"), "bounty auto-save helper is removed")
	save_game.call("set_active_slot", 3)
	var safe_zone := (load("res://scenes/level/safe_zone.gd") as Script).new() as Area2D
	var respawn_marker := Marker2D.new()
	respawn_marker.name = "Respawn"
	safe_zone.add_child(respawn_marker)
	safe_zone.set("respawn_marker_path", NodePath("Respawn"))
	root.add_child(safe_zone)
	await process_frame
	safe_zone.call("_on_body_entered", player)
	await process_frame
	_check(not bool(save_game.call("has_save", 3)), "safe zone no longer auto-saves")
	safe_zone.queue_free()
	save_game.call("set_active_slot", 2)

	global.call("reset_state")
	global.set("prologue_started", true)
	player.call("setup_profession", "ranger")
	global.set("play_seconds", 3725.0)
	global.call("add_item", "potion", 11)
	_check(bool(save_game.call("save_game", "槽位二地点", 2)), "slot 2 save writes")

	global.call("reset_state")
	global.set("prologue_started", true)
	player.call("setup_profession", "mage")
	global.call("add_item", "potion", 22)
	_check(bool(save_game.call("save_game", "槽位三地点", 3)), "slot 3 save writes")

	var slot_two_info: Dictionary = save_game.call("get_save_info", 2)
	var slot_three_info: Dictionary = save_game.call("get_save_info", 3)
	_check(str(slot_two_info.get("location", "")) == "槽位二地点", "slot 2 keeps its own location")
	_check(str(slot_three_info.get("location", "")) == "槽位三地点", "slot 3 keeps its own location")
	_check(int(slot_two_info.get("play_seconds", 0)) == 3725, "slot info includes play time")

	save_game.call("set_active_slot", 3)
	_check(bool(save_game.call("save_game", "槽位三自动保存")), "default save writes to the active slot")
	var slot_two_after: Dictionary = save_game.call("get_save_info", 2)
	var slot_three_after: Dictionary = save_game.call("get_save_info", 3)
	_check(str(slot_two_after.get("location", "")) == "槽位二地点", "active-slot save does not touch slot 2")
	_check(str(slot_three_after.get("location", "")) == "槽位三自动保存", "active-slot save updates slot 3")

	global.call("reset_state")
	_check(bool(save_game.call("load_into_global", 2)), "slot 2 loads")
	_check(int(save_game.get("active_slot")) == 2, "loading slot 2 activates slot 2")
	var inventory_two: Dictionary = global.get("inventory")
	_check(int(inventory_two.get("potion", 0)) == 11, "slot 2 restores its own inventory")
	_check(bool(save_game.call("load_into_global", 3)), "slot 3 loads")
	_check(int(save_game.get("active_slot")) == 3, "loading slot 3 activates slot 3")
	var inventory_three: Dictionary = global.get("inventory")
	_check(int(inventory_three.get("potion", 0)) == 22, "slot 3 restores its own inventory")

	save_game.call("set_active_slot", 2)
	var pause_scene := load(PAUSE_MENU) as PackedScene
	var pause := pause_scene.instantiate()
	root.add_child(pause)
	await process_frame
	pause.call("open")
	await process_frame
	pause.call("_open_save_slots")
	await process_frame
	var pause_panel := pause.get("_save_slots_panel") as Control
	_check(pause_panel != null and pause_panel.visible, "pause menu opens the save slot panel")
	if pause_panel != null:
		_check(str(pause_panel.call("get_mode")) == "save", "pause slot panel opens in save mode")
		var pause_slot_two := pause_panel.get_node("Box/Paper/Slot2") as Button
		var pause_slot_three := pause_panel.get_node("Box/Paper/Slot3") as Button
		var current_title := pause_panel.get_node("Box/Paper/Slot2/Title") as Label
		_check(pause_slot_two != null and not pause_slot_two.disabled, "current slot is selectable for saving")
		_check(pause_slot_three != null and not pause_slot_three.disabled, "occupied other slot is selectable for saving")
		_check(current_title != null and current_title.text.contains("当前"), "save panel marks the current slot")
		pause_slot_three.emit_signal("pressed")
		await process_frame
		var pause_confirm := pause.get("_confirm") as Control
		_check(pause_confirm != null and pause_confirm.visible, "saving over another occupied slot asks for confirmation")
		if pause_confirm != null:
			var confirm_title := pause_confirm.get_node("Box/TitleBar/Title") as Label
			var confirm_button := pause_confirm.get_node("Box/BtnOverwrite") as Button
			_check(confirm_title != null and confirm_title.text == "保存游戏", "save overwrite dialog uses the save title")
			_check(confirm_button != null and confirm_button.text == "覆盖保存", "save overwrite dialog uses the save confirm text")
			if confirm_button != null:
				confirm_button.pressed.emit()
	for i in 300:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == MAIN_MENU:
			break
	await process_frame
	var overwritten_info: Dictionary = save_game.call("get_save_info", 3)
	var untouched_info: Dictionary = save_game.call("get_save_info", 2)
	_check(int(save_game.get("active_slot")) == 3, "saving to another slot switches the active slot")
	_check(str(overwritten_info.get("location", "")) == "手动保存", "saving over an occupied slot writes the selected slot")
	_check(str(untouched_info.get("location", "")) == "槽位二地点", "saving to slot 3 leaves slot 2 intact")
	if pause != null and is_instance_valid(pause):
		pause.queue_free()
	if is_instance_valid(player):
		player.queue_free()
	await process_frame

	save_game.call("delete_save", 3)
	_check(bool(save_game.call("has_save", 2)), "deleting slot 3 leaves slot 2 intact")
	_check(not bool(save_game.call("has_save", 3)), "deleting slot 3 removes slot 3")
	save_game.call("set_active_slot", 2)
	var menu := current_scene
	_check(menu != null and menu.scene_file_path == MAIN_MENU, "main menu loaded after saving and returning")
	if menu == null or menu.scene_file_path != MAIN_MENU:
		_finish()
		return
	menu.call("_refresh")
	await process_frame
	var continue_button := menu.get("_continue_button") as Button
	_check(continue_button != null and not continue_button.disabled, "continue is enabled when one slot is valid")
	if continue_button == null:
		_finish()
		return
	continue_button.emit_signal("pressed")
	await process_frame
	var panel := menu.get("_save_slots_panel") as Control
	_check(panel != null and panel.visible, "continue opens the slot panel")
	if panel != null:
		_check(str(panel.call("get_mode")) == "load", "slot panel opens in load mode")
		var slot_two := panel.get_node("Box/Paper/Slot2") as Button
		var slot_three := panel.get_node("Box/Paper/Slot3") as Button
		_check(slot_two != null and not slot_two.disabled, "valid slot is selectable in load mode")
		_check(slot_three != null and slot_three.disabled, "empty slot is disabled in load mode")
		panel.call("close")
		await process_frame
		_check(not panel.visible and not continue_button.disabled, "closing the slot panel restores the menu")

	menu.call("_on_new_game")
	await process_frame
	_check(panel != null and panel.visible, "new journey opens the slot panel")
	if panel != null:
		_check(str(panel.call("get_mode")) == "new", "slot panel opens in new mode")
		var slot_one := panel.get_node("Box/Paper/Slot1") as Button
		var slot_two := panel.get_node("Box/Paper/Slot2") as Button
		var slot_three := panel.get_node("Box/Paper/Slot3") as Button
		_check(
			slot_one != null and slot_two != null and slot_three != null
			and not slot_one.disabled and not slot_two.disabled and not slot_three.disabled,
			"all slots are selectable in new mode"
		)
		slot_two.emit_signal("pressed")
		await process_frame
		var confirm := menu.get("_confirm") as Control
		_check(confirm != null and confirm.visible, "choosing an occupied slot asks before overwriting")
		if confirm != null:
			var confirm_title := confirm.get_node("Box/TitleBar/Title") as Label
			var back := confirm.get_node("Box/BtnBack") as Button
			_check(confirm_title != null and confirm_title.text == "新的旅程", "main menu confirm uses the new-game title")
			_check(back != null and back.has_focus(), "overwrite confirmation defaults to back")
			confirm.call("close")
		await create_timer(0.3).timeout

	menu.call("_on_new_game")
	await process_frame
	_check(panel != null and panel.visible, "new journey reopens the slot panel")
	if panel != null:
		var empty_slot_three := panel.get_node("Box/Paper/Slot3") as Button
		_check(empty_slot_three != null and not empty_slot_three.disabled, "empty slot is selectable for a new game")
		if empty_slot_three != null:
			empty_slot_three.emit_signal("pressed")
	for i in 600:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == "res://scenes/level/game.tscn":
			break
	for i in 90:
		await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/level/game.tscn", "new game opens the game scene")
	_check(int(save_game.get("active_slot")) == 3, "new game activates the chosen slot")
	_check(not bool(save_game.call("has_save", 3)), "starting a new game does not auto-save")

	_finish()


func _backup_slots() -> void:
	had_files.clear()
	for index in SLOT_PATHS.size():
		var path := str(SLOT_PATHS[index])
		var exists := FileAccess.file_exists(path)
		had_files.append(exists)
		if exists:
			DirAccess.copy_absolute(
				ProjectSettings.globalize_path(path),
				ProjectSettings.globalize_path(str(BACKUP_PATHS[index]))
			)


func _restore_slots() -> void:
	var save_game := root.get_node_or_null("SaveGame")
	if save_game != null:
		save_game.set("active_slot", 1)
	for index in SLOT_PATHS.size():
		var path := str(SLOT_PATHS[index])
		var backup := str(BACKUP_PATHS[index])
		if had_files[index] and FileAccess.file_exists(backup):
			DirAccess.copy_absolute(
				ProjectSettings.globalize_path(backup),
				ProjectSettings.globalize_path(path)
			)
		elif not had_files[index] and FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if FileAccess.file_exists(backup):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(backup))
		var temp := path + ".tmp"
		if FileAccess.file_exists(temp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error("MULTI_SAVE_SMOKE_FAIL: " + message)
	else:
		print("OK: ", message)


func _finish(extra: String = "") -> void:
	if finished:
		return
	finished = true
	if not extra.is_empty():
		failures.append(extra)
	_restore_slots()
	if failures.is_empty():
		print("MULTI_SAVE_SMOKE_OK")
	else:
		print("MULTI_SAVE_SMOKE_FAILED count=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)
