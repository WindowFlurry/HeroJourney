extends Node2D

# 灰杉村东门（守村战）视觉层。
# 只替换画面：不新增静态碰撞，不改 east_gate.gd 的波次、城门碰撞、触发和存档。

const GROUND := preload("res://scenes/visual/assets/east_gate/east_gate_ground.png")
const GATE_CLOSED := preload("res://scenes/visual/assets/east_gate/gate_closed.png")
const GATE_OPEN := preload("res://scenes/visual/assets/east_gate/gate_open.png")
const RETURN_GATE := preload("res://scenes/visual/assets/east_gate/return_gate.png")
const BARRICADE := preload("res://scenes/visual/assets/east_gate/barricade.png")
const CHEVAUX := preload("res://scenes/visual/assets/east_gate/chevaux.png")
const SHIELD_RACK := preload("res://scenes/visual/assets/east_gate/shield_rack.png")
const TORCH := preload("res://scenes/visual/assets/east_gate/torch.png")
const BRAZIER := preload("res://scenes/visual/assets/east_gate/brazier.png")

const HANDCART := preload("res://scenes/visual/assets/grayfir/handcart.png")
const BARREL := preload("res://graphics/coast/barrel.png")
const CRATE := preload("res://graphics/coast/crate.png")
const BANNER := preload("res://graphics/monastery/banner.png")

const LIGHT_TEX := preload("res://graphics/camp/light_radial.png")
const GLOW_TEX := preload("res://graphics/fx/glow_white.png")
const FOG_TEX := preload("res://graphics/fx/fog_particle_light.png")

const GATE_POS := Vector2(630, 16)
const RETURN_POS := Vector2(10, 110)

var rng := RandomNumberGenerator.new()
var elapsed := 0.0
var gate_sprite: Sprite2D
var gate_open := false
var torch_lights: Array[PointLight2D] = []
var torch_bases: Array[float] = []
var red_glow: Sprite2D


func _ready() -> void:
	rng.seed = 20261205
	_hide_legacy()
	_add_ground()
	_add_gate()
	_add_props()
	_add_lights()
	_add_atmosphere()
	_add_nameplates()
	_add_player_shadow()
	_sync_gate(true)


func _process(delta: float) -> void:
	elapsed += delta
	for i in torch_lights.size():
		var light := torch_lights[i]
		if light != null and i < torch_bases.size():
			light.energy = torch_bases[i] * (0.93 + sin(elapsed * 11.0 + i * 1.9) * 0.05 + sin(elapsed * 17.0 + i) * 0.03)
	if red_glow != null:
		var c := red_glow.modulate
		c.a = 0.32 + sin(elapsed * 1.6) * 0.035
		red_glow.modulate = c
	_sync_gate(false)


# ---------------------------------------------------------------- legacy
func _hide_legacy() -> void:
	# The scene is normally rebuilt, but this keeps the visual layer safe if an
	# older east_gate.tscn is loaded with placeholder TileMapLayers / labels.
	var parent := get_parent()
	if parent == null:
		return
	for child in parent.get_children():
		if child == self:
			continue
		if child is TileMapLayer or child is Label:
			child.visible = false
		elif child is Sprite2D:
			child.visible = false


func _gate_cleared() -> bool:
	var g := get_node_or_null("/root/Global")
	return g != null and bool(g.get("east_gate_cleared"))


func _sync_gate(force: bool) -> void:
	if gate_sprite == null:
		return
	var cleared := _gate_cleared()
	if force or cleared != gate_open:
		gate_open = cleared
		gate_sprite.texture = GATE_OPEN if gate_open else GATE_CLOSED
		if gate_open:
			_open_flash()


func _open_flash() -> void:
	_glow(Vector2(748, 184), Vector2(4.0, 2.2), Color(1.0, 0.42, 0.16, 0.24), 1)
	var t := create_tween()
	t.tween_property(self, "modulate", Color(1.06, 1.0, 0.92, 1.0), 0.18)
	t.tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.35)


# ---------------------------------------------------------------- ground
func _add_ground() -> void:
	var ground := Sprite2D.new()
	ground.name = "EastGateGround"
	ground.texture = GROUND
	ground.centered = false
	ground.position = Vector2(-320, -230)
	ground.z_index = -20
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ground)


# ---------------------------------------------------------------- structures
func _add_gate() -> void:
	gate_sprite = Sprite2D.new()
	gate_sprite.name = "EastGateGate"
	gate_sprite.texture = GATE_CLOSED
	gate_sprite.centered = false
	gate_sprite.position = GATE_POS
	gate_sprite.z_index = 2
	gate_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(gate_sprite)

	var back := Sprite2D.new()
	back.name = "EastGateReturn"
	back.texture = RETURN_GATE
	back.centered = false
	back.position = RETURN_POS
	back.z_index = 2
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(back)


func _add_props() -> void:
	# Four field barricades, kept off the enemy spawn points / arena centre.
	for p in [Vector2(395, 104), Vector2(646, 104), Vector2(395, 274), Vector2(646, 274)]:
		_place_base(BARRICADE, p, 3)
	# New for this pass: chevaux-de-frise and shield racks at the arena edges.
	for p in [Vector2(320, 82), Vector2(700, 82), Vector2(320, 302), Vector2(700, 302)]:
		_place_base(CHEVAUX, p, 3, 0.60)
	for p in [Vector2(360, 72), Vector2(660, 304)]:
		_place_base(SHIELD_RACK, p, 4, 0.72)

	_place_base(HANDCART, Vector2(292, 292), 3)
	_place_base(BARREL, Vector2(682, 116), 4)
	_place_base(CRATE, Vector2(660, 260), 4)
	_place_base(CRATE, Vector2(682, 260), 4)
	_place_base(BARREL, Vector2(660, 92), 4)

	_place_banner(Vector2(500, 112), Vector2(500, 160))
	_place_banner(Vector2(620, 278), Vector2(620, 326))

	for p in [Vector2(340, 124), Vector2(340, 252), Vector2(680, 124), Vector2(680, 252), Vector2(705, 150), Vector2(765, 207)]:
		_place_base(TORCH, p, 5)
	_place_base(BRAZIER, Vector2(712, 232), 5)

	_soft_shadow(Vector2(292, 298), Vector2(1.3, 0.35), 0.24)
	_soft_shadow(Vector2(735, 194), Vector2(1.2, 0.35), 0.22)


# ---------------------------------------------------------------- lights
func _add_lights() -> void:
	# 2 gate + 2 arena + 1 return lantern + 1 brazier = 6 local lights.
	_add_light(Vector2(705, 146), Color(1.0, 0.66, 0.30), 0.88, 1.55)
	_add_light(Vector2(765, 204), Color(1.0, 0.60, 0.24), 0.72, 1.40)
	_add_light(Vector2(340, 120), Color(1.0, 0.58, 0.22), 0.48, 1.15)
	_add_light(Vector2(680, 248), Color(1.0, 0.58, 0.22), 0.42, 1.10)
	_add_light(Vector2(82, 158), Color(1.0, 0.76, 0.40), 0.34, 0.95)
	_add_light(Vector2(712, 228), Color(1.0, 0.48, 0.18), 0.58, 1.20)

	for p in [Vector2(705, 142), Vector2(765, 201), Vector2(340, 116), Vector2(680, 244), Vector2(712, 224)]:
		_glow(p, Vector2(1.1, 0.85), Color(1.0, 0.62, 0.26, 0.18), 6)


func _add_light(pos: Vector2, color: Color, energy: float, scale: float) -> void:
	var light := PointLight2D.new()
	light.texture = LIGHT_TEX
	light.color = color
	light.energy = energy
	light.texture_scale = scale
	light.shadow_enabled = false
	light.position = pos
	add_child(light)
	torch_lights.append(light)
	torch_bases.append(energy)


# ---------------------------------------------------------------- atmosphere
func _add_atmosphere() -> void:
	red_glow = Sprite2D.new()
	red_glow.name = "DragonGlow"
	red_glow.texture = GLOW_TEX
	red_glow.centered = true
	red_glow.position = Vector2(812, 184)
	red_glow.scale = Vector2(5.2, 3.8)
	red_glow.modulate = Color(1.0, 0.24, 0.10, 0.34)
	red_glow.z_index = 1
	red_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	red_glow.material = additive
	add_child(red_glow)

	for spec in [
		[Vector2(790, 154), Vector2(2.6, 1.2), 0.12],
		[Vector2(820, 210), Vector2(3.4, 1.6), 0.10],
	]:
		var haze := Sprite2D.new()
		haze.texture = FOG_TEX
		haze.position = spec[0]
		haze.scale = spec[1]
		haze.modulate = Color(1.0, 0.52, 0.32, spec[2])
		haze.z_index = 6
		haze.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(haze)

	_add_embers(Vector2(812, 184), 24, 30.0)
	_add_embers(Vector2(720, 140), 10, 12.0)
	_add_smoke(Vector2(748, 108), 9, 0.22)
	_add_smoke(Vector2(340, 116), 7, 0.16)
	_add_smoke(Vector2(680, 244), 7, 0.16)


func _add_embers(pos: Vector2, amount: int, extents: float) -> void:
	var p := GPUParticles2D.new()
	p.texture = GLOW_TEX
	p.amount = amount
	p.lifetime = 2.8
	p.preprocess = 2.8
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-900, -500, 1800, 1000)
	p.z_index = 8
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(extents, 8, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 28.0
	m.initial_velocity_min = 4.0
	m.initial_velocity_max = 11.0
	m.gravity = Vector3(0, 2.5, 0)
	m.scale_min = 0.06
	m.scale_max = 0.15
	m.color = Color(1.0, 0.48, 0.16, 0.85)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade_gradient(Color(1.0, 0.48, 0.16, 0.85))
	m.color_ramp = ramp
	p.process_material = m
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	add_child(p)


func _add_smoke(pos: Vector2, amount: int, alpha: float) -> void:
	var p := GPUParticles2D.new()
	p.texture = FOG_TEX
	p.amount = amount
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.position = pos
	p.local_coords = false
	p.visibility_rect = Rect2(-900, -500, 1800, 1000)
	p.z_index = 7
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(5, 2, 1)
	m.direction = Vector3(0, -1, 0)
	m.spread = 18.0
	m.initial_velocity_min = 2.0
	m.initial_velocity_max = 6.0
	m.gravity = Vector3.ZERO
	m.scale_min = 0.12
	m.scale_max = 0.32
	m.color = Color(0.62, 0.58, 0.52, alpha)
	var ramp := GradientTexture1D.new()
	ramp.gradient = _fade_gradient(Color(0.62, 0.58, 0.52, alpha))
	m.color_ramp = ramp
	p.process_material = m
	add_child(p)


func _fade_gradient(color: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	g.colors = PackedColorArray([
		Color(color.r, color.g, color.b, 0.0),
		color,
		Color(color.r, color.g, color.b, 0.0),
	])
	return g


# ---------------------------------------------------------------- nameplates
func _add_nameplates() -> void:
	_nameplate("灰杉村东门", Vector2(735, 104), 104, 11)
	_nameplate("← 灰杉村", Vector2(55, 140), 78, 9)
	_nameplate("白鹿镇 →", Vector2(770, 300), 78, 9)


func _nameplate(text_value: String, center: Vector2, width: float, font_size: int) -> void:
	var panel := Panel.new()
	panel.position = center - Vector2(width * 0.5, 7.5)
	panel.size = Vector2(width, 15.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 30
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.20, 0.15, 0.10, 0.94)
	style.border_color = Color(0.66, 0.48, 0.28, 1.0)
	style.set_border_width_all(1)
	style.corner_radius_top_left = 2
	style.corner_radius_top_right = 2
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 2
	panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "KaiTi"])
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.97, 0.89, 0.69))
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)


# ---------------------------------------------------------------- helpers
func _place_base(tex: Texture2D, base: Vector2, z: int, sprite_scale: float = 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = true
	s.scale = Vector2(sprite_scale, sprite_scale)
	s.position = base - Vector2(0, tex.get_height() * 0.5 * sprite_scale)
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	return s


func _place_banner(top: Vector2, bottom: Vector2) -> void:
	var pole := Line2D.new()
	pole.points = PackedVector2Array([bottom, top])
	pole.width = 2.0
	pole.default_color = Color(0.34, 0.24, 0.16)
	pole.z_index = 4
	add_child(pole)
	var s := Sprite2D.new()
	s.texture = BANNER
	s.centered = false
	s.offset = Vector2(-BANNER.get_width() * 0.5, 0)
	s.position = top
	s.z_index = 5
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)


func _glow(pos: Vector2, size: Vector2, color: Color, z: int = 6) -> void:
	var s := Sprite2D.new()
	s.texture = GLOW_TEX
	s.centered = true
	s.position = pos
	s.scale = size
	s.modulate = color
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = cm
	add_child(s)


func _soft_shadow(pos: Vector2, size: Vector2, alpha: float) -> void:
	var s := Sprite2D.new()
	s.texture = GLOW_TEX
	s.centered = true
	s.position = pos
	s.scale = size
	s.modulate = Color(0, 0, 0, alpha)
	s.z_index = -1
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(s)


func _add_player_shadow() -> void:
	var player := get_tree().get_first_node_in_group("Player") as Node2D
	if player == null:
		return
	var s := Sprite2D.new()
	s.texture = GLOW_TEX
	s.centered = true
	s.position = Vector2(0, 5)
	s.scale = Vector2(0.34, 0.11)
	s.modulate = Color(0, 0, 0, 0.32)
	s.z_index = -1
	s.show_behind_parent = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	player.add_child(s)
