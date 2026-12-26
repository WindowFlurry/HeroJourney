extends SceneTree

const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://minimap_capture_save_backup.json"
const GRAYFIR := "res://scenes/maps/grayfir_village_overworld.tscn"
const ROUTE_101 := "res://scenes/maps/route_101_overworld.tscn"
const WHITE_DEER := "res://scenes/maps/white_deer_town_overworld.tscn"
const TOUR_SCENES := [
	["route_101", "res://scenes/maps/route_101_overworld.tscn"],
	["route_110", "res://scenes/maps/route_110_overworld.tscn"],
	["white_deer_town", "res://scenes/maps/white_deer_town_overworld.tscn"],
	["route_120", "res://scenes/maps/route_120_overworld.tscn"],
	["birch_woodland", "res://scenes/maps/birch_woodland_overworld.tscn"],
	["route_130", "res://scenes/maps/route_130_overworld.tscn"],
	["monastery", "res://scenes/monastery/monastery.tscn"],
	["route_140", "res://scenes/maps/route_140_overworld.tscn"],
	["coast", "res://scenes/coast/coast.tscn"],
	["sea_route", "res://scenes/coast/sea_route.tscn"],
	["final_island", "res://scenes/coast/final_island.tscn"],
	["ember_crown_island", "res://scenes/maps/ember_crown_island_overworld.tscn"],
]

var had_save := false
var global
var minimap_data
var controller


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	global = root.get_node("Global")
	minimap_data = root.get_node("MinimapData")
	controller = root.get_node("MinimapController")

	global.reset_state()
	global.prologue_intro_seen = true
	global.prologue_completed = true
	global.gareth_talked = true
	global.profession = "mage"
	global.explored_regions["grayfir_village"] = [0, 1, 2]
	await _load_scene(GRAYFIR)
	var player := get_first_node_in_group("Player") as Node2D
	if player != null:
		player.global_position = Vector2(420, 270)
		player.set("mouse_direction", Vector2(1.0, -0.35).normalized())
	controller.refresh_now()
	await _wait_frames(4)
	await _capture("minimap_grayfir_local")
	controller.open_full_map()
	await _wait_frames(2)
	await _capture("detail_current_grayfir")
	controller.back_to_overview()
	await _wait_frames(4)
	await _capture("overview_grayfir")
	controller.close_full_map()

	global.reset_state()
	global.prologue_intro_seen = true
	global.prologue_completed = true
	global.gareth_talked = true
	global.profession = "warrior"
	await _load_scene(ROUTE_101)
	controller.refresh_now()
	controller.open_full_map()
	controller.back_to_overview()
	await _wait_frames(4)
	await _capture("overview_route_101")
	controller.close_full_map()

	global.reset_state()
	global.prologue_intro_seen = true
	global.prologue_completed = true
	global.white_deer_intro_seen = true
	global.guild_registered = true
	global.first_stele_lit = false
	global.final_route_unlocked = false
	for region_id in ["grayfir_village", "sacred_valley", "white_deer_town", "birch_woodland", "monastery", "coast"]:
		global.explored_regions[region_id] = [0, 1, 2]
	await _load_scene(WHITE_DEER)
	player = get_first_node_in_group("Player") as Node2D
	if player != null:
		player.global_position = Vector2(470, 300)
		player.set("mouse_direction", Vector2(0.0, -1.0))
	controller.refresh_now()
	controller.open_full_map()
	controller.back_to_overview()
	await _wait_frames(4)
	await _capture("overview_white_deer")
	await _capture("overview_final_locked")

	controller.show_region_detail("white_deer")
	await _wait_frames(4)
	await _capture("detail_current")
	controller.back_to_overview()

	controller.show_region_detail("grayfir")
	await _wait_frames(4)
	await _capture("detail_other_visited")
	controller.back_to_overview()
	controller.close_full_map()

	global.final_route_unlocked = true
	global.explored_regions["final_island"] = [0, 1, 2]
	controller.open_full_map()
	controller.back_to_overview()
	controller.show_region_detail("final_island")
	await _wait_frames(4)
	await _capture("detail_ember")
	controller.close_full_map()

	await _capture_tour()
	_restore_save()
	quit()


func _load_scene(path: String) -> void:
	change_scene_to_file(path)
	for i in 180:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			await _wait_frames(3)
			return


func _wait_frames(count: int) -> void:
	for i in count:
		await process_frame


func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("res://docs/visual/captures/%s.png" % file_name)
	print("MINIMAP_SHOT ", file_name)


func _capture_tour() -> void:
	for entry in TOUR_SCENES:
		var key := str(entry[0])
		var path := str(entry[1])
		global.reset_state()
		global.prologue_intro_seen = true
		global.prologue_completed = true
		global.white_deer_intro_seen = true
		global.birch_intro_seen = true
		global.sea_route_intro_seen = true
		global.coast_intro_seen = true
		global.guild_registered = true
		global.bridge_repaired = true
		global.bridge_repair_stage = 3
		if key == "birch_woodland" or key == "ember_crown_island":
			global.prologue_travel = false
			global.prologue_scene_spawn = ""
		await _load_scene(path)
		paused = false
		await _wait_frames(4)
		var player := get_first_node_in_group("Player") as Node2D
		if player != null:
			player.set("mouse_direction", Vector2(1.0, -0.2).normalized())
		controller.refresh_now()
		var region_id: String = controller.get_current_region_id()
		controller.open_full_map()
		controller.back_to_overview()
		var route_id: String = minimap_data.route_id_for_region(region_id)
		if not route_id.is_empty():
			controller.show_route_detail(route_id)
		else:
			var world_id: String = minimap_data.world_area_id_for_region(region_id)
			if not world_id.is_empty():
				controller.show_region_detail(world_id)
		await _wait_frames(3)
		await _capture("minimap_tour_%s" % key)
		controller.close_full_map()
		paused = false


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
