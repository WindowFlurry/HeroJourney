extends SceneTree

const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://minimap_smoke_save_backup.json"
const GRAYFIR := "res://scenes/maps/grayfir_village_overworld.tscn"
const BIRCH_WOODLAND := "res://scenes/maps/birch_woodland_overworld.tscn"

var failures: Array[String] = []
var had_save := false
var global
var save_game
var minimap_data
var controller
var settings
var bounty_system


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	global = root.get_node_or_null("Global")
	save_game = root.get_node_or_null("SaveGame")
	minimap_data = root.get_node_or_null("MinimapData")
	controller = root.get_node_or_null("MinimapController")
	settings = root.get_node_or_null("Settings")
	bounty_system = root.get_node_or_null("BountySystem")
	_check(global != null, "Global autoload missing")
	_check(save_game != null, "SaveGame autoload missing")
	_check(minimap_data != null, "MinimapData autoload missing")
	_check(controller != null, "MinimapController autoload missing")
	_check(settings != null, "Settings autoload missing")
	_check(bounty_system != null, "BountySystem autoload missing")
	if failures.is_empty():
		_test_data_integrity()
		await _test_grayfir_runtime()
		await _test_birch_boss_state()
	_finish()


func _test_data_integrity() -> void:
	global.reset_state()
	_check(InputMap.has_action("world_map"), "world_map input action exists")
	_check(settings != null and str(settings.call("binding_text", "world_map")) == "M", "world_map defaults to M")
	var expected_regions := {
		"res://scenes/level/game.tscn": "grayfir_village",
		"res://scenes/maps/route_101_overworld.tscn": "route_101",
		"res://scenes/maps/sacred_valley_overworld.tscn": "sacred_valley",
		"res://scenes/maps/route_110_overworld.tscn": "route_110",
		"res://scenes/maps/white_deer_town_overworld.tscn": "white_deer_town",
		"res://scenes/maps/route_120_overworld.tscn": "route_120",
		"res://scenes/maps/birch_woodland_overworld.tscn": "birch_woodland",
		"res://scenes/maps/route_130_overworld.tscn": "route_130",
		"res://scenes/monastery/monastery.tscn": "monastery",
		"res://scenes/maps/route_140_overworld.tscn": "route_140",
		"res://scenes/coast/coast.tscn": "coast",
		"res://scenes/coast/sea_route.tscn": "sea_route",
		"res://scenes/coast/final_island.tscn": "final_island",
		"res://scenes/maps/ember_crown_island_overworld.tscn": "ember_crown_island",
	}
	for path in expected_regions:
		_check(
			minimap_data.region_id_for_scene(path) == str(expected_regions[path]),
			"scene maps to minimap region: %s" % path
		)
	_check(minimap_data.all_region_ids().size() >= 20, "minimap data covers all gameplay regions")
	for region_id in minimap_data.all_region_ids():
		var region: Dictionary = minimap_data.get_region(region_id)
		var bounds: Rect2 = region.get("bounds", Rect2())
		_check(not str(region.get("name", "")).is_empty(), "%s has a display name" % region_id)
		_check(bounds.size.x > 0.0 and bounds.size.y > 0.0, "%s has valid bounds" % region_id)
		var objective: Dictionary = minimap_data.objective_for(region_id, bounds.get_center())
		_check(not objective.is_empty(), "%s has a main objective" % region_id)
		if not objective.is_empty():
			var objective_pos: Vector2 = objective.get("pos", Vector2.INF)
			var nearest := Vector2(
				clampf(objective_pos.x, bounds.position.x, bounds.end.x),
				clampf(objective_pos.y, bounds.position.y, bounds.end.y)
			)
			_check(nearest.distance_to(objective_pos) <= 0.01, "%s objective is inside region bounds" % region_id)
		var markers: Array[Dictionary] = minimap_data.build_markers(region_id, {"active": false, "phase": 1})
		_check(not markers.is_empty(), "%s exposes navigation markers" % region_id)
	_test_optional_bounty_markers()


func _test_optional_bounty_markers() -> void:
	if bounty_system == null:
		return
	bounty_system.reset_state(false)
	for index in 3:
		bounty_system.slots[index] = {
			"slot_index": index,
			"state": bounty_system.STATE_ACTIVE,
			"title": "测试悬赏 %d" % (index + 1),
			"region_id": "route_110",
			"target_id": "test_target",
			"level_index": 0,
			"kind": "normal",
		}
	bounty_system.tracked_slot = 0
	var markers: Array[Dictionary] = minimap_data.build_markers("route_110", {"active": false, "phase": 1})
	var optional: Array[Dictionary] = []
	for marker in markers:
		if str(marker.get("kind", "")) == "optional":
			optional.append(marker)
	_check(optional.size() == 2, "only two optional bounty icons are shown")
	_check(optional.size() > 0 and bool(optional[0].get("tracked", false)), "tracked bounty icon is highlighted")
	bounty_system.reset_state(false)


func _test_grayfir_runtime() -> void:
	global.reset_state()
	global.prologue_intro_seen = true
	global.prologue_completed = true
	global.prologue_travel = false
	global.prologue_scene_spawn = ""
	var loaded: bool = await _load_scene(GRAYFIR)
	if not loaded:
		return
	await create_timer(0.25).timeout
	_check(controller.get_current_region_id() == "grayfir_village", "controller enters grayfir region")
	_check(controller.local_layer.layer == 2, "local minimap stays below HUD panels")
	_check(controller.full_map_layer.layer == 100, "full map renders above pause menu")
	_check(controller.minimap_view.visible, "local minimap visible in gameplay")
	var state: Dictionary = controller.get_state()
	_check(str((state.get("region", {}) as Dictionary).get("name", "")) == "灰杉村", "minimap title uses region name")
	_check(str((state.get("objective", {}) as Dictionary).get("name", "")) == "加雷斯爵士", "minimap tracks initial main objective")
	_check(_has_marker(state, "exit", "north"), "grayfir minimap shows north exit")
	_check(_has_marker(state, "safe", "home"), "grayfir minimap shows home save point")
	_check((state.get("explored", {}) as Dictionary).size() > 0, "initial exploration cells are revealed")
	_check(bool(state.get("safe_zone", false)), "safe region is marked on minimap")

	var player := get_first_node_in_group("Player") as Node2D
	_check(player != null, "grayfir player exists")
	if player != null:
		var before_cells := (global.explored_regions.get("grayfir_village", []) as Array).size()
		player.global_position = Vector2(760, 420)
		controller.refresh_now()
		var after_cells := (global.explored_regions.get("grayfir_village", []) as Array).size()
		_check(after_cells > before_cells, "moving reveals new minimap exploration cells")
		player.global_position = Vector2(560, 249)
		controller.refresh_now()
		_check(global.last_safe_marker == "grayfir_village:plaza_fire", "entering safe point records last safe marker")

	global.gareth_talked = true
	global.profession = "warrior"
	controller.refresh_now()
	state = controller.get_state()
	_check(str((state.get("objective", {}) as Dictionary).get("name", "")) == "训练木桩", "objective marker updates with quest flags")
	global.village_attack_started = true
	global.east_gate_cleared = false
	controller.refresh_now()
	_check((controller.get_state().get("danger_rects", []) as Array).size() > 0, "village assault adds red danger square")
	global.east_gate_cleared = true
	controller.refresh_now()
	_check((controller.get_state().get("danger_rects", []) as Array).is_empty(), "cleared assault removes red danger square")

	_check(global.minimap_mode == "local", "minimap defaults to local follow mode")
	controller.minimap_view.emit_signal("toggle_requested")
	_check(global.minimap_mode == "fixed", "clicking local minimap toggles follow/fixed mode")
	controller.toggle_mode()
	_check(global.minimap_mode == "local", "mode switches back to local follow")

	controller.open_full_map()
	_check(controller.is_full_map_open(), "M/open opens full map")
	_check(paused, "full map pauses gameplay")
	_check(controller.full_map_view.visible and not controller.minimap_view.visible, "full map replaces local minimap while open")
	var mode_label := controller.full_map_view.get_node("Panel/ModeLabel") as Label
	_check(mode_label != null and mode_label.text == "局部跟随", "full map shows current follow mode")
	controller.full_map_view.emit_signal("mode_toggle_requested")
	_check(mode_label != null and mode_label.text == "固定区域图", "full map click toggle updates fixed region mode")
	controller.close_full_map()
	_check(not paused, "closing full map restores running state")
	_check(not controller.full_map_view.visible and controller.minimap_view.visible, "closing full map restores local minimap")

	await _tap_key(KEY_M)
	_check(controller.is_full_map_open(), "M key opens the full map")
	await _tap_key(KEY_M)
	_check(not controller.is_full_map_open() and not paused, "M key closes the full map")
	await _tap_key(KEY_M)
	_check(controller.is_full_map_open(), "M key reopens the full map")
	await _tap_key(KEY_ESCAPE)
	_check(not controller.is_full_map_open() and not paused, "Esc closes the full map without opening pause menu")

	paused = true
	controller.open_full_map()
	controller.close_full_map()
	_check(paused, "closing full map preserves an existing pause state")
	paused = false

	var saved_state := {
		"inventory": global.inventory.duplicate(true),
		"flags": {"profession": "warrior"},
	}
	global.apply_save_data(saved_state)
	global.explored_regions["grayfir_village"] = [1, 2, 3, 4]
	global.minimap_mode = "fixed"
	global.last_safe_marker = "grayfir_village:plaza_fire"
	save_game.save_game("小地图测试")
	var raw := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed = JSON.parse_string(raw)
	_check(parsed is Dictionary, "save file is valid JSON")
	if parsed is Dictionary:
		_check(parsed.has("explored_regions"), "save stores explored_regions")
		_check(str(parsed.get("minimap_mode", "")) == "fixed", "save stores minimap_mode")
		_check(str(parsed.get("last_safe_marker", "")) == "grayfir_village:plaza_fire", "save stores last_safe_marker")
	global.reset_state()
	_check(global.explored_regions.is_empty() and global.minimap_mode == "local", "reset clears minimap state")
	_check(save_game.load_into_global(), "minimap save round-trip loads")
	_check(int(global.explored_regions.get("grayfir_village", []).size()) == 4, "explored grid restores from save")
	_check(global.minimap_mode == "fixed", "minimap mode restores from save")
	_check(global.last_safe_marker == "grayfir_village:plaza_fire", "last safe marker restores from save")


func _test_birch_boss_state() -> void:
	global.reset_state()
	global.prologue_intro_seen = true
	global.prologue_completed = true
	global.bridge_repaired = true
	global.bridge_repair_stage = 3
	global.boss_defeated = false
	global.birch_intro_seen = true
	var loaded: bool = await _load_scene(BIRCH_WOODLAND)
	if not loaded:
		return
	await create_timer(0.35).timeout
	var player := get_first_node_in_group("Player") as Node2D
	if player != null:
		player.global_position = Vector2(520, 1330)
	await create_timer(0.85).timeout
	controller.refresh_now()
	var state: Dictionary = controller.get_state()
	_check(controller.get_current_region_id() == "birch_woodland", "controller enters birch woodland")
	_check(bool(state.get("boss_present", false)), "birch minimap exposes boss marker")
	_check(bool(state.get("boss_active", false)), "boss activation is reflected on minimap")
	_check(_has_marker(state, "boss", "birch_boss"), "active boss marker exists")
	_check(str((state.get("objective", {}) as Dictionary).get("name", "")) == "灰袍守林人 · 莫尔", "birch objective points to active boss")
	_check(not _has_kind(state, "optional"), "boss fight hides optional bounty markers")
	_check(not _has_kind(state, "facility"), "boss fight hides side facility markers")


func _load_scene(path: String) -> bool:
	var err := change_scene_to_file(path)
	if err != OK:
		_check(false, "failed to load scene %s" % path)
		return false
	for i in 180:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			await process_frame
			await process_frame
			return true
	_check(false, "scene load timed out: %s" % path)
	return false


func _tap_key(keycode: Key) -> void:
	var press := InputEventKey.new()
	press.keycode = keycode
	press.physical_keycode = keycode
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	var release := InputEventKey.new()
	release.keycode = keycode
	release.physical_keycode = keycode
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame
	await process_frame


func _has_marker(state: Dictionary, kind: String, marker_id: String) -> bool:
	for marker in state.get("markers", []):
		if marker is Dictionary and str(marker.get("kind", "")) == kind and str(marker.get("id", "")) == marker_id:
			return true
	return false


func _has_kind(state: Dictionary, kind: String) -> bool:
	for marker in state.get("markers", []):
		if marker is Dictionary and str(marker.get("kind", "")) == kind:
			return true
	return false


func _backup_save() -> void:
	had_save = FileAccess.file_exists(SAVE_PATH)
	if had_save:
		DirAccess.copy_absolute(
			ProjectSettings.globalize_path(SAVE_PATH),
			ProjectSettings.globalize_path(SAVE_BACKUP)
		)


func _restore_save() -> void:
	if had_save and FileAccess.file_exists(SAVE_BACKUP):
		DirAccess.copy_absolute(
			ProjectSettings.globalize_path(SAVE_BACKUP),
			ProjectSettings.globalize_path(SAVE_PATH)
		)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
	elif not had_save and FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _finish() -> void:
	paused = false
	if controller != null and controller.is_full_map_open():
		controller.close_full_map()
	_restore_save()
	if failures.is_empty():
		print("MINIMAP_SMOKE_OK")
	else:
		for failure in failures:
			push_error("MINIMAP_SMOKE_FAIL: " + failure)
		print("MINIMAP_SMOKE_FAILED count=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
