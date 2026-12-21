extends SceneTree

# Tab 测试菜单一致性冒烟测试：
# 1. 白桦林地不再挂载旧版 DebugPanel，按 Tab 只打开与其他关卡相同的 TestJump 菜单。
# 2. 白鹿镇、白桦林地、旧版烬冠岛大地图按 Tab 打开的是同一个菜单结构，关闭后恢复场景。

const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://tab_menu_uniform_smoke_backup.json"

const TARGETS := [
	{"key": "white_deer", "scene": "res://scenes/maps/white_deer_town_overworld.tscn"},
	{"key": "birch", "scene": "res://scenes/maps/birch_woodland_overworld.tscn"},
	{"key": "ember_overworld", "scene": "res://scenes/maps/ember_crown_island_overworld.tscn"},
]

var failures: Array[String] = []
var had_save := false
var finished := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	create_timer(90.0).timeout.connect(func() -> void:
		_finish("timeout after 90s")
	)
	var signatures: Dictionary = {}
	for target in TARGETS:
		var signature := await _check_target(target)
		if not signature.is_empty():
			signatures[str(target["key"])] = signature
	if signatures.size() == TARGETS.size():
		var reference: String = str(signatures["white_deer"])
		for key in signatures.keys():
			_check(str(signatures[key]) == reference, "%s: Tab menu structure matches white_deer" % str(key))
	_finish()


func _finish(reason: String = "") -> void:
	if finished:
		return
	finished = true
	if not reason.is_empty():
		failures.append(reason)
	var test_jump := root.get_node_or_null("TestJump")
	if test_jump != null and bool(test_jump.get("is_open")):
		test_jump.call("close_menu")
	paused = false
	_restore_save()
	if failures.is_empty():
		print("TAB_MENU_UNIFORM_SMOKE_OK")
	else:
		for failure in failures:
			push_error("TAB_MENU_FAIL: " + failure)
		print("TAB_MENU_UNIFORM_SMOKE_FAILED count=%d" % failures.size())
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


func _prepare() -> void:
	var g := root.get_node_or_null("Global")
	if g == null:
		return
	g.reset_state()
	g.prologue_intro_seen = true
	g.white_deer_intro_seen = true
	g.coast_intro_seen = true
	g.birch_intro_seen = true
	g.sea_route_intro_seen = true
	g.sacred_valley_intro_seen = true
	g.gareth_talked = true
	g.prologue_completed = true
	g.prologue_travel = false
	g.prologue_scene_spawn = ""
	g.town_return_pending = false
	g.guild_registered = true
	g.profession = "warrior"
	root.get_node("SaveGame").pending_player_data = {}
	paused = false


func _check_target(target: Dictionary) -> String:
	var key := str(target["key"])
	var path := str(target["scene"])
	_prepare()
	var test_jump := root.get_node_or_null("TestJump")
	_check(test_jump != null, "%s: TestJump autoload exists" % key)
	if test_jump == null:
		return ""
	var err := change_scene_to_file(path)
	_check(err == OK, "%s: scene can load" % key)
	if err != OK:
		return ""
	var loaded := false
	for i in 240:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			loaded = true
			break
	_check(loaded, "%s: scene loaded" % key)
	if not loaded:
		return ""
	for i in 6:
		await physics_frame
	await _dismiss_dialogs()
	await process_frame
	_check(not paused, "%s: scene unpaused before Tab" % key)

	var hud := get_first_node_in_group("HUD")
	_check(hud != null, "%s: HUD exists" % key)
	if hud != null:
		_check(hud.get_node_or_null("DebugPanel") == null, "%s: legacy DebugPanel removed" % key)
	_check(current_scene.find_children("DebugPanel", "Control", true, false).is_empty(), "%s: no DebugPanel node in scene" % key)

	await _press_key(KEY_TAB)
	await process_frame
	_check(bool(test_jump.get("is_open")), "%s: Tab opens TestJump menu" % key)
	_check(bool(test_jump.get("overlay").visible), "%s: TestJump overlay visible" % key)
	_check(paused, "%s: scene paused while Tab menu open" % key)

	var signature := _menu_signature(test_jump)
	_check(not signature.is_empty(), "%s: Tab menu signature exists" % key)
	_check(signature.contains("跳转与职业") and signature.contains("技能授予"), "%s: Tab menu has unified page tabs" % key)
	_check(signature.contains("小Boss 直达"), "%s: Tab menu has boss jump section" % key)
	_check(not signature.contains("技能作弊"), "%s: legacy debug cheat UI is not shown" % key)

	await _press_key(KEY_TAB)
	await process_frame
	_check(not bool(test_jump.get("is_open")), "%s: Tab closes TestJump menu" % key)
	_check(not paused, "%s: scene unpaused after Tab menu closes" % key)
	return signature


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


func _menu_signature(test_jump: Node) -> String:
	var overlay := test_jump.get("overlay") as Control
	if overlay == null:
		return ""
	var parts: Array[String] = []
	_collect_texts(overlay, parts)
	parts.sort()
	return "|".join(parts)


func _collect_texts(node: Node, parts: Array[String]) -> void:
	if node is Label:
		var label_text := (node as Label).text.strip_edges()
		if not label_text.is_empty():
			parts.append(label_text)
	elif node is Button:
		var button_text := (node as Button).text.strip_edges()
		if not button_text.is_empty():
			parts.append(button_text)
	elif node is OptionButton:
		var option := node as OptionButton
		for i in option.item_count:
			parts.append(option.get_item_text(i))
	for child in node.get_children():
		_collect_texts(child, parts)


func _dismiss_dialogs() -> void:
	for i in 20:
		var hud := get_first_node_in_group("HUD")
		if hud == null:
			return
		if not bool(hud.get("dialog_active")):
			return
		if hud.has_method("close_dialog"):
			hud.call("close_dialog")
		await process_frame
		await process_frame


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		print("FAIL: ", label)
