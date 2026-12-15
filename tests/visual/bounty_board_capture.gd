extends Node

const BOARD_SCENE: PackedScene = preload("res://scenes/bounty/bounty_board.tscn")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Global.reset_state()
	Global.guild_registered = true
	Global.gareth_talked = true
	Global.profession = "warrior"
	Global.east_gate_cleared = true
	Global.guild_contribution_points = 128
	QuestSystem._initialize_adventure_rank("gold")
	BountySystem.reset_state(false)
	BountySystem.ensure_slots()
	var board := BOARD_SCENE.instantiate() as Control
	add_child(board)
	board.call("open", null)
	get_tree().paused = false
	for i in 4:
		await get_tree().process_frame
	var viewport_texture := get_viewport().get_texture()
	if viewport_texture == null:
		print("BOUNTY_BOARD_CAPTURE_SKIP_HEADLESS")
		get_tree().quit(0)
		return
	var image := viewport_texture.get_image()
	var output := "res://docs/visual/captures/bounty_board_v1.png"
	var result := image.save_png(ProjectSettings.globalize_path(output))
	if result == OK:
		print("BOUNTY_BOARD_CAPTURE_OK ", output)
	else:
		push_error("BOUNTY_BOARD_CAPTURE_FAIL " + str(result))
	get_tree().quit(0 if result == OK else 1)
