extends Node

const PROLOGUE_HUD_SCENE: PackedScene = preload("res://scenes/prologue/prologue_hud.tscn")
const EMBER_SCENE: PackedScene = preload("res://scenes/maps/ember_crown_island_overworld.tscn")
const HUD_LAYOUT := preload("res://scenes/ui/hud_layout.gd")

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
	"show_item",
	"show_notice",
	"show_tutorial",
]

var failures: Array[String] = []
var layout_signatures: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await _check_hud("prologue", PROLOGUE_HUD_SCENE.instantiate(), "")
	await _check_hud("level", _extract_level_hud(), "")
	if layout_signatures.size() == 2:
		_check(
			str(layout_signatures["prologue"]) == str(layout_signatures["level"]),
			"prologue HUD fixed layout matches Birch level HUD"
		)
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


func _extract_level_hud() -> CanvasLayer:
	# 隔离 HUD，避免地图脚本在测试期间插入标题或提示。
	var map := EMBER_SCENE.instantiate()
	var hud := map.get_node("HUD") as CanvasLayer
	for node in hud.find_children("*", "", true, false):
		node.owner = null
	map.remove_child(hud)
	hud.owner = null
	map.free()
	return hud


func _check_hud(label: String, root: Node, hud_path: String) -> void:
	add_child(root)
	await get_tree().process_frame
	var hud := root if hud_path.is_empty() else root.find_child(hud_path, true, false)
	_check(hud != null, "%s HUD not found" % label)
	if hud == null:
		root.queue_free()
		await get_tree().process_frame
		return
	layout_signatures[label] = _layout_signature(hud)
	for method_name in REQUIRED_METHODS:
		_check(hud.has_method(method_name), "%s missing %s" % [label, method_name])
	_check(hud.find_child("ObjectivePanel", true, false) == null, "%s top task panel is removed" % label)
	_check(hud.find_child("ObjectiveLabel", true, false) == null, "%s top task label is removed" % label)
	if not failures.is_empty():
		root.queue_free()
		await get_tree().process_frame
		return
	await _check_prompt_placement(hud, label)
	await _check_centered_overlays(hud, label)
	await _check_prompts(hud, label)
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


func _check_prompt_placement(hud: Node, label: String) -> void:
	var actor := Node2D.new()
	add_child(actor)
	actor.position = Vector2(240, 135)
	var previous_actor = hud.get("_actor")
	hud.set("_actor", actor)
	var banner := hud.get("_banner") as Control
	var hint := hud.get("_hint") as Control
	if banner != null:
		banner.visible = true
	hud.call("clear_interaction")
	hud.call("show_interaction", "[Ctrl+G] 前往灰杉村")
	await get_tree().process_frame
	var actor_screen_position := actor.get_global_transform_with_canvas().origin
	var expected := HUD_LAYOUT.interaction_prompt_position(actor_screen_position, hint.size)
	_check(hint.position.is_equal_approx(expected), "%s transition prompt uses shared lower-middle rule" % label)
	var prompt_center_y := hint.position.y + hint.size.y * 0.5
	var midpoint_y := (actor_screen_position.y + HUD_LAYOUT.SKILL_BAR_RECT.position.y) * 0.5
	_check(prompt_center_y > actor_screen_position.y and prompt_center_y < HUD_LAYOUT.SKILL_BAR_RECT.position.y, "%s prompt sits between player and skill bar" % label)
	_check(prompt_center_y < midpoint_y, "%s prompt sits slightly above the midpoint" % label)
	if banner != null:
		banner.visible = false
	hud.call("show_interaction", "[Ctrl+G] 前往灰杉村")
	await get_tree().process_frame
	_check(hint.position.is_equal_approx(expected), "%s prompt does not move when overlays change" % label)
	hud.call("show_interaction", "[Ctrl+G] 打开宝箱")
	await get_tree().process_frame
	var shared_expected := HUD_LAYOUT.interaction_prompt_position(actor_screen_position, hint.size)
	_check(hint.position.is_equal_approx(shared_expected), "%s non-transition prompt uses the same rule" % label)
	for i in 8:
		hud.call("clear_interaction")
		hud.call("show_interaction", "[Ctrl+G] 前往灰杉村")
		await get_tree().process_frame
	_check(hint.visible and hint.modulate.a > 0.99, "%s repeated show after clear stays opaque" % label)
	hud.call("clear_interaction")
	hud.set("_actor", previous_actor)
	actor.queue_free()
	await get_tree().process_frame


func _check_centered_overlays(hud: Node, label: String) -> void:
	var notice := hud.get("notice_panel") as Control
	var banner := hud.get("_banner") as Control
	hud.call("clear_interaction")
	hud.call("show_notice", "通知居中测试", 0.05)
	await get_tree().process_frame
	_check(notice != null and notice.visible, "%s notice is visible" % label)
	if notice != null:
		var notice_rect := Rect2(notice.position, notice.size)
		_check(notice_rect.get_center().is_equal_approx(HUD_LAYOUT.TITLE_NOTICE_POSITION), "%s notice uses title/notice position (rect=%s)" % [label, notice_rect])
	hud.call("show_banner", "标题居中测试", "", 0.05)
	await get_tree().process_frame
	_check(banner != null and banner.visible, "%s banner is visible" % label)
	if banner != null:
		_check(banner.position.is_equal_approx(HUD_LAYOUT.TITLE_NOTICE_POSITION), "%s banner uses title/notice position" % label)
	_check(notice != null and not notice.visible, "%s banner and notice never overlap at center" % label)
	hud.call("show_notice", "标题结束后的通知", 0.2)
	await get_tree().process_frame
	_check(notice != null and not notice.visible, "%s notice waits while banner uses center" % label)
	await get_tree().create_timer(1.0).timeout
	_check(notice != null and notice.visible, "%s queued notice appears after banner" % label)
	if notice != null:
		var notice_rect := Rect2(notice.position, notice.size)
		_check(notice_rect.get_center().is_equal_approx(HUD_LAYOUT.TITLE_NOTICE_POSITION), "%s queued notice uses title/notice position (rect=%s)" % [label, notice_rect])
	await get_tree().create_timer(0.8).timeout


func _check_prompts(hud: Node, label: String) -> void:
	hud.call("show_interaction", "[Ctrl+G] 进入冒险者公会")
	_check(hud.get("_key").text == "Ctrl+G", label + " dynamic keycap")
	hud.call("show_channel", 0.5, "抢修木桥 第 2/3 段")
	_check(not hud.get("_hint").visible and hud.get("channel_fill").size.x == 69, label + " progress replaces prompt")
	hud.call("hide_channel")
	hud.call("show_item", "潮门钥匙", preload("res://graphics/coast/tide_key.png"), 1, 0.1)
	hud.call("show_notice", "潮门已开启", 0.8)
	_check(hud.get("notice_label").text.contains("钥匙"), label + " pickup not overwritten")
	await get_tree().create_timer(0.65).timeout
	_check(hud.get("notice_label").text == "潮门已开启", label + " gate notification follows pickup")
	hud.call("show_notice", "守钟失败：离开钟楼太久，请回到钟楼中央按 [Ctrl+Alt+Shift+G] 重新开始。")
	await get_tree().process_frame
	var notice: Label = hud.get("notice_label")
	_check(notice.get_line_count() == notice.get_visible_line_count(), label + " all notice lines visible")
	hud.call("show_dialog", "旁白", "灰杉村，丰收祭的前夕。你在这里长大。")
	_check(not hud.get("dialog_title").visible, label + " narration has no nameplate")
	hud.call("show_dialog", "米拉", "三碑已经共鸣。")
	hud.call("close_dialog")
	_check(hud.get("dialog_title").visible and hud.get("dialog_title").text == "米拉", label + " queued speaker restores nameplate")
	hud.call("close_dialog")
	hud.call("show_banner", "第一章完成", "灰杉村之章", 0.1, "done")
	hud.call("show_banner", "三碑守护者之章", "三座誓火，任意顺序", 1.0, "chapter", "第二章")
	hud.call("show_map_title", "白鹿镇", 0.1)
	_check(hud.get("banner_label").text == "白鹿镇", label + " map first")
	await get_tree().create_timer(0.95).timeout
	_check(hud.get("banner_label").text == "第一章完成", label + " completion before next chapter")
	await get_tree().create_timer(1.25).timeout
	_check(hud.get("banner_label").text == "三碑守护者之章", label + " chapter opens after completion")


func _layout_signature(hud: Node) -> String:
	var parts: Array[String] = []
	for key in ["health_panel", "notice_panel", "_hint", "dialog_panel", "consumable_panel"]:
		var control := hud.get(key) as Control
		parts.append("%s=%s" % [key, _control_layout(control, key != "health_panel")])
	return "|".join(parts)


func _control_layout(control: Control, include_bottom: bool) -> String:
	if control == null:
		return "null"
	var bottom := control.offset_bottom if include_bottom else 0.0
	return "%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f" % [
		control.anchor_left,
		control.anchor_top,
		control.anchor_right,
		control.anchor_bottom,
		control.offset_left,
		control.offset_top,
		control.offset_right,
		bottom,
	]


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
