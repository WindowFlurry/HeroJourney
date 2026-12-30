extends Node

# 创作者模式：编辑器默认启用；导出版按 Tab 输入密码，正确后本次运行解锁。

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const TOWN_SCENE := "res://scenes/maps/white_deer_town_overworld.tscn"
const CREATOR_PASSWORD := "herojourney"
const PROFESSIONS := ["warrior", "ranger", "mage"]
const PROFESSION_NAMES := {"warrior": "战士", "ranger": "游侠", "mage": "法师"}
const PROFESSION_STATS := {
	"warrior": {"hp": 12, "weapon": "warrior_weapon", "current": "sword", "has_axe": false, "has_sword": true},
	"ranger": {"hp": 9, "weapon": "ranger_weapon", "current": "axe", "has_axe": true, "has_sword": false},
	"mage": {"hp": 8, "weapon": "mage_weapon", "current": "axe", "has_axe": true, "has_sword": false},
}
const MAPS := [
	{"id": "town", "label": "白鹿镇 · 公会", "scene": "res://scenes/maps/white_deer_town_overworld.tscn", "pos": Vector2(720, 320)},
	{"id": "birch", "label": "白桦林地", "scene": "res://scenes/maps/birch_woodland_overworld.tscn", "pos": Vector2(88, -80)},
	{"id": "monastery", "label": "失誓修道院", "scene": "res://scenes/maps/oathbreak_abbey_overworld.tscn", "pos": Vector2(888, 1270)},
	{"id": "coast", "label": "赤烬海岸", "scene": "res://scenes/maps/red_ash_coast_overworld.tscn", "pos": Vector2(240, 1500)},
	{"id": "village", "label": "灰杉村", "scene": "res://scenes/level/game.tscn", "pos": Vector2(168, 330)},
	{"id": "ember", "label": "烬冠岛", "scene": "res://scenes/coast/final_island.tscn", "pos": Vector2(520, 1235)},
]
const BOSS_JUMPS := [
	{"id": "boss_birch", "label": "小Boss · 莫尔", "scene": "res://scenes/maps/birch_woodland_overworld.tscn",
		"pos": Vector2(520, 1470), "map_id": "birch"},
	{"id": "boss_roland", "label": "小Boss · 罗兰", "scene": "res://scenes/maps/oathbreak_abbey_overworld.tscn",
		"pos": Vector2(888, 300), "map_id": "monastery"},
	{"id": "boss_ska", "label": "小Boss · 斯卡", "scene": "res://scenes/maps/red_ash_coast_overworld.tscn",
		"pos": Vector2(2000, 720), "map_id": "coast"},
]

var layer: CanvasLayer
var overlay: Control
var panel: Panel
var font: SystemFont
var password_layer: CanvasLayer
var password_overlay: Control
var password_input: LineEdit
var password_error: Label
var profession_buttons := {}
var map_buttons := {}
var selected_profession := "warrior"
var reset_target := false
var is_open := false
var was_paused := false
var player_was_locked := false
var jump_page: Control
var skill_page: Control
var jump_tab: Button
var skill_tab: Button
var skill_context_label: Label
var skill_picker: OptionButton
var skill_description: Label
var skill_status: Label
var _creator_unlocked := false
var _simulate_packaged_build := false
var _password_was_paused := false
var _password_player_was_locked := false


func _creator_tools_enabled() -> bool:
	if _simulate_packaged_build:
		return _creator_unlocked
	return OS.has_feature("editor") or _creator_unlocked


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ensure_ui() -> void:
	if overlay != null:
		return
	_build_ui()
	overlay.visible = false
	Global.skill_state_changed.connect(_refresh_skill_choices)


func _ensure_font() -> void:
	if font != null:
		return
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])


func _ensure_password_ui() -> void:
	if password_overlay != null:
		return
	_ensure_font()
	password_layer = CanvasLayer.new()
	password_layer.layer = 120
	password_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(password_layer)
	password_overlay = Control.new()
	password_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	password_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	password_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	password_layer.add_child(password_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	password_overlay.add_child(dim)
	var box := Panel.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -150
	box.offset_right = 150
	box.offset_top = -70
	box.offset_bottom = 70
	box.add_theme_stylebox_override("panel", _style(Color(0.055, 0.043, 0.032, 0.98), Color(0.72, 0.55, 0.28), 3))
	password_overlay.add_child(box)
	var title := _label("创作者模式", 12, Color(1.0, 0.84, 0.5))
	title.position = Vector2(0, 8)
	title.size = Vector2(300, 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var hint := _label("请输入密码", 6, Color(0.78, 0.72, 0.6))
	hint.position = Vector2(0, 28)
	hint.size = Vector2(300, 12)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	password_input = LineEdit.new()
	password_input.position = Vector2(30, 45)
	password_input.size = Vector2(240, 24)
	password_input.secret = true
	password_input.max_length = 32
	password_input.placeholder_text = "输入密码"
	password_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	password_input.add_theme_font_override("font", font)
	password_input.add_theme_font_size_override("font_size", 8)
	password_input.add_theme_color_override("font_color", Color(0.94, 0.9, 0.8))
	password_input.add_theme_color_override("font_placeholder_color", Color(0.45, 0.42, 0.36))
	password_input.add_theme_stylebox_override("normal", _style(Color(0.09, 0.07, 0.045, 0.98), Color(0.55, 0.42, 0.23), 2))
	password_input.add_theme_stylebox_override("focus", _style(Color(0.12, 0.09, 0.05, 1.0), Color(1.0, 0.8, 0.4), 2))
	password_input.text_submitted.connect(_on_password_submitted)
	box.add_child(password_input)
	password_error = _label("密码错误，请重新输入", 6, Color(0.95, 0.38, 0.32))
	password_error.position = Vector2(30, 72)
	password_error.size = Vector2(240, 12)
	password_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	password_error.visible = false
	box.add_child(password_error)
	var confirm := _button("确认", 7)
	confirm.position = Vector2(30, 92)
	confirm.size = Vector2(112, 22)
	confirm.pressed.connect(_submit_password)
	box.add_child(confirm)
	var cancel := _button("取消", 7)
	cancel.position = Vector2(158, 92)
	cancel.size = Vector2(112, 22)
	cancel.pressed.connect(_close_password_prompt)
	box.add_child(cancel)
	password_overlay.visible = false


func _build_ui() -> void:
	_ensure_font()
	layer = CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)
	panel = Panel.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -180
	panel.offset_right = 180
	panel.offset_top = -135
	panel.offset_bottom = 135
	panel.add_theme_stylebox_override("panel", _style(Color(0.055, 0.043, 0.032, 0.98), Color(0.72, 0.55, 0.28), 3))
	overlay.add_child(panel)

	var title := _label("创作者模式 · 测试跳转", 13, Color(1.0, 0.84, 0.5))
	title.position = Vector2(0, 7)
	title.size = Vector2(360, 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var sub := _label("选择职业身份与目的地，随时跳转", 6, Color(0.78, 0.72, 0.6))
	sub.position = Vector2(0, 25)
	sub.size = Vector2(360, 12)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(sub)
	var note := _label("保留进度；可重置目标关卡；角色测试满配", 5, Color(0.6, 0.56, 0.48))
	note.position = Vector2(0, 37)
	note.size = Vector2(360, 10)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(note)

	var page_tabs := HBoxContainer.new()
	page_tabs.position = Vector2(14, 49)
	page_tabs.size = Vector2(332, 18)
	page_tabs.add_theme_constant_override("separation", 4)
	panel.add_child(page_tabs)
	jump_tab = _button("跳转与职业", 6)
	jump_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jump_tab.custom_minimum_size = Vector2(164, 18)
	jump_tab.pressed.connect(_show_jump_page)
	page_tabs.add_child(jump_tab)
	skill_tab = _button("技能授予", 6)
	skill_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_tab.custom_minimum_size = Vector2(164, 18)
	skill_tab.pressed.connect(_show_skill_page)
	page_tabs.add_child(skill_tab)

	var pages := Control.new()
	pages.position = Vector2(0, 70)
	pages.size = Vector2(360, 200)
	panel.add_child(pages)
	jump_page = Control.new()
	jump_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pages.add_child(jump_page)
	skill_page = Control.new()
	skill_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	skill_page.visible = false
	pages.add_child(skill_page)

	var prof_label := _label("职业身份", 6, Color(0.82, 0.76, 0.64))
	prof_label.position = Vector2(14, 0)
	prof_label.size = Vector2(80, 12)
	jump_page.add_child(prof_label)
	for i in PROFESSIONS.size():
		var id: String = PROFESSIONS[i]
		var button := _button(PROFESSION_NAMES[id], 7)
		button.position = Vector2(14 + i * 112, 12)
		button.size = Vector2(104, 18)
		button.pressed.connect(_select_profession.bind(id))
		jump_page.add_child(button)
		profession_buttons[id] = button

	var map_label := _label("跳转到", 6, Color(0.82, 0.76, 0.64))
	map_label.position = Vector2(14, 34)
	map_label.size = Vector2(80, 12)
	jump_page.add_child(map_label)
	var map_y := 46
	for i in MAPS.size():
		var data: Dictionary = MAPS[i]
		var column := i % 2
		var row := i >> 1
		var button := _button(str(data["label"]), 7)
		button.position = Vector2(14 + column * 172, map_y + row * 22)
		button.size = Vector2(160, 18)
		button.pressed.connect(_jump_to.bind(str(data["id"])))
		jump_page.add_child(button)
		map_buttons[str(data["id"])] = button

	var boss_label := _label("小Boss 直达", 6, Color(0.92, 0.72, 0.46))
	boss_label.position = Vector2(14, 114)
	boss_label.size = Vector2(120, 12)
	jump_page.add_child(boss_label)
	for i in BOSS_JUMPS.size():
		var boss_data: Dictionary = BOSS_JUMPS[i]
		var boss_button := _button(str(boss_data["label"]), 6)
		boss_button.position = Vector2(14 + i * 108, 126)
		boss_button.size = Vector2(104, 18)
		boss_button.pressed.connect(_jump_to_boss.bind(str(boss_data["id"])))
		jump_page.add_child(boss_button)

	var preset := _button("三关通关 · 尚未领取雷达（从主岛开始）", 6)
	preset.position = Vector2(14, 148)
	preset.size = Vector2(332, 18)
	preset.pressed.connect(_jump_three_guardians)
	jump_page.add_child(preset)
	var reset_button := _button("重置目标：关", 7)
	reset_button.position = Vector2(14, 170)
	reset_button.size = Vector2(160, 18)
	reset_button.pressed.connect(_toggle_reset)
	jump_page.add_child(reset_button)
	var close := _button("关闭", 7)
	close.position = Vector2(186, 170)
	close.size = Vector2(160, 18)
	close.pressed.connect(close_menu)
	jump_page.add_child(close)
	var hint := _label("Tab / Esc 关闭", 5, Color(0.6, 0.56, 0.48))
	hint.position = Vector2(0, 190)
	hint.size = Vector2(360, 10)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	jump_page.add_child(hint)

	_build_skill_page()
	_show_jump_page()


func _build_skill_page() -> void:
	skill_context_label = _label("技能授予 · 战士", 7, Color(0.78, 0.88, 1.0))
	skill_context_label.position = Vector2(14, 0)
	skill_context_label.size = Vector2(332, 12)
	skill_page.add_child(skill_context_label)

	skill_picker = OptionButton.new()
	skill_picker.position = Vector2(14, 18)
	skill_picker.size = Vector2(332, 22)
	skill_picker.add_theme_font_override("font", font)
	skill_picker.add_theme_font_size_override("font_size", 7)
	skill_picker.item_selected.connect(_on_skill_selected)
	skill_page.add_child(skill_picker)

	var grant_selected := _button("获得所选技能", 6)
	grant_selected.position = Vector2(14, 46)
	grant_selected.size = Vector2(160, 20)
	grant_selected.pressed.connect(_grant_selected_skill)
	skill_page.add_child(grant_selected)
	var grant_all := _button("获得本职业全部技能", 6)
	grant_all.position = Vector2(186, 46)
	grant_all.size = Vector2(160, 20)
	grant_all.pressed.connect(_grant_all_skills)
	skill_page.add_child(grant_all)

	skill_description = _label("", 6, Color(0.88, 0.82, 0.7))
	skill_description.position = Vector2(14, 74)
	skill_description.size = Vector2(332, 72)
	skill_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skill_page.add_child(skill_description)

	skill_status = _label("", 6, Color(1.0, 0.82, 0.42))
	skill_status.position = Vector2(14, 152)
	skill_status.size = Vector2(332, 34)
	skill_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skill_page.add_child(skill_status)

	var hint := _label("作弊授予不受贡献点限制；被动立即生效，主动自动装入空槽", 5, Color(0.6, 0.56, 0.48))
	hint.position = Vector2(0, 190)
	hint.size = Vector2(360, 10)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skill_page.add_child(hint)


func _show_jump_page() -> void:
	if jump_page == null or skill_page == null:
		return
	jump_page.visible = true
	skill_page.visible = false
	jump_tab.disabled = true
	skill_tab.disabled = false


func _show_skill_page() -> void:
	if jump_page == null or skill_page == null:
		return
	jump_page.visible = false
	skill_page.visible = true
	jump_tab.disabled = false
	skill_tab.disabled = true
	_refresh_skill_choices()


func _style(bg: Color, border: Color, radius: int = 3) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String, size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", Color(0.94, 0.9, 0.8))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.86, 0.5))
	button.add_theme_color_override("font_focus_color", Color(1.0, 0.86, 0.5))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.8, 0.4))
	button.add_theme_stylebox_override("normal", _style(Color(0.09, 0.07, 0.045, 0.98), Color(0.55, 0.42, 0.23)))
	button.add_theme_stylebox_override("hover", _style(Color(0.18, 0.12, 0.055, 1.0), Color(1.0, 0.72, 0.28)))
	button.add_theme_stylebox_override("pressed", _style(Color(0.26, 0.16, 0.06, 1.0), Color(1.0, 0.8, 0.34)))
	var focus_style := _style(Color(0, 0, 0, 0), Color(1.0, 0.8, 0.4), 3)
	focus_style.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus_style)
	return button


func _input(event: InputEvent) -> void:
	if not _creator_tools_enabled():
		if event is InputEventKey and event.pressed and not event.echo:
			var key := event as InputEventKey
			if password_overlay != null and password_overlay.visible:
				if _is_escape_key(key):
					_close_password_prompt()
					get_viewport().set_input_as_handled()
				return
			if (key.physical_keycode == KEY_TAB or key.keycode == KEY_TAB) and _current_scene_allows_menu():
				_open_password_prompt()
				get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.physical_keycode == KEY_TAB or key.keycode == KEY_TAB:
			if is_open:
				close_menu()
				get_viewport().set_input_as_handled()
			elif _can_open():
				open_menu()
				get_viewport().set_input_as_handled()
			return
		if is_open and _is_escape_key(key):
			close_menu()
			get_viewport().set_input_as_handled()


func _is_escape_key(key: InputEventKey) -> bool:
	return key.physical_keycode == KEY_ESCAPE or key.keycode == KEY_ESCAPE


func _current_scene_allows_menu() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	return scene.scene_file_path != MAIN_MENU


func _can_open() -> bool:
	return _creator_tools_enabled() and _current_scene_allows_menu()


func _open_password_prompt() -> void:
	if password_overlay != null and password_overlay.visible:
		return
	_ensure_password_ui()
	_password_was_paused = get_tree().paused
	var player := get_tree().get_first_node_in_group("Player")
	_password_player_was_locked = bool(player.get("input_locked")) if player != null else false
	password_input.text = ""
	password_error.visible = false
	password_overlay.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true
	if player != null and player.has_method("set_input_locked"):
		player.call("set_input_locked", true)
	_set_hud_modal(true)
	password_input.grab_focus()


func _close_password_prompt() -> void:
	if password_overlay == null or not password_overlay.visible:
		return
	password_overlay.visible = false
	password_input.text = ""
	password_error.visible = false
	get_tree().paused = _password_was_paused
	var player := get_tree().get_first_node_in_group("Player")
	if player != null and player.has_method("set_input_locked"):
		player.call("set_input_locked", _password_player_was_locked)
	_set_hud_modal(false)


func _on_password_submitted(_text: String) -> void:
	_submit_password()


func _submit_password() -> void:
	if password_overlay == null or not password_overlay.visible:
		return
	if password_input.text != CREATOR_PASSWORD:
		password_error.visible = true
		password_input.select_all()
		password_input.grab_focus()
		return
	_close_password_prompt()
	_creator_unlocked = true
	if _current_scene_allows_menu():
		open_menu()


func _current_profession() -> String:
	var value := str(Global.profession)
	if value.is_empty():
		var player := get_tree().get_first_node_in_group("Player")
		if player != null:
			value = str(player.get("profession"))
	if value in PROFESSIONS:
		return value
	return "warrior"


func open_menu() -> void:
	if not _creator_tools_enabled() or is_open:
		return
	_ensure_ui()
	is_open = true
	was_paused = get_tree().paused
	selected_profession = _current_profession()
	_refresh_profession_buttons()
	_refresh_skill_choices()
	overlay.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true
	var player := get_tree().get_first_node_in_group("Player")
	player_was_locked = bool(player.get("input_locked")) if player != null else false
	if player != null and player.has_method("set_input_locked"):
		player.call("set_input_locked", true)
	_set_hud_modal(true)
	if map_buttons.has("town"):
		map_buttons["town"].grab_focus()


func close_menu() -> void:
	if not is_open:
		return
	is_open = false
	overlay.visible = false
	get_tree().paused = was_paused
	var player := get_tree().get_first_node_in_group("Player")
	if player != null and player.has_method("set_input_locked"):
		player.call("set_input_locked", player_was_locked)
	_set_hud_modal(false)


func _set_hud_modal(modal: bool) -> void:
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud == null:
		return
	if hud.get("test_menu_open") != null:
		hud.set("test_menu_open", modal)


func _select_profession(id: String) -> void:
	if not id in PROFESSIONS:
		return
	selected_profession = id
	_refresh_profession_buttons()
	_refresh_skill_choices()


func _refresh_skill_choices() -> void:
	if skill_picker == null:
		return
	var previous_id := _selected_skill_id()
	skill_picker.clear()
	var profession_id := selected_profession if selected_profession in PROFESSIONS else "warrior"
	if skill_context_label != null:
		skill_context_label.text = "技能授予 · %s" % str(PROFESSION_NAMES.get(profession_id, profession_id))
	var selected_index := 0
	var first_unlearned := -1
	for skill_id in SkillCatalog.profession_skills(profession_id):
		var data := SkillCatalog.get_skill(skill_id)
		var kind := "被动" if str(data.get("type", "")) == "passive" else "主动"
		var learned := Global.has_learned_skill(skill_id, profession_id)
		var suffix := " · 已获得" if learned else ""
		skill_picker.add_item("%s · %s%s" % [str(data.get("name", skill_id)), kind, suffix])
		var index := skill_picker.get_item_count() - 1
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
	if skill_picker == null or index < 0 or index >= skill_picker.get_item_count():
		return
	var skill_id := _skill_id_at(index)
	var data := SkillCatalog.get_skill(skill_id)
	if data.is_empty():
		return
	skill_description.text = str(data.get("description", ""))
	var learned := Global.has_learned_skill(skill_id, selected_profession)
	skill_status.text = "已获得，可继续选择其他技能。" if learned else "点击“获得所选技能”直接学会。"


func _selected_skill_id() -> String:
	if skill_picker == null or skill_picker.get_item_count() <= 0 or skill_picker.selected < 0:
		return ""
	return _skill_id_at(skill_picker.selected)


func _skill_id_at(index: int) -> String:
	if skill_picker == null or index < 0 or index >= skill_picker.get_item_count():
		return ""
	return str(skill_picker.get_item_metadata(index))


func _grant_selected_skill() -> void:
	var skill_id := _selected_skill_id()
	if skill_id.is_empty():
		skill_status.text = "没有可授予的技能。"
		return
	var data := SkillCatalog.get_skill(skill_id)
	if Global.has_learned_skill(skill_id, selected_profession):
		skill_status.text = "%s 已获得。" % str(data.get("name", skill_id))
		return
	if Global.learn_skill(skill_id, true):
		skill_status.text = "已获得 %s。" % str(data.get("name", skill_id))
	else:
		skill_status.text = "授予失败：%s。" % str(data.get("name", skill_id))
	_refresh_skill_choices()


func _grant_all_skills() -> void:
	var count := 0
	for skill_id in SkillCatalog.profession_skills(selected_profession):
		if not Global.has_learned_skill(skill_id, selected_profession) and Global.learn_skill(skill_id, true):
			count += 1
	_refresh_skill_choices()
	skill_status.text = "已为%s获得 %d 个技能。" % [str(PROFESSION_NAMES.get(selected_profession, selected_profession)), count]


func _toggle_reset() -> void:
	reset_target = not reset_target
	for child in jump_page.get_children():
		if child is Button and str(child.text).begins_with("重置目标"):
			child.text = "重置目标：%s" % ("开" if reset_target else "关")
			break


func _refresh_profession_buttons() -> void:
	for id in profession_buttons:
		var button: Button = profession_buttons[id]
		button.text = ("● " if id == selected_profession else "") + str(PROFESSION_NAMES[id])


func _jump_to(map_id: String) -> void:
	var entry: Dictionary = {}
	for data in MAPS:
		if str(data["id"]) == map_id:
			entry = data
			break
	if entry.is_empty():
		return
	close_menu()
	get_tree().paused = false
	_prepare_state(selected_profession, Vector2(entry["pos"]), map_id)
	get_tree().change_scene_to_file(str(entry["scene"]))


func _jump_to_boss(boss_id: String) -> void:
	var entry: Dictionary = {}
	for data in BOSS_JUMPS:
		if str(data["id"]) == boss_id:
			entry = data
			break
	if entry.is_empty():
		return
	close_menu()
	get_tree().paused = false
	_prepare_state(selected_profession, Vector2(entry["pos"]), str(entry["map_id"]))
	_apply_boss_state(boss_id)
	get_tree().change_scene_to_file(str(entry["scene"]))


func _apply_boss_state(boss_id: String) -> void:
	match boss_id:
		"boss_birch":
			Global.boss_defeated = false
			Global.first_stele_lit = false
			Global.bridge_repaired = true
			Global.bridge_repair_stage = 3
			Global.bridge_tracking_done = true
		"boss_roland":
			Global.roland_defeated = false
			Global.second_stele_lit = false
			Global.monastery_chest_opened = true
			Global.monastery_chapel_open = true
			Global.monastery_right_seal = true
			Global.monastery_escort_complete = true
		"boss_ska":
			Global.ska_defeated = false
			Global.third_stele_lit = false
			Global.coast_lens_found = true
			Global.coast_lighthouse_lit = true
			Global.coast_beam_aligned = true
			Global.coast_tide_key = true
	Global.final_route_unlocked = false
	Global.all_main_completed = false
	QuestSystem.sync_from_flags()


func _reset_level(map_id: String) -> void:
	match map_id:
		"village":
			Global.village_attack_started = false
			Global.wave1_cleared = false
			Global.wave2_cleared = false
			Global.east_gate_cleared = false
		"birch":
			Global.bridge_repaired = false
			Global.bridge_repair_stage = 0
			Global.bridge_tracking_done = false
			Global.bridge_crate_west = false
			Global.bridge_crate_east = false
			Global.boss_defeated = false
			Global.first_stele_lit = false
		"monastery":
			Global.roland_defeated = false
			Global.second_stele_lit = false
			Global.monastery_chest_opened = false
			Global.monastery_chapel_open = false
			Global.monastery_right_seal = false
			Global.monastery_bell_solved = false
			Global.monastery_candles_lit = 0
		"coast":
			Global.ska_defeated = false
			Global.third_stele_lit = false
			Global.coast_lens_found = false
			Global.coast_falcon_defeated = false
			Global.coast_tide_guardian_defeated = false
			Global.coast_tide_key = false
			Global.coast_tide_fence_hint_seen = false
			Global.coast_lighthouse_guards_defeated = false
			Global.coast_lighthouse_lit = false
			Global.coast_mirror_cliff_guard = false
			Global.coast_mirror_cave_guard = false
			Global.coast_mirror_wreck_guard = false
			Global.coast_mirror_cliff = false
			Global.coast_mirror_cave = false
			Global.coast_mirror_wreck = false
			Global.coast_beam_aligned = false
			Global.coast_chest_opened = false
			Global.coast_vault_opened = false
		"ember":
			Global.valos_defeated = false
			Global.valos_phase = 0
			Global.all_main_completed = false


func _jump_three_guardians() -> void:
	close_menu()
	get_tree().paused = false
	_prepare_state(selected_profession, Vector2(720, 320), "town")
	Global.boss_defeated = true
	Global.first_stele_lit = true
	Global.roland_defeated = true
	Global.second_stele_lit = true
	Global.ska_defeated = true
	Global.third_stele_lit = true
	Global.final_route_unlocked = false
	Global.valos_defeated = false
	Global.all_main_completed = false
	QuestSystem.chapter_states["chapter_1"] = "completed"
	QuestSystem.chapter_states["chapter_2"] = "active"
	QuestSystem.chapter_states["chapter_3"] = "locked"
	QuestSystem.quest_states["C2-MQ01"] = "completed"
	QuestSystem.quest_states["C2-B01"] = "completed"
	QuestSystem.quest_states["C2-B02"] = "completed"
	QuestSystem.quest_states["C2-B03"] = "completed"
	QuestSystem.chapter2_reported = false
	QuestSystem.visited_areas["red_ash_dock"] = false
	QuestSystem.visited_areas["white_deer_dock"] = false
	QuestSystem.sync_from_flags()
	SaveGame.pending_player_data["position"] = [720.0, 320.0]
	Global.prologue_scene_spawn = ""
	Global.prologue_travel = false
	get_tree().change_scene_to_file(TOWN_SCENE)


func _prepare_state(profession: String, spawn: Vector2, map_id: String) -> void:
	if not profession in PROFESSIONS:
		profession = "warrior"
	if reset_target:
		_reset_level(map_id)
	Global.prologue_started = true
	Global.prologue_completed = true
	Global.prologue_intro_seen = true
	Global.white_deer_intro_seen = true
	Global.birch_intro_seen = true
	Global.sea_route_intro_seen = true
	Global.coast_intro_seen = true
	Global.sacred_valley_intro_seen = true
	Global.gareth_talked = true
	Global.tutorial_attack_done = true
	Global.tutorial_skill_done = true
	Global.tutorial_weapon_skill_done = true
	Global.profession_skill_unlocked = true
	Global.prologue_chest_opened = true
	Global.guild_registered = true
	Global.village_attack_started = true
	Global.wave1_cleared = true
	Global.wave2_cleared = true
	Global.east_gate_cleared = true
	Global.profession = profession
	Global.profession_reselects = 0
	QuestSystem.sync_from_flags()

	var stats: Dictionary = PROFESSION_STATS[profession]
	var weapon := str(stats["weapon"])
	Global.add_item(weapon, 1)
	Global.move_item_to_hotbar(0, {"kind": "inventory_item", "item_id": weapon})
	Global.add_item("recruit_armor", 1)
	Global.move_item_to_equipment("chest", {"kind": "inventory_item", "item_id": "recruit_armor"})
	Global.add_item("potion", 5)
	Global.add_item("mana_potion", 3)
	Global.add_item("silver_oath_sigil", 1)
	Global.ensure_hotbar_defaults()

	SaveGame.pending_player_data = {
		"position": [spawn.x, spawn.y],
		"health": int(stats["hp"]),
		"max_health": int(stats["hp"]),
		"has_axe": bool(stats["has_axe"]),
		"has_sword": bool(stats["has_sword"]),
		"current_weapon": str(stats["current"]),
		"attack_upgrades": 8,
		"defense": 9,
		"defense_upgrades": 0,
		"armor_tier": 2,
		"has_camp_key": true,
		"camp_key_granted": true,
		"profession": profession,
		"base_armor_equipped": true,
		"selected_quick_slot": 0,
	}
	Global.prologue_scene_spawn = ""
	Global.prologue_travel = false
	Global.town_return_pending = false
