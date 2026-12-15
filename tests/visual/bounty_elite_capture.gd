extends Node

const ROUTE_SCENE: PackedScene = preload("res://scenes/maps/route_120_overworld.tscn")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Global.reset_state()
	Global.guild_registered = true
	Global.gareth_talked = true
	Global.profession = "warrior"
	Global.east_gate_cleared = true
	QuestSystem._initialize_adventure_rank("gold")
	var slot := BountySystem._slot_from_template(0, "R120_STUMP_E")
	slot["state"] = "active"
	slot["progress_kills"] = 7
	slot["elite_charge"] = 7
	slot["elite_required"] = 7
	slot["elite_defeated"] = false
	BountySystem.import_state({
		"slots": [slot, BountySystem._slot_from_template(1, "R110_BOAR_N"), BountySystem._slot_from_template(2, "R140_BEE_N")],
		"tracked_slot": 0,
	})
	var route := ROUTE_SCENE.instantiate()
	add_child(route)
	await get_tree().create_timer(2.15, true).timeout
	var viewport_texture := get_viewport().get_texture()
	if viewport_texture == null:
		print("BOUNTY_ELITE_CAPTURE_SKIP_HEADLESS")
		get_tree().quit(0)
		return
	var image := viewport_texture.get_image()
	var output := "res://docs/visual/captures/bounty_elite_v1.png"
	var result := image.save_png(ProjectSettings.globalize_path(output))
	if result == OK:
		print("BOUNTY_ELITE_CAPTURE_OK ", output)
	else:
		push_error("BOUNTY_ELITE_CAPTURE_FAIL " + str(result))
	get_tree().quit(0 if result == OK else 1)
