extends Control

# 全局统一死亡界面：白桦林地/烬冠岛 HUD 与序章/其他地图 HUD 共用。
# 与暂停、对话、菜单同一套 UISkin 金框像素皮肤，只增加余烬与暗红晕影点缀。

signal revive_requested

const EMBLEM_TEX: Texture2D = preload("res://graphics/ui/death_emblem.png")

const DIM_COLOR := Color(0.035, 0.016, 0.012, 0.72)
const GOLD := Color(1.0, 0.824, 0.541)
const GOLD_MID := Color(0.769, 0.584, 0.271)
const GOLD_DIM := Color(0.72, 0.56, 0.30)
const CRIMSON := Color(0.659, 0.165, 0.133)
const TEXT := Color(0.949, 0.902, 0.784)
const TEXT_MUTED := Color(0.722, 0.639, 0.537)
const KEY_HINT_COLOR := Color(0.588, 0.522, 0.424)
const OUTLINE := Color(0.08, 0.03, 0.02, 0.95)

const PANEL_SIZE := Vector2(246.0, 172.0)
const EMBER_COUNT := 26

var _font_body: SystemFont
var _font_bold: SystemFont
var _panel: Panel
var _slot_label: Label
var _key_hint: Label
var _button: Button
var _ember_canvas: Control
var _embers: Array[Dictionary] = []
var _clock := 0.0
var _show_frame := -1
var _reviving := false
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 60
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font_body = UISkin.body_font()
	_font_bold = UISkin.title_font()
	_build()
	visible = false
	set_process(false)


func show_death(checkpoint_name: String = "") -> void:
	_key_hint.text = "按 [%s] 或 Enter 确认" % Settings.binding_text("interact")
	_reviving = false
	_show_frame = Engine.get_process_frames()
	if _slot_label != null:
		var place := checkpoint_name.strip_edges()
		if place.is_empty():
			place = "最近的安全点"
		_slot_label.text = "复活点 · %s" % place
	visible = true
	set_process(true)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	modulate.a = 0.0
	_panel.pivot_offset = PANEL_SIZE * 0.5
	_panel.scale = Vector2(0.96, 0.96)
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, 0.18)
	_tween.tween_property(_panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	call_deferred("_focus_revive_button")


func hide_death() -> void:
	_reviving = false
	if _tween != null and _tween.is_valid():
		_tween.kill()
	modulate.a = 1.0
	_panel.scale = Vector2.ONE
	visible = false
	set_process(false)


func is_open() -> bool:
	return visible


func get_revive_button() -> Button:
	return _button


func _focus_revive_button() -> void:
	if visible and _button != null and is_instance_valid(_button):
		_button.grab_focus()


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	for ember in _embers:
		var pos: Vector2 = ember["pos"]
		pos.y -= float(ember["speed"]) * delta
		if pos.y < -4.0:
			pos.y = 274.0
			pos.x = _wrap_x(pos.x + 137.0)
		ember["pos"] = pos
	if _ember_canvas != null:
		_ember_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _reviving:
		return
	if Engine.get_process_frames() <= _show_frame:
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_on_revive_pressed()


func _on_revive_pressed() -> void:
	if _reviving or not visible:
		return
	_reviving = true
	hide_death()
	revive_requested.emit()


func _make_label(text: String, font_size: int, color: Color, outline_size: int = 2) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", _font_bold if font_size >= 10 else _font_body)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", outline_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = DIM_COLOR
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var vignette := TextureRect.new()
	vignette.name = "Vignette"
	vignette.texture = _make_vignette_texture()
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(vignette)

	_ember_canvas = Control.new()
	_ember_canvas.name = "Embers"
	_ember_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ember_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ember_canvas.draw.connect(_draw_embers)
	add_child(_ember_canvas)
	_seed_embers()

	_panel = Panel.new()
	_panel.name = "Panel"
	_panel.anchor_left = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -PANEL_SIZE.x * 0.5
	_panel.offset_top = -PANEL_SIZE.y * 0.5
	_panel.offset_right = PANEL_SIZE.x * 0.5
	_panel.offset_bottom = PANEL_SIZE.y * 0.5
	_panel.size = PANEL_SIZE
	UISkin.apply_panel(_panel, "frame")
	add_child(_panel)

	var inner := Panel.new()
	inner.name = "InnerLine"
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 5.0
	inner.offset_top = 5.0
	inner.offset_right = -5.0
	inner.offset_bottom = -5.0
	var inner_style := StyleBoxFlat.new()
	inner_style.draw_center = false
	inner_style.border_color = Color(0.376, 0.133, 0.102, 0.43)
	inner_style.set_border_width_all(1)
	inner.add_theme_stylebox_override("panel", inner_style)
	_panel.add_child(inner)

	var emblem := TextureRect.new()
	emblem.name = "Emblem"
	emblem.texture = EMBLEM_TEX
	emblem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP
	emblem.position = Vector2((PANEL_SIZE.x - 16.0) * 0.5, 9.0)
	emblem.size = Vector2(16.0, 16.0)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(emblem)

	var title := _make_label("你已阵亡", 16, GOLD)
	title.name = "Title"
	title.position = Vector2(0.0, 29.0)
	title.size = Vector2(PANEL_SIZE.x, 22.0)
	_panel.add_child(title)

	var divider := ColorRect.new()
	divider.name = "Divider"
	divider.position = Vector2(25.0, 56.0)
	divider.size = Vector2(196.0, 1.0)
	divider.color = GOLD_DIM
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(divider)

	var gem := Control.new()
	gem.name = "DividerGem"
	gem.position = Vector2(PANEL_SIZE.x * 0.5 - 4.0, 52.5)
	gem.size = Vector2(8.0, 8.0)
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem.draw.connect(func() -> void:
		gem.draw_colored_polygon(PackedVector2Array([
			Vector2(4.0, 0.0), Vector2(8.0, 4.0), Vector2(4.0, 8.0), Vector2(0.0, 4.0)
		]), GOLD)
		gem.draw_colored_polygon(PackedVector2Array([
			Vector2(4.0, 2.0), Vector2(6.0, 4.0), Vector2(4.0, 6.0), Vector2(2.0, 4.0)
		]), CRIMSON)
	)
	_panel.add_child(gem)

	var hint := _make_label("你该学技能变强了", 8, TEXT)
	hint.name = "Hint"
	hint.position = Vector2(0.0, 61.0)
	hint.size = Vector2(PANEL_SIZE.x, 18.0)
	_panel.add_child(hint)

	var sub_hint := _make_label("在最近的安全点复活 · 职业、物品与进度不会丢失", 5, TEXT_MUTED)
	sub_hint.name = "SubHint"
	sub_hint.position = Vector2(0.0, 75.0)
	sub_hint.size = Vector2(PANEL_SIZE.x, 16.0)
	_panel.add_child(sub_hint)

	var slot := Panel.new()
	slot.name = "CheckpointSlot"
	slot.position = Vector2(41.0, 94.0)
	slot.size = Vector2(164.0, 17.0)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slot_style := StyleBoxFlat.new()
	slot_style.bg_color = Color(0.071, 0.051, 0.035, 1.0)
	slot_style.border_color = Color(0.29, 0.196, 0.094, 1.0)
	slot_style.set_border_width_all(1)
	slot.add_theme_stylebox_override("panel", slot_style)
	_panel.add_child(slot)

	var slot_gem := Control.new()
	slot_gem.name = "SlotGem"
	slot_gem.position = Vector2(7.0, 4.5)
	slot_gem.size = Vector2(7.0, 7.0)
	slot_gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_gem.draw.connect(func() -> void:
		slot_gem.draw_colored_polygon(PackedVector2Array([
			Vector2(3.5, 0.0), Vector2(7.0, 3.5), Vector2(3.5, 7.0), Vector2(0.0, 3.5)
		]), GOLD_MID)
	)
	slot.add_child(slot_gem)

	_slot_label = _make_label("复活点 · 最近的安全点", 6, Color(0.878, 0.812, 0.659), 1)
	_slot_label.name = "CheckpointLabel"
	_slot_label.position = Vector2(11.0, 0.0)
	_slot_label.size = Vector2(146.0, 17.0)
	slot.add_child(_slot_label)

	_button = Button.new()
	_button.name = "ReviveButton"
	_button.text = "立即复活"
	_button.position = Vector2(45.0, 118.0)
	_button.size = Vector2(156.0, 26.0)
	_button.custom_minimum_size = Vector2(156.0, 26.0)
	UISkin.apply_button(_button, 9, true)
	# 主操作按钮：默认即高亮金边，与聚焦/悬停状态一致。
	_button.add_theme_stylebox_override("normal", UISkin.button_style("hover"))
	_button.pressed.connect(_on_revive_pressed)
	_panel.add_child(_button)

	_key_hint = _make_label("", 5, KEY_HINT_COLOR)
	_key_hint.name = "KeyHint"
	_key_hint.position = Vector2(0.0, 146.0)
	_key_hint.size = Vector2(PANEL_SIZE.x, 12.0)
	_panel.add_child(_key_hint)


func _make_vignette_texture() -> Texture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.29, 0.047, 0.035, 0.0),
		Color(0.29, 0.047, 0.035, 0.12),
		Color(0.29, 0.047, 0.035, 0.62),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	return tex


func _seed_embers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261221
	var colors := [Color(0.94, 0.59, 0.27), Color(0.88, 0.34, 0.25), Color(0.95, 0.82, 0.54)]
	var sizes := [1.0, 1.0, 1.5, 2.0]
	for i in EMBER_COUNT:
		var pos: Vector2
		var side := rng.randf()
		if side < 0.55:
			pos = Vector2(rng.randf_range(15.0, 465.0), rng.randf_range(10.0, 70.0) if rng.randf() < 0.5 else rng.randf_range(200.0, 260.0))
		elif side < 0.85:
			pos = Vector2(rng.randf_range(8.0, 105.0) if rng.randf() < 0.5 else rng.randf_range(375.0, 472.0), rng.randf_range(30.0, 240.0))
		else:
			pos = Vector2(rng.randf_range(20.0, 460.0), rng.randf_range(75.0, 195.0))
		_embers.append({
			"pos": pos,
			"speed": rng.randf_range(3.0, 9.0),
			"size": float(sizes[rng.randi_range(0, sizes.size() - 1)]),
			"alpha": rng.randf_range(0.30, 0.72),
			"phase": rng.randf_range(0.0, TAU),
			"color": colors[rng.randi_range(0, colors.size() - 1)],
		})


func _wrap_x(x: float) -> float:
	var wrapped := fposmod(x, 480.0)
	return wrapped


func _draw_embers() -> void:
	if _ember_canvas == null:
		return
	for ember in _embers:
		var p: Vector2 = ember["pos"]
		var s: float = ember["size"]
		var alpha: float = float(ember["alpha"]) * (0.65 + 0.35 * sin(_clock * 1.7 + float(ember["phase"])))
		var col: Color = ember["color"]
		col.a = clampf(alpha, 0.0, 1.0)
		_ember_canvas.draw_rect(Rect2(p.round(), Vector2(s, s)), col)
