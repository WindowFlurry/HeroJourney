extends SceneTree

# 创作者模式权限冒烟测试：
# 编辑器默认启用；模拟导出版按 Tab 打开密码框，密码正确后本次运行解锁。

const GAME_SCENE := "res://scenes/maps/white_deer_town_overworld.tscn"
const MAIN_MENU := "res://scenes/ui/main_menu.tscn"

var failures: Array[String] = []
var finished := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var test_jump := root.get_node_or_null("TestJump")
	_check(test_jump != null, "TestJump autoload exists")
	if test_jump == null:
		_finish()
		return
	var global := root.get_node_or_null("Global")
	var save_game := root.get_node_or_null("SaveGame")
	_check(global != null and save_game != null, "Global and SaveGame autoloads exist")
	if global != null:
		global.call("reset_state")
		global.set("prologue_intro_seen", true)
		global.set("white_deer_intro_seen", true)
		global.set("prologue_completed", true)
		global.set("guild_registered", true)
	if save_game != null:
		save_game.set("pending_player_data", {})
	paused = false
	var err := change_scene_to_file(GAME_SCENE)
	_check(err == OK, "creator test scene loads")
	if err == OK:
		await _wait_scene(GAME_SCENE)
		await _dismiss_dialogs()
	await process_frame
	_check(not paused, "test scene starts unpaused")
	var player := get_first_node_in_group("Player") as Node2D
	_check(player != null, "test scene contains the player")

	_check(test_jump.get("overlay") == null, "TestJump creates no UI before activation")
	test_jump.set("_simulate_packaged_build", false)
	test_jump.set("_creator_unlocked", false)
	_check(
		bool(test_jump.call("_creator_tools_enabled")) == OS.has_feature("editor"),
		"editor environment grants creator tools by default"
	)

	test_jump.set("_simulate_packaged_build", true)
	test_jump.set("_creator_unlocked", false)
	_check(not bool(test_jump.call("_creator_tools_enabled")), "packaged runtime starts locked")
	_check(test_jump.get("overlay") == null, "locked runtime has no menu UI")
	_check(test_jump.get("password_overlay") == null, "locked runtime creates no password UI before Tab")
	await _press_key(KEY_TAB)
	var password_overlay := test_jump.get("password_overlay") as Control
	var password_input := test_jump.get("password_input") as LineEdit
	var password_error := test_jump.get("password_error") as Label
	_check(password_overlay != null and password_overlay.visible, "locked Tab opens the password prompt")
	_check(password_input != null and password_input.has_focus(), "password input receives focus")
	_check(test_jump.get("overlay") == null, "password prompt does not create test menu UI")
	_check(not bool(test_jump.get("is_open")), "locked Tab does not open the menu")
	_check(paused, "password prompt pauses the game")
	_check(player == null or bool(player.get("input_locked")), "password prompt locks player input")
	test_jump.call("open_menu")
	_check(
		not bool(test_jump.get("is_open")) and test_jump.get("overlay") == null,
		"locked direct open_menu call is rejected"
	)

	password_input.text = "wrong-password"
	password_input.text_submitted.emit(password_input.text)
	await process_frame
	_check(not bool(test_jump.get("_creator_unlocked")), "wrong password keeps creator mode locked")
	_check(password_overlay.visible, "wrong password keeps the prompt open")
	_check(password_error != null and password_error.visible, "wrong password shows an error")
	_check(test_jump.get("overlay") == null, "wrong password does not create test menu UI")

	await _press_key(KEY_ESCAPE)
	_check(not password_overlay.visible, "Esc closes the password prompt")
	_check(not paused, "closing the password prompt restores unpaused state")
	_check(player == null or not bool(player.get("input_locked")), "closing the password prompt restores player input")
	_check(not bool(test_jump.get("_creator_unlocked")), "canceling the password prompt keeps creator mode locked")

	await _press_key(KEY_TAB)
	_check(password_overlay.visible, "Tab reopens the password prompt")
	var constants: Dictionary = test_jump.get_script().get_script_constant_map()
	var creator_password := str(constants.get("CREATOR_PASSWORD", ""))
	_check(not creator_password.is_empty(), "creator password constant exists")
	password_input.text = creator_password
	password_input.text_submitted.emit(password_input.text)
	await process_frame
	_check(bool(test_jump.get("_creator_unlocked")), "correct password unlocks creator mode")
	_check(not password_overlay.visible, "correct password closes the prompt")
	var overlay := test_jump.get("overlay") as Control
	_check(overlay != null and overlay.visible, "unlock creates and opens the menu")
	_check(bool(test_jump.get("is_open")) and paused, "unlocked menu pauses the game")
	var overlay_id := overlay.get_instance_id() if overlay != null else 0
	test_jump.call("_ensure_ui")
	overlay = test_jump.get("overlay") as Control
	_check(overlay != null and overlay.get_instance_id() == overlay_id, "ensure_ui is idempotent")
	_check(player != null and bool(player.get("input_locked")), "creator menu locks player input")

	await _press_key(KEY_TAB)
	_check(not bool(test_jump.get("is_open")) and overlay != null and not overlay.visible, "Tab closes creator menu")
	_check(not paused, "closing creator menu restores unpaused state")
	_check(player == null or not bool(player.get("input_locked")), "closing creator menu restores player input")

	await _press_key(KEY_TAB)
	_check(bool(test_jump.get("is_open")) and paused, "Tab reopens unlocked creator menu")
	await _press_key(KEY_ESCAPE)
	_check(not bool(test_jump.get("is_open")) and not paused, "Esc closes creator menu")

	paused = true
	await process_frame
	await _press_key(KEY_TAB)
	_check(bool(test_jump.get("is_open")) and paused, "creator menu opens from an already-paused game")
	await _press_key(KEY_TAB)
	_check(not bool(test_jump.get("is_open")) and paused, "closing restores the previous paused state")
	paused = false

	test_jump.set("_creator_unlocked", false)
	_check(not bool(test_jump.call("_creator_tools_enabled")), "unlock state can be cleared for a fresh run")
	test_jump.call("open_menu")
	_check(not bool(test_jump.get("is_open")), "re-locked runtime rejects direct open_menu calls")
	await _press_key(KEY_TAB)
	_check(password_overlay != null and password_overlay.visible, "re-locked Tab opens the password prompt again")
	_check(not bool(test_jump.get("is_open")), "re-locked Tab does not open the menu without a password")
	await _press_key(KEY_ESCAPE)

	paused = false
	var main_err := change_scene_to_file(MAIN_MENU)
	_check(main_err == OK, "main menu loads for Tab pass-through test")
	if main_err == OK:
		await _wait_scene(MAIN_MENU)
		await process_frame
		await _press_key(KEY_TAB)
		_check(password_overlay == null or not password_overlay.visible, "main menu Tab does not open the password prompt")
		_check(not bool(test_jump.get("is_open")), "main menu Tab does not open the creator menu")

	_finish()


func _press_key(keycode: Key) -> void:
	var press := InputEventKey.new()
	press.physical_keycode = keycode
	press.keycode = keycode
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	var release := InputEventKey.new()
	release.physical_keycode = keycode
	release.keycode = keycode
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame


func _wait_scene(path: String) -> void:
	for i in 240:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			await physics_frame
			return
	_check(false, "scene did not load: " + path)


func _dismiss_dialogs() -> void:
	for i in 12:
		var hud := get_first_node_in_group("HUD")
		if hud == null or not bool(hud.get("dialog_active")):
			return
		hud.call("close_dialog")
		await process_frame
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error("CREATOR_ACCESS_FAIL: " + message)
	else:
		print("OK: ", message)


func _finish() -> void:
	if finished:
		return
	finished = true
	var test_jump := root.get_node_or_null("TestJump")
	if test_jump != null:
		if bool(test_jump.get("is_open")):
			test_jump.call("close_menu")
		var password_overlay := test_jump.get("password_overlay") as Control
		if password_overlay != null and password_overlay.visible:
			test_jump.call("_close_password_prompt")
		test_jump.set("_simulate_packaged_build", false)
		test_jump.set("_creator_unlocked", false)
	paused = false
	if failures.is_empty():
		print("CREATOR_ACCESS_SMOKE_OK")
	else:
		print("CREATOR_ACCESS_SMOKE_FAILED count=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)
