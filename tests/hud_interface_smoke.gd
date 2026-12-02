extends Node

const PROLOGUE_HUD_SCENE: PackedScene = preload("res://scenes/prologue/prologue_hud.tscn")
const EMBER_SCENE: PackedScene = preload("res://scenes/maps/ember_crown_island_overworld.tscn")

const REQUIRED_METHODS := [
	"_refresh_stats",
	"_refresh_weapon_bar",
	"clear_interaction",
	"hide_channel",
	"hide_hint",
	"open_crafting",
	"open_diary",
	"open_note",
	"open_profession_select",
	"refresh_quick_slots",
	"set_attack_tint",
	"set_objective",
	"show_banner",
	"show_channel",
	"show_dialog",
	"show_hint",
	"show_interaction",
	"show_notice",
	"show_tutorial",
]

var failures: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await _check_hud("prologue", PROLOGUE_HUD_SCENE.instantiate(), "")
	await _check_hud("level", EMBER_SCENE.instantiate(), "HUD")
	if failures.is_empty():
		print("HUD_INTERFACE_SMOKE_OK")
	else:
		for failure in failures:
			push_error("HUD_INTERFACE_SMOKE_FAIL: " + failure)
		print("HUD_INTERFACE_SMOKE_FAILED count=%d" % failures.size())
	for node in get_tree().get_nodes_in_group("Ambience"):
		node.queue_free()
	for node in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		var audio := node as AudioStreamPlayer
		if audio != null:
			audio.stop()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()


func _check_hud(label: String, root: Node, hud_path: String) -> void:
	add_child(root)
	await get_tree().process_frame
	var hud := root if hud_path.is_empty() else root.find_child(hud_path, true, false)
	_check(hud != null, "%s HUD not found" % label)
	if hud == null:
		root.queue_free()
		await get_tree().process_frame
		return
	for method_name in REQUIRED_METHODS:
		_check(hud.has_method(method_name), "%s missing %s" % [label, method_name])
	if not failures.is_empty():
		root.queue_free()
		await get_tree().process_frame
		return
	hud.call("show_notice", "接口测试", 0.1)
	hud.call("show_dialog", "测试", "对话框兼容接口")
	hud.call("show_interaction", "交互测试")
	hud.call("clear_interaction")
	hud.call("set_objective", "目标测试")
	hud.call("show_tutorial", "教学测试")
	hud.call("set_attack_tint", true)
	hud.call("set_attack_tint", false)
	hud.call("show_channel", 0.5, "进度测试")
	hud.call("hide_channel")
	hud.call("refresh_quick_slots")
	hud.call("_refresh_weapon_bar")
	hud.call("_refresh_stats")
	hud.call("open_note", "手记测试", "内容")
	await get_tree().process_frame
	_check(bool(hud.get("diary_open")), "%s note did not open" % label)
	var diary_ui = hud.get("diary_ui")
	if diary_ui != null:
		diary_ui.call("close")
	await get_tree().process_frame
	_check(not bool(hud.get("diary_open")), "%s note did not close" % label)
	root.queue_free()
	await get_tree().process_frame


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
