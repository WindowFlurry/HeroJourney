extends Node2D

# 白桦林地 Boss 岛的浓雾：上锁时完全遮蔽，解锁后用噪声溶解散开。
# 所有雾层共享一个 ShaderMaterial，所以 dissolve 一次控制全部。

var revealed := false
@onready var fog_material: ShaderMaterial = $FogSheet.material


func _ready() -> void:
	if Global.bridge_repaired:
		force_clear()
		return
	fog_material.set_shader_parameter("dissolve", 0.0)
	_set_emitting(true)


func _process(_delta: float) -> void:
	if not revealed and Global.bridge_repaired:
		reveal()


func reveal() -> void:
	if revealed:
		return
	revealed = true
	_set_emitting(false)
	var t := create_tween()
	t.set_parallel(true)
	t.tween_method(_set_dissolve, 0.0, 1.0, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "modulate:a", 0.0, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(force_clear)


func show_fog() -> void:
	revealed = false
	visible = true
	modulate.a = 1.0
	set_process(true)
	if fog_material != null:
		fog_material.set_shader_parameter("dissolve", 0.0)
	for child in get_children():
		if child is CanvasItem:
			(child as CanvasItem).visible = true
	_set_emitting(true)


func force_clear() -> void:
	revealed = true
	set_process(false)
	_set_emitting(false)
	for child in get_children():
		if child is CanvasItem:
			(child as CanvasItem).visible = false
	visible = false


func _set_dissolve(value: float) -> void:
	if fog_material != null:
		fog_material.set_shader_parameter("dissolve", value)


func _set_emitting(on: bool) -> void:
	for child in get_children():
		if child is GPUParticles2D:
			(child as GPUParticles2D).emitting = on
