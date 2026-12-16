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
	var panel := get_tree().get_first_node_in_group("ConsumableHUD")
	if player != null:
		player.call("setup_profession", "warrior")
		player.set("health", maxi(1, int(player.get("max_health")) - 4))
		var runtime = player.get_node_or_null("SkillRuntime")
		if runtime != null:
			runtime.set("mana", float(runtime.get("max_mana")) - 18.0)
	await get_tree().create_timer(0.45, true).timeout
	var viewport_texture := get_viewport().get_texture()
	if viewport_texture == null:
		print("CONSUMABLE_HUD_CAPTURE_SKIP_HEADLESS")
		get_tree().quit(0)
		return
	var states := [
		{"name": "weapon", "slot": 0, "red_cd": 0.0, "blue_cd": 0.0},
		{"name": "red", "slot": 1, "red_cd": 1.2, "blue_cd": 0.0},
		{"name": "blue", "slot": 2, "red_cd": 0.0, "blue_cd": 1.2},
	]
	var failed := false
	for state in states:
		if player != null:
			player.set("selected_slot", int(state["slot"]))
			player.set("potion_cooldown_timer", float(state["red_cd"]))
			player.set("mana_potion_cooldown_timer", float(state["blue_cd"]))
			player.call("_cancel_slot_hold")
		if panel != null:
			panel.call("_refresh")
			panel.call("queue_redraw")
		for i in 3:
			await get_tree().process_frame
		var image := viewport_texture.get_image()
		var output := "res://docs/visual/captures/consumable_hud_%s.png" % str(state["name"])
		var result := image.save_png(ProjectSettings.globalize_path(output))
		if result == OK:
			print("CONSUMABLE_HUD_CAPTURE_OK ", output)
		else:
			failed = true
			push_error("CONSUMABLE_HUD_CAPTURE_FAIL " + str(result))
	get_tree().quit(1 if failed else 0)
