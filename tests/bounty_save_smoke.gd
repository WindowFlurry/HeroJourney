extends Node

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

var failures: Array[String] = []


func _ready() -> void:
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame
	Global.reset_state()
	Global.guild_registered = true
	Global.gareth_talked = true
	Global.profession = "warrior"
	Global.east_gate_cleared = true
	QuestSystem._initialize_adventure_rank("gold")
	var slot := BountySystem._slot_from_template(0, "R120_STUMP_E")
	slot["state"] = "active"
	slot["progress_kills"] = 4
	slot["elite_charge"] = 4
	slot["elite_required"] = 7
	BountySystem.import_state({"slots": [slot], "tracked_slot": 0})
	SaveGame.save_game("悬赏存档测试")
	BountySystem.reset_state(false)
	_check(SaveGame.load_into_global(), "bounty save can be loaded")
	var loaded := BountySystem.accepted_for_region("route_120")
	_check(not loaded.is_empty(), "active bounty region persists")
	_check(str(loaded.get("state", "")) == "active", "active bounty state persists")
	_check(int(loaded.get("elite_charge", 0)) == 4, "elite charge persists")
	_check(int(loaded.get("progress_kills", 0)) == 4, "normal progress persists")
	if failures.is_empty():
		print("BOUNTY_SAVE_SMOKE_OK")
	else:
		for failure in failures:
			push_error("BOUNTY_SAVE_SMOKE_FAIL: " + failure)
		print("BOUNTY_SAVE_SMOKE_FAILED count=%d" % failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
