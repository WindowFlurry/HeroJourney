extends Control

const Growth := preload("res://scenes/ui/growth_skin.gd")

signal closed

var player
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
var _was_paused := false
var _player_was_locked := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()


func open(player_node: Node) -> void:
	player = player_node
	_was_paused = get_tree().paused
	_player_was_locked = bool(player.get("input_locked")) if player != null else false
	visible = true
	selected_skill_id = ""
	_refresh()
	if player != null:
		player.call("set_input_locked", true)
	get_tree().paused = true


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = _was_paused
	if player != null:
		player.call("set_input_locked", _player_was_locked)
	closed.emit()


func _input(event: InputEvent) -> void:
	# 顶层页面优先吃掉 ESC：先关闭兑换界面，而不是打开暂停菜单。
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


var _detail_icon: TextureRect


func _build() -> void:
	var frame := Growth.frame(self)
	title_label = Growth.label(frame, "技能兑换", Rect2(16, 6, 160, 19), 11, Growth.TITLE)
	points_label = Growth.label(frame, "", Rect2(186, 7, 160, 17), 7, Growth.DIM)
	points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Growth.close_button(frame, close)
	Growth.line(frame, 172, 43, 1, 162)
	profession_label = Growth.label(frame, "", Rect2(17, 39, 144, 14), 7, Growth.DIM)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(16, 58)
	scroll.size = Vector2(146, 150)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(scroll)
	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 2)
	scroll.add_child(list_box)
	_detail_icon = Growth.icon(frame, null, Rect2(187, 49, 30, 30))
	detail_title = Growth.label(frame, "", Rect2(225, 47, 144, 18), 10, Growth.TITLE)
	detail_type = Growth.label(frame, "", Rect2(225, 66, 144, 14), 6, Growth.MINT)
	detail_body = Growth.label(frame, "", Rect2(189, 92, 182, 80), 7)
	detail_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_body.add_theme_constant_override("line_spacing", 3)
	purchase_button = Growth.button(frame, "兑换", Rect2(285, 182, 86, 21), _purchase_selected)


func _refresh() -> void:
	if player == null:
		return
	var profession_id := str(player.get("profession"))
	profession_label.text = "当前职业：%s" % str(player.call("get_profession_name"))
	title_label.text = "技能兑换"
	points_label.text = "公会贡献点：%d" % Global.guild_contribution_points
	for child in list_box.get_children():
		child.queue_free()
	_buttons.clear()
	for skill_id in SkillCatalog.active_skills(profession_id):
		var data := SkillCatalog.get_skill(skill_id)
		var owned := Global.has_learned_skill(skill_id, profession_id)
		var button := Growth.button(list_box, "", Rect2(0, 0, 144, 28), _select_skill.bind(skill_id))
		button.custom_minimum_size = Vector2(118, 28)
		Growth.icon(button, load("res://graphics/ui/skill_icons/%s.png" % skill_id), Rect2(5, 4, 20, 20))
		Growth.label(button, str(data.get("name", skill_id)), Rect2(30, 4, 65, 20))
		var cost := "已拥有" if owned else "%d 点" % int(data.get("contribution_cost", 0))
		var price := Growth.label(button, cost, Rect2(96, 4, 35, 20), 6, Growth.DIM)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		Growth.row(button, false)
		_buttons[skill_id] = button
	if selected_skill_id.is_empty():
		_clear_detail()
	else:
		_show_skill_detail(selected_skill_id)


func _select_skill(skill_id: String) -> void:
	selected_skill_id = skill_id
	_show_skill_detail(skill_id)


func _show_skill_detail(skill_id: String) -> void:
	for id in _buttons:
		Growth.row(_buttons[id], id == skill_id)
	_detail_icon.texture = load("res://graphics/ui/skill_icons/%s.png" % skill_id)
	detail_title.position.x = 225
	detail_type.position.x = 225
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
	purchase_button.disabled = owned or Global.guild_contribution_points < cost
	purchase_button.text = "已拥有" if owned else "兑换 %d 点" % cost


func _clear_detail() -> void:
	_detail_icon.texture = null
	detail_title.position.x = 189
	detail_type.position.x = 189
	detail_title.text = "选择技能"
	detail_type.text = "公会提供本职业主动技能兑换"
	detail_body.text = "左侧显示本职业可兑换的主动技能。兑换成功后直接学会；有空技能槽时自动装配。"
	purchase_button.disabled = true
	purchase_button.text = "兑换"


func _purchase_selected() -> void:
	if selected_skill_id.is_empty():
		return
	var data := SkillCatalog.get_skill(selected_skill_id)
	var cost := int(data.get("contribution_cost", 0))
	var profession_id := str(data.get("profession_id", ""))
	var slots: Array = Global.skill_slots.get(profession_id, [])
	var slots_full := true
	for i in Global.SKILL_SLOT_COUNT:
		if i >= slots.size() or str(slots[i]).is_empty():
			slots_full = false
			break
	if Global.purchase_skill(selected_skill_id):
		_refresh()
		var hud := get_tree().get_first_node_in_group("HUD")
		if hud != null:
			if slots_full:
				hud.call("show_notice", "已学会该技能；技能槽已满，按 [%s] 打开技能配置" % Settings.binding_text("character_menu"), 2.4)
			else:
				hud.call("show_notice", "已兑换 %s，消耗 %d 贡献点" % [str(data.get("name", selected_skill_id)), cost], 2.2)
	else:
		var hud := get_tree().get_first_node_in_group("HUD")
		if hud != null:
			hud.call("show_notice", "贡献点不足或技能不可兑换", 2.0)
