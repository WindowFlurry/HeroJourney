extends Control

signal closed

var player
var font: SystemFont
var points_label: Label
var profession_label: Label
var list_box: VBoxContainer
var detail_title: Label
var detail_type: Label
var detail_body: Label
var purchase_button: Button
var title_label: Label
var selected_skill_id := ""
var _buttons: Dictionary = {}
var library_mode := false
var _was_paused := false
var _player_was_locked := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	_build()


func open(player_node: Node, read_only: bool = false) -> void:
	player = player_node
	library_mode = read_only
	_was_paused = get_tree().paused
	_player_was_locked = bool(player.get("input_locked")) if player != null else false
	visible = true
	selected_skill_id = ""
	_refresh()
	if player != null:
		player.call("set_input_locked", true)
	get_tree().paused = true


func open_library(player_node: Node) -> void:
	open(player_node, true)


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = _was_paused
	if player != null:
		player.call("set_input_locked", _player_was_locked)
	closed.emit()


func _input(event: InputEvent) -> void:
	# 顶层页面优先吃掉 ESC：先关闭技能配置/技能库，而不是打开暂停菜单。
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.01, 0.008, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var frame := Panel.new()
	frame.position = Vector2(24, 18)
	frame.size = Vector2(432, 234)
	frame.add_theme_stylebox_override("panel", _style(Color(0.045, 0.035, 0.025, 0.995), Color(0.72, 0.54, 0.26), 4))
	add_child(frame)
	title_label = _label("冒险者公会 · 技能兑换", Vector2(12, 7), Vector2(300, 18), 10, Color(1.0, 0.82, 0.46))
	frame.add_child(title_label)
	points_label = _label("", Vector2(12, 28), Vector2(200, 12), 7, Color(0.72, 0.9, 0.66))
	frame.add_child(points_label)
	profession_label = _label("", Vector2(210, 28), Vector2(206, 12), 7, Color(0.72, 0.8, 0.92))
	profession_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	frame.add_child(profession_label)

	var list_panel := Panel.new()
	list_panel.position = Vector2(10, 45)
	list_panel.size = Vector2(196, 176)
	list_panel.add_theme_stylebox_override("panel", _style(Color(0.025, 0.022, 0.018, 0.98), Color(0.34, 0.27, 0.17), 2))
	frame.add_child(list_panel)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(5, 5)
	scroll.size = Vector2(186, 166)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(scroll)
	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 3)
	scroll.add_child(list_box)

	var detail := Panel.new()
	detail.position = Vector2(214, 45)
	detail.size = Vector2(208, 176)
	detail.add_theme_stylebox_override("panel", _style(Color(0.025, 0.022, 0.018, 0.98), Color(0.4, 0.31, 0.18), 2))
	frame.add_child(detail)
	detail_title = _label("", Vector2(10, 9), Vector2(188, 20), 11, Color(1.0, 0.8, 0.43))
	detail.add_child(detail_title)
	detail_type = _label("", Vector2(10, 30), Vector2(188, 12), 6, Color(0.68, 0.86, 0.7))
	detail.add_child(detail_type)
	detail_body = _label("", Vector2(10, 47), Vector2(188, 84), 7, Color(0.9, 0.86, 0.78))
	detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(detail_body)
	purchase_button = _button("兑换", 8)
	purchase_button.position = Vector2(10, 142)
	purchase_button.size = Vector2(82, 24)
	purchase_button.pressed.connect(_purchase_selected)
	detail.add_child(purchase_button)

	var close_button := _button("关闭", 8)
	close_button.position = Vector2(346, 207)
	close_button.size = Vector2(76, 20)
	close_button.pressed.connect(close)
	frame.add_child(close_button)


func _refresh() -> void:
	if player == null:
		return
	var profession_id := str(player.get("profession"))
	profession_label.text = "当前职业：%s" % str(player.call("get_profession_name"))
	title_label.text = "职业技能库 · 随时查看" if library_mode else "冒险者公会 · 技能兑换"
	if library_mode:
		points_label.text = "本职业已拥有 %d / %d" % [Global.learned_skills.get(profession_id, []).size(), SkillCatalog.profession_skills(profession_id).size()]
	else:
		points_label.text = "公会贡献点：%d · 兑换价为占位测试值" % Global.guild_contribution_points
	for child in list_box.get_children():
		child.queue_free()
	_buttons.clear()
	for skill_id in SkillCatalog.profession_skills(profession_id):
		var data := SkillCatalog.get_skill(skill_id)
		var owned := Global.has_learned_skill(skill_id, profession_id)
		var button := _button("%s%s" % [str(data.get("name", skill_id)), " · 已拥有" if owned else " · %d 点" % int(data.get("contribution_cost", 0))], 7)
		button.custom_minimum_size = Vector2(178, 23)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = false
		button.pressed.connect(_select_skill.bind(skill_id))
		list_box.add_child(button)
		_buttons[skill_id] = button
	if selected_skill_id.is_empty():
		_clear_detail()
	else:
		_show_skill_detail(selected_skill_id)


func _select_skill(skill_id: String) -> void:
	selected_skill_id = skill_id
	_show_skill_detail(skill_id)


func _show_skill_detail(skill_id: String) -> void:
	var data := SkillCatalog.get_skill(skill_id)
	var type_text := "主动" if str(data.get("type", "")) == "active" else "被动"
	detail_title.text = str(data.get("name", skill_id))
	detail_type.text = "%s · %s" % [type_text, " / ".join(PackedStringArray(data.get("tags", [])))]
	var cost := int(data.get("contribution_cost", 0))
	var extra := ""
	if type_text == "主动":
		extra = "\n法力 %d · 冷却 %.1f 秒" % [int(data.get("mana_cost", 0)), float(data.get("cooldown", 0.0))]
	detail_body.text = str(data.get("description", "")) + extra + "\n资源规则：" + str(data.get("resource_rule", "无"))
	var owned := Global.has_learned_skill(skill_id, str(data.get("profession_id", "")))
	purchase_button.visible = not library_mode
	purchase_button.disabled = owned or Global.guild_contribution_points < cost
	purchase_button.text = "已拥有" if owned else "兑换 %d 点" % cost


func _clear_detail() -> void:
	detail_title.text = "选择技能"
	detail_type.text = "公会提供本职业技能兑换"
	detail_body.text = "左侧显示当前职业的完整技能库。兑换成功后技能进入技能库，并自动放入第一个空槽。"
	purchase_button.disabled = true
	purchase_button.text = "兑换"
	purchase_button.visible = not library_mode


func _purchase_selected() -> void:
	if selected_skill_id.is_empty():
		return
	var data := SkillCatalog.get_skill(selected_skill_id)
	var cost := int(data.get("contribution_cost", 0))
	var profession_id := str(data.get("profession_id", ""))
	var slots: Array = Global.skill_slots.get(profession_id, [])
	var slots_full := slots.size() >= 4 and not slots.has("")
	if Global.purchase_skill(selected_skill_id):
		_refresh()
		var hud := get_tree().get_first_node_in_group("HUD")
		if hud != null:
			if slots_full:
				hud.call("show_notice", "已加入技能库；四槽已满，可按 [E] 打开技能配置", 2.4)
			else:
				hud.call("show_notice", "已兑换 %s，消耗 %d 贡献点" % [str(data.get("name", selected_skill_id)), cost], 2.2)
	else:
		var hud := get_tree().get_first_node_in_group("HUD")
		if hud != null:
			hud.call("show_notice", "贡献点不足或技能不可兑换", 2.0)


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
	button.add_theme_stylebox_override("normal", _style(Color(0.08, 0.06, 0.04, 0.98), Color(0.36, 0.28, 0.17), 2))
	button.add_theme_stylebox_override("hover", _style(Color(0.17, 0.115, 0.055, 1.0), Color(0.9, 0.66, 0.28), 2))
	button.add_theme_stylebox_override("pressed", _style(Color(0.24, 0.15, 0.055, 1.0), Color(1.0, 0.75, 0.32), 2))
	return button


func _style(bg: Color, border: Color, radius: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style
