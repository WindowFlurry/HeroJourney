extends CanvasLayer

# Shared presentation for the two gameplay HUDs. Gameplay still owns the actions.
const FRAME := preload("res://scenes/visual/assets/prompts/frame.png")
const KEYCAP := preload("res://scenes/visual/assets/prompts/key.png")
const SYMBOLS := preload("res://scenes/visual/assets/prompts/symbols.png")
const VEIL := preload("res://scenes/visual/assets/prompts/veil.png")
const RULE := preload("res://scenes/visual/assets/prompts/rule.png")
const CRESTS := {
	"forest": preload("res://scenes/visual/assets/prompts/tree.png"),
	"town": preload("res://scenes/visual/assets/prompts/house.png"),
	"water": preload("res://scenes/visual/assets/prompts/wave.png"),
	"chapter": preload("res://scenes/visual/assets/prompts/chapter.png"),
	"done": preload("res://scenes/visual/assets/prompts/check.png"),
	"boss": preload("res://scenes/visual/assets/prompts/bell.png"),
	"victory": preload("res://scenes/visual/assets/prompts/blade.png"),
	"event": preload("res://scenes/visual/assets/prompts/event.png"),
	"book": preload("res://scenes/visual/assets/prompts/book.png"),
}
const GOLD := Color("e1b875")
const IVORY := Color("fff3db")
const VITALS_PANEL_RECT := Rect2(8.0, 8.0, 90.0, 58.0)
const VITALS_NAME_RECT := Rect2(5.0, 1.0, 79.0, 11.0)
const VITALS_BAR_RECT := Rect2(16.0, 14.0, 64.0, 7.0)
const HUD_LAYOUT := preload("res://scenes/ui/hud_layout.gd")
enum Symbol { INFO, SUCCESS, WARNING, FAILURE, DOOR, HAMMER, STAR }

var banner_label: Label
var banner_subtitle: Label
var area_label: Label
var notice_panel: Panel
var notice_label: Label
var dialog_panel: Panel
var dialog_title: Label
var dialog_body: Label
var dialog_button: Button
var dialog_active := false
var _serif := SystemFont.new()
var _body := UISkin.body_font()
var _map_title_active := false
var _banner: Control
var _veil: TextureRect
var _crest: TextureRect
var _rule: TextureRect
var _chapter: Label
var _stars: Array[TextureRect] = []
var _banner_tween: Tween
var _pending: Array[Dictionary] = []
var _current_banner := {}
var _notice_tween: Tween
var _after_item: Callable
var _mark: TextureRect
var _divider: ColorRect
var _count: Label
var _hint: Panel
var _hint_text: Label
var _key: Label
var _action_icon: TextureRect
var _last_hint := ""
var _actor: Node2D
var _hint_tween: Tween
var _deferred_toasts: Array[Dictionary] = []
var channel_root: Panel
var channel_label: Label
var channel_fill: ColorRect
var _stage_text: Label
var _spark: TextureRect
var _dialog_view := preload("res://scenes/ui/journey_dialog.gd").new()


func _setup_prompts(prompt: Label) -> void:
	_actor = get_tree().get_first_node_in_group("Player") as Node2D
	_serif.font_names = PackedStringArray(["Noto Serif SC", "STZhongsong", "SimSun", "Microsoft YaHei"])
	_serif.font_weight = 800
	_banner = Control.new()
	_banner.name = "JourneyBanner"
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.hide()
	add_child(_banner)
	_veil = _image(_banner, VEIL, Rect2(-180, -56, 360, 112))
	_crest = _image(_banner, CRESTS.event, Rect2(-88, -38, 176, 32))
	_crest.pivot_offset = Vector2(88, 16)
	_rule = _image(_banner, RULE, Rect2(-80, 12, 160, 12))
	_chapter = _caption(_banner, Rect2(-30, -30, 60, 16), 8, Color("fff1bd"))
	_chapter.add_theme_constant_override("outline_size", 3)
	for offset in [Vector2(-48, -28), Vector2(43, -20), Vector2(-34, -15), Vector2(33, -32)]:
		var star := _image(_banner, _symbol(Symbol.STAR), Rect2(offset - Vector2(4, 4), Vector2(8, 8)))
		_stars.append(star)
	banner_label.reparent(_banner, false)
	banner_subtitle.reparent(_banner, false)
	_format(banner_label, Rect2(-210, -15, 420, 30), 18, Color("fff0c8"), _serif, 4)
	_format(banner_subtitle, Rect2(-208, 11, 416, 18), 9, IVORY, _body, 3)
	_format(area_label, HUD_LAYOUT.title_notice_rect(Vector2(380, 22)), 12, Color("ffebbd"), _serif, 3)
	_image(area_label, RULE, Rect2(110, 17, 160, 12))
	notice_panel.size = Vector2(260, 20)
	notice_panel.position = HUD_LAYOUT.title_notice_rect_position(notice_panel.size)
	_frame(notice_panel, FRAME)
	notice_panel.hide()
	_mark = _image(notice_panel, _symbol(Symbol.INFO), Rect2(6, 4, 16, 16))
	_divider = _bar(notice_panel, Rect2(26, 6, 1, 12), Color("806344"))
	_count = _caption(notice_panel, Rect2(0, 0, 32, 26), 8, GOLD)
	_format(notice_label, Rect2(34, 0, 240, 24), 8, IVORY, _body)
	notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice_label.clip_text = true
	_hint = _box("Interaction", Vector2(120, 24))
	_key = _caption(_hint, Rect2(6, 4, 16, 16), 8, Color("fff1bd"))
	_key.add_theme_stylebox_override("normal", _prompt_style(KEYCAP, 4))
	_key.clip_text = true
	_action_icon = _image(_hint, _symbol(Symbol.DOOR), Rect2(26, 4, 16, 16))
	_hint_text = prompt
	prompt.reparent(_hint, false)
	_format(prompt, Rect2(45, 0, 70, 24), 8, IVORY, _body)
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.clip_text = true
	_hint.draw.connect(_draw_pointer)
	_build_progress()
	_dialog_view.setup(dialog_panel, dialog_title, dialog_body, dialog_button, _serif, _body)


static func _prompt_style(texture: Texture2D, margin: int) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.set_texture_margin_all(margin)
	style.set_content_margin_all(0)
	return style


func _frame(panel: Panel, texture: Texture2D) -> void:
	panel.add_theme_stylebox_override("panel", _prompt_style(texture, 8))
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _box(id: String, dimensions: Vector2) -> Panel:
	var panel := Panel.new()
	panel.name = id
	panel.size = dimensions
	_frame(panel, FRAME)
	panel.hide()
	add_child(panel)
	return panel


func _apply_shared_vitals_layout(panel: Control, name_label: Label, bar: Control, value_label: Control) -> void:
	if panel == null:
		return
	panel.anchor_left = 0.0
	panel.anchor_top = 0.0
	panel.anchor_right = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = VITALS_PANEL_RECT.position.x
	panel.offset_top = VITALS_PANEL_RECT.position.y
	panel.offset_right = VITALS_PANEL_RECT.end.x
	panel.offset_bottom = VITALS_PANEL_RECT.end.y
	for node in [name_label, bar, value_label]:
		if node is Control:
			var control := node as Control
			control.anchor_left = 0.0
			control.anchor_top = 0.0
			control.anchor_right = 0.0
			control.anchor_bottom = 0.0
	if name_label != null:
		name_label.offset_left = VITALS_NAME_RECT.position.x
		name_label.offset_top = VITALS_NAME_RECT.position.y
		name_label.offset_right = VITALS_NAME_RECT.end.x
		name_label.offset_bottom = VITALS_NAME_RECT.end.y
	for node in [bar, value_label]:
		if node is Control:
			var control := node as Control
			control.offset_left = VITALS_BAR_RECT.position.x
			control.offset_top = VITALS_BAR_RECT.position.y
			control.offset_right = VITALS_BAR_RECT.end.x
			control.offset_bottom = VITALS_BAR_RECT.end.y


func _format(label: Label, rect: Rect2, pixels: int, color: Color, font: Font, outline := 1) -> void:
	label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("0b1119e6"))
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_constant_override("line_spacing", 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = rect.position
	label.size = rect.size


func _caption(parent: Control, rect: Rect2, pixels: int, color: Color) -> Label:
	var label := Label.new()
	_format(label, rect, pixels, color, _body)
	parent.add_child(label)
	return label


func _symbol(index: Symbol) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = SYMBOLS
	texture.region = Rect2(index * 16, 0, 16, 16)
	return texture


func _image(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.texture = texture
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.position = rect.position
	image.size = rect.size
	parent.add_child(image)
	return image


func _bar(parent: Control, rect: Rect2, color: Color) -> ColorRect:
	var bar := ColorRect.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.position = rect.position
	bar.size = rect.size
	bar.color = color
	parent.add_child(bar)
	return bar


func show_map_title(title: String, duration: float = 2.4) -> void:
	# Some maps update chapter progress before calling show_map_title in _ready.
	if _current_banner.get("kind") in ["done", "chapter"]:
		_pending.push_front(_current_banner)
	var crest := "forest"
	if title in ["白鹿镇", "冒险者公会", "灰杉村", "灰杉村东门", "失誓修道院", "灯塔灯室"]:
		crest = "town"
	elif title in ["外海", "烬冠岛", "赤烬海岸", "沉船内部"]:
		crest = "water"
	_map_title_active = true
	_play_banner(title, "", duration, crest)


func show_banner(title: String, subtitle := "", duration := 2.4, kind := "event", chapter := "") -> void:
	# A chapter hand-off fires completion and opening in the same frame.
	if _map_title_active or _current_banner.get("kind") == "done":
		if kind == "done":
			# The chapter has already ended while its intro was waiting for the map title.
			_pending.clear()
		elif not _pending.is_empty() and _pending.back().kind not in ["done", "chapter"]:
			_pending.pop_back()
		_pending.append({"title": title, "subtitle": subtitle, "duration": duration, "kind": kind, "chapter": chapter})
		return
	_play_banner(title, subtitle, duration, kind, chapter)


func _play_banner(title: String, sub: String, duration: float, kind: String, chapter := "") -> void:
	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()
	_cancel_toast()
	area_label.hide()
	_current_banner = {"title": title, "subtitle": sub, "duration": duration, "kind": kind, "chapter": chapter}
	var danger := kind == "boss"
	var victory := kind == "victory"
	_banner.position = HUD_LAYOUT.TITLE_NOTICE_POSITION
	_banner.modulate.a = 0.0
	_banner.show()
	_veil.modulate = Color(1.9, 0.54, 0.75) if danger else Color.WHITE
	_crest.texture = CRESTS.get(kind, CRESTS.event)
	_crest.scale.x = 0.22
	_rule.visible = sub.is_empty()
	_chapter.text = chapter
	_chapter.visible = not chapter.is_empty()
	banner_label.text = title
	banner_label.show()
	banner_label.add_theme_color_override("font_color", Color("ffe6cd") if danger else Color("fff0c8"))
	banner_label.add_theme_font_size_override("font_size", mini(18, int(395.0 / maxi(1, title.length()))))
	banner_subtitle.visible = not sub.is_empty()
	banner_subtitle.text = sub
	_banner_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.24)
	_banner_tween.tween_property(_crest, "scale:x", 1.0, 0.32).set_ease(Tween.EASE_OUT)
	for i in _stars.size():
		var star := _stars[i]
		star.visible = victory or kind == "done"
		if star.visible:
			star.modulate.a = 0.0
			_banner_tween.tween_property(star, "modulate:a", 1.0, 0.32).set_delay(0.12 * i)
	_banner_tween.chain().tween_interval(duration)
	_banner_tween.chain().tween_property(_banner, "modulate:a", 0.0, 0.32)
	_banner_tween.chain().tween_callback(_finish_banner)


func _finish_banner() -> void:
	_banner.hide()
	banner_label.hide()
	banner_subtitle.hide()
	_map_title_active = false
	_current_banner = {}
	if not _pending.is_empty():
		var next: Dictionary = _pending.pop_front()
		_play_banner(next.title, next.subtitle, next.duration, next.kind, next.chapter)
		return
	if not _deferred_toasts.is_empty():
		var deferred: Dictionary = _deferred_toasts.pop_front()
		_mark.texture = deferred.get("icon") as Texture2D
		_toast(str(deferred.get("text", "")), float(deferred.get("duration", 2.4)), str(deferred.get("quantity", "")))


func show_center_tip(title: String, body: String, duration := 4.2) -> void:
	if title.is_empty() or _banner.visible:
		show_notice(body if title.is_empty() else "%s：%s" % [title, body], duration)
	else:
		show_banner(title, body, duration, "book")


func show_notice(text: String, duration := 2.4, kind := -1) -> void:
	if notice_panel.visible and _count.visible:
		# Picking up a key can also unlock the gate in the same frame.
		_after_item = show_notice.bind(text, duration, kind)
		return
	if kind < 0:
		kind = Symbol.INFO
		for word in ["失败", "中断", "错误", "钟声乱了"]:
			if text.contains(word):
				kind = Symbol.FAILURE
				break
		if kind == Symbol.INFO:
			for word in ["无法", "不足", "太远", "暂停", "不能", "还没有", "已满", "尚未", "需要", "先完成", "先与"]:
				if text.contains(word):
					kind = Symbol.WARNING
					break
		if kind == Symbol.INFO:
			for word in ["完成", "正确", "已点燃", "已开启", "已解除", "已集齐", "获得", "成功", "已兑换", "已学会", "契约成立"]:
				if text.contains(word):
					kind = Symbol.SUCCESS
					break
	_mark.texture = _symbol(kind as Symbol)
	_toast(text, duration, "")


func show_item(item: String, icon: Texture2D, count := 1, duration := 2.4) -> void:
	_after_item = Callable()
	_mark.texture = icon
	_toast("获得  " + item, duration, "× %d" % count)


func _toast(text: String, duration: float, quantity: String) -> void:
	if _banner.visible:
		_deferred_toasts.append({
			"text": text,
			"duration": duration,
			"quantity": quantity,
			"icon": _mark.texture,
		})
		return
	if _notice_tween and _notice_tween.is_valid():
		_notice_tween.kill()
	var item := not quantity.is_empty()
	var width := clampf(ceilf(_body.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) + 5, 55, 226)
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var height := _line_height(text, width, 28 if item else 24)
	var length := width + (85 if item else 50)
	notice_panel.size = Vector2(length, height)
	notice_panel.position = HUD_LAYOUT.title_notice_rect_position(notice_panel.size)
	_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mark.size = Vector2(20, 20) if item else Vector2(16, 16)
	_mark.position = Vector2(6, (height - _mark.size.y) * 0.5)
	_divider.position = Vector2(30 if item else 26, (height - 12) * 0.5)
	notice_label.position = Vector2(_divider.position.x + 8, 0)
	notice_label.size = Vector2(width, height)
	notice_label.text = text
	notice_label.add_theme_color_override("font_color", Color("fff1bd") if item else IVORY)
	_count.text = quantity
	_count.position = Vector2(length - 38, (height - 26) / 2)
	_count.visible = item
	notice_panel.show()
	notice_label.show()
	area_label.hide()
	_notice_tween = create_tween()
	_notice_tween.tween_property(notice_panel, "modulate:a", 1.0, 0.13).from(0.0)
	_notice_tween.tween_interval(maxf(0.1, duration))
	_notice_tween.tween_property(notice_panel, "modulate:a", 0.0, 0.2)
	_notice_tween.tween_callback(_finish_toast)


func _cancel_toast() -> void:
	if _notice_tween and _notice_tween.is_valid():
		_notice_tween.kill()
	_notice_tween = null
	_after_item = Callable()
	if notice_panel != null:
		notice_panel.hide()
		notice_label.hide()


func _finish_toast() -> void:
	notice_panel.hide()
	_notice_tween = null
	if _after_item.is_valid():
		var follow_up := _after_item
		_after_item = Callable()
		follow_up.call()


func _line_height(text: String, width: float, minimum: int) -> float:
	var measured := _body.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, 8, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
	return maxf(minimum, ceilf(measured.y) + 8)


func _draw_pointer() -> void:
	var top := Vector2(_hint.size.x / 2.0, 1.0)
	_hint.draw_colored_polygon(PackedVector2Array([top + Vector2(-4, 0), top + Vector2(4, 0), top + Vector2(0, -4)]), GOLD)


func _position_hint() -> void:
	if not is_instance_valid(_actor):
		_actor = get_tree().get_first_node_in_group("Player") as Node2D
	var pos := HUD_LAYOUT.SCREEN_CENTER
	if _actor != null:
		pos = _actor.get_global_transform_with_canvas().origin
	_hint.position = HUD_LAYOUT.interaction_prompt_position(pos, _hint.size)
	_hint.queue_redraw()


func _is_transition_prompt(message: String) -> bool:
	for prefix in ["进入", "离开", "前往", "返回", "上船"]:
		if message.begins_with(prefix):
			return true
	return false


func show_interaction(text: String) -> void:
	if text.is_empty():
		clear_interaction()
		return
	if dialog_active or channel_root.visible:
		return
	var closing := text.find("] ")
	var keyed := text.begins_with("[") and closing > 1
	var message := text.substr(closing + 2) if keyed else text
	var door := _is_transition_prompt(message)
	var same_hint := text == _last_hint
	if _hint.visible and text == _last_hint:
		_position_hint()
		return
	_last_hint = text
	area_label.hide()
	_key.visible = keyed
	_key.text = text.substr(1, closing - 1) if keyed else ""
	var offset := 6.0
	if keyed:
		_key.size.x = maxf(16, ceilf(_body.get_string_size(_key.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) + 8)
		offset += _key.size.x + 4
	_action_icon.texture = _symbol(Symbol.DOOR if door else Symbol.STAR)
	_action_icon.position.x = offset
	offset += 18
	_hint_text.show()
	var width := minf(320, ceilf(_body.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) + 4)
	var height := _line_height(message, width, 24)
	_hint_text.position = Vector2(offset, 0)
	_hint_text.size = Vector2(width, height)
	_hint_text.text = message
	_key.position.y = roundf((height - _key.size.y) / 2)
	_action_icon.position.y = roundf((height - _action_icon.size.y) / 2)
	_hint.size = Vector2(offset + width + 9, height)
	_position_hint()
	_hint.queue_redraw()
	if not _hint.visible:
		_hint.show()
		if _hint_tween and _hint_tween.is_valid():
			_hint_tween.kill()
		if same_hint:
			_hint.modulate.a = 1.0
		else:
			_hint_tween = create_tween()
			_hint_tween.tween_property(_hint, "modulate:a", 1.0, 0.12).from(0.0)


func clear_interaction() -> void:
	_hint.hide()
	_hint_text.hide()
	_hint_text.text = ""


func show_hint(text: String) -> void:
	show_interaction(text)


func hide_hint() -> void:
	clear_interaction()


func _build_progress() -> void:
	channel_root = _box("Channel", Vector2(160, 34))
	channel_root.position = Vector2(160, 161)
	_image(channel_root, _symbol(Symbol.HAMMER), Rect2(6, 4, 16, 16))
	channel_label = _caption(channel_root, Rect2(27, 3, 80, 17), 8, IVORY)
	channel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_stage_text = _caption(channel_root, Rect2(100, 3, 49, 17), 7, GOLD)
	_stage_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bar(channel_root, Rect2(10, 22, 140, 6), Color("806344"))
	_bar(channel_root, Rect2(11, 23, 138, 4), Color("0c1217"))
	channel_fill = _bar(channel_root, Rect2(11, 23, 0, 4), Color("c88438"))
	var light := _bar(channel_fill, Rect2(0, 0, 0, 2), Color("ffcf75"))
	light.anchor_right = 1.0
	_spark = _image(channel_root, _symbol(Symbol.STAR), Rect2(0, 20, 10, 10))


func show_channel(progress: float, text: String) -> void:
	if not channel_root.visible:
		area_label.hide()
		clear_interaction()
		channel_root.show()
	var stage := text.find(" 第")
	channel_label.text = text.left(stage) if stage >= 0 else text
	var ratio := clampf(progress, 0.0, 1.0)
	_stage_text.text = text.substr(stage + 1) if stage >= 0 else "%d%%" % roundi(ratio * 100)
	channel_fill.size.x = roundf(138 * ratio)
	_spark.position.x = channel_fill.size.x + 6
	_spark.visible = ratio > 0


func hide_channel() -> void:
	channel_root.hide()


func set_objective(text: String) -> void:
	var controller := get_node_or_null("/root/MinimapController")
	if controller == null or not controller.has_method("set_region_objective"):
		return
	var host := get_parent()
	var region_id := ""
	if host != null:
		region_id = str(MinimapData.region_id_for_scene(str(host.scene_file_path), host))
	if region_id.is_empty():
		var scene := get_tree().current_scene
		if scene != null:
			region_id = str(MinimapData.region_id_for_scene(str(scene.scene_file_path), scene))
	if region_id.is_empty():
		return
	controller.call("set_region_objective", region_id, text)
