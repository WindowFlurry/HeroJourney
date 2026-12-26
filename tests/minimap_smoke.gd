extends SceneTree

const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://minimap_smoke_save_backup.json"
const GRAYFIR := "res://scenes/maps/grayfir_village_overworld.tscn"
const WHITE_DEER := "res://scenes/maps/white_deer_town_overworld.tscn"
const ROUTE_101 := "res://scenes/maps/route_101_overworld.tscn"
const ROUTE_110 := "res://scenes/maps/route_110_overworld.tscn"
const BIRCH_WOODLAND := "res://scenes/maps/birch_woodland_overworld.tscn"

var failures: Array[String] = []
var had_save := false
var global
var save_game
var minimap_data
var controller
var settings
var bounty_system
var bounty_catalog
var music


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
	bounty_catalog = root.get_node_or_null("BountyCatalog")
	music = root.get_node_or_null("Music")
	_check(global != null, "Global autoload missing")
	_check(save_game != null, "SaveGame autoload missing")
	_check(minimap_data != null, "MinimapData autoload missing")
	_check(controller != null, "MinimapController autoload missing")
	_check(settings != null, "Settings autoload missing")
	_check(bounty_system != null, "BountySystem autoload missing")
	_check(bounty_catalog != null, "BountyCatalog autoload missing")
	_check(music != null, "Music autoload missing")
	if failures.is_empty():
		_test_data_integrity()
		_test_world_overview_data()
		await _test_grayfir_runtime()
		await _test_rest_point_teleport()
		await _test_white_deer_details()
		await _test_route_runtime()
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
	_check(minimap_data.all_region_ids().size() == 23, "minimap data covers all 23 local regions")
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
			var target_world_id := str(objective.get("target_world_id", ""))
			_check(
				not target_world_id.is_empty() and not minimap_data.get_world_area(target_world_id).is_empty(),
				"%s objective has a valid target_world_id" % region_id
			)
		var markers: Array[Dictionary] = minimap_data.build_markers(region_id, {"active": false, "phase": 1})
		if region_id == "sea_route":
			_check(markers.is_empty(), "sea route minimap keeps only its destination objective")
		else:
			_check(not markers.is_empty(), "%s exposes navigation markers" % region_id)
		for raw_safe in region.get("safes", []):
			if not (raw_safe is Dictionary):
				continue
			var safe_id := str((raw_safe as Dictionary).get("id", ""))
			var destination_scene: String = minimap_data.scene_path_for_region(region_id)
			_check(not destination_scene.is_empty(), "%s rest point region has a destination scene" % region_id)
			_check(
				minimap_data.region_id_for_scene(destination_scene) == region_id,
				"%s rest point destination maps back to the same region" % region_id
			)
			var arrival: Vector2 = minimap_data.rest_point_arrival_position(region_id, safe_id)
			_check(bounds.has_point(arrival), "%s rest point %s arrival is inside bounds" % [region_id, safe_id])
	var sea_region: Dictionary = minimap_data.get_region("sea_route")
	_check((sea_region.get("roads", []) as Array).is_empty(), "sea route has no minimap route guide line")
	var sea_objective: Dictionary = minimap_data.objective_for("sea_route", Vector2.ZERO)
	_check(str(sea_objective.get("name", "")) == "烬冠岛", "sea route keeps the ember crown destination marker")
	_check(not bool(sea_objective.get("clamp_to_edge", true)), "sea route destination does not point from the map edge")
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


func _test_world_overview_data() -> void:
	global.reset_state()
	_check(minimap_data.WORLD_AREAS.size() == 7, "world overview defines 7 areas")
	_check(minimap_data.WORLD_ROUTES.size() == 6, "world overview defines 6 routes")
	var expected_names := {
		"灰杉村": true, "神谕山谷": true, "白鹿镇": true, "白桦林地": true,
		"失誓修道院": true, "赤烬海岸": true, "烬冠岛": true,
	}
	var actual_names := {}
	var area_count := 0
	var route_count := 0
	for region_id in minimap_data.all_region_ids():
		var world_id: String = minimap_data.world_area_id_for_region(region_id)
		var route_id: String = minimap_data.route_id_for_region(region_id)
		_check(world_id.is_empty() != route_id.is_empty(), "%s belongs to exactly one area or route" % region_id)
		if not world_id.is_empty():
			area_count += 1
		if not route_id.is_empty():
			route_count += 1
	for raw in minimap_data.WORLD_AREAS:
		var area: Dictionary = raw
		actual_names[str(area.get("name", ""))] = true
	_check(actual_names.size() == 7, "7 unique world area names exist")
	for name in expected_names:
		_check(actual_names.has(name), "world area exists: %s" % name)
	_check(area_count == 17, "17 local regions belong to world areas")
	_check(route_count == 6, "6 local regions are roads or sea routes")

	var grayfir_pos: Vector2 = minimap_data.get_world_area("grayfir").get("pos", Vector2.ZERO)
	var sacred_pos: Vector2 = minimap_data.get_world_area("sacred_valley").get("pos", Vector2.ZERO)
	var white_deer_pos: Vector2 = minimap_data.get_world_area("white_deer").get("pos", Vector2.ZERO)
	var birch_pos: Vector2 = minimap_data.get_world_area("birch_woodland").get("pos", Vector2.ZERO)
	var monastery_pos: Vector2 = minimap_data.get_world_area("monastery").get("pos", Vector2.ZERO)
	var coast_pos: Vector2 = minimap_data.get_world_area("coast").get("pos", Vector2.ZERO)
	var final_pos: Vector2 = minimap_data.get_world_area("final_island").get("pos", Vector2.ZERO)

	_check_route("route_101", "grayfir", "sacred_valley")
	_check_route("route_110", "grayfir", "white_deer")
	_check_route("route_120", "white_deer", "birch_woodland")
	_check_route("route_130", "white_deer", "monastery")
	_check_route("route_140", "white_deer", "coast")
	_check_route("sea_route", "white_deer", "final_island")
	_check(sacred_pos.y < grayfir_pos.y, "101 is north of grayfir")
	_check(white_deer_pos.x > grayfir_pos.x, "110 runs east to white deer")
	_check(birch_pos.y > white_deer_pos.y, "120 is south of white deer")
	_check(monastery_pos.y < white_deer_pos.y, "130 is north of white deer")
	_check(coast_pos.x > white_deer_pos.x, "140 is east of white deer")
	_check(final_pos.x > coast_pos.x and final_pos.y > coast_pos.y, "final island sits offshore to the southeast")
	var sea_route: Dictionary = minimap_data.get_world_route("sea_route")
	_check(str(sea_route.get("kind", "")) == "sea", "sea route uses sea kind")
	_check(str(sea_route.get("unlock_condition", "")) == "dock_unlocked", "sea route uses dock unlock condition")

	_check(minimap_data.detail_region_for_world("grayfir", "blacksmith") == "blacksmith", "current interior opens actual local map")
	_check(minimap_data.detail_region_for_world("grayfir", "white_deer_town") == "grayfir_village", "visited noncurrent area opens default ground map")
	_check(minimap_data.detail_region_for_world("final_island", "ember_crown_island") == "ember_crown_island", "ember crown opens its current local map")

	global.reset_state()
	_check(not minimap_data.is_world_area_unlocked("final_island"), "final island starts locked")
	_check(not minimap_data.is_world_area_visited("grayfir"), "world area starts unvisited")
	global.explored_regions["blacksmith"] = []
	_check(minimap_data.is_world_area_visited("grayfir"), "interior exploration marks world area visited")
	global.final_route_unlocked = true
	_check(minimap_data.is_world_area_unlocked("final_island"), "final route flag unlocks final island")

	global.reset_state()
	global.explored_regions["grayfir_village"] = [0]
	var objective: Dictionary = minimap_data.objective_for("grayfir_village", Vector2.ZERO)
	var world_state: Dictionary = minimap_data.build_world_overview_state("grayfir_village", objective)
	_check(world_state.get("areas", []).size() == 7, "overview state contains 7 areas")
	_check(world_state.get("routes", []).size() == 6, "overview state contains 6 routes")
	_check(str(world_state.get("current_world_id", "")) == "grayfir", "overview identifies current world area")
	_check(str(world_state.get("current_route_id", "")) == "", "region play has no current route")
	_check(str(world_state.get("goal_world_id", "")) == "grayfir", "overview carries objective target world")
	var grayfir_area := _find_area(world_state, "grayfir")
	_check(bool(grayfir_area.get("current", false)), "current area is marked current")
	_check(bool(grayfir_area.get("goal", false)), "goal world is marked goal")
	_check(bool(grayfir_area.get("clickable", false)), "current area is clickable")
	var final_area := _find_area(world_state, "final_island")
	_check(not bool(final_area.get("unlocked", true)), "locked final island state is kept")
	var locked_sea_route := _find_route(world_state, "sea_route")
	_check(not bool(locked_sea_route.get("unlocked", true)), "locked sea route is shown as locked")
	for route in world_state.get("routes", []):
		_check(route.get("pts", PackedVector2Array()).size() >= 2, "route %s has world geometry" % str(route.get("id", "")))
	for route_id in ["route_101", "route_110", "route_120", "route_130", "route_140"]:
		var road := _find_route(world_state, route_id)
		_check(bool(road.get("unlocked", false)) and bool(road.get("clickable", false)), "%s stays openable outside its own region" % route_id)
	_check(not bool(locked_sea_route.get("clickable", true)), "locked sea route cannot be opened")

	var route_state: Dictionary = minimap_data.build_world_overview_state("route_101", {})
	_check(str(route_state.get("current_world_id", "x")) == "", "road play does not mark an area current")
	_check(str(route_state.get("current_route_id", "")) == "route_101", "road play marks current route")
	var route_101 := _find_route(route_state, "route_101")
	_check(bool(route_101.get("current", false)) and bool(route_101.get("clickable", false)), "current route is highlighted and clickable")
	var other_road := _find_route(route_state, "route_110")
	_check(bool(other_road.get("clickable", false)), "another road stays clickable while on a road")
	for area in route_state.get("areas", []):
		_check(not bool(area.get("current", true)), "no world area is highlighted while on a road")
	var final_current_state: Dictionary = minimap_data.build_world_overview_state("final_island", {})
	var final_current_area := _find_area(final_current_state, "final_island")
	_check(bool(final_current_area.get("current", false)), "current final island is highlighted even without unlock flag")
	_check(bool(final_current_area.get("clickable", false)), "current final island stays clickable")

	global.reset_state()
	global.explored_regions["grayfir_village"] = [0]
	var hub_objective: Dictionary = minimap_data.objective_for("grayfir_hub", Vector2.ZERO)
	var hub_state := {
		"region_id": "grayfir_hub",
		"player_visible": true,
		"objective": hub_objective,
	}
	var same_world_detail: Dictionary = minimap_data.build_region_detail_state("grayfir_village", hub_state)
	_check(not bool(same_world_detail.get("player_visible", true)), "noncurrent detail hides player arrow")
	_check(not (same_world_detail.get("objective", {}) as Dictionary).is_empty(), "noncurrent detail keeps objective for its own world")
	_check(not bool(same_world_detail.get("boss_active", true)), "noncurrent detail hides live boss state")
	_check(int(same_world_detail.get("boss_phase", 0)) == 1, "noncurrent detail resets boss phase")
	var other_world_detail: Dictionary = minimap_data.build_region_detail_state("white_deer_town", hub_state)
	_check((other_world_detail.get("objective", {}) as Dictionary).is_empty(), "noncurrent detail hides unrelated objective")
	var current_detail: Dictionary = minimap_data.build_region_detail_state("grayfir_hub", hub_state)
	_check(bool(current_detail.get("player_visible", false)), "current detail keeps player arrow")
	_check(bool(current_detail.get("is_current_region", false)), "current detail identifies current region")
	_check(not (current_detail.get("objective", {}) as Dictionary).is_empty(), "current detail keeps current objective")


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
	var task_panel := controller.minimap_view.get_node("TaskPanel") as Control
	var task_label := task_panel.get_node("TaskLabel") as Label
	_check(task_panel.visible and task_panel.position.y >= controller.minimap_view.size.y, "task hint sits below the minimap")
	_check(task_panel.position.x == 0 and task_panel.size.x == controller.minimap_view.size.x, "task edges align with map")
	var old_keys := InputMap.action_get_events("quest_log")
	var new_key := InputEventKey.new()
	new_key.keycode = KEY_K
	InputMap.action_erase_events("quest_log")
	InputMap.action_add_event("quest_log", new_key)
	settings.bindings_changed.emit()
	_check(controller.minimap_view._journal_key.text == "K", "quest key follows bindings")
	InputMap.action_erase_events("quest_log")
	for event in old_keys:
		InputMap.action_add_event("quest_log", event)
	settings.bindings_changed.emit()
	_check(task_label.text.contains("加雷斯"), "task hint shows the current objective")
	_check(_has_marker(state, "exit", "north"), "grayfir minimap shows north exit")
	_check(_has_marker(state, "safe", "home"), "grayfir minimap shows home save point")
	_check(global.is_rest_point_unlocked("grayfir_village", "home"), "starting near home unlocks the rest point")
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
		_check(global.is_rest_point_unlocked("grayfir_village", "plaza_fire"), "entering safe point unlocks fast travel")

	global.gareth_talked = true
	controller.refresh_now()
	_check(task_label.text.contains("神谕山径") and not task_label.text.contains("101"), "task uses the unnumbered route name")
	global.profession = "warrior"
	controller.refresh_now()
	state = controller.get_state()
	_check(str((state.get("objective", {}) as Dictionary).get("name", "")) == "训练木桩", "objective marker updates with quest flags")
	_check(task_label.text.contains("训练木桩"), "training replaces first objective immediately")
	global.village_attack_started = true
	global.east_gate_cleared = false
	controller.refresh_now()
	_check((controller.get_state().get("danger_rects", []) as Array).size() > 0, "village assault adds red danger square")
	global.east_gate_cleared = true
	controller.refresh_now()
	_check((controller.get_state().get("danger_rects", []) as Array).is_empty(), "cleared assault removes red danger square")

	_check(global.minimap_mode == "local", "minimap defaults to local follow mode")
	_check(not controller.has_method("toggle_mode"), "old fixed/local toggle is removed")
	_check(controller.minimap_view.has_signal("open_full_map_requested"), "HUD minimap requests the full map")
	_check(not controller.minimap_view.has_signal("toggle_requested"), "HUD no longer toggles fixed mode")
	var hud_mode := controller.minimap_view.get_node("ModeLabel") as Label
	var hud_hint := controller.minimap_view.get_node("FooterHint") as Label
	_check(hud_mode != null and hud_mode.text == "局部", "HUD always shows local follow")
	_check(hud_hint != null and hud_hint.text == "M 地区总览", "HUD footer points to the world overview")
	var bindings := InputMap.action_get_events("world_map")
	var rebound := InputEventKey.new()
	rebound.keycode = KEY_N
	InputMap.action_erase_events("world_map")
	InputMap.action_add_event("world_map", rebound)
	settings.bindings_changed.emit()
	_check(hud_hint.text == "N 地区总览", "minimap reflects a rebind without loading another map")
	controller.open_full_map()
	_check(controller.full_map_view.close_hint_label.text == "N 关闭", "current region detail reflects the map binding")
	controller.back_to_overview()
	_check(controller.full_map_view.close_hint_label.text == "N / Esc 关闭", "overview reflects the map binding")
	controller.close_full_map()
	InputMap.action_erase_events("world_map")
	for binding in bindings:
		InputMap.action_add_event("world_map", binding)
	settings.bindings_changed.emit()

	var mouse_bindings := InputMap.action_get_events("world_map")
	var mouse_binding := InputEventMouseButton.new()
	mouse_binding.button_index = MOUSE_BUTTON_MIDDLE
	InputMap.action_erase_events("world_map")
	InputMap.action_add_event("world_map", mouse_binding)
	settings.bindings_changed.emit()
	_check(str(settings.call("binding_text", "world_map")) == "鼠标中键", "minimap accepts a mouse-button binding")
	var mouse_press := InputEventMouseButton.new()
	mouse_press.button_index = MOUSE_BUTTON_MIDDLE
	mouse_press.pressed = true
	mouse_press.position = Vector2(240, 135)
	Input.parse_input_event(mouse_press)
	await process_frame
	_check(controller.is_full_map_open(), "mouse-bound world_map opens the full map")
	var mouse_release := InputEventMouseButton.new()
	mouse_release.button_index = MOUSE_BUTTON_MIDDLE
	mouse_release.pressed = false
	Input.parse_input_event(mouse_release)
	await process_frame
	var mouse_close := InputEventMouseButton.new()
	mouse_close.button_index = MOUSE_BUTTON_MIDDLE
	mouse_close.pressed = true
	Input.parse_input_event(mouse_close)
	await process_frame
	_check(not controller.is_full_map_open(), "mouse-bound world_map closes the full map")
	InputMap.action_erase_events("world_map")
	for binding in mouse_bindings:
		InputMap.action_add_event("world_map", binding)
	settings.bindings_changed.emit()
	await process_frame

	controller.minimap_view.emit_signal("open_full_map_requested")
	_check(controller.is_full_map_open(), "clicking HUD minimap opens the full map")
	_check(paused, "full map pauses gameplay")
	_check(bool((music.call("debug_state") as Dictionary).get("ui_paused", false)), "full map pauses UI music")
	_check(controller.get_full_map_level() == "detail", "full map opens on the current region")
	_check(controller.full_map_view.visible and not controller.minimap_view.visible, "full map replaces local minimap while open")
	var mode_label := controller.full_map_view.get_node("Panel/ModeLabel") as Label
	var title_label := controller.full_map_view.get_node("Panel/TitleLabel") as Label
	var hover_info := controller.full_map_view.get_node("Panel/HoverInfo") as Label
	var back_button := controller.full_map_view.get_node("Panel/BackButton") as Button
	var detail_canvas := controller.full_map_view.get_node("Panel/MapCanvas") as Control
	var world_canvas := controller.full_map_view.get_node("Panel/WorldMapCanvas") as Control
	_check(controller.get_selected_region_id() == "grayfir_village", "initial detail selects the current local region")
	_check(mode_label != null and mode_label.text == "灰杉村 · 地区细节", "initial detail header describes current region")
	_check(detail_canvas.visible and not world_canvas.visible, "full map initially shows current region canvas")
	_check(back_button.visible, "initial current region detail shows the back button")
	_check(bool(controller.get_detail_state().get("player_visible", false)), "initial current detail keeps player arrow")
	_check(not controller.full_map_view.has_signal("mode_toggle_requested"), "old full-map mode toggle signal is removed")
	_check(not controller.get_state().has("fixed_view"), "legacy fixed_view is removed from HUD state")
	_check(global.minimap_mode == "local", "opening detail never changes minimap_mode")

	controller.back_to_overview()
	_check(controller.get_full_map_level() == "overview", "current region detail can return to world overview")
	_check(mode_label != null and mode_label.text == "世界地区总览", "overview header uses overview mode text")
	_check(world_canvas.visible and not detail_canvas.visible, "overview shows the world canvas")
	_check(not back_button.visible, "back button is hidden on overview")
	_check(paused, "returning to overview keeps the map pause")

	var grayfir_center: Vector2 = controller.full_map_view.call("get_world_node_center", "grayfir")
	var grayfir_hit: Dictionary = controller.full_map_view.call("world_node_at", grayfir_center)
	_check(str(grayfir_hit.get("id", "")) == "grayfir", "world canvas hit test finds current area")
	_check(controller.handle_region_click(grayfir_center), "clicking current area opens its real local map")
	_check(controller.get_full_map_level() == "detail", "current area switches to detail level")
	_check(controller.get_selected_world_id() == "grayfir", "detail remembers selected world area")
	_check(controller.get_selected_region_id() == "grayfir_village", "detail opens the current local region")
	_check(mode_label.text == "灰杉村 · 地区细节", "detail header shows world area and level")
	_check(title_label.text == "灰杉村", "detail title shows local region name")
	_check(back_button.visible and detail_canvas.visible and not world_canvas.visible, "detail swaps canvases and shows back button")
	_check(bool(controller.get_detail_state().get("player_visible", false)), "current detail keeps player arrow")

	var detail_click := _mouse_click(Vector2(40, 40))
	detail_canvas.emit_signal("gui_input", detail_click)
	_check(controller.get_full_map_level() == "detail", "clicking detail canvas no longer toggles modes")

	await _tap_key(KEY_ESCAPE)
	_check(controller.is_full_map_open() and controller.get_full_map_level() == "overview", "Esc returns detail to overview")
	_check(paused, "returning to overview keeps the map pause")

	var white_deer_center: Vector2 = controller.full_map_view.call("get_world_node_center", "white_deer")
	_check(not controller.handle_region_click(white_deer_center), "unvisited area cannot open detail")
	_check(controller.get_full_map_level() == "overview", "unvisited click stays on overview")
	_check(hover_info.text.contains("尚未到访"), "unvisited click explains the rejection")

	var final_center: Vector2 = controller.full_map_view.call("get_world_node_center", "final_island")
	_check(not controller.handle_region_click(final_center), "locked final island cannot open detail")
	_check(hover_info.text.contains("未解锁"), "locked island explains unlock requirement")

	_check(controller.handle_region_click(grayfir_center), "current area can be opened again")
	back_button.emit_signal("pressed")
	_check(controller.is_full_map_open() and controller.get_full_map_level() == "overview", "back button returns to overview")
	_check(bool((music.call("debug_state") as Dictionary).get("ui_paused", false)), "level changes keep UI music paused")

	await _tap_key(KEY_M)
	_check(not controller.is_full_map_open() and not paused, "M closes overview and restores running state")
	_check(not bool((music.call("debug_state") as Dictionary).get("ui_paused", true)), "closing full map restores UI music")
	_check(controller.minimap_view.visible, "closing full map restores local minimap")
	await _tap_key(KEY_M)
	_check(controller.is_full_map_open() and controller.get_full_map_level() == "detail", "M reopens at current region detail")
	await _tap_key(KEY_M)
	_check(not controller.is_full_map_open(), "M closes full map directly")
	await _tap_key(KEY_M)
	await _tap_key(KEY_ESCAPE)
	_check(controller.is_full_map_open() and controller.get_full_map_level() == "overview", "Esc returns current region detail to overview")
	await _tap_key(KEY_ESCAPE)
	_check(not controller.is_full_map_open() and not paused, "second Esc closes overview without opening pause menu")

	paused = true
	controller.open_full_map()
	controller.close_full_map()
	_check(paused, "closing full map preserves an existing pause state")
	_check(not bool((music.call("debug_state") as Dictionary).get("ui_paused", true)), "pre-paused game does not toggle UI music")
	paused = false

	global.minimap_mode = "fixed"
	controller.refresh_now()
	_check(not controller.get_state().has("fixed_view"), "legacy minimap_mode cannot enable fixed view")
	_check(hud_mode.text == "局部", "legacy fixed save still renders local HUD")
	global.minimap_mode = "local"

	var saved_state := {
		"inventory": global.inventory.duplicate(true),
		"flags": {"profession": "warrior"},
	}
	global.apply_save_data(saved_state)
	global.explored_regions["grayfir_village"] = [1, 2, 3, 4]
	global.minimap_mode = "fixed"
	global.unlock_rest_point("grayfir_village", "home")
	global.last_safe_marker = "grayfir_village:plaza_fire"
	save_game.save_game("小地图测试")
	var raw := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed = JSON.parse_string(raw)
	_check(parsed is Dictionary, "save file is valid JSON")
	if parsed is Dictionary:
		_check(parsed.has("explored_regions"), "save stores explored_regions")
		_check(str(parsed.get("minimap_mode", "")) == "local", "save writes compatible local minimap_mode")
		_check(str(parsed.get("last_safe_marker", "")) == "grayfir_village:plaza_fire", "save stores last_safe_marker")
		_check((parsed.get("unlocked_rest_points", []) as Array).has("grayfir_village:home"), "save stores unlocked rest points")
		parsed["minimap_mode"] = "fixed"
		var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(parsed))
	global.reset_state()
	_check(global.explored_regions.is_empty() and global.minimap_mode == "local", "reset clears minimap state")
	_check(save_game.load_into_global(), "minimap save round-trip loads")
	_check(int(global.explored_regions.get("grayfir_village", []).size()) == 4, "explored grid restores from save")
	_check(global.minimap_mode == "local", "legacy fixed minimap_mode loads as local")
	_check(global.last_safe_marker == "grayfir_village:plaza_fire", "last safe marker restores from save")
	_check(global.is_rest_point_unlocked("grayfir_village", "home"), "unlocked rest points restore from save")
	_check(global.is_rest_point_unlocked("grayfir_village", "plaza_fire"), "old last safe marker migrates as unlocked")


func _test_rest_point_teleport() -> void:
	global.reset_state()
	global.prologue_intro_seen = true
	global.prologue_completed = true
	global.prologue_travel = false
	global.prologue_scene_spawn = ""
	global.gareth_talked = true
	global.profession = "warrior"
	global.white_deer_intro_seen = true
	var loaded: bool = await _load_scene(GRAYFIR)
	if not loaded:
		return
	await create_timer(0.25).timeout
	var player := get_first_node_in_group("Player") as Node2D
	_check(player != null, "rest-point test player exists")
	if player == null:
		return
	_check(global.is_rest_point_unlocked("grayfir_village", "home"), "grayfir spawn unlocks home rest point")
	player.global_position = Vector2(760, 420)
	controller.refresh_now()
	_check(not global.is_rest_point_unlocked("grayfir_village", "plaza_fire"), "unvisited rest point starts locked")

	controller.open_full_map()
	await process_frame
	await process_frame
	var detail_canvas := controller.full_map_view.get_node("Panel/MapCanvas") as Control
	var hover_info := controller.full_map_view.get_node("Panel/HoverInfo") as Label
	var locked_candidate: Dictionary = await _wait_for_marker_candidate(detail_canvas, "plaza_fire", "safe")
	_check(not locked_candidate.is_empty(), "current detail exposes the plaza rest point candidate")
	if not locked_candidate.is_empty():
		_check(not bool(locked_candidate.get("unlocked", true)), "unvisited rest point is marked locked")
		detail_canvas.emit_signal("gui_input", _mouse_click(locked_candidate.get("screen_pos", Vector2.ZERO)))
		await process_frame
		_check(controller.is_full_map_open() and controller.get_full_map_level() == "detail", "clicking a locked rest point does not teleport")
		_check(hover_info.text.contains("未解锁"), "locked rest point explains the unlock requirement")
	_check(not controller.teleport_to_rest_point("route_110", "rest"), "locked road rest point rejects teleport")
	_check(hover_info.text.contains("未解锁"), "locked road rest point explains the unlock requirement")
	controller.close_full_map()

	player.global_position = Vector2(560, 249)
	controller.refresh_now()
	_check(global.is_rest_point_unlocked("grayfir_village", "plaza_fire"), "approaching a rest point unlocks it")
	var saved_after_unlock = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	_check(
		saved_after_unlock is Dictionary
		and (saved_after_unlock.get("unlocked_rest_points", []) as Array).has("grayfir_village:plaza_fire"),
		"new rest point unlock is saved immediately"
	)
	player.global_position = Vector2(760, 420)
	controller.refresh_now()
	controller.open_full_map()
	await process_frame
	await process_frame
	var unlocked_candidate: Dictionary = await _wait_for_marker_candidate(detail_canvas, "plaza_fire", "safe")
	var travel := controller.full_map_view.get_node("Panel/TeleportButton") as Button
	_check(hover_info.text.is_empty() and not travel.visible, "detail opens without selection")
	_check(not unlocked_candidate.is_empty() and bool(unlocked_candidate.get("unlocked", false)), "unlocked rest point is marked teleportable")
	if not unlocked_candidate.is_empty():
		var motion := InputEventMouseMotion.new()
		motion.position = unlocked_candidate.screen_pos
		detail_canvas.emit_signal("gui_input", motion)
		_check(hover_info.text.is_empty() and not travel.visible, "hover does not select")
		detail_canvas.emit_signal("gui_input", _mouse_click(motion.position))
		detail_canvas.emit_signal("mouse_exited")
		_check(hover_info.text.contains(unlocked_candidate.name) and travel.visible and controller.is_full_map_open(), "selection persists without teleport")
		detail_canvas.emit_signal("gui_input", _mouse_click(Vector2.ZERO))
		_check(hover_info.text.is_empty() and not travel.visible, "blank click clears selection")
		detail_canvas.emit_signal("gui_input", _mouse_click(unlocked_candidate.get("screen_pos", Vector2.ZERO)))
		travel.pressed.emit()
		await process_frame
		await process_frame
	_check(not controller.is_full_map_open(), "teleport button closes the map")
	_check(player.global_position.distance_to(Vector2(560, 249)) <= 12.0, "same-region rest point teleports the player")
	_check(not paused, "same-region teleport leaves the game running")

	global.explored_regions["white_deer_town"] = [0]
	global.unlock_rest_point("white_deer_town", "plaza")
	controller.refresh_now()
	controller.open_full_map()
	await process_frame
	controller.back_to_overview()
	_check(controller.show_region_detail("white_deer"), "visited white deer opens from rest-point map")
	await process_frame
	await process_frame
	var white_candidate: Dictionary = await _wait_for_marker_candidate(detail_canvas, "plaza", "safe")
	_check(not white_candidate.is_empty() and bool(white_candidate.get("unlocked", false)), "other-area unlocked rest point is clickable")
	if not white_candidate.is_empty():
		detail_canvas.emit_signal("gui_input", _mouse_click(white_candidate.get("screen_pos", Vector2.ZERO)))
		_check(travel.visible and controller.is_full_map_open(), "cross-area selection waits for teleport button")
		travel.pressed.emit()
		_check(await _wait_scene(WHITE_DEER), "rest-point teleport loads the target area")
		for i in 6:
			await process_frame
		player = get_first_node_in_group("Player") as Node2D
		_check(player != null and player.global_position.distance_to(Vector2(470, 300)) <= 12.0, "cross-area rest point teleports to the target")
		_check(controller.get_current_region_id() == "white_deer_town", "cross-area teleport updates the current region")
		_check(not controller.is_full_map_open() and not paused, "cross-area teleport restores gameplay state")
		_check(global.last_safe_marker == "white_deer_town:plaza", "teleport records the target rest point as last safe")
		var saved_after_teleport = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		_check(
			saved_after_teleport is Dictionary
			and str(saved_after_teleport.get("last_safe_marker", "")) == "white_deer_town:plaza",
			"teleport result is saved immediately"
		)

	# 等常驻转场遮罩完全扫开后再触发下一次传送。
	await create_timer(1.4).timeout
	global.unlock_rest_point("route_110", "rest")
	controller.open_full_map()
	await process_frame
	controller.back_to_overview()
	var world_canvas := controller.full_map_view.get_node("Panel/WorldMapCanvas") as Control
	var route_110_center: Vector2 = controller.full_map_view.call("get_world_route_center", "route_110")
	world_canvas.emit_signal("gui_input", _mouse_click(route_110_center))
	await process_frame
	await process_frame
	_check(controller.get_full_map_level() == "detail", "graydeer road opens from white deer town")
	_check(controller.get_selected_region_id() == "route_110", "graydeer road detail selects route_110")
	_check(not bool(controller.get_detail_state().get("player_visible", true)), "remote road detail hides the player arrow")
	var road_candidate: Dictionary = await _wait_for_marker_candidate(detail_canvas, "rest", "safe")
	_check(not road_candidate.is_empty() and bool(road_candidate.get("unlocked", false)), "unlocked road rest point is clickable from another area")
	if not road_candidate.is_empty():
		detail_canvas.emit_signal("gui_input", _mouse_click(road_candidate.get("screen_pos", Vector2.ZERO)))
		_check(travel.visible and controller.is_full_map_open(), "road selection waits for teleport button")
		travel.pressed.emit()
		_check(await _wait_scene(ROUTE_110), "road rest-point teleport loads the road scene")
		for i in 6:
			await process_frame
		player = get_first_node_in_group("Player") as Node2D
		_check(player != null and player.global_position.distance_to(Vector2(560, 140)) <= 12.0, "road rest-point teleport lands at its rest marker")
		_check(global.last_safe_marker == "route_110:rest", "road rest-point teleport records its last safe marker")


func _test_white_deer_details() -> void:
	global.reset_state()
	global.prologue_intro_seen = true
	global.prologue_completed = true
	global.white_deer_intro_seen = true
	global.guild_registered = true
	global.first_stele_lit = false
	global.explored_regions["grayfir_village"] = [0]
	global.explored_regions["white_deer_town"] = [0]
	var loaded: bool = await _load_scene(WHITE_DEER)
	if not loaded:
		return
	await create_timer(0.3).timeout
	var task := controller.minimap_view.get_node("TaskPanel") as Panel
	var text := task.get_node("TaskLabel") as Label
	global.valos_defeated = true
	controller.refresh_now()
	_check(text.text.contains("米拉"), "epilogue overrides cached guardian guidance")
	global.all_main_completed = true
	controller.refresh_now()
	_check(not task.visible and text.text.is_empty(), "finished story clears task")
	global.all_main_completed = false
	global.valos_defeated = false
	controller.refresh_now()
	_check(task.visible and text.text.contains("林地"), "remaining guardian directions return")
	_check(get_nodes_in_group("Enemies").is_empty(), "route_101 has no enemies")
	_check(
		not bounty_catalog.REGIONS.has("route_101") and bounty_catalog.templates_for_region("route_101").is_empty(),
		"route_101 has no bounties"
	)
	controller.open_full_map()
	_check(controller.get_full_map_level() == "detail", "white deer map opens on current region first")
	_check(controller.get_selected_region_id() == "white_deer_town", "white deer initial detail selects current town")
	controller.back_to_overview()
	var world_state: Dictionary = controller.get_world_state()
	_check(str(world_state.get("current_world_id", "")) == "white_deer", "white deer overview highlights current town")
	_check(str(world_state.get("goal_world_id", "")) == "birch_woodland", "overview goal follows current main objective target")
	var birch_area := _find_area(world_state, "birch_woodland")
	_check(bool(birch_area.get("goal", false)), "goal diamond is placed on birch woodland")
	var final_area := _find_area(world_state, "final_island")
	_check(str(final_area.get("name", "")) == "烬冠岛", "world overview names final island as ember crown island")
	_check(not bool(final_area.get("unlocked", true)), "final island is locked before dock unlock")

	_check(controller.show_region_detail("white_deer"), "current world node opens its local detail")
	var current_detail: Dictionary = controller.get_detail_state()
	_check(str(current_detail.get("region_id", "")) == "white_deer_town", "current white deer opens town map")
	_check(bool(current_detail.get("player_visible", false)), "current white deer detail keeps player arrow")
	_check(not (current_detail.get("objective", {}) as Dictionary).is_empty(), "current white deer detail keeps main objective")
	var mode_label := controller.full_map_view.get_node("Panel/ModeLabel") as Label
	_check(mode_label.text == "白鹿镇 · 地区细节", "white deer detail header uses world name")

	var back_button := controller.full_map_view.get_node("Panel/BackButton") as Button
	back_button.emit_signal("pressed")
	_check(controller.get_full_map_level() == "overview", "white deer back button returns to overview")

	_check(controller.show_region_detail("grayfir"), "visited noncurrent world area opens detail")
	var other_detail: Dictionary = controller.get_detail_state()
	_check(str(other_detail.get("region_id", "")) == "grayfir_village", "visited noncurrent area opens default ground map")
	_check(not bool(other_detail.get("player_visible", true)), "visited noncurrent detail hides player arrow")
	_check((other_detail.get("objective", {}) as Dictionary).is_empty(), "visited noncurrent detail hides unrelated objective")
	_check(not bool(other_detail.get("boss_active", true)), "visited noncurrent detail hides live boss activation")
	back_button.emit_signal("pressed")

	var hover_info := controller.full_map_view.get_node("Panel/HoverInfo") as Label
	var world_canvas := controller.full_map_view.get_node("Panel/WorldMapCanvas") as Control
	var route_110_center: Vector2 = controller.full_map_view.call("get_world_route_center", "route_110")
	var route_110_hit: Dictionary = controller.full_map_view.call("world_route_at", route_110_center)
	_check(str(route_110_hit.get("id", "")) == "route_110", "world canvas hit test finds another road")
	world_canvas.emit_signal("gui_input", _mouse_click(route_110_center))
	_check(controller.get_full_map_level() == "detail", "noncurrent road opens from another area")
	_check(controller.get_selected_region_id() == "route_110", "opened road detail selects route_110")
	_check(not bool(controller.get_detail_state().get("player_visible", true)), "remote road detail hides player arrow")
	_check(mode_label.text == "道路地图 · 地区细节", "remote road detail header identifies a road map")
	back_button.emit_signal("pressed")
	_check(controller.get_full_map_level() == "overview", "remote road detail returns to overview")
	var sea_route_center: Vector2 = controller.full_map_view.call("get_world_route_center", "sea_route")
	world_canvas.emit_signal("gui_input", _mouse_click(sea_route_center))
	_check(controller.get_full_map_level() == "overview", "locked sea route cannot open before dock unlock")
	_check(hover_info.text.contains("未解锁"), "locked sea route rejection explains unlock requirement")
	_check(not controller.show_route_detail("sea_route"), "controller rejects locked sea route detail")
	_check(not controller.show_region_detail("final_island"), "locked final island detail is rejected")
	_check(hover_info.text.contains("未解锁"), "locked detail rejection shows unlock message")

	global.final_route_unlocked = true
	controller.close_full_map()
	controller.open_full_map()
	controller.back_to_overview()
	world_state = controller.get_world_state()
	final_area = _find_area(world_state, "final_island")
	_check(bool(final_area.get("unlocked", false)), "dock unlock opens final island node")
	_check(not bool(final_area.get("visited", true)), "unlocked but unvisited island is still not visited")
	_check(controller.show_route_detail("sea_route"), "unlocked sea route opens from overview")
	_check(controller.get_selected_region_id() == "sea_route", "sea route detail selects sea_route")
	back_button.emit_signal("pressed")
	_check(not controller.show_region_detail("final_island"), "unvisited unlocked island detail is rejected")
	_check(hover_info.text.contains("尚未到访"), "unvisited detail rejection explains requirement")

	global.explored_regions["final_island"] = [0]
	controller.close_full_map()
	controller.open_full_map()
	controller.back_to_overview()
	_check(controller.show_region_detail("final_island"), "visited final island opens detail")
	var final_detail: Dictionary = controller.get_detail_state()
	_check(str(final_detail.get("region_id", "")) == "final_island", "final island detail uses final_island region")
	_check(not bool(final_detail.get("player_visible", true)), "final island detail viewed remotely hides player arrow")
	var title_label := controller.full_map_view.get_node("Panel/TitleLabel") as Label
	_check(title_label.text == "烬冠岛", "final island detail matches the world map and arrival banner")
	_check(mode_label.text.contains("烬冠岛"), "final island detail header uses world name ember crown")
	controller.close_full_map()


func _test_route_runtime() -> void:
	global.reset_state()
	global.prologue_intro_seen = true
	global.prologue_completed = true
	global.prologue_travel = false
	global.prologue_scene_spawn = ""
	global.gareth_talked = true
	global.profession = "warrior"
	var loaded: bool = await _load_scene(ROUTE_101)
	if not loaded:
		return
	await create_timer(0.3).timeout
	controller.open_full_map()
	_check(controller.get_full_map_level() == "detail", "route map opens on current road first")
	_check(controller.get_selected_region_id() == "route_101", "route initial detail selects current road")
	_check(bool(controller.get_detail_state().get("player_visible", false)), "route initial detail keeps player arrow")
	var initial_mode_label := controller.full_map_view.get_node("Panel/ModeLabel") as Label
	_check(initial_mode_label.text == "当前道路 · 地区细节", "route initial detail header describes current road")
	controller.back_to_overview()
	var world_state: Dictionary = controller.get_world_state()
	_check(str(world_state.get("current_world_id", "x")) == "", "route overview does not highlight an area node")
	_check(str(world_state.get("current_route_id", "")) == "route_101", "route overview identifies current road")
	var current_route := _find_route(world_state, "route_101")
	_check(bool(current_route.get("current", false)), "current road is blue-highlighted")

	var route_center: Vector2 = controller.full_map_view.call("get_world_route_center", "route_101")
	var route_hit: Dictionary = controller.full_map_view.call("world_route_at", route_center)
	_check(str(route_hit.get("id", "")) == "route_101", "world canvas hit test finds current road")
	var world_canvas := controller.full_map_view.get_node("Panel/WorldMapCanvas") as Control
	var other_route_center: Vector2 = controller.full_map_view.call("get_world_route_center", "route_110")
	var other_route_hit: Dictionary = controller.full_map_view.call("world_route_at", other_route_center)
	_check(str(other_route_hit.get("id", "")) == "route_110", "world canvas hit test finds a noncurrent road")
	world_canvas.emit_signal("gui_input", _mouse_click(other_route_center))
	_check(controller.get_full_map_level() == "detail", "noncurrent road opens while on another road")
	_check(controller.get_selected_region_id() == "route_110", "noncurrent road detail selects route_110")
	_check(not bool(controller.get_detail_state().get("player_visible", true)), "noncurrent road detail hides player arrow")
	var mode_label := controller.full_map_view.get_node("Panel/ModeLabel") as Label
	_check(mode_label.text == "道路地图 · 地区细节", "noncurrent road detail header identifies a road map")
	controller.back_to_overview()
	world_canvas.emit_signal("gui_input", _mouse_click(route_center))
	_check(controller.get_full_map_level() == "detail", "clicking current road opens road detail")
	_check(controller.get_selected_region_id() == "route_101", "road detail selects route local region")
	_check(bool(controller.get_detail_state().get("player_visible", false)), "current road detail keeps player arrow")
	_check(mode_label.text == "当前道路 · 地区细节", "road detail header describes current road")

	await _tap_key(KEY_M)
	_check(not controller.is_full_map_open() and not paused, "M closes road detail directly")
	controller.open_full_map()
	_check(controller.get_full_map_level() == "detail", "route map reopens at current road detail")
	controller.back_to_overview()
	_check(controller.can_open_route_detail("route_110"), "unlocked route detail is available from another road")
	_check(controller.show_route_detail("route_110"), "noncurrent road opens through controller")
	controller.back_to_overview()
	_check(controller.show_route_detail("route_101"), "current road can be opened through controller")
	await _tap_key(KEY_ESCAPE)
	_check(controller.is_full_map_open() and controller.get_full_map_level() == "overview", "Esc returns road detail to overview")
	await _tap_key(KEY_ESCAPE)
	_check(not controller.is_full_map_open() and not paused, "second Esc closes overview")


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

	controller.open_full_map()
	_check(controller.get_full_map_level() == "detail", "current birch map opens on its own detail")
	_check(controller.get_selected_region_id() == "birch_woodland", "current birch opens actual local detail")
	var birch_detail: Dictionary = controller.get_detail_state()
	_check(str(birch_detail.get("region_id", "")) == "birch_woodland", "current birch detail uses birch region")
	_check(bool(birch_detail.get("boss_active", false)), "current birch detail keeps live boss state")
	_check(bool(birch_detail.get("player_visible", false)), "current birch detail keeps player arrow")
	global.explored_regions["coast"] = []
	controller.back_to_overview()
	_check(controller.show_region_detail("coast"), "visited coast opens noncurrent detail")
	var coast_detail: Dictionary = controller.get_detail_state()
	_check(not bool(coast_detail.get("boss_active", true)), "noncurrent detail does not leak live boss state")
	_check(int(coast_detail.get("boss_phase", 0)) == 1, "noncurrent detail uses static boss phase")
	_check(not bool(coast_detail.get("player_visible", true)), "noncurrent coast detail hides player arrow")
	var coast_boss := _find_marker(coast_detail, "boss")
	_check(not coast_boss.is_empty() and not bool(coast_boss.get("active", true)), "noncurrent boss marker remains static")
	controller.close_full_map()


func _check_route(route_id: String, from_id: String, to_id: String) -> void:
	var route: Dictionary = minimap_data.get_world_route(route_id)
	_check(not route.is_empty(), "world route exists: %s" % route_id)
	if route.is_empty():
		return
	_check(str(route.get("from", "")) == from_id, "%s starts at %s" % [route_id, from_id])
	_check(str(route.get("to", "")) == to_id, "%s ends at %s" % [route_id, to_id])


func _find_area(world_state: Dictionary, world_id: String) -> Dictionary:
	for raw in world_state.get("areas", []):
		if raw is Dictionary and str((raw as Dictionary).get("id", "")) == world_id:
			return raw
	return {}


func _find_route(world_state: Dictionary, route_id: String) -> Dictionary:
	for raw in world_state.get("routes", []):
		if raw is Dictionary and str((raw as Dictionary).get("id", "")) == route_id:
			return raw
	return {}


func _find_marker(state: Dictionary, kind: String) -> Dictionary:
	for raw in state.get("markers", []):
		if raw is Dictionary and str((raw as Dictionary).get("kind", "")) == kind:
			return raw
	return {}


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


func _mouse_click(position: Vector2) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = position
	return event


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


func _wait_scene(path: String) -> bool:
	for i in 240:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			return true
	_check(false, "teleport scene load timed out: %s" % path)
	return false


func _wait_for_marker_candidate(canvas: Control, marker_id: String, marker_kind: String) -> Dictionary:
	for i in 6:
		var raw = canvas.call("get_hover_candidates")
		if raw is Array:
			for entry in raw:
				if entry is Dictionary and str((entry as Dictionary).get("id", "")) == marker_id and str((entry as Dictionary).get("kind", "")) == marker_kind:
					return entry
		canvas.queue_redraw()
		await process_frame
	return {}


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
