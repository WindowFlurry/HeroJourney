extends Control

const SETTINGS_PANEL := preload("res://scenes/ui/settings_panel.tscn")
const CONTROLS_PANEL := preload("res://scenes/ui/controls_panel.tscn")
const TITLE := preload("res://scenes/visual/assets/menu/title.png")
const CREST := preload("res://scenes/visual/assets/menu/crest.png")
const FOOTER := preload("res://scenes/visual/assets/menu/footer.png")
const HIGHLIGHT := preload("res://scenes/visual/assets/menu/highlight.png")
const SWORD := preload("res://scenes/visual/assets/menu/sword.png")
const MENU_X := 417.0

@onready var _stage: Control = $Stage
@onready var _navigation: Control = $Stage/Navigation

var _font: SystemFont
var _font_bold: SystemFont
var _menu_font := SystemFont.new()
var _highlight: TextureRect
var _selection := -1
var _cancel: Button
var _menu_buttons: Array[Button] = []
var _continue_button: Button
var _save_info: Label
var _settings_panel: Control
var _controls_panel: Control
var _confirm: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	_font_bold = UISkin.title_font()
	_menu_font.font_names = PackedStringArray(["Noto Serif SC", "STZhongsong", "SimSun", "Microsoft YaHei"])
	_menu_font.font_weight = 700
	resized.connect(_fit_stage)
	_fit_stage()
	_build()
	_refresh()


func _fit_stage() -> void:
	# Keep the art and the popup hit targets in the same coordinate system.
	var ratio := size / _stage.size
	_stage.scale = Vector2.ONE * minf(ratio.x, ratio.y)
	_stage.position = (size - _stage.size * _stage.scale) * 0.5


func _style(bg: Color, border: Color, radius: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s


func _label(text: String, font_size: int, color: Color = Color(0.9, 0.86, 0.78)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font_bold if font_size >= 10 else _font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, font_size: int = 8) -> Button:
	var b := Button.new()
	b.text = text
	UISkin.apply_button(b, font_size, font_size >= 10)
	b.custom_minimum_size = Vector2(0, 26)
	return b


func _ornament(parent: Control, texture: Texture2D, center: Vector2) -> TextureRect:
	var art := TextureRect.new()
	art.texture = texture
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.size = texture.get_size()
	art.position = center - art.size * 0.5
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	return art


func _menu_item(text: String, y: float, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.size = HIGHLIGHT.get_size()
	b.position = Vector2(MENU_X, y) - b.size * 0.5
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(state, empty)
	b.add_theme_font_override("font", _menu_font)
	b.add_theme_font_size_override("font_size", 44)
	b.add_theme_color_override("font_color", Color("fff3d6"))
	b.add_theme_color_override("font_focus_color", Color("ffdf87"))
	b.add_theme_color_override("font_hover_color", Color("fff3d6"))
	b.add_theme_color_override("font_pressed_color", Color("efab50"))
	b.add_theme_color_override("font_disabled_color", Color("8c928e"))
	b.add_theme_color_override("font_outline_color", Color("09121bcc"))
	b.add_theme_constant_override("outline_size", 5)
	b.pressed.connect(action)
	b.focus_entered.connect(_select.bind(_menu_buttons.size()))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.grab_focus())
	_menu_buttons.append(b)
	_navigation.add_child(b)
	return b


func _select(index: int) -> void:
	if _selection >= 0:
		var previous := _menu_buttons[_selection]
		previous.add_theme_font_size_override("font_size", 44)
		previous.add_theme_color_override("font_hover_color", Color("fff3d6"))
	_selection = index
	var selected := _menu_buttons[index]
	_highlight.position = selected.position
	selected.add_theme_font_size_override("font_size", 49)
	selected.add_theme_color_override("font_hover_color", Color("ffdf87"))


func _build() -> void:
	_ornament(_navigation, TITLE, Vector2(MENU_X, 198))
	_ornament(_navigation, CREST, Vector2(MENU_X, 319))
	_ornament(_navigation, FOOTER, Vector2(MENU_X, 936))
	_highlight = _ornament(_navigation, HIGHLIGHT, Vector2(MENU_X, 434))
	var sword := _ornament(_highlight, SWORD, Vector2(97, 42))
	var sway := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sway.tween_property(sword, "position:x", 63.0, 0.75)
	sway.tween_property(sword, "position:x", 57.0, 0.75)
	_continue_button = _menu_item("继续游戏", 434, _on_continue)
	_menu_item("新的旅程", 589, _on_new_game)
	_menu_item("操作说明", 680, _open_controls)
	_menu_item("游戏设置", 771, _open_settings)
	_menu_item("退出游戏", 862, _on_quit)
	_save_info = _label("暂无存档", 25, Color("ded0a9"))
	_save_info.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_save_info.add_theme_font_override("font", _menu_font)
	_save_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_save_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_save_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_save_info.position = Vector2(MENU_X - 330, 482)
	_save_info.size = Vector2(660, 56)
	_navigation.add_child(_save_info)

	# 新游戏确认
	_confirm = Control.new()
	_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm.visible = false
	_stage.add_child(_confirm)

	var cdim := ColorRect.new()
	cdim.color = Color(0, 0, 0, 0.66)
	cdim.mouse_filter = Control.MOUSE_FILTER_STOP
	cdim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm.add_child(cdim)

	var cpanel := Panel.new()
	cpanel.anchor_left = 0.5
	cpanel.anchor_right = 0.5
	cpanel.anchor_top = 0.5
	cpanel.anchor_bottom = 0.5
	cpanel.offset_left = -130.0
	cpanel.offset_top = -58.0
	cpanel.offset_right = 130.0
	cpanel.offset_bottom = 58.0
	cpanel.add_theme_stylebox_override("panel", _style(Color(0.07, 0.06, 0.05, 1.0), Color(0.72, 0.58, 0.32)))
	_confirm.add_child(cpanel)

	var ctitle := _label("开始新游戏？", 10, Color(1.0, 0.86, 0.5))
	ctitle.position = Vector2(14, 10)
	cpanel.add_child(ctitle)

	var cbody := _label("这会覆盖上一次的存档进度，无法恢复。", 6, Color(0.85, 0.8, 0.72))
	cbody.position = Vector2(14, 34)
	cpanel.add_child(cbody)

	var cyes := _button("确定", 7)
	cyes.position = Vector2(30, 78)
	cyes.size = Vector2(80, 24)
	cyes.custom_minimum_size = Vector2(80, 24)
	cyes.pressed.connect(_start_new_game)
	cpanel.add_child(cyes)

	var cno := _button("取消", 7)
	cno.position = Vector2(140, 78)
	cno.size = Vector2(80, 24)
	cno.custom_minimum_size = Vector2(80, 24)
	cno.pressed.connect(_cancel_new_game)
	cpanel.add_child(cno)
	_cancel = cno

	# 子面板
	_settings_panel = SETTINGS_PANEL.instantiate()
	_stage.add_child(_settings_panel)
	_settings_panel.visible = false
	_settings_panel.closed.connect(_on_overlay_closed)

	_controls_panel = CONTROLS_PANEL.instantiate()
	_stage.add_child(_controls_panel)
	_controls_panel.visible = false
	_controls_panel.closed.connect(_on_overlay_closed)


func _refresh() -> void:
	var has_save := SaveGame.has_save()
	var outdated := has_save and SaveGame.is_outdated()
	_continue_button.disabled = not has_save or outdated
	_continue_button.focus_mode = Control.FOCUS_NONE if _continue_button.disabled else Control.FOCUS_ALL
	_continue_button.mouse_default_cursor_shape = Control.CURSOR_ARROW if _continue_button.disabled else Control.CURSOR_POINTING_HAND
	if has_save:
		var info := SaveGame.get_save_info()
		var location := str(info.get("location", "未知"))
		var rank := str(info.get("adventure_rank", ""))
		var stamp := str(info.get("timestamp", ""))
		var time_text := stamp.substr(11, 5) if stamp.length() >= 16 else stamp
		if outdated:
			_save_info.text = "存档无法读取或版本不兼容"
			_save_info.add_theme_color_override("font_color", Color(0.88, 0.48, 0.34))
		else:
			_save_info.text = "%s  ·  %s  ·  %s" % [location, rank, time_text]
			_save_info.add_theme_color_override("font_color", Color("ded0a9"))
	else:
		_save_info.text = "暂无存档"
		_save_info.add_theme_color_override("font_color", Color("adb2ac"))
	var first := 1 if _continue_button.disabled else 0
	for i in range(first, _menu_buttons.size()):
		var above := i - 1 if i > first else _menu_buttons.size() - 1
		var below := i + 1 if i < _menu_buttons.size() - 1 else first
		_menu_buttons[i].focus_neighbor_top = _menu_buttons[i].get_path_to(_menu_buttons[above])
		_menu_buttons[i].focus_neighbor_bottom = _menu_buttons[i].get_path_to(_menu_buttons[below])
	_menu_buttons[maxi(first, _selection)].grab_focus()


func _on_continue() -> void:
	if not SaveGame.has_save():
		return
	if SaveGame.load_into_global():
		var scene_path := SaveGame.pending_scene_path
		if scene_path.is_empty():
			scene_path = SaveGame.DEFAULT_SCENE
		var err := get_tree().change_scene_to_file(scene_path)
		if err != OK and scene_path != SaveGame.DEFAULT_SCENE:
			get_tree().change_scene_to_file(SaveGame.DEFAULT_SCENE)


func _on_new_game() -> void:
	if SaveGame.has_save():
		_set_menu_enabled(false)
		_confirm.visible = true
		_cancel.grab_focus()
	else:
		_start_new_game()


func _cancel_new_game() -> void:
	_confirm.visible = false
	_on_overlay_closed()


func _unhandled_input(event: InputEvent) -> void:
	if _confirm.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel_new_game()


func _start_new_game() -> void:
	SaveGame.delete_save()
	Global.reset_state()
	QuestSystem.reset_state(false)
	BountySystem.reset_state(false)
	SaveGame.pending_player_data = {}
	Global.prologue_started = true
	get_tree().change_scene_to_file(SaveGame.DEFAULT_SCENE)


func _open_settings() -> void:
	_set_menu_enabled(false)
	_settings_panel.call("open")


func _open_controls() -> void:
	_set_menu_enabled(false)
	_controls_panel.call("open")


func _on_overlay_closed() -> void:
	_set_menu_enabled(true)


func _set_menu_enabled(enabled: bool) -> void:
	for b in _menu_buttons:
		b.disabled = not enabled
		b.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	if enabled:
		_refresh()


func _on_quit() -> void:
	Global.quit_game()
