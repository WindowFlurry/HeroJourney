extends CanvasLayer

signal dialog_finished
signal profession_selected(profession: String)
signal revive_requested

const PROFESSION_CARDS := [
	{
		"id": "warrior",
		"name": "战士",
		"tag": "推荐新手",
		"color": Color(0.96, 0.62, 0.3),
		"body": "近战 / 承伤 / 击退\n生命 120  防御 3\n旧铁长剑\n右键：横斩",
	},
	{
		"id": "ranger",
		"name": "游侠",
		"tag": "机动",
		"color": Color(0.56, 0.88, 0.44),
		"body": "中距 / 机动 / 持续输出\n生命 95  防御 2\n猎弓\n右键：三连射",
	},
	{
		"id": "mage",
		"name": "法师",
		"tag": "爆发",
		"color": Color(0.55, 0.72, 1.0),
		"body": "远程 / 爆发 / 位移\n生命 85  防御 1\n见习法杖\n右键：蓄力火球",
	},
]
const CHARACTER_UI_SCENE: PackedScene = preload("res://scenes/prologue/character_ui.tscn")
const DIARY_UI_SCENE: PackedScene = preload("res://scenes/level/diary_ui.tscn")
const CRAFTING_UI_SCENE: PackedScene = preload("res://scenes/level/crafting_ui.tscn")
const HOTBAR_SLOT_SCRIPT: Script = preload("res://scenes/prologue/hotbar_slot.gd")

var player
var ui_font: SystemFont
var root: Control
var health_bar: ProgressBar
var health_text: Label
var profession_label: Label
var objective_panel: Panel
var objective_label: Label
var center_tip_panel: Panel
var center_tip_title: Label
var center_tip_body: Label
var _center_tip_tween: Tween
var interaction_label: Label
var tutorial_panel: Panel
var tutorial_label: Label
var notice_panel: Panel
var notice_label: Label
var quick_panel: Panel
var quick_slots: Array[Panel] = []
var quick_labels: Array[Label] = []
var quick_keys: Array[Label] = []
var skill_panel: Panel
var skill_name_label: Label
var skill_key_label: Label
var skill_fill: ColorRect
var dialog_panel: Panel
var dialog_title: Label
var dialog_body: Label
var dialog_button: Button
var select_overlay: Control
var select_cards: HBoxContainer
var select_confirm: Button
var selected_profession := ""
var allow_profession_cancel := false
var character_ui: Control
var diary_ui: Control
var crafting_ui: Control
var death_overlay: Control
var banner_label: Label
var banner_subtitle: Label
var dialog_active := false
var dialog_pages: Array[String] = []
var dialog_page := 0
var dialog_queue: Array[Dictionary] = []
var _dialog_consumed_frame := -1
var select_active := false
var character_open := false
var diary_open := false
var crafting_open := false
var death_open := false
var _notice_generation := 0
var _refresh_clock := 0.0


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("HUD")
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	if has_node("Root"):
		_bind_static_ui()
	else:
		_build()
	_build_center_tip()
	player = get_tree().get_first_node_in_group("Player")
	if player != null:
		player.health_changed.connect(_on_health_changed)
		player.died.connect(_on_player_died)
		_on_health_changed(player.health, player.max_health)
	if skill_panel != null:
		skill_panel.visible = Global.profession_skill_unlocked


func _bind_static_ui() -> void:
	root = get_node("Root")
	health_bar = root.find_child("HealthBar", true, false)
	health_text = root.find_child("HealthText", true, false)
	profession_label = root.find_child("Profession", true, false)
	objective_panel = root.find_child("ObjectivePanel", true, false)
	objective_label = root.find_child("ObjectiveLabel", true, false)
	interaction_label = root.find_child("InteractionLabel", true, false)
	tutorial_panel = root.find_child("TutorialPanel", true, false)
	tutorial_label = root.find_child("TutorialLabel", true, false)
	notice_panel = root.find_child("NoticePanel", true, false)
	notice_label = root.find_child("NoticeLabel", true, false)
	quick_panel = root.find_child("QuickPanel", true, false)
	for i in 4:
		var slot := root.find_child("QuickSlot%d" % i, true, false)
		quick_slots.append(slot)
		quick_labels.append(slot.get_node("Text"))
		quick_keys.append(slot.get_node("Key"))
		_connect_once(slot, "item_dropped", _on_hotbar_drop)
	skill_panel = root.find_child("SkillPanel", true, false)
	skill_name_label = root.find_child("SkillName", true, false)
	skill_key_label = root.find_child("SkillKey", true, false)
	skill_fill = root.find_child("SkillFill", true, false)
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
	death_overlay = root.find_child("DeathOverlay", true, false)
	_connect_once(dialog_button, "pressed", close_dialog)
	_connect_once(select_confirm, "pressed", _confirm_profession)
	_connect_once(select_overlay.get_node("Cancel"), "pressed", _cancel_profession)
	_connect_once(character_ui, "closed", _on_character_closed)
	_connect_once(death_overlay.get_node("ReviveButton"), "pressed", _on_revive_pressed)
	for card in select_cards.get_children():
		_connect_once(card, "gui_input", _on_card_gui_input.bind(str(PROFESSION_CARDS[card.get_index()]["id"])))


func _connect_once(source: Object, signal_name: StringName, target: Callable) -> void:
	if not source.is_connected(signal_name, target):
		source.connect(signal_name, target)


func _process(delta: float) -> void:
	_refresh_clock -= delta
	if _refresh_clock > 0.0:
		return
	_refresh_clock = 0.12
	if player == null:
		player = get_tree().get_first_node_in_group("Player")
	if player == null:
		return
	_refresh_skill()
	refresh_quick_slots()
	if profession_label != null:
		profession_label.text = str(player.call("get_profession_name"))


func _style(bg: Color, border: Color, radius: int = 3) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style


func _label(text: String, size: int, color: Color = Color(0.94, 0.9, 0.82)) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", ui_font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.06, 0.035, 0.02, 0.95))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String, size: int = 7) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", ui_font)
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", Color(0.96, 0.9, 0.76))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.82, 0.38))
	button.add_theme_stylebox_override("normal", _style(Color(0.09, 0.07, 0.045, 0.98), Color(0.55, 0.42, 0.23)))
	button.add_theme_stylebox_override("hover", _style(Color(0.18, 0.12, 0.055, 1.0), Color(1.0, 0.72, 0.28)))
	button.add_theme_stylebox_override("pressed", _style(Color(0.26, 0.16, 0.06, 1.0), Color(1.0, 0.8, 0.34)))
	return button


func _build() -> void:
	root = Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_health()
	_build_objective()
	_build_prompts()
	_build_quickbar()
	_build_skill()
	_build_banner()
	_build_dialog()
	_build_profession_select()
	_build_character()
	_build_death()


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
	objective_panel.position = Vector2(92, 6)
	objective_panel.size = Vector2(296, 23)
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

	tutorial_panel = Panel.new()
	tutorial_panel.name = "TutorialPanel"
	tutorial_panel.position = Vector2(74, 218)
	tutorial_panel.size = Vector2(332, 16)
	tutorial_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tutorial_panel.add_theme_stylebox_override("panel", _style(Color(0.04, 0.03, 0.025, 0.35), Color(0.72, 0.56, 0.3, 0.45)))
	tutorial_panel.visible = false
	root.add_child(tutorial_panel)
	tutorial_label = _label("", 6, Color(0.96, 0.9, 0.74))
	tutorial_label.name = "TutorialLabel"
	tutorial_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tutorial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tutorial_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tutorial_panel.add_child(tutorial_label)

	notice_panel = Panel.new()
	notice_panel.name = "NoticePanel"
	notice_panel.position = Vector2(110, 51)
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


func _build_quickbar() -> void:
	quick_panel = Panel.new()
	quick_panel.name = "QuickPanel"
	quick_panel.position = Vector2(185, 232)
	quick_panel.size = Vector2(110, 27)
	quick_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quick_panel.add_theme_stylebox_override("panel", _style(Color(0.04, 0.03, 0.025, 0.88), Color(0.55, 0.43, 0.26)))
	root.add_child(quick_panel)

	var row := HBoxContainer.new()
	row.name = "QuickRow"
	row.position = Vector2(4, 3)
	row.size = Vector2(102, 21)
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quick_panel.add_child(row)
	for i in Global.HOTBAR_SIZE:
		var slot := Panel.new()
		slot.name = "QuickSlot%d" % i
		slot.custom_minimum_size = Vector2(23, 21)
		slot.set_script(HOTBAR_SLOT_SCRIPT)
		slot.call("setup", i)
		slot.connect("item_dropped", _on_hotbar_drop)
		slot.add_theme_stylebox_override("panel", _style(Color(0.08, 0.06, 0.04, 0.9), Color(0.32, 0.25, 0.16), 2))
		row.add_child(slot)
		var text := _label("", 5, Color(0.94, 0.88, 0.75))
		text.name = "Text"
		text.position = Vector2(1, 3)
		text.size = Vector2(21, 14)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slot.add_child(text)
		var key := _label("", 4, Color(1.0, 0.82, 0.46))
		key.name = "Key"
		key.position = Vector2(1, 0)
		key.size = Vector2(20, 7)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		slot.add_child(key)
		quick_slots.append(slot)
		quick_labels.append(text)
		quick_keys.append(key)


func _build_skill() -> void:
	skill_panel = Panel.new()
	skill_panel.name = "SkillPanel"
	skill_panel.position = Vector2(385, 229)
	skill_panel.size = Vector2(84, 31)
	skill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skill_panel.add_theme_stylebox_override("panel", _style(Color(0.04, 0.03, 0.025, 0.9), Color(0.58, 0.45, 0.25)))
	root.add_child(skill_panel)
	skill_name_label = _label("职业技能", 6, Color(1.0, 0.88, 0.6))
	skill_name_label.name = "SkillName"
	skill_name_label.position = Vector2(4, 2)
	skill_name_label.size = Vector2(76, 10)
	skill_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skill_panel.add_child(skill_name_label)
	skill_key_label = _label("", 5, Color(0.88, 0.8, 0.65))
	skill_key_label.name = "SkillKey"
	skill_key_label.position = Vector2(4, 12)
	skill_key_label.size = Vector2(76, 8)
	skill_key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skill_panel.add_child(skill_key_label)
	skill_fill = ColorRect.new()
	skill_fill.name = "SkillFill"
	skill_fill.color = Color(0.78, 0.46, 0.16, 0.92)
	skill_fill.position = Vector2(3, 29)
	skill_fill.size = Vector2(78, 1.5)
	skill_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skill_panel.add_child(skill_fill)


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
	select_cards.size = Vector2(418, 132)
	select_cards.add_theme_constant_override("separation", 9)
	select_overlay.add_child(select_cards)
	for card_data in PROFESSION_CARDS:
		var card := Panel.new()
		card.name = "Card%d" % select_cards.get_child_count()
		card.custom_minimum_size = Vector2(133, 128)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.gui_input.connect(_on_card_gui_input.bind(str(card_data["id"])))
		select_cards.add_child(card)
		var name_label := _label(str(card_data["name"]), 10, card_data["color"])
		name_label.position = Vector2(6, 5)
		name_label.size = Vector2(120, 14)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(name_label)
		var tag := _label(str(card_data["tag"]), 5, Color(0.2, 0.12, 0.04))
		tag.position = Vector2(43, 20)
		tag.size = Vector2(48, 9)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(tag)
		var body := _label(str(card_data["body"]), 6, Color(0.9, 0.86, 0.77))
		body.position = Vector2(8, 34)
		body.size = Vector2(117, 86)
		body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(body)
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


func _build_character() -> void:
	character_ui = CHARACTER_UI_SCENE.instantiate()
	character_ui.name = "CharacterUI"
	root.add_child(character_ui)
	character_ui.closed.connect(_on_character_closed)


func _build_death() -> void:
	death_overlay = Control.new()
	death_overlay.name = "DeathOverlay"
	death_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	death_overlay.visible = false
	root.add_child(death_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.008, 0.006, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_overlay.add_child(dim)
	var title := _label("你倒下了", 20, Color(0.9, 0.28, 0.18))
	title.position = Vector2(90, 93)
	title.size = Vector2(300, 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_overlay.add_child(title)
	var hint := _label("在广场检查点复活，职业与物品不会丢失", 7, Color(0.9, 0.82, 0.7))
	hint.position = Vector2(90, 128)
	hint.size = Vector2(300, 15)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_overlay.add_child(hint)
	var revive := _button("在检查点复活", 8)
	revive.name = "ReviveButton"
	revive.position = Vector2(185, 154)
	revive.size = Vector2(110, 23)
	revive.pressed.connect(_on_revive_pressed)
	death_overlay.add_child(revive)


func _build_center_tip() -> void:
	center_tip_panel = Panel.new()
	center_tip_panel.name = "CenterTip"
	center_tip_panel.position = Vector2(60, 108)
	center_tip_panel.size = Vector2(360, 64)
	center_tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_tip_panel.z_index = 18
	center_tip_panel.add_theme_stylebox_override("panel", _style(Color(0.035, 0.03, 0.025, 0.35), Color(0.82, 0.62, 0.3, 0.45), 3))
	center_tip_panel.visible = false
	root.add_child(center_tip_panel)
	center_tip_title = _label("", 9, Color(1.0, 0.84, 0.48))
	center_tip_title.position = Vector2(0, 6)
	center_tip_title.size = Vector2(360, 16)
	center_tip_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_tip_panel.add_child(center_tip_title)
	center_tip_body = _label("", 7, Color(0.95, 0.9, 0.8))
	center_tip_body.position = Vector2(14, 23)
	center_tip_body.size = Vector2(332, 34)
	center_tip_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_tip_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	center_tip_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center_tip_panel.add_child(center_tip_body)


func show_center_tip(title: String, body: String, duration: float = 4.2) -> void:
	if center_tip_panel == null:
		return
	if center_tip_panel.visible and center_tip_title.text == title and center_tip_body.text == body:
		return
	if _center_tip_tween != null and _center_tip_tween.is_valid():
		_center_tip_tween.kill()
	center_tip_title.text = title
	center_tip_body.text = body
	center_tip_panel.visible = true
	center_tip_panel.modulate.a = 0.0
	_center_tip_tween = create_tween()
	_center_tip_tween.tween_property(center_tip_panel, "modulate:a", 1.0, 0.25)
	_center_tip_tween.tween_interval(maxf(duration, 0.5))
	_center_tip_tween.tween_property(center_tip_panel, "modulate:a", 0.0, 0.4)
	_center_tip_tween.tween_callback(func() -> void:
		if center_tip_panel != null:
			center_tip_panel.visible = false
	)


func set_objective(text: String) -> void:
	objective_label.text = "◆ " + text
	objective_label.modulate = Color(1.45, 1.15, 0.72)
	var tween := create_tween()
	tween.tween_property(objective_label, "modulate", Color.WHITE, 0.35)


func show_tutorial(text: String) -> void:
	tutorial_label.text = text
	tutorial_panel.visible = not text.is_empty()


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


func show_banner(title: String, subtitle: String = "", duration: float = 2.4) -> void:
	if banner_label.visible and banner_label.text == title and banner_subtitle.text == subtitle:
		return
	banner_label.text = title
	banner_subtitle.text = subtitle
	banner_label.visible = true
	banner_subtitle.visible = not subtitle.is_empty()
	banner_label.modulate.a = 0.0
	banner_subtitle.modulate.a = 0.0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(banner_label, "modulate:a", 1.0, 0.35)
	tween.tween_property(banner_subtitle, "modulate:a", 1.0, 0.35)
	tween.chain().tween_interval(duration)
	tween.chain().tween_property(banner_label, "modulate:a", 0.0, 0.45)
	tween.parallel().tween_property(banner_subtitle, "modulate:a", 0.0, 0.45)
	tween.chain().tween_callback(func() -> void:
		banner_label.visible = false
		banner_subtitle.visible = false
	)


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
	if center_tip_panel != null:
		center_tip_panel.visible = false
		if _center_tip_tween != null and _center_tip_tween.is_valid():
			_center_tip_tween.kill()
	dialog_pages = _dialog_pages_for(text)
	dialog_page = 0
	dialog_title.text = speaker
	dialog_body.text = dialog_pages[0]
	dialog_panel.visible = true
	dialog_active = true
	dialog_button.focus_mode = Control.FOCUS_ALL
	dialog_button.grab_focus()
	if player != null:
		player.call("set_input_locked", true)


func dialog_blocks_input() -> bool:
	return dialog_active or _dialog_consumed_frame == Engine.get_process_frames()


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
	if player != null and not select_active and not character_open and not death_open:
		player.call("set_input_locked", false)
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
	if death_open or dialog_active:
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
	if player != null and not dialog_active and not character_open:
		player.call("set_input_locked", false)
	profession_selected.emit(selected_profession)


func _cancel_profession() -> void:
	if not allow_profession_cancel:
		return
	select_active = false
	select_overlay.visible = false
	if player != null and not dialog_active and not character_open:
		player.call("set_input_locked", false)


func open_character() -> void:
	if death_open or dialog_active or select_active or character_open or diary_open or crafting_open:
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
	if player == null or quick_slots.is_empty():
		return
	var key_actions := ["weapon_1", "weapon_2", "weapon_3", "weapon_4"]
	var selected := int(player.get("selected_quick_slot"))
	for i in quick_slots.size():
		var item_id := Global.hotbar[i]
		var count := int(Global.hotbar_counts[i])
		var item_name := str(Global.ITEM_NAMES.get(item_id, item_id))
		quick_slots[i].call("set_item", item_id if count > 0 else "")
		quick_labels[i].text = _short_item_name(item_name) if count > 0 else "—"
		if count > 1:
			quick_labels[i].text += "\n%d" % count
		quick_keys[i].text = Settings.binding_text(str(key_actions[i]))
		var active := i == selected
		var accent := Color(1.0, 0.72, 0.3) if active else Color(0.32, 0.25, 0.16)
		var bg := Color(0.18, 0.11, 0.04, 0.98) if active else Color(0.08, 0.06, 0.04, 0.9)
		quick_slots[i].add_theme_stylebox_override("panel", _style(bg, accent, 2))


func _refresh_weapon_bar() -> void:
	refresh_quick_slots()


func _refresh_stats() -> void:
	if player != null:
		_on_health_changed(int(player.get("health")), int(player.get("max_health")))
		_refresh_skill()


func show_channel(progress: float, text: String) -> void:
	if tutorial_panel == null or tutorial_label == null:
		return
	tutorial_label.text = "%s  %d%%" % [text, clampi(int(progress * 100.0), 0, 100)]
	tutorial_panel.visible = true


func hide_channel() -> void:
	if tutorial_panel != null:
		tutorial_panel.visible = false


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


func _short_item_name(value: String) -> String:
	return value if value.length() <= 3 else value.substr(0, 3)


func _on_hotbar_drop(target_index: int, drag_data: Dictionary) -> void:
	Global.move_item_to_hotbar(target_index, drag_data)


func _refresh_skill() -> void:
	if player == null or skill_panel == null:
		return
	skill_panel.visible = Global.profession_skill_unlocked
	if not Global.profession_skill_unlocked:
		return
	skill_name_label.text = str(player.call("get_skill_name"))
	skill_key_label.text = "[%s] 职业技能" % Settings.binding_text("dash")
	var cooldown := float(player.get("dash_cd_timer"))
	var total := maxf(float(player.call("get_skill_cooldown")), 0.01)
	skill_fill.size.x = 78.0 * clampf(1.0 - cooldown / total, 0.0, 1.0)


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


func _on_player_died() -> void:
	if death_open:
		return
	if dialog_active:
		dialog_active = false
		dialog_panel.visible = false
		dialog_queue.clear()
	death_open = true
	death_overlay.visible = true
	if player != null:
		player.call("set_input_locked", true)
	get_tree().paused = true


func _on_revive_pressed() -> void:
	get_tree().paused = false
	death_open = false
	death_overlay.visible = false
	revive_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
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

