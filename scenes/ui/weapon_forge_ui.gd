extends Control

signal closed

const FRAME_SIZE := Vector2(452, 246)
const SLOT_COUNT := 3

var player
var font: SystemFont
var status_label: Label
var result_label: Label
var detail_title: Label
var detail_type: Label
var detail_body: Label
var action_button: Button
var weapon_buttons: Dictionary = {}
var weapon_button_order: Array[String] = []
var selected_item_id := ""
var _slot_buttons: Array[Button] = []
var _visible_items: Array[String] = []
var _was_paused := false
var _player_was_locked := false
var _result_text := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	_build()
	if not WeaponForge.state_changed.is_connected(_on_forge_state_changed):
		WeaponForge.state_changed.connect(_on_forge_state_changed)
	if not Global.inventory_changed.is_connected(_on_inventory_changed):
		Global.inventory_changed.connect(_on_inventory_changed)


func open(player_node: Node) -> void:
	player = player_node
	_was_paused = get_tree().paused
	_player_was_locked = bool(player.get("input_locked")) if player != null else false
	WeaponForge.sync_rank_from_guardians()
	_result_text = ""
	visible = true
	var current_profession := WeaponForge.current_profession()
	selected_item_id = WeaponForge.profession_item(current_profession)
	if selected_item_id.is_empty():
		selected_item_id = WeaponForge.WEAPON_ORDER[0]
	_refresh()
	if player != null:
		player.call("set_input_locked", true)
	get_tree().paused = true
	if weapon_buttons.has(selected_item_id):
		var button: Button = weapon_buttons[selected_item_id]
		button.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = _was_paused
	if player != null and is_instance_valid(player):
		player.call("set_input_locked", _player_was_locked)
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.01, 0.008, 0.84)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var frame := Panel.new()
	frame.name = "Frame"
	frame.position = Vector2(14, 12)
	frame.size = FRAME_SIZE
	frame.add_theme_stylebox_override("panel", _style(Color(0.045, 0.035, 0.025, 0.995), Color(0.78, 0.58, 0.26), 4))
	add_child(frame)

	var title := _label("白鹿镇铁匠铺 · 誓火锻魂", Vector2(12, 7), Vector2(260, 16), 10, Color(1.0, 0.82, 0.46))
	frame.add_child(title)
	status_label = _label("", Vector2(12, 25), Vector2(428, 11), 6, Color(0.76, 0.83, 0.92))
	frame.add_child(status_label)

	var list_panel := Panel.new()
	list_panel.position = Vector2(10, 42)
	list_panel.size = Vector2(200, 170)
	list_panel.add_theme_stylebox_override("panel", _style(Color(0.025, 0.022, 0.018, 0.98), Color(0.34, 0.27, 0.17), 2))
	frame.add_child(list_panel)

	for i in SLOT_COUNT:
		var button := _button("", 6)
		button.name = "WeaponSlot%d" % i
		button.position = Vector2(6, 6 + i * 55)
		button.size = Vector2(188, 49)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.pressed.connect(_select_slot.bind(i))
		list_panel.add_child(button)
		_slot_buttons.append(button)

	var detail := Panel.new()
	detail.position = Vector2(216, 42)
	detail.size = Vector2(226, 170)
	detail.add_theme_stylebox_override("panel", _style(Color(0.025, 0.022, 0.018, 0.98), Color(0.42, 0.32, 0.18), 2))
	frame.add_child(detail)

	detail_title = _label("", Vector2(10, 8), Vector2(206, 15), 9, Color(1.0, 0.8, 0.43))
	detail_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	detail.add_child(detail_title)
	detail_type = _label("", Vector2(10, 25), Vector2(206, 10), 5, Color(0.68, 0.86, 0.7))
	detail.add_child(detail_type)
	detail_body = _label("", Vector2(10, 39), Vector2(206, 96), 6, Color(0.9, 0.86, 0.78))
	detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detail.add_child(detail_body)
	action_button = _button("", 7)
	action_button.position = Vector2(10, 138)
	action_button.size = Vector2(120, 24)
	action_button.pressed.connect(claim_selected)
	detail.add_child(action_button)

	result_label = _label("", Vector2(12, 219), Vector2(350, 18), 5, Color(1.0, 0.86, 0.5))
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	frame.add_child(result_label)

	var close_button := _button("关闭", 7)
	close_button.position = Vector2(374, 218)
	close_button.size = Vector2(68, 20)
	close_button.pressed.connect(close)
	frame.add_child(close_button)


func _refresh() -> void:
	if player == null:
		return
	var current_profession := WeaponForge.current_profession()
	var current_item := WeaponForge.profession_item(current_profession)
	status_label.text = "誓火锻魂 %s · 当前职业：%s" % [
		WeaponForge.rank_text(),
		WeaponForge.profession_name(current_profession),
	]
	_visible_items.clear()
	weapon_buttons.clear()
	weapon_button_order.clear()
	if not current_item.is_empty():
		_visible_items.append(current_item)
	for item_id in WeaponForge.WEAPON_ORDER:
		if item_id != current_item:
			_visible_items.append(item_id)
	for i in SLOT_COUNT:
		var button := _slot_buttons[i]
		if i >= _visible_items.size():
			button.visible = false
			continue
		var item_id := _visible_items[i]
		var info := WeaponForge.get_weapon_info(item_id)
		var item_profession := str(info.get("profession", ""))
		var marker := "◆ " if item_id == current_item else "　"
		button.visible = true
		button.text = "%s%s · %s · %s" % [
			marker,
			str(info.get("name", item_id)),
			WeaponForge.profession_name(item_profession),
			_row_status(item_id, current_item),
		]
		var selected := item_id == selected_item_id
		var border := Color(0.95, 0.7, 0.3) if selected else (Color(0.58, 0.45, 0.25) if item_id == current_item else Color(0.34, 0.27, 0.17))
		var bg := Color(0.18, 0.12, 0.055, 1.0) if selected else (Color(0.1, 0.075, 0.045, 0.98) if item_id == current_item else Color(0.07, 0.055, 0.04, 0.98))
		button.add_theme_stylebox_override("normal", _style(bg, border, 2))
		weapon_buttons[item_id] = button
		weapon_button_order.append(item_id)
	result_label.text = _result_text
	_show_detail(selected_item_id)


func _row_status(item_id: String, current_item: String) -> String:
	var tier := WeaponForge.get_tier(item_id)
	if item_id == current_item:
		if WeaponForge.can_claim(item_id):
			return ("可领取 %s" if tier <= 0 else "可升级 %s") % WeaponForge.roman_tier(WeaponForge.oath_forge_rank)
		if tier > 0:
			return "已拥有 %s" % WeaponForge.roman_tier(tier)
		return "未解锁"
	if tier > 0:
		return "已拥有 %s" % WeaponForge.roman_tier(tier)
	return "未领取"


func _select_slot(index: int) -> void:
	if index < 0 or index >= _visible_items.size():
		return
	selected_item_id = _visible_items[index]
	_result_text = ""
	_refresh()


func _show_detail(item_id: String) -> void:
	if item_id.is_empty():
		return
	var info := WeaponForge.get_weapon_info(item_id)
	var profession := str(info.get("profession", ""))
	var tier := WeaponForge.get_tier(item_id)
	var rank_value := WeaponForge.oath_forge_rank
	var special := SkillCatalog.weapon_special_hint(SkillCatalog.weapon_skill_for(item_id))
	var stage_text := WeaponForge.roman_tier(tier) if tier > 0 else "初始"
	detail_title.text = "%s · %s" % [str(info.get("name", item_id)), WeaponForge.profession_name(profession)]
	detail_type.text = "阶段 %s / III · 武器特技：%s" % [stage_text, special]
	var lines: Array[String] = []
	if tier > 0:
		lines.append("当前：%s" % WeaponForge.tier_description(item_id, tier))
	else:
		lines.append("尚未领取高阶武器。")
	if rank_value > tier:
		if tier == 0:
			lines.append("可领取阶段 %s：%s" % [WeaponForge.roman_tier(rank_value), WeaponForge.tier_description(item_id, rank_value)])
		else:
			lines.append("可升级至阶段 %s：%s" % [WeaponForge.roman_tier(rank_value), WeaponForge.tier_description(item_id, rank_value)])
		if rank_value > tier + 1:
			lines.append("领取后直接生效至当前锻魂等级。")
	elif tier >= WeaponForge.MAX_TIER:
		lines.append("已达到当前锻魂上限。")
	elif rank_value <= 0:
		lines.append("完成任意守护者并点燃其誓火后解锁。")
	else:
		lines.append("下一阶段：完成更多守护者解锁。")
	detail_body.text = "\n".join(lines)
	_update_action_button(item_id, profession, tier, rank_value)


func _update_action_button(item_id: String, profession: String, tier: int, rank_value: int) -> void:
	var current_profession := WeaponForge.current_profession()
	var is_current := profession == current_profession
	action_button.disabled = true
	if not is_current:
		action_button.text = "转职后领取" if WeaponForge.can_claim(item_id) else ("已拥有" if tier > 0 else "不可领取")
		return
	if WeaponForge.can_claim(item_id):
		action_button.disabled = false
		action_button.text = ("领取 %s" if tier <= 0 else "升级 %s") % WeaponForge.roman_tier(rank_value)
	elif tier >= WeaponForge.MAX_TIER:
		action_button.text = "已达上限"
	elif tier > 0:
		action_button.text = "已拥有"
	else:
		action_button.text = "未解锁"


func claim_selected() -> bool:
	if selected_item_id.is_empty():
		return false
	var info := WeaponForge.get_weapon_info(selected_item_id)
	var current_profession := WeaponForge.current_profession()
	if str(info.get("profession", "")) != current_profession:
		_result_text = "转职为%s后才能领取该武器。" % WeaponForge.profession_name(str(info.get("profession", "")))
		result_label.text = _result_text
		return false
	var result := WeaponForge.claim_weapon(selected_item_id)
	if not bool(result.get("ok", false)):
		_result_text = str(result.get("reason", "无法领取"))
		result_label.text = _result_text
		return false
	var equipped := bool(result.get("equipped", false))
	_result_text = "获得 %s %s · %s · %s" % [
		str(result.get("name", selected_item_id)),
		WeaponForge.roman_tier(int(result.get("tier", 0))),
		str(info.get("skill_name", "")),
		"已自动装备" if equipped else "已存入武器库",
	]
	SaveGame.save_game("白鹿镇铁匠铺")
	Sfx.play("craft", 1.0, 2.0)
	_refresh()
	result_label.text = _result_text
	return true


func _on_forge_state_changed() -> void:
	if visible:
		_refresh()


func _on_inventory_changed() -> void:
	if visible:
		_refresh()


func _label(text_value: String, position_value: Vector2, size_value: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.position = position_value
	label.size = size_value
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01, 0.95))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text_value: String, font_size: int) -> Button:
	var button := Button.new()
	button.text = text_value
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color(0.94, 0.88, 0.75))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.82, 0.42))
	button.add_theme_color_override("font_disabled_color", Color(0.52, 0.48, 0.42))
	button.add_theme_stylebox_override("normal", _style(Color(0.08, 0.06, 0.04, 0.98), Color(0.36, 0.28, 0.17), 2))
	button.add_theme_stylebox_override("hover", _style(Color(0.17, 0.115, 0.055, 1.0), Color(0.9, 0.66, 0.28), 2))
	button.add_theme_stylebox_override("pressed", _style(Color(0.24, 0.15, 0.055, 1.0), Color(1.0, 0.75, 0.32), 2))
	button.add_theme_stylebox_override("disabled", _style(Color(0.055, 0.045, 0.035, 0.9), Color(0.25, 0.21, 0.16), 2))
	return button


func _style(bg: Color, border: Color, radius: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style
