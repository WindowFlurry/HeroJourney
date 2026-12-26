extends Node

# 常驻转场控制器：对角扫场黑场 + 场景切换编排。
# autoload 常驻于 root，遮罩挂在高 CanvasLayer 上，切场景时不会随旧场景被释放。
#
# 流程：黑块左上→右下扫满(0.5s) → 全黑停留(0.2s) → 切换场景 → 新场景就绪后黑块右下→左上扫开(0.5s)。

const TRANSITION_SCENE: PackedScene = preload("res://scenes/visual/transition_diagonal.tscn")

const HOLD_TIME := 0.2
const OUT_DURATION := 0.5
const IN_DURATION := 0.5

var _layer: CanvasLayer
var _mask: Control
var _busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.name = "TransitionLayer"
	_layer.layer = 1000
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	_mask = TRANSITION_SCENE.instantiate() as Control
	if _mask != null:
		_layer.add_child(_mask)


# 对角扫场后切换到目标场景；全程等待扫开结束。
# 返回是否成功发起切换。加载失败时复位遮罩，避免卡死在黑屏。
func play_to_scene(scene_path: String) -> bool:
	if _busy:
		return false
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_error("转场目标场景不存在：%s" % scene_path)
		return false
	_busy = true
	get_tree().paused = false

	await _mask.play_out_async(OUT_DURATION)
	await get_tree().create_timer(HOLD_TIME).timeout

	var err := get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("转场切场失败 %s：%s" % [scene_path, error_string(err)])
		_mask.reset()
		_busy = false
		return false

	# 等新场景就绪，再扫开遮罩。
	await _await_scene_ready(scene_path)
	await _mask.play_in_async(IN_DURATION)
	_busy = false
	return true


# 仅播放黑场扫满（不切场景），供剧情/其他流程复用。
func black_out(duration: float = OUT_DURATION) -> void:
	if _busy:
		return
	_busy = true
	await _mask.play_out_async(duration)
	_busy = false


# 仅播放黑场扫开（不切场景）。
func clear(duration: float = IN_DURATION) -> void:
	if _mask == null:
		return
	await _mask.play_in_async(duration)


func _await_scene_ready(scene_path: String) -> void:
	for i in 240:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene != null and scene.scene_file_path == scene_path:
			return
	# 再留两帧给新场景 _ready 完成初始化。
	await get_tree().process_frame
	await get_tree().process_frame


func _exit_tree() -> void:
	if _mask != null:
		_mask.reset()
