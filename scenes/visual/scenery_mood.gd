extends Node2D

# 区域氛围控制器：统一负责 CanvasModulate、主光、补光和后期参数。
# Phase 1 先提供 ember/birch 可用骨架，局部火光与粒子在后续步骤接入。

const Presets = preload("res://scenes/visual/mood_presets.gd")
const LIGHT_TEXTURE: Texture2D = preload("res://graphics/camp/light_radial.png")
const POST_SCENE: PackedScene = preload("res://scenes/visual/post_layer.tscn")
const PRESET_ORDER := ["grayfir", "east_gate", "route_110", "route_120", "route_130", "route_140", "white_deer", "graydeer", "sacred_path", "valley", "birch", "abbey", "coast", "ember", "boss"]

@export_enum("grayfir", "east_gate", "route_110", "route_120", "route_130", "route_140", "white_deer", "graydeer", "sacred_path", "valley", "birch", "abbey", "coast", "ember", "boss")
var region := "ember"
@export var auto_apply := true
@export var fill_position := Vector2(240, 135)
@export var post_layer_path: NodePath
@export var start_with_post := true

var canvas_modulate: CanvasModulate
var sun: DirectionalLight2D
var fill_light: PointLight2D
var _grade_material: ShaderMaterial
var _post_layer: CanvasLayer
var _blend_tween: Tween


func _ready() -> void:
	add_to_group("SceneryMood")
	_build_nodes()
	if auto_apply:
		apply_preset(region)


func _build_nodes() -> void:
	canvas_modulate = CanvasModulate.new()
	canvas_modulate.name = "CanvasModulate"
	add_child(canvas_modulate)

	sun = DirectionalLight2D.new()
	sun.name = "KeyLight"
	sun.shadow_enabled = false
	add_child(sun)

	fill_light = PointLight2D.new()
	fill_light.name = "FillLight"
	fill_light.texture = LIGHT_TEXTURE
	fill_light.texture_scale = 12.0
	fill_light.shadow_enabled = false
	fill_light.position = fill_position
	add_child(fill_light)

	var post: Node = null
	if not post_layer_path.is_empty():
		post = get_node_or_null(post_layer_path)
	else:
		post = POST_SCENE.instantiate()
		add_child(post)
	if post != null:
		_post_layer = post as CanvasLayer
		var rect := post.get_node_or_null("GradeRect") as ColorRect
		if rect != null:
			_grade_material = rect.material as ShaderMaterial
	if not start_with_post and _post_layer != null:
		_post_layer.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	if key.keycode == KEY_F10 or key.physical_keycode == KEY_F10:
		var index := PRESET_ORDER.find(region)
		region = str(PRESET_ORDER[(index + 1) % PRESET_ORDER.size()])
		apply_preset(region)
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_F11 or key.physical_keycode == KEY_F11:
		if _post_layer != null:
			_post_layer.visible = not _post_layer.visible
			get_viewport().set_input_as_handled()


func apply_preset(preset_name: String) -> void:
	var data: Dictionary = _preset(preset_name)
	if data.is_empty():
		return
	if _blend_tween != null and _blend_tween.is_valid():
		_blend_tween.kill()
	_set_canvas(data)
	_set_sun(data)
	_set_fill(data)
	_set_grade(data)


func blend_to(preset_name: String, seconds: float) -> void:
	var data: Dictionary = _preset(preset_name)
	if data.is_empty():
		return
	if _blend_tween != null and _blend_tween.is_valid():
		_blend_tween.kill()
	var target_canvas: Color = data["canvas"]
	var target_sun: Color = data["sun_color"]
	var target_fill: Color = data["fill_color"]
	var target_sun_energy: float = float(data["sun_energy"])
	var target_fill_energy: float = float(data["fill_energy"])
	_blend_tween = create_tween()
	_blend_tween.set_parallel(true)
	_blend_tween.tween_property(canvas_modulate, "color", target_canvas, seconds)
	_blend_tween.tween_property(sun, "color", target_sun, seconds)
	_blend_tween.tween_property(sun, "energy", target_sun_energy, seconds)
	_blend_tween.tween_property(fill_light, "color", target_fill, seconds)
	_blend_tween.tween_property(fill_light, "energy", target_fill_energy, seconds)
	_blend_tween.tween_property(sun, "rotation", float(data["sun_rotation"]), seconds)
	_blend_tween.tween_property(fill_light, "texture_scale", float(data["fill_scale"]), seconds)
	_set_grade(data)


func _preset(preset_name: String) -> Dictionary:
	var key := preset_name
	if not Presets.PRESETS.has(key):
		key = "ember"
	return Presets.PRESETS.get(key, {})


func _set_canvas(data: Dictionary) -> void:
	if canvas_modulate != null:
		canvas_modulate.color = data["canvas"]


func _set_sun(data: Dictionary) -> void:
	if sun == null:
		return
	sun.color = data["sun_color"]
	sun.energy = float(data["sun_energy"])
	sun.rotation = float(data["sun_rotation"])
	sun.shadow_enabled = false


func _set_fill(data: Dictionary) -> void:
	if fill_light == null:
		return
	fill_light.color = data["fill_color"]
	fill_light.energy = float(data["fill_energy"])
	fill_light.texture_scale = float(data["fill_scale"])
	fill_light.shadow_enabled = false


func _set_grade(data: Dictionary) -> void:
	if _grade_material == null:
		return
	var grade: Dictionary = data.get("grade", {})
	var shadow_tint: Variant = grade.get("shadow_tint", Vector3(0.6, 0.7, 0.9))
	if shadow_tint is Color:
		shadow_tint = Vector3(shadow_tint.r, shadow_tint.g, shadow_tint.b)
	var highlight_tint: Variant = grade.get("highlight_tint", Vector3(1.0, 0.88, 0.72))
	if highlight_tint is Color:
		highlight_tint = Vector3(highlight_tint.r, highlight_tint.g, highlight_tint.b)
	_grade_material.set_shader_parameter("saturation", float(grade.get("saturation", 0.7)))
	_grade_material.set_shader_parameter("contrast", float(grade.get("contrast", 1.1)))
	_grade_material.set_shader_parameter("shadow_tint", shadow_tint)
	_grade_material.set_shader_parameter("highlight_tint", highlight_tint)
	_grade_material.set_shader_parameter("split_strength", float(grade.get("split_strength", 0.3)))
	_grade_material.set_shader_parameter("vignette_strength", float(grade.get("vignette_strength", 0.4)))
	_grade_material.set_shader_parameter("exposure", float(grade.get("exposure", 1.0)))
	_grade_material.set_shader_parameter("grain_strength", float(grade.get("grain", 0.02)))
