extends RefCounted

const FieldSkin := preload("res://scenes/ui/field_skin.gd")
const BADGES := preload("res://scenes/visual/assets/hud/badges.png")
const ICONS := preload("res://scenes/visual/assets/hud/vitals.png")
const COLORS := [Color("cc4640"), Color("408ac9"), Color("78b9ba"), Color("e09b39"), Color("45b279"), Color("9963d4")]
const ROLES := {"warrior": 0, "ranger": 1, "mage": 2}

var _panel: Control
var _badge: TextureRect
var _name_label: Label
var _bars: Array[ProgressBar] = []
var _tracks: Array[ColorRect] = []
var _icons: Array[TextureRect] = []
var _values: Array[Label] = []
var _lag: ProgressBar
var _tween: Tween
var _role := -1


func _fill(tint: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.border_width_top = 1
	style.border_color = tint.lightened(0.32)
	return style


func setup(hp: ProgressBar, number: Label, heading: Label) -> void:
	_panel = hp.get_parent()
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.position = Vector2(7, 8)
	_panel.size = Vector2(90, 35)
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.add_theme_stylebox_override("panel", FieldSkin.style())
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge = FieldSkin.image(_panel, null, Rect2(1, 0, 22, 24))
	_name_label = heading
	heading.position = Vector2(26, 3)
	heading.size = Vector2(61, 13)
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.add_theme_font_override("font", UISkin.title_font())
	heading.add_theme_font_size_override("font_size", 8)
	heading.add_theme_color_override("font_color", FieldSkin.GOLD)
	var rule := ColorRect.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.position = Vector2(26, 17)
	rule.size = Vector2(56, 1)
	rule.color = Color("896d47")
	_panel.add_child(rule)
	for i in 4:
		var y := 27 + 9 * i
		_icons.append(FieldSkin.image(_panel, FieldSkin.strip(ICONS, i, 11), Rect2(3, y - 5, 11, 11)))
		var back := ColorRect.new()
		back.color = Color("343538")
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.position = Vector2(15, y - 3)
		back.size = Vector2(45, 7)
		_panel.add_child(back)
		var meter := hp if i == 0 else ProgressBar.new()
		var value := number if i == 0 else FieldSkin.label(_panel, Rect2(60, y - 5, 26, 11), 6)
		if i == 0:
			meter.move_to_front()
		else:
			_panel.add_child(meter)
		meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meter.show_percentage = false
		meter.position = Vector2(16, y - 2)
		meter.size = Vector2(43, 5)
		meter.add_theme_stylebox_override("background", StyleBoxEmpty.new())
		meter.add_theme_stylebox_override("fill", _fill(COLORS[i]))
		value.position = Vector2(60, y - 5)
		value.size = Vector2(26, 11)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value.add_theme_font_size_override("font_size", 6)
		value.add_theme_color_override("font_color", FieldSkin.TEXT)
		value.add_theme_constant_override("outline_size", 1)
		_bars.append(meter)
		_values.append(value)
		_tracks.append(back)
	_lag = ProgressBar.new()
	_lag.show_percentage = false
	_lag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lag.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	_lag.add_theme_stylebox_override("fill", _fill(Color("ffda98")))
	_lag.position = hp.position
	_lag.size = hp.size
	_panel.add_child(_lag)
	_panel.move_child(_lag, hp.get_index())
	for i in range(1, 4):
		_visible(i, false)


func _visible(i: int, enabled: bool) -> void:
	_bars[i].visible = enabled
	_tracks[i].visible = enabled
	_icons[i].visible = enabled
	_values[i].visible = enabled


func _set_value(i: int, current: int, maximum: int) -> void:
	_bars[i].max_value = maxi(1, maximum)
	_bars[i].value = current
	var text := "%d/%d" % [current, maximum]
	if _values[i].text != text:
		_values[i].add_theme_font_size_override("font_size", 5 if text.length() >= 7 else 6)
		_values[i].text = text


func health_changed(current: int, maximum: int) -> void:
	var damaged := maximum == _bars[0].max_value and current < _bars[0].value
	_set_value(0, current, maximum)
	if _tween and _tween.is_valid():
		_tween.kill()
	_lag.max_value = maximum
	if damaged:
		_tween = _lag.create_tween()
		_tween.tween_property(_lag, "value", float(current), 0.35)
	else:
		_lag.value = current


func refresh(player: Node) -> void:
	if not is_instance_valid(player):
		return
	var runtime = player.get_node_or_null("SkillRuntime")
	if runtime == null:
		return
	var role := int(ROLES.get(runtime.profession_id, 3))
	var resource := role != 3 and bool(runtime.has_resource())
	if role != _role:
		_role = role
		_badge.texture = FieldSkin.strip(BADGES, role, 22)
		_name_label.text = player.call("get_profession_name")
		_visible(1, role != 3)
		_visible(2, role != 3)
		if role != 3:
			_icons[3].texture = FieldSkin.strip(ICONS, 3 + role, 11)
			_bars[3].add_theme_stylebox_override("fill", _fill(COLORS[3 + role]))
	_visible(3, resource)
	_panel.size.y = 35 if role == 3 else (62 if resource else 53)
	if role != 3:
		_set_value(1, roundi(runtime.mana), roundi(runtime.max_mana))
		_set_value(2, roundi(runtime.get_total_armor()), roundi(runtime.base_armor_max))
	if resource:
		_set_value(3, roundi(runtime.resource_value), 100)
