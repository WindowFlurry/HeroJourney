extends Node2D

# Shared by the three roads from White Deer. Their player is a sibling of World.
const LIGHT_TEX := preload("res://graphics/camp/light_radial.png")
const GLOW_TEX := preload("res://graphics/fx/glow_white.png")
const FOG_TEX := preload("res://graphics/fx/fog_particle_light.png")
const ORIGIN := Vector2(-320, -270)

var _foreground: Array[Sprite2D] = []
var _pulse_lights: Dictionary[PointLight2D, float] = {}
var _clock := 0.0
@onready var _player: Node2D = $"../Player"


func _road(texture: Texture2D) -> void:
	var terrain := _sprite(texture, ORIGIN, Vector2.ZERO, -20)
	terrain.name = "RoadGround"
	_add_player_shadow()


func _sprite(tex: Texture2D, foot: Vector2, anchor: Vector2, z: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.position = foot
	sprite.offset = -anchor
	sprite.centered = false
	sprite.z_index = z
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	return sprite


func _place_detail(tex: Texture2D, foot: Vector2, z: int) -> Sprite2D:
	return _sprite(tex, foot, Vector2(tex.get_width() / 2.0, tex.get_height()), z)


func _canopy(tex: Texture2D, foot: Vector2, anchor: Vector2) -> void:
	var sprite := _sprite(tex, foot, anchor, 4)
	_foreground.append(sprite)


func _process(delta: float) -> void:
	_clock += delta
	for light in _pulse_lights:
		var phase := 0.05 * light.position.y
		light.energy = _pulse_lights[light] * (0.94 + 0.06 * sin(8.0 * _clock + phase) + 0.04 * sin(13.0 * _clock))
	if _foreground.is_empty():
		return
	var actors := get_tree().get_nodes_in_group("Enemies")
	actors.append(_player)
	for item in _foreground:
		var behind := false
		var in_front := false
		for actor in actors:
			var offset: Vector2 = actor.global_position - item.global_position
			if not item.get_rect().has_point(offset - Vector2(0, 14)):
				continue
			if offset.y >= 0:
				in_front = true
			elif item.is_pixel_opaque(offset - Vector2(0, 14)) or item.is_pixel_opaque(offset - Vector2(0, 23)):
				behind = true
		# Never cover a foreground actor, including the case of two on opposite sides.
		item.z_index = 11 if behind and not in_front else 4
		item.self_modulate.a = move_toward(item.self_modulate.a, 0.33 if behind else 1.0, delta * 8.0)


func _light(pos: Vector2, color: Color, energy: float, light_scale: float, flicker := false) -> void:
	var light := PointLight2D.new()
	light.texture = LIGHT_TEX
	light.color = color
	light.energy = energy
	light.texture_scale = light_scale
	light.position = pos
	add_child(light)
	if flicker:
		_pulse_lights[light] = energy


func _fade(color: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	g.colors = PackedColorArray([
		Color(color.r, color.g, color.b, 0.0),
		color,
		Color(color.r, color.g, color.b, 0.0),
	])
	return g


func _glow(pos: Vector2, size: Vector2, color: Color) -> void:
	var s := Sprite2D.new()
	s.texture = GLOW_TEX
	s.centered = true
	s.position = pos
	s.scale = size
	s.modulate = color
	s.z_index = 7
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = cm
	add_child(s)


func _add_player_shadow() -> void:
	var s := Sprite2D.new()
	s.texture = GLOW_TEX
	s.centered = true
	s.position = Vector2(0, 5)
	s.scale = Vector2(0.34, 0.11)
	s.modulate = Color(0, 0, 0, 0.32)
	s.z_index = -1
	s.show_behind_parent = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_player.add_child(s)
