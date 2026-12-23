extends Control

signal closed

const PLAYER_TEXTURE: Texture2D = preload("res://graphics/characters/player_animations.png")
const INVENTORY_SLOT_SCRIPT: Script = preload("res://scenes/prologue/inventory_slot.gd")
const HOTBAR_SLOT_SCRIPT: Script = preload("res://scenes/prologue/hotbar_slot.gd")
const EQUIPMENT_SLOT_SCRIPT: Script = preload("res://scenes/prologue/equipment_slot.gd")
const TAB_INVENTORY := "inventory"
const TAB_SKILLS := "skills"
const SKILL_ICON_DIR := "res://graphics/ui/skill_icons/"
const SKILL_KEY_ACTIONS := ["skill_1", "skill_2", "skill_3", "skill_4"]

var player
var font: SystemFont
var current_tab := TAB_INVENTORY
var selected_slot := 0
var inventory_page: Control
var skills_page: Control
var inventory_tab: Button
var skills_tab: Button
var character_name: Label
var character_stats: Label
var weapon_summary_label: Label
var equipment_values := {}
var equipment_slots := {}
var item_bar_slots: Array[Panel] = []
var item_bar_text: Array[Label] = []
var bag_slots: Array[Panel] = []
var bag_labels: Array[Label] = []
var skills_heading: Label
var skill_detail_title: Label
var skill_detail_type: Label
var skill_detail_body: Label
var skill_clear_button: Button
var skill_library_button: Button
var slot_buttons: Array[Button] = []
var skill_cells: Dictionary = {}
var skill_cell_order: Array[String] = []
var skill_board_built := false
var _grid_profession := ""
var _icon_cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	if has_node("Frame"):
		_bind_static_ui()
	else:
		_build()
	var frame := get_node_or_null("Frame")
	if frame is Control:
		UISkin.apply_panel(frame, "frame")
	var close_button := get_node_or_null("Close")
	if close_button is Button:
		UISkin.apply_button(close_button, 7, true)
	_hide_inventory_page()
	_setup_skill_board()
	Global.inventory_changed.connect(_on_inventory_changed)
	if not Global.skill_state_changed.is_connected(_on_skill_state_changed):
		Global.skill_state_changed.connect(_on_skill_state_changed)


func _hide_inventory_page() -> void:
	if inventory_page != null:
		inventory_page.visible = false
	if inventory_tab != null:
		inventory_tab.visible = false
	if skills_tab != null:
		skills_tab.visible = false


func _setup_skill_board() -> void:
	if skills_page == null or skill_board_built:
		return
	for child in skills_page.get_children():
		child.queue_free()
	_build_skills_page(skills_page)



func _bind_static_ui() -> void:
	inventory_page = get_node("Frame/InventoryPage")
	skills_page = get_node("Frame/SkillsPage")
	inventory_tab = get_node("InventoryTab")
	skills_tab = get_node("SkillsTab")
	character_name = get_node("Frame/InventoryPage/PreviewPanel/CharacterName")
	character_stats = get_node("Frame/InventoryPage/PreviewPanel/CharacterStats")
	character_stats.add_theme_font_size_override("font_size", 5)
	for slot_id in ["helmet", "chest", "pants", "shoes"]:
		var slot := get_node("Frame/InventoryPage/Equipment_" + slot_id)
		equipment_slots[slot_id] = slot
		equipment_values[slot_id] = slot.get_node("Value")
		_connect_once(slot, "item_dropped", _on_equipment_drop)
	for i in 4:
		var slot := get_node("Frame/InventoryPage/ItemSlot%d" % i)
		item_bar_slots.append(slot)
		item_bar_text.append(slot.get_node("Text"))
		_connect_once(slot, "item_dropped", _on_hotbar_drop)
	for i in 16:
		var slot := get_node("Frame/InventoryPage/BagPanel/Grid/BagSlot%d" % i)
		bag_slots.append(slot)
		bag_labels.append(slot.get_node("Text"))
		_connect_once(slot, "item_returned", _on_item_returned)
	_connect_once(inventory_tab, "pressed", _set_tab.bind(TAB_INVENTORY))
	_connect_once(skills_tab, "pressed", _set_tab.bind(TAB_SKILLS))
	_connect_once(get_node("Close"), "pressed", close)


func _connect_once(source: Object, signal_name: StringName, target: Callable) -> void:
	if not source.is_connected(signal_name, target):
		source.connect(signal_name, target)

func open(player_node) -> void:
	player = player_node
	visible = true
	current_tab = TAB_SKILLS
	_hide_inventory_page()
	selected_slot = 0
	_refresh()
	if not slot_buttons.is_empty():
		slot_buttons[selected_slot].grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _style(bg: Color, border: Color, _radius: int = 3) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	return style


func _label(text: String, font_size: int, color: Color = Color(0.92, 0.88, 0.78)) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.01, 0.95))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String, font_size: int = 7) -> Button:
	var button := Button.new()
	button.text = text
	UISkin.apply_button(button, font_size, font_size >= 10)
	return button


func _panel(parent: Node, pos: Vector2, panel_size: Vector2, accent: Color = Color(0.48, 0.37, 0.2)) -> Panel:
	var panel := Panel.new()
	panel.position = pos
	panel.size = panel_size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _style(Color(0.045, 0.035, 0.025, 0.98), accent))
	parent.add_child(panel)
	return panel


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.015, 0.01, 0.008, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var frame := _panel(self, Vector2(26, 23), Vector2(416, 224), Color(0.76, 0.56, 0.26))
	frame.name = "Frame"
	UISkin.apply_panel(frame, "frame")

	inventory_page = Control.new()
	inventory_page.name = "InventoryPage"
	inventory_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inventory_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(inventory_page)
	_build_inventory_page(inventory_page)

	skills_page = Control.new()
	skills_page.name = "SkillsPage"
	skills_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	skills_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(skills_page)
	_build_skills_page(skills_page)

	inventory_tab = _button("背包", 6)
	inventory_tab.name = "InventoryTab"
	inventory_tab.position = Vector2(439, 51)
	inventory_tab.size = Vector2(32, 24)
	inventory_tab.pressed.connect(_set_tab.bind(TAB_INVENTORY))
	add_child(inventory_tab)

	skills_tab = _button("技能", 6)
	skills_tab.name = "SkillsTab"
	skills_tab.position = Vector2(439, 79)
	skills_tab.size = Vector2(32, 24)
	skills_tab.pressed.connect(_set_tab.bind(TAB_SKILLS))
	add_child(skills_tab)

	var close_button := _button("×", 10)
	close_button.name = "Close"
	close_button.position = Vector2(417, 224)
	close_button.size = Vector2(20, 19)
	close_button.pressed.connect(close)
	add_child(close_button)


func _build_inventory_page(parent: Control) -> void:
	var equipment_names := ["头盔", "胸甲", "裤子", "鞋子"]
	var equipment_ids := ["helmet", "chest", "pants", "shoes"]
	for i in equipment_names.size():
		var slot := Panel.new()
		slot.name = "Equipment_" + equipment_ids[i]
		slot.position = Vector2(12, 12 + i * 48)
		slot.size = Vector2(48, 39)
		slot.set_script(EQUIPMENT_SLOT_SCRIPT)
		slot.call("setup", equipment_ids[i])
		slot.connect("item_dropped", _on_equipment_drop)
		slot.add_theme_stylebox_override("panel", _style(Color(0.035, 0.028, 0.022, 0.95), Color(0.38, 0.3, 0.18), 2))
		parent.add_child(slot)
		var name_label := _label(equipment_names[i], 6, Color(0.76, 0.67, 0.53))
		name_label.name = "Name"
		name_label.position = Vector2(4, 2)
		slot.add_child(name_label)
		var value_label := _label("空", 5, Color(0.48, 0.45, 0.4))
		value_label.name = "Value"
		value_label.position = Vector2(3, 18)
		value_label.size = Vector2(42, 17)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slot.add_child(value_label)
		equipment_values[equipment_ids[i]] = value_label
		equipment_slots[equipment_ids[i]] = slot

	var preview_panel := _panel(parent, Vector2(68, 12), Vector2(150, 158), Color(0.56, 0.42, 0.2))
	preview_panel.name = "PreviewPanel"
	var atlas := AtlasTexture.new()
	atlas.atlas = PLAYER_TEXTURE
	atlas.region = Rect2(0, 0, 48, 48)
	var preview := TextureRect.new()
	preview.name = "Preview"
	preview.texture = atlas
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.position = Vector2(18, 10)
	preview.size = Vector2(114, 104)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_panel.add_child(preview)
	character_name = _label("见习冒险者", 8, Color(1.0, 0.82, 0.46))
	character_name.name = "CharacterName"
	character_name.position = Vector2(5, 114)
	character_name.size = Vector2(140, 12)
	character_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_panel.add_child(character_name)
	character_stats = _label("", 6, Color(0.82, 0.77, 0.67))
	character_stats.name = "CharacterStats"
	character_stats.position = Vector2(5, 128)
	character_stats.size = Vector2(140, 38)
	character_stats.add_theme_font_size_override("font_size", 5)
	character_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	character_stats.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	character_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_panel.add_child(character_stats)

	var item_label := _label("物品栏", 5, Color(0.7, 0.62, 0.5))
	item_label.position = Vector2(118, 178)
	item_label.size = Vector2(50, 10)
	item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(item_label)
	for i in 4:
		var slot := Panel.new()
		slot.name = "ItemSlot%d" % i
		slot.position = Vector2(72 + i * 36, 188)
		slot.size = Vector2(30, 23)
		slot.set_script(HOTBAR_SLOT_SCRIPT)
		slot.call("setup", i)
		slot.add_theme_stylebox_override("panel", _style(Color(0.035, 0.028, 0.022, 0.95), Color(0.35, 0.28, 0.17), 2))
		slot.connect("item_dropped", _on_hotbar_drop)
		parent.add_child(slot)
		var label := _label("", 5, Color(0.9, 0.85, 0.75))
		label.name = "Text"
		label.position = Vector2(2, 1)
		label.size = Vector2(26, 20)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slot.add_child(label)
		item_bar_slots.append(slot)
		item_bar_text.append(label)

	var bag_panel := _panel(parent, Vector2(226, 11), Vector2(180, 202), Color(0.48, 0.36, 0.2))
	bag_panel.name = "BagPanel"
	var bag_title := _label("背包  ·  16 格", 6, Color(0.82, 0.72, 0.54))
	bag_title.position = Vector2(8, 2)
	bag_title.size = Vector2(164, 10)
	bag_panel.add_child(bag_title)
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.position = Vector2(10, 17)
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bag_panel.add_child(grid)
	for i in 16:
		var slot := Panel.new()
		slot.name = "BagSlot%d" % i
		slot.custom_minimum_size = Vector2(35, 36)
		slot.set_script(INVENTORY_SLOT_SCRIPT)
		slot.call("setup", "")
		slot.connect("item_returned", _on_item_returned)
		slot.add_theme_stylebox_override("panel", _style(Color(0.035, 0.028, 0.022, 0.95), Color(0.26, 0.22, 0.16), 2))
		grid.add_child(slot)
		var label := _label("", 5, Color(0.88, 0.82, 0.7))
		label.name = "Text"
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		label.offset_left = 2
		label.offset_top = 2
		label.offset_right = -2
		label.offset_bottom = -2
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slot.add_child(label)
		bag_slots.append(slot)
		bag_labels.append(label)


func _build_skills_page(parent: Control) -> void:
	skill_board_built = true
	skills_heading = _label("", 8, UISkin.GOLD)
	skills_heading.position = Vector2(10, 0)
	skills_heading.size = Vector2(280, 16)
	skills_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	skills_heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(skills_heading)

	skill_library_button = _button("技能库", 5)
	skill_library_button.position = Vector2(300, 1)
	skill_library_button.size = Vector2(52, 14)
	skill_library_button.pressed.connect(_open_skill_library)
	parent.add_child(skill_library_button)

	skill_clear_button = _button("清空", 5)
	skill_clear_button.position = Vector2(356, 1)
	skill_clear_button.size = Vector2(44, 14)
	skill_clear_button.pressed.connect(_clear_selected_slot)
	parent.add_child(skill_clear_button)

	for i in 4:
		var button := _make_skill_button(Vector2(94, 38))
		button.name = "Slot%d" % i
		button.position = Vector2(14 + i * 98, 28)
		button.pressed.connect(_select_slot.bind(i))
		button.tooltip_text = "技能槽 %d（%s）" % [i + 1, Settings.binding_text(SKILL_KEY_ACTIONS[i])]
		var key := _label(Settings.binding_text(SKILL_KEY_ACTIONS[i]), 6, UISkin.GOLD)
		key.name = "Key"
		key.position = Vector2(4, 1)
		key.size = Vector2(22, 10)
		button.add_child(key)
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.position = Vector2(4, 12)
		icon.size = Vector2(20, 20)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.add_child(icon)
		var name_label := _label("空槽", 6, UISkin.TEXT)
		name_label.name = "Name"
		name_label.position = Vector2(27, 6)
		name_label.size = Vector2(64, 20)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		button.add_child(name_label)
		var foot := _label("", 5, UISkin.MUTED)
		foot.name = "Foot"
		foot.position = Vector2(27, 25)
		foot.size = Vector2(64, 10)
		foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_child(foot)
		parent.add_child(button)
		slot_buttons.append(button)

	_build_skill_grid(parent)

	var weapon_panel := Panel.new()
	weapon_panel.name = "WeaponPanel"
	weapon_panel.position = Vector2(7, 124)
	weapon_panel.size = Vector2(402, 48)
	weapon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UISkin.apply_panel(weapon_panel, "slim")
	parent.add_child(weapon_panel)
	weapon_summary_label = _label("", 6, UISkin.TEXT)
	weapon_summary_label.name = "WeaponSummary"
	weapon_summary_label.position = Vector2(9, 3)
	weapon_summary_label.size = Vector2(384, 42)
	weapon_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	weapon_summary_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	weapon_panel.add_child(weapon_summary_label)

	var detail := Panel.new()
	detail.name = "SkillDetail"
	detail.position = Vector2(7, 178)
	detail.size = Vector2(402, 40)
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UISkin.apply_panel(detail, "slim")
	parent.add_child(detail)
	skill_detail_title = _label("", 6, UISkin.GOLD)
	skill_detail_title.position = Vector2(9, 1)
	skill_detail_title.size = Vector2(384, 10)
	detail.add_child(skill_detail_title)
	skill_detail_type = _label("", 5, UISkin.MUTED)
	skill_detail_type.position = Vector2(9, 10)
	skill_detail_type.size = Vector2(384, 8)
	detail.add_child(skill_detail_type)
	skill_detail_body = _label("", 5, UISkin.TEXT)
	skill_detail_body.position = Vector2(9, 18)
	skill_detail_body.size = Vector2(384, 20)
	skill_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skill_detail_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detail.add_child(skill_detail_body)


func _build_skill_grid(parent: Control) -> void:
	for cell in skill_cells.values():
		if is_instance_valid(cell):
			cell.free()
	skill_cells.clear()
	skill_cell_order.clear()
	if player == null:
		_grid_profession = ""
		return
	var profession := str(player.get("profession"))
	_grid_profession = profession
	var ids := _profession_skill_ids()
	skill_cell_order = ids.duplicate()
	for index in ids.size():
		var skill_id := ids[index]
		var col := index % 7
		var row := floori(float(index) / 7.0)
		var data := SkillCatalog.get_skill(skill_id)
		var cell := _make_skill_button(Vector2(54, 50))
		cell.name = "Cell_" + skill_id
		cell.position = Vector2(11 + col * 57, 70 + row * 54)
		cell.pressed.connect(_assign_skill.bind(skill_id))
		cell.mouse_entered.connect(_show_skill_detail.bind(skill_id))
		cell.focus_entered.connect(_show_skill_detail.bind(skill_id))
		cell.tooltip_text = str(data.get("name", skill_id))
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.position = Vector2(17, 3)
		icon.size = Vector2(20, 20)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = _skill_icon(skill_id)
		cell.add_child(icon)
		var name_label := _label(str(data.get("name", skill_id)), 5, UISkin.TEXT)
		name_label.name = "Name"
		name_label.position = Vector2(2, 26)
		name_label.size = Vector2(50, 11)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cell.add_child(name_label)
		var type_label := _label("", 5, UISkin.MUTED)
		type_label.name = "Type"
		type_label.position = Vector2(2, 37)
		type_label.size = Vector2(50, 10)
		type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if str(data.get("type", "")) == "passive":
			type_label.text = "被动"
		else:
			type_label.text = "主动 · %.0f秒" % float(data.get("cooldown", 0.0))
		cell.add_child(type_label)
		var equipped := _label("◆", 5, UISkin.GOLD)
		equipped.name = "Equipped"
		equipped.position = Vector2(2, 1)
		equipped.size = Vector2(10, 9)
		equipped.visible = false
		cell.add_child(equipped)
		var lock := _label("锁", 5, UISkin.MUTED)
		lock.name = "Lock"
		lock.position = Vector2(41, 1)
		lock.size = Vector2(12, 9)
		lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lock.visible = false
		cell.add_child(lock)
		parent.add_child(cell)
		skill_cells[skill_id] = cell


func _make_skill_button(size_value: Vector2) -> Button:
	var button := Button.new()
	button.custom_minimum_size = size_value
	button.size = size_value
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_stylebox_override("normal", UISkin.slot_style(false, false))
	button.add_theme_stylebox_override("hover", UISkin.slot_style(true, false))
	button.add_theme_stylebox_override("pressed", UISkin.slot_style(true, false))
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.border_color = UISkin.GOLD
	focus.set_border_width_all(1)
	button.add_theme_stylebox_override("focus", focus)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return button


func _profession_skill_ids() -> Array[String]:
	var profession := str(player.get("profession")) if player != null else ""
	var ids: Array[String] = []
	ids.append_array(SkillCatalog.active_skills(profession))
	ids.append_array(SkillCatalog.passive_skills(profession))
	return ids


func _skill_icon(skill_id: String) -> Texture2D:
	if skill_id.is_empty():
		return null
	if _icon_cache.has(skill_id):
		return _icon_cache[skill_id]
	var path := SKILL_ICON_DIR + skill_id + ".png"
	var texture: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_icon_cache[skill_id] = texture
	return texture


func _select_slot(index: int) -> void:
	selected_slot = clampi(index, 0, 3)
	_refresh_skill_board()


func _assign_skill(skill_id: String) -> void:
	if player == null:
		return
	var profession := str(player.get("profession"))
	if not Global.has_learned_skill(skill_id, profession):
		_show_skill_notice("%s 尚未解锁" % str(SkillCatalog.get_skill(skill_id).get("name", skill_id)))
		return
	var runtime = player.get_node_or_null("SkillRuntime")
	if runtime == null or not bool(runtime.call("can_configure_skills")):
		_show_skill_notice("当前状态无法配置技能")
		return
	Global.set_skill_slot(profession, selected_slot, skill_id)
	_refresh_skill_board()
	_show_skill_detail(skill_id)


func _clear_selected_slot() -> void:
	if player == null:
		return
	var runtime = player.get_node_or_null("SkillRuntime")
	if runtime == null or not bool(runtime.call("can_configure_skills")):
		_show_skill_notice("当前状态无法配置技能")
		return
	Global.set_skill_slot(str(player.get("profession")), selected_slot, "")
	_refresh_skill_board()


func _show_skill_detail(skill_id: String) -> void:
	if skill_detail_title == null:
		return
	var data := SkillCatalog.get_skill(skill_id)
	if data.is_empty():
		_show_board_hint()
		return
	var active := str(data.get("type", "")) == "active"
	var tags: Array = data.get("tags", [])
	var extra := ""
	if active:
		extra = " · 法力 %d · 冷却 %.1f 秒" % [int(data.get("mana_cost", 0)), float(data.get("cooldown", 0.0))]
	if player != null and not Global.has_learned_skill(skill_id, str(player.get("profession"))):
		extra += " · 未解锁"
	skill_detail_title.text = str(data.get("name", skill_id))
	skill_detail_type.text = "%s · %s%s" % [
		"主动" if active else "被动",
		" / ".join(PackedStringArray(tags)),
		extra,
	]
	skill_detail_body.text = str(data.get("description", ""))


func _show_board_hint() -> void:
	if skill_detail_title == null:
		return
	skill_detail_title.text = "技能配置"
	skill_detail_type.text = "先点上方技能槽，再点下方技能图标"
	skill_detail_body.text = "亮色为已学会技能，灰色为未解锁。重复装配会自动从其他槽位移除。"


func _set_tab(tab: String) -> void:
	current_tab = tab
	_refresh()

func _show_skill_notice(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null and hud.has_method("show_notice"):
		hud.call("show_notice", text, 2.0)


func _open_skill_library() -> void:
	if player == null:
		return
	var library := (load("res://scenes/ui/skill_exchange.tscn") as PackedScene).instantiate() as Control
	library.z_index = 60
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null and is_instance_valid(hud):
		hud.add_child(library)
	else:
		add_child(library)
	library.call("open_library", player)


func _refresh() -> void:
	if player == null:
		return
	inventory_page.visible = current_tab == TAB_INVENTORY
	skills_page.visible = current_tab == TAB_SKILLS
	inventory_tab.add_theme_stylebox_override("normal", _tab_style(current_tab == TAB_INVENTORY))
	skills_tab.add_theme_stylebox_override("normal", _tab_style(current_tab == TAB_SKILLS))
	if current_tab == TAB_INVENTORY:
		_refresh_inventory()
	else:
		_refresh_skill_board()


func _refresh_skill_board() -> void:
	if player == null or not skill_board_built:
		return
	var profession := str(player.get("profession"))
	if _grid_profession != profession:
		_build_skill_grid(skills_page)
	if skills_heading != null:
		skills_heading.text = "%s · %s · 技能槽 4 / 4" % [
			str(player.call("get_profession_name")),
			QuestSystem.rank_name(),
		]
		skills_heading.add_theme_color_override("font_color", QuestSystem.rank_color())
	if weapon_summary_label != null:
		weapon_summary_label.text = _weapon_summary_header() + "\n" + _weapon_next_text()
	var slots: Array = Global.skill_slots.get(profession, ["", "", "", ""])
	for i in slot_buttons.size():
		var button: Button = slot_buttons[i]
		button.add_theme_stylebox_override("normal", UISkin.slot_style(i == selected_slot, false))
		var skill_id := str(slots[i]) if i < slots.size() else ""
		var icon := button.get_node("Icon") as TextureRect
		var name_label := button.get_node("Name") as Label
		var foot := button.get_node("Foot") as Label
		icon.texture = _skill_icon(skill_id)
		if skill_id.is_empty():
			name_label.text = "空槽"
			foot.text = "点击选择槽位"
		else:
			var data := SkillCatalog.get_skill(skill_id)
			name_label.text = str(data.get("name", skill_id))
			if str(data.get("type", "")) == "passive":
				foot.text = "被动"
			else:
				foot.text = "法力 %d · %.1f秒" % [
					int(data.get("mana_cost", 0)),
					float(data.get("cooldown", 0.0)),
				]
	for skill_id in skill_cell_order:
		var cell: Button = skill_cells[skill_id]
		var learned := Global.has_learned_skill(skill_id, profession)
		cell.modulate = Color.WHITE if learned else Color(0.52, 0.5, 0.46, 0.8)
		var lock := cell.get_node("Lock") as Label
		lock.visible = not learned
		var equipped := cell.get_node("Equipped") as Label
		equipped.visible = slots.has(skill_id)
	var selected_id := str(slots[selected_slot]) if selected_slot < slots.size() else ""
	if selected_id.is_empty():
		_show_board_hint()
	else:
		_show_skill_detail(selected_id)


func _on_skill_state_changed() -> void:
	if visible and current_tab == TAB_SKILLS:
		_refresh_skill_board()


func _tab_style(active: bool) -> StyleBox:
	return UISkin.slot_style(active, not active)


func _refresh_inventory() -> void:
	for slot_id in Global.EQUIPMENT_SLOTS:
		var item_id := str(Global.equipment[slot_id].get("id", ""))
		equipment_slots[slot_id].call("set_item", item_id)
		var label: Label = equipment_values[slot_id]
		label.text = _display_name(item_id) if not item_id.is_empty() else "空"
		label.add_theme_color_override("font_color", Color(0.82, 0.78, 0.69) if not item_id.is_empty() else Color(0.42, 0.4, 0.36))

	var preview := get_node_or_null("Frame/InventoryPage/PreviewPanel/Preview") as TextureRect
	if preview != null:
		var class_tex: Texture2D = null
		if player != null and player.has_method("get_class_model_texture"):
			class_tex = player.call("get_class_model_texture")
		var atlas := preview.texture as AtlasTexture
		if atlas == null:
			atlas = AtlasTexture.new()
			preview.texture = atlas
		atlas.atlas = class_tex if class_tex != null else PLAYER_TEXTURE
		atlas.region = Rect2(0, 0, 48, 48)
	var profession_name := str(player.call("get_profession_name"))
	var rank_name := QuestSystem.rank_name()
	character_name.text = profession_name if profession_name == rank_name else "%s  ·  %s" % [profession_name, rank_name]
	character_name.add_theme_color_override("font_color", QuestSystem.rank_color())
	character_stats.text = "%s\n%s\n生命 %d / %d  ·  防御 %d" % [
		_weapon_summary_header(),
		_weapon_next_text(),
		int(player.get("health")),
		int(player.get("max_health")),
		int(player.get("defense")),
	]
	var quick_items := [
		Global.hotbar[0],
		Global.hotbar[1],
		Global.hotbar[2],
		Global.hotbar[3],
	]
	for i in 4:
		var item_id := str(quick_items[i])
		var count := int(Global.hotbar_counts[i])
		item_bar_slots[i].call("set_item", item_id if count > 0 else "")
		item_bar_text[i].text = _short_name(_item_name(item_id)) if count > 0 else "—"
		if count > 1:
			item_bar_text[i].text += "\n%d" % count
		item_bar_text[i].add_theme_color_override("font_color", Color(0.92, 0.84, 0.65) if count > 0 else Color(0.38, 0.36, 0.32))

	var entries := []
	for item_id in Global.ITEM_NAMES:
		var count := int(Global.inventory.get(item_id, 0))
		if count > 0:
			entries.append({"id": item_id, "count": count})
	for i in 16:
		if i < entries.size():
			var entry: Dictionary = entries[i]
			var item_name := str(Global.ITEM_NAMES.get(entry["id"], entry["id"]))
			bag_slots[i].call("setup", str(entry["id"]))
			bag_labels[i].text = "%s\n×%d" % [_short_name(item_name), int(entry["count"])]
			bag_labels[i].add_theme_color_override("font_color", Color(0.92, 0.84, 0.68))
			bag_slots[i].add_theme_stylebox_override("panel", _style(Color(0.11, 0.075, 0.04, 0.98), Color(0.62, 0.45, 0.22), 2))
		else:
			bag_slots[i].call("setup", "")
			bag_labels[i].text = ""
			bag_slots[i].add_theme_stylebox_override("panel", _style(Color(0.035, 0.028, 0.022, 0.95), Color(0.26, 0.22, 0.16), 2))


func _weapon_summary_header() -> String:
	if player == null:
		return "誓火锻魂 未开启 · 武器：无"
	var item_id := str(player.call("get_equipped_weapon_item"))
	var tier := WeaponForge.get_tier(item_id)
	if WeaponForge.is_forged_item(item_id) and tier <= 0:
		tier = 1
	var stage_text := WeaponForge.roman_tier(tier) if tier > 0 else "初始"
	var skill_id := SkillCatalog.weapon_skill_for(item_id)
	var skill_text := SkillCatalog.skill_name(skill_id) if not skill_id.is_empty() else "无"
	return "誓火锻魂 %s · %s %s · 右键 %s" % [
		WeaponForge.rank_text(),
		str(player.call("get_weapon_name")),
		stage_text,
		skill_text,
	]


func _weapon_next_text() -> String:
	if player == null:
		return ""
	var profession := str(player.get("profession"))
	var item_id := str(player.call("get_equipped_weapon_item"))
	var tier := WeaponForge.get_tier(item_id)
	if WeaponForge.is_forged_item(item_id) and tier <= 0:
		tier = 1
	return WeaponForge.next_stage_hint(profession, tier)


func _item_name(item_id: String) -> String:
	if item_id.is_empty():
		return ""
	return str(Global.ITEM_NAMES.get(item_id, item_id))


func _short_name(value: String) -> String:
	return value if value.length() <= 5 else value.substr(0, 5)


func _on_inventory_changed() -> void:
	if visible:
		_refresh()


func _display_name(item_id: String) -> String:
	return _short_name(str(Global.ITEM_NAMES.get(item_id, item_id)))


func _on_hotbar_drop(target_index: int, drag_data: Dictionary) -> void:
	Global.move_item_to_hotbar(target_index, drag_data)


func _on_equipment_drop(target_slot: String, drag_data: Dictionary) -> void:
	Global.move_item_to_equipment(target_slot, drag_data)


func _on_item_returned(drag_data: Dictionary) -> void:
	match str(drag_data.get("kind", "")):
		"hotbar_item":
			Global.clear_hotbar_slot(int(drag_data.get("slot_index", -1)))
		"equipment_item":
			Global.clear_equipment_slot(str(drag_data.get("slot", "")))

