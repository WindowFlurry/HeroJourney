extends Node

const ROUTE_SCENE: PackedScene = preload("res://scenes/maps/route_120_overworld.tscn")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Global.reset_state()
	Global.set_profession("warrior", true)
	Global.guild_registered = true
	Global.gareth_talked = true
	Global.east_gate_cleared = true
	Global.inventory["potion"] = 2
	Global.inventory["mana_potion"] = 3
	var route := ROUTE_SCENE.instantiate()
	add_child(route)
	await get_tree().process_frame
	var player := get_tree().get_first_node_in_group("Player")
	if player != null:
		player.call("setup_profession", "warrior")
		player.set("health", int(player.get("max_health")) - 24)
		var runtime = player.get_node_or_null("SkillRuntime")
		if runtime != null:
			runtime.set("mana", float(runtime.get("max_mana")) - 18.0)
		player.set("potion_cooldown_timer", 1.2)
	await get_tree().create_timer(0.45, true).timeout
	for i in 3:
		await get_tree().process_frame
	var viewport_texture := get_viewport().get_texture()
	if viewport_texture == null:
		print("CONSUMABLE_HUD_CAPTURE_SKIP_HEADLESS")
		get_tree().quit(0)
		return
	var image := viewport_texture.get_image()
	var output := "res://docs/visual/captures/consumable_hud_v1.png"
	var result := image.save_png(ProjectSettings.globalize_path(output))
	if result == OK:
		print("CONSUMABLE_HUD_CAPTURE_OK ", output)
	else:
		push_error("CONSUMABLE_HUD_CAPTURE_FAIL " + str(result))
	get_tree().quit(0 if result == OK else 1)
