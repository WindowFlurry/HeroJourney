class_name UISkin
extends RefCounted

# One pixel-fantasy skin for the HUD, dialogue and menus.
# Frames are 9-patch textures so they stay crisp at any panel size.

const FRAME: Texture2D = preload("res://graphics/ui/ui_frame.png")
const FRAME_SLIM: Texture2D = preload("res://graphics/ui/ui_frame_slim.png")
const SLOT: Texture2D = preload("res://graphics/ui/ui_slot.png")
const BUTTON: Texture2D = preload("res://graphics/ui/ui_button.png")
const BUTTON_HOVER: Texture2D = preload("res://graphics/ui/ui_button_hover.png")
const BUTTON_PRESSED: Texture2D = preload("res://graphics/ui/ui_button_pressed.png")
const KEYCAP: Texture2D = preload("res://graphics/ui/ui_keycap.png")

const TEXT := Color(0.95, 0.90, 0.80)
const GOLD := Color(1.0, 0.84, 0.50)
const GOLD_DIM := Color(0.72, 0.56, 0.30)
const MUTED := Color(0.68, 0.62, 0.52)
const INK := Color(0.055, 0.043, 0.031)


static func title_font() -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Microsoft YaHei Bold", "Microsoft YaHei", "KaiTi"])
	return f


static func body_font() -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	return f


static func _style(tex: Texture2D, margin: int, content: int) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.texture_margin_left = margin
	s.texture_margin_top = margin
	s.texture_margin_right = margin
	s.texture_margin_bottom = margin
	s.content_margin_left = content
	s.content_margin_top = content
	s.content_margin_right = content
	s.content_margin_bottom = content
	return s


static func panel(kind: String = "frame") -> StyleBoxTexture:
	match kind:
		"slim":
			return _style(FRAME_SLIM, 3, 3)
		"slot":
			return _style(SLOT, 3, 3)
		_:
			return _style(FRAME, 3, 4)


static func apply_panel(node: Control, kind: String = "frame") -> void:
	node.add_theme_stylebox_override("panel", UISkin.panel(kind))
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func button_style(state: String = "normal") -> StyleBoxTexture:
	match state:
		"hover":
			return _style(BUTTON_HOVER, 3, 3)
		"pressed":
			return _style(BUTTON_PRESSED, 3, 3)
		_:
			return _style(BUTTON, 3, 3)


static func apply_button(button: Button, font_size: int = 7, bold: bool = false) -> void:
	button.add_theme_font_override("font", title_font() if bold else body_font())
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.78, 0.42))
	button.add_theme_color_override("font_disabled_color", Color(0.42, 0.39, 0.35))
	button.add_theme_stylebox_override("normal", button_style("normal"))
	button.add_theme_stylebox_override("hover", button_style("hover"))
	button.add_theme_stylebox_override("pressed", button_style("pressed"))
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.border_color = GOLD
	focus.set_border_width_all(1)
	focus.set_corner_radius_all(0)
	button.add_theme_stylebox_override("focus", focus)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hook_button_motion(button)


static func _hook_button_motion(button: Button) -> void:
	button.mouse_entered.connect(func() -> void: _scale_button(button, 1.03))
	button.mouse_exited.connect(func() -> void: _scale_button(button, 1.03 if button.has_focus() else 1.0))
	button.focus_entered.connect(func() -> void: _scale_button(button, 1.03))
	button.focus_exited.connect(func() -> void: _scale_button(button, 1.03 if button.is_hovered() else 1.0))
	button.button_down.connect(func() -> void: _scale_button(button, 0.97))
	button.button_up.connect(func() -> void:
		_scale_button(button, 1.03 if (button.is_hovered() or button.has_focus()) else 1.0))


static func _scale_button(button: Button, target: float) -> void:
	if button == null or not button.is_inside_tree():
		return
	button.pivot_offset = button.size * 0.5
	var tw := button.create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(button, "scale", Vector2(target, target), 0.10)


static func slot_style(active: bool = false, dim: bool = false) -> StyleBoxTexture:
	var s := _style(SLOT, 3, 3)
	if active:
		s.modulate_color = Color(1.0, 0.88, 0.60)
	elif dim:
		s.modulate_color = Color(0.55, 0.52, 0.48)
	return s


static func apply_slot(node: Control, active: bool = false, dim: bool = false) -> void:
	node.add_theme_stylebox_override("panel", slot_style(active, dim))
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func apply_hp_bar(bar: ProgressBar) -> void:
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.10, 0.045, 0.035, 0.96)
	back.border_color = Color(0.35, 0.22, 0.12, 0.9)
	back.set_border_width_all(1)
	back.set_corner_radius_all(0)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.70, 0.15, 0.09, 1.0)
	fill.border_color = Color(0.95, 0.52, 0.30, 1.0)
	fill.border_width_top = 1
	fill.border_width_left = 0
	fill.border_width_right = 0
	fill.border_width_bottom = 0
	fill.set_corner_radius_all(0)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false


static func keycap_style() -> StyleBoxTexture:
	return _style(KEYCAP, 2, 2)
