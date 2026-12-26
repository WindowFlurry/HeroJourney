extends "res://scenes/ui/journey_prompts.gd"

signal dialog_finished

@onready var health_bar: ProgressBar = $HealthUI/HealthBar
@onready var health_text: Label = $HealthUI/HealthText
@onready var hint_label: Label = $HintLabel
@onready var crafting_ui = $CraftingUI

const CHARACTER_UI_SCENE: PackedScene = preload("res://scenes/prologue/character_ui.tscn")
const DIARY_UI_SCENE: PackedScene = preload("res://scenes/level/diary_ui.tscn")
const CONSUMABLE_PANEL_SCENE: PackedScene = preload("res://scenes/ui/consumable_panel.tscn")
const DEATH_OVERLAY_SCENE: PackedScene = preload("res://scenes/ui/death_overlay.tscn")

var player
var crafting_open := false
var character_open := false
var diary_open := false
var character_ui: Control
var diary_ui: Control
var ui_font: SystemFont
var ui_font_bold: SystemFont
var health_panel: Control
var _vitals := preload("res://scenes/ui/field_vitals.gd").new()
var _vitals_clock := 0.0

var dialog_pages: Array[String] = []
var dialog_page := 0
var dialog_queue: Array[Dictionary] = []
var _dialog_consumed_frame := -1
var _dialog_paused_tree := false
var _area_name := ""
var _area_tween: Tween
var heal_root: Control
var heal_panel: Panel
var heal_fill: ColorRect
var heal_key_label: Label
var heal_text_label: Label
var consumable_panel: Control
var death_overlay: Control
var death_panel: Control
var death_open := false

var test_menu_open := false


func _ready() -> void:
	health_panel = health_bar.get_parent()
	_vitals.setup(health_bar, health_text, $HealthUI/HPLabel)
	player = get_tree().get_first_node_in_group("Player")
	if player:
		player.health_changed.connect(_on_player_health_changed)
		player.died.connect(_on_player_died)
		_on_player_health_changed(player.health, player.max_health)
	hint_label.visible = false
	notice_label = $NoticeLabel
	notice_label.visible = false
	crafting_ui.closed.connect(_on_crafting_closed)

	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	ui_font_bold = UISkin.title_font()
	_vitals.refresh(player)
	_build_banner()
	_build_guidance_panels()
	_build_dialog()
	_build_area_label()
	_build_character_ui()
	_build_heal_hint()
	_build_consumable_panel()
	_setup_prompts(hint_label)
	_build_death_overlay()


func _process(delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("Player")
	_refresh_heal_hint()
	_vitals_clock -= delta
	if _vitals_clock <= 0.0:
		_vitals_clock = 0.1
		_vitals.refresh(player)
	_update_area_label()


func _panel_style(bg: Color, border: Color, _radius: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(0)
	return s


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", ui_font_bold if font_size >= 10 else ui_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _build_banner() -> void:
	banner_label = _make_label("", 20, Color(1.0, 0.76, 0.4))
	banner_label.visible = false
	add_child(banner_label)
	banner_subtitle = _make_label("", 8, Color(0.96, 0.88, 0.72))
	banner_subtitle.visible = false
	add_child(banner_subtitle)


func _build_guidance_panels() -> void:
	notice_panel = Panel.new()
	notice_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_panel.visible = false
	add_child(notice_panel)
	if notice_label.get_parent() != null:
		notice_label.get_parent().remove_child(notice_label)
	notice_label.free()
	notice_label = _make_label("", 7, Color(1.0, 0.87, 0.55))
	notice_label.name = "NoticeLabel"
	notice_panel.add_child(notice_label)
	notice_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice_label.visible = false


func _build_area_label() -> void:
	area_label = _make_label("", 16, Color(1.0, 0.94, 0.82))
	area_label.visible = false
	add_child(area_label)


func _area_display_name() -> String:
	if player == null:
		return ""
	var p: Vector2 = player.global_position
	var scene_path := get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""
	if scene_path.ends_with("ember_crown_island_overworld.tscn"):
		if p.y >= 1250.0:
			return "烬脊峰 · 龙巢"
		if p.x >= 560.0:
			return "白桦旧营地"
		return "烬冠岛"
	if scene_path.ends_with("birch_woodland_overworld.tscn") and Rect2(560.0, 470.0, 760.0, 720.0).has_point(p):
		return "东侧林地"
	for zone in get_tree().get_nodes_in_group("SafeZones"):
		if zone.has_method("contains_point") and bool(zone.call("contains_point", p)):
			return str(zone.get("location_name"))
	if p.y > 1300.0 and p.x > 140.0 and p.x < 760.0:
		return "白桦林地深处"
	if p.y >= 800.0:
		return "白桦林地外围"
	if p.y >= 200.0:
		return "白桦林地"
	return "白鹿边境"


func _update_area_label() -> void:
	if player == null or area_label == null or banner_label.visible or dialog_active or notice_panel.visible or channel_root.visible or _hint.visible:
		return
	var area_text := _area_display_name()
	if area_text == "" or area_text == _area_name:
		return
	_area_name = area_text
	area_label.text = area_text
	area_label.visible = true
	area_label.modulate.a = 0.0
	if _area_tween != null and _area_tween.is_valid():
		_area_tween.kill()
	_area_tween = create_tween()
	_area_tween.tween_property(area_label, "modulate:a", 1.0, 0.25)
	_area_tween.tween_interval(1.1)
	_area_tween.tween_property(area_label, "modulate:a", 0.0, 0.55)
	_area_tween.tween_callback(func() -> void: area_label.visible = false)

func _refresh_weapon_bar() -> void:
	# 武器栏已移除；保留接口供旧场景调用。
	pass


func _build_character_ui() -> void:
	character_ui = CHARACTER_UI_SCENE.instantiate()
	character_ui.visible = false
	add_child(character_ui)
	character_ui.connect("closed", _on_character_closed)


func _unhandled_input(event: InputEvent) -> void:
	if dialog_active:
		if event.is_action_pressed("interact"):
			get_viewport().set_input_as_handled()
			_advance_dialog()
		return
	if test_menu_open:
		return
	if event.is_action_pressed("character_menu"):
		if character_open:
			_close_character()
			get_viewport().set_input_as_handled()
		elif _can_open_character():
			_open_character()
			get_viewport().set_input_as_handled()
		return
	if character_open and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		_close_character()
		get_viewport().set_input_as_handled()


func _can_open_character() -> bool:
	if player == null or crafting_open or character_open or diary_open:
		return false
	if death_panel != null and death_panel.visible:
		return false
	var victory = get_tree().get_first_node_in_group("VictoryScreen")
	if victory != null and victory.has_method("is_open") and bool(victory.call("is_open")):
		return false
	return true


func _open_character() -> void:
	if not _can_open_character():
		return
	character_open = true
	if player != null:
		player.call("set_input_locked", true)
	character_ui.call("open", player)
	get_tree().paused = true


func _close_character() -> void:
	if not character_open:
		return
	character_ui.call("close")


func _on_character_closed() -> void:
	character_open = false
	get_tree().paused = false
	if player != null:
		player.call("set_input_locked", false)


func _refresh_stats() -> void:
	# 攻/防面板已移除；保留接口供旧场景调用。
	pass


func _build_heal_hint() -> void:
	heal_root = Control.new()
	heal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heal_root.visible = false
	add_child(heal_root)

	heal_panel = Panel.new()
	heal_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heal_panel.position = Vector2.ZERO
	heal_panel.size = Vector2(11, 13)
	heal_panel.add_theme_stylebox_override("panel", UISkin.keycap_style())
	heal_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	heal_root.add_child(heal_panel)

	heal_fill = ColorRect.new()
	heal_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heal_fill.color = Color(0.78, 0.58, 0.24, 0.95)
	heal_fill.anchor_left = 0.0
	heal_fill.anchor_right = 1.0
	heal_fill.anchor_top = 1.0
	heal_fill.anchor_bottom = 1.0
	heal_fill.offset_left = 1.5
	heal_fill.offset_right = -1.5
	heal_fill.offset_top = -1.5
	heal_fill.offset_bottom = -1.5
	heal_panel.add_child(heal_fill)

	heal_key_label = _make_label("Q", 6, Color(1.0, 0.95, 0.78))
	heal_key_label.anchor_left = 0.0
	heal_key_label.anchor_right = 1.0
	heal_key_label.anchor_top = 0.0
	heal_key_label.anchor_bottom = 1.0
	heal_key_label.offset_left = 0.0
	heal_key_label.offset_right = 0.0
	heal_key_label.offset_top = 0.0
	heal_key_label.offset_bottom = 0.0
	heal_key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heal_key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heal_panel.add_child(heal_key_label)

	heal_text_label = _make_label("回血", 5, Color(1.0, 0.32, 0.28))
	heal_text_label.position = Vector2(13.0, 2.0)
	heal_root.add_child(heal_text_label)


func _refresh_heal_hint() -> void:
	if heal_root != null:
		heal_root.visible = false


func _build_consumable_panel() -> void:
	if consumable_panel != null and is_instance_valid(consumable_panel):
		return
	consumable_panel = CONSUMABLE_PANEL_SCENE.instantiate() as Control
	consumable_panel.name = "ConsumablePanel"
	consumable_panel.z_index = 6
	add_child(consumable_panel)


func _on_player_health_changed(current: int, maximum: int) -> void:
	_vitals.health_changed(current, maximum)


func _build_death_overlay() -> void:
	death_overlay = DEATH_OVERLAY_SCENE.instantiate() as Control
	if death_overlay == null:
		return
	death_overlay.name = "DeathOverlay"
	add_child(death_overlay)
	death_panel = death_overlay
	death_overlay.connect("revive_requested", _on_revive_pressed)


func _checkpoint_name() -> String:
	if player == null:
		return ""
	var spawn_pos: Vector2 = player.global_position
	var saved_spawn = player.get("spawn_position")
	if saved_spawn is Vector2:
		spawn_pos = saved_spawn
	for zone in get_tree().get_nodes_in_group("SafeZones"):
		if zone.has_method("contains_point") and bool(zone.call("contains_point", spawn_pos, 8.0)):
			var location := str(zone.get("location_name"))
			if not location.is_empty():
				return location
	return ""


func _on_player_died() -> void:
	if death_open:
		return
	if dialog_active:
		dialog_active = false
		dialog_panel.visible = false
		dialog_queue.clear()
	_dialog_paused_tree = false
	death_open = true
	if death_overlay != null:
		death_overlay.call("show_death", _checkpoint_name())
	get_tree().paused = true


func _on_revive_pressed() -> void:
	get_tree().paused = false
	death_open = false
	if death_overlay != null:
		death_overlay.call("hide_death")
	if health_panel != null:
		health_panel.visible = true
	if player:
		player.call("revive_at_camp")
		player.call("set_input_locked", false)


func _build_dialog() -> void:
	dialog_panel = Panel.new()
	dialog_panel.position = Vector2(80, 216)
	dialog_panel.size = Vector2(320, 44)
	dialog_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	dialog_panel.z_index = 40
	UISkin.apply_panel(dialog_panel, "frame")
	dialog_panel.visible = false
	add_child(dialog_panel)

	dialog_title = _make_label("", 7, Color(1.0, 0.84, 0.5))
	dialog_title.add_theme_font_override("font", ui_font_bold)
	dialog_title.position = Vector2(10, 5)
	dialog_title.size = Vector2(244, 12)
	dialog_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	dialog_panel.add_child(dialog_title)

	dialog_body = _make_label("", 6, UISkin.TEXT)
	dialog_body.position = Vector2(10, 17)
	dialog_body.size = Vector2(244, 21)
	dialog_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	dialog_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	dialog_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_panel.add_child(dialog_body)

	dialog_button = Button.new()
	dialog_button.text = "继续"
	dialog_button.position = Vector2(268, 8)
	dialog_button.size = Vector2(46, 30)
	dialog_button.focus_mode = Control.FOCUS_ALL
	UISkin.apply_button(dialog_button, 7, true)
	dialog_button.pressed.connect(_advance_dialog)
	dialog_panel.add_child(dialog_button)


func show_dialog(speaker: String, text: String) -> void:
	var clean := text.strip_edges()
	if clean.is_empty() or death_panel.visible:
		return
	if dialog_active:
		if dialog_title.text == speaker and _dialog_view.source_text == clean:
			return
		if not dialog_queue.is_empty():
			var last: Dictionary = dialog_queue[dialog_queue.size() - 1]
			if str(last.get("speaker", "")) == speaker and str(last.get("text", "")) == clean:
				return
		dialog_queue.append({"speaker": speaker, "text": clean})
		return
	_begin_dialog(speaker, clean)


func _begin_dialog(speaker: String, text: String) -> void:
	if health_panel != null:
		health_panel.visible = false
	hide_hint()
	dialog_pages = _dialog_view.prepare(speaker, text)
	dialog_page = 0
	dialog_title.text = speaker
	dialog_body.text = dialog_pages[0]
	dialog_panel.visible = true
	dialog_active = true
	_pause_tree_for_dialog()
	dialog_button.grab_focus()
	if player != null:
		player.call("set_input_locked", true)


func dialog_blocks_input() -> bool:
	return dialog_active or _dialog_consumed_frame == Engine.get_process_frames()


func close_dialog() -> void:
	_advance_dialog()


func _pause_tree_for_dialog() -> void:
	# 对话框是模态界面：打开期间暂停场景树，怪物、Boss、弹道与计时都不会继续行动。
	if _dialog_paused_tree or get_tree().paused:
		return
	_dialog_paused_tree = true
	get_tree().paused = true


func _resume_tree_after_dialog() -> void:
	if not _dialog_paused_tree:
		return
	_dialog_paused_tree = false
	if not dialog_active:
		get_tree().paused = false


func _exit_tree() -> void:
	if _dialog_paused_tree:
		_dialog_paused_tree = false
		var tree := get_tree()
		if tree != null:
			tree.paused = false


func _advance_dialog() -> void:
	if not dialog_active:
		return
	_dialog_consumed_frame = Engine.get_process_frames()
	dialog_page += 1
	if dialog_page < dialog_pages.size():
		dialog_body.text = dialog_pages[dialog_page]
		return
	dialog_active = false
	dialog_panel.visible = false
	if not dialog_queue.is_empty():
		var next: Dictionary = dialog_queue.pop_front()
		_begin_dialog(str(next.get("speaker", "")), str(next.get("text", "")))
		return
	if health_panel != null:
		health_panel.visible = true
	if player != null and not death_panel.visible and not crafting_open and not character_open and not diary_open:
		player.call("set_input_locked", false)
	_resume_tree_after_dialog()
	dialog_finished.emit()


func set_objective(_text: String) -> void:
	pass


func show_tutorial(_text: String) -> void:
	pass


func open_profession_select(_current_id: String = "", _allow_cancel: bool = false) -> void:
	show_notice("当前区域无法进行职业选择", 2.4)


func set_attack_tint(enabled: bool) -> void:
	if banner_label != null:
		banner_label.modulate = Color(1.0, 0.55, 0.45) if enabled else Color.WHITE


func refresh_quick_slots() -> void:
	# 物品快捷栏已移除；保留接口供旧场景调用。
	pass


func _ensure_diary_ui() -> void:
	if diary_ui != null and is_instance_valid(diary_ui):
		return
	diary_ui = DIARY_UI_SCENE.instantiate()
	add_child(diary_ui)
	diary_ui.connect("closed", _on_diary_closed)
	diary_ui.visible = false


func open_diary() -> void:
	_ensure_diary_ui()
	diary_open = true
	diary_ui.call("open")


func open_note(title: String, body: String) -> void:
	_ensure_diary_ui()
	diary_open = true
	diary_ui.call("open_note", title, body)


func _on_diary_closed() -> void:
	diary_open = false

func open_crafting() -> void:
	if crafting_open or character_open or diary_open:
		return
	crafting_open = true
	hide_hint()
	crafting_ui.call("open")


func _on_crafting_closed() -> void:
	crafting_open = false
