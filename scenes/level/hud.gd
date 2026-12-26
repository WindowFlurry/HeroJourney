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
var health_lag: ProgressBar
var _health_lag_tween: Tween
var vitals_name_label: Label
var mana_row: Control
var armor_row: Control
var resource_row: Control
var mana_fill: ColorRect
var armor_fill: ColorRect
var resource_fill: ColorRect
var resource_text_label: Label
var mana_value_label: Label
var armor_value_label: Label
var resource_value_label: Label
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
	_layout_vitals_panel()
	_setup_health_ui()
	_build_vitals_bars()
	_refresh_vitals()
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
		_refresh_vitals()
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


func _setup_health_ui() -> void:
	if health_bar == null:
		return
	UISkin.apply_hp_bar(health_bar)
	var parent := health_bar.get_parent()
	if parent is Control:
		health_panel = parent as Control
		UISkin.apply_panel(parent, "slim")
	if health_lag != null:
		return
	health_lag = ProgressBar.new()
	health_lag.name = "HealthLag"
	health_lag.show_percentage = false
	health_lag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_lag.anchor_left = health_bar.anchor_left
	health_lag.anchor_top = health_bar.anchor_top
	health_lag.anchor_right = health_bar.anchor_right
	health_lag.anchor_bottom = health_bar.anchor_bottom
	health_lag.offset_left = health_bar.offset_left
	health_lag.offset_top = health_bar.offset_top
	health_lag.offset_right = health_bar.offset_right
	health_lag.offset_bottom = health_bar.offset_bottom
	health_lag.max_value = health_bar.max_value
	health_lag.value = health_bar.value
	var lag_fill := StyleBoxFlat.new()
	lag_fill.bg_color = Color(0.95, 0.60, 0.26, 0.92)
	lag_fill.set_corner_radius_all(0)
	health_lag.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	health_lag.add_theme_stylebox_override("fill", lag_fill)
	parent.add_child(health_lag)
	parent.move_child(health_lag, health_bar.get_index())


func _layout_vitals_panel() -> void:
	if health_bar == null:
		return
	var panel := health_bar.get_parent() as Control
	if panel == null:
		return
	health_panel = panel
	var name_label := panel.get_node_or_null("HPLabel") as Label
	if name_label != null:
		name_label.name = "VitalsName"
		name_label.text = "见习冒险者"
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.add_theme_font_override("font", ui_font_bold)
		name_label.add_theme_font_size_override("font_size", 7)
		name_label.add_theme_color_override("font_color", UISkin.GOLD)
		vitals_name_label = name_label
	_apply_shared_vitals_layout(panel, name_label, health_bar, health_text)
	health_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	health_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	health_text.add_theme_font_size_override("font_size", 5)
	health_text.add_theme_color_override("font_color", UISkin.TEXT)


func _build_vitals_bars() -> void:
	if health_panel == null or mana_row != null:
		return
	var hp_label := _make_label("生命", 5, Color(0.86, 0.72, 0.66))
	hp_label.offset_left = 4.0
	hp_label.offset_top = 14.0
	hp_label.offset_right = 14.0
	hp_label.offset_bottom = 21.0
	hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	health_panel.add_child(hp_label)
	var mana := _make_vitals_row(health_panel, "法力", 24.0, Color(0.30, 0.52, 0.92))
	mana_row = mana["row"]
	mana_fill = mana["fill"]
	mana_value_label = mana["value"]
	var armor := _make_vitals_row(health_panel, "护甲", 33.0, Color(0.48, 0.68, 0.82))
	armor_row = armor["row"]
	armor_fill = armor["fill"]
	armor_value_label = armor["value"]
	var resource := _make_vitals_row(health_panel, "资源", 42.0, Color(0.92, 0.58, 0.2))
	resource_row = resource["row"]
	resource_fill = resource["fill"]
	resource_text_label = resource["label"]
	resource_value_label = resource["value"]
	resource_row.visible = false


func _make_vitals_row(parent: Control, text: String, y: float, color: Color) -> Dictionary:
	var row := Control.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.offset_left = 4.0
	row.offset_top = y
	row.offset_right = 84.0
	row.offset_bottom = y + 8.0
	parent.add_child(row)
	var label := _make_label(text, 5, Color(0.78, 0.76, 0.7))
	label.offset_left = 0.0
	label.offset_top = 0.0
	label.offset_right = 14.0
	label.offset_bottom = 8.0
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var bg := ColorRect.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.color = Color(0.02, 0.02, 0.02, 0.82)
	bg.offset_left = 16.0
	bg.offset_top = 0.0
	bg.offset_right = 80.0
	bg.offset_bottom = 7.0
	row.add_child(bg)
	var fill := ColorRect.new()
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.color = color
	fill.offset_left = 1.0
	fill.offset_top = 1.0
	fill.offset_right = 63.0
	fill.offset_bottom = 6.0
	bg.add_child(fill)
	var value := _make_label("", 5, UISkin.TEXT)
	value.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bg.add_child(value)
	return {"row": row, "label": label, "fill": fill, "value": value}


func _refresh_vitals() -> void:
	if player == null or health_panel == null:
		return
	if vitals_name_label != null:
		var profession_name := str(player.call("get_profession_name"))
		if vitals_name_label.text != profession_name:
			vitals_name_label.text = profession_name
	var runtime = player.get_node_or_null("SkillRuntime")
	if runtime == null:
		return
	var has_profession := not str(runtime.get("profession_id")).is_empty()
	var has_resource := has_profession and bool(runtime.call("has_resource"))
	if not has_profession:
		health_panel.offset_bottom = 34.0
	elif has_resource:
		health_panel.offset_bottom = 61.0
	else:
		health_panel.offset_bottom = 53.0
	if mana_row != null:
		mana_row.visible = has_profession
	if armor_row != null:
		armor_row.visible = has_profession
	if has_profession:
		var mana_now := int(round(float(runtime.get("mana"))))
		var mana_max := int(round(float(runtime.get("max_mana"))))
		if mana_max <= 0:
			mana_now = 100
			mana_max = 100
		if mana_fill != null:
			mana_fill.size.x = 62.0 * clampf(float(mana_now) / maxf(float(mana_max), 1.0), 0.0, 1.0)
		if mana_value_label != null:
			mana_value_label.text = "%d / %d" % [mana_now, mana_max]
		var armor_now := int(round(float(runtime.call("get_total_armor"))))
		var armor_max := int(round(float(runtime.get("base_armor_max"))))
		if armor_max <= 0:
			armor_now = 100
			armor_max = 100
		if armor_fill != null:
			armor_fill.size.x = 62.0 * clampf(float(armor_now) / maxf(float(armor_max), 1.0), 0.0, 1.0)
		if armor_value_label != null:
			armor_value_label.text = "%d / %d" % [armor_now, armor_max]
	if resource_row != null:
		resource_row.visible = has_resource
		if has_resource:
			if resource_text_label != null:
				resource_text_label.text = str(runtime.call("get_resource_name"))
			if resource_fill != null:
				resource_fill.size.x = 62.0 * clampf(float(runtime.get("resource_value")) / 100.0, 0.0, 1.0)
			if resource_value_label != null:
				resource_value_label.text = "%d / 100" % int(round(float(runtime.get("resource_value"))))


func _on_player_health_changed(current: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = current
	health_text.text = "%d / %d" % [current, maximum]
	if health_lag != null:
		health_lag.max_value = maximum
		if current >= int(health_lag.value):
			health_lag.value = current
		else:
			if _health_lag_tween != null and _health_lag_tween.is_valid():
				_health_lag_tween.kill()
			_health_lag_tween = create_tween()
			_health_lag_tween.tween_property(health_lag, "value", float(current), 0.35)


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
