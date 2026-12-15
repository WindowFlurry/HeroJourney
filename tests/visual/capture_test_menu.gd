extends SceneTree

# 截取测试模式菜单，检查“小Boss 直达”三个按钮的布局。
func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var err := change_scene_to_file("res://scenes/maps/white_deer_town_overworld.tscn")
	if err != OK:
		quit(1)
		return
	await create_timer(1.2).timeout
	var test_jump := root.get_node_or_null("TestJump")
	if test_jump == null:
		quit(1)
		return
	test_jump.call("open_menu")
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var absolute := ProjectSettings.globalize_path("res://docs/visual/captures/test_menu_boss_jumps.png")
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	image.save_png(absolute)
	print("CAPTURE test_menu_boss_jumps")
	test_jump.call("close_menu")
	quit()


func _finish() -> void:
	quit()
