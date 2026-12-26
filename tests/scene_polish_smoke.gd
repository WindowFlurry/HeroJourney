extends Node

const BIRCH_BOSS_SCENE: PackedScene = preload("res://scenes/boss/birch_mage.tscn")
const BASE_BOSS_SCENE: PackedScene = preload("res://scenes/boss/boss.tscn")
const VALOS_SCENE: PackedScene = preload("res://scenes/boss/valos.tscn")
const SKA_SCENE: PackedScene = preload("res://scenes/coast/ska.tscn")
const STILL_SWORN_SCENE: PackedScene = preload("res://scenes/monastery/still_sworn.tscn")
const BOSS_SEGMENT_COLORS: Array[Color] = [
	Color("cb3c3a"),
	Color("e06b2f"),
	Color("d6b23c"),
	Color("5ba85a"),
	Color("42a8a8"),
]

const GRAYFIR_SCENE := "res://scenes/maps/grayfir_village_overworld.tscn"
const SACRED_VALLEY_SCENE := "res://scenes/maps/sacred_valley_overworld.tscn"
const WHITE_DEER_SCENE := "res://scenes/maps/white_deer_town_overworld.tscn"
const ROUTE_101_SCENE := "res://scenes/maps/route_101_overworld.tscn"
const GUILD_SCENE := "res://scenes/town/guild_interior.tscn"
const GARETH_HOUSE_SCENE := "res://scenes/prologue/gareth_house.tscn"
const BLACKSMITH_SCENE := "res://scenes/prologue/blacksmith.tscn"
const MONASTERY_SCENE := "res://scenes/monastery/monastery.tscn"
const BIRCH_WOODLAND_SCENE := "res://scenes/maps/birch_woodland_overworld.tscn"
const EMBER_CROWN_SCENE := "res://scenes/maps/ember_crown_island_overworld.tscn"
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://scene_polish_smoke_save_backup.json"

var failures: Array[String] = []
var had_save := false


func _ready() -> void:
	_backup_save()
	await get_tree().process_frame
	_test_boss_health_ui()
	await _test_npc_y_sort()
	await _test_forest_y_sort()
	await _test_player_camera_center()
	await _test_random_forage_removed()
	_restore_save()

	if failures.is_empty():
		print("SCENE_POLISH_SMOKE_OK")
	else:
		for failure in failures:
			push_error("SCENE_POLISH_SMOKE_FAIL: " + failure)
		print("SCENE_POLISH_SMOKE_FAILED count=%d" % failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)


func _test_boss_health_ui() -> void:
	Global.reset_state()
	Global.boss_defeated = false
	var base_boss := BASE_BOSS_SCENE.instantiate()
	add_child(base_boss)
	base_boss.call("_show_ui")
	_check_boss_ui(base_boss, "base boss", 1)
	base_boss.queue_free()

	Global.reset_state()
	Global.bridge_repaired = true
	Global.boss_defeated = false
	var birch := BIRCH_BOSS_SCENE.instantiate()
	add_child(birch)
	birch.call("_show_ui")
	_check_boss_ui(birch, "birch mage", 2)
	birch.set("revealed", true)
	birch.set("active", true)
	birch.call("take_damage", 500)
	_check(int(birch.get("current_segment")) == 1 and int(birch.get("health")) == 500 and int(birch.get("phase")) == 2, "birch mage advances to a fresh second bar")
	_check_boss_segment_state(birch.get("ui_panel") as Panel, 1, 2, "birch mage")
	birch.queue_free()

	Global.reset_state()
	Global.valos_defeated = false
	var valos := VALOS_SCENE.instantiate()
	add_child(valos)
	valos.call("_show_ui")
	_check_boss_ui(valos, "valos", 5)
	_check(
		int(valos.get("claw_damage")) == 3
		and int(valos.get("orb_damage")) == 2
		and int(valos.get("root_damage")) == 3
		and int(valos.get("slam_damage")) == 3
		and int(valos.get("meteor_damage")) == 2
		and int(valos.get("breath_damage")) == 3,
		"valos uses raised final-boss damage values"
	)
	valos.set("active", true)
	valos.set("airborne", false)
	valos.call("take_damage", 500)
	_check(int(valos.get("current_segment")) == 1 and int(valos.get("health")) == 500, "valos advances inside the first phase")
	_check_boss_segment_state(valos.get("ui_panel") as Panel, 1, 5, "valos")
	valos.call("take_damage", 500)
	_check(int(valos.get("current_segment")) == 2 and int(valos.get("health")) == 500 and int(valos.get("quest_phase")) == 2, "valos enters phase two with a fresh bar")
	_check_boss_segment_state(valos.get("ui_panel") as Panel, 2, 5, "valos")
	valos.call("_set_airborne", false)
	valos.call("take_damage", 500)
	_check(int(valos.get("current_segment")) == 3 and int(valos.get("health")) == 500 and int(valos.get("quest_phase")) == 2, "valos uses two bars in phase two")
	_check_boss_segment_state(valos.get("ui_panel") as Panel, 3, 5, "valos")
	valos.call("take_damage", 500)
	_check(int(valos.get("current_segment")) == 4 and int(valos.get("health")) == 500 and int(valos.get("quest_phase")) == 3 and bool(valos.get("broken")), "valos enters phase three with one final bar")
	_check_boss_segment_state(valos.get("ui_panel") as Panel, 4, 5, "valos")
	valos.queue_free()

	Global.reset_state()
	var ska := SKA_SCENE.instantiate()
	add_child(ska)
	ska.call("activate")
	_check_boss_ui(ska, "ska", 2)
	ska.call("take_damage", 500)
	_check(int(ska.get("current_segment")) == 1 and int(ska.get("health")) == 500 and int(ska.get("phase")) == 2, "ska advances to a fresh second bar")
	_check_boss_segment_state(ska.get("ui_panel") as Panel, 1, 2, "ska")
	ska.queue_free()

	Global.reset_state()
	var still_sworn := STILL_SWORN_SCENE.instantiate()
	add_child(still_sworn)
	still_sworn.call("activate")
	_check_boss_ui(still_sworn, "still sworn", 2)
	still_sworn.call("take_damage", 500)
	_check(int(still_sworn.get("current_segment")) == 1 and int(still_sworn.get("health")) == 500 and int(still_sworn.get("phase")) == 2, "Roland advances to a fresh second bar")
	_check_boss_segment_state(still_sworn.get("ui_panel") as Panel, 1, 2, "still sworn")
	still_sworn.queue_free()


func _check_boss_ui(boss: Node, label: String, segment_count: int) -> void:
	var layer := boss.get("ui_layer") as CanvasLayer
	var panel := boss.get("ui_panel") as Panel
	var bar := boss.get("ui_bar") as ProgressBar
	_check(layer != null and layer.layer == 2, "%s boss UI is above the map and below HUD panels" % label)
	_check(panel != null and panel.visible, "%s boss health panel can become visible" % label)
	_check(bar != null and bar.visible and bar.max_value > 0.0, "%s boss health bar is visible" % label)
	_check(panel != null and int(panel.get("_segment_count")) == segment_count, "%s has %d overlapping health bars" % [label, segment_count])
	if panel == null:
		return
	var lag := panel.get("_lag") as ProgressBar
	_check(
		lag != null and bar != null and lag.position.is_equal_approx(bar.position) and lag.size.is_equal_approx(bar.size),
		"%s health bars overlap in one track" % label
	)
	_check(panel.size.y <= 40.0, "%s overlapping health bars do not stack vertically" % label)
	var remaining := panel.get("remaining_label") as Label
	_check(remaining != null and remaining.visible == (segment_count > 1), "%s remaining-bar marker visibility" % label)
	_check_boss_segment_state(panel, 0, segment_count, label)


func _check_boss_segment_state(panel: Panel, segment_index: int, total_segments: int, label: String) -> void:
	if panel == null:
		return
	var meter := panel.get("bar") as ProgressBar
	var fill: StyleBoxFlat = null
	if meter != null:
		fill = meter.get_theme_stylebox("fill") as StyleBoxFlat
	var expected_color: Color = BOSS_SEGMENT_COLORS[clampi(segment_index, 0, BOSS_SEGMENT_COLORS.size() - 1)]
	var color_matches := false
	if fill != null:
		color_matches = (
			absf(fill.bg_color.r - expected_color.r) < 0.01
			and absf(fill.bg_color.g - expected_color.g) < 0.01
			and absf(fill.bg_color.b - expected_color.b) < 0.01
		)
	_check(color_matches, "%s bar %d uses its ordered segment color" % [label, segment_index + 1])
	if total_segments <= 1:
		return
	var remaining := panel.get("remaining_label") as Label
	_check(
		remaining != null and remaining.text == "×%d" % (total_segments - segment_index),
		"%s bar %d shows remaining count ×%d" % [label, segment_index + 1, total_segments - segment_index]
	)


func _test_npc_y_sort() -> void:
	Global.reset_state()
	_prepare_prologue_state()
	var grayfir := await _spawn_scene(GRAYFIR_SCENE)
	var grayfir_world := grayfir.get_node("World") as Node2D
	var grayfir_player := get_tree().get_first_node_in_group("Player") as Node2D
	var gareth := grayfir_world.get_node_or_null("GarethQuestNPC") as Node2D
	_check(grayfir_world.y_sort_enabled, "grayfir world sorts actors by Y")
	_check(grayfir_player != null and grayfir_player.get_parent() == grayfir_world, "grayfir player shares the NPC sorting parent")
	_check(gareth != null and gareth.get_parent() == grayfir_world and grayfir_player != null and gareth.z_index == grayfir_player.z_index, "grayfir Gareth shares player sorting layer")
	_check(_has_sorted_group_child("YsortedTrees", grayfir_world, 10), "grayfir trees share the world sorting layer")
	grayfir.queue_free()
	await get_tree().process_frame

	Global.reset_state()
	_prepare_prologue_state()
	Global.sacred_valley_intro_seen = true
	var sacred := await _spawn_scene(SACRED_VALLEY_SCENE)
	var sacred_world := sacred.get_node("World") as Node2D
	var sacred_player := get_tree().get_first_node_in_group("Player") as Node2D
	var stone := sacred_world.get_node_or_null("ProfessionStone") as Node2D
	_check(sacred_world.y_sort_enabled, "sacred valley world sorts actors by Y")
	_check(sacred_player != null and sacred_player.get_parent() == sacred_world, "sacred valley player shares the NPC sorting parent")
	_check(stone != null and stone.z_index == sacred_player.z_index, "sacred valley profession stone shares player sorting layer")
	_check(_has_sorted_group_child("YsortedTrees", sacred_world, 10), "sacred valley trees share the world sorting layer")
	sacred.queue_free()
	await get_tree().process_frame

	Global.reset_state()
	_prepare_prologue_state()
	var route_101 := await _spawn_scene(ROUTE_101_SCENE)
	var route_world := route_101.get_node("World") as Node2D
	var route_player := get_tree().get_first_node_in_group("Player") as Node2D
	_check(route_world.y_sort_enabled, "route 101 world sorts actors by Y")
	_check(route_player != null and route_player.get_parent() == route_world, "route 101 player shares the world sorting parent")
	_check(_has_sorted_group_child("YsortedTrees", route_world, 10), "route 101 trees share the world sorting layer")
	route_101.queue_free()
	await get_tree().process_frame

	Global.reset_state()
	_prepare_prologue_state()
	var guild := await _spawn_scene(GUILD_SCENE)
	var guild_objects := guild.get_node("Objects") as Node2D
	var guild_player := get_tree().get_first_node_in_group("Player") as Node2D
	var mira := guild_objects.get_node_or_null("MiraQuestNPC") as Node2D
	_check(guild_objects.y_sort_enabled, "guild objects are Y sorted")
	_check(mira != null and mira.get_parent() == guild_objects, "guild Mira is authored inside the sorting container")
	_check(mira != null and guild_player != null and mira.z_index == guild_player.z_index, "guild Mira shares player sorting layer")
	guild.queue_free()
	await get_tree().process_frame

	Global.reset_state()
	_prepare_prologue_state()
	var gareth_house := await _spawn_scene(GARETH_HOUSE_SCENE)
	var gareth_objects := gareth_house.get_node("Objects") as Node2D
	var gareth_player := get_tree().get_first_node_in_group("Player") as Node2D
	var house_gareth: Sprite2D = null
	for child in gareth_objects.get_children():
		if child is Sprite2D and child.z_index == gareth_player.z_index:
			house_gareth = child
	_check(gareth_objects.y_sort_enabled, "Gareth house objects are Y sorted")
	_check(house_gareth != null and house_gareth.get_parent() == gareth_objects, "Gareth house NPC shares player sorting layer")
	gareth_house.queue_free()
	await get_tree().process_frame

	Global.reset_state()
	_prepare_prologue_state()
	var blacksmith := await _spawn_scene(BLACKSMITH_SCENE)
	var blacksmith_objects := blacksmith.get_node("Objects") as Node2D
	var blacksmith_player := get_tree().get_first_node_in_group("Player") as Node2D
	var smith: Sprite2D = null
	for child in blacksmith_objects.get_children():
		if child is Sprite2D and child.z_index == blacksmith_player.z_index and child.texture is AtlasTexture:
			smith = child
	_check(blacksmith_objects.y_sort_enabled, "blacksmith objects are Y sorted")
	_check(smith != null and smith.get_parent() == blacksmith_objects, "blacksmith NPC shares player sorting layer")
	blacksmith.queue_free()
	await get_tree().process_frame

	Global.reset_state()
	_prepare_prologue_state()
	Global.monastery_chest_opened = true
	Global.monastery_right_seal = true
	Global.monastery_chapel_open = false
	Global.monastery_escort_complete = false
	var monastery := await _spawn_scene(MONASTERY_SCENE)
	for i in 4:
		await get_tree().physics_frame
	var monastery_objects := monastery.get("objects") as Node2D
	var monastery_player := get_tree().get_first_node_in_group("Player") as Node2D
	var ilyne := monastery_objects.get_node_or_null("EscortIlyne") as Node2D
	_check(monastery_objects != null and monastery_objects.y_sort_enabled, "monastery objects are Y sorted")
	_check(ilyne != null and ilyne.get_parent() == monastery_objects, "Ilyne uses the monastery sorting container")
	_check(ilyne != null and monastery_player != null and ilyne.z_index == monastery_player.z_index, "Ilyne shares player sorting layer")
	monastery.queue_free()
	await get_tree().process_frame


func _test_forest_y_sort() -> void:
	for path in [BIRCH_WOODLAND_SCENE, EMBER_CROWN_SCENE]:
		Global.reset_state()
		_prepare_prologue_state()
		var map := await _spawn_scene(path)
		for i in 3:
			await get_tree().physics_frame
		var objects := map.get_node("Objects") as Node2D
		var player := get_tree().get_first_node_in_group("Player") as Node2D
		var hud := map.get_node("HUD") as CanvasLayer
		var boss := map.get_node_or_null("Layers/Boss")
		var boss_layer: CanvasLayer = null
		if boss != null:
			boss_layer = boss.get("ui_layer") as CanvasLayer
		var sorted_tree := false
		if objects != null and player != null:
			for child in objects.get_children():
				if child is Node2D and (child.is_in_group("Trees") or child.is_in_group("WhiteBirches")):
					if child.z_index == player.z_index:
						sorted_tree = true
						break
		_check(objects != null and objects.y_sort_enabled, "%s Objects sorts actors and trees by Y" % path.get_file())
		_check(player != null and player.get_parent() == objects and player.z_index == 10, "%s player shares the forest sorting layer" % path.get_file())
		_check(sorted_tree, "%s trees share the player sorting layer" % path.get_file())
		_check(hud != null and hud.layer == 3, "%s HUD renders above the boss bar" % path.get_file())
		_check(boss_layer != null and boss_layer.layer < hud.layer, "%s boss bar renders below HUD panels" % path.get_file())
		map.queue_free()
		await get_tree().process_frame


func _test_player_camera_center() -> void:
	for path in [GRAYFIR_SCENE, SACRED_VALLEY_SCENE, WHITE_DEER_SCENE]:
		Global.reset_state()
		_prepare_prologue_state()
		Global.gareth_talked = true
		Global.sacred_valley_intro_seen = true
		Global.white_deer_intro_seen = true
		var map := await _spawn_scene(path)
		for i in 2:
			await get_tree().physics_frame
		var player := get_tree().get_first_node_in_group("Player") as Node2D
		var camera: Camera2D = null
		if player != null:
			camera = player.get_node_or_null("Camera2D") as Camera2D
		_check(camera != null, "%s player camera exists" % path.get_file())
		if camera != null:
			_check(camera.position.is_equal_approx(Vector2.ZERO), "%s player camera is centered" % path.get_file())
			_check(camera.offset.is_equal_approx(Vector2.ZERO), "%s player camera has no gameplay offset" % path.get_file())
			var viewport_center := get_viewport().get_visible_rect().size * 0.5
			var player_screen_position := player.get_global_transform_with_canvas().origin
			_check(
				player_screen_position.distance_to(viewport_center) <= 1.0,
				"%s player renders at the viewport center" % path.get_file()
			)
		map.queue_free()
		await get_tree().process_frame


func _test_random_forage_removed() -> void:
	_check(not ResourceLoader.exists("res://scenes/level/forage_manager.gd"), "random forage manager script is removed")
	for path in [BIRCH_WOODLAND_SCENE, EMBER_CROWN_SCENE]:
		var packed := load(path) as PackedScene
		var state := packed.get_state()
		var has_forage_manager := false
		for index in state.get_node_count():
			if state.get_node_name(index) == &"ForageManager":
				has_forage_manager = true
				break
		_check(not has_forage_manager, "%s no longer mounts ForageManager" % path.get_file())

		Global.reset_state()
		_prepare_prologue_state()
		var map := await _spawn_scene(path)
		for i in 4:
			await get_tree().physics_frame
		_check(get_tree().get_nodes_in_group("Forage").is_empty(), "%s does not spawn random map pickups" % path.get_file())
		map.queue_free()
		await get_tree().process_frame


func _prepare_prologue_state() -> void:
	Global.prologue_intro_seen = true
	Global.prologue_completed = true
	Global.prologue_travel = false
	Global.prologue_scene_spawn = ""


func _spawn_scene(path: String) -> Node:
	var packed := load(path) as PackedScene
	var instance := packed.instantiate()
	add_child(instance)
	await get_tree().process_frame
	return instance


func _has_sorted_group_child(group_name: String, parent: Node, z_index: int) -> bool:
	for node in get_tree().get_nodes_in_group(group_name):
		if node is Node2D and node.get_parent() == parent and node.z_index == z_index:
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


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
