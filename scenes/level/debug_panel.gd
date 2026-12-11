extends Control

# 临时测试面板：Tab 打开，可增减道具、调整血量、直接获得技能。后续删除。

const ITEM_ORDER := ["gland", "shell", "slime", "herb", "vine", "material", "mask"]

var player
var hud
var ui_font: SystemFont
var count_labels := {}
var hp_label: Label
var skill_picker: OptionButton
var skill_description: Label
var skill_status: Label
var panel_open := false


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player = get_tree().get_first_node_in_group("Player")
	hud = get_tree().get_first_node_in_group("HUD")
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	_build_ui()
	if player:
		player.health_changed.connect(_on_health_changed)
		_on_health_changed(player.health, player.max_health)
	Global.inventory_changed.connect(_refresh_items)
	Global.skill_state_changed.connect(_refresh_skill_choices)
	_refresh_items()
	_refresh_skill_choices()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := Panel.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -230.0
	panel.offset_top = -104.0
	panel.offset_right = 230.0
	panel.offset_bottom = 104.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.06, 0.96)
	style.border_color = Color(0.72, 0.58, 0.32)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 6
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	panel.add_child(margin)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 8)
	margin.add_child(columns)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(box)
	columns.add_child(VSeparator.new())

	var skill_box := VBoxContainer.new()
	skill_box.custom_minimum_size = Vector2(196, 0)
	skill_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_box.add_theme_constant_override("separation", 3)
	columns.add_child(skill_box)

	var title := _make_label("测试模式    Tab / Esc 关闭", 9, Color(1, 0.85, 0.45))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(HSeparator.new())

	for id in ITEM_ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		var name_label := _make_label(Global.ITEM_NAMES[id], 8)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var count_label := _make_label("0", 8, Color(1, 0.9, 0.6))
		count_label.custom_minimum_size = Vector2(20, 0)
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(count_label)
		count_labels[id] = count_label
		var minus := _make_button("-1", 18)
		minus.pressed.connect(_change_item.bind(id, -1))
		row.add_child(minus)
		var plus := _make_button("+1", 18)
		plus.pressed.connect(_change_item.bind(id, 1))
		row.add_child(plus)
		var plus_ten := _make_button("+10", 22)
		plus_ten.pressed.connect(_change_item.bind(id, 10))
		row.add_child(plus_ten)
		box.add_child(row)

	box.add_child(HSeparator.new())
	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 3)
	hp_label = _make_label("生命 0 / 0", 8)
	hp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row.add_child(hp_label)
	var full_button := _make_button("满血", 24)
	full_button.pressed.connect(_full_heal)
	hp_row.add_child(full_button)
	var hp_minus := _make_button("-10", 20)
	hp_minus.pressed.connect(_change_hp.bind(-10))
	hp_row.add_child(hp_minus)
	var hp_plus := _make_button("+10", 20)
	hp_plus.pressed.connect(_change_hp.bind(10))
	hp_row.add_child(hp_plus)
	box.add_child(hp_row)
	_build_skill_cheat(skill_box)


func _build_skill_cheat(parent: VBoxContainer) -> void:
	var title := _make_label("技能作弊", 9, Color(0.72, 0.88, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(title)
	parent.add_child(HSeparator.new())

	var hint := _make_label("直接加入本职业已获得技能库", 7, Color(0.75, 0.72, 0.65))
	parent.add_child(hint)

	skill_picker = OptionButton.new()
	skill_picker.custom_minimum_size = Vector2(0, 20)
	skill_picker.add_theme_font_override("font", ui_font)
	skill_picker.add_theme_font_size_override("font_size", 8)
	skill_picker.item_selected.connect(_on_skill_selected)
	parent.add_child(skill_picker)

	var button_row := HBoxContainer.new()
	button_row.add_theme_constant_override("separation", 4)
	parent.add_child(button_row)
	var grant := _make_button("获得所选", 72)
	grant.pressed.connect(_grant_selected_skill)
	button_row.add_child(grant)
	var grant_all := _make_button("全部获得", 72)
	grant_all.pressed.connect(_grant_all_current_skills)
	button_row.add_child(grant_all)

	skill_description = _make_label("", 7, Color(0.9, 0.84, 0.72))
	skill_description.custom_minimum_size = Vector2(0, 58)
	skill_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(skill_description)

	skill_status = _make_label("", 7, Color(1.0, 0.82, 0.42))
	skill_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(skill_status)


func _refresh_skill_choices() -> void:
	if skill_picker == null:
		return
	var previous_id := _selected_skill_id()
	skill_picker.clear()
	var profession_id := str(Global.profession)
	if profession_id.is_empty():
		skill_picker.add_item("请先选择职业")
		skill_picker.set_item_disabled(0, true)
		skill_picker.select(0)
		skill_description.text = "选定职业后才能授予对应职业技能。"
		skill_status.text = ""
		return

	var selected_index := 0
	var first_unlearned := -1
	for skill_id in SkillCatalog.profession_skills(profession_id):
		var data := SkillCatalog.get_skill(skill_id)
		var kind := "被动" if str(data.get("type", "")) == "passive" else "主动"
		var learned := Global.has_learned_skill(skill_id, profession_id)
		var suffix := " · 已获得" if learned else ""
		skill_picker.add_item("%s · %s [%s]%s" % [str(data.get("name", skill_id)), kind, str(data.get("contribution_cost", 0)), suffix])
		var index := skill_picker.item_count - 1
		skill_picker.set_item_metadata(index, skill_id)
		if skill_id == previous_id:
			selected_index = index
		if not learned and first_unlearned < 0:
			first_unlearned = index
	if previous_id.is_empty() and first_unlearned >= 0:
		selected_index = first_unlearned
	skill_picker.select(selected_index)
	_on_skill_selected(selected_index)


func _on_skill_selected(index: int) -> void:
	if skill_picker == null or index < 0 or index >= skill_picker.item_count:
		return
	var skill_id := str(skill_picker.get_item_metadata(index))
	var data := SkillCatalog.get_skill(skill_id)
	if data.is_empty():
		skill_description.text = ""
		return
	var learned := Global.has_learned_skill(skill_id, str(Global.profession))
	skill_description.text = str(data.get("description", ""))
	skill_status.text = "已获得，可重复点击检查状态。" if learned else "点击“获得所选”直接加入技能库。"


func _selected_skill_id() -> String:
	if skill_picker == null or skill_picker.item_count <= 0 or skill_picker.selected < 0:
		return ""
	return str(skill_picker.get_item_metadata(skill_picker.selected))


func _grant_selected_skill() -> void:
	_grant_skill_by_id(_selected_skill_id())


func _grant_skill_by_id(skill_id: String) -> bool:
	if skill_id.is_empty():
		skill_status.text = "请先选择职业和技能。"
		return false
	var data := SkillCatalog.get_skill(skill_id)
	if data.is_empty() or str(data.get("profession_id", "")) != str(Global.profession):
		skill_status.text = "该技能不属于当前职业。"
		return false
	if Global.has_learned_skill(skill_id, str(Global.profession)):
		skill_status.text = "%s 已获得。" % str(data.get("name", skill_id))
		return false
	var granted := Global.learn_skill(skill_id, true)
	skill_status.text = "%s %s。" % [str(data.get("name", skill_id)), "已获得" if granted else "获得失败"]
	_refresh_skill_choices()
	return granted


func _grant_all_current_skills() -> void:
	var profession_id := str(Global.profession)
	if profession_id.is_empty():
		skill_status.text = "请先选择职业。"
		return
	var count := 0
	for skill_id in SkillCatalog.profession_skills(profession_id):
		if not Global.has_learned_skill(skill_id, profession_id) and Global.learn_skill(skill_id, true):
			count += 1
	_refresh_skill_choices()
	skill_status.text = "已获得 %d 个技能。" % count


func _make_label(text: String, size: int, color: Color = Color(0.9, 0.86, 0.78)) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", ui_font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _make_button(text: String, min_width: float) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(min_width, 14)
	button.add_theme_font_override("font", ui_font)
	button.add_theme_font_size_override("font_size", 8)
	return button


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("heal"):
		get_viewport().set_input_as_handled()
		if panel_open:
			close()
		else:
			try_open()
		return
	if panel_open and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func try_open() -> void:
	if hud != null:
		if bool(hud.get("crafting_open")):
			return
		var death_panel: Control = hud.get("death_panel")
		if death_panel != null and death_panel.visible:
			return
	panel_open = true
	visible = true
	get_tree().paused = true
	_refresh_items()
	_refresh_hp()


func close() -> void:
	if not panel_open:
		return
	panel_open = false
	visible = false
	get_tree().paused = false


func _change_item(id: String, delta: int) -> void:
	var current := int(Global.inventory.get(id, 0))
	var target := current + delta
	if target < 0:
		return
	if id == "mask" or id == "material":
		target = mini(target, 1)
	target = mini(target, Global.item_cap(id))
	if target == current:
		return
	Global.add_item(id, target - current)


func _change_hp(delta: int) -> void:
	if player == null or player.dead:
		return
	player.call("debug_set_health", player.health + delta)


func _full_heal() -> void:
	if player == null or player.dead:
		return
	player.call("debug_set_health", player.max_health)


func _refresh_items() -> void:
	for id in count_labels:
		var label: Label = count_labels[id]
		var count := int(Global.inventory.get(id, 0))
		if Global.ITEM_CAPS.has(id):
			label.text = "%d/%d" % [count, Global.item_cap(id)]
		else:
			label.text = str(count)


func _on_health_changed(_current: int, _maximum: int) -> void:
	_refresh_hp()


func _refresh_hp() -> void:
	if player == null or hp_label == null:
		return
	hp_label.text = "生命 %d / %d" % [player.health, player.max_health]
