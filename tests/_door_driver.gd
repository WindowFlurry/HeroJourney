extends Node

## 挂在 root 上跑，场景切换后不会被释放，用来跨场景验证门口传送。

func run(town: Node) -> void:
	await get_tree().create_timer(1.0).timeout
	var hud := town.get_node_or_null("HUD")
	if hud != null and hud.has_method("close_dialog"):
		for i in 6:
			hud.call("close_dialog")
			await get_tree().process_frame
	await get_tree().create_timer(6.0).timeout

	var player := town.get_node_or_null("Player")
	if player != null:
		player.global_position = Vector2(720, 200)
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	_shot("res://docs/visual/captures/guild_door_before.png")

	# 走进门口区域（不按键），看是否自动传送
	if player != null:
		player.global_position = Vector2(720, 170)
	var entered := false
	for i in 10:
		await get_tree().create_timer(0.5).timeout
		var cur := get_tree().current_scene
		if cur != null and String(cur.name) == "GuildInterior":
			entered = true
			break
	print("[check] entered=%s" % entered)
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	_shot("res://docs/visual/captures/guild_door_entered.png")
	get_tree().quit()


func _shot(path: String) -> void:
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(path)
	print("[shot] -> %s %s" % [path, error_string(err)])
