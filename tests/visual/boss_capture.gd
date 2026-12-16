extends Node2D

const MAP := preload("res://scenes/maps/birch_woodland_overworld.tscn")
const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://boss_capture_save_backup.json"

var had_save := false
var map: Node

func _ready() -> void:
	_backup_save()
	Global.bridge_repaired = false
	Global.boss_defeated = false
	map = MAP.instantiate()
	add_child(map)
	await get_tree().create_timer(2.0).timeout
	var player := get_tree().get_first_node_in_group("Player") as Node2D
	if player != null:
		player.global_position = Vector2(440, 1250)
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam != null:
			cam.make_current()
			cam.position_smoothing_enabled = false
	await get_tree().create_timer(0.5).timeout
	var fog := map.get_node_or_null("BossFog")
	if fog != null and fog.has_method("show_fog"):
		fog.call("show_fog")
	print("FOG ", fog, " visible=", fog.visible if fog else "n/a", " bridge=", Global.bridge_repaired)
	_hide_game_ui()
	await _shot("boss_fog_before")

	Global.bridge_repaired = true
	await get_tree().create_timer(3.5).timeout
	await _shot("boss_fog_after")

	if player != null:
		player.global_position = Vector2(520, 1330)
	await get_tree().create_timer(2.0).timeout
	await _shot("boss_fight")

	var boss := map.get_node_or_null("Layers/Boss")
	print("BOSS ", boss, " defeated=", Global.boss_defeated, " script=", boss.get_script(), " has=", boss.has_method("_spawn_impact"))
	if boss != null and boss.has_method("_spawn_blue_burst"):
		boss.call("_spawn_blue_burst", (boss as Node2D).global_position + Vector2(0, -20))
		boss.call("_spawn_ring", 120.0, Color(0.32, 0.75, 1.0, 0.72), 0.45)
		await get_tree().create_timer(0.18).timeout
		await _shot("boss_impact")

	_restore_save()
	get_tree().quit()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://docs/visual/captures/" + name + ".png")
	print("SHOT ", name)

func _hide_game_ui() -> void:
	for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if layer is CanvasLayer and layer.layer >= 2:
			layer.visible = false

func _backup_save() -> void:
	had_save = FileAccess.file_exists(SAVE_PATH)
	if not had_save:
		return
	var src := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var dst := FileAccess.open(SAVE_BACKUP, FileAccess.WRITE)
	if src != null and dst != null:
		dst.store_buffer(src.get_buffer(src.get_length()))

func _restore_save() -> void:
	if had_save and FileAccess.file_exists(SAVE_BACKUP):
		var src := FileAccess.open(SAVE_BACKUP, FileAccess.READ)
		var dst := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if src != null and dst != null:
			dst.store_buffer(src.get_buffer(src.get_length()))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
