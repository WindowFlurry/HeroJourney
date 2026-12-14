extends Control

signal closed

var player
var font: SystemFont
var title_label: Label
var contribution_label: Label
var row_panels: Array[Panel] = []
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
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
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
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.009, 0.007, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var frame := Panel.new()
	frame.position = Vector2(14, 12)
	frame.size = Vector2(452, 246)
	frame.add_theme_stylebox_override("panel", _style(Color(0.045, 0.038, 0.028, 0.995), Color(0.78, 0.58, 0.26), 3))
	add_child(frame)
	title_label = _label("冒险者公会 · 三栏委托板", Vector2(12, 7), Vector2(290, 18), 11, Color(1.0, 0.83, 0.46))
	frame.add_child(title_label)
	contribution_label = _label("", Vector2(288, 8), Vector2(150, 14), 7, Color(0.72, 0.9, 0.66))
	contribution_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	frame.add_child(contribution_label)
	var subtitle := _label("三栏独立接取 · 同一遭遇区域最多一张 · 提交后仅刷新本栏", Vector2(13, 25), Vector2(420, 12), 6, Color(0.62, 0.58, 0.5))
	frame.add_child(subtitle)

	for i in 3:
		var row := Panel.new()
		row.position = Vector2(10, 42 + i * 52)
		row.size = Vector2(432, 51)
		row.add_theme_stylebox_override("panel", _style(Color(0.075, 0.06, 0.043, 0.98), Color(0.36, 0.28, 0.17), 2))
		frame.add_child(row)
		var info := _label("", Vector2(9, 3), Vector2(310, 45), 6, Color(0.9, 0.86, 0.76))
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(info)
		var primary := _button("", 7)
		primary.position = Vector2(321, 5)
		primary.size = Vector2(49, 18)
		primary.pressed.connect(_on_row_primary.bind(i))
		row.add_child(primary)
		var secondary := _button("放弃", 6)
		secondary.position = Vector2(374, 5)
		secondary.size = Vector2(48, 18)
		secondary.pressed.connect(_request_abandon.bind(i))
		row.add_child(secondary)
		row_panels.append(row)
		row_info_labels.append(info)
		row_primary_buttons.append(primary)
		row_secondary_buttons.append(secondary)

	refresh_button = _button("刷新空缺", 7)
	refresh_button.position = Vector2(10, 210)
	refresh_button.size = Vector2(76, 22)
	refresh_button.pressed.connect(_on_refresh)
	frame.add_child(refresh_button)
	var hint := _label("刷新免费，仅替换可接取栏位", Vector2(92, 215), Vector2(200, 12), 6, Color(0.58, 0.54, 0.46))
	frame.add_child(hint)
	var close_button := _button("关闭", 8)
	close_button.position = Vector2(374, 209)
	close_button.size = Vector2(68, 24)
	close_button.pressed.connect(close)
	frame.add_child(close_button)

	confirm_blocker = ColorRect.new()
	confirm_blocker.position = Vector2.ZERO
	confirm_blocker.size = frame.size
	confirm_blocker.color = Color(0.01, 0.008, 0.006, 0.52)
	confirm_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	confirm_blocker.z_index = 9
	confirm_blocker.visible = false
	frame.add_child(confirm_blocker)

	confirm_panel = Panel.new()
	confirm_panel.position = Vector2(100, 86)
	confirm_panel.size = Vector2(280, 98)
	confirm_panel.z_index = 10
	confirm_panel.add_theme_stylebox_override("panel", _style(Color(0.06, 0.04, 0.028, 0.998), Color(0.92, 0.58, 0.25), 3))
	frame.add_child(confirm_panel)
	var confirm_title := _label("放弃悬赏", Vector2(12, 9), Vector2(256, 18), 10, Color(1.0, 0.72, 0.38))
	confirm_panel.add_child(confirm_title)
	confirm_label = _label("", Vector2(12, 29), Vector2(256, 36), 7, Color(0.9, 0.86, 0.76))
	confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_panel.add_child(confirm_label)
	var yes := _button("确认放弃", 7)
	yes.position = Vector2(128, 69)
	yes.size = Vector2(68, 20)
	yes.pressed.connect(_confirm_abandon)
	confirm_panel.add_child(yes)
	var no := _button("取消", 7)
	no.position = Vector2(202, 69)
	no.size = Vector2(58, 20)
	no.pressed.connect(_cancel_abandon)
	confirm_panel.add_child(no)
	confirm_panel.visible = false


func _refresh() -> void:
	contribution_label.text = "贡献点：%d" % Global.guild_contribution_points
	var rank_index := BountySystem.player_rank_index()
	for i in 3:
		var slot := BountySystem.get_slot(i)
		if slot.is_empty():
			row_info_labels[i].text = "尚无委托"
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
		row_info_labels[i].text = "%s · %s%s\n%s · %s · %s\n目标：%s  奖励：%d 贡献点" % [
			BountyCatalog.level_name(level),
			BountyCatalog.level_title(level),
			danger,
			str(slot.get("title", "悬赏")),
			BountyCatalog.region_name(str(slot.get("region_id", ""))),
			kind,
			str(slot.get("target_name", slot.get("target_id", ""))),
			int(slot.get("reward", 0)),
		]
		row_info_labels[i].text += "\n" + progress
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


func _label(text: String, position: Vector2, size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = position
	label.size = size
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01, 0.95))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", UISkin.TEXT)
	button.add_theme_color_override("font_hover_color", UISkin.GOLD)
	button.add_theme_stylebox_override("normal", _style(Color(0.09, 0.072, 0.048, 0.98), Color(0.4, 0.31, 0.18), 1))
	button.add_theme_stylebox_override("hover", _style(Color(0.17, 0.12, 0.06, 1.0), Color(0.92, 0.68, 0.3), 1))
	button.add_theme_stylebox_override("pressed", _style(Color(0.24, 0.15, 0.06, 1.0), Color(1.0, 0.78, 0.35), 1))
	return button


func _style(bg: Color, border: Color, radius: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style
