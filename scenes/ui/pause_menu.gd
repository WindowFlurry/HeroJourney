extends CanvasLayer

const SETTINGS_PANEL := preload("res://scenes/ui/settings_panel.tscn")
const CONTROLS_PANEL := preload("res://scenes/ui/controls_panel.tscn")
const SAVE_SLOTS_PANEL := preload("res://scenes/ui/save_slots_panel.tscn")
const NEW_GAME_CONFIRM := preload("res://scenes/ui/new_game_confirm.tscn")

var _root: Control
var _font: SystemFont
var _font_bold: SystemFont
var _buttons: Array[Button] = []
var _info_label: Label
var _settings_panel: Control
var _controls_panel: Control
var _save_slots_panel: Control
var _confirm: Control
var _pending_save_slot := -1


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	_font_bold = UISkin.title_font()
	_build()
	_root.visible = false


func _style(bg: Color, border: Color, radius: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s


func _label(text: String, size: int, color: Color = Color(0.9, 0.86, 0.78)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font_bold if size >= 10 else _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, size: int = 8) -> Button:
	var b := Button.new()
	b.text = text
	UISkin.apply_button(b, size, size >= 10)
	return b


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var panel := Panel.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -100.0
	panel.offset_top = -110.0
	panel.offset_right = 100.0
	panel.offset_bottom = 110.0
	UISkin.apply_panel(panel, "frame")
	_root.add_child(panel)

	var title := _label("游戏暂停", 11, Color(1.0, 0.86, 0.5))
	title.position = Vector2(14, 10)
	panel.add_child(title)

	var divider := ColorRect.new()
	divider.position = Vector2(14, 31)
	divider.size = Vector2(172, 1)
	divider.color = UISkin.GOLD_DIM
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(divider)
	var gem := _label("◆", 5, UISkin.GOLD)
	gem.position = Vector2(98, 27)
	gem.size = Vector2(10, 9)
	gem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(gem)

	var labels := ["继续游戏", "任务日志", "保存并返回主菜单", "操作说明", "设置", "退出游戏"]
	var calls: Array[Callable] = [
		Callable(self, "close"),
		Callable(self, "_open_quests"),
		Callable(self, "_open_save_slots"),
		Callable(self, "_open_controls"),
		Callable(self, "_open_settings"),
		Callable(self, "_on_quit"),
	]
	var y := 36
	for i in labels.size():
		var b := _button(str(labels[i]), 7)
		b.position = Vector2(14, y)
		b.size = Vector2(172, 24)
		b.custom_minimum_size = Vector2(172, 24)
		b.pressed.connect(calls[i])
		panel.add_child(b)
		_buttons.append(b)
		y += 28

	_info_label = _label("当前存档 %d：营地" % SaveGame.active_slot, 5, Color(0.6, 0.56, 0.48))
	_info_label.position = Vector2(14, 206)
	panel.add_child(_info_label)

	_settings_panel = SETTINGS_PANEL.instantiate()
	add_child(_settings_panel)
	_settings_panel.visible = false
	_settings_panel.closed.connect(_restore_focus)

	_controls_panel = CONTROLS_PANEL.instantiate()
	add_child(_controls_panel)
	_controls_panel.visible = false
	_controls_panel.closed.connect(_restore_focus)

	_save_slots_panel = SAVE_SLOTS_PANEL.instantiate()
	add_child(_save_slots_panel)
	_save_slots_panel.visible = false
	_save_slots_panel.connect("slot_selected", _on_save_slot_selected)
	_save_slots_panel.connect("closed", _on_save_overlay_closed)

	_confirm = NEW_GAME_CONFIRM.instantiate()
	add_child(_confirm)
	_confirm.visible = false
	_confirm.connect("confirmed", _on_save_overwrite_confirmed)
	_confirm.connect("closed", _on_save_overlay_closed)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if QuestSystem.log_open:
		return
	if _save_slots_panel != null and _save_slots_panel.visible:
		return
	if _confirm != null and _confirm.visible:
		return
	if _settings_panel != null and _settings_panel.visible:
		return
	if _controls_panel != null and _controls_panel.visible:
		return
	var hud = get_tree().get_first_node_in_group("HUD")
	if hud != null and _hud_blocks_pause(hud):
		return
	get_viewport().set_input_as_handled()
	if _root.visible:
		close()
	else:
		open()


func _hud_blocks_pause(hud: Node) -> bool:
	var exchange := hud.find_child("SkillExchange", true, false) as Control
	if exchange != null and exchange.visible:
		return true
	var bounty_board := hud.find_child("BountyBoard", true, false) as Control
	if bounty_board != null and bounty_board.visible:
		return true
	for property_name in [
		"diary_open",
		"crafting_open",
		"dialog_active",
		"select_active",
		"character_open",
		"death_open",
		"profession_animation_running",
	]:
		if hud.get(property_name) == true:
			return true
	var death_panel := hud.get("death_panel") as Control
	return death_panel != null and death_panel.visible


func open() -> void:
	if _root.visible:
		return
	_root.visible = true
	get_tree().paused = true
	Music.set_ui_paused(true)
	var info := SaveGame.get_save_info()
	if not info.is_empty():
		_info_label.text = "当前存档 %d：%s" % [SaveGame.active_slot, str(info.get("location", "未知"))]
	else:
		_info_label.text = "当前存档 %d：暂无记录" % SaveGame.active_slot
	for b in _buttons:
		b.focus_mode = Control.FOCUS_ALL
	_buttons[0].grab_focus()


func close(resume_music: bool = true) -> void:
	_root.visible = false
	get_tree().paused = false
	if resume_music:
		Music.set_ui_paused(false)


func _exit_tree() -> void:
	if _root != null and _root.visible:
		Music.set_ui_paused(false)


func _open_save_slots() -> void:
	if not _root.visible:
		return
	_root.visible = false
	_pending_save_slot = -1
	_save_slots_panel.call("open", "save")


func _on_save_slot_selected(slot: int) -> void:
	if slot < 1 or slot > SaveGame.SLOT_COUNT:
		_on_save_overlay_closed()
		return
	_pending_save_slot = slot
	if slot != SaveGame.active_slot and SaveGame.has_save(slot):
		var info := SaveGame.get_save_info(slot)
		var summary := _format_save_info(info) if not info.is_empty() else "存档无法读取或版本不兼容"
		_confirm.call(
			"open",
			"存档 %d：%s" % [slot, summary],
			"保存游戏",
			"覆盖已有存档",
			"将当前进度写入该存档，原进度无法恢复。",
			"覆盖保存",
		)
	else:
		_save_to_slot(slot)


func _on_save_overwrite_confirmed() -> void:
	var target_slot := _pending_save_slot if _pending_save_slot > 0 else SaveGame.active_slot
	_save_to_slot(target_slot)


func _on_save_overlay_closed() -> void:
	_pending_save_slot = -1
	if _save_slots_panel != null:
		_save_slots_panel.visible = false
	if _confirm != null:
		_confirm.visible = false
	if _root != null:
		_root.visible = true
		_restore_focus()


func _save_to_slot(slot: int) -> void:
	var target_slot := clampi(slot, 1, SaveGame.SLOT_COUNT)
	if not SaveGame.save_game("手动保存", target_slot):
		_pending_save_slot = -1
		_save_slots_panel.visible = false
		_confirm.visible = false
		_root.visible = true
		_info_label.text = "保存失败"
		_restore_focus()
		return
	SaveGame.set_active_slot(target_slot)
	_pending_save_slot = -1
	# 返回主菜单时音乐由主菜单静音，不在这里恢复播放。
	close(false)
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _format_save_info(info: Dictionary) -> String:
	if info.is_empty():
		return "存档无法读取或版本不兼容"
	var location := str(info.get("location", "未知"))
	var stamp := str(info.get("timestamp", ""))
	var time_text := stamp.substr(5, 11) if stamp.length() >= 16 else stamp
	return "%s  ·  %s" % [location, time_text]


func _restore_focus() -> void:
	for b in _buttons:
		b.focus_mode = Control.FOCUS_ALL
	if _buttons.size() > 0:
		_buttons[0].grab_focus()


func _open_settings() -> void:
	for b in _buttons:
		b.focus_mode = Control.FOCUS_NONE
	_settings_panel.call("open")


func _open_quests() -> void:
	close()
	QuestSystem.open_log()


func _open_controls() -> void:
	for b in _buttons:
		b.focus_mode = Control.FOCUS_NONE
	_controls_panel.call("open")


func _on_quit() -> void:
	Global.quit_game()
