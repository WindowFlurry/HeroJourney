extends Node

# Headless check that the oath offer is triggered by the stele, not boss death.

var failures: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		print("FAIL: ", message)
	else:
		print("OK: ", message)


func _run() -> void:
	Global.reset_state()
	Global.profession = "warrior"
	Global.profession_skill_unlocked = true
	Global.boss_defeated = true
	var player_scene: PackedScene = load("res://scenes/player/player.tscn")
	var player = player_scene.instantiate()
	get_tree().root.add_child(player)
	await get_tree().process_frame
	var stele_scene: PackedScene = load("res://scenes/level/oath_stele.tscn")
	var stele = stele_scene.instantiate()
	add_child(stele)
	await get_tree().process_frame
	stele.set("oath_boss_id", "moir")
	# 阻止测试中的回城传送，走完完整的点碑 -> 延迟弹卡 -> 选择 -> 回城前置流程。
	Global.town_return_pending = true
	stele.call("_light")
	await get_tree().create_timer(1.5).timeout
	_check(OathChoice.visible, "stele opens oath offer")
	OathChoice.call("_choose", 0)
	await get_tree().create_timer(1.2).timeout
	_check(Global.has_oath("moir_warrior"), "stele offer grants chosen card")
	_check(Global.first_stele_lit, "stele stays lit after choosing")
	Global.town_return_pending = false
	if failures.is_empty():
		print("STELE_FLOW_OK")
	else:
		print("STELE_FLOW_FAILED: ", failures.size())
	get_tree().quit()
