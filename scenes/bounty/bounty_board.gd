extends Control

const Growth := preload("res://scenes/ui/growth_skin.gd")

signal closed

var player
var title_label: Label
var contribution_label: Label
var row_panels: Array[Panel] = []
var row_details: Array[Label] = []
var row_info_labels: Array[Label] = []
var row_primary_buttons: Array[Button] = []
var row_secondary_buttons: Array[Button] = []
var refresh_button: Button
var confirm_blocker: ColorRect
var confirm_panel: Panel
var confirm_label: Label
var pending_abandon_slot := -1
var _was_paused := false
var _was_locked := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()
	BountySystem.state_changed.connect(_on_bounty_state_changed)


func open(player_node: Node) -> void:
	player = player_node
	_was_paused = get_tree().paused
	_was_locked = bool(player.get("input_locked")) if player != null else false
	BountySystem.ensure_slots()
	visible = true
	confirm_blocker.visible = false
	confirm_panel.visible = false
	pending_abandon_slot = -1
	_refresh()
	if player != null:
		player.call("set_input_locked", true)
	get_tree().paused = true


func close() -> void:
	if not visible:
		return
	visible = false
	confirm_blocker.visible = false
	confirm_panel.visible = false
	get_tree().paused = _was_paused
	if player != null:
		player.call("set_input_locked", _was_locked)
	closed.emit()


func _build() -> void:
	var frame := Growth.frame(self)
	title_label = Growth.label(frame, "公会委托", Rect2(16, 6, 160, 19), 11, Growth.TITLE)
	contribution_label = Growth.label(frame, "", Rect2(186, 7, 160, 17), 7, Growth.DIM)
	contribution_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Growth.close_button(frame, close)
	for i in 3:
		var row := Panel.new()
		row.position = Vector2(16, 33 + i * 48)
		row.size = Vector2(356, 47)
		row.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		frame.add_child(row)
		Growth.line(row, 0, 47, 356)
		var info := Growth.label(row, "", Rect2(1, 3, 134, 41), 7)
		var details := Growth.label(row, "", Rect2(136, 3, 121, 41), 6, Growth.DIM)
		var primary := Growth.button(row, "", Rect2(260, 13, 46, 20), _on_row_primary.bind(i))
		var secondary := Growth.button(row, "放弃", Rect2(311, 13, 45, 20), _request_abandon.bind(i), false)
		row_panels.append(row)
		row_info_labels.append(info)
		row_details.append(details)
		row_primary_buttons.append(primary)
		row_secondary_buttons.append(secondary)
	refresh_button = Growth.button(frame, "刷新空缺", Rect2(16, 187, 67, 20), _on_refresh, false)
	Growth.label(frame, "刷新免费，仅替换可接取栏位", Rect2(92, 187, 256, 20), 6, Growth.DIM)

	confirm_blocker = ColorRect.new()
	confirm_blocker.position = Vector2.ZERO
	confirm_blocker.size = frame.size
	confirm_blocker.color = Color(0.01, 0.008, 0.006, 0.52)
	confirm_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	confirm_blocker.z_index = 9
	confirm_blocker.visible = false
	frame.add_child(confirm_blocker)

	confirm_panel = Panel.new()
	confirm_panel.position = Vector2(75, 59)
	confirm_panel.size = Vector2(238, 102)
	confirm_panel.z_index = 10
	confirm_panel.add_theme_stylebox_override("panel", Growth.style(Growth.BG, Growth.GOLD, 3))
	frame.add_child(confirm_panel)
	Growth.label(confirm_panel, "放弃悬赏", Rect2(16, 8, 206, 20), 10, Growth.TITLE)
	confirm_label = Growth.label(confirm_panel, "", Rect2(16, 30, 206, 34), 7)
	confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Growth.button(confirm_panel, "确认放弃", Rect2(152, 71, 71, 20), _confirm_abandon)
	Growth.button(confirm_panel, "取消", Rect2(88, 71, 55, 20), _cancel_abandon, false)
	confirm_panel.visible = false


func _refresh() -> void:
	contribution_label.text = "贡献点：%d" % Global.guild_contribution_points
	var rank_index := BountySystem.player_rank_index()
	for i in 3:
		var slot := BountySystem.get_slot(i)
		if slot.is_empty():
			row_info_labels[i].text = "尚无委托"
			row_details[i].text = ""
			row_primary_buttons[i].disabled = true
			row_secondary_buttons[i].visible = false
			continue
		var level := int(slot.get("level_index", 0))
		var state := str(slot.get("state", BountySystem.STATE_AVAILABLE))
		var kind := "精英讨伐" if str(slot.get("kind", "normal")) == "elite" else "普通讨伐"
		var progress := _progress_text(slot)
		var danger := ""
		if state == BountySystem.STATE_AVAILABLE and level == rank_index + 1:
			danger = "  [越级委托]"
		row_info_labels[i].text = "%s   %s%s\n%s · %s" % [
			BountyCatalog.level_name(level), str(slot.get("title", "悬赏")), danger,
			BountyCatalog.region_name(str(slot.get("region_id", ""))), BountyCatalog.level_title(level),
		]
		row_details[i].text = "%s · %s\n%s   +%d 贡献点" % [
			kind, str(slot.get("target_name", slot.get("target_id", ""))), progress, int(slot.get("reward", 0)),
		]
		row_details[i].add_theme_color_override("font_color", Growth.MINT if state == BountySystem.STATE_READY else Growth.DIM)
		row_primary_buttons[i].position.x = 310 if state == BountySystem.STATE_AVAILABLE else 260
		match state:
			BountySystem.STATE_AVAILABLE:
				var acceptable := BountySystem.is_slot_acceptable(i)
				if acceptable:
					row_primary_buttons[i].text = "接取"
				elif not BountySystem.can_accept_level(level):
					row_primary_buttons[i].text = "需" + BountyCatalog.level_name(maxi(0, level - 1))
				else:
					row_primary_buttons[i].text = "锁定"
				row_primary_buttons[i].disabled = not acceptable
				row_secondary_buttons[i].visible = false
			BountySystem.STATE_ACTIVE:
				row_primary_buttons[i].text = "进行中"
				row_primary_buttons[i].disabled = true
				row_secondary_buttons[i].visible = true
			BountySystem.STATE_READY:
				row_primary_buttons[i].text = "提交"
				row_primary_buttons[i].disabled = false
				row_secondary_buttons[i].visible = true
	refresh_button.disabled = not BountySystem.can_refresh()
	refresh_button.text = "刷新空缺" if not refresh_button.disabled else "无空余栏位"


func _progress_text(slot: Dictionary) -> String:
	var state := str(slot.get("state", BountySystem.STATE_AVAILABLE))
	if state == BountySystem.STATE_READY:
		return "已完成，等待提交"
	if str(slot.get("kind", "normal")) == "elite":
		if int(slot.get("elite_charge", 0)) >= int(slot.get("elite_required", 7)):
			return "七杀完成 · 精英追猎中"
		return "精英进度 %d / %d" % [int(slot.get("elite_charge", 0)), int(slot.get("elite_required", 7))]
	return "击杀进度 %d / %d" % [int(slot.get("progress_kills", 0)), int(slot.get("required_kills", 1))]


func _on_row_primary(slot_index: int) -> void:
	var slot := BountySystem.get_slot(slot_index)
	if slot.is_empty():
		return
	if str(slot.get("state", "")) == BountySystem.STATE_AVAILABLE:
		var result := BountySystem.accept_slot(slot_index)
		if bool(result.get("ok", false)):
			_notice("已接取：%s" % str(slot.get("title", "悬赏")))
			_save_board_state()
		else:
			_notice(str(result.get("reason", "无法接取")))
	elif str(slot.get("state", "")) == BountySystem.STATE_READY:
		var result := BountySystem.submit_slot(slot_index)
		if bool(result.get("ok", false)):
			_notice("提交成功，获得 %d 公会贡献点" % int(result.get("reward", 0)))
			_save_board_state()
	_refresh()


func _request_abandon(slot_index: int) -> void:
	var slot := BountySystem.get_slot(slot_index)
	if slot.is_empty() or str(slot.get("state", "")) == BountySystem.STATE_AVAILABLE:
		return
	pending_abandon_slot = slot_index
	confirm_label.text = "放弃「%s」会清空本次进度，且不会获得贡献点。确定放弃吗？" % str(slot.get("title", "悬赏"))
	confirm_blocker.visible = true
	confirm_panel.visible = true


func _confirm_abandon() -> void:
	if pending_abandon_slot < 0:
		return
	var index := pending_abandon_slot
	pending_abandon_slot = -1
	confirm_blocker.visible = false
	confirm_panel.visible = false
	if BountySystem.abandon_slot(index):
		_notice("悬赏已放弃")
		_save_board_state()
	_refresh()


func _cancel_abandon() -> void:
	pending_abandon_slot = -1
	confirm_blocker.visible = false
	confirm_panel.visible = false


func _on_refresh() -> void:
	if BountySystem.refresh_available():
		_notice("空缺栏位已刷新")
		_save_board_state()
	_refresh()


func _save_board_state() -> void:
	if player != null:
		SaveGame.save_game("公会委托板")


func _on_bounty_state_changed() -> void:
	if visible:
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if confirm_panel.visible:
			_cancel_abandon()
		else:
			close()
		get_viewport().set_input_as_handled()


func _notice(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null and hud.has_method("show_notice"):
		hud.call("show_notice", text, 2.2)
