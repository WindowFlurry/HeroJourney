extends Node

# Headless check that lighting the stele finishes the contract and returns flow,
# and that the post-boss three-choice oath UI is hidden.

const SAVE_PATH := "user://savegame.json"
const SAVE_BACKUP := "user://stele_flow_smoke_save_backup.json"

var failures: Array[String] = []
var had_save := false


func _ready() -> void:
	_backup_save()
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
	# 阻止测试中的回城传送，走完完整的点碑 -> 契约动画 -> 跳过三选一 -> 回城前置流程。
	Global.town_return_pending = true
	stele.call("_light")
	await get_tree().create_timer(2.4).timeout
	_check(not OathChoice.visible, "post-boss oath choice UI stays hidden after contract")
	_check(not get_tree().paused, "hidden oath choice does not pause the game")
	_check(not bool(stele.get("contract_active")), "contract animation finishes")
	_check(Global.first_stele_lit, "stele stays lit after lighting")
	_check(Global.pending_oath_boss.is_empty(), "no pending oath offer is queued")
	_check(not bool(player.get("input_locked")), "player input unlocks after contract")
	# 旧存档遗留的待选状态也应被静默清理，不弹出隐藏的三选一 UI。
	Global.pending_oath_boss = "moir"
	Global.pending_oath_cards.assign(["moir_warrior"])
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not OathChoice.visible, "legacy pending oath offer stays hidden")
	_check(Global.pending_oath_boss.is_empty(), "legacy pending oath offer is cleared silently")
	Global.town_return_pending = false
	if failures.is_empty():
		print("STELE_FLOW_OK")
	else:
		print("STELE_FLOW_FAILED: ", failures.size())
	_restore_save()
	get_tree().quit()


func _backup_save() -> void:
	had_save = FileAccess.file_exists(SAVE_PATH)
	if not had_save:
		return
	var source := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var target := FileAccess.open(SAVE_BACKUP, FileAccess.WRITE)
	if source != null and target != null:
		target.store_buffer(source.get_buffer(source.get_length()))


func _restore_save() -> void:
	if had_save and FileAccess.file_exists(SAVE_BACKUP):
		var source := FileAccess.open(SAVE_BACKUP, FileAccess.READ)
		var target := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if source != null and target != null:
			target.store_buffer(source.get_buffer(source.get_length()))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
	elif not had_save and FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
