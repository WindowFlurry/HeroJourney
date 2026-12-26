extends SceneTree

const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://visual_capture_save_backup.json"

var scene_path := ""
var out_path := ""
var hide_hud := false
var capture_position := Vector2.INF
var capture_health := -1
var capture_potions := -1
var capture_delay := 0.4
var dismiss_dialogs := false
var had_save := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args: Array[String] = []
	for arg in OS.get_cmdline_user_args():
		args.append(arg)
	for arg in OS.get_cmdline_args():
		if not args.has(arg):
			args.append(arg)
	var index := 0
	while index < args.size():
		var arg := args[index]
		if arg.begins_with("--scene="):
			scene_path = arg.trim_prefix("--scene=")
		elif arg == "--scene" and index + 1 < args.size():
			index += 1
			scene_path = args[index]
		elif arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
		elif arg == "--out" and index + 1 < args.size():
			index += 1
			out_path = args[index]
		elif arg == "--hide-hud":
			hide_hud = true
		elif arg == "--dismiss-dialogs":
			dismiss_dialogs = true
		elif arg.begins_with("--position="):
			capture_position = _parse_position(arg.trim_prefix("--position="))
		elif arg == "--position" and index + 1 < args.size():
			index += 1
			capture_position = _parse_position(args[index])
		elif arg.begins_with("--health="):
			capture_health = int(arg.trim_prefix("--health="))
		elif arg == "--health" and index + 1 < args.size():
			index += 1
			capture_health = int(args[index])
		elif arg.begins_with("--potions="):
			capture_potions = int(arg.trim_prefix("--potions="))
		elif arg == "--potions" and index + 1 < args.size():
			index += 1
			capture_potions = int(args[index])
		elif arg.begins_with("--delay="):
			capture_delay = maxf(float(arg.trim_prefix("--delay=")), 0.0)
		elif arg == "--delay" and index + 1 < args.size():
			index += 1
			capture_delay = maxf(float(args[index]), 0.0)
		index += 1
	if scene_path.is_empty():
		print("CAPTURE_ARGS ", args)
		push_error("capture_scene: missing --scene=res://...")
		quit(1)
		return
	if out_path.is_empty():
		out_path = "res://docs/visual/captures/capture.png"
	_backup_save()
	var err := change_scene_to_file(scene_path)
	if err != OK:
		push_error("capture_scene: cannot load " + scene_path)
		_restore_save()
		quit(1)
		return
	await create_timer(1.2).timeout
	if dismiss_dialogs:
		var hud := get_first_node_in_group("HUD")
		if hud != null:
			for i in 12:
				if not bool(hud.get("dialog_active")):
					break
				hud.call("close_dialog")
				await process_frame
				await process_frame
	var player := get_first_node_in_group("Player")
	if player != null:
		if capture_position != Vector2.INF:
			player.global_position = capture_position
		if capture_health >= 0:
			player.call("debug_set_health", capture_health)
	if capture_potions >= 0:
		var global := root.get_node_or_null("Global")
		if global != null:
			global.inventory["potion"] = capture_potions
	await create_timer(capture_delay).timeout
	if hide_hud:
		_hide_game_ui()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var absolute := ProjectSettings.globalize_path(out_path)
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	var save_err := image.save_png(absolute)
	_restore_save()
	if save_err != OK:
		push_error("capture_scene: save failed " + absolute)
		quit(1)
		return
	print("CAPTURE_OK ", out_path, " ", image.get_width(), "x", image.get_height())
	quit()


func _parse_position(raw: String) -> Vector2:
	var parts := raw.split(",")
	if parts.size() != 2:
		return Vector2.INF
	return Vector2(float(parts[0]), float(parts[1]))


func _backup_save() -> void:
	had_save = FileAccess.file_exists(SAVE_PATH)
	if not had_save:
		return
	var source := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var target := FileAccess.open(SAVE_BACKUP, FileAccess.WRITE)
	if source != null and target != null:
		target.store_buffer(source.get_buffer(source.get_length()))


func _restore_save() -> void:
	if had_save and FileAccess.file_exists(SAVE_BACKUP):
		var source := FileAccess.open(SAVE_BACKUP, FileAccess.READ)
		var target := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if source != null and target != null:
			target.store_buffer(source.get_buffer(source.get_length()))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
	else:
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		if FileAccess.file_exists(SAVE_BACKUP):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))


func _hide_game_ui() -> void:
	for layer in root.find_children("*", "CanvasLayer", true, false):
		if layer is CanvasLayer and layer.layer >= 2:
			layer.visible = false
