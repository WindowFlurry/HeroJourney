extends Node

## 挂在 root 上跑：验证从公会室内走进门洞能直接回到镇里。

func run(guild: Node) -> void:
	await get_tree().create_timer(1.2).timeout
	var player := get_tree().get_first_node_in_group("Player")
	if player == null:
		print("[check] no player")
		get_tree().quit()
		return
	player.global_position = Vector2(240, 196)
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	_shot("res://docs/visual/captures/guild_exit_before.png")

	player.global_position = Vector2(240, 212)
	var exited := false
	for i in 10:
		await get_tree().create_timer(0.5).timeout
		var cur := get_tree().current_scene
		if cur != null and String(cur.name) == "WhiteDeerTownOverworld":
			exited = true
			break
	print("[check] exited=%s" % exited)
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	_shot("res://docs/visual/captures/guild_exit_after.png")
	get_tree().quit()


func _shot(path: String) -> void:
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(path)
	print("[shot] -> %s %s" % [path, error_string(err)])

