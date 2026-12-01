extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

var attack_actions := 0
var player


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame
	player.call("setup_profession", "warrior", false)
	player.training_action.connect(_on_training_action)
	Input.action_press("action")
	await get_tree().create_timer(1.0).timeout
	Input.action_release("action")
	if attack_actions >= 2:
		print("HOLD_ATTACK_SMOKE_OK")
	else:
		push_error("HOLD_ATTACK_SMOKE_FAIL actions=%d" % attack_actions)
	get_tree().quit()


func _on_training_action(action_name: String) -> void:
	if action_name == "attack":
		attack_actions += 1
