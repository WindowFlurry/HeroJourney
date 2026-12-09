extends Node

var failures: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	var mood := Node2D.new()
	mood.set_script(load("res://scenes/visual/scenery_mood.gd"))
	add_child(mood)
	await get_tree().process_frame
	var canvas: CanvasModulate = mood.get("canvas_modulate")
	var sun: DirectionalLight2D = mood.get("sun")
	var fill: PointLight2D = mood.get("fill_light")
	_check(canvas != null, "CanvasModulate created")
	_check(sun != null and not sun.shadow_enabled, "key light exists with shadows off")
	_check(fill != null and fill.texture != null, "fill light has radial texture")
	_check(canvas.color.is_equal_approx(Color(0.64, 0.57, 0.58)), "ember canvas preset applied")
	_check(is_equal_approx(sun.energy, 0.46), "ember key energy applied")
	mood.call("apply_preset", "birch")
	_check(canvas.color.is_equal_approx(Color(0.74, 0.64, 0.62)), "birch canvas preset applied")
	mood.call("apply_preset", "boss")
	_check(canvas.color.is_equal_approx(Color(0.44, 0.48, 0.64)), "boss canvas preset applied")
	mood.queue_free()
	if failures.is_empty():
		print("MOOD_PRESETS_OK")
	else:
		for failure in failures:
			push_error("MOOD_PRESETS_FAIL: " + failure)
		print("MOOD_PRESETS_FAILED count=%d" % failures.size())
	get_tree().quit()


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
