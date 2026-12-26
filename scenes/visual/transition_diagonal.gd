extends Control

# 对角扫场遮罩：配合转场控制器使用。
# play_out() 黑块从左上向右下扫满；play_in() 从右下向左上扫开。
# 纯视觉遮罩，不拦截输入、不改动游戏逻辑。

signal blacked_out
signal cleared

@export var out_duration := 0.5
@export var in_duration := 0.5

var _tween: Tween
var _material: ShaderMaterial


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var block := get_node_or_null("Block") as ColorRect
	if block != null:
		_material = block.material as ShaderMaterial
	if _material == null:
		return
	_set_progress(0.0)
	visible = false


func _set_progress(value: float) -> void:
	if _material != null:
		_material.set_shader_parameter("progress", clampf(value, 0.0, 1.0))


func is_blacked_out() -> bool:
	return visible and _material != null and float(_material.get_shader_parameter("progress")) >= 0.999


# 黑块从左上扫向右下，全黑后发出 blacked_out。
func play_out(duration: float = -1.0) -> void:
	_play_out(duration)


# 同上，但返回一个可 await 的信号，结束后继续往下走。
func play_out_async(duration: float = -1.0):
	_play_out(duration)
	await blacked_out


func _play_out(duration: float) -> void:
	_kill_tween()
	visible = true
	var dur := out_duration if duration < 0.0 else duration
	_set_progress(0.0)
	_tween = create_tween().set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(_set_progress, 0.0, 1.0, dur)
	_tween.tween_callback(func() -> void: blacked_out.emit())


# 黑块从右下退回左上，完全露出后隐藏并发出 cleared。
func play_in(duration: float = -1.0) -> void:
	_play_in(duration)


# 同上，但返回一个可 await 的信号，结束后继续往下走。
func play_in_async(duration: float = -1.0):
	_play_in(duration)
	await cleared


func _play_in(duration: float) -> void:
	_kill_tween()
	visible = true
	var dur := in_duration if duration < 0.0 else duration
	_set_progress(1.0)
	_tween = create_tween().set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(_set_progress, 1.0, 0.0, dur)
	_tween.tween_callback(_on_cleared)


func _on_cleared() -> void:
	visible = false
	cleared.emit()


# 立即复位到全透明，供中断/失败兜底。
func reset() -> void:
	_kill_tween()
	_set_progress(0.0)
	visible = false


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
