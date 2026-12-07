extends Node

# Headless check for the East Gate Z unlock and the no-Z training flow.

var failures: Array[String] = []


func _ready() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		print("FAIL: ", message)
	else:
		print("OK: ", message)


func _run() -> void:
	Engine.time_scale = 1.0
	Global.reset_state()
	Global.gareth_talked = true
	Global.profession = "warrior"
	Global.tutorial_attack_done = true
	Global.tutorial_weapon_skill_done = true
	Global.prologue_chest_opened = true
	var east_scene: PackedScene = load("res://scenes/prologue/east_gate.tscn")
	var east = east_scene.instantiate()
	add_child(east)
	await get_tree().process_frame
	var player = east.get("player")
	_check(player != null, "East Gate player exists")
	if player != null:
		player.call("setup_profession", "warrior")
		player.call("set_input_locked", false)
		player.set("dead", false)
		player.set("dash_timer", 0.0)
		player.set("dash_cd_timer", 0.0)
		player.call("_trigger_skill")
		_check(float(player.get("dash_timer")) <= 0.0, "Z unavailable before East Gate clears")
		east.call("_finish_assault")
		_check(Global.profession_skill_unlocked, "East Gate clear unlocks Z")
		player.set("dash_timer", 0.0)
		player.set("dash_cd_timer", 0.0)
		player.set("dead", false)
		player.call("set_input_locked", false)
		player.call("_trigger_skill")
		_check(float(player.get("dash_timer")) > 0.0, "Z available after East Gate clears")
	if failures.is_empty():
		print("PROLOGUE_FLOW_OK")
	else:
		print("PROLOGUE_FLOW_FAILED: ", failures.size())
	get_tree().quit()
