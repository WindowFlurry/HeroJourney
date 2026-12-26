extends RefCounted

const DIALOG := preload("res://scenes/visual/assets/prompts/dialog.png")
const PLAQUE := preload("res://scenes/visual/assets/prompts/plaque.png")
const RULE := preload("res://scenes/visual/assets/prompts/rule.png")
const SHADE := preload("res://scenes/visual/assets/prompts/shade.png")
const BODY_SIZE := 9
const TEXT_WIDTH := 352

var panel: Panel
var title: Label
var body: Label
var button: Button
var arrow: Polygon2D
var ornament: TextureRect
var narrator: bool
var serif: Font
var regular: Font
var _motion: Tween
var _bounce: Tween
var source_text := ""


func _skin(texture: Texture2D, margin: int) -> StyleBoxTexture:
	var skin := StyleBoxTexture.new()
	skin.texture = texture
	skin.set_texture_margin_all(margin)
	skin.set_content_margin_all(0)
	return skin


func setup(frame: Panel, speaker: Label, content: Label, advance: Button, heading_font: Font, body_font: Font) -> void:
	panel = frame
	title = speaker
	body = content
	button = advance
	serif = heading_font
	regular = body_font
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for label in [title, body]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", BODY_SIZE)
		label.add_theme_constant_override("outline_size", 1)
		label.add_theme_constant_override("line_spacing", 1)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", serif)
	title.add_theme_color_override("font_color", Color("fff1bd"))
	title.add_theme_stylebox_override("normal", _skin(PLAQUE, 8))
	body.autowrap_mode = TextServer.AUTOWRAP_OFF
	body.add_theme_color_override("font_color", Color("fff3db"))
	ornament = TextureRect.new()
	ornament.texture = RULE
	ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ornament.position = Vector2(160, 4)
	panel.add_child(ornament)
	for state in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.add_theme_font_size_override("font_size", 7)
	button.add_theme_color_override("font_color", Color("e1b875"))
	button.add_theme_color_override("font_focus_color", Color("f8d58f"))
	button.add_theme_color_override("font_hover_color", Color("fff1bd"))
	button.size = Vector2(43, 16)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	arrow = Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(0, 0), Vector2(6, 0), Vector2(3, 3)])
	arrow.color = Color("f8cd80")
	arrow.position = Vector2(33, 6)
	button.add_child(arrow)
	panel.visibility_changed.connect(_visibility_changed)


func _visibility_changed() -> void:
	if _bounce and _bounce.is_valid():
		_bounce.kill()
	if not panel.visible:
		return
	_bounce = panel.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_bounce.tween_property(arrow, "position:y", 8.0, 0.48).from(5.0)
	_bounce.tween_property(arrow, "position:y", 5.0, 0.48)


func prepare(speaker: String, text: String) -> Array[String]:
	source_text = text
	narrator = speaker == "旁白"
	var origin := Vector2(0, 200) if narrator else Vector2(48, 192)
	panel.size = Vector2(480, 70) if narrator else Vector2(384, 61)
	panel.add_theme_stylebox_override("panel", _skin(SHADE, 0) if narrator else _skin(DIALOG, 8))
	title.text = speaker
	title.visible = not narrator
	title.position = Vector2(12, -9)
	title.size = Vector2(maxf(56, serif.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 28), 18)
	ornament.visible = narrator
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if narrator else HORIZONTAL_ALIGNMENT_LEFT
	body.add_theme_font_override("font", serif if narrator else regular)
	body.position = Vector2(64, 16) if narrator else Vector2(16, 10)
	body.size = Vector2(TEXT_WIDTH, 34)
	button.position = Vector2(387, 48) if narrator else Vector2(328, 42)
	if _motion and _motion.is_valid():
		_motion.kill()
	_motion = panel.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_motion.tween_property(panel, "position", origin, 0.16).from(origin + Vector2(0, 4))
	_motion.tween_property(panel, "modulate:a", 1.0, 0.14).from(0.0)
	return _pages(text)


# Wrap at punctuation, never relying on a fixed character count for mixed key names and Chinese.
func _pages(text: String) -> Array[String]:
	var lines: PackedStringArray = []
	var font := serif if narrator else regular
	if narrator and not text.contains("\n") and text.count("。") == 2:
		text = text.insert(text.find("。") + 1, "\n")
	for paragraph in text.split("\n", false):
		var rest := paragraph.strip_edges()
		while not rest.is_empty():
			var length := 1
			var limit := rest.length()
			while length < limit:
				var mid := ceili((length + limit) * 0.5)
				if font.get_string_size(rest.left(mid), HORIZONTAL_ALIGNMENT_LEFT, -1, BODY_SIZE).x <= TEXT_WIDTH - 4:
					length = mid
				else:
					limit = mid - 1
			if length < rest.length():
				for j in range(length, int(length * 0.55), -1):
					if "。！？；，、…,.!?; ".contains(rest[j - 1]):
						length = j
						break
			lines.append(rest.left(length).strip_edges())
			rest = rest.substr(length).strip_edges()
	var pages: Array[String] = []
	for i in range(0, lines.size(), 2):
		pages.append("\n".join(lines.slice(i, i + 2)))
	return pages
