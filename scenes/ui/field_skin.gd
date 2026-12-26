extends RefCounted

const FRAME := preload("res://scenes/visual/assets/hud/copper.png")
const KEY := preload("res://scenes/visual/assets/hud/key.png")
const GOLD := Color("ffdf99")
const TEXT := Color("fff1d3")
const MUTED := Color("d7c5a4")
const DARK := Color("081014")


static func style(texture: Texture2D = FRAME, margin := 8) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = texture
	box.set_texture_margin_all(margin)
	box.set_content_margin_all(0)
	return box


static func label(parent: Control, rect: Rect2, pixels: int, tint := TEXT) -> Label:
	var node := Label.new()
	parent.add_child(node)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_override("font", UISkin.title_font())
	node.add_theme_font_size_override("font_size", pixels)
	node.add_theme_color_override("font_color", tint)
	node.add_theme_color_override("font_outline_color", DARK)
	node.add_theme_constant_override("outline_size", 1)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.position = rect.position
	node.size = rect.size
	return node


static func keycap(parent: Control, pos: Vector2, pixels := 6, box_size := Vector2(11, 10)) -> Label:
	var key := label(parent, Rect2(pos, box_size), pixels, GOLD)
	key.add_theme_stylebox_override("normal", style(KEY, 2))
	key.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	key.clip_text = true
	return key


static func set_key(key: Label, text: String, limit := 39, base_pixels := 6, min_width := 11.0) -> void:
	if key.text == text:
		return
	var font := key.get_theme_font("font")
	var pixels := base_pixels
	while pixels > 4 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > limit - 4:
		pixels -= 1
	key.add_theme_font_size_override("font_size", pixels)
	key.text = text
	key.size.x = clampf(ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x) + 5, min_width, limit)


static func image(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.texture = texture
	node.position = rect.position
	node.size = rect.size
	parent.add_child(node)
	return node


static func strip(texture: Texture2D, index: int, width: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(index * width, 0, width, texture.get_height())
	return atlas
