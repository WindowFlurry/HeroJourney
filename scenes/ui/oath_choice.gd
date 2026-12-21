extends CanvasLayer

signal choice_made(card_id: String)

# 点燃誓火石碑后的三选一。手工固定卡组，选择后立即存档，不能重选。
# 作为 autoload 常驻；有待选卡组时会在玩家进入场景后自动弹出。
# 2026-12-21：战后三选一 UI 暂时隐藏（后续大概率不再使用）。
# 设为 true 可重新启用正式流程中的三选一；直接调用 offer() 仍可用于演示/测试。
const ENABLED := false

var root: Control
var panel: Panel
var title_label: Label
var subtitle_label: Label
var cards_box: HBoxContainer
var offered: Array[String] = []
var choosing := false
var show_at_msec := 0


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false
	set_process(true)


func _process(_delta: float) -> void:
	if not ENABLED:
		# 隐藏期间清理旧存档遗留的待选状态，避免读档时弹出或等待选择。
		if not Global.pending_oath_boss.is_empty():
			Global.pending_oath_boss = ""
			Global.pending_oath_cards.clear()
		return
	if visible or choosing:
		return
	if Global.pending_oath_boss.is_empty():
		return
	if Time.get_ticks_msec() < show_at_msec:
		return
	if get_tree().get_first_node_in_group("Player") == null:
		return
	_show_pending()


func queue_offer(boss_id: String, profession: String, delay: float = 2.0) -> void:
	if not ENABLED:
		return
	if visible or choosing:
		return
	if not Global.pending_oath_boss.is_empty():
		return
	if Global.oath_count_for_boss(boss_id) > 0:
		return
	Global.pending_oath_boss = boss_id
	Global.pending_oath_cards = OathData.offer_for(boss_id, profession)
	show_at_msec = Time.get_ticks_msec() + int(maxf(delay, 0.0) * 1000.0)
	# 先把待选卡组写进存档，玩家在死亡演出期间退出也不会丢奖励。
	SaveGame.save_game("誓约待选")
	if delay <= 0.0:
		_show_pending()


func offer(boss_id: String, profession: String) -> void:
	# 手动打开三选一界面（仅演示/测试使用；正式战后流程不再调用）。
	if visible or choosing:
		return
	if Global.pending_oath_boss.is_empty():
		Global.pending_oath_boss = boss_id
		Global.pending_oath_cards = OathData.offer_for(boss_id, profession)
		show_at_msec = 0
		SaveGame.save_game("誓约待选")
	_show_pending()


func _show_pending() -> void:
	if Global.pending_oath_boss.is_empty():
		return
	offered.clear()
	for card_id in Global.pending_oath_cards:
		if not str(card_id).is_empty():
			offered.append(str(card_id))
	if offered.is_empty():
		Global.pending_oath_boss = ""
		Global.pending_oath_cards.clear()
		return
	title_label.text = "誓火誓约 · %s" % OathData.boss_name(Global.pending_oath_boss)
	subtitle_label.text = "点击卡片或按 1 / 2 / 3 选择。效果永久生效，不能重选。"
	_refresh_cards()
	visible = true
	choosing = false
	var player = get_tree().get_first_node_in_group("Player")
	if player != null and player.has_method("set_input_locked"):
		player.call("set_input_locked", true)
	for node in get_tree().get_nodes_in_group("PrologueProjectiles"):
		if is_instance_valid(node):
			node.queue_free()
	get_tree().paused = true


func _refresh_cards() -> void:
	for child in cards_box.get_children():
		child.queue_free()
	for i in offered.size():
		var card := OathData.card(offered[i])
		var button := Button.new()
		button.custom_minimum_size = Vector2(136, 162)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_override("font", _font())
		button.add_theme_font_size_override("font_size", 8)
		button.add_theme_color_override("font_color", Color(0.94, 0.88, 0.74))
		button.add_theme_color_override("font_hover_color", Color(1.0, 0.9, 0.62))
		button.add_theme_stylebox_override("normal", _card_style(Color(0.055, 0.045, 0.035, 0.98), Color(0.36, 0.28, 0.17), 3))
		button.add_theme_stylebox_override("hover", _card_style(Color(0.09, 0.07, 0.045, 0.99), Color(0.78, 0.58, 0.28), 3))
		button.add_theme_stylebox_override("pressed", _card_style(Color(0.12, 0.09, 0.05, 1.0), Color(0.95, 0.72, 0.34), 3))
		var box := VBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 8
		box.offset_top = 8
		box.offset_right = -8
		box.offset_bottom = -8
		box.add_theme_constant_override("separation", 4)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(box)
		var head := _label("%d  %s" % [i + 1, str(card.get("name", "未知誓约"))], 9, Color(1.0, 0.82, 0.48))
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(head)
		var type_label := _label("[%s]" % str(card.get("type", "誓约")), 7, Color(0.72, 0.58, 0.36))
		type_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(type_label)
		var desc := _label(str(card.get("desc", "")), 8, Color(0.9, 0.86, 0.76))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(desc)
		button.pressed.connect(_choose.bind(i))
		cards_box.add_child(button)


func _card_style(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 6.0
	style.content_margin_right = 6.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	return style


func _choose(index: int) -> void:
	if choosing or not visible or index < 0 or index >= offered.size():
		return
	choosing = true
	var card_id := offered[index]
	var card := OathData.card(card_id)
	Global.add_oath(card_id)
	var player = get_tree().get_first_node_in_group("Player")
	if player != null and player.has_method("apply_oath_stats"):
		player.call("apply_oath_stats", card_id)
	Global.pending_oath_boss = ""
	Global.pending_oath_cards.clear()
	SaveGame.save_game("誓约：%s" % str(card.get("name", "未知誓约")))
	visible = false
	get_tree().paused = false
	if player != null and player.has_method("set_input_locked"):
		player.call("set_input_locked", false)
	choice_made.emit(card_id)
	var hud := get_tree().get_first_node_in_group("HUD")
	if hud != null:
		hud.call("show_notice", "获得誓约：%s" % str(card.get("name", "未知誓约")), 2.8)
	choosing = false


func _input(event: InputEvent) -> void:
	if not visible or choosing:
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if key.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			return
		match key.keycode:
			KEY_1:
				_choose(0)
				get_viewport().set_input_as_handled()
			KEY_2:
				_choose(1)
				get_viewport().set_input_as_handled()
			KEY_3:
				_choose(2)
				get_viewport().set_input_as_handled()


func _build() -> void:
	root = Control.new()
	root.name = "OathRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.008, 0.006, 0.005, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)

	panel = Panel.new()
	panel.position = Vector2(20, 24)
	panel.size = Vector2(440, 222)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.028, 0.022, 0.98)
	style.border_color = Color(0.52, 0.38, 0.2)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	title_label = _label("战后誓约", 12, Color(1.0, 0.78, 0.4))
	title_label.position = Vector2(10, 6)
	title_label.size = Vector2(420, 16)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title_label)

	subtitle_label = _label("", 7, Color(0.7, 0.65, 0.55))
	subtitle_label.position = Vector2(10, 23)
	subtitle_label.size = Vector2(420, 12)
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(subtitle_label)

	cards_box = HBoxContainer.new()
	cards_box.position = Vector2(8, 40)
	cards_box.size = Vector2(424, 174)
	cards_box.add_theme_constant_override("separation", 6)
	panel.add_child(cards_box)


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", _font())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	return font
