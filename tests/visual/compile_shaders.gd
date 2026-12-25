extends SceneTree

const SHADER_PATHS := [
	"res://scenes/visual/shaders/actor_ink.gdshader",
	"res://scenes/visual/shaders/grade.gdshader",
	"res://scenes/visual/shaders/water.gdshader",
	"res://scenes/visual/shaders/grass_sway.gdshader",
	"res://scenes/visual/shaders/fog_scroll.gdshader",
	"res://scenes/visual/shaders/grass_ground.gdshader",
	"res://scenes/visual/shaders/moon_beam.gdshader",
	"res://scenes/visual/shaders/shore_glint.gdshader",
]

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for path in SHADER_PATHS:
		var shader := load(path) as Shader
		if shader == null:
			failures.append("load failed: " + path)
			continue
		var rect := ColorRect.new()
		rect.size = Vector2(16, 16)
		var material := ShaderMaterial.new()
		material.shader = shader
		rect.material = material
		root.add_child(rect)
		await process_frame
		await process_frame
		print("SHADER_OK ", path)
		rect.queue_free()
	await process_frame
	if failures.is_empty():
		print("SHADERS_OK")
	else:
		for failure in failures:
			push_error("SHADER_FAIL: " + failure)
		print("SHADERS_FAILED count=%d" % failures.size())
	quit()
