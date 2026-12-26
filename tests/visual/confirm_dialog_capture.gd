extends Node

# 「新的旅程」确认弹窗截图：主菜单做背景，弹窗叠在上面。
# 不写 user:// 存档，只把主菜单的存档行换成展示用文本。
# 运行：Godot --display-driver windows --resolution 1920x1080 res://tests/visual/confirm_dialog_capture.tscn

const MENU := preload("res://scenes/ui/main_menu.tscn")
const CONFIRM := preload("res://scenes/ui/new_game_confirm.tscn")
const OUT_DEFAULT := "res://docs/visual/captures/new_game_confirm.png"
const OUT_FOCUS := "res://docs/visual/captures/new_game_confirm_hover.png"
const SAVE_LINE := "白鹿镇  ·  见习  ·  20:41"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")


func _run() -> void:
	var menu := MENU.instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().create_timer(0.40).timeout

	for child in menu.get_node("Stage/Navigation").get_children():
		if child is Label:
			child.text = SAVE_LINE
	menu.call("_set_menu_enabled", false)

	var confirm := CONFIRM.instantiate()
	menu.get_node("Stage").add_child(confirm)
	confirm.call("open", "当前进度：%s" % SAVE_LINE)
	await get_tree().create_timer(0.55).timeout
	_save(OUT_DEFAULT)

	confirm.get_node("Box/BtnOverwrite").grab_focus()
	await get_tree().create_timer(0.40).timeout
	_save(OUT_FOCUS)

	print("CONFIRM_CAPTURE_OK")
	get_tree().quit()


func _save(path: String) -> void:
	var texture := get_viewport().get_texture()
	if texture == null:
		push_error("CONFIRM_CAPTURE_FAIL null texture " + path)
		return
	var image := texture.get_image()
	var absolute := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	var result := image.save_png(absolute)
	if result != OK:
		push_error("CONFIRM_CAPTURE_FAIL %s %d" % [path, result])
	else:
		print("CONFIRM_CAPTURE_SAVED ", path)
