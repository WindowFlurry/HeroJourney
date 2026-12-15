extends Node2D

## 临时截图工具：加载公会主厅，等横幅结束后保存两张 1920x1080 截图。
## 用法：godot --path . res://tests/guild_interior_shot.tscn

func _ready() -> void:
	var pack := load("res://scenes/town/guild_interior.tscn") as PackedScene
	var inst := pack.instantiate()
	add_child(inst)
	await get_tree().process_frame
	await get_tree().create_timer(5.5).timeout
	await RenderingServer.frame_post_draw
	_save("res://docs/visual/captures/guild_interior_hud.png")

	var hud := inst.get_node_or_null("HUD")
	if hud != null:
		hud.visible = false
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	_save("res://docs/visual/captures/guild_interior_v1.png")

	# 柜台前：看米拉站位与交互提示
	if hud != null:
		hud.visible = true
	var player := get_tree().get_first_node_in_group("Player")
	if player != null:
		player.global_position = Vector2(288, 178)
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	_save("res://docs/visual/captures/guild_counter_prompt.png")
	get_tree().quit()


func _save(path: String) -> void:
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(path)
	print("[shot] %s -> %s %s" % [image.get_size(), path, error_string(err)])
