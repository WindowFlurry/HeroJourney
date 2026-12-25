extends CanvasLayer

signal dialog_finished
signal profession_selected(profession: String)
signal profession_animation_finished
signal revive_requested

const PROFESSION_CARDS := [
	{
		"id": "warrior",
		"name": "战士",
		"color": Color(0.96, 0.62, 0.3),
		"role": "近战 / 承伤 / 击退",
		"health": 12,
		"defense": 3,
		"weapon_item": "warrior_weapon",
	},
	{
		"id": "ranger",
		"name": "游侠",
		"color": Color(0.56, 0.88, 0.44),
		"role": "中距 / 机动 / 持续输出",
		"health": 9,
		"defense": 2,
		"weapon_item": "ranger_weapon",
	},
	{
		"id": "mage",
		"name": "法师",
		"color": Color(0.55, 0.72, 1.0),
		"role": "远程 / 爆发 / 位移",
		"health": 8,
		"defense": 1,
		"weapon_item": "mage_weapon",
	},
]
const CLASS_MODEL_TEXTURES := {
	"warrior": preload("res://graphics/characters/player_warrior.png"),
	"ranger": preload("res://graphics/characters/player_ranger.png"),
	"mage": preload("res://graphics/characters/player_mage.png"),
}
const CLASS_CARD_MODEL_SIZE := Vector2(48, 48)
const CLASS_CARD_MODEL_POSITION := Vector2(42.5, 88)
const CLASS_CARD_HEIGHT := 84.0
const CHARACTER_UI_SCENE: PackedScene = preload("res://scenes/prologue/character_ui.tscn")
const DIARY_UI_SCENE: PackedScene = preload("res://scenes/level/diary_ui.tscn")
const CRAFTING_UI_SCENE: PackedScene = preload("res://scenes/level/crafting_ui.tscn")
const CONSUMABLE_PANEL_SCENE: PackedScene = preload("res://scenes/ui/consumable_panel.tscn")
const DEATH_OVERLAY_SCENE: PackedScene = preload("res://scenes/ui/death_overlay.tscn")

var player
var ui_font: SystemFont
var ui_font_bold: SystemFont
var health_panel: Control
var health_lag: ProgressBar
var _health_lag_tween: Tween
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
var root: Control
var health_bar: ProgressBar
var health_text: Label
var profession_label: Label
var objective_panel: Panel
var objective_label: Label
var objective_tip_label: Label
var _tutorial_text := ""
var _center_tip_text := ""
var _center_tip_until := 0.0
var _channel_text := ""
var interaction_label: Label
var notice_panel: Panel
var notice_label: Label
var dialog_panel: Panel
var dialog_title: Label
var dialog_body: Label
var dialog_button: Button
var select_overlay: Control
var select_cards: HBoxContainer
var select_confirm: Button
var selected_profession := ""
var allow_profession_cancel := false
var profession_animation_running := false
var character_ui: Control
var diary_ui: Control
var crafting_ui: Control
var death_overlay: Control
var banner_label: Label
var banner_subtitle: Label
var area_label: Label
var _area_name := ""
var _area_tween: Tween
var _banner_tween: Tween
var _map_title_active := false
var _map_title_token := 0
var _queued_banner := {}
var dialog_active := false
var dialog_pages: Array[String] = []
var dialog_page := 0
var dialog_queue: Array[Dictionary] = []
var _dialog_consumed_frame := -1
var _dialog_paused_tree := false
var select_active := false
var character_open := false
var diary_open := false
var crafting_open := false
var death_open := false
var _notice_generation := 0
var _refresh_clock := 0.0
var heal_root: Control
var heal_panel: Panel
var heal_fill: ColorRect
var heal_key_label: Label
var heal_text_label: Label
var consumable_panel: Control


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("HUD")
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	ui_font_bold = UISkin.title_font()
	if has_node("Root"):
		_bind_static_ui()
	else:
		_build()
	_layout_vitals_panel()
	_layout_task_bar()
	_apply_skin()
	_build_area_label()
	_build_death()
	_sync_profession_cards_text()
	Settings.bindings_changed.connect(_sync_profession_cards_text)
	_build_vitals_bars()
	_build_heal_hint()
	_build_consumable_panel()
	_refresh_vitals()
	_refresh_objective_tip()
	player = get_tree().get_first_node_in_group("Player")
	if player != null:
		player.health_changed.connect(_on_health_changed)
		player.died.connect(_on_player_died)
		_on_health_changed(player.health, player.max_health)


func _bind_static_ui() -> void:
	root = get_node("Root")
	health_bar = root.find_child("HealthBar", true, false)
	health_text = root.find_child("HealthText", true, false)
	profession_label = root.find_child("Profession", true, false)
	objective_panel = root.find_child("ObjectivePanel", true, false)
	objective_label = root.find_child("ObjectiveLabel", true, false)
	interaction_label = root.find_child("InteractionLabel", true, false)
	notice_panel = root.find_child("NoticePanel", true, false)
	notice_label = root.find_child("NoticeLabel", true, false)
	banner_label = root.find_child("BannerTitle", true, false)
	banner_subtitle = root.find_child("BannerSubtitle", true, false)
	dialog_panel = root.find_child("DialogPanel", true, false)
	dialog_title = root.find_child("DialogTitle", true, false)
	dialog_body = root.find_child("DialogBody", true, false)
	dialog_button = root.find_child("DialogContinue", true, false)
	select_overlay = root.find_child("ProfessionSelect", true, false)
	select_cards = root.find_child("SelectCards", true, false)
	select_confirm = root.find_child("ConfirmProfession", true, false)
	character_ui = root.find_child("CharacterUI", true, false)
	_connect_once(dialog_button, "pressed", close_dialog)
	_connect_once(select_confirm, "pressed", _confirm_profession)
	_connect_once(select_overlay.get_node("Cancel"), "pressed", _cancel_profession)
	_connect_once(character_ui, "closed", _on_character_closed)
	for card in select_cards.get_children():
		_connect_once(card, "gui_input", _on_card_gui_input.bind(str(PROFESSION_CARDS[card.get_index()]["id"])))


func _connect_once(source: Object, signal_name: StringName, target: Callable) -> void:
	if not source.is_connected(signal_name, target):
		source.connect(signal_name, target)


func _process(delta: float) -> void:
	_refresh_clock -= delta
	if player == null:
		player = get_tree().get_first_node_in_group("Player")
	_refresh_heal_hint()
	_update_area_label()
	if _refresh_clock > 0.0:
		return
	_refresh_clock = 0.12
	if player == null:
		return
	if profession_label != null:
		profession_label.text = str(player.call("get_profession_name"))
	_refresh_vitals()
	_refresh_objective_tip()


func _style(bg: Color, border: Color, _radius: int = 3) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	return style


func _label(text: String, font_size: int, color: Color = Color(0.94, 0.9, 0.82)) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", ui_font_bold if font_size >= 10 else ui_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.06, 0.035, 0.02, 0.95))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String, font_size: int = 7) -> Button:
	var button := Button.new()
	button.text = text
	UISkin.apply_button(button, font_size, font_size >= 10)
	return button


func _apply_skin() -> void:
	if health_bar != null:
		UISkin.apply_hp_bar(health_bar)
		var hp_panel := health_bar.get_parent()
		if hp_panel is Control:
			health_panel = hp_panel as Control
			UISkin.apply_panel(hp_panel, "slim")
		_setup_health_ui()
	for p in [objective_panel, notice_panel]:
		if p != null:
			UISkin.apply_panel(p, "slim")
	if dialog_panel != null:
		UISkin.apply_panel(dialog_panel, "frame")
	if dialog_title != null:
		dialog_title.add_theme_font_override("font", ui_font_bold)
	if dialog_body != null:
		dialog_body.add_theme_color_override("font_color", UISkin.TEXT)
	if select_cards != null:
		for card in select_cards.get_children():
			if card is Panel:
				UISkin.apply_panel(card, "frame")
	var buttons: Array[Button] = []
	if dialog_button != null:
		buttons.append(dialog_button)
	if select_confirm != null:
		buttons.append(select_confirm)
	if select_overlay != null:
		var cancel := select_overlay.get_node_or_null("Cancel") as Button
		if cancel != null:
			buttons.append(cancel)
	for b in buttons:
		UISkin.apply_button(b, 7, true)
	if banner_label != null:
		banner_label.add_theme_font_override("font", ui_font_bold)


func _setup_health_ui() -> void:
	if health_bar == null or health_lag != null:
		return
	var parent := health_bar.get_parent()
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
	panel.anchor_left = 0.0
	panel.anchor_top = 0.0
	panel.anchor_right = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = 8.0
	panel.offset_top = 8.0
	panel.offset_right = 98.0
	panel.offset_bottom = 66.0
	if profession_label != null:
		profession_label.offset_left = 5.0
		profession_label.offset_top = 1.0
		profession_label.offset_right = 84.0
		profession_label.offset_bottom = 12.0
		profession_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		profession_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		profession_label.add_theme_font_override("font", ui_font_bold)
		profession_label.add_theme_font_size_override("font_size", 7)
		profession_label.add_theme_color_override("font_color", UISkin.GOLD)
	health_bar.offset_left = 16.0
	health_bar.offset_top = 14.0
	health_bar.offset_right = 80.0
	health_bar.offset_bottom = 21.0
	health_text.offset_left = 16.0
	health_text.offset_top = 14.0
	health_text.offset_right = 80.0
	health_text.offset_bottom = 21.0
	health_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	health_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	health_text.add_theme_font_size_override("font_size", 5)
	health_text.add_theme_color_override("font_color", UISkin.TEXT)


func _build_vitals_bars() -> void:
	if health_panel == null or mana_row != null:
		return
	var hp_label := _label("生命", 5, Color(0.86, 0.72, 0.66))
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
	var label := _label(text, 5, Color(0.78, 0.76, 0.7))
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
	var value := _label("", 5, UISkin.TEXT)
	value.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bg.add_child(value)
	return {"row": row, "label": label, "fill": fill, "value": value}


func _refresh_vitals() -> void:
	if player == null or health_panel == null:
		return
	var runtime = player.get_node_or_null("SkillRuntime")
	if runtime == null:
		return
	var has_profession := not str(runtime.get("profession_id")).is_empty()
	var has_resource := has_profession and bool(runtime.call("has_resource"))
	if health_panel != null:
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


# ---------------------------------------------------------------- 回血提示
# 与 scenes/level/hud.gd 的 Q 回血提示保持一致：扣血且有草药时在角色头顶显示。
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

	heal_key_label = _label("Q", 6, Color(1.0, 0.95, 0.78))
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

	heal_text_label = _label("回血", 5, Color(1.0, 0.32, 0.28))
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


func _layout_task_bar() -> void:
	if objective_panel == null:
		return
	objective_panel.anchor_left = 0.0
	objective_panel.anchor_top = 0.0
	objective_panel.anchor_right = 0.0
	objective_panel.anchor_bottom = 0.0
	objective_panel.offset_left = 100.0
	objective_panel.offset_top = 6.0
	objective_panel.offset_right = 380.0
	objective_panel.offset_bottom = 40.0
	UISkin.apply_panel(objective_panel, "slim")
	if objective_label != null:
		objective_label.anchor_left = 0.0
		objective_label.anchor_top = 0.0
		objective_label.anchor_right = 1.0
		objective_label.anchor_bottom = 0.0
		objective_label.offset_left = 6.0
		objective_label.offset_top = 1.0
		objective_label.offset_right = -6.0
		objective_label.offset_bottom = 17.0
		objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		objective_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if objective_tip_label == null:
		objective_tip_label = _label("", 5, Color(0.82, 0.78, 0.68))
		objective_tip_label.anchor_left = 0.0
		objective_tip_label.anchor_top = 0.0
		objective_tip_label.anchor_right = 1.0
		objective_tip_label.anchor_bottom = 0.0
		objective_tip_label.offset_left = 6.0
		objective_tip_label.offset_top = 17.0
		objective_tip_label.offset_right = -6.0
		objective_tip_label.offset_bottom = 32.0
		objective_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		objective_tip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		objective_tip_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		objective_tip_label.visible = false
		objective_panel.add_child(objective_tip_label)
	if notice_panel != null:
		notice_panel.anchor_left = 0.0
		notice_panel.anchor_top = 0.0
		notice_panel.anchor_right = 0.0
		notice_panel.anchor_bottom = 0.0
		notice_panel.offset_left = 110.0
		notice_panel.offset_top = 44.0
		notice_panel.offset_right = 370.0
		notice_panel.offset_bottom = 64.0
	if interaction_label != null:
		interaction_label.anchor_left = 0.0
		interaction_label.anchor_top = 0.0
		interaction_label.anchor_right = 0.0
		interaction_label.anchor_bottom = 0.0
		interaction_label.offset_left = 80.0
		interaction_label.offset_top = 194.0
		interaction_label.offset_right = 400.0
		interaction_label.offset_bottom = 206.0


func _refresh_objective_tip() -> void:
	if objective_tip_label == null:
		return
	var text := ""
	if not _center_tip_text.is_empty() and Time.get_ticks_msec() / 1000.0 < _center_tip_until:
		text = _center_tip_text
	elif not _channel_text.is_empty():
		text = _channel_text
	elif not _tutorial_text.is_empty():
		text = _tutorial_text
	elif QuestSystem != null and QuestSystem.has_method("tracker_line"):
		text = str(QuestSystem.call("tracker_line"))
	if objective_tip_label.text != text:
		objective_tip_label.text = text
	objective_tip_label.visible = not text.is_empty()


func _build() -> void:
	root = Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_health()
	_build_objective()
	_build_prompts()
	_build_banner()
	_build_dialog()
	_build_profession_select()
	_build_character()


func _build_health() -> void:
	var panel := Panel.new()
	panel.position = Vector2(10, 232)
	panel.size = Vector2(118, 27)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _style(Color(0.045, 0.035, 0.025, 0.9), Color(0.62, 0.46, 0.22)))
	root.add_child(panel)

	profession_label = _label("见习冒险者", 6, Color(1.0, 0.82, 0.45))
	profession_label.name = "Profession"
	profession_label.position = Vector2(5, 1)
	profession_label.size = Vector2(108, 9)
	panel.add_child(profession_label)

	health_bar = ProgressBar.new()
	health_bar.name = "HealthBar"
	health_bar.position = Vector2(5, 12)
	health_bar.size = Vector2(108, 8)
	health_bar.show_percentage = false
	health_bar.add_theme_stylebox_override("background", _style(Color(0.16, 0.045, 0.03, 1.0), Color(0.38, 0.12, 0.07), 2))
	health_bar.add_theme_stylebox_override("fill", _style(Color(0.72, 0.12, 0.06, 1.0), Color(0.95, 0.36, 0.2), 2))
	panel.add_child(health_bar)

	health_text = _label("", 6, Color(1.0, 0.93, 0.82))
	health_text.name = "HealthText"
	health_text.position = Vector2(5, 11)
	health_text.size = Vector2(108, 9)
	health_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	health_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(health_text)


func _build_objective() -> void:
	objective_panel = Panel.new()
	objective_panel.name = "ObjectivePanel"
	objective_panel.position = Vector2(100, 6)
	objective_panel.size = Vector2(280, 34)
	objective_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_panel.add_theme_stylebox_override("panel", _style(Color(0.04, 0.035, 0.03, 0.78), Color(0.73, 0.55, 0.24, 0.68)))
	root.add_child(objective_panel)
	objective_label = _label("序章 · 灰杉村的黎明", 7, Color(1.0, 0.9, 0.64))
	objective_label.name = "ObjectiveLabel"
	objective_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	objective_panel.add_child(objective_label)


func _build_prompts() -> void:
	interaction_label = _label("", 7, Color(1.0, 0.9, 0.62))
	interaction_label.name = "InteractionLabel"
	interaction_label.position = Vector2(80, 211)
	interaction_label.size = Vector2(320, 12)
	interaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_label.visible = false
	root.add_child(interaction_label)

	notice_panel = Panel.new()
	notice_panel.name = "NoticePanel"
	notice_panel.position = Vector2(110, 44)
	notice_panel.size = Vector2(260, 20)
	notice_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_panel.add_theme_stylebox_override("panel", _style(Color(0.035, 0.025, 0.02, 0.35), Color(0.82, 0.58, 0.24, 0.45)))
	notice_panel.visible = false
	root.add_child(notice_panel)
	notice_label = _label("", 7, Color(1.0, 0.87, 0.55))
	notice_label.name = "NoticeLabel"
	notice_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice_panel.add_child(notice_label)

func _build_banner() -> void:
	banner_label = _label("", 20, Color(1.0, 0.76, 0.4))
	banner_label.name = "BannerTitle"
	banner_label.position = Vector2(40, 92)
	banner_label.size = Vector2(400, 35)
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.visible = false
	root.add_child(banner_label)
	banner_subtitle = _label("", 8, Color(0.96, 0.88, 0.72))
	banner_subtitle.name = "BannerSubtitle"
	banner_subtitle.position = Vector2(60, 128)
	banner_subtitle.size = Vector2(360, 18)
	banner_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_subtitle.visible = false
	root.add_child(banner_subtitle)


func _build_area_label() -> void:
	if area_label != null:
		return
	area_label = _label("", 16, Color(1.0, 0.94, 0.82))
	area_label.name = "AreaLabel"
	area_label.anchor_left = 0.0
	area_label.anchor_right = 1.0
	area_label.anchor_top = 0.35
	area_label.anchor_bottom = 0.35
	area_label.offset_left = 0.0
	area_label.offset_right = 0.0
	area_label.offset_top = -14.0
	area_label.offset_bottom = 14.0
	area_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	area_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	area_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	area_label.add_theme_constant_override("outline_size", 4)
	area_label.visible = false
	root.add_child(area_label)


func _spaced_name(value: String) -> String:
	var out := ""
	for i in value.length():
		if i > 0:
			out += "  "
		out += value[i]
	return out


func _area_display_name() -> String:
	if player == null:
		return ""
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("area_display_name_at"):
		return str(scene.call("area_display_name_at", player.global_position))
	return ""


func _update_area_label() -> void:
	if player == null or area_label == null:
		return
	if _map_title_active or (banner_label != null and banner_label.visible):
		return
	var area_text := _area_display_name()
	if area_text == "" or area_text == _area_name:
		return
	_area_name = area_text
	area_label.text = _spaced_name(area_text)
	area_label.visible = true
	area_label.modulate.a = 0.0
	if _area_tween != null and _area_tween.is_valid():
		_area_tween.kill()
	_area_tween = create_tween()
	_area_tween.tween_property(area_label, "modulate:a", 1.0, 0.25)
	_area_tween.tween_interval(1.1)
	_area_tween.tween_property(area_label, "modulate:a", 0.0, 0.55)
	_area_tween.tween_callback(func() -> void: area_label.visible = false)


func _build_dialog() -> void:
	dialog_panel = Panel.new()
	dialog_panel.name = "DialogPanel"
	dialog_panel.position = Vector2(80, 216)
	dialog_panel.size = Vector2(320, 43)
	dialog_panel.z_index = 40
	dialog_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	dialog_panel.add_theme_stylebox_override("panel", _style(Color(0.035, 0.028, 0.022, 0.98), Color(0.72, 0.53, 0.25), 3))
	dialog_panel.visible = false
	root.add_child(dialog_panel)
	dialog_title = _label("", 7, Color(1.0, 0.76, 0.36))
	dialog_title.name = "DialogTitle"
	dialog_title.position = Vector2(8, 4)
	dialog_title.size = Vector2(257, 10)
	dialog_panel.add_child(dialog_title)
	dialog_body = _label("", 6, Color(0.94, 0.9, 0.82))
	dialog_body.name = "DialogBody"
	dialog_body.position = Vector2(8, 15)
	dialog_body.size = Vector2(257, 25)
	dialog_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_panel.add_child(dialog_body)
	dialog_button = _button("继续", 6)
	dialog_button.name = "DialogContinue"
	dialog_button.position = Vector2(273, 8)
	dialog_button.size = Vector2(42, 31)
	dialog_button.custom_minimum_size = Vector2(42, 12)
	dialog_button.pressed.connect(close_dialog)
	dialog_panel.add_child(dialog_button)


func _build_profession_select() -> void:
	select_overlay = Control.new()
	select_overlay.name = "ProfessionSelect"
	select_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	select_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	select_overlay.visible = false
	root.add_child(select_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.012, 0.01, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	select_overlay.add_child(dim)
	var title := _label("选择你的职业", 15, Color(1.0, 0.82, 0.46))
	title.position = Vector2(35, 24)
	title.size = Vector2(410, 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	select_overlay.add_child(title)
	var subtitle := _label("职业决定初始生命、防御、武器与战斗方式", 7, Color(0.78, 0.72, 0.62))
	subtitle.position = Vector2(35, 48)
	subtitle.size = Vector2(410, 12)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	select_overlay.add_child(subtitle)
	select_cards = HBoxContainer.new()
	select_cards.name = "SelectCards"
	select_cards.position = Vector2(31, 70)
	select_cards.size = Vector2(418, CLASS_CARD_HEIGHT)
	select_cards.add_theme_constant_override("separation", 9)
	select_overlay.add_child(select_cards)
	for card_data in PROFESSION_CARDS:
		var card := Panel.new()
		card.name = "Card%d" % select_cards.get_child_count()
		card.custom_minimum_size = Vector2(133, CLASS_CARD_HEIGHT)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.gui_input.connect(_on_card_gui_input.bind(str(card_data["id"])))
		select_cards.add_child(card)
		var name_label := _label(str(card_data["name"]), 10, card_data["color"])
		name_label.name = "Name"
		name_label.position = Vector2(6, 2)
		name_label.size = Vector2(120, 16)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(name_label)
		var body := _label(_profession_card_body(card_data), 6, Color(0.9, 0.86, 0.77))
		body.name = "Body"
		body.position = Vector2(8, 20)
		body.size = Vector2(117, 62)
		body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(body)
		_add_card_model(card, str(card_data["id"]))
		card.set_meta("base_color", card_data["color"])
		_refresh_card_style(card, false)
	select_confirm = _button("确认职业", 8)
	select_confirm.name = "ConfirmProfession"
	select_confirm.position = Vector2(183, 215)
	select_confirm.size = Vector2(114, 23)
	select_confirm.custom_minimum_size = Vector2(114, 23)
	select_confirm.pressed.connect(_confirm_profession)
	select_overlay.add_child(select_confirm)
	var cancel := _button("暂不选择", 7)
	cancel.name = "Cancel"
	cancel.position = Vector2(183, 244)
	cancel.size = Vector2(114, 18)
	cancel.custom_minimum_size = Vector2(114, 18)
	cancel.pressed.connect(_cancel_profession)
	select_overlay.add_child(cancel)


func _profession_card_body(card_data: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append(str(card_data["role"]))
	lines.append("生命 %d  防御 %d" % [int(card_data["health"]), int(card_data["defense"])])
	var weapon_item := str(card_data.get("weapon_item", ""))
	var weapon_name := str(Global.ITEM_NAMES.get(weapon_item, "")) if not weapon_item.is_empty() else ""
	if not weapon_name.is_empty():
		lines.append("武器：" + weapon_name)
	var skill_ids := SkillCatalog.initial_skills(str(card_data["id"]))
	if not skill_ids.is_empty():
		var skill_parts: Array[String] = []
		for i in skill_ids.size():
			var key_text := Settings.binding_text("skill_%d" % (i + 1))
			skill_parts.append("%s %s" % [key_text, SkillCatalog.skill_name(skill_ids[i])])
		lines.append("  ".join(skill_parts))
	return "\n".join(lines)


func _add_card_model(card: Panel, profession_id: String) -> void:
	var source: Texture2D = CLASS_MODEL_TEXTURES.get(profession_id, null)
	if source == null:
		return
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = Rect2(0, 0, 48, 48)
	var model := TextureRect.new()
	model.name = "Model"
	model.texture = atlas
	model.position = CLASS_CARD_MODEL_POSITION
	model.size = CLASS_CARD_MODEL_SIZE
	model.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	model.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	model.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	model.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(model)


func _sync_profession_cards_text() -> void:
	if select_cards == null:
		return
	for i in mini(select_cards.get_child_count(), PROFESSION_CARDS.size()):
		var card := select_cards.get_child(i) as Panel
		if card == null:
			continue
		var card_data: Dictionary = PROFESSION_CARDS[i]
		var name_label := card.get_node_or_null("Name") as Label
		if name_label != null:
			name_label.text = str(card_data["name"])
			name_label.add_theme_color_override("font_color", card_data["color"])
		var body := card.get_node_or_null("Body") as Label
		if body != null:
			body.text = _profession_card_body(card_data)
		if card.get_node_or_null("Model") == null:
			_add_card_model(card, str(card_data["id"]))


func _build_character() -> void:
	character_ui = CHARACTER_UI_SCENE.instantiate()
	character_ui.name = "CharacterUI"
	root.add_child(character_ui)
	character_ui.closed.connect(_on_character_closed)


func _build_death() -> void:
	death_overlay = DEATH_OVERLAY_SCENE.instantiate() as Control
	if death_overlay == null:
		return
	death_overlay.name = "DeathOverlay"
	add_child(death_overlay)
	death_overlay.move_to_front()
	death_overlay.connect("revive_requested", _on_revive_pressed)


func show_center_tip(title: String, body: String, duration: float = 4.2) -> void:
	var text := body if title.is_empty() else "%s：%s" % [title, body]
	_center_tip_text = text.strip_edges()
	_center_tip_until = Time.get_ticks_msec() / 1000.0 + maxf(duration, 0.5)
	_refresh_objective_tip()


func set_objective(text: String) -> void:
	objective_label.text = "◆ " + text
	objective_label.modulate = Color(1.45, 1.15, 0.72)
	var tween := create_tween()
	tween.tween_property(objective_label, "modulate", Color.WHITE, 0.35)


func show_tutorial(text: String) -> void:
	_tutorial_text = text.strip_edges()
	_refresh_objective_tip()


func show_interaction(text: String) -> void:
	if dialog_active:
		return
	interaction_label.text = text
	interaction_label.visible = not text.is_empty()


func clear_interaction() -> void:
	show_interaction("")


# 兼容旧交互组件的 HUD 接口。
func show_hint(text: String) -> void:
	show_interaction(text)


func hide_hint() -> void:
	clear_interaction()


func show_notice(text: String, duration: float = 2.4) -> void:
	_notice_generation += 1
	var generation := _notice_generation
	notice_label.text = text
	notice_panel.visible = true
	notice_panel.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(duration)
	tween.tween_property(notice_panel, "modulate:a", 0.0, 0.25)
	tween.tween_callback(func() -> void:
		if generation == _notice_generation:
			notice_panel.visible = false
	)


func show_map_title(title: String, duration: float = 2.4) -> void:
	_map_title_active = true
	_map_title_token += 1
	var token := _map_title_token
	_queued_banner = {}
	_start_banner(title, "", duration)
	get_tree().create_timer(duration + 0.65).timeout.connect(_on_map_title_timeout.bind(token))


func _on_map_title_timeout(token: int) -> void:
	if not is_inside_tree() or token != _map_title_token:
		return
	_map_title_active = false
	if not _queued_banner.is_empty():
		var queued: Dictionary = _queued_banner
		_queued_banner = {}
		_start_banner(str(queued.get("title", "")), str(queued.get("subtitle", "")), float(queued.get("duration", 2.4)))


func show_banner(title: String, subtitle: String = "", duration: float = 2.4) -> void:
	if _map_title_active:
		_queued_banner = {"title": title, "subtitle": subtitle, "duration": duration}
		return
	_start_banner(title, subtitle, duration)


func _start_banner(title: String, subtitle: String, duration: float) -> void:
	if banner_label == null:
		return
	if banner_label.visible and banner_label.text == title and banner_subtitle.text == subtitle:
		return
	if area_label != null:
		area_label.visible = false
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	# 旧横幅先淡出，再换文字淡入，快速来回切换时不会让两段动画抢同一组文字。
	_banner_tween = create_tween()
	if banner_label.visible and banner_label.modulate.a > 0.01:
		_banner_tween.tween_property(banner_label, "modulate:a", 0.0, 0.12)
		_banner_tween.parallel().tween_property(banner_subtitle, "modulate:a", 0.0, 0.12)
		_banner_tween.tween_callback(func() -> void:
			_apply_banner_text(title, subtitle)
		)
	else:
		_apply_banner_text(title, subtitle)
	_banner_tween.tween_property(banner_label, "modulate:a", 1.0, 0.25)
	_banner_tween.parallel().tween_property(banner_subtitle, "modulate:a", 1.0, 0.25)
	_banner_tween.tween_interval(duration)
	_banner_tween.tween_property(banner_label, "modulate:a", 0.0, 0.35)
	_banner_tween.parallel().tween_property(banner_subtitle, "modulate:a", 0.0, 0.35)
	_banner_tween.tween_callback(func() -> void:
		banner_label.visible = false
		banner_subtitle.visible = false
	)


func _apply_banner_text(title: String, subtitle: String) -> void:
	banner_label.text = title
	banner_subtitle.text = subtitle
	banner_label.visible = true
	banner_subtitle.visible = not subtitle.is_empty()
	banner_label.modulate.a = 0.0
	banner_subtitle.modulate.a = 0.0


func show_dialog(speaker: String, text: String) -> void:
	if death_open:
		return
	var clean := text.strip_edges()
	if clean.is_empty():
		return
	if dialog_active:
		if dialog_title.text == speaker and dialog_body.text == clean:
			return
		if not dialog_queue.is_empty():
			var last: Dictionary = dialog_queue[dialog_queue.size() - 1]
			if str(last.get("speaker", "")) == speaker and str(last.get("text", "")) == clean:
				return
		dialog_queue.append({"speaker": speaker, "text": clean})
		return
	_begin_dialog(speaker, clean)


func _begin_dialog(speaker: String, text: String) -> void:
	show_interaction("")
	if health_panel != null:
		health_panel.visible = false
	dialog_pages = _dialog_pages_for(text)
	dialog_page = 0
	dialog_title.text = speaker
	dialog_body.text = dialog_pages[0]
	dialog_panel.visible = true
	dialog_active = true
	_pause_tree_for_dialog()
	dialog_button.focus_mode = Control.FOCUS_ALL
	dialog_button.grab_focus()
	if player != null:
		player.call("set_input_locked", true)


func dialog_blocks_input() -> bool:
	return dialog_active or _dialog_consumed_frame == Engine.get_process_frames()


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


func close_dialog() -> void:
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
	if player != null and not select_active and not character_open and not death_open:
		player.call("set_input_locked", false)
	_resume_tree_after_dialog()
	dialog_finished.emit()


func _dialog_pages_for(text: String) -> Array[String]:
	var pages: Array[String] = []
	var remaining := text.replace("\n", " ").strip_edges()
	var max_chars := 100
	while remaining.length() > max_chars:
		var cut := -1
		for i in range(max_chars, maxi(max_chars - 36, 1), -1):
			if _is_dialog_break(remaining[i - 1]):
				cut = i
				break
		if cut <= 0:
			cut = max_chars
		pages.append(remaining.substr(0, cut).strip_edges())
		remaining = remaining.substr(cut).strip_edges()
	if not remaining.is_empty():
		pages.append(remaining)
	if pages.is_empty():
		pages.append("")
	return pages


func _is_dialog_break(ch: String) -> bool:
	return "。！？；…，、,.!?;:".contains(ch)


func open_profession_select(current_id: String = "", allow_cancel: bool = false) -> void:
	if death_open or dialog_active or profession_animation_running:
		return
	selected_profession = current_id
	allow_profession_cancel = allow_cancel
	select_active = true
	select_overlay.visible = true
	var cancel_button := select_overlay.get_node_or_null("Cancel") as Button
	if cancel_button != null:
		cancel_button.visible = allow_cancel
	select_confirm.disabled = selected_profession.is_empty()
	_refresh_profession_cards()
	if player != null:
		player.call("set_input_locked", true)


func _on_card_gui_input(event: InputEvent, profession_id: String) -> void:
	if not select_active:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		selected_profession = profession_id
		select_confirm.disabled = false
		_refresh_profession_cards()
		get_viewport().set_input_as_handled()


func _refresh_profession_cards() -> void:
	for i in mini(select_cards.get_child_count(), PROFESSION_CARDS.size()):
		var card := select_cards.get_child(i) as Panel
		var profession_id := str(PROFESSION_CARDS[i]["id"])
		_refresh_card_style(card, profession_id == selected_profession)


func _refresh_card_style(card: Panel, selected: bool) -> void:
	var accent: Color = card.get_meta("base_color", Color(0.72, 0.55, 0.28))
	var bg := Color(0.1, 0.075, 0.045, 0.98)
	var border := Color(0.34, 0.27, 0.18)
	if selected:
		bg = Color(0.22, 0.14, 0.055, 1.0)
		border = accent
	var style := _style(bg, border, 3)
	if selected:
		style.set_border_width_all(2)
	card.add_theme_stylebox_override("panel", style)


func _confirm_profession() -> void:
	if selected_profession.is_empty():
		return
	select_active = false
	select_overlay.visible = false
	profession_animation_running = false
	if player != null:
		player.call("set_input_locked", true)
	profession_selected.emit(selected_profession)
	# 有石碑视觉层时会先播放延长绑定动画并稍后回调 finish_profession_animation；
	# 没有动画的场景（旧序章广场等）保持原来的立即解锁行为。
	if not profession_animation_running:
		if player != null and not dialog_active and not character_open:
			player.call("set_input_locked", false)


func begin_profession_animation() -> void:
	profession_animation_running = true
	if player != null:
		player.call("set_input_locked", true)


func finish_profession_animation() -> void:
	if not profession_animation_running:
		return
	profession_animation_running = false
	profession_animation_finished.emit()
	if player != null and not dialog_active and not character_open and not select_active and not death_open:
		player.call("set_input_locked", false)


func is_profession_animation_running() -> bool:
	return profession_animation_running


func _cancel_profession() -> void:
	if not allow_profession_cancel:
		return
	select_active = false
	select_overlay.visible = false
	profession_animation_running = false
	if player != null and not dialog_active and not character_open:
		player.call("set_input_locked", false)


func open_character() -> void:
	if death_open or dialog_active or select_active or character_open or diary_open or crafting_open or profession_animation_running:
		return
	character_open = true
	if player != null:
		player.call("set_input_locked", true)
	character_ui.call("open", player)


func close_character() -> void:
	if not character_open:
		return
	character_ui.call("close")


func _on_character_closed() -> void:
	character_open = false
	if player != null and not dialog_active and not select_active:
		player.call("set_input_locked", false)


func refresh_quick_slots() -> void:
	# 物品快捷栏已移除；保留接口供旧场景调用。
	pass


func _refresh_weapon_bar() -> void:
	refresh_quick_slots()


func _refresh_stats() -> void:
	if player != null:
		_on_health_changed(int(player.get("health")), int(player.get("max_health")))


func show_channel(progress: float, text: String) -> void:
	_channel_text = "%s  %d%%" % [text, clampi(int(progress * 100.0), 0, 100)]
	_refresh_objective_tip()


func hide_channel() -> void:
	_channel_text = ""
	_refresh_objective_tip()


func _ensure_crafting_ui() -> void:
	if crafting_ui != null and is_instance_valid(crafting_ui):
		return
	crafting_ui = CRAFTING_UI_SCENE.instantiate()
	add_child(crafting_ui)
	crafting_ui.connect("closed", _on_crafting_closed)
	crafting_ui.visible = false


func open_crafting() -> void:
	if crafting_open or character_open or diary_open:
		return
	_ensure_crafting_ui()
	crafting_open = true
	hide_channel()
	crafting_ui.call("open")


func _on_crafting_closed() -> void:
	crafting_open = false


func _ensure_diary_ui() -> void:
	if diary_ui != null and is_instance_valid(diary_ui):
		return
	diary_ui = DIARY_UI_SCENE.instantiate()
	add_child(diary_ui)
	diary_ui.connect("closed", _on_diary_closed)
	diary_ui.visible = false


func open_diary() -> void:
	if character_open or crafting_open:
		return
	_ensure_diary_ui()
	diary_open = true
	diary_ui.call("open")


func open_note(title: String, body: String) -> void:
	if character_open or crafting_open:
		return
	_ensure_diary_ui()
	diary_open = true
	diary_ui.call("open_note", title, body)


func _on_diary_closed() -> void:
	diary_open = false

func set_attack_tint(enabled: bool) -> void:
	if enabled:
		var tint := ColorRect.new()
		tint.name = "RaidTint"
		tint.color = Color(0.45, 0.035, 0.015, 0.16)
		tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(tint)
		move_child(tint, 0)
		tint.create_tween().tween_property(tint, "color:a", 0.28, 1.0)
	else:
		var tint := get_node_or_null("RaidTint") as ColorRect
		if tint != null:
			var tween := tint.create_tween()
			tween.tween_property(tint, "color:a", 0.0, 0.8)
			tween.tween_callback(tint.queue_free)


func _on_health_changed(current: int, maximum: int) -> void:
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


func _death_checkpoint_name() -> String:
	if player == null:
		return "广场检查点"
	var spawn_pos: Vector2 = player.global_position
	var saved_spawn = player.get("spawn_position")
	if saved_spawn is Vector2:
		spawn_pos = saved_spawn
	for zone in get_tree().get_nodes_in_group("SafeZones"):
		if zone.has_method("contains_point") and bool(zone.call("contains_point", spawn_pos, 8.0)):
			var location := str(zone.get("location_name"))
			if not location.is_empty():
				return location
	return "广场检查点"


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
		death_overlay.call("show_death", _death_checkpoint_name())
	if player != null:
		player.call("set_input_locked", true)
	get_tree().paused = true


func _on_revive_pressed() -> void:
	get_tree().paused = false
	death_open = false
	if death_overlay != null:
		death_overlay.call("hide_death")
	if health_panel != null:
		health_panel.visible = true
	revive_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if profession_animation_running:
		return
	if event.is_action_pressed("pause") and select_active and allow_profession_cancel:
		_cancel_profession()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") and dialog_active:
		close_dialog()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("character_menu") and not death_open and not dialog_active and not select_active:
		if character_open:
			close_character()
		else:
			open_character()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") and character_open:
		close_character()
		get_viewport().set_input_as_handled()
