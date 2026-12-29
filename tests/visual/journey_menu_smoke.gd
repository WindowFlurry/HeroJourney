extends SceneTree

const MENU := "res://scenes/ui/main_menu.tscn"
const OUT := "res://docs/visual/captures/journey_menu_"
var failed := false


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event, true)
		await process_frame


func _capture(suffix: String) -> void:
	if DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().has("capture"):
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path(OUT + suffix + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	_check(image.save_png(path) == OK, "Screenshot failed: " + path)
	print("MENU_CAPTURE ", suffix, " ", image.get_size())


func _run() -> void:
	if change_scene_to_file(MENU) != OK:
		quit(1)
		return
	await scene_changed
	await process_frame
	var menu = current_scene
	var buttons: Array[Button] = menu._menu_buttons
	var save = root.get_node("SaveGame")
	var has_save: bool = save.has_save()
	var can_continue: bool = has_save and not save.is_outdated()
	var first := 0 if can_continue else 1
	_check(buttons[0].disabled == not can_continue, "Continue availability")
	_check(buttons[first].has_focus(), "Initial keyboard selection")
	_check(buttons.size() == 5, "Expected five actions")
	for b in buttons:
		_check(menu.get_global_rect().encloses(b.get_global_rect()), "Clipped action: " + b.text)
	var state := "saved" if can_continue else "empty"
	await _capture(state)
	await create_timer(0.52).timeout
	await _capture(state + "_motion")
	await _key(KEY_UP)
	_check(buttons[4].has_focus(), "Up should wrap to Quit")
	await _key(KEY_DOWN)
	_check(buttons[first].has_focus(), "Down should skip unavailable Continue")
	buttons[1].grab_focus()
	buttons[1].pressed.emit()
	await process_frame
	var slots_panel: Control = menu.get("_save_slots_panel")
	_check(slots_panel != null and slots_panel.visible, "New journey opens the save slot panel")
	var slot_one: Button = null
	if slots_panel != null:
		slot_one = slots_panel.get_node_or_null("Box/Paper/Slot1") as Button
	_check(slot_one != null and not slot_one.disabled, "Slot 1 can be selected in new mode")
	await _capture("slots")
	if has_save and slot_one != null:
		slot_one.pressed.emit()
		await process_frame
		var back := menu._confirm.get_node("Box/BtnBack") as Button
		_check(menu._confirm.visible and back != null and back.has_focus(), "Cancel should be the safe default")
		await _capture("confirm")
		await _key(KEY_ESCAPE)
		await create_timer(0.3).timeout
		_check(not menu._confirm.visible and buttons[1].has_focus(), "Dismiss overwrite dialog")
	elif slots_panel != null:
		await _key(KEY_ESCAPE)
		await process_frame
		_check(not slots_panel.visible and buttons[1].has_focus(), "Close empty save slot panel")
	for index in [2, 3]:
		var motion := InputEventMouseMotion.new()
		motion.position = buttons[index].get_global_rect().get_center()
		root.push_input(motion, true)
		await process_frame
		_check(buttons[index].has_focus(), "Mouse selection: " + buttons[index].text)
		_check(menu._highlight.position == buttons[index].position, "Sword must follow selection")
		var panel: Control = menu._controls_panel if index == 2 else menu._settings_panel
		for down in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = motion.position
			click.pressed = down
			root.push_input(click, true)
			await process_frame
		_check(panel.visible and buttons[1].disabled, "Open child panel")
		await _key(KEY_ESCAPE)
		_check(not panel.visible and buttons[index].has_focus(), "Restore previous selection")
	print("JOURNEY_MENU_SMOKE_FAILED" if failed else "JOURNEY_MENU_SMOKE_OK", " ", state, " ", root.get_visible_rect().size)
	quit(1 if failed else 0)
