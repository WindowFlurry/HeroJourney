extends SceneTree

const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://minimap_capture_save_backup.json"
const GRAYFIR := "res://scenes/maps/grayfir_village_overworld.tscn"
const SACRED_VALLEY := "res://scenes/maps/sacred_valley_overworld.tscn"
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
var controller


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	global = root.get_node("Global")
	controller = root.get_node("MinimapController")
	global.reset_state()
	global.prologue_intro_seen = true
	global.prologue_completed = true
	global.gareth_talked = true
	global.profession = "mage"
	global.guild_registered = true
	global.first_stele_lit = true
	await _load_scene(GRAYFIR)
	var player := get_first_node_in_group("Player") as Node2D
	if player != null:
		player.global_position = Vector2(420, 270)
	player.set("mouse_direction", Vector2(1.0, -0.35).normalized())
	controller.refresh_now()
	await _wait_frames(4)
	await _capture("minimap_grayfir_local")
	controller.open_full_map()
	await _wait_frames(4)
	await _capture("minimap_grayfir_full")
	controller.close_full_map()

	global.reset_state()
	global.sacred_valley_intro_seen = true
	await _load_scene(SACRED_VALLEY)
	player = get_first_node_in_group("Player") as Node2D
	if player != null:
		player.global_position = Vector2(470, 310)
	player.set("mouse_direction", Vector2(0.0, -1.0))
	controller.refresh_now()
	await _wait_frames(4)
	await _capture("minimap_sacred_local")
	await _capture_after_toggle("minimap_sacred_full")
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


func _capture_after_toggle(file_name: String) -> void:
	controller.open_full_map()
	await _wait_frames(4)
	await _capture(file_name)
	controller.close_full_map()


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
		controller.open_full_map()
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
