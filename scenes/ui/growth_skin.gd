extends RefCounted

const BG := Color("121c20")
const GOLD := Color("deb473")
const TITLE := Color("ffdf99")
const TEXT := Color("fff1d3")
const DIM := Color("b7b6a6")
const MINT := Color("9fdfbc")
const RULE := Color("494940")
const SHADE := Color("03080c95")
const FRAME := Rect2(46, 25, 388, 220)


static func style(bg: Color, edge := Color.TRANSPARENT, radius := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = edge
	box.set_border_width_all(1 if edge.a > 0 else 0)
	box.set_corner_radius_all(radius)
	box.corner_detail = 1
	box.anti_aliasing = false
	box.set_content_margin_all(0)
	return box


static func slot(selected: bool) -> StyleBoxFlat:
	return style(Color("282820"), GOLD) if selected else style(Color("0d1519"), Color("414746"))


static func line(parent: Control, x: int, y: int, w: int, h := 1) -> void:
	var rule := ColorRect.new()
	rule.color = RULE
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.position = Vector2(x, y)
	rule.size = Vector2(w, h)
	parent.add_child(rule)


static func frame(parent: Control) -> Panel:
	var dim := ColorRect.new()
	dim.color = SHADE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(dim)
	var panel := Panel.new()
	panel.name = "Frame"
	parent.add_child(panel)
	frame_style(panel)
	return panel


static func frame_style(panel: Panel) -> void:
	panel.position = FRAME.position
	panel.size = FRAME.size
	panel.add_theme_stylebox_override("panel", style(BG, GOLD, 3))
	line(panel, 16, 31, 356)


static func label(parent: Control, text: String, rect: Rect2, pixels := 7, color := TEXT) -> Label:
	var node := Label.new()
	parent.add_child(node)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_override("font", UISkin.title_font() if pixels >= 9 else UISkin.body_font())
	node.add_theme_font_size_override("font_size", pixels)
	node.add_theme_color_override("font_color", color)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.position = rect.position
	node.size = rect.size
	node.text = text
	return node


static func button_style(node: Button, primary := true) -> void:
	node.add_theme_font_override("font", UISkin.body_font())
	node.add_theme_font_size_override("font_size", 7)
	node.add_theme_color_override("font_color", TITLE if primary else TEXT)
	node.add_theme_color_override("font_disabled_color", DIM)
	node.add_theme_stylebox_override("normal", style(Color("433522"), GOLD, 2) if primary else style(Color("1c272a"), Color("666358"), 2))
	node.add_theme_stylebox_override("hover", style(Color("50412b"), TITLE, 2))
	node.add_theme_stylebox_override("pressed", style(Color("2f271d"), GOLD, 2))
	node.add_theme_stylebox_override("disabled", style(Color("192226"), RULE, 2))
	node.add_theme_stylebox_override("focus", style(Color.TRANSPARENT, TITLE, 2))


static func button(parent: Control, text: String, rect: Rect2, action: Callable, primary := true) -> Button:
	var node := Button.new()
	parent.add_child(node)
	button_style(node, primary)
	node.position = rect.position
	node.size = rect.size
	node.text = text
	node.pressed.connect(action)
	return node


static func close_style(node: Button) -> void:
	button_style(node, false)
	node.text = "×"
	node.tooltip_text = "关闭"
	node.add_theme_font_size_override("font_size", 11)
	node.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	node.size = Vector2(19, 19)


static func close_button(panel: Control, action: Callable) -> void:
	close_style(button(panel, "", Rect2(357, 6, 19, 19), action))


static func row(node: Button, selected: bool) -> void:
	var normal := style(Color("32312a") if selected else Color.TRANSPARENT)
	normal.border_width_left = 1 if selected else 0
	normal.border_color = GOLD
	node.add_theme_stylebox_override("normal", normal)
	node.add_theme_stylebox_override("hover", style(Color("293335"), RULE))


static func icon(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var image := TextureRect.new()
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.position = rect.position
	image.size = rect.size
	image.texture = texture
	parent.add_child(image)
	return image
