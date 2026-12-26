extends CanvasLayer

signal explore_requested

const Growth := preload("res://scenes/ui/growth_skin.gd")
const CREST := preload("res://scenes/visual/assets/menu/crest.png")
const HIGHLIGHT := preload("res://scenes/visual/assets/menu/highlight.png")
const X := 436

@onready var stage: Control = $Matte/Stage
@onready var content: Control = $Matte/Stage/Content
@onready var player := get_tree().get_first_node_in_group("Player")
var _choices: Array[Button] = []
var _status: Label
var _leaving := false
var _paused_before := false
var _locked_before := false


func _ready() -> void:
	_paused_before = get_tree().paused
	_locked_before = player.input_locked
	player.set_input_locked(true)
	get_tree().paused = true
	$Matte.resized.connect(_fit_stage)
	_fit_stage()
	_build()
	$Matte.modulate.a = 0.0
	stage.modulate.a = 0.0
	content.modulate.a = 0.0
	var intro := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	intro.tween_property($Matte, "modulate:a", 1.0, 0.25)
	intro.tween_property(stage, "modulate:a", 1.0, 0.42)
	intro.tween_property(content, "modulate:a", 1.0, 0.42)
	intro.tween_callback(_enable_choices)


func _fit_stage() -> void:
	var ratio: Vector2 = $Matte.size / stage.size
	stage.scale = Vector2.ONE * minf(ratio.x, ratio.y)
	stage.position = ($Matte.size - stage.size * stage.scale) * 0.5


func _text(value: String, y: int, pixels: int, tint: Color, center := X, width := 710) -> Label:
	var height := pixels * 2
	var label := Growth.label(content, value, Rect2(center - width * 0.5, y - pixels, width, height), pixels, tint)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_shadow_color", Color("080e14"))
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label


func _build() -> void:
	_text("主 线 通 关", 105, 32, Growth.GOLD)
	var heading := _text("灰烬之后", 213, 116, Color("ffdf99"))
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Noto Serif SC", "STZhongsong", "SimSun", "Microsoft YaHei"])
	serif.font_weight = 850
	heading.add_theme_font_override("font", serif)
	heading.add_theme_color_override("font_shadow_color", Color("804420"))
	heading.add_theme_constant_override("shadow_offset_y", 4)
	var crest := Growth.icon(content, CREST, Rect2(X - 232, 281, 464, 66))
	crest.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_text("往后的路，由你自己选。", 380, 35, Growth.TEXT)
	var seconds := floori(Global.play_seconds)
	var elapsed := "%02d:%02d:%02d" % [floori(seconds / 3600.0), floori(seconds / 60.0) % 60, seconds % 60]
	_stat("职业", player.get_profession_name(), X - 149, 469)
	_stat("冒险者等级", QuestSystem.rank_name(), X + 149, 469)
	_stat("游玩时间", elapsed, X - 149, 581)
	_stat("击败敌人", str(Global.defeated_enemies), X + 149, 581)
	Growth.line(content, X, 464, 2, 170)
	if Global.partial_stats:
		_text("时长与击败数自本次更新起统计", 681, 24, Growth.DIM)
	_choice("继续探索", 720, _continue_journey)
	_choice("保存并退出游戏", 838, _save_and_quit)
	_status = _text("", 979, 27, Color("ffbb96"))


func _stat(key: String, value: String, x: int, y: int) -> void:
	_text(key, y, 27, Color("d8c49a"), x, 280)
	_text(value, y + 48, 35, Growth.TEXT, x, 280)


func _choice(caption: String, y: int, action: Callable) -> void:
	var button := Growth.button(content, "", Rect2(X - 262, y, 524, 92), action)
	button.disabled = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", UISkin.title_font())
	button.add_theme_font_size_override("font_size", 37)
	button.text = caption
	button.add_theme_color_override("font_color", Growth.TEXT)
	button.add_theme_color_override("font_focus_color", Growth.TITLE)
	button.add_theme_color_override("font_hover_color", Growth.TITLE)
	var idle := Growth.style(Color("101b20"), Color("756948"), 10)
	idle.set_border_width_all(3)
	var active := Growth.style(Color("34291c"), Growth.GOLD, 10)
	active.set_border_width_all(4)
	for state in ["normal", "disabled"]:
		button.add_theme_stylebox_override(state, idle)
	for state in ["focus", "hover", "pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, active)
	var highlight := Growth.icon(button, HIGHLIGHT, Rect2(1, 2, 522, 88))
	highlight.visible = false
	button.focus_entered.connect(highlight.show)
	button.focus_exited.connect(highlight.hide)
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			button.grab_focus())
	_choices.append(button)


func _enable_choices() -> void:
	for button in _choices:
		button.disabled = false
	_choices[0].grab_focus()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		return
	# Keep gameplay shortcuts and the pause menu out of this modal screen.
	get_viewport().set_input_as_handled()
	if _leaving or _choices[0].disabled:
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_focus_prev"):
		_choices[0].grab_focus()
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("ui_focus_next"):
		_choices[1].grab_focus()
	elif event.is_action_pressed("ui_accept"):
		for button in _choices:
			if button.has_focus():
				button.pressed.emit()
				return


func _continue_journey() -> void:
	if _leaving:
		return
	_leaving = true
	player.set_input_locked(_locked_before)
	get_tree().paused = _paused_before
	explore_requested.emit()
	queue_free()


func _save_and_quit() -> void:
	if _leaving:
		return
	if not SaveGame.save_game("灰烬之后"):
		_status.text = "保存失败，请检查磁盘空间后重试。"
		return
	_leaving = true
	Global.quit_game()
