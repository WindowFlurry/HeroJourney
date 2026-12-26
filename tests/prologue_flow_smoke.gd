extends Node

# Headless check for passive-on-selection and active skills requiring guild acquisition.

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
	var grayfir_script := load("res://scenes/maps/grayfir_overworld.gd") as Script
	var intro_lines: Array = grayfir_script.get_script_constant_map().get("INTRO_LINES", [])
	var controls_intro := false
	for line in intro_lines:
		var text := str(line)
		if text.contains("WASD") and text.contains("左键") and text.contains("长按"):
			controls_intro = true
			break
	_check(controls_intro, "start intro teaches WASD movement, left-click attack, and hold-to-attack")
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
		_check(Global.has_learned_skill("warrior_war_intent", "warrior"), "profession selection grants passive")
		_check(not Global.has_learned_skill("warrior_breach_charge", "warrior"), "profession selection does not grant active")
		player.call("set_input_locked", false)
		player.set("dead", false)
		var runtime = player.get_node("SkillRuntime")
		_check(not bool(runtime.call("cast_slot", 0)), "empty active slot cannot cast")
		east.call("_finish_assault")
		_check(Global.profession_skill_unlocked, "East Gate clear enables profession skill flag")
		player.set("dead", false)
		player.call("set_input_locked", false)
		_check(not bool(runtime.call("cast_slot", 0)), "empty active slot still cannot cast after East Gate")
		Global.learn_skill("warrior_breach_charge", true)
		player.set("dead", false)
		player.call("set_input_locked", false)
		runtime.call("refresh_loadout")
		_check(bool(runtime.call("cast_slot", 0)), "active skill casts after being acquired")
	if failures.is_empty():
		print("PROLOGUE_FLOW_OK")
	else:
		print("PROLOGUE_FLOW_FAILED: ", failures.size())
	get_tree().quit()
