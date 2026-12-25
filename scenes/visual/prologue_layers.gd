extends Node2D

const LIGHT_TEX := preload("res://graphics/camp/light_radial.png")
const GLOW_TEX := preload("res://graphics/fx/glow_white.png")
const FOG_TEX := preload("res://graphics/fx/fog_particle_light.png")
const FOG_CLOUD := preload("res://scenes/visual/assets/fog_cloud.png")
const ALPINE := preload("res://scenes/visual/assets/grayfir/alpine.png")
const ROWAN := preload("res://scenes/visual/assets/grayfir/rowan.png")
const WATER_SHADER := preload("res://scenes/visual/shaders/water_surface.gdshader")

var _canopies: Array[Sprite2D] = []
@onready var world: Node2D = $"../World"
@onready var _walker: Node2D = $"../World/Player"


func _physics_process(delta: float) -> void:
	# Keep the hero legible when passing behind a foreground crown or roof.
	for item in _canopies:
		var offset := _walker.position - item.position
		var behind := offset.y < 0 and item.get_rect().grow(-10).has_point(offset - Vector2(0, 10))
		item.self_modulate.a = move_toward(item.self_modulate.a, 0.45 if behind else 1.0, delta * 5.0)


func _sprite(tex: Texture2D, pos: Vector2, anchor: Vector2, z: int, parent: Node) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = tex
	item.centered = false
	item.offset = -anchor
	item.position = pos
	item.z_index = z
	item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(item)
	return item


func _terrain(tex: Texture2D, title: String) -> Sprite2D:
	var ground := _sprite(tex, Vector2(-320, -230), Vector2.ZERO, -20, self)
	ground.name = title
	return ground


func _trees(tex: Texture2D, positions: Array) -> void:
	for pos in positions:
		var tree := _sprite(tex, pos, Vector2(50, 125), 10, world)
		tree.add_to_group("YsortedTrees")
		_canopies.append(tree)


func _water(tex: Texture2D, origin: Vector2, shimmer: float) -> void:
	var surface := _sprite(tex, origin, Vector2.ZERO, 1, self)
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("shimmer", shimmer)
	surface.material = mat


func _loop_sheet(tex: Texture2D, origin: Vector2, count: int, fps: float, z: int) -> AnimatedSprite2D:
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", fps)
	var size := Vector2(tex.get_width() / float(count), tex.get_height())
	for i in count:
		var frame := AtlasTexture.new()
		frame.atlas = tex
		frame.region = Rect2(i * size.x, 0, size.x, size.y)
		frames.add_frame("default", frame)
	var anim := AnimatedSprite2D.new()
	anim.sprite_frames = frames
	anim.centered = false
	anim.position = origin
	anim.z_index = z
	anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(anim)
	anim.play("default")
	return anim


func _point_light(pos: Vector2, color: Color, energy: float, tex_scale: float) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = LIGHT_TEX
	light.color = color
	light.energy = energy
	light.texture_scale = tex_scale
	light.position = pos
	add_child(light)
	return light


func _glow(pos: Vector2, size: Vector2, color: Color) -> void:
	var glow := Sprite2D.new()
	glow.texture = GLOW_TEX
	glow.position = pos
	glow.scale = size
	glow.modulate = color
	glow.z_index = 6
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(glow)
